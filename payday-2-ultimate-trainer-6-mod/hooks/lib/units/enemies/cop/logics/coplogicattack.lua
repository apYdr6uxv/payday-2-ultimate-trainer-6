UT.Utility:cloneClass(CopLogicAttack)

function CopLogicAttack._upd_enemy_detection(data, is_synchronous)
    managers.groupai:state():on_unit_detection_updated(data.unit)

    data.t = TimerManager:game():time()
    local my_data = data.internal_data
    local delay = CopLogicBase._upd_attention_obj_detection(data, nil, nil)
    local new_attention, new_prio_slot, new_reaction = CopLogicIdle._get_priority_attention(data, data.detected_attention_objects, nil)
    local old_att_obj = data.attention_obj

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
    data.logic._chk_exit_attack_logic(data, new_reaction)

    if my_data ~= data.internal_data then
        return
    end

    if new_attention then
        if old_att_obj and old_att_obj.u_key ~= new_attention.u_key then
            CopLogicAttack._cancel_charge(data, my_data)

            my_data.flank_cover = nil

            if not data.unit:movement():chk_action_forbidden("walk") then
                CopLogicAttack._cancel_walking_to_cover(data, my_data)
            end

            CopLogicAttack._set_best_cover(data, my_data, nil)
        end
    elseif old_att_obj then
        CopLogicAttack._cancel_charge(data, my_data)

        my_data.flank_cover = nil
    end

    CopLogicBase._chk_call_the_police(data)

    if my_data ~= data.internal_data then
        return
    end

    data.logic._upd_aim(data, my_data)

    if not is_synchronous then
        CopLogicBase.queue_task(my_data, my_data.detection_task_key, CopLogicAttack._upd_enemy_detection, data, delay and data.t + delay, data.important and true)
    end

    CopLogicBase._report_detections(data.detected_attention_objects)
end
