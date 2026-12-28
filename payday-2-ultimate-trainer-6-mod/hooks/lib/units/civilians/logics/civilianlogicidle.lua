UT.Utility:cloneClass(CivilianLogicIdle)

function CivilianLogicIdle.on_alert(data, alert_data)
    if UT.subdueOnAlertEnabled
        and UT.GameUtility:isServer()
        and UT:subdueUnitOnAlert(data.unit, alert_data[1]) then
        return
    end

    return CivilianLogicIdle.orig.on_alert(data, alert_data)
end
