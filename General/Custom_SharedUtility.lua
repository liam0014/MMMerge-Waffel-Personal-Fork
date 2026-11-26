local SK = const.Skills
local SC = const.Screens

_G.SharedUtilityEnabled = true

local busy = false

local function score(value)
    local s, m = SplitSkill(value)

    if m >= 4 then
        return 100000 + s
    end

    return s * m
end

local function bestPlayer(skill)
    local best, value = nil, 0

    for i = 0, Party.Count - 1 do
        local p = Party[i]

        if p:IsConscious() then
            local v = p:GetSkill(skill)

            if score(v) > score(value) then
                best, value = p, v
            end
        end
    end

    return best, value
end

-- Merchant
function events.GetMerchantTotalSkill(t)
    if not SharedUtilityEnabled or busy then return end

    busy = true

    local best = 0

    for i = 0, Party.Count - 1 do
        local p = Party[i]

        if p:IsConscious() then
            best = math.max(best, p:GetMerchantTotalSkill())
        end
    end

    t.Result = best
    busy = false
end

-- Disarm Traps
function events.GetDisarmTrapTotalSkill(t)
    if not SharedUtilityEnabled or busy then return end

    busy = true

    local p = bestPlayer(SK.DisarmTraps)

    if p then
        t.Result = p:GetDisarmTrapTotalSkill()
    end

    busy = false
end

-- Identify Item, Repair, Alchemy and Identify Monster
function events.GetSkill(t)
    if not SharedUtilityEnabled or busy then return end

    local screen = Game.CurrentScreen

    local inventory =
        screen == SC.Inventory or
        screen == SC.InventoryInShop or
        screen == SC.InventoryInChest or
        screen == SC.Chest

    local share =
        (inventory and t.Skill == SK.Repair) or
        (inventory and t.Skill == SK.IdentifyItem) or
        (inventory and t.Skill == SK.Alchemy) or
        (screen == SC.Game and t.Skill == SK.IdentifyMonster)

    if not share then return end

    busy = true

    local p, value = bestPlayer(t.Skill)

    if p then
        t.Result = value
    end

    busy = false
end

print("Shared utility skills enabled")
