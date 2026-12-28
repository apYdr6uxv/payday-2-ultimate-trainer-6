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

