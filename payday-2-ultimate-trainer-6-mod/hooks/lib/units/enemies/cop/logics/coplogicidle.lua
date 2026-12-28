UT.Utility:cloneClass(CopLogicIdle)

function CopLogicIdle._upd_enemy_detection(data)
    managers.groupai:state():on_unit_detection_updated(data.unit)

    data.t = TimerManager:game():time()
    local my_data = data.internal_data
    local delay = CopLogicBase._upd_attention_obj_detection(data, nil, nil)
    local new_attention, new_prio_slot, new_reaction = CopLogicIdle._get_priority_attention(data, data.detected_attention_objects)

    if UT:killUnsubduableAggressiveEnemyOnSight(data.unit, new_attention, new_reaction, AIAttentionObject.REACT_SCARED, data.name) then
        return delay
    end

    if UT:subdueUnitOnDetection(data.unit, new_attention, new_reaction, AIAttentionObject.REACT_SCARED, data.name) then
        return delay
    end

    if UT:subdueAggressiveEnemyOnSight(data.unit, new_attention, new_reaction, AIAttentionObject.REACT_SCARED) then
        return delay
    end

    CopLogicBase._set_attention_obj(data, new_attention, new_reaction)

    if new_reaction and AIAttentionObject.REACT_SUSPICIOUS < new_reaction then
        local objective = data.objective
        local wanted_state = nil
        local allow_trans, obj_failed = CopLogicBase.is_obstructed(data, objective, nil, new_attention)

        if allow_trans then
            wanted_state = CopLogicBase._get_logic_state_from_reaction(data)
        end

        if wanted_state and wanted_state ~= data.name then
            if obj_failed then
                data.objective_failed_clbk(data.unit, data.objective)
            end

            if my_data == data.internal_data then
                CopLogicBase._exit(data.unit, wanted_state)
            end
        end
    end

    if my_data == data.internal_data then
        CopLogicBase._chk_call_the_police(data)

        if my_data ~= data.internal_data then
            return delay
        end
    end

    return delay
end
