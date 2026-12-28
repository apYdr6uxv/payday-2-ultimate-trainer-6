UT.Utility:cloneClass(CivilianLogicIdle)

function CivilianLogicIdle._upd_detection(data)
    managers.groupai:state():on_unit_detection_updated(data.unit)

    data.t = TimerManager:game():time()
    local my_data = data.internal_data
    -- A subdue can move this civilian into surrender logic while an Idle
    -- detection task is still queued.  That new logic has no detection data;
    -- let the stale task end rather than feeding it to CopLogicBase.
    if data.name ~= "idle" or not my_data or not my_data.detection then
        return
    end

    local delay = CopLogicBase._upd_attention_obj_detection(data, nil, nil)
    if my_data ~= data.internal_data or data.name ~= "idle" then
        return
    end

    local new_attention, new_reaction = CivilianLogicIdle._get_priority_attention(data, data.detected_attention_objects)

    if UT:subdueUnitOnDetection(data.unit, new_attention, new_reaction, AIAttentionObject.REACT_SCARED, data.name) then
        return
    end

    CivilianLogicIdle._set_attention_obj(data, new_attention, new_reaction)

    if new_reaction and AIAttentionObject.REACT_SCARED <= new_reaction then
        local objective = data.objective
        local allow_trans, obj_failed = CopLogicBase.is_obstructed(data, objective, nil, new_attention)

        if allow_trans then
            local alert = {
                "vo_cbt",
                new_attention.m_head_pos,
                [5] = new_attention.unit
            }

            CivilianLogicIdle.on_alert(data, alert)

            if my_data ~= data.internal_data then
                return
            end
        end
    else
        CopLogicIdle._chk_focus_on_attention_object(data, my_data)
    end

    if not data.unit:movement():cool() and (not my_data.acting or not not data.unit:anim_data().act_idle) then
        local objective = data.objective

        if not objective or objective.interrupt_dis == -1 or objective.is_default then
            local alert = {
                "vo_cbt",
                data.m_pos
            }

            CivilianLogicIdle.on_alert(data, alert)

            if my_data ~= data.internal_data then
                return
            end
        end
    end

    if CopLogicIdle._chk_relocate(data) then
        return
    end

    CopLogicBase.queue_task(my_data, my_data.detection_task_key, CivilianLogicIdle._upd_detection, data, data.t + delay)
end

function CivilianLogicIdle.on_alert(data, alert_data)
    if UT.subdueOnAlertEnabled
        and UT.GameUtility:isServer()
        and UT:subdueUnitOnAlert(data.unit, alert_data[1]) then
        return
    end

    return CivilianLogicIdle.orig.on_alert(data, alert_data)
end
