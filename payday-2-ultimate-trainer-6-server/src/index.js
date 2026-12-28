const dotenv = require("dotenv");
const path = require("path");

const AddonsStore = require(path.join(__dirname, "stores", "addons-store.js"));
const MainStore = require(path.join(__dirname, "stores", "main-store.js"));
const MissionStore = require(path.join(__dirname, "stores", "mission-store.js"));
const SettingsStore = require(path.join(__dirname, "stores", "settings-store.js"));
const SpawnStore = require(path.join(__dirname, "stores", "spawn-store.js"));

const CallManager = require(path.join(__dirname, "managers", "call-manager.js"));

const HttpServer = require(path.join(__dirname, "servers", "http-server.js"));
const WebSocketServer = require(path.join(__dirname, "servers", "web-socket-server.js"));

dotenv.config({
    path: path.join(path.dirname(path.dirname(__dirname)), ".env")
});

if (!process.env.WEB_SOCKET_AUTH_TOKEN || !process.env.APP_ORIGIN) {
    throw new Error("WEB_SOCKET_AUTH_TOKEN and APP_ORIGIN are required. Start the trainer through the root launcher.");
}

const callManager = new CallManager();

const addonsStore = new AddonsStore(path.join(path.dirname(path.dirname(__dirname)), "addons.json"));
const mainStore = new MainStore();
const missionStore = new MissionStore();
const settingsStore = new SettingsStore(path.join(path.dirname(path.dirname(__dirname)), "settings.json"));
const spawnStore = new SpawnStore();

const managers = { callManager }
const stores = { addonsStore, mainStore, missionStore, settingsStore, spawnStore };;

const webSocketServer = new WebSocketServer(
    process.env.WEB_SOCKET_SERVER_PORT,
    process.env.WEB_SOCKET_AUTH_TOKEN,
    process.env.APP_ORIGIN,
    managers,
    stores
);
const httpServer = new HttpServer(process.env.HTTP_SERVER_PORT, webSocketServer, managers, stores);

settingsStore.loadSettings();
addonsStore.loadAddons();

httpServer.run();
webSocketServer.run();
