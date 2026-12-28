UT.Utility:cloneClass(CopBrain)

function CopBrain:on_alert(alert_data)
    -- NOTE: CopBrain:on_alert handles delivered alerts. Civilian direct visual
    -- detection reaches CivilianLogicIdle.on_alert and is handled by its separate
    -- hook. Cop direct visual detection bypasses both paths; see subdue-on-detection.
    if UT.subdueOnAlertEnabled
        and UT.GameUtility:isServer()
        and alert_data[5] ~= self._unit
        and UT:subdueUnitOnAlert(self._unit, alert_data[1]) then
        return
    end

    return CopBrain.orig.on_alert(self, alert_data)
end

function CopBrain:clbk_alarm_pager(...)
    CopBrain.orig.clbk_alarm_pager(self, ...)

    if not UT.autoAnswerPagersEnabled
        or not UT.GameUtility:isServer()
        or not self._alarm_pager_data
        or not managers.groupai:state():whisper_mode() then
        return
    end

    local player = managers.player:player_unit()
    if alive(player) then
        -- Complete the vanilla host-authoritative pager flow after it has
        -- activated. This preserves normal bluff limits and failure handling.
        self:on_alarm_pager_interaction("complete", player)
    end
end
