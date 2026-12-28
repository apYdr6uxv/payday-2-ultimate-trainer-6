const fs = require("fs");
const crypto = require("crypto");
const path = require("path");
const ws = require("ws");

const MAX_PAYLOAD_BYTES = 64 * 1024;
const AUTH_PROTOCOL_PREFIX = "ut-auth.";
const STORE_NAMES = new Set(["addons", "main", "mission", "settings", "spawn"]);

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

module.exports = class WebSocketServer {
    handlers = {
        "call": (ws, data) => {
            this.callManager.addCall(data);
        },
        "store": (ws, data) => {
            const { name, state } = data;
            switch (name) {
                case "addons": {
                    this.addonsStore.setState(state);
                    this.addonsStore.saveAddons();
                    this.callManager.addCall(["UT:loadAddons"]);
                    break;
                }
                case "main": {
                    this.mainStore.setState(state);
                    break;
                }
                case "mission": {
                    this.missionStore.setState(state);
                    break;
                }
                case "settings": {
                    this.settingsStore.setState(state);
                    this.settingsStore.saveSettings();
                    this.callManager.addCall(["UT:loadSettings"]);
                    break;
                }
                case "spawn": {
                    this.spawnStore.setState(state);
                    break;
                }
            }
            this.sendMessageToAllClientsExceptOne("store", data, ws);
        },
        "request-game-crash-log": (ws) => {
            let gameCrashLog = false;
            try {
                gameCrashLog = fs.readFileSync(path.join(process.env.LOCALAPPDATA, "PAYDAY 2", "crash.txt"), { encoding: "utf8", flag: "r" });
            } catch (error) { }

            this.sendMessage("game-crash-log", gameCrashLog, ws);
        }
    };

    constructor(port, authToken, appOrigin, managers, stores) {
        this.port = port;
        this.host = "127.0.0.1";
        this.authProtocol = `${AUTH_PROTOCOL_PREFIX}${authToken}`;
        this.appOrigin = appOrigin;

        this.callManager = managers.callManager;

        this.addonsStore = stores.addonsStore;
        this.mainStore = stores.mainStore;
        this.missionStore = stores.missionStore;
        this.settingsStore = stores.settingsStore;
        this.spawnStore = stores.spawnStore;
    }

    sendMessage(type, data, client) {
        const message = { type, data };
        if (client.readyState === ws.OPEN) {
            client.send(JSON.stringify(message));
        }
    }

    isValidProtocol(protocol) {
        const expected = Buffer.from(this.authProtocol);
        const received = Buffer.from(protocol || "");
        return expected.length === received.length && crypto.timingSafeEqual(expected, received);
    }

    validateMessage(message) {
        if (!isObject(message) || typeof message.type !== "string") {
            return false;
        }

        switch (message.type) {
            case "call":
                return Array.isArray(message.data) && message.data.length > 0 && message.data.length <= 32;
            case "store":
                return isObject(message.data)
                    && STORE_NAMES.has(message.data.name)
                    && isObject(message.data.state);
            case "request-game-crash-log":
                return message.data === undefined || message.data === null;
            default:
                return false;
        }
    }

    sendMessageToAllClients(type, data) {
        if (this.server) {
            this.server.clients.forEach((client) => {
                this.sendMessage(type, data, client);
            });
        }
    }

    sendMessageToAllClientsExceptOne(type, data, excludedClient) {
        if (this.server) {
            this.server.clients.forEach((client) => {
                if (!excludedClient || excludedClient !== client) {
                    this.sendMessage(type, data, client);
                }
            });
        }
    }

    run() {
        this.server = new ws.WebSocketServer({
            port: this.port,
            host: this.host,
            maxPayload: MAX_PAYLOAD_BYTES,
            handleProtocols: (protocols) => {
                for (const protocol of protocols) {
                    if (this.isValidProtocol(protocol)) {
                        return protocol;
                    }
                }
                return false;
            },
            verifyClient: ({ origin, req }, done) => {
                const protocols = (req.headers["sec-websocket-protocol"] || "")
                    .split(",")
                    .map(protocol => protocol.trim());
                const authenticated = protocols.some(protocol => this.isValidProtocol(protocol));

                if (origin !== this.appOrigin) {
                    done(false, 403, "Forbidden origin");
                    return;
                }
                if (!authenticated) {
                    done(false, 401, "Authentication required");
                    return;
                }
                done(true);
            }
        });

        this.server.on("connection", (client) => {
            client.on("message", (rawMessage, isBinary) => {
                try {
                    if (isBinary) {
                        client.close(1003, "Binary messages are not supported");
                        return;
                    }

                    const message = JSON.parse(rawMessage.toString("utf8"));
                    if (!this.validateMessage(message)) {
                        client.close(1008, "Invalid message");
                        return;
                    }

                    this.handlers[message.type](client, message.data);
                } catch (error) {
                    client.close(1007, "Malformed JSON");
                }
            });

            this.sendMessage("store", { name: "addons", state: this.addonsStore.state }, client);
            this.sendMessage("store", { name: "main", state: this.mainStore.state }, client);
            this.sendMessage("store", { name: "mission", state: this.missionStore.state }, client);
            this.sendMessage("store", { name: "settings", state: this.settingsStore.state }, client);
            this.sendMessage("store", { name: "spawn", state: this.spawnStore.state }, client);
        });

        this.server.on("error", error => console.error("WebSocket server error:", error.message));
    }
}
