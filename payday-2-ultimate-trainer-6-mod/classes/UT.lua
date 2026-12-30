UT = {}

UT.maxInteger = math.huge

UT.rootPath = nil
UT.modPath = nil
UT.gameContext = nil
UT.lastCallClock = 0
UT.environment = nil
UT.initialEnvironment = nil
UT.enableNoClip = false
UT.noClipSpeed = nil
UT.playerUnitAliveEventTriggered = false
UT.carryVerifyDisabled = false
UT.sawLimitationNotifiedLevelId = nil
UT.sawDeviceDeniedLevels = {
    jolly = true
}
UT.unlimitedEquipmentConsumableSpecials = {
    plates = true,
    saw = true
}

-- Keep exclusions narrow and evidence-based. The entries below are boss,
-- special, or mission-scripted variants without a reliable generic special tag.
UT.hostileEnemyExclusions = {
    character = {
        shadow_spooc = "special enemy without special tag",
        triad_boss = "scripted boss",
        triad_boss_no_armor = "scripted boss",
        deep_boss = "scripted boss",
        mobster_boss = "scripted boss",
        biker_boss = "scripted boss",
        chavez_boss = "scripted boss",
        hector_boss = "scripted boss",
        hector_boss_no_armor = "scripted boss",
        drug_lord_boss = "scripted boss",
        drug_lord_boss_stealth = "scripted boss",
        old_hoxton_mission = "scripted rescue NPC"
    },
    level = {
        -- example_level = "scripted combat sequence; verify before enabling"
    }
}

UT.xRayEnabled = false
UT.preventAlarmTriggeringEnabled = false
UT.subdueOnAlertEnabled = false
UT.subdueOnDetectionEnabled = false
UT.subdueOnSuspicionEnabled = false
UT.subdueAggressiveEnemiesOnSightEnabled = false
UT.killUnsubduableAggressiveEnemiesOnSightEnabled = false
UT.killUnsubduableAggressiveEnemyIntentLog = {}
UT.invisiblePlayerEnabled = false
UT.noClipEnabled = false
UT.disableAIEnabled = false
UT.disablePoliceTruckTurretsEnabled = false
UT.disableCamerasEnabled = false
UT.removeTeamAIEnabled = false
UT.suspendPointOfNoReturnTimerEnabled = false
UT.unlimitedPagersEnabled = false
UT.autoAnswerPagersEnabled = false
UT.instantDrillingEnabled = false
UT.noCivilianKillPenaltyEnabled = false
UT.escortNpcSpeedMultiplierEnabled = false
UT.escortNpcSpeedMultiplier = 2

UT.settings = {}
UT.backup = {}
UT.spawnedVehicleUnits = {}
UT.invisibleWalls = {}
UT.interactions = {}
UT.vehicles = {}
UT.pendingDetectionSurrenders = {}
UT.pendingPoliceSurrenderCompletions = {}
UT.loggedPoliceSurrenderCompletionStages = {}
UT.loggedPoliceSurrenderCompletionSkips = {}
UT.loggedPoliceSurrenderBreakHolds = {}
UT.loggedCivilianSubdueStageZero = {}
UT.loggedCivilianAlarmActions = {}
UT.cameraDetectionIntervals = {}
UT.wasInHeist = false
UT.subdueSoundBuffer = nil
UT.subdueSoundLastPlayedAt = nil
UT.subdueSoundCooldownSeconds = 1.5
UT.subdueSoundUnavailableLogged = false
UT.subdueSoundMissingLogged = false
UT.subdueSoundXAudioInitialized = false

UT.addons = {}

-- These ordinary enemy definitions intentionally have no character-tweak
-- surrender preset. Keeping this part of the predicate positive prevents a
-- newly added scripted character with no surrender preset from becoming a
-- kill target until it has been verified safe.
UT.unsubduableAggressiveEnemyCopTypes = {
    security_undominatable = true,
    mute_security_undominatable = true,
    gangster = true,
    biker = true,
    triad = true,
    mobster = true,
    bolivian = true,
    bolivian_indoors = true,
    bolivian_indoors_mex = true
}

-- Standard specials are intentional targets. Most carry the generic special
-- tag; this list covers variants whose base tag is absent or inconsistent.
UT.unsubduableAggressiveEnemySpecialCopTypes = {
    shield = true,
    marshal_shield = true,
    tank = true,
    tank_hw = true,
    tank_medic = true,
    tank_mini = true,
    spooc = true,
    taser = true,
    medic = true,
    sniper = true,
    heavy_swat_sniper = true,
    marshal_marksman = true
}

UT.unsubduableAggressiveEnemyBossCopTypes = {
    captain = true,
    phalanx_minion = true,
    phalanx_vip = true
}

function UT:init()
    UT:loadSettings()
    UT:loadAddons()
    UT:initializeSubdueSound()

    local content = UT.Utility:readFile(UT.modPath .. "/data/invisible-walls.json")
    if content then
        UT.invisibleWalls = UT.Utility:jsonDecode(content)
    end

    local content = UT.Utility:readFile(UT.modPath .. "/data/interactions.json")
    if content then
        UT.interactions = UT.Utility:jsonDecode(content)
    end

    local content = UT.Utility:readFile(UT.modPath .. "/data/vehicles.json")
    if content then
        UT.vehicles = UT.Utility:jsonDecode(content)
    end

    if not UT:getSetting("enable-hide-ultimate-trainer-button") then
        UT:loadUltimateTrainerMenuButton()
    end

    UT.Keybind:init()
end

function UT:update()
    local gameContext = UT:getGameContext()
    if not UT.gameContext or not UT.Utility:tableCompare(gameContext, UT.gameContext) then
        local previousLevelId = UT.gameContext and UT.gameContext.levelId
        if gameContext.isInHeist and gameContext.levelId and gameContext.levelId ~= previousLevelId then
            UT.Log:info("[game-context] level-loaded: " .. tostring(gameContext.levelId))
        end
        UT.gameContext = gameContext
        UT:sendGameContext()
    end

    if UT.Utility:getClock() - UT.lastCallClock >= 1 / UT_CALLS_REQUESTS_PER_SECOND then
        UT:requestCalls()
    end

    local isInHeist = UT.GameUtility:isInHeist()
    if UT.wasInHeist and not isInHeist then
        UT:clearPendingSubdueCallbacks()
    end
    UT.wasInHeist = isInHeist

    if UT.GameUtility:isInGame() then
        if isInHeist then
            if UT.GameUtility:isPlayerUnitAlive() then
                if not UT.playerUnitAliveEventTriggered then
                    UT:playerUnitAliveEvent()
                end

                if UT.enableNoClip then
                    UT:updateNoClip(UT.noClipSpeed)
                end
            else
                UT.playerUnitAliveEventTriggered = false
            end

            if UT.environment then
                if UT:getEnvironment() ~= UT.environment then
                    UT:setEnvironment(UT.environment)
                end
            end

            if UT.enableDisableAI then
                UT:disableAI()
            end

            if UT.disableCamerasEnabled then
                UT:disableCameras()
            end

            if UT.Build.pickedUnit then
                UT.Build:drawPickedUnit()
            end
        else
            UT.playerUnitAliveEventTriggered = false
            UT.sawLimitationNotifiedLevelId = nil
        end
    else
        UT.playerUnitAliveEventTriggered = false
        UT.sawLimitationNotifiedLevelId = nil
    end

    UT.Keybind:update()

    local addons = UT:getPersistAddons()
    for index, addon in pairs(addons) do
        if addon.enable and addon.code then
            UT.Utility:evaluateCode(addon.code)
        end
    end
end

function UT:clearPendingSubdueCallbacks()
    UT.pendingDetectionSurrenders = {}
    UT.pendingPoliceSurrenderCompletions = {}
    UT.loggedPoliceSurrenderCompletionStages = {}
    UT.loggedPoliceSurrenderCompletionSkips = {}
    UT.loggedPoliceSurrenderBreakHolds = {}
    UT.loggedCivilianSubdueStageZero = {}
    UT.loggedCivilianAlarmActions = {}
end

function UT:loadUltimateTrainerMenuButton()
    local packageManagerMetaTable = getmetatable(PackageManager)
    local packageManagerScriptData = packageManagerMetaTable.script_data

    packageManagerMetaTable.script_data = function(self, typeId, pathId, ...)
        local data = packageManagerScriptData(self, typeId, pathId, ...)

        if typeId == Idstring("menu") and (pathId == Idstring("gamedata/menus/start_menu") or pathId == Idstring("gamedata/menus/pause_menu")) then
            table.insert(data[1][2], 1, {
                name = "ut_open_app",
                text_id = "ultimate_trainer",
                help_id = "ultimate_trainer",
                callback = "ut_open_app",
                font = "fonts/font_medium_shadow_mf",
                _meta = "item"
            })

            table.insert(data[1][2], 2, {
                name = "ut_divider_open_app",
                type = "MenuItemDivider",
                size = 15,
                no_text = true,
                _meta = "item"
            })
        end

        return data
    end
end

function UT:openApp()
    local applicationUrl = UT.Utility:readFile(UT.rootPath .. "/.app-url")
    managers.network.account:overlay_activate("url", applicationUrl or UT_APP_URL)
end

function UT:getNodeCommand()
    local rootPath = UT.rootPath:gsub("/", "\\")
    local bundledNodePath = rootPath .. "\\.node-runtime\\current\\node.exe"
    if UT.Utility:fileExists(bundledNodePath) then
        return "\"" .. bundledNodePath .. "\""
    end
    return "node"
end

function UT:runServer()
    local rootPath = UT.rootPath:gsub("/", "\\")
    os.execute("start \"\" /B " .. UT:getNodeCommand() .. " \"" .. rootPath .. "\\index.js\" run")
end

function UT:runTest()
    local rootPath = UT.rootPath:gsub("/", "\\")
    os.execute("start \"\" /B " .. UT:getNodeCommand() .. " \"" .. rootPath .. "\\index.js\" test & pause >nul")
end

function UT:stopServer()
    local applicationUrl = UT.Utility:readFile(UT.rootPath .. "/.app-url")
    local token = applicationUrl and string.match(applicationUrl, "token=([a-fA-F0-9]+)")
    if token then
        log("[UT7] Requesting trainer server shutdown")
        dohttpreq(UT_CONTROL_SERVER_URL .. "/shutdown?token=" .. token, function() end)
    end
end

function UT:requestCalls()
    local url = UT_SERVER_URL .. "/get-calls"
    local callback = function(data)
        if not data then
            return
        end
        local calls = UT.Utility:jsonDecode(data)
        if not calls or UT.Utility:isEmptyTable(calls) then
            return
        end
        for index, call in pairs(calls) do
            UT.Log:debug(UT.Utility:jsonEncode(call))
            UT.Utility:callFunction(unpack(call))
        end
    end
    UT.Utility:httpRequest(url, callback)
    UT.lastCallClock = UT.Utility:getClock()
end

function UT:loadSettings()
    local content = UT.Utility:readFile(UT.rootPath .. "/settings.json")
    if content then
        UT.settings = UT.Utility:jsonDecode(content)
    end
end

function UT:getSetting(name)
    return UT.settings[name]
end

function UT:loadAddons()
    local content = UT.Utility:readFile(UT.rootPath .. "/addons.json")
    if content then
        local data = UT.Utility:jsonDecode(content)
        UT.addons = data.addons
    end
end

function UT:getAddonsByType(type)
    local addons = {}
    for index, addon in pairs(UT.addons) do
        if addon.type == type then
            UT.Utility:tableInsert(addons, addon)
        end
    end
    return addons
end

function UT:getKeybindAddons()
    return UT:getAddonsByType("keybind")
end

function UT:getHookAddons()
    return UT:getAddonsByType("hook")
end

function UT:getPersistAddons()
    return UT:getAddonsByType("persist")
end

function UT:getKeybindAddon(addonId)
    local addons = UT:getKeybindAddons()
    for index, addon in pairs(addons) do
        if addon.id == addonId then
            return addon
        end
    end
    return nil
end

function UT:runKeybindAddon(addonId)
    local addon = UT:getKeybindAddon(addonId)
    if addon and addon.enable and addon.code then
        UT.Utility:evaluateCode(addon.code)
    end
