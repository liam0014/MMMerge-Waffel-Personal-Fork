-- Custom_NoPermanentDeathPenalties.lua
-- MMMerge Waffel Edition: disable permanent death/eradication stat loss and
-- soul fatigue without editing upstream files. Install in Scripts/General.
-- Reviewed against MMMWE_Conditions.lua, 18-25 November 2026, including
-- current upstream blob 26b0931bb2490fc22cd6061003ca0419e5405dfa.
-- No new Tick handler or timer. Existing permanent losses are NOT restored.

local installedScan
local lastReport

local function functions()
    return Merge and Merge.Functions
end

local function report(message)
    local MF = functions()
    if not MF then return end
    MF.CustomNoPermanentDeathPenalties = message
    if message ~= lastReport then
        lastReport = message
        if type(MF.LogInfo) == "function" then
            pcall(MF.LogInfo, "[Custom_NoPermanentDeathPenalties] %s", message)
        end
    end
end

local function findUpvalue(fn, wanted)
    if type(fn) ~= "function" or not debug or
            type(debug.getupvalue) ~= "function" then return end
    local i = 1
    while true do
        local name, value = debug.getupvalue(fn, i)
        if not name then return end
        if name == wanted then return i, value end
        i = i + 1
    end
end

local function fromConditions(fn)
    if type(fn) ~= "function" or not debug or
            type(debug.getinfo) ~= "function" then return false end
    local info = debug.getinfo(fn, "S")
    local source = info and info.source or ""
    source = source:gsub("\\", "/"):lower()
    -- MMExtension loads files with a filename chunk name; reject other sources.
    return source:match("^@.*[/]mmmwe_conditions%.lua$") ~= nil
        or source == "@mmmwe_conditions.lua"
end

local function clearDeathState(st)
    if type(st) ~= "table" then return end
    st.Loss = nil       -- elapsed-time tracker for permanent attribute loss
    st.Out = nil        -- death/eradication timestamp (boolean in older versions)
    st.Revivals = nil   -- nil is zero soul fatigue in upstream
    st.Blessed = nil    -- GM Divine Intervention / Aqua Vitae fatigue marker
end

local function clearAllDeathState()
    local saved = vars and vars.MMMWE_Cond
    if type(saved) ~= "table" then return end
    -- Includes dismissed characters, not just current party members.
    for _, st in pairs(saved) do clearDeathState(st) end
end

-- Replaces only the private death-penalty function inside the existing scan.
-- Do not call the original function, modify attributes or touch conditions.
local function noPermanentDeathPenalties(pl)
    local saved = vars and vars.MMMWE_Cond
    if type(saved) == "table" then
        clearDeathState(saved[pl:GetIndex()])
    end
end

local function isActive()
    local MF = functions()
    local scan = MF and MF.ConditionsScan
    if not scan or scan ~= installedScan then return false end
    local i, fn = findUpvalue(scan, "runStatLoss")
    return i ~= nil and fn == noPermanentDeathPenalties
end

local function apply()
    local MF = functions()
    if not MF then return end
    if isActive() then return end
    if not debug or type(debug.getupvalue) ~= "function"
            or type(debug.setupvalue) ~= "function"
            or type(debug.getinfo) ~= "function" then
        report("NOT APPLIED: required Lua debug functions unavailable.")
        return
    end
    local scan, settings = MF.ConditionsScan, MF.ConditionSettings
    if type(scan) ~= "function" then
        report("NOT APPLIED: ConditionsScan unavailable (disabled, older or changed upstream).")
        return
    end
    local index, original = findUpvalue(scan, "runStatLoss")
    -- Validate the known implementation, not just an upvalue's position/name.
    local _, config = findUpvalue(original, "C")
    local _, state = findUpvalue(original, "state")
    local _, stats = findUpvalue(original, "STATS")
    local _, co = findUpvalue(original, "CO")
    if not index or not fromConditions(scan) or not fromConditions(original)
            or type(settings) ~= "table" or config ~= settings
            or type(settings.StatLossDead) ~= "number"
            or type(settings.StatLossErad) ~= "number"
            or type(state) ~= "function" or not fromConditions(state)
            or type(stats) ~= "table" or #stats ~= 6
            or type(co) ~= "table" or co ~= const.Condition then
        report("NOT APPLIED: upstream death-penalty layout changed; review required.")
        return
    end
    local expected = {Might=true, Intellect=true, Personality=true,
                      Endurance=true, Accuracy=true, Speed=true}
    for _, name in ipairs(stats) do
        if not expected[name] then
            report("NOT APPLIED: upstream death-penalty attributes changed; review required.")
            return
        end
        expected[name] = nil
    end
    -- Also require the known separation from unrelated condition handlers.
    for _, name in ipairs({"runDot", "runLight", "runShown", "runUnconscious", "checkWeakness"}) do
        local _, fn = findUpvalue(scan, name)
        if not fromConditions(fn) then
            report("NOT APPLIED: upstream condition scan layout changed; review required.")
            return
        end
    end
    if debug.setupvalue(scan, index, noPermanentDeathPenalties) ~= "runStatLoss" then
        report("NOT APPLIED: could not replace runStatLoss.")
        return
    end
    installedScan = scan
    if not isActive() then
        report("NOT APPLIED: live upvalue verification failed.")
        return
    end
    report("ACTIVE: permanent death/eradication stat loss and soul fatigue disabled.")
end

local function applySafely()
    local ok, err = pcall(apply)
    if not ok then report("NOT APPLIED: " .. tostring(err)) end
end

local function cleanIfActive()
    if isActive() then clearAllDeathState() end
end

-- Read-only live verification, rather than merely reporting initial success.
local function status()
    local MF = functions()
    if not isActive() then
        local reason = MF and MF.CustomNoPermanentDeathPenalties
        if reason and reason:sub(1, 11) == "NOT APPLIED" then return reason end
        return "NOT ACTIVE: live ConditionsScan override not found; review required."
    end
    local saved = vars and vars.MMMWE_Cond
    if not vars then return "ACTIVE: runStatLoss replaced; no save loaded." end
    local fatigue, pending, blessed = 0, 0, 0
    if type(saved) == "table" then
        for _, st in pairs(saved) do
            if type(st) == "table" then
                if (tonumber(st.Revivals) or 0) ~= 0 then fatigue = fatigue + 1 end
                if st.Loss ~= nil or st.Out ~= nil then pending = pending + 1 end
                if st.Blessed ~= nil then blessed = blessed + 1 end
            end
        end
    end
    return string.format("ACTIVE: runStatLoss replaced; characters with soul fatigue: %d; pending loss/death trackers: %d; transient blessing markers: %d.", fatigue, pending, blessed)
end

function events.GameInitialized2()
    local MF = functions()
    if MF then MF.CustomNoPermanentDeathPenaltiesStatus = status end
    applySafely()
end

-- Recheck after general initialisation and before upstream AfterLoadMap scan.
function events.LoadMap()
    local MF = functions()
    if MF then MF.CustomNoPermanentDeathPenaltiesStatus = status end
    applySafely()
    cleanIfActive()
end

-- Clean all saved roster entries (including inactive characters).
function events.AfterLoadMap()
    cleanIfActive()
end

-- Upstream blessing hooks can briefly write a harmless Blessed timestamp.
-- The replacement clears it during the normal scan, and these hooks ensure
-- no old fatigue/tracker state is carried forward in newly written saves.
function events.BeforeSaveGame()
    cleanIfActive()
end

function events.BeforeNewGameAutosave()
    cleanIfActive()
end
