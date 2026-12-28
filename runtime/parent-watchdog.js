const fs = require("fs");
const path = require("path");

const parentPid = Number(process.env.TRAINER_LAUNCHER_PID);
const trainerRoot = process.env.TRAINER_ROOT;

if (Number.isInteger(parentPid) && parentPid > 0 && trainerRoot) {
    const timer = setInterval(() => {
        try {
            process.kill(parentPid, 0);
        } catch (error) {
            for (const file of [
                path.join(trainerRoot, ".app-url"),
                path.join(trainerRoot, "payday-2-ultimate-trainer-6-app", "dist", ".auth-token")
            ]) {
                try { fs.rmSync(file, { force: true }); } catch (removeError) { }
            }
            process.exit(0);
        }
    }, 500);
    timer.unref();
}
