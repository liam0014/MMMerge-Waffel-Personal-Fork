-- Disable Waffel's permanent item destruction, leaving repairable wear intact.
-- Install in Scripts/General. No upstream files need to be edited.
-- Tested against the CONFIG upvalue layout in the 25.11.26 durability script.

function events.GameInitialized2()
    local MF = Merge.Functions
    local function report(message)
        MF.CustomNoPermanentItemDestruction = message
        if MF.LogInfo then
            MF.LogInfo("[Custom_NoPermanentItemDestruction] %s", message)
        end
    end

    local getter = MF.GetItemBreaksPtr
    if type(getter) ~= "function" then
        report("Not applied: GetItemBreaksPtr unavailable (old or changed durability script).")
        return
    end
    if not debug or type(debug.getupvalue) ~= "function" then
        report("Not applied: debug.getupvalue unavailable.")
        return
    end

    local i = 1
    while true do
        local name, value = debug.getupvalue(getter, i)
        if not name then break end
        if name == "CONFIG" and type(value) == "table"
            and type(value.breaks) == "table"
            and type(value.breaks.enabled) == "boolean" then
            value.breaks.enabled = false
            report("Disabled: permanent item destruction; ordinary wear and repairs unchanged.")
            return
        end
        i = i + 1
    end
    report("Not applied: durability CONFIG layout changed; review required.")
end
