-- Instinct: helps in combat on WoW Forever, with features by class (druids for
-- now) (README.md).
--
-- Files (loaded in the order of Instinct.toc), sharing the addon table `ns`:
--   Locales/*.lua     strings of the addon's UI (ns.L)
--   Core.lua          helpers, saved variables (per character), /inst commands
--   Bars.lua          health, power and mana bars, combo points, in place of
--                     Blizzard's personal resource display; the target's health,
--                     level and name
--   TargetAuras.lua   the target's debuffs and buffs, right of its bar
--   Procs.lua         proc alerts on the bars: icon, power bar's color, sound
--   Clearcasting.lua  Clearcasting proc alert on the bars (druids)
--   Eclipse.lua       Eclipse proc alert: time for Starfire (druids)
--   SpellButtons.lua  a click on the health or mana bar casts Barkskin or
--                     Innervate on oneself (druids)
--   Options.lua       the addon's page in the game's options (Options > AddOns)
local ADDON_NAME, ns = ...
local L = ns.L

local DEFAULT_POSITION = { point = "CENTER", relativePoint = "CENTER", x = 0, y = -120 }

-- Saved settings and their default values (the options' Defaults button too).
ns.DEFAULTS = {
    width = 260,
    barHeight = 18,
    fontSize = 13,
    showPercent = true,
    showValue = true,
    lowHealth = 30, -- % of health under which a red border lines the health bar
    hideWhenIdle = true, -- each bar at rest hides, out of combat
    idleDelay = 30, -- seconds out of combat before that
    targetWidth = 130, -- the target's bar, in % of the other bars' width
    onlyMyDebuffs = false, -- on the target, the player's debuffs only
    -- Druids
    sound = true, -- of the procs
    clearcasting = true, -- its alert
    eclipse = true, -- its alert
    spellClicks = true, -- Barkskin and Innervate with a click on the bars
    innervateMana = 15, -- % of mana under which Innervate's border shows, while it is ready
}

---------------------------------------------------------------------------
-- Helpers. WoW Forever runs on the Midnight client: the game can hand addons
-- "secret" values that Lua may store, format and pass to widgets, but not
-- compare or compute with.
---------------------------------------------------------------------------

function ns.isSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) == true
end

-- Calls fn(...) without ever raising an error. Returns its first value, or nil
-- if fn is missing, fails or returns a secret: always exactly one value, so that
-- tostring(ns.read(...)) works.
function ns.read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and not ns.isSecret(value) then return value end
    return nil
end

function ns.print(text)
    print(L.PREFIX .. text)
end

-- The ## Version of Instinct.toc: tells which version is loaded in game.
function ns.addonVersion()
    return ns.read(C_AddOns.GetAddOnMetadata, ADDON_NAME, "Version") or "?"
end

-- A percentage (0 to 1) to an opacity, which the game evaluates even for a
-- secret value. Linear, like Blizzard's ScaleTo100: exactly its last value at 1.
-- points: { { x, y }, ... }
function ns.createCurve(points)
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Linear)
    for _, point in ipairs(points) do curve:AddPoint(point[1], point[2]) end
    return curve
end

-- 1 under the threshold (a percentage, 0 to 1), 0 from it: the opacity of what
-- warns of a low value, which the game evaluates even for a secret value.
function ns.createLowCurve(threshold)
    return ns.createCurve({ { 0, 1 }, { threshold - 0.0001, 1 }, { threshold, 0 }, { 1, 0 } })
end

---------------------------------------------------------------------------
-- /inst (or /instinct) commands
---------------------------------------------------------------------------

local DRUID_COMMANDS = { test = true, sound = true }
-- The game may refuse to move the bars in combat: the spell buttons hang on them.
local OUT_OF_COMBAT_COMMANDS = { unlock = true, lock = true, reset = true }

local function resetPosition()
    ns.db.position = CopyTable(DEFAULT_POSITION)
end

SLASH_INSTINCT1 = "/inst"
SLASH_INSTINCT2 = "/instinct"
SlashCmdList.INSTINCT = function(message)
    if not ns.db then return end -- not logged in yet
    local command = (message or ""):lower():match("^%s*(%S*)")
    if DRUID_COMMANDS[command] and not ns.isDruid then
        ns.print(L.DRUID_ONLY)
    elseif OUT_OF_COMBAT_COMMANDS[command] and InCombatLockdown() then
        ns.print(L.MOVE_IN_COMBAT)
    elseif command == "unlock" then
        ns.bars.setUnlocked(true)
        ns.print(L.UNLOCKED)
    elseif command == "lock" then
        ns.bars.setUnlocked(false)
        ns.print(L.LOCKED)
    elseif command == "reset" then
        resetPosition()
        ns.bars.place()
        ns.print(L.RESET)
    elseif command == "test" then
        ns.clearcasting.test()
        ns.eclipse.test()
    elseif command == "sound" then
        ns.db.sound = not ns.db.sound
        ns.print(ns.db.sound and L.SOUND_ON or L.SOUND_OFF)
    elseif command == "" or command == "options" then
        if InCombatLockdown() then
            ns.print(L.OPTIONS_IN_COMBAT) -- the game restricts opening its options
        else
            ns.options.open()
        end
    elseif command == "diag" then
        ns.diag = not ns.diag
        if ns.diag then
            ns.print(L.DIAG_ON:format(ns.addonVersion()))
            ns.bars.diagnose()
            if ns.isDruid then
                ns.clearcasting.diagnose()
                ns.eclipse.diagnose()
                ns.spellButtons.diagnose()
            end
        else
            ns.print(L.DIAG_OFF)
        end
    else
        ns.print(L.USAGE)
    end
end

-- The addon's entry in the minimap's addons menu (## AddonCompartmentFunc in
-- Instinct.toc): the options, as /inst opens them.
function Instinct_OnAddonCompartmentClick()
    SlashCmdList.INSTINCT("options")
end

---------------------------------------------------------------------------
-- Loading, at login: saved variables (InstinctDB), then the features.
---------------------------------------------------------------------------

-- Our bars replace Blizzard's personal resource display: its option
-- (Options > Combat) is turned off. Not in combat: the game may refuse it then.
local function turnOffBlizzardBars()
    if InCombatLockdown() or not GetCVarBool("nameplateShowSelf") then return end
    SetCVar("nameplateShowSelf", "0")
    ns.print(L.BLIZZARD_BARS_OFF:format(DISPLAY_PERSONAL_RESOURCE or "Personal Resource Display"))
end

-- Edit Mode still shows Blizzard's display with its option off, as its own
-- checkbox for it (greyed out by that option) stays checked: that checkbox is
-- turned off too, through the game's account setting. Edit Mode may have read
-- it already this session: then it takes effect at the next /reload.
local function hideBlizzardBarsFromEditMode()
    local setting = Enum.EditModeAccountSetting.ShowPersonalResourceDisplay
    for _, info in ipairs(C_EditMode.GetAccountSettings()) do
        if info.setting == setting and info.value ~= 0 then
            C_EditMode.SetAccountSetting(setting, 0)
            ns.print(L.BLIZZARD_EDIT_MODE_OFF)
        end
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    InstinctDB = InstinctDB or {}
    local db = InstinctDB
    for key, value in pairs(ns.DEFAULTS) do
        if db[key] == nil then db[key] = value end
    end
    db.position = db.position or CopyTable(DEFAULT_POSITION)
    ns.db = db

    turnOffBlizzardBars()
    hideBlizzardBarsFromEditMode()
    ns.isDruid = select(2, UnitClass("player")) == "DRUID"
    ns.bars.init()
    if ns.isDruid then
        ns.clearcasting.init()
        ns.eclipse.init()
        ns.spellButtons.init()
    end
    ns.options.init()
    -- Last: Blizzard's aura container is the newest API the addon uses, an
    -- error there spares the rest.
    ns.targetAuras.init()
end)
