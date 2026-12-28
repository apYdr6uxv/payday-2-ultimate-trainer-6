UT.Utility:cloneClass(GroupAIStateBase)

function GroupAIStateBase:on_criminal_suspicion_progress(u_suspect, u_observer, status)
    if UT:subdueSuspicionObserver(u_observer, status) then
        return
    end

    return GroupAIStateBase.orig.on_criminal_suspicion_progress(self, u_suspect, u_observer, status)
end

function GroupAIStateBase:register_turret(unit, ...)
    local result = GroupAIStateBase.orig.register_turret(self, unit, ...)

    if UT.disablePoliceTruckTurretsEnabled then
        local base = unit and unit:base()
        local tweakTableId = base and base._tweak_table
        UT:logPoliceTruckTurretObserved("registered", unit, tweakTableId)
        UT:disablePoliceTruckTurret(unit, tweakTableId)
    end

    return result
end
