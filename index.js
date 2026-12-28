const childProcess = require("child_process")
const crypto = require("crypto");
const fs = require("fs/promises");
const fsSync = require("fs");
const http = require("http");
const path = require("path");
const util = require("util");

const exec = util.promisify(childProcess.exec);
// The stable runtime directory is intentionally version-independent so future
// Node upgrades do not require changes throughout the launch chain.
const bundledRuntimePath = path.join(__dirname, ".node-runtime", "current");
const bundledNodePath = path.join(bundledRuntimePath, "node.exe");
const bundledNpmPath = path.join(bundledRuntimePath, "npm.cmd");
const host = "127.0.0.1";
const runningChildren = new Set();
let shuttingDown = false;
let controlServer = null;
let gameExitMonitor = null;
let gameExitCheckRunning = false;

function startChild(executable, args, options = {}) {
    const child = childProcess.spawn(executable, args, {
        ...options,
        windowsHide: true,
        stdio: "ignore"
    });
    runningChildren.add(child);
    child.once("exit", () => runningChildren.delete(child));
    child.once("error", error => console.error(`Child process failed: ${error.message}`));
    return child;
}

function emergencyCleanup() {
    for (const child of runningChildren) {
        if (!child.killed) {
            try { child.kill(); } catch (error) { }
        }
    }
    for (const file of [
        path.join(__dirname, ".app-url"),
        path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist", ".auth-token")
    ]) {
        try { fsSync.rmSync(file, { force: true }); } catch (error) { }
    }
}