end

function UT:runHookAddons(hookId)
    local addons = UT:getHookAddons()
    for index, addon in pairs(addons) do
        if UT.Utility:toLowerCase(addon.hookId) == UT.Utility:toLowerCase(hookId) and addon.enable and addon.code then
            UT.Utility:evaluateCode(addon.code)
        end
    end
end

function UT:getGameContext()
    local isInHeist = UT.GameUtility:isInHeist()
    local levelId = isInHeist and Global.game_settings and Global.game_settings.level_id or nil
    return {
        levelId = levelId,
        sawDevicePlacementBlocked = levelId and UT.sawDeviceDeniedLevels[levelId] or false,
        isInBootup = UT.GameUtility:isInBootup(),
        isInMainMenu = UT.GameUtility:isInMainMenu(),
        isInGame = UT.GameUtility:isInGame(),
        isInHeist = isInHeist,
        isPlaying = UT.GameUtility:isPlaying(),
        isInCustody = UT.GameUtility:isInCustody(),
        isAtEndGame = UT.GameUtility:isAtEndGame(),
        isServer = UT.GameUtility:isServer(),
        isTeamAIEnabled = UT.GameUtility:isTeamAIEnabled()
    }
end

function UT:sendMessage(type, data)
    local message = { type = type, data = data }
    local body = UT.Utility:base64Encode(UT.Utility:jsonEncode(message))
    local queryString = UT.Utility:buildQueryString({ body = body })
    local url = UT_SERVER_URL .. "/send-message?" .. queryString
    UT.Utility:httpRequest(url)
end

function UT:sendGameContext()
    UT:sendMessage("game-context", UT:getGameContext())
end

function UT:sendLoadedVehicles()
    local loadedVehicles = {}

    for id, unitId in pairs(UT.vehicles) do
        if UT.GameUtility:isUnitLoaded(UT.GameUtility:idString(unitId)) then
            table.insert(loadedVehicles, id)
        end
    end

    if UT.Utility:isEmptyTable(loadedVehicles) then
        return
    end

    UT:sendMessage("loaded-vehicles", loadedVehicles)
end

function UT:sendGamePaused(value)
    UT:sendMessage("game-paused", value)
end

function UT:sendStorePropertyValue(storeName, propertyName, propertyValue)
    local data = { storeName = storeName, propertyName = propertyName, propertyValue = propertyValue }
    UT:sendMessage("store-property-value", data)
end

function UT:gameEnterEvent()
    UT:sendLoadedVehicles()
end

function UT:heistEnterEvent()
    UT.initialEnvironment = UT:getEnvironment()
end

function UT:playerUnitAliveEvent()
    UT.playerUnitAliveEventTriggered = true

    local levelId = Global.game_settings and Global.game_settings.level_id
    if levelId and UT.sawDeviceDeniedLevels[levelId] and UT.sawLimitationNotifiedLevelId ~= levelId then
        UT.sawLimitationNotifiedLevelId = levelId
        managers.system_menu:show({
            id = "ultimate_trainer_saw_limitation",
            title = managers.localization:text("ultimate_trainer_saw_limitation_title"),
            text = managers.localization:text("ultimate_trainer_saw_limitation_jolly"),
            button_list = {
                {
                    text = managers.localization:text("dialog_ok"),
                    is_cancel_button = true
                }
            }
        })
    end

    if UT:getSetting("enable-god-mode") then
        UT:setGodMode(true)
    else
        if UT.GameUtility:getPlayerUnit():character_damage():god_mode() then
            UT:setGodMode(false)
        end
    end
    if UT:getSetting("enable-no-fall-damage") then
        UT:setNoFallDamage(true)
    end
    if UT:getSetting("enable-infinite-stamina") then
        UT:setInfiniteStamina(true)
    end
    if UT:getSetting("enable-can-run-directional") then
        UT:setCanRunDirectional(true)
    end
    if UT:getSetting("enable-can-run-with-any-bag") then
        UT:setCanRunWithAnyBag(true)
    end
    if UT:getSetting("enable-instant-mask-on") then
        UT:setInstantMaskOn(true)
    end
    if UT:getSetting("enable-no-carry-cooldown") then
        UT:setNoCarryCooldown(true)
    end
    if UT:getSetting("enable-no-flashbangs") then
        UT:setNoFlashbangs(true)
    end
    if UT:getSetting("enable-instant-interaction") then
        UT:setInstantInteraction(true)
    end
    if UT:getSetting("enable-instant-deployment") then
        UT:setInstantDeployment(true)
    end
    if UT:getSetting("enable-unlimited-equipment") then
        UT:setUnlimitedEquipment(true)
    end
    if UT:getSetting("enable-instant-weapon-swap") then
        UT:setInstantWeaponSwap(true)
    end
    if UT:getSetting("enable-instant-weapon-reload") then
        UT:setInstantWeaponReload(true)
    end
    if UT:getSetting("enable-no-weapon-recoil") then
        UT:setNoWeaponRecoil(true)
    end
    if UT:getSetting("enable-no-weapon-spread") then
        UT:setNoWeaponSpread(true)
    end
    if UT:getSetting("enable-shoot-through-walls") then
        UT:setShootThroughWalls(true)
    end
    if UT:getSetting("enable-unlimited-ammo") then
        UT:setUnlimitedAmmo(true)
    end
    if UT:getSetting("enable-no-slow-motion") then
        UT:setNoSlowMotion(true)
    end
    if UT:getSetting("enable-move-speed-multiplier") and UT:getSetting("move-speed-multiplier") then
        UT:setMoveSpeedMultiplier(true, UT:getSetting("move-speed-multiplier"))
    end
    if UT:getSetting("enable-faster-escort-npcs") and UT:getSetting("escort-npc-speed-multiplier") then
        UT:setEscortNpcSpeedMultiplier(true, UT:getSetting("escort-npc-speed-multiplier"))
    end
    if UT:getSetting("enable-throw-distance-multiplier") and UT:getSetting("throw-distance-multiplier") then
        UT:setThrowDistanceMultiplier(true, UT:getSetting("throw-distance-multiplier"))
    end
    if UT:getSetting("enable-fire-rate-multiplier") and UT:getSetting("fire-rate-multiplier") then
        UT:setFireRateMultiplier(true, UT:getSetting("fire-rate-multiplier"))
    end
    if UT:getSetting("enable-damage-multiplier") and UT:getSetting("damage-multiplier") then
        UT:setDamageMultiplier(true, UT:getSetting("damage-multiplier"))
    end
end

function UT:setUnlimitedConversion(enabled)
    UT.Utility:cloneClass(PlayerManager)
    if enabled then
        function PlayerManager:upgrade_value(category, upgrade, default)
            if category == "player" and upgrade == "convert_enemies" then
                return true
            elseif category == "player" and upgrade == "convert_enemies_max_minions" then
                return UT.maxInteger
            else
                return PlayerManager.orig.upgrade_value(self, category, upgrade, default)
            end
        end
    else
        PlayerManager.upgrade_value = PlayerManager.orig.upgrade_value
    end
end

function UT:setUnlimitedGagePackages(enabled)
    UT.Utility:cloneClass(GageAssignmentTweakData)
    if enabled then
        function GageAssignmentTweakData:get_num_assignment_units()
            return UT.maxInteger
        end
    else
        GageAssignmentTweakData.get_num_assignment_units = GageAssignmentTweakData.orig.get_num_assignment_units
    end
end

function UT:disableSentryGunPickup()
    UT.Utility:cloneClass(SentryGunBase)
    function SentryGunBase.on_picked_up() end
end

function UT:disableCarryVerify()
    UT.Utility:cloneClass(PlayerManager)
    function PlayerManager:verify_carry()
        return true
    end

    UT.carryVerifyDisabled = true
end

-- Career

function UT:setLevel(level)
    local rank = managers.experience:current_rank()
    managers.experience:reset()
    managers.experience:_set_current_level(level)
    managers.experience:set_current_rank(rank)
end

function UT:setInfamyRank(infamyRank)
    managers.experience:set_current_rank(infamyRank)
end

function UT:addSpendingMoney(amount)
    managers.money:add_to_spending(amount)
end

function UT:addOffshoreMoney(amount)
    managers.money:add_to_offshore(amount)
end

function UT:resetMoney()
    managers.money:reset()
end

function UT:addContinentalCoins(amount)
    managers.custom_safehouse:add_coins(amount)
end

function UT:resetContinentalCoins()
    Global.custom_safehouse_manager.total = 0
    Global.custom_safehouse_manager.total_collected = 0
end

function UT:addPerkPoints(amount)
    local stars = managers.experience:level_to_stars()
    local conversion = tweak_data.skilltree.specialization_convertion_rate[stars] or 1000

    managers.skilltree:give_specialization_points(amount * conversion)
end

function UT:resetPerkDecks()
    Global.skilltree_manager.specializations.total_points = 0
    managers.skilltree:reset_specializations()
end

function UT:getBlackMarketItem(blackMarketCategory, itemId)
    if not tweak_data.blackmarket[blackMarketCategory] then
        return
    end
    return tweak_data.blackmarket[blackMarketCategory][itemId]
end

function UT:getBlackMarketItemGlobalValue(item)
    local globalValue = "normal"
    if item.global_value then
        globalValue = item.global_value
    elseif item.infamous then
        globalValue = "infamous"
    elseif item.dlc then
        globalValue = item.dlc
    end
    return globalValue
end

function UT:addItemsToBlackMarket(blackMarketCategory, itemIds)
    for index, itemId in pairs(itemIds) do
        local item = UT:getBlackMarketItem(blackMarketCategory, itemId)
        if not item then
            goto continue
        end
        local globalValue = UT:getBlackMarketItemGlobalValue(item)
        managers.blackmarket:add_to_inventory(globalValue, blackMarketCategory, itemId, false)
        ::continue::
    end
end

function UT:removeItemsFromBlackMarket(blackMarketCategory, itemIds)
    for index, itemId in pairs(itemIds) do
        local item = UT:getBlackMarketItem(blackMarketCategory, itemId)
        if not item then
            goto continue
        end
        local globalValue = UT:getBlackMarketItemGlobalValue(item)
        if not Global.blackmarket_manager.inventory[globalValue]
            or not Global.blackmarket_manager.inventory[globalValue][blackMarketCategory] then
            goto continue
        end
        Global.blackmarket_manager.inventory[globalValue][blackMarketCategory][itemId] = nil
        ::continue::
    end
end

function UT:setBlackMarketSlotsLock(value)
    for i = 1, 160 do
        Global.blackmarket_manager.unlocked_weapon_slots.primaries[i] = value
        Global.blackmarket_manager.unlocked_weapon_slots.secondaries[i] = value
        Global.blackmarket_manager.unlocked_mask_slots[i] = value
    end
end

function UT:removeBlackMarketExclamationMarks()
    Global.blackmarket_manager.new_drops = {}
end

function UT:getTrophy(trophyId)
    local trophies = Global.custom_safehouse_manager.trophies
    for index, trophy in pairs(trophies) do
        if trophy.id == trophyId then
            return trophy
        end
    end
end

function UT:unlockTrophies(trophyIds)
    for index, trophyId in pairs(trophyIds) do
        local trophy = UT:getTrophy(trophyId)
        if not trophy then
            goto continue
        end
        trophy.completed = true
        ::continue::
    end
end

function UT:lockTrophies(trophyIds)
    for index, trophyId in pairs(trophyIds) do
        local trophy = UT:getTrophy(trophyId)
        if not trophy then
            goto continue
        end
        trophy.completed = false
        ::continue::
    end
end

function UT:unlockSteamAchievements(steamAchievementIds)
    for index, achievementId in pairs(steamAchievementIds) do
        managers.achievment:award(achievementId)
    end
end

function UT:lockSteamAchievements(steamAchievementIds)
    for index, achievementId in pairs(steamAchievementIds) do
        managers.achievment:clear_steam(achievementId)
    end
end

-- Environment

function UT:getEnvironment()
    return managers.viewport:first_active_viewport():get_environment_path()
end

function UT:setEnvironment(environment)
    managers.viewport:first_active_viewport():set_environment(environment)
    UT.environment = environment
end

