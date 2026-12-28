const childProcess = require("child_process")
const crypto = require("crypto");
const fs = require("fs/promises");
const os = require("os");
const path = require("path");
const util = require("util");

const exec = util.promisify(childProcess.exec);
// The stable runtime directory is intentionally version-independent so future
// Node upgrades do not require changes throughout the launch chain.
const bundledRuntimePath = path.join(__dirname, ".node-runtime", "current");
const bundledNodePath = path.join(bundledRuntimePath, "node.exe");
const bundledNpmPath = path.join(bundledRuntimePath, "npm.cmd");
const host = "127.0.0.1";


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
    const npmCommand = await getNpmCommand();
    const nodePathPrefix = await getNodePathPrefix();
    const execOptions = nodePathPrefix
        ? { env: { ...process.env, PATH: `${nodePathPrefix};${process.env.PATH}` } }
        : undefined;
    const webSocketAuthToken = crypto.randomBytes(32).toString("hex");
    const applicationUrl = `http://${host}:${env.APP_PORT}/#token=${webSocketAuthToken}`;
    const serverEnv = {
        ...(execOptions ? execOptions.env : process.env),
        WEB_SOCKET_AUTH_TOKEN: webSocketAuthToken,
        APP_ORIGIN: `http://${host}:${env.APP_PORT}`
    };

    exec(["cd", `"${path.join(__dirname, "payday-2-ultimate-trainer-6-server")}"`, "&&", npmCommand, "run", "start"].join(" "), { env: serverEnv });

    exec([nodeCommand, `"${path.join(__dirname, "node_modules", "http-server", "bin", "http-server")}"`, "--port", env.APP_PORT, "--proxy", `"http://127.0.0.1:${env.APP_PORT}?"`, `"${path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist")}"`].join(" "), execOptions);

    console.log("Server & application running...\n");

    console.log("Application URL:");

    let networkInterfaces = Object.values(os.networkInterfaces()).flat(1);
    networkInterfaces = networkInterfaces.filter(networkInterface => ["IPv4", 4].includes(networkInterface.family));
    networkInterfaces.sort((a, b) => a.internal < b.internal ? 1 : -1);

    for (const networkInterface of networkInterfaces) {
        console.log(`http://${networkInterface.address}:${env.APP_PORT}/#token=${webSocketAuthToken} (from ${networkInterface.internal ? "this computer" : "local network"})`);
    }

    console.log("\nClose this window before restarting the game.");
}

async function test() {
    console.log("--- TEST ---\n");
    console.log("You must close this window before using the mod!\n");
    const nodeCommand = await getNodeCommand();
    const npmCommand = await getNpmCommand();
    const nodePathPrefix = await getNodePathPrefix();
    const execOptions = nodePathPrefix
        ? { env: { ...process.env, PATH: `${nodePathPrefix};${process.env.PATH}` } }
        : undefined;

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
            command: [nodeCommand, `"${path.join(__dirname, "node_modules", "http-server", "bin", "http-server")}"`, "--port", env.APP_PORT, "--proxy", `"http://127.0.0.1:${env.APP_PORT}?"`, `"${path.join(__dirname, "payday-2-ultimate-trainer-6-app", "dist")}"`].join(" ")
        },
        {
            message: "Testing server...",
            command: ["cd", `"${path.join(__dirname, "payday-2-ultimate-trainer-6-server")}"`, "&&", npmCommand, "run", "start"].join(" "),
            execOptions: {
                env: {
                    ...(execOptions ? execOptions.env : process.env),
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
    setInterval(() => { }, 60000);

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
        default: {
            throw new Error("Invalid command.");
        }
    }
}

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
