-- Custom_SkillPointsPerLevel.lua
-- MMMerge / Waffel Edition (MM8 engine)
-- Place in Scripts/General. No original scripts or executable patches required.
-- Adds one skill point for each newly trained level 2-49.
-- From level 50 onwards the normal progression is untouched.
-- Existing levels, hireling starting points and quest rewards are not backdated.

local MAX_BOOSTED_AWARD = 10
local BONUS_PER_LEVEL = 1
local pending

local function StandardAward(level)
    return 5 + math.floor(level / 10)
end

local function BonusForLevel(level)
    local standard = StandardAward(level)
    return math.max(0, math.min(BONUS_PER_LEVEL, MAX_BOOSTED_AWARD - standard))
end

local function TrainingHouse()
    if Game.CurrentScreen ~= const.Screens.House then return end
    local id = Game.GetCurrentHouse()
    if id and id > 0 and Game.Houses[id].Type == const.HouseType.Training then
        return id
    end
end

-- Match the native award for all levels gained. This deliberately avoids
-- giving points for a level change alone (e.g. a console edit).
local function AwardsBetween(oldLevel, newLevel)
    local standard, bonus = 0, 0
    for level = oldLevel + 1, newLevel do
        standard = standard + StandardAward(level)
        bonus = bonus + BonusForLevel(level)
    end
    return standard, bonus
end

local function SettleTraining()
    if not pending then return end
    for i, pl in Party do
        local id = Party.PlayersIndexes[i]
        local previous = pending.players[id]
        if previous and pl.LevelBase > previous.level then
            local native, bonus = AwardsBetween(previous.level, pl.LevelBase)
            local gained = pl.SkillPoints - previous.points
            if gained == native then
                if bonus > 0 then
                    pl.SkillPoints = pl.SkillPoints + bonus
                end
                -- Consume this change once, even if a later callback runs too.
                previous.level = pl.LevelBase
                previous.points = pl.SkillPoints
            end
        end
    end
end

-- Action is dispatched before the native UI action. Capture the party by
-- roster index, not by selected slot. Also settle any preceding queued action.
function events.Action(t)
    if pending then SettleTraining() end
    pending = nil
    if t.Handled or not TrainingHouse() then return end
    local snapshot = {}
    for i, pl in Party do
        snapshot[Party.PlayersIndexes[i]] = {
            level = pl.LevelBase,
            points = pl.SkillPoints,
        }
    end
    pending = {players = snapshot, ticks = 0}
end

-- Check after the engine has processed training. Keep the snapshot briefly
-- in case a nested tick occurs while the engine is still processing the action.
function events.Tick()
    if not pending then return end
    SettleTraining()
    pending.ticks = pending.ticks + 1
    if pending.ticks >= 4 or not TrainingHouse() then
        pending = nil
    end
end

-- House redraw provides an additional opportunity to catch completed training.
function events.HouseMovieFrame()
    if pending then SettleTraining() end
end

function events.BeforeSaveGame()
    if pending then SettleTraining() end
    pending = nil
end

-- Do not compare characters from different maps or saved games.
function events.BeforeLoadMap()
    pending = nil
end

function events.LeaveGame()
    pending = nil
end

-- Read-only console diagnostic: prints the configured award for a level.
-- Example: print(Merge.Functions.CustomSkillPointsPerLevel(49)) --> 10
function Merge.Functions.CustomSkillPointsPerLevel(level)
    return StandardAward(level) + BonusForLevel(level)
end