function UT:setInitialEnvironment()
    UT:setEnvironment(UT.initialEnvironment)
end

-- Cheats

function UT:setGodMode(enabled)
    UT.GameUtility:getPlayerUnit():character_damage():set_god_mode(enabled)
end

function UT:setNoFallDamage(enabled)
    UT.Utility:cloneClass(PlayerDamage)
    if enabled or UT.enableNoClip then
        function PlayerDamage:damage_fall() end
    else
        PlayerDamage.damage_fall = PlayerDamage.orig.damage_fall
    end
end

function UT:setInfiniteStamina(enabled)
    UT.Utility:cloneClass(PlayerMovement)
    if enabled then
        function PlayerMovement:_change_stamina() end

        function PlayerMovement:is_stamina_drained() return false end
    else
        PlayerMovement._change_stamina = PlayerMovement.orig._change_stamina
        PlayerMovement.is_stamina_drained = PlayerMovement.orig.is_stamina_drained
    end
end

function UT:setCanRunDirectional(enabled)
    UT.Utility:cloneClass(PlayerStandard)
    if enabled then
        function PlayerStandard:_can_run_directional() return true end
    else
        PlayerStandard._can_run_directional = PlayerStandard.orig._can_run_directional
    end
end

function UT:setCanRunWithAnyBag(enabled)
    UT.backup.tweakDataCarryTypes = UT.backup.tweakDataCarryTypes or UT.Utility:deepClone(tweak_data.carry.types)
    if enabled then
        for type, data in pairs(tweak_data.carry.types) do
            tweak_data.carry.types[type].can_run = true
        end
    else
        for type, data in pairs(UT.backup.tweakDataCarryTypes) do
            tweak_data.carry.types[type].can_run = data.can_run
        end
    end
end

function UT:setInstantMaskOn(enabled)
    UT.backup.tweakDataPlayerPutOnMaskTime = UT.backup.tweakDataPlayerPutOnMaskTime or tweak_data.player.put_on_mask_time
    if enabled then
        tweak_data.player.put_on_mask_time = 0
    else
        tweak_data.player.put_on_mask_time = UT.backup.tweakDataPlayerPutOnMaskTime
    end
end

function UT:setNoCarryCooldown(enabled)
    UT.Utility:cloneClass(PlayerManager)
    if enabled then
        function PlayerManager:carry_blocked_by_cooldown() return false end
    else
        PlayerManager.carry_blocked_by_cooldown = PlayerManager.orig.carry_blocked_by_cooldown
    end
end

function UT:setNoFlashbangs(enabled)
    UT.Utility:cloneClass(CoreEnvironmentControllerManager)
    if enabled then
        function CoreEnvironmentControllerManager:set_flashbang() end
    else
        CoreEnvironmentControllerManager.set_flashbang = CoreEnvironmentControllerManager.orig.set_flashbang
    end
end

function UT:setInstantInteraction(enabled)
    UT.Utility:cloneClass(BaseInteractionExt)
    if enabled then
        function BaseInteractionExt:_get_timer() return 0.001 end
    else
        BaseInteractionExt._get_timer = BaseInteractionExt.orig._get_timer
    end
end

function UT:setInstantDeployment(enabled)
    UT.Utility:cloneClass(PlayerManager)
    if enabled then
        function PlayerManager:selected_equipment_deploy_timer() return 0.001 end
    else
        PlayerManager.selected_equipment_deploy_timer = PlayerManager.orig.selected_equipment_deploy_timer
    end
end

function UT:setUnlimitedEquipment(enabled)
    UT.Utility:cloneClass(BaseInteractionExt)
    UT.Utility:cloneClass(PlayerManager)
    if enabled then
        function BaseInteractionExt:_has_required_upgrade() return true end

        function BaseInteractionExt:_has_required_deployable() return true end

        function BaseInteractionExt:can_interact() return true end

        function PlayerManager:on_used_body_bag() end

        function PlayerManager:remove_equipment() end

        function PlayerManager:remove_special(name)
            if UT.unlimitedEquipmentConsumableSpecials[name] then
                return PlayerManager.orig.remove_special(self, name)
            end
        end

        function PlayerManager:add_grenade_amount(amount, sync)
            if amount < 0 then
                return
            end

            PlayerManager.orig.add_grenade_amount(self, amount, sync)
        end
    else
        BaseInteractionExt._has_required_upgrade = BaseInteractionExt.orig._has_required_upgrade
        BaseInteractionExt._has_required_deployable = BaseInteractionExt.orig._has_required_deployable
        BaseInteractionExt.can_interact = BaseInteractionExt.orig.can_interact
        PlayerManager.on_used_body_bag = PlayerManager.orig.on_used_body_bag
        PlayerManager.remove_equipment = PlayerManager.orig.remove_equipment
        PlayerManager.remove_special = PlayerManager.orig.remove_special
        PlayerManager.add_grenade_amount = PlayerManager.orig.add_grenade_amount
    end
end

function UT:setInstantWeaponSwap(enabled)
    UT.Utility:cloneClass(PlayerStandard)
    if enabled then
        function PlayerStandard:_get_swap_speed_multiplier() return 1000 end
    else
        PlayerStandard._get_swap_speed_multiplier = PlayerStandard.orig._get_swap_speed_multiplier
    end
end

function UT:setInstantWeaponReload(enabled)
    UT.Utility:cloneClass(RaycastWeaponBase)
    if enabled then
        function RaycastWeaponBase:can_reload()
            self:on_reload()
            managers.hud:set_ammo_amount(self:selection_index(), self:ammo_info())
            return false
        end
    else
        RaycastWeaponBase.can_reload = RaycastWeaponBase.orig.can_reload
    end
end

function UT:setNoWeaponRecoil(enabled)
    UT.Utility:cloneClass(NewRaycastWeaponBase)
    if enabled then
        function NewRaycastWeaponBase:recoil_multiplier() return 0 end
    else
        NewRaycastWeaponBase.recoil_multiplier = NewRaycastWeaponBase.orig.recoil_multiplier
    end
end

function UT:setNoWeaponSpread(enabled)
    UT.Utility:cloneClass(NewRaycastWeaponBase)
    if enabled then
        function NewRaycastWeaponBase:spread_multiplier() return 0 end
    else
        NewRaycastWeaponBase.spread_multiplier = NewRaycastWeaponBase.orig.spread_multiplier
    end
end

function UT:setShootThroughWalls(enabled)
    UT.Utility:cloneClass(RaycastWeaponBase)
    UT.Utility:cloneClass(NewRaycastWeaponBase)

    if enabled then
        if not UT.GameUtility:getPlayerUnit() or not UT.GameUtility:isPlayerUnitAlive() then
            return
        end

        RaycastWeaponBase._can_shoot_through_shield = true
        RaycastWeaponBase._can_shoot_through_wall = true
        NewRaycastWeaponBase._can_shoot_through_shield = true
        NewRaycastWeaponBase._can_shoot_through_wall = true
    else
        RaycastWeaponBase._can_shoot_through_shield = RaycastWeaponBase.orig._can_shoot_through_shield
        RaycastWeaponBase._can_shoot_through_wall = RaycastWeaponBase.orig._can_shoot_through_wall
        NewRaycastWeaponBase._can_shoot_through_shield = NewRaycastWeaponBase.orig._can_shoot_through_shield
        NewRaycastWeaponBase._can_shoot_through_wall = NewRaycastWeaponBase.orig._can_shoot_through_wall
    end

    for _, selection in pairs(UT.GameUtility:getPlayerUnit():inventory()._available_selections) do
        local unitBase = selection.unit:base()
        if enabled then
            unitBase._bullet_slotmask_old = unitBase._bullet_slotmask
            unitBase._bullet_slotmask = World:make_slot_mask(7, 11, 12, 14, 16, 17, 18, 21, 22, 25, 26, 33, 34, 35)
        else
            if unitBase._bullet_slotmask_old then
                unitBase._bullet_slotmask = unitBase._bullet_slotmask_old
                unitBase._bullet_slotmask_old = nil
            end
        end
    end
end

function UT:setUnlimitedAmmo(enabled)
    UT.Utility:cloneClass(RaycastWeaponBase)
    UT.Utility:cloneClass(SawWeaponBase)
    if enabled then
        function RaycastWeaponBase:clip_empty()
            self:set_ammo_total(self:get_ammo_max())
            return self:get_ammo_remaining_in_clip() == 0
        end

        function SawWeaponBase:clip_empty()
            self:set_ammo_total(self:get_ammo_max())
            return self:get_ammo_remaining_in_clip() == 0
        end
    else
        RaycastWeaponBase.clip_empty = RaycastWeaponBase.orig.clip_empty
        SawWeaponBase.clip_empty = SawWeaponBase.orig.clip_empty
    end
end

function UT:setNoSlowMotion(enabled)
    UT.Utility:cloneClass(TimeSpeedManager)
    if enabled then
        function TimeSpeedManager:play_effect() end
    else
        TimeSpeedManager.play_effect = TimeSpeedManager.orig.play_effect
    end
end

function UT:setMoveSpeedMultiplier(enabled, multiplier)
    UT.Utility:cloneClass(PlayerManager)
    if enabled then
        function PlayerManager:movement_speed_multiplier() return multiplier end
    else
        PlayerManager.movement_speed_multiplier = PlayerManager.orig.movement_speed_multiplier
    end
end

function UT:setEscortNpcSpeedMultiplier(enabled, multiplier)
    multiplier = tonumber(multiplier) or 2
    UT.escortNpcSpeedMultiplierEnabled = enabled and true or false
    UT.escortNpcSpeedMultiplier = math.max(1, math.min(multiplier, 4))
end

function UT:setThrowDistanceMultiplier(enabled, multiplier)
    UT.backup.tweakDataCarryTypes = UT.backup.tweakDataCarryTypes or UT.Utility:deepClone(tweak_data.carry.types)
    if enabled then
        for type, data in pairs(tweak_data.carry.types) do
            tweak_data.carry.types[type].throw_distance_multiplier = multiplier
        end
    else
        for type, data in pairs(UT.backup.tweakDataCarryTypes) do
            tweak_data.carry.types[type].throw_distance_multiplier = data.throw_distance_multiplier
        end
    end
end

function UT:setFireRateMultiplier(enabled, multiplier)
    UT.Utility:cloneClass(NewRaycastWeaponBase)
    if enabled then
        function NewRaycastWeaponBase:fire_rate_multiplier() return multiplier end
    else
        NewRaycastWeaponBase.fire_rate_multiplier = NewRaycastWeaponBase.orig.fire_rate_multiplier
    end
end

function UT:setDamageMultiplier(enabled, multiplier)
    UT.Utility:cloneClass(CopDamage)
    if enabled then
        function CopDamage:damage_bullet(attack_data)
            if attack_data.attacker_unit == UT.GameUtility:getPlayerUnit() then
                attack_data.damage = attack_data.damage * multiplier
            end
            return self.orig.damage_bullet(self, attack_data)
        end

        function CopDamage:damage_melee(attack_data)
            if attack_data.attacker_unit == UT.GameUtility:getPlayerUnit() then
                attack_data.damage = attack_data.damage * multiplier
            end
            return self.orig.damage_melee(self, attack_data)
        end
    else
        CopDamage.damage_bullet = CopDamage.orig.damage_bullet
        CopDamage.damage_melee = CopDamage.orig.damage_melee
    end
end

-- Mission

function UT:startTheHeist()
    managers.network:session():spawn_players()
end

function UT:restartTheHeist()
    UT:resetSubdueMissionToggles()
    managers.game_play_central:restart_the_game()
end

function UT:finishTheHeist()
    local amountOfAlivePlayers = managers.network:session():amount_of_alive_players()
    managers.network:session():send_to_peers("mission_ended", true, amountOfAlivePlayers)
    game_state_machine:change_state_by_name("victoryscreen", {
        num_winners = amountOfAlivePlayers,
        personal_win = UT.GameUtility:isPlayerUnitAlive()
    })
end

function UT:leaveTheHeist()
    MenuCallbackHandler:_dialog_end_game_yes()
end

function UT:accessCameras()
    game_state_machine:change_state_by_name("ingame_access_camera")
end

function UT:triggerTheAlarm()
    managers.groupai:state():on_police_called("empty")
