local rootPath = ModPath:gsub("\\", "/")
rootPath = rootPath:gsub("/$", "")

local modPath = rootPath .. "/payday-2-ultimate-trainer-6-mod"

log("[UT6] coresetup hook entered; ModPath=" .. tostring(ModPath) .. " RequiredScript=" .. tostring(RequiredScript))

local function safe_dofile(path)
    local ok, err = pcall(dofile, path)
    if not ok then
        log("[UT6] ERROR loading: " .. path .. " -> " .. tostring(err))
    end
end

dofile(modPath .. "/libraries/base64.lua")

dofile(modPath .. "/classes/UT.lua")

dofile(modPath .. "/classes/Build.lua")
dofile(modPath .. "/classes/CarryStacker.lua")
dofile(modPath .. "/classes/GameUtility.lua")
dofile(modPath .. "/classes/Hook.lua")
dofile(modPath .. "/classes/Keybind.lua")
dofile(modPath .. "/classes/Log.lua")
dofile(modPath .. "/classes/Spawn.lua")
dofile(modPath .. "/classes/Utility.lua")

UT_APP_URL = "http://127.0.0.1:1140"
UT_SERVER_URL = "http://127.0.0.1:1139"
UT_CONTROL_SERVER_URL = "http://127.0.0.1:1141"
UT_CALLS_REQUESTS_PER_SECOND = 10
UT_LOG_LEVEL = UT.Log.INFO

dofile(modPath .. "/config.lua")

if UT_DEV then
    dofile(modPath .. "/classes/Dev.lua")
end

UT.rootPath = rootPath
UT.modPath = modPath

log("[UT6] coresetup before UT:init")
UT:init()
log("[UT6] coresetup after UT:init")

Hooks:Add("SetupOnQuit", "UltimateTrainer7StopServer", function()
    log("[UT7] SetupOnQuit received")
    UT:stopServer()
end)
