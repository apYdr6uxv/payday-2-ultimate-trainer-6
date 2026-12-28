UT.Utility:cloneClass(CopActionAct)

function CopActionAct:init(action_desc, common_data)
    UT:logCivilianAlarmAction(common_data and common_data.unit, action_desc)
    return CopActionAct.orig.init(self, action_desc, common_data)
end