end

function UT:removeInvisibleWalls()
    local units = World:find_units_quick("all", 1)
    for index, unit in pairs(units) do
        if UT.Utility:inTable(unit:name():key(), UT.invisibleWalls) then
            UT.GameUtility:deleteUnit(unit)
        end
    end
end

function UT:killAllEnemies()
    for key, data in pairs(managers.enemy:all_enemies()) do
        UT.GameUtility:killUnit(data.unit)
    end
end

function UT:killAllCivilians()
    for key, data in pairs(managers.enemy:all_civilians()) do
        UT.GameUtility:killUnit(data.unit)
    end
end

function UT:tieAllCivilians()
    for key, data in pairs(managers.enemy:all_civilians()) do
        UT:tieCivilian(data.unit)

        ::continue::
    end
end

function UT:tieCivilian(unit)
    if not UT.GameUtility:isUnitAlive(unit) then
        return false
    end

    local brain = unit:brain()
    local playerUnit = UT.GameUtility:getPlayerUnit()
    if not brain or not playerUnit or brain:is_tied() then
        return false
    end

    brain:action_request({
        clamp_to_graph = true,
        variant = "halt",
        body_part = 1,
        type = "act"
    })
    brain._current_logic.on_intimidated(brain._logic_data, UT.maxInteger, playerUnit, true)
    brain:on_tied(playerUnit)

    local tied = brain:is_tied()
    if tied then
        UT:playSubdueSound()
    end

    return tied
end

function UT:formatCivilianSubdueUnitIdentity(unit)
    local base = UT.GameUtility:isUnitAlive(unit) and unit:base() or nil
    return "[" .. tostring(base and base._tweak_table or "unknown")
        .. "][unit=" .. tostring(unit:key()) .. "]"
end

-- Scripted levels can make a civilian use a button/phone action directly,
-- without going through normal alert, detection, or suspicion AI.  Keep this
-- audit narrow so those paths can be identified from an ordinary run log.
function UT:logCivilianAlarmAction(unit, actionData)
    if not UT.GameUtility:isServer()
        or not UT.GameUtility:isUnitAlive(unit)
        or not (UT.subdueOnAlertEnabled or UT.subdueOnDetectionEnabled or UT.subdueOnSuspicionEnabled)
        or not unit:in_slot(managers.slot:get_mask("civilians")) then
        return
    end

    local variant = actionData and actionData.variant
    local variantName = string.lower(tostring(variant or ""))
    local isAlarmLike = string.find(variantName, "button", 1, true)
        or string.find(variantName, "alarm", 1, true)
        or string.find(variantName, "call", 1, true)
        or string.find(variantName, "lever", 1, true)
    if not isAlarmLike then
        return
    end

    local unitKey = unit:key()
    local logKey = tostring(unitKey) .. ":" .. variantName
    if UT.loggedCivilianAlarmActions[logKey] then
        return
    end

    UT.loggedCivilianAlarmActions[logKey] = true
    UT.Log:info("[civilian-alarm-audit]" .. UT:formatCivilianSubdueUnitIdentity(unit)
        .. " action=" .. tostring(variant))
end

-- BPH civilians can be assigned this mission-scripted wall-alarm action
-- directly.  It does not emit a normal alert/suspicion event until after the
-- alarm has already been pressed, so stop it at the action-request boundary.
function UT:subdueScriptedAlarmCivilian(unit, actionData)
    if not UT.subdueOnAlertEnabled
        or not UT.GameUtility:isServer()
        or not UT.GameUtility:isUnitAlive(unit)
        or not unit:in_slot(managers.slot:get_mask("civilians"))
        or tostring(actionData and actionData.variant) ~= "cmf_so_press_alarm_wall" then
        return false
    end

    local brain = unit:brain()
    if brain and brain:is_tied() then
        return true
    end

    return UT:tieCivilianForSubdueFeature(unit, "subdue-on-scripted-alarm", "action=cmf_so_press_alarm_wall")
end

function UT:getCivilianTieSkipReason(unit)
    if not UT.GameUtility:isUnitAlive(unit) then
        return "unit is not alive"
    end

    local brain = unit:brain()
    if not brain then
        return "no brain"
    end

    if brain:is_tied() then
        return "already tied"
    end

    if not UT.GameUtility:getPlayerUnit() then
        return "no player unit"
    end

    return "tie was not applied"
end

-- Civilians tie immediately rather than progressing through the police
-- hands-up/hands-back completion callbacks.  Record their equivalent entry
-- point so a missed civilian is visible in the normal log as well.
function UT:tieCivilianForSubdueFeature(unit, feature, context)
    local stageKey = tostring(feature) .. ":" .. tostring(unit:key())
    local logState = UT.loggedCivilianSubdueStageZero[stageKey] or {}
    UT.loggedCivilianSubdueStageZero[stageKey] = logState

    if not logState.attemptLogged then
        logState.attemptLogged = true
        UT.Log:info("[" .. tostring(feature) .. "]" .. UT:formatCivilianSubdueUnitIdentity(unit)
            .. " attempting-stage-zero" .. (context and " (" .. tostring(context) .. ")" or ""))
    end

    local tied = UT:tieCivilian(unit)
    if tied and not logState.tiedLogged then
        logState.tiedLogged = true
        UT.Log:info("[" .. tostring(feature) .. "]" .. UT:formatCivilianSubdueUnitIdentity(unit) .. " tied")
    elseif not tied and not logState.skipLogged then
        logState.skipLogged = true
        UT.Log:info("[" .. tostring(feature) .. "]" .. UT:formatCivilianSubdueUnitIdentity(unit)
            .. " skipped-" .. UT:getCivilianTieSkipReason(unit))
    end

    return tied
end

function UT:playSubdueSound()
    if not UT:initializeSubdueSound() then
        return false
    end

    local mainTimer = TimerManager and TimerManager:main()
    if not mainTimer then
        return false
    end

    local now = mainTimer:time()
    if UT.subdueSoundLastPlayedAt and now - UT.subdueSoundLastPlayedAt < UT.subdueSoundCooldownSeconds then
        return false
    end

    if not UT.subdueSoundBuffer then
        local soundFile = UT_SUBDUE_SOUND_FILE or "assets/sounds/rizz.ogg"
        local soundPath = UT.modPath .. "/" .. soundFile
        if not UT.Utility:fileExists(soundPath) then
            if not UT.subdueSoundMissingLogged then
                UT.subdueSoundMissingLogged = true
                UT.Log:warning("Subdue sound unavailable: file not found: " .. soundFile)
            end
            return false
        end
        local ok, bufferOrError = pcall(XAudio.Buffer.new, XAudio.Buffer, soundPath)
        if not ok then
            UT.Log:error("Could not load subdue sound: " .. tostring(bufferOrError))
            return false
        end

        UT.subdueSoundBuffer = bufferOrError
    end

    local ok, sourceOrError = pcall(XAudio.Source.new, XAudio.Source, UT.subdueSoundBuffer)
    if not ok then
        UT.Log:error("Could not play subdue sound: " .. tostring(sourceOrError))
        return false
    end

    UT.subdueSoundLastPlayedAt = now
    return true
end

function UT:initializeSubdueSound()
    if UT.subdueSoundXAudioInitialized then
        return true
    end

    if not XAudio or not XAudio.Buffer or not XAudio.Source then
        if not UT.subdueSoundUnavailableLogged then
            UT.subdueSoundUnavailableLogged = true
            UT.Log:warning("Subdue sound unavailable: XAudio was not loaded")
        end
        return false
    end

    if not blt or not blt.xaudio or not blt.xaudio.setup or not blt.xaudio.issetup then
        return false
    end

    -- XAudio's Lua wrapper is loaded before its OpenAL context. Its API
    -- requires setup() to be called before loading any buffer; otherwise the
    -- native loader raises a fatal OpenAL error that pcall cannot catch.
    local setupSucceeded = blt.xaudio.setup()
    if not setupSucceeded or not blt.xaudio.issetup() then
        if not UT.subdueSoundUnavailableLogged then
            UT.subdueSoundUnavailableLogged = true
            UT.Log:warning("Subdue sound unavailable: XAudio setup failed")
        end
        return false
    end

    UT.subdueSoundXAudioInitialized = true
    return true
end

function UT:getPoliceSurrenderState(unit)
    local brain = UT.GameUtility:isUnitAlive(unit) and unit:brain() or nil
    local logicData = brain and brain._logic_data or nil
    local currentLogic = brain and brain._current_logic or nil
    local objective = logicData and logicData.objective or nil

    return {
        brain = brain,
        logicData = logicData,
        currentLogic = currentLogic,
        logicName = brain and brain._current_logic_name or nil,
        logicDataName = logicData and logicData.name or nil,
        logicDataIdentity = logicData and tostring(logicData) or "nil",
        objectiveType = objective and objective.type or "nil"
    }
end

function UT:isPoliceAlreadySubduedState(state)
    local brain = state and state.brain
    local logicData = state and state.logicData
    return (brain and brain:surrendered())
        or (logicData and logicData.name == "intimidated")
        or (logicData and logicData.internal_data and logicData.internal_data.tied)
end

function UT:isPoliceAlreadySubdued(unit)
    return UT:isPoliceAlreadySubduedState(UT:getPoliceSurrenderState(unit))
end

function UT:isPoliceSurrenderCompletionPending(unit)
    return UT.GameUtility:isUnitAlive(unit)
        and UT.pendingPoliceSurrenderCompletions[unit:key()] ~= nil
end

function UT:formatPoliceSurrenderState(state)
    return "logic=" .. tostring(state.logicName)
        .. ", data=" .. tostring(state.logicDataName)
        .. "@" .. tostring(state.logicDataIdentity)
        .. ", objective=" .. tostring(state.objectiveType)
end

function UT:formatPoliceSurrenderUnitIdentity(unit)
    return "[" .. tostring(UT:getEnemyCopType(unit))
        .. "][unit=" .. tostring(unit:key()) .. "]"
end

function UT:logPoliceSurrenderSkip(feature, unit, reason, state)
    UT.Log:info(feature .. " skipped " .. UT:formatPoliceSurrenderUnitIdentity(unit)
        .. " (" .. tostring(reason)
        .. "; " .. UT:formatPoliceSurrenderState(state or UT:getPoliceSurrenderState(unit))
        .. ")")
end

function UT:logPoliceSurrenderCompletionTransition(unit, stage)
    local unitKey = unit:key()
    if stage == "stage-zero-queued" and UT.loggedPoliceSurrenderCompletionStages[unitKey] then
        return
    end

    if stage == "stage-zero-queued" then
        UT.loggedPoliceSurrenderCompletionStages[unitKey] = true
    end

    UT.Log:info("[police-surrender-completion]" .. UT:formatPoliceSurrenderUnitIdentity(unit)
        .. " advancing-" .. tostring(stage))
end

function UT:logPoliceSurrenderCompletionSkip(unit, reason)
    local unitKey = unit:key()
    if UT.loggedPoliceSurrenderCompletionSkips[unitKey] then
        return
    end

    UT.loggedPoliceSurrenderCompletionSkips[unitKey] = true
    UT.Log:info("[police-surrender-completion]" .. UT:formatPoliceSurrenderUnitIdentity(unit)
        .. " skipped-" .. tostring(reason))
end

-- A few scripted mission actors use the ordinary intimidated logic but do not
-- have the interaction data required by its final tie step.  Keep their
-- failure contained to this completion queue and leave a concise diagnostic.
function UT:logPoliceSurrenderCompletionFailure(unit, stage, state, errorMessage)
    local logicData = state and state.logicData
    local levelId = Global.game_settings and Global.game_settings.level_id
    UT.Log:info("[police-surrender-completion]" .. UT:formatPoliceSurrenderUnitIdentity(unit)
        .. " completion-failed"
        .. " stage=" .. tostring(stage)
        .. " level=" .. tostring(levelId)
        .. " converted=" .. tostring(logicData and logicData.is_converted)
        .. " error=" .. tostring(errorMessage)
        .. " (" .. UT:formatPoliceSurrenderState(state or UT:getPoliceSurrenderState(unit)) .. ")")
end

