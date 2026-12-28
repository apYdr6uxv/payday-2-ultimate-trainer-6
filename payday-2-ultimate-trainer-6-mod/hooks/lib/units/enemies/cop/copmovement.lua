UT.Utility:cloneClass(CopMovement)

function CopMovement:action_request(action_desc)
    if UT:subdueScriptedAlarmCivilian(self._unit, action_desc) then
        return false
    end

    return CopMovement.orig.action_request(self, action_desc)
end
