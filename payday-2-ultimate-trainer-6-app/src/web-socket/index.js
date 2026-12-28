import { ref } from "vue";

import { useAppStore } from "@/stores/app";
import { useMainStore } from "@/stores/main";
import { useCallStore } from "@/stores/calls";
import { useSettingsStore } from "@/stores/settings";
import { useAddonsStore } from "@/stores/addons";
import { useMissionStore } from "@/stores/mission";
import { useSpawnStore } from "@/stores/spawn";

let ws = null;
let authToken = null;
const connected = ref(false);

export function captureAuthToken() {
    const fragment = new URLSearchParams(window.location.hash.slice(1));
    const token = fragment.get("token");

    if (token && /^[a-f0-9]{64}$/i.test(token)) {
        authToken = token;
        window.history.replaceState(null, "", `${window.location.pathname}${window.location.search}`);
    }

    return Boolean(authToken);
}

async function ensureAuthToken() {
    if (authToken || captureAuthToken()) return true;

    try {
        const response = await fetch("/.auth-token", { cache: "no-store" });
        if (!response.ok) return false;
        const token = (await response.text()).trim();
        if (!/^[a-f0-9]{64}$/i.test(token)) return false;
        authToken = token;
        return true;
    } catch (error) {
        return false;
    }
}

export function getWebSocket() {
    return ws;
}

export async function createWebSocket(options) {
    const appStore = useAppStore();
    const mainStore = useMainStore();
    const callStore = useCallStore();
    const settingsStore = useSettingsStore();
    const addonsStore = useAddonsStore();
    const missionStore = useMissionStore();
    const spawnStore = useSpawnStore();

    if (!await ensureAuthToken()) {
        if (options.connectionErrorCallback) {
            options.connectionErrorCallback();
        }
        return;
    }

    const url = `ws://${options.host}:${options.port}`;
    ws = new WebSocket(url, [`ut-auth.${authToken}`]);

    ws.addEventListener("open", () => {
        connected.value = true;
        options.connectionErrorCallback = null;

        setTimeout(() => {
            options.router.push({ name: "home" });
        }, 500);
    });

    ws.addEventListener("error", () => {
        if (options.connectionErrorCallback) {
            options.connectionErrorCallback();
        }
    });

    ws.addEventListener("close", () => {
        connected.value = false;
        ws = null;
        options.router.push({ name: "connect" });
        mainStore.$reset();
        callStore.$reset();
        settingsStore.$reset();
        addonsStore.$reset();
        missionStore.$reset();
        spawnStore.$reset();
    });

    ws.addEventListener("message", (messageEvent) => {
        let message;
        try {
            message = JSON.parse(messageEvent.data);
        } catch (error) {
            ws.close(1007, "Malformed server message");
            return;
        }

        const { type, data } = message;

        switch (type) {
            case "store": {
                const { name, state } = data;
                switch (name) {
                    case "addons": {
                        addonsStore.setState(state);
                        break;
                    }
                    case "main": {
                        mainStore.setState(state);
                        break;
                    }
                    case "mission": {
                        missionStore.setState(state);
                        break;
                    }
                    case "settings": {
                        settingsStore.setState(state);
                        break;
                    }
                    case "spawn": {
                        spawnStore.setState(state);
                        break;
                    }
                }
                break;
            }
            case "game-crash-log": {
                setTimeout(() => appStore.gameCrashLog = data, 500);
                break;
            }
        }
    });
}

export function closeWebSocket() {
    if (ws) {
        ws.close();
    }
}

export function webSocketConnected() {
    return connected.value;
}