-- PAYDAY's normal intimidated logic releases a cop as soon as it cannot see
-- an actively intimidating criminal.  A trainer-forced tie has its own short
-- completion sequence, so hold only that break check until the sequence ends.
function UT:holdPendingPoliceSurrender(unit)
    if not UT:isPoliceSurrenderCompletionPending(unit) then
        return false
    end

    local unitKey = unit:key()
    if not UT.loggedPoliceSurrenderBreakHolds[unitKey] then
        UT.loggedPoliceSurrenderBreakHolds[unitKey] = true
        UT.Log:info("[police-surrender-completion]" .. UT:formatPoliceSurrenderUnitIdentity(unit)
            .. " holding-surrender-break")
    end

    return true
end

function UT:isSafePoliceSurrenderTarget(unit, state)
    local copType = UT:getEnemyCopType(unit)
    local exclusions = UT.hostileEnemyExclusions
    local levelId = Global.game_settings and Global.game_settings.level_id
    if exclusions.level[levelId] or exclusions.character[copType] then
        return false, "documented exclusion"
    end

    local characterTweak = tweak_data.character and tweak_data.character[copType]
    if not characterTweak then
        return false, "missing character tweak"
    end

    local base = unit:base()
    if characterTweak.is_escort
        or (base and base.has_tag and (base:has_tag("special") or base:has_tag("boss") or base:has_tag("escort"))) then
        return false, "special, boss, or escort"
    end

    for _, tag in pairs(characterTweak.tags or {}) do
        if tag == "special" or tag == "boss" or tag == "eventboss" or tag == "phalanx_vip" or tag == "escort" then
            return false, "special, boss, or escort character tag"
        end
    end

    return true
end

-- CopBrain:set_objective immediately dispatches to the current logic. The
-- deferred Travel callback must additionally prove that no logic handoff is
-- in progress; immediate Idle/Attack calls already run on the active logic's
-- update stack and only need a usable current/target logic.
function UT:getPoliceSurrenderReadiness(unit, requireStableLogic)
    local state = UT:getPoliceSurrenderState(unit)
    local brain = state.brain
    local logicData = state.logicData
    local currentLogic = state.currentLogic

    if not brain then
        return false, "missing brain", true, state
    end

    local isSafeTarget, safetyReason = UT:isSafePoliceSurrenderTarget(unit, state)
    if not isSafeTarget then
        return false, safetyReason, false, state
    end

    if brain.is_active and not brain:is_active() then
        return false, "inactive brain", false, state
    end

    if UT:isPoliceAlreadySubduedState(state) then
        return false, "already surrendered", false, state
    end

    if logicData and logicData.is_converted then
        return false, "converted", false, state
    end

    if not logicData or not currentLogic then
        return false, "missing current logic", requireStableLogic and true or false, state
    end

    if requireStableLogic and (not state.logicName
        or not state.logicDataName
        or state.logicName ~= state.logicDataName
        or logicData.logic ~= currentLogic) then
        return false, "logic transition in progress", true, state
    end

    if not brain.get_logic_by_name or not brain:get_logic_by_name("intimidated") then
        return false, "no intimidated logic", false, state
    end

    if type(currentLogic.on_new_objective) ~= "function" then
        return false, "current logic cannot replace its objective", false, state
    end

    return true, nil, false, state
end

function UT:forcePoliceSurrender(unit, requireStableLogic)
    if UT:isPoliceSurrenderCompletionPending(unit) then
        return true, "completion pending", UT:getPoliceSurrenderState(unit)
    end

    local ready, reason, _, state = UT:getPoliceSurrenderReadiness(unit, requireStableLogic)
    local brain = state.brain
    local playerUnit = UT.GameUtility:getPlayerUnit()
    if not ready or not playerUnit then
        return false, reason or "missing player", state
    end

    brain:set_objective({
        type = "surrender",
        params = {
            effect = UT.maxInteger,
            aggressor_unit = playerUnit
        }
    })

    local surrendered = brain:surrendered()
    if surrendered then
        UT:queuePoliceSurrenderCompletion(unit)
        UT:playSubdueSound()
    end

    return surrendered, surrendered and nil or "surrender objective was not accepted", UT:getPoliceSurrenderState(unit)
end

-- Complete the normal police surrender sequence only for ordinary, validated
-- enemies. Scripted/special units must never be driven through the internal
-- intimidation stages because they may not have a valid hostage interaction.
function UT:queuePoliceSurrenderCompletion(unit)
    if not UT.GameUtility:isServer() or not UT.GameUtility:isUnitAlive(unit) then
        return false
    end

    local isSafeTarget = UT:isSafePoliceSurrenderTarget(unit)
    if not isSafeTarget then
        return false
    end

    local enemyManager = managers.enemy
    local gameTimer = TimerManager:game()
    if not enemyManager or not enemyManager.add_delayed_clbk or not gameTimer then
        return false
    end

    local unitKey = unit:key()
    if UT.pendingPoliceSurrenderCompletions[unitKey] then
        return true
    end

    local completion = {
        attempts = 0,
        stage = "waiting-for-hands-up"
    }
    local callbackId = "UTCompletePoliceSurrender" .. tostring(unitKey)
    UT.pendingPoliceSurrenderCompletions[unitKey] = completion
    UT:logPoliceSurrenderCompletionTransition(unit, "stage-zero-queued")

    local function clearCompletion()
        if UT.pendingPoliceSurrenderCompletions[unitKey] == completion then
            UT.pendingPoliceSurrenderCompletions[unitKey] = nil
        end
    end

    local function scheduleNextAttempt()
        enemyManager:add_delayed_clbk(callbackId, function()
            if UT.pendingPoliceSurrenderCompletions[unitKey] ~= completion then
                return
            end

            if not UT.GameUtility:isUnitAlive(unit) then
                clearCompletion()
                return
            end

            local safeTarget, safetyReason = UT:isSafePoliceSurrenderTarget(unit)
            local brain = unit:brain()
            local logicData = brain and brain._logic_data
            local currentLogic = brain and brain._current_logic
            local playerUnit = UT.GameUtility:getPlayerUnit()
            local skipReason = nil
            if not safeTarget then
                skipReason = safetyReason or "unsafe target"
            elseif not brain then
                skipReason = "missing brain"
            elseif not brain:surrendered() then
                skipReason = "no longer surrendered"
            elseif not logicData then
                skipReason = "missing logic data"
            elseif logicData.name ~= "intimidated" then
                skipReason = "unexpected logic " .. tostring(logicData.name)
            elseif not currentLogic or not currentLogic.on_intimidated then
                skipReason = "missing intimidation logic"
            elseif logicData.is_converted then
                skipReason = "converted"
            elseif not playerUnit or not UT.GameUtility:isUnitAlive(playerUnit) then
                skipReason = "missing player"
            end

            if skipReason then
                UT:logPoliceSurrenderCompletionSkip(unit, skipReason)
                clearCompletion()
                return
            end

            if logicData.internal_data and logicData.internal_data.tied then
                clearCompletion()
                return
            end

            local function advanceSurrender(stage)
                local succeeded, errorMessage = pcall(currentLogic.on_intimidated, logicData, UT.maxInteger, playerUnit)
                if succeeded then
                    return true
                end

                UT:logPoliceSurrenderCompletionFailure(unit, stage, UT:getPoliceSurrenderState(unit), errorMessage)
                clearCompletion()
                return false
            end

            completion.attempts = completion.attempts + 1
            if completion.attempts > 100 then
                clearCompletion()
                UT.Log:warning("Timed out completing police surrender for unit " .. tostring(unitKey))
                return
            end

            local animData = unit:anim_data() or {}
            if animData.hands_tied then
                completion.stage = "waiting-for-tied-state"
            elseif animData.hands_back then
                UT:logPoliceSurrenderCompletionTransition(unit, "hands-back-to-tied")
                if not advanceSurrender("hands-back-to-tied") then
                    return
                end
                completion.stage = "waiting-for-tied-state"
            elseif animData.hands_up then
                if completion.stage ~= "waiting-for-hands-back" then
                    UT:logPoliceSurrenderCompletionTransition(unit, "hands-up-to-hands-back")
                    if not advanceSurrender("hands-up-to-hands-back") then
                        return
                    end
                    completion.stage = "waiting-for-hands-back"
                end
            elseif completion.stage == "waiting-for-hands-up" then
                UT:logPoliceSurrenderCompletionTransition(unit, "request-hands-up")
                if not advanceSurrender("request-hands-up") then
                    return
                end
                completion.stage = "waiting-for-hands-up-after-request"
            end

            scheduleNextAttempt()
        end, TimerManager:game():time() + 0.1)
    end

    scheduleNextAttempt()

    return true
end

function UT:queuePoliceSurrender(unit, callbackId, isEnabled, onSubdued)
    if not UT.GameUtility:isServer() or not UT.GameUtility:isUnitAlive(unit) then
        return false, false
    end

    local enemyManager = managers.enemy
    local gameTimer = TimerManager:game()
    if not enemyManager or not enemyManager.add_delayed_clbk or not gameTimer then
        return false, false
    end

    local unitKey = unit:key()
    if UT.pendingDetectionSurrenders[unitKey] then
        return true, false
    end

    local pending = {
        attempts = 0,
        queuedState = UT:getPoliceSurrenderState(unit)
    }
    local delayedCallbackId = callbackId .. tostring(unitKey)
    UT.pendingDetectionSurrenders[unitKey] = pending

    local function clearPending(reason, state)
        if UT.pendingDetectionSurrenders[unitKey] ~= pending then
            return
        end

        UT.pendingDetectionSurrenders[unitKey] = nil
        if reason then
            UT.Log:info("Deferred police surrender skipped for " .. UT:formatPoliceSurrenderUnitIdentity(unit)
                .. " (" .. reason
                .. "; queued " .. UT:formatPoliceSurrenderState(pending.queuedState)
                .. "; current " .. UT:formatPoliceSurrenderState(state or UT:getPoliceSurrenderState(unit))
                .. ")")
        end
    end

    local attempt
    local function scheduleAttempt(delay)
        local currentGameTimer = TimerManager and TimerManager:game()
        if not currentGameTimer then
            clearPending("game timer unavailable")
            return false
        end

        enemyManager:add_delayed_clbk(delayedCallbackId, attempt, currentGameTimer:time() + delay)
        return true
    end

    attempt = function()
        if UT.pendingDetectionSurrenders[unitKey] ~= pending then
            return
        end

        if not isEnabled() then
            clearPending("feature disabled")
            return
        end

        if not UT.GameUtility:isUnitAlive(unit) then
            clearPending("unit no longer alive")
            return
        end

        local ready, reason, retryable, state = UT:getPoliceSurrenderReadiness(unit, true)
        if not ready then
            if retryable and pending.attempts < 3 then
                pending.attempts = pending.attempts + 1
                UT.Log:info("Deferred police surrender retry " .. tostring(pending.attempts)
                    .. " for " .. UT:formatPoliceSurrenderUnitIdentity(unit)
                    .. " (" .. reason
                    .. "; queued " .. UT:formatPoliceSurrenderState(pending.queuedState)
                    .. "; current " .. UT:formatPoliceSurrenderState(state)
                    .. ")")
                scheduleAttempt(0.05)
            else
                clearPending(reason, state)
            end
            return
        end

        -- Clear before changing objective: a failed or interrupted handoff must
        -- never leave a stale entry that suppresses later Travel detections.
        UT.pendingDetectionSurrenders[unitKey] = nil
        if UT:forcePoliceSurrender(unit, true) then
            onSubdued(unit)
        else
            UT.Log:info("Deferred police surrender skipped for " .. UT:formatPoliceSurrenderUnitIdentity(unit)
                .. " (state changed before objective handoff"
                .. "; queued " .. UT:formatPoliceSurrenderState(pending.queuedState)
                .. "; current " .. UT:formatPoliceSurrenderState(UT:getPoliceSurrenderState(unit))
                .. ")")
        end
    end

    if not scheduleAttempt(0.1) then
        return false, false
    end

    return true, true
end

