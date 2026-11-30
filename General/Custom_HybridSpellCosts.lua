-- Custom_HybridSpellCosts.lua
-- MMMerge Waffel Edition (SpellsExtra.lua, November 2026 implementation)
-- Place in Scripts/General/. No original file changes required.
--
-- Scaling spells: base cost * (1 + factor * rank) * mastery multiplier.
-- Waffel's own SpellCostFactor supplies the spell category (0, .0125, .025).
-- Fixed-effect spells, free casts, class abilities, recovery and success are untouched.

local config = {
    MasteryMultiplier = { [1] = 1.00, [2] = 0.90, [3] = 0.80, [4] = 0.70 },
    MinimumPaidCost = 1,
    Loaded = false,
    AdjustedCalls = 0,
}
_G.CustomHybridSpellCosts = config

-- Pure calculation, also available from the in-game Lua console.
function config.Calculate(baseCost, factor, rank, mastery)
    if baseCost <= 0 or factor <= 0 or rank <= 0 then return baseCost end
    local multiplier = config.MasteryMultiplier[mastery]
    if not multiplier then return baseCost end
    return math.max(config.MinimumPaidCost,
        math.floor(baseCost * (1 + factor * rank) * multiplier + 1e-9))
end

local function adjustCost(t)
    if type(t.Spell) ~= "number" or t.Spell < 1 or t.Spell >= 133
        or type(t.Cost) ~= "number" or t.Cost <= 0
        or type(t.Caster) ~= "number" then return end

    -- Match the caster slot and skill lookup used in Waffel's casting hook.
    local slot = math.max(0, t.Caster - 35)
    if slot >= Party.count then return end
    local pl = Party[slot]
    if not pl then return end

    local mf = Merge and Merge.Functions
    if mf and mf.ClassAbilityOf and mf.ClassAbilityOf(pl, t.Spell) then return end

    local factor = SpellCostFactor(t.Spell)
    if type(factor) ~= "number" or factor <= 0 then return end
    local school = math.floor(t.Spell / 11 - 1 / 11) + 12
    local rank, mastery = SplitSkill(pl:GetSkill(school))
    if rank <= 0 or not config.MasteryMultiplier[mastery] then return end

    -- SpellCostRecovery runs BEFORE the original rank*mastery scaling.
    -- Cancel just that multiplier, leaving earlier cost modifiers intact.
    -- Both the cast and the spellbook then multiply by the original factor.
    local oldMultiplier = 1 + factor * rank * mastery
    local target = config.Calculate(t.Cost, factor, rank, mastery)
    -- Tiny epsilon prevents floating point truncation one point below target.
    t.Cost = (target + 1e-7) / oldMultiplier
    config.AdjustedCalls = config.AdjustedCalls + 1
end

-- Register after ordinary handlers, so existing item/passive reductions are
-- applied to the base cost before ours. The factor is defined in GameInitialized1.
function events.ScriptsLoaded()
    function events.GameInitialized2()
        if config.Loaded then return end
        if type(SpellCostFactor) ~= "function" then
            print("Custom_HybridSpellCosts: incompatible SpellsExtra.lua; disabled.")
            return
        end
        events.SpellCostRecovery = adjustCost
        config.Loaded = true
    end
end
