-- HUDSuspicion plays this event once when the local player reaches the
-- fully-detected state. Proxy only that call so the meter visuals and its
-- regular start/end audio remain vanilla.
Hooks:PostHook(HUDSuspicion, "init", "UltimateTrainerReplaceSuspicionDiscoveredSound", function(self)
    if not UT_REPLACE_SUSPICION_DISCOVERED_SOUND or self._utSuspicionSoundReplaced then
        return
    end

    local originalSoundSource = self._sound_source
    if not originalSoundSource or not originalSoundSource.post_event then
        return
    end

    self._utSuspicionSoundReplaced = true
    self._sound_source = {
        post_event = function(_, eventName, ...)
            if eventName == "hud_suspicion_discovered" then
                UT:playSubdueSound()
                return
            end

            return originalSoundSource:post_event(eventName, ...)
        end
    }
end)
