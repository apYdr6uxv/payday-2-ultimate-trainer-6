const assert = require("assert");
const path = require("path");
const { fork } = require("child_process");
const WebSocket = require("ws");

const token = "a".repeat(64);
const origin = "http://127.0.0.1:2140";
const port = 2138;
const protocol = `ut-auth.${token}`;

const server = fork(path.join(__dirname, "..", "src", "index.js"), [], {
    env: {
        ...process.env,
        WEB_SOCKET_SERVER_PORT: String(port),
        HTTP_SERVER_PORT: "2139",
        WEB_SOCKET_AUTH_TOKEN: token,
        APP_ORIGIN: origin
    },
    silent: true
});

function waitForServer() {
    return new Promise((resolve, reject) => {
        const timeout = setTimeout(() => reject(new Error("Server startup timed out")), 5000);
        const tryConnect = () => {
            const socket = new WebSocket(`ws://127.0.0.1:${port}`, protocol, { origin });
            socket.once("open", () => {
                clearTimeout(timeout);
                socket.close();
                resolve();
            });
            socket.once("error", () => setTimeout(tryConnect, 50));
        };
        tryConnect();
    });
}

function expectRejected(candidateProtocol, candidateOrigin, expectedStatus) {
    return new Promise((resolve, reject) => {
        const socket = new WebSocket(`ws://127.0.0.1:${port}`, candidateProtocol, { origin: candidateOrigin });
        socket.once("unexpected-response", (request, response) => {
            try {
                assert.strictEqual(response.statusCode, expectedStatus);
                resolve();
            } catch (error) {
                reject(error);
            } finally {
                response.destroy();
            }
        });
        socket.once("open", () => reject(new Error("Rejected connection unexpectedly opened")));
        socket.once("error", () => { });
    });
}

function expectClose(message, expectedCode) {
    return new Promise((resolve, reject) => {
        const socket = new WebSocket(`ws://127.0.0.1:${port}`, protocol, { origin });
        socket.once("open", () => socket.send(message));
        socket.once("close", code => {
            try {
                assert.strictEqual(code, expectedCode);
                resolve();
            } catch (error) {
                reject(error);
            }
        });
        socket.once("error", reject);
    });
}

(async () => {
    try {
        await waitForServer();
        await expectRejected(`ut-auth.${"b".repeat(64)}`, origin, 401);
        await expectRejected(protocol, "https://attacker.example", 403);
        await expectClose("not-json", 1007);
        await expectClose(JSON.stringify({ type: "unknown" }), 1008);
        console.log("WebSocket security tests passed.");
    } finally {
        server.kill();
    }
})().catch(error => {
    console.error(error);
    process.exitCode = 1;
});