function UT:queueDetectionPoliceSurrender(unit, reaction, logicName)
    local queued, created = UT:queuePoliceSurrender(unit, "UTSubdueDetection", function()
        return UT.subdueOnDetectionEnabled
    end, function()
        UT.Log:info("Subdue on Detection subdued unit " .. tostring(unit:key()) .. " from " .. tostring(logicName) .. " after deferred verified criminal detection (reaction " .. tostring(reaction) .. ")")
    end)

    if created then
        UT.Log:info("Subdue on Detection queued deferred surrender for unit " .. tostring(unit:key()) .. " from " .. tostring(logicName) .. " (reaction " .. tostring(reaction) .. ")")
    end

    return queued
end

function UT:subdueUnitOnAlert(unit, alertType, feature)
    if not UT.GameUtility:isServer() or not UT.GameUtility:isUnitAlive(unit) then
        return false
    end

    if unit:in_slot(managers.slot:get_mask("civilians")) then
        return UT:tieCivilianForSubdueFeature(unit, feature or "subdue-on-alert", "alert=" .. tostring(alertType or "direct alert"))
    end

    if UT:isPoliceAlreadySubdued(unit) then
        return true, "already surrendered", UT:getPoliceSurrenderState(unit)
    end

    local subdued, reason, state = UT:forcePoliceSurrender(unit)
    if subdued and reason ~= "completion pending" then
        UT.Log:info("Subdue on Alert subdued police unit " .. tostring(unit:key()) .. " from " .. tostring(alertType or "direct alert"))
    end
    return subdued, reason, state
end

function UT:subdueSuspicionObserver(unit, status)
    if not UT.subdueOnSuspicionEnabled
        or not UT.GameUtility:isServer()
        or not UT.GameUtility:isUnitAlive(unit)
        or (status ~= true and status ~= "calling") then
        return false
    end

    local enemyManager = managers.enemy
    if not enemyManager then
        return false
    end

    local unitKey = unit:key()
    local isCivilian = enemyManager:all_civilians()[unitKey] ~= nil
    local isEnemy = enemyManager:all_enemies()[unitKey] ~= nil
    if not isCivilian and not isEnemy then
        return false
    end

    local subdued, reason
    if isCivilian then
        subdued = UT:tieCivilianForSubdueFeature(unit, "subdue-on-suspicion", "status=" .. tostring(status))
    elseif UT:isPoliceSurrenderCompletionPending(unit) or UT:isPoliceAlreadySubdued(unit) then
        -- The original suspicion callback would otherwise resume the caller
        -- while its trainer-managed surrender is still completing.
        return true
    else
        subdued, reason = UT:forcePoliceSurrender(unit)
    end

    if subdued and not isCivilian and reason ~= "completion pending" then
        local base = unit:base()
        local observerType = base and base._tweak_table or "unknown"
        UT.Log:info("[subdue-on-suspicion][" .. tostring(observerType) .. "] subdued (" .. tostring(status) .. ")")
    end

    return subdued
end

function UT:hasVerifiedCriminalSight(attention, reaction, minimumReaction)
    return attention
        and attention.criminal_record
        and attention.identified
        and attention.verified
        and reaction
        and reaction >= minimumReaction
end

function UT:isEscortUnit(unit)
    local base = unit and unit:base()
    if base and base.has_tag and base:has_tag("escort") then
        return true
    end

    local copType = base and base._tweak_table
    local characterTweak = copType and tweak_data.character and tweak_data.character[copType]
    return characterTweak and characterTweak.is_escort or false
end

function UT:subdueUnitOnDetection(unit, attention, reaction, minimumReaction, logicName, deferPoliceSurrender)
    if not UT.subdueOnDetectionEnabled or not UT:hasVerifiedCriminalSight(attention, reaction, minimumReaction) then
        return false
    end

    if UT:isPoliceSurrenderCompletionPending(unit) then
        return true
    end

    if UT:isPoliceAlreadySubdued(unit) then
        return true
    end

    if UT:isEscortUnit(unit) then
        return false
    end

    if deferPoliceSurrender then
        return UT:queueDetectionPoliceSurrender(unit, reaction, logicName)
    end

    local civilian = unit:in_slot(managers.slot:get_mask("civilians"))
    local detectionContext = "verified detection=" .. tostring(logicName) .. " (reaction " .. tostring(reaction) .. ")"
    local subdued, reason, state = UT:subdueUnitOnAlert(unit, detectionContext, "subdue-on-detection")
    if subdued then
        if not civilian and reason ~= "completion pending" then
            UT.Log:info("Subdue on Detection subdued unit " .. tostring(unit:key()) .. " from " .. tostring(logicName) .. " after verified criminal detection (reaction " .. tostring(reaction) .. ")")
        end
    else
        UT:logPoliceSurrenderSkip("Subdue on Detection direct " .. tostring(logicName), unit, reason or "unit was not subdued", state)
    end

    return subdued
end

function UT:isEligibleAggressiveEnemy(unit)
    if not UT.GameUtility:isServer() or not UT.GameUtility:isUnitAlive(unit) then
        return false
    end

    local copType = UT:getEnemyCopType(unit)
    local exclusions = UT.hostileEnemyExclusions
    local levelId = Global.game_settings and Global.game_settings.level_id
    if exclusions.level[levelId] or exclusions.character[copType] then
        return false
    end

    local brain = unit:brain()
    local logicData = brain and brain._logic_data
    local characterTweak = tweak_data.character and tweak_data.character[copType]
    if not brain or not logicData or not brain._current_logic or not characterTweak or logicData.is_converted then
        return false
    end

    local base = unit:base()
    if characterTweak.is_escort
        or (base and base.has_tag and (base:has_tag("special") or base:has_tag("boss") or base:has_tag("escort"))) then
        return false
    end

    local movement = unit:movement()
    local isCool = logicData.cool or (movement and movement.cool and movement:cool())
    return not isCool
end

function UT:logAggressiveEnemySubdue(unit)
    UT.Log:info("[subdue-aggressive-enemies-on-sight][" .. tostring(UT:getEnemyCopType(unit)) .. "] subdued-on-verified-sight")
end

function UT:queueAggressiveEnemySurrender(unit)
    return UT:queuePoliceSurrender(unit, "UTSubdueAggressiveSight", function()
        return UT.subdueAggressiveEnemiesOnSightEnabled
    end, function()
        UT:logAggressiveEnemySubdue(unit)
    end)
end

function UT:subdueAggressiveEnemyOnSight(unit, attention, reaction, minimumReaction, deferPoliceSurrender)
    if not UT.subdueAggressiveEnemiesOnSightEnabled
        or not UT:hasVerifiedCriminalSight(attention, reaction, minimumReaction) then
        return false
    end

    if UT:isPoliceAlreadySubdued(unit) then
        return true
    end

    if UT:isPoliceSurrenderCompletionPending(unit) then
        return true
    end

    if not UT:isEligibleAggressiveEnemy(unit) then
        return false
    end

    if deferPoliceSurrender then
        local queued = UT:queueAggressiveEnemySurrender(unit)
        return queued
    end

    local subdued, reason, state = UT:forcePoliceSurrender(unit)
    if not subdued then
        UT:logPoliceSurrenderSkip("Subdue Aggressive Enemies on Sight direct", unit, reason or "unit was not subdued", state)
        return false
    end

    if reason ~= "completion pending" then
        UT:logAggressiveEnemySubdue(unit)
    end
    return true
end

function UT:isInPoliceSurrenderSequence(unit)
    local state = UT:getPoliceSurrenderState(unit)
    local brain = state.brain
    local logicData = state.logicData
    local internalData = logicData and logicData.internal_data

    return brain
        and ((brain.surrendered and brain:surrendered())
            or state.logicName == "intimidated"
            or state.logicDataName == "intimidated"
            or state.objectiveType == "surrender"
            or (internalData and (internalData.tied or internalData.is_hostage))
            or (brain.is_hostage and brain:is_hostage()))
end

function UT:isEligibleUnsubduableAggressiveEnemy(unit)
    if not UT.GameUtility:isServer() then
        return false, "not server"
    end

    if not UT.GameUtility:isUnitAlive(unit) then
        return false, "unit not alive"
    end

    if UT:isInPoliceSurrenderSequence(unit) then
        return false, "surrender sequence"
    end

    if unit:in_slot(managers.slot:get_mask("civilians")) then
        return false, "civilian"
    end

    local copType = UT:getEnemyCopType(unit)
    local characterTweak = tweak_data.character and tweak_data.character[copType]
    local exclusions = UT.hostileEnemyExclusions
    local levelId = Global.game_settings and Global.game_settings.level_id
    local hasBossTag = false
    for _, tag in pairs(characterTweak and characterTweak.tags or {}) do
        if tag == "boss" or tag == "eventboss" or tag == "phalanx_vip" then
            hasBossTag = true
            break
        end
    end
    if not characterTweak then
        return false, "missing character tweak"
    end

    if exclusions.level[levelId] then
        return false, "level exclusion"
    end

    if exclusions.character[copType] then
        return false, exclusions.character[copType]
    end

    if UT.unsubduableAggressiveEnemyBossCopTypes[copType]
        or hasBossTag
        or string.find(copType, "boss", 1, true) then
        return false, "boss exclusion"
    end

    local brain = unit:brain()
    local logicData = brain and brain._logic_data
    if not brain or not logicData or not brain._current_logic or logicData.is_converted then
        return false, "missing or converted AI"
    end

    local base = unit:base()
    if UT:isEscortUnit(unit)
        or (base and base.has_tag and (base:has_tag("boss") or base:has_tag("escort"))) then
        return false, "boss or escort"
    end

    local movement = unit:movement()
    local isCool = logicData.cool or (movement and movement.cool and movement:cool())
    if isCool then
        return false, "cool"
    end

    -- Standard specials are intentionally handled by this fallback. Ordinary
    -- enemies still need the side-effect-free missing/disabled surrender
    -- preset; neither branch probes a surrender objective.
    local isStandardSpecial = (base and base.has_tag and base:has_tag("special"))
        or UT.unsubduableAggressiveEnemySpecialCopTypes[copType]
    local isKnownUnsubduableOrdinaryEnemy = (characterTweak.surrender == nil or characterTweak.surrender == false)
        and UT.unsubduableAggressiveEnemyCopTypes[copType]

    if isStandardSpecial or isKnownUnsubduableOrdinaryEnemy then
        return true
    end

    return false, "not an eligible special or unsubduable type"
end

function UT:logKillUnsubduableAggressiveEnemyIntent(unit, copType, logicName, intent, detail)
    local unitKey = unit and unit:key()
    if not unitKey then
        return
    end

    local logged = UT.killUnsubduableAggressiveEnemyIntentLog[unitKey] or {}
    local eventKey = intent .. ":" .. tostring(detail or "")
    if logged[eventKey] then
        return
    end

    logged[eventKey] = true
    UT.killUnsubduableAggressiveEnemyIntentLog[unitKey] = logged
    UT.Log:info("[kill-unsubduable-aggressive-enemies-on-sight]["
        .. tostring(copType)
        .. "][unit=" .. tostring(unitKey)
        .. "] intent=" .. tostring(intent)
        .. " logic=" .. tostring(logicName)
        .. (detail and " detail=" .. tostring(detail) or ""))
end

function UT:killUnsubduableAggressiveEnemyOnSight(unit, attention, reaction, minimumReaction, logicName)
    if not UT.killUnsubduableAggressiveEnemiesOnSightEnabled
        or not UT:hasVerifiedCriminalSight(attention, reaction, minimumReaction) then
        return false
    end

    local copType = UT:getEnemyCopType(unit)
    local eligible, reason = UT:isEligibleUnsubduableAggressiveEnemy(unit)
    if not eligible then
        UT:logKillUnsubduableAggressiveEnemyIntent(unit, copType, logicName, "skip", reason)
        return false
    end

    local damage = unit:character_damage()
    if not damage or (damage.dead and damage:dead()) then
        UT:logKillUnsubduableAggressiveEnemyIntent(unit, copType, logicName, "skip", "missing or dead damage extension")
        return false
    end

    UT:logKillUnsubduableAggressiveEnemyIntent(unit, copType, logicName, "kill")

    -- damage_simple is the vanilla, host-authoritative damage path. It
    -- synchronizes the death, body, and normal pickup drop to peers while a
    -- nil attacker avoids awarding this automatic fallback as a player kill.
    local result = damage:damage_simple({
        variant = "bullet",
        damage = math.huge,
        pos = unit:position(),
        attack_dir = unit:rotation():y()
    })
    if not result or result.type ~= "death" then
        UT:logKillUnsubduableAggressiveEnemyIntent(unit, copType, logicName, "kill-failed", result and result.type or "no result")
        return false
    end

    UT.Log:info("[kill-unsubduable-aggressive-enemies-on-sight]["
        .. tostring(copType)
        .. "] killed-on-verified-sight")
    return true
