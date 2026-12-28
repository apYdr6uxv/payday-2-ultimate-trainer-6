UT.Utility:cloneClass(CopActionWalk)

local function is_host()
    return Network:is_server() or (Global.game_settings and Global.game_settings.single_player)
end

local function escort_speed_multiplier(action)
    if not is_host() or not UT.escortNpcSpeedMultiplierEnabled then
        return 1
    end

    local character_tweak = action._common_data and action._common_data.char_tweak
    if not character_tweak or not character_tweak.is_escort then
        return 1
    end

    return UT.escortNpcSpeedMultiplier or 1
end

function CopActionWalk:_get_max_walk_speed(...)
    local speeds = CopActionWalk.orig._get_max_walk_speed(self, ...)
    local multiplier = escort_speed_multiplier(self)
    if multiplier == 1 then
        return speeds
    end

    local multiplied_speeds = {}
    for direction, speed in pairs(speeds) do
        multiplied_speeds[direction] = speed * multiplier
    end
    return multiplied_speeds
end

function CopActionWalk:_get_current_max_walk_speed(...)
    return CopActionWalk.orig._get_current_max_walk_speed(self, ...) * escort_speed_multiplier(self)
end