async function shutdown(exitCode = 0) {
    if (shuttingDown) return;
    shuttingDown = true;
    for (const child of runningChildren) {
        if (!child.killed) child.kill();
    }
    if (controlServer) {
        controlServer.close();
        if (typeof controlServer.closeAllConnections === "function") {
            controlServer.closeAllConnections();
        }
        controlServer = null;
    }
    if (gameExitMonitor) {
        clearInterval(gameExitMonitor);
        gameExitMonitor = null;
    }
    await Promise.allSettled([
        fs.rm(path.join(__dirname, ".app-url"), { force: true }),
        fs.rm(path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist", ".auth-token"), { force: true })
    ]);
    process.exit(exitCode);
}

async function getNodeCommand() {
    try {
        await fs.access(bundledNodePath);
        return `"${bundledNodePath}"`;
    } catch (error) {
        return "node";
    }
}

async function getNpmCommand() {
    try {
        await fs.access(bundledNpmPath);
        return `"${bundledNpmPath}"`;
    } catch (error) {
        return "npm";
    }
}

async function getNodePathPrefix() {
    try {
        await fs.access(bundledNodePath);
        return path.dirname(bundledNodePath);
    } catch (error) {
        return null;
    }
}

async function getEnv() {
    const data = await fs.readFile(path.join(__dirname, ".env"), { encoding: "utf-8" });

    return data
        .split(/\r?\n/)
        .map(element => element.trim())
        .filter(element => element && !element.startsWith("#"))
        .reduce((acc, element) => {
            const separatorIndex = element.indexOf("=");

            if (separatorIndex === -1) {
                return acc;
            }

            const key = element.slice(0, separatorIndex).trim();
            const value = element.slice(separatorIndex + 1).trim();

            return key ? { ...acc, [key]: value } : acc;
        }, {});
}

async function copyFileIfMissing(source, destination) {
    try {
        await fs.access(destination);
    } catch (error) {
        await fs.copyFile(source, destination);
    }
}

async function install() {
    console.log("--- INSTALLATION ---\n");
    const npmCommand = await getNpmCommand();
    const nodePathPrefix = await getNodePathPrefix();
    const execOptions = nodePathPrefix
        ? { env: { ...process.env, PATH: `${nodePathPrefix};${process.env.PATH}` } }
        : undefined;

    process.stdout.write("Creating environment file...");

    await copyFileIfMissing(path.join(__dirname, ".env.example"), path.join(__dirname, ".env"));

    process.stdout.write(" OK\n");

    process.stdout.write("Creating config file...");

    await copyFileIfMissing(path.join(__dirname, "payday-2-ultimate-trainer-6-mod", "config.lua.example"), path.join(__dirname, "payday-2-ultimate-trainer-6-mod", "config.lua"));

    process.stdout.write(" OK\n");

    process.stdout.write("Installing project (http-server)...");

    await exec(["cd", `"${__dirname}"`, "&&", npmCommand, "ci"].join(" "), execOptions);

    process.stdout.write(" OK\n");

    process.stdout.write("Installing application...");

    await exec(["cd", `"${path.join(__dirname, "payday-2-ultimate-trainer-6-app")}"`, "&&", npmCommand, "ci"].join(" "), execOptions);

    process.stdout.write(" OK\n");

    process.stdout.write("Building application...");

    await exec(["cd", `"${path.join(__dirname, "payday-2-ultimate-trainer-6-app")}"`, "&&", npmCommand, "run", "build"].join(" "), execOptions);

    process.stdout.write(" OK\n");

    process.stdout.write("Installing server...");

    await exec(["cd", `"${path.join(__dirname, "payday-2-ultimate-trainer-6-server")}"`, "&&", npmCommand, "ci"].join(" "), execOptions);

    process.stdout.write(" OK\n");

    process.stdout.write("Creating install status file...");

    await fs.writeFile(path.join(__dirname, "installed"), "w");

    process.stdout.write(" OK\n\n");

    console.log("Successfully installed!");
}

async function run() {
    console.log("--- RUN ---\n");

    try {
        await fs.readFile(path.join(__dirname, "installed"));
    } catch (error) {
        throw new Error("The project is not installed.\nPlease install it following the instructions.");
    }

    const env = await getEnv();
    const nodeCommand = await getNodeCommand();
    const nodeExecutable = nodeCommand.replace(/^"|"$/g, "");
    const watchdogPath = path.join(__dirname, "runtime", "parent-watchdog.js");
    const childEnvironment = {
        ...process.env,
        TRAINER_LAUNCHER_PID: String(process.pid),
        TRAINER_ROOT: __dirname
    };
    const webSocketAuthToken = crypto.randomBytes(32).toString("hex");
    const applicationUrl = `http://${host}:${env.APP_PORT}/#token=${webSocketAuthToken}`;
    const controlServerPort = Number(env.CONTROL_SERVER_PORT || Number(env.APP_PORT) + 1);
    const serverExecOptions = {
        env: {
            ...childEnvironment,
            WEB_SOCKET_AUTH_TOKEN: webSocketAuthToken,
            APP_ORIGIN: `http://${host}:${env.APP_PORT}`
        }
    };

    await fs.writeFile(path.join(__dirname, ".app-url"), applicationUrl, { encoding: "utf8" });
    await fs.writeFile(
        path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist", ".auth-token"),
        webSocketAuthToken,
        { encoding: "utf8" }
    );

    controlServer = http.createServer((request, response) => {
        const requestUrl = new URL(request.url, `http://${host}:${controlServerPort}`);
        const expected = Buffer.from(webSocketAuthToken);
        const received = Buffer.from(requestUrl.searchParams.get("token") || "");
        const authenticated = expected.length === received.length
            && crypto.timingSafeEqual(expected, received);

        if (!["GET", "POST"].includes(request.method) || requestUrl.pathname !== "/shutdown") {
            response.writeHead(404);
            response.end();
            return;
        }
        if (!authenticated) {
            response.writeHead(401);
            response.end();
            return;
        }

        response.writeHead(204);
        response.end();
        setTimeout(() => shutdown(0), 50);
    });
    await new Promise((resolve, reject) => {
        controlServer.once("error", reject);
        controlServer.listen(controlServerPort, host, resolve);
    });

    startChild(nodeExecutable, ["--require", watchdogPath, path.join(__dirname, "payday-2-ultimate-trainer-6-server", "src", "index.js")], serverExecOptions);
    startChild(nodeExecutable, [
        "--require", watchdogPath,
        path.join(__dirname, "node_modules", "http-server", "bin", "http-server"),
        "--port", env.APP_PORT,
        "-a", host,
        "-c-1",
        "--proxy", `http://${host}:${env.APP_PORT}?`,
        path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist")
    ], { env: childEnvironment });

    gameExitMonitor = setInterval(async () => {
        if (gameExitCheckRunning || shuttingDown) return;
        gameExitCheckRunning = true;
        try {
            if (!await isPaydayRunning()) await shutdown(0);
        } finally {
            gameExitCheckRunning = false;
        }
    }, 10000);

    console.log("Server & application running...\n");

    console.log("Application URL:");
    console.log(`${applicationUrl} (from this computer)`);

    console.log("\nThis window will close automatically when PAYDAY exits.");
    console.log("You can also close it manually to stop the trainer servers.");
}

async function stop() {
    const applicationUrl = await fs.readFile(path.join(__dirname, ".app-url"), { encoding: "utf8" });
    const token = new URL(applicationUrl).hash.match(/(?:^#|&)token=([a-f0-9]{64})(?:&|$)/i)?.[1];
    if (!token) throw new Error("No valid running trainer token was found.");
    const env = await getEnv();
    const controlServerPort = Number(env.CONTROL_SERVER_PORT || Number(env.APP_PORT) + 1);

    await new Promise((resolve, reject) => {
        const request = http.request({
            host,
            port: controlServerPort,
            path: `/shutdown?token=${token}`,
            method: "POST"
        }, response => {
            response.resume();
            response.once("end", () => response.statusCode === 204
                ? resolve()
                : reject(new Error(`Shutdown request failed with status ${response.statusCode}.`)));
        });
        request.setTimeout(2000, () => request.destroy(new Error("Shutdown request timed out.")));
        request.once("error", reject);
        request.end();
    });
}

async function isPaydayRunning() {
    return new Promise(resolve => {
        childProcess.execFile("tasklist.exe", [
            "/FI", "IMAGENAME eq payday2_win32_release.exe",
            "/FO", "CSV",
            "/NH"
        ], { windowsHide: true }, (error, stdout) => {
            resolve(!error && /payday2_win32_release\.exe/i.test(stdout));
        });
    });
}

async function test() {
    console.log("--- TEST ---\n");
    console.log("You must close this window before using the mod!\n");
    const nodeCommand = await getNodeCommand();

    process.stdout.write("Checking Node.js version...");

    process.stdout.write(String(process.version).startsWith("v24") ? " OK\n" : ` ${process.version} (could be incompatible)\n`);

    process.stdout.write("Checking installation status...");

    try {
        await fs.readFile(path.join(__dirname, "installed"));
    } catch (error) {
        throw new Error("The project is not installed.\nPlease install it following the instructions.");
    }

    process.stdout.write(" OK\n");

    const env = await getEnv();
    const testWebSocketAuthToken = crypto.randomBytes(32).toString("hex");

    const tests = [
        {
            message: "Testing application web server...",
            command: [nodeCommand, `"${path.join(__dirname, "node_modules", "http-server", "bin", "http-server")}"`, "--port", env.APP_PORT, "-a", host, "-c-1", "--proxy", `"http://${host}:${env.APP_PORT}?"`, `"${path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist")}"`].join(" ")
        },
        {
            message: "Testing server...",
            command: [nodeCommand, `"${path.join(__dirname, "payday-2-ultimate-trainer-6-server", "src", "index.js")}"`].join(" "),
            execOptions: {
                env: {
                    ...process.env,
                    WEB_SOCKET_AUTH_TOKEN: testWebSocketAuthToken,
                    APP_ORIGIN: `http://${host}:${env.APP_PORT}`
                }
            }
        }
    ];

    for (const test of tests) {
        process.stdout.write(test.message);

        const result = {};
        childProcess.exec(test.command, test.execOptions, function (error, stdout, stderr) {
            result.error = error;
            result.stdout = stdout;
            result.stderr = stderr;
        });

        await new Promise(resolve => setTimeout(resolve, 5000));

        if (result.error) {
            throw new Error(`${result.stdout}\n${result.stderr}`);
        }

        process.stdout.write(" OK\n");
    }

    console.log("\nAll tests passed!\nYou can now close this window.");
}

async function main() {
    // Prevent window from closing
    const keepAlive = setInterval(() => { }, 60000);

    console.log("PAYDAY 2 - Ultimate Trainer 6 Fork 2026-07\n");

    if (process.platform !== "win32") {
        throw new Error("Platform not supported.");
    }

    if (process.argv.length !== 3) {
        throw new Error("Invalid arguments.");
    }

    switch (process.argv[2]) {
        case "install": {
            await install();
            break;
        }
        case "run": {
            await run();
            break;
        }
        case "test": {
            await test();
            break;
        }
        case "stop": {
            await stop();
            clearInterval(keepAlive);
            break;
        }
        default: {
            throw new Error("Invalid command.");
        }
    }
}

process.once("SIGINT", () => shutdown(0));
process.once("SIGTERM", () => shutdown(0));
process.once("SIGHUP", () => shutdown(0));
process.once("exit", emergencyCleanup);

main().catch(error => {
    console.error("\n\nAn error has occurred:\n");

    if (error.message) {
        console.error(error.message);
    } else if (error.stdout || error.stderr) {
        console.error(error.stdout, error.stderr);
    } else {
        console.error(error);
    }
});