end

function UT:getEnemyCopType(unit)
    local base = unit and unit:base()
    return base and base._tweak_table or "unknown"
end

function UT:convertAllEnemies()
    UT:setUnlimitedConversion(true)

    for key, data in pairs(managers.enemy:all_enemies()) do
        if not UT.GameUtility:isUnitAlive(data.unit) then
            goto continue
        end

        managers.groupai:state():convert_hostage_to_criminal(data.unit)
        managers.groupai:state():sync_converted_enemy(data.unit)
        ::continue::
    end

    UT:setUnlimitedConversion(false)
end

function UT:setXRay(enabled)
    UT.Utility:cloneClass(EnemyManager)
    if enabled then
        for key, data in pairs(managers.enemy:all_civilians()) do
            data.unit:contour():add("mark_enemy", false, UT.maxInteger)
        end

        for key, data in pairs(managers.enemy:all_enemies()) do
            data.unit:contour():add("mark_enemy", false, UT.maxInteger)
        end

        for key, unit in pairs(SecurityCamera.cameras) do
            unit:contour():add("mark_unit", false, UT.maxInteger)
        end

        function EnemyManager:register_civilian(unit, ...)
            EnemyManager.orig.register_civilian(self, unit, ...)
            unit:contour():add("mark_enemy", false, UT.maxInteger)
        end

        function EnemyManager:register_enemy(unit, ...)
            EnemyManager.orig.register_enemy(self, unit, ...)
            unit:contour():add("mark_enemy", false, UT.maxInteger)
        end

        function EnemyManager:on_civilian_died(unit, ...)
            EnemyManager.orig.on_civilian_died(self, unit, ...)
            unit:contour():remove("mark_enemy", false)
        end

        function EnemyManager:on_enemy_died(unit, ...)
            EnemyManager.orig.on_enemy_died(self, unit, ...)
            unit:contour():remove("mark_enemy", false)
        end
    else
        for key, data in pairs(managers.enemy:all_civilians()) do
            data.unit:contour():remove("mark_enemy", false)
        end

        for key, data in pairs(managers.enemy:all_enemies()) do
            data.unit:contour():remove("mark_enemy", false)
        end

        for key, unit in pairs(SecurityCamera.cameras) do
            unit:contour():remove("mark_unit", false)
        end

        EnemyManager.register_enemy = EnemyManager.orig.register_enemy
        EnemyManager.register_civilian = EnemyManager.orig.register_civilian
        EnemyManager.on_enemy_died = EnemyManager.orig.on_enemy_died
        EnemyManager.on_civilian_died = EnemyManager.orig.on_civilian_died
    end
    UT.xRayEnabled = enabled
end

function UT:setPreventAlarmTriggering(enabled)
    UT.Utility:cloneClass(GroupAIStateBase)
    if enabled then
        function GroupAIStateBase:on_police_called() end
    else
        GroupAIStateBase.on_police_called = GroupAIStateBase.orig.on_police_called
    end
    UT.preventAlarmTriggeringEnabled = enabled
end

function UT:setSubdueOnAlert(enabled)
    UT.subdueOnAlertEnabled = enabled and true or false
    UT.Log:info("Subdue on Alert " .. (UT.subdueOnAlertEnabled and "enabled" or "disabled"))
end

function UT:setSubdueOnDetection(enabled)
    UT.subdueOnDetectionEnabled = enabled and true or false
    UT.Log:info("Subdue on Detection " .. (UT.subdueOnDetectionEnabled and "enabled" or "disabled"))
end

function UT:setSubdueOnSuspicion(enabled)
    UT.subdueOnSuspicionEnabled = enabled and true or false
    UT.Log:info("Subdue on Suspicion " .. (UT.subdueOnSuspicionEnabled and "enabled" or "disabled"))
end

function UT:setSubdueAggressiveEnemiesOnSight(enabled)
    UT.subdueAggressiveEnemiesOnSightEnabled = enabled and true or false
    UT.Log:info("Subdue Aggressive Enemies on Sight " .. (UT.subdueAggressiveEnemiesOnSightEnabled and "enabled" or "disabled"))
end

function UT:setKillUnsubduableAggressiveEnemiesOnSight(enabled)
    UT.killUnsubduableAggressiveEnemiesOnSightEnabled = enabled and true or false
    UT.Log:info("Kill Unsubduable Aggressive Enemies on Sight " .. (UT.killUnsubduableAggressiveEnemiesOnSightEnabled and "enabled" or "disabled"))
end

function UT:setDisablePoliceTruckTurrets(enabled)
    UT.disablePoliceTruckTurretsEnabled = enabled and true or false
    UT.Log:info("Disable Police Truck Turrets " .. (UT.disablePoliceTruckTurretsEnabled and "enabled" or "disabled"))

    if not UT.disablePoliceTruckTurretsEnabled then
        return
    end

    local groupAIManager = managers and managers.groupai
    local groupAIState = groupAIManager and groupAIManager:state()
    local turrets = groupAIState and groupAIState:turrets()
    if not turrets then
        return
    end

    for _, unit in pairs(turrets) do
        local base = unit and unit:base()
        local tweakTableId = base and base._tweak_table
        UT:logPoliceTruckTurretObserved("already-registered", unit, tweakTableId)
        UT:disablePoliceTruckTurret(unit, tweakTableId)
    end
end

function UT:logPoliceTruckTurretObserved(event, unit, tweakTableId)
    if not UT.disablePoliceTruckTurretsEnabled then
        return
    end

    local unitName = unit and unit:name()
    UT.Log:info("[disable-police-truck-turrets] " .. tostring(event)
        .. " unit=" .. tostring(unitName)
        .. " tweak=" .. tostring(tweakTableId))
end

function UT:disablePoliceTruckTurret(unit, tweakTableId)
    if not UT.disablePoliceTruckTurretsEnabled
        or not UT.GameUtility:isServer()
        or tostring(tweakTableId) ~= "swat_van_turret_module" then
        return false
    end

    local damage = unit and unit:character_damage()
    if not damage or not damage.disable then
        return false
    end

    damage:disable(nil, "explosion")
    UT.Log:info("[disable-police-truck-turrets] disabled-on-spawn")
    return true
end

function UT:resetSubdueMissionToggles()
    UT.killUnsubduableAggressiveEnemyIntentLog = {}
    local toggles = {
        { enabledProperty = "subdueOnAlertEnabled", storeProperty = "enableSubdueOnAlert" },
        { enabledProperty = "subdueOnDetectionEnabled", storeProperty = "enableSubdueOnDetection" },
        { enabledProperty = "subdueOnSuspicionEnabled", storeProperty = "enableSubdueOnSuspicion" },
        { enabledProperty = "subdueAggressiveEnemiesOnSightEnabled", storeProperty = "enableSubdueAggressiveEnemiesOnSight" },
        { enabledProperty = "killUnsubduableAggressiveEnemiesOnSightEnabled", storeProperty = "enableKillUnsubduableAggressiveEnemiesOnSight" }
    }

    for _, toggle in ipairs(toggles) do
        UT[toggle.enabledProperty] = false
        UT:sendStorePropertyValue("mission", toggle.storeProperty, false)
    end

    UT.Log:info("Subdue mission toggles reset for heist restart")
end

function UT:setNoClip(enabled, speed)
    UT.noClipSpeed = speed
    UT.enableNoClip = enabled
    UT:setNoFallDamage(enabled or UT:getSetting("enable-no-fall-damage"))
    UT.noClipEnabled = enabled
end

function UT:updateNoClip(speed)
    if UT.GameUtility:isDriving() then
        return
    end

    local keyboard = Input:keyboard()
    local speed = keyboard.down(keyboard, UT.GameUtility:idString("left shift")) and speed * 2 or speed
    local x = keyboard.down(keyboard, UT.GameUtility:idString("w")) and 1 or keyboard.down(keyboard, UT.GameUtility:idString("s")) and -1 or 0
    local y = keyboard.down(keyboard, UT.GameUtility:idString("d")) and 1 or keyboard.down(keyboard, UT.GameUtility:idString("a")) and -1 or 0
    local z = keyboard.down(keyboard, UT.GameUtility:idString("space")) and 1 or keyboard.down(keyboard, UT.GameUtility:idString("left ctrl")) and -1 or 0
    local rotation = UT.GameUtility:getPlayerCameraRotation()
    local direction = rotation:x() * y + rotation:y() * x
    local delta = Vector3(direction.x, direction.y, z) * speed
    local position = UT.GameUtility:getPlayerPosition() + delta
    UT.GameUtility:teleportPlayer(position, rotation)
end

function UT:setInvisiblePlayer(enabled)
    if not UT.GameUtility:isPlayerUnitAlive() then
        return
    end

    local playerUnitKey = UT.GameUtility:getPlayerUnit():key()
    local groupAIState = managers.groupai:state()

    if enabled then
        UT.backup.playerAttentionObject = groupAIState._attention_objects.all[playerUnitKey]
        groupAIState:unregister_AI_attention_object(playerUnitKey)
    else
        groupAIState._attention_objects.all[playerUnitKey] = UT.backup.playerAttentionObject
        groupAIState:on_AI_attention_changed(playerUnitKey)
    end

    UT.invisiblePlayerEnabled = enabled
end

function UT:setDisableAI(enabled)
    UT.enableDisableAI = enabled
    if not enabled then
        for key, value in pairs(managers.enemy:all_civilians()) do
            value.unit:brain():set_active(true)
        end

        for key, value in pairs(managers.enemy:all_enemies()) do
            value.unit:brain():set_active(true)
        end

        if UT.disableCamerasEnabled then
            UT:disableCameras()
        else
            for key, unit in pairs(SecurityCamera.cameras) do
                unit:base()._detection_interval = 0.1
            end
        end

        if managers.groupai:state():turrets() then
            for key, unit in pairs(managers.groupai:state():turrets()) do
                unit:brain():set_active(true)
            end
        end
    end
    UT.disableAIEnabled = enabled
end

function UT:setDisableCameras(enabled)
    UT.disableCamerasEnabled = enabled and true or false

    if UT.disableCamerasEnabled then
        UT:disableCameras()
    else
        UT:restoreCameras()
    end

    UT.Log:info("Disable Cameras " .. (UT.disableCamerasEnabled and "enabled" or "disabled"))
end

function UT:disableCameras()
    for key, unit in pairs(SecurityCamera.cameras) do
        if UT.GameUtility:isUnitAlive(unit) then
            local cameraBase = unit:base()
            if UT.cameraDetectionIntervals[key] == nil then
                UT.cameraDetectionIntervals[key] = cameraBase._detection_interval
            end
            cameraBase._detection_interval = UT.maxInteger
        end
    end
end

function UT:restoreCameras()
    for key, detectionInterval in pairs(UT.cameraDetectionIntervals) do
        local unit = SecurityCamera.cameras[key]
        if UT.GameUtility:isUnitAlive(unit) then
            unit:base()._detection_interval = detectionInterval
        end
    end

    UT.cameraDetectionIntervals = {}
end

function UT:disableAI()
    for key, data in pairs(managers.enemy:all_civilians()) do
        if data.unit:brain():is_active() then
            data.unit:brain():set_active(false)
        end
    end

    for key, data in pairs(managers.enemy:all_enemies()) do
        if data.unit:brain():is_active() then
            data.unit:brain():set_active(false)
        end
    end

    for key, unit in pairs(SecurityCamera.cameras) do
        if unit:base()._detection_interval ~= UT.maxInteger then
            unit:base()._detection_interval = UT.maxInteger
        end
    end

    if managers.groupai:state():turrets() then
        for key, unit in pairs(managers.groupai:state():turrets()) do
            if unit:brain():is_active() then
                unit:brain():set_active(false)
            end
        end
    end
end

