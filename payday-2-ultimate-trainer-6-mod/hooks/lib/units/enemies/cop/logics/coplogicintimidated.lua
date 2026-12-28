UT.Utility:cloneClass(CopLogicIntimidated)

function CopLogicIntimidated._update_enemy_detection(data, my_data)
    if UT:holdPendingPoliceSurrender(data.unit) then
        return
    end

    return CopLogicIntimidated.orig._update_enemy_detection(data, my_data)
end

function CopLogicIntimidated._unregister_rescue_SO(data, my_data)
    local rescuer = my_data and my_data.rescuer
    if rescuer then
        local brain = UT.GameUtility:isUnitAlive(rescuer) and rescuer:brain() or nil
        local objective = brain and brain:objective() or nil

        -- Mission-end AI shutdown can clear a rescuer's objective before the
        -- hostage exits intimidated logic. Vanilla then dereferences that nil
        -- objective in GroupAIStateBase:on_objective_failed. There is no
        -- remaining rescue assignment to fail, so clear the stale reference.
        if not objective then
            my_data.rescuer = nil
            return
        end
    end

    return CopLogicIntimidated.orig._unregister_rescue_SO(data, my_data)
end
