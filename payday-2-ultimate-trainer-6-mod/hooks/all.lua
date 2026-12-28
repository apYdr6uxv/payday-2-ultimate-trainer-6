if _G.__ut6_all_loaded then return end
_G.__ut6_all_loaded = true

log("[UT6] all.lua hook entered; RequiredScript=" .. tostring(RequiredScript) .. " UT=" .. tostring(UT))

if UT then
    UT:runHookAddons(RequiredScript)
end
