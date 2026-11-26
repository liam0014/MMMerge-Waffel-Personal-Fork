local last = {}
local interval = 100

_G.HoldActionsEnabled = true

function events.KeyDown(t)
    if not HoldActionsEnabled then return end
    if Game.CurrentScreen ~= 0 then return end
    if Game.MainMenuCode ~= -1 then return end
    if not t.WasPressed then return end

    local action

    if t.Key == 32 then
        action = 404
    elseif t.Key == 69 then
        action = 23
    elseif t.Key == 81 then
        local i = Game.CurrentPlayer
        if i < 0 then return end

        local p = Party[i]
        action = p.QuickSpell > 0 and 25 or 23
    else
        return
    end

    local now = timeGetTime()

    if now - (last[t.Key] or 0) < interval then
        return
    end

    last[t.Key] = now
    Game.Actions:Add(action, 0, 0)
end

print("Hold-to-repeat enabled")
