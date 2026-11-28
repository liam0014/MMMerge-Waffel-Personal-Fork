-- Personal MMMerge Waffel Edition: earlier Enroth custom class promotions.
-- Install in Scripts/Global/ beside the UNMODIFIED upstream promotion script.
-- Based on upstream Global/MMMWE_CustomClassPromotions.lua blob
-- 039cdc9cbd0fd414ec9bb3e60e0f101549761d6c (checked 2026-11-28).
-- No quest bits, awards, class data or save variables are written here.
-- The original NPC topic, promotion function and preset-class routes are retained.

local TOPIC = "MMMWE_CustomPromotion_798"
local PREFIX = "[Custom_ClassPromotions] "
local COUNCIL = {
    {171, "Lord Kilburn's Shield"},
    {172, "Hourglass of Time"},
    {173, "Devil's Outpost"},
    {174, "Prince of Thieves"},
    {175, "Stable prices"},
    {176, "End winter"},
}

-- Use the same party-member award check as the previous local modification
-- and Waffel's CouncilAppearance.lua. Evaluate at conversation time.
local function hasAward(id)
    return Party.Count > 0 and not not Party[0].Awards[id]
end

local function councilCount()
    local count = 0
    for _, entry in ipairs(COUNCIL) do
        if hasAward(entry[1]) then count = count + 1 end
    end
    return count
end

local function firstGate()
    return hasAward(194)
end

local function secondGate()
    return councilCount() >= 3
end

-- MMExtension publishes NPC topic objects in Quests. Waffel's Done and
-- CanShow closures share a private promoter table. Locate it by name,
-- not by upvalue index; do not replace either callback or register a topic.
local function upvalue(fn, wanted)
    if type(fn) ~= "function" or not debug or
        type(debug.getupvalue) ~= "function" then return nil end
    local i = 1
    while true do
        local name, value = debug.getupvalue(fn, i)
        if not name then return nil end
        if name == wanted then return value end
        i = i + 1
    end
end

local function sameArray(a, b)
    if type(a) ~= "table" or #a ~= #b then return false end
    for i = 1, #b do
        if a[i] ~= b[i] then return false end
    end
    return true
end

local function getRules()
    local q = type(Quests) == "table" and Quests[TOPIC]
    if type(q) ~= "table" or q.NPC ~= 798 or q.Slot ~= 2 or
        q.Name ~= TOPIC then
        return nil, "Nicolai's original NPC topic was not found or changed."
    end
    local p = upvalue(q.Done, "promoter")
    if type(p) ~= "table" or p.NPC ~= 798 or p.Slot ~= 2 or
        upvalue(q.CanShow, "promoter") ~= p or #p ~= 2 then
        return nil, "Upstream promoter structure changed or is inaccessible."
    end
    local first, second = p[1], p[2]
    if type(first) ~= "table" or type(second) ~= "table" or
        not sameArray(first.From, {1}) or first.To ~= 2 or
        not sameArray(second.From, {2}) or second.To ~= 3 or
        type(first.Gate) ~= "function" or type(second.Gate) ~= "function" then
        return nil, "Upstream promotion stages changed."
    end
    return first, second
end

local function install()
    local first, second = getRules()
    if not first then return false, second end
    if first.Gate == firstGate and second.Gate == secondGate then
        return true, "active"
    end

    -- Fail closed if Waffel changes the original eligibility rules or another
    -- add-on already overrides them. Validate both before changing either.
    if not sameArray(upvalue(first.Gate, "bits"), {1191}) or
        not sameArray(upvalue(second.Gate, "bits"), {1124, 1125, 1126, 1127}) then
        return false, "Original gate signatures differ; restore the stock script or review compatibility."
    end

    local firstNeed = "you have returned me safely to Castle Ironfist"
    local secondNeed = "you have completed at least three High Council quests"
    -- Use English fallback if a later Waffel release changes its text API.
    local tx = Merge and Merge.Functions and Merge.Functions.Text
    if type(tx) == "function" then
        local ok1, text1 = pcall(tx, firstNeed)
        local ok2, text2 = pcall(tx, secondNeed)
        if ok1 and type(text1) == "string" then firstNeed = text1 end
        if ok2 and type(text2) == "string" then secondNeed = text2 end
    end
    first.Gate, first.Need = firstGate, firstNeed
    second.Gate, second.Need = secondGate, secondNeed
    return true, "active"
end

local lastReport
local function apply()
    local ok, active, reason = pcall(install)
    if not ok then reason, active = tostring(active), false end
    local report = active and "active" or ("NOT APPLIED: " .. tostring(reason))
    if report ~= lastReport then
        print(PREFIX .. report)
        lastReport = report
    end
end

-- Core/evt.lua loads ALL Global/*.lua before firing BeforeLoadMap.
-- This also runs on every save load/new game, after Quests is rebuilt.
-- Repeat on map changes; install() is idempotent for the same rules.
function events.BeforeLoadMap()
    apply()
end

-- Read-only diagnostic: checks the actual live topic and gates, not merely
-- whether this file has been loaded. Run with a save loaded.
local function status()
    local first, second = getRules()
    local active = first ~= nil and first.Gate == firstGate and second.Gate == secondGate
    print(PREFIX .. (active and "ACTIVE - both live gates overridden" or "NOT ACTIVE"))
    if not first then
        print(PREFIX .. tostring(second))
    elseif not active then
        print(PREFIX .. "The registered gate functions do not match this add-on.")
    end
    print("Nicolai returned (award 194): " .. tostring(firstGate()))
    for _, entry in ipairs(COUNCIL) do
        print(string.format("%d %s: %s", entry[1], entry[2], tostring(hasAward(entry[1]))))
    end
    print(string.format("Council quests completed: %d/6 (3 required)", councilCount()))
    if active then
        print("First promotion gate: " .. tostring(first.Gate()))
        print("Neutral second promotion gate: " .. tostring(second.Gate()))
    end
    return active
end

_G.CustomClassPromotionsStatus = status
function events.LeaveGame()
    if _G.CustomClassPromotionsStatus == status then
        _G.CustomClassPromotionsStatus = nil
    end
end