function UT:setRemoveTeamAI(enabled)
    if enabled then
        for i = 1, tweak_data.max_players - 1 do
            managers.groupai:state():remove_one_teamAI()
        end
    else
        managers.groupai:state():fill_criminal_team_with_AI()
    end
    UT.removeTeamAIEnabled = enabled
end

function UT:setSuspendPointOfNoReturnTimer(enabled)
    UT.Utility:cloneClass(GroupAIStateBase)
    if enabled then
        function GroupAIStateBase:_update_point_of_no_return() end
    else
        GroupAIStateBase._update_point_of_no_return = GroupAIStateBase.orig._update_point_of_no_return
    end
    UT.suspendPointOfNoReturnTimerEnabled = enabled
end

function UT:setUnlimitedPagers(enabled)
    tweak_data.player.alarm_pager.bluff_success_chance = { 1, 1, 1, 1, enabled and 1 or 0 }
    UT.unlimitedPagersEnabled = enabled
end

function UT:setAutoAnswerPagers(enabled)
    UT.autoAnswerPagersEnabled = enabled
end

function UT:setInstantDrilling(enabled)
    UT.Utility:cloneClass(TimerGui)
    if enabled then
        function TimerGui:_set_jamming_values() end

        function TimerGui:start()
            local timer = 0.01
            self:_start(timer)
            managers.network:session():send_to_peers_synched("start_timer_gui", self._unit, timer)
        end
    else
        TimerGui._set_jamming_values = TimerGui.orig._set_jamming_values
        TimerGui.start = TimerGui.orig.start
    end
    UT.instantDrillingEnabled = enabled
end

function UT:setNoCivilianKillPenalty(enabled)
    UT.Utility:cloneClass(MoneyManager)
    if enabled then
        function MoneyManager:civilian_killed() end
    else
        MoneyManager.civilian_killed = MoneyManager.orig.civilian_killed
    end
    UT.noCivilianKillPenaltyEnabled = enabled
end

function UT:getOutOfCustody()
    IngameWaitingForRespawnState.request_player_spawn()
end

function UT:setPlayerState(state)
    UT.GameUtility:setPlayerState(state)
end

function UT:teleportToPlayer(id)
    local name = managers.criminals:character_name_by_panel_id(id)

    if not name then
        return
    end

    local unit = managers.criminals:character_unit_by_name(name)

    if not unit then
        return
    end

    local position = unit:position()
    local rotation = unit:rotation()
    UT.GameUtility:teleportPlayer(position, rotation)
end

function UT:replenishHealth()
    local playerUnit = UT.GameUtility:getPlayerUnit()
    playerUnit:character_damage():replenish()

    if GameStateFilters.need_revive[UT.GameUtility:getGameState()] then
        UT.GameUtility:setPlayerState("standard")
    end
end

function UT:replenishAmmo()
    local playerUnit = UT.GameUtility:getPlayerUnit()
    for id, weapon in pairs(playerUnit:inventory():available_selections()) do
        if UT.GameUtility:isUnitAlive(weapon.unit) then
            weapon.unit:base():replenish()
            managers.hud:set_ammo_amount(id, weapon.unit:base():ammo_info())
        end
    end
end

function UT:replenishEquipment()
    managers.player._equipment.selections = {}

    local params = {
        slot = 1,
        equipment = managers.player:equipment_in_slot(1)
    }
    managers.player:add_equipment(params)

    if managers.player:has_category_upgrade("player", "second_deployable") then
        local params = {
            slot = 2,
            equipment = managers.player:equipment_in_slot(2)
        }
        managers.player:add_equipment(params)

        managers.player:switch_equipment()
        managers.player:switch_equipment()
    end
end

function UT:replenishCableTies()
    local params = {
        name = "cable_tie",
        amount = UT.maxInteger
    }
    managers.player:add_special(params)
end

function UT:replenishThrowables()
    managers.player:add_grenade_amount(UT.maxInteger, true)
end

function UT:replenishBodyBags()
    managers.player:add_body_bags_amount(UT.maxInteger)
end

function UT:throwBag(bagId)
    if not UT.carryVerifyDisabled then
        UT:disableCarryVerify()
    end

    local carryData = tweak_data.carry[bagId]

    if not carryData then
        return
    end

    local position = UT.GameUtility:getPlayerCameraPosition()
    local rotation = UT.GameUtility:getPlayerCameraRotation()
    local forward = UT.GameUtility:getPlayerCameraForward()
    local throwDistanceMultiplierUpgradeLevel = managers.player:upgrade_level("carry", "throw_distance_multiplier", 0)
    local localPeer = managers.network:session():local_peer()

    managers.player:server_drop_carry(bagId, 1, nil, nil, nil, position, rotation, forward, throwDistanceMultiplierUpgradeLevel, nil, localPeer)
end

function UT:addSpecialEquipment(specialEquipmentId)
    local tweakDataEquipmentsSpecials = UT.Utility:deepClone(tweak_data.equipments.specials)

    for _specialEquipmentId, specialEquipment in pairs(tweak_data.equipments.specials) do
        tweak_data.equipments.specials[_specialEquipmentId].max_quantity = UT.maxInteger
        tweak_data.equipments.specials[_specialEquipmentId].transfer_quantity = UT.maxInteger
    end

    local params = {
        name = specialEquipmentId,
        amount = 1,
        transfer = true,
        silent = true
    }
    managers.player:add_special(params)

    for _specialEquipmentId, specialEquipment in pairs(tweakDataEquipmentsSpecials) do
        tweak_data.equipments.specials[_specialEquipmentId].max_quantity = tweakDataEquipmentsSpecials[_specialEquipmentId].max_quantity
        tweak_data.equipments.specials[_specialEquipmentId].transfer_quantity = tweakDataEquipmentsSpecials[_specialEquipmentId].transfer_quantity
    end
end

function UT:openDoors()
    UT.GameUtility:interactFromTable(UT.interactions["open-doors"])
end

function UT:openWindows()
    UT.GameUtility:interactFromTable(UT.interactions["open-windows"])
end

function UT:openDepositBoxes()
    UT.GameUtility:interactFromTable(UT.interactions["open-deposit-boxes"])
end

function UT:cutFences()
    UT.GameUtility:interactFromTable(UT.interactions["cut-fences"])
end

function UT:openContainers()
    UT.GameUtility:interactFromTable(UT.interactions["open-containers"])
end

function UT:hackComputers()
    UT.GameUtility:interactFromTable(UT.interactions["hack-computers"])
end

function UT:placeDrills()
    UT.GameUtility:interactFromTable(UT.interactions["place-drills"], {
        filter = function(unit)
            local base = unit and unit.base and unit:base()
            return not (base and base.is_saw)
        end
    })
end

function UT:placeSawDevices()
    local levelId = Global.game_settings and Global.game_settings.level_id
    if levelId and UT.sawDeviceDeniedLevels[levelId] then
        UT.Log:debug("Saw-device placement blocked for level: " .. tostring(levelId))
        return
    end

    UT.GameUtility:interactFromTable(UT.interactions["place-drills"], {
        maxInteractions = 1,
        filter = function(unit)
            local base = unit and unit.base and unit:base()
            return base and base.is_saw
        end
    })
end

function UT:pickUpPackages()
    UT.GameUtility:interactFromTable(UT.interactions["pick-up-packages"])
end

function UT:openCrates()
    UT:setUnlimitedEquipment(true)
    UT.GameUtility:interactFromTable(UT.interactions["open-crates"])
    UT:setUnlimitedEquipment(UT:getSetting("enable-unlimited-equipment"))
end

function UT:barricadeWindows()
    UT:setUnlimitedEquipment(true)
    UT.GameUtility:interactFromTable(UT.interactions["barricade-windows"])
    UT:setUnlimitedEquipment(UT:getSetting("enable-unlimited-equipment"))
end

function UT:openAtms()
    UT:setUnlimitedEquipment(true)
    UT.GameUtility:interactFromTable(UT.interactions["open-atms"])
    UT:setUnlimitedEquipment(UT:getSetting("enable-unlimited-equipment"))
end

function UT:useKeycards()
    UT:setUnlimitedEquipment(true)
    UT.GameUtility:interactFromTable(UT.interactions["use-keycards"])
    UT:setUnlimitedEquipment(UT:getSetting("enable-unlimited-equipment"))
end

function UT:placeShapedCharges()
    UT:setUnlimitedEquipment(true)
    UT.GameUtility:interactFromTable(UT.interactions["place-shaped-charges"])
    UT:setUnlimitedEquipment(UT:getSetting("enable-unlimited-equipment"))
end

function UT:setSlowMotion(enabled, worldSpeed, playerSpeed)
    managers.time_speed:destroy()

    if enabled then
        if worldSpeed < 1 then
            local effect = {
                fade_in = 0,
                fade_in_delay = 0,
                fade_out = 0,
                speed = worldSpeed,
                sustain = UT.maxInteger,
                timer = "pausable"
            }
            managers.time_speed:play_effect("ut_world_slow_motion", effect)
        end

        if playerSpeed < 1 then
            local effect = {
                fade_in = 0,
                fade_in_delay = 0,
                fade_out = 0,
                speed = playerSpeed,
                sustain = UT.maxInteger,
                timer = "pausable",
                affect_timer = "player"
            }
            managers.time_speed:play_effect("ut_player_slow_motion", effect)
        end
    end
end

-- Driving

function UT:spawnAndDriveVehicle(vehicleId)
    local unitId = UT.vehicles[vehicleId]

    if not unitId then
        return
    end

    local idString = UT.GameUtility:idString(unitId)

    if not UT.GameUtility:isUnitLoaded(idString) then
        return
    end

    if UT.GameUtility:isDriving() then
        UT.GameUtility:setPlayerState("standard")
    end

    if UT.Utility:isEmptyTable(UT.spawnedVehicleUnits) then
        UT.Utility:cloneClass(BaseNetworkSession)
        function BaseNetworkSession:send_to_peers_synched(name, ...)
            if UT.Utility:inTable(name, {
                    "sync_vehicle_driving",
                    "sync_vehicle_set_input",
                    "sync_vehicle_state",
                    "sync_vehicle_player",
                    "sync_ai_vehicle_action",
                    "sync_vehicle_change_stance",
                    "sync_store_loot_in_vehicle",
                    "sync_give_vehicle_loot_to_player",
                    "sync_vehicle_interact_trunk"
                }) then
                return
            end

            self.orig.send_to_peers_synched(self, name, ...)
        end
    end

    local position = UT.GameUtility:getPlayerPosition()
    local rotation = UT.GameUtility:getPlayerCameraYawRotation()
    local vehicleUnit = UT.GameUtility:spawnUnit(idString, position, rotation)

    if not vehicleUnit then
        return
    end

    local localPeerId = UT.GameUtility:getLocalPeerId()
    local playerUnit = UT.GameUtility:getPlayerUnit()

    managers.player:server_enter_vehicle(vehicleUnit, localPeerId, playerUnit, "driver")

    UT.Utility:tableInsert(UT.spawnedVehicleUnits, vehicleUnit)
end

function UT:removeSpawnedVehicles()
    if UT.GameUtility:isDriving() then
        UT.GameUtility:setPlayerState("standard")
    end

    if not UT.Utility:isEmptyTable(UT.spawnedVehicleUnits) then
        BaseNetworkSession.send_to_peers_synched = BaseNetworkSession.orig.send_to_peers_synched
    end

    for index, unit in pairs(UT.spawnedVehicleUnits) do
        UT.GameUtility:deleteUnit(unit)
    end

    UT.spawnedVehicleUnits = {}
end

function UT:teleportToCrosshair()
    if UT.GameUtility:isDriving() then
        return
    end

    if UT.GameUtility:isPlayerUsingZipline() then
        return
    end

    local crosshairRay = UT.GameUtility:getCrosshairRay()

    if not crosshairRay then
        return
    end

    local offset = Vector3()
    mvector3.set(offset, UT.GameUtility:getPlayerCameraForward())
    mvector3.multiply(offset, 150)
    mvector3.add(crosshairRay.hit_position, offset)

    UT.GameUtility:teleportPlayer(crosshairRay.hit_position, UT.GameUtility:getPlayerCameraRotation())
end
