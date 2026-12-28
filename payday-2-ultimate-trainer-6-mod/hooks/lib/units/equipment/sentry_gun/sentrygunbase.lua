UT.Utility:cloneClass(SentryGunBase)

function SentryGunBase:activate_as_module(teamType, tweakTableId, ...)
    local result = SentryGunBase.orig.activate_as_module(self, teamType, tweakTableId, ...)
    UT:logPoliceTruckTurretObserved("module-activation", self._unit, tweakTableId)
    UT:disablePoliceTruckTurret(self._unit, tweakTableId)
    return result
end
