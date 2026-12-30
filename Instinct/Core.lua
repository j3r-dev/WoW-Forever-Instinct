-- Instinct: helps in combat on WoW Forever, with features by class (druids and
-- warriors for now) (README.md).
--
-- Files (loaded in the order of Instinct.toc), sharing the addon table `ns`:
--   Locales/*.lua     strings of the addon's UI (ns.L)
--   Core.lua          helpers, saved variables (per character), /inst commands
--   Bars.lua          health, power and mana bars, combo points, in place of
--                     Blizzard's personal resource display; the target's health,
--                     level, name and target
--   TargetAuras.lua   the target's debuffs and buffs, right of its bar
--   Procs.lua         proc alerts on the bars: icon, power bar's color, sound
--   Clearcasting.lua  Clearcasting proc alert on the bars (druids)
--   Eclipse.lua       Eclipse proc alert: time for Starfire (druids)
--   BarClicks.lua     a click on the health or mana bar casts a spell or uses an
--                     item, chosen in the options
--   DruidSpells.lua   Barkskin's and Innervate's icons on the bars while they are
--                     up, and a border while Innervate is ready and mana is low
--   PartyCures.lua    a row of cells, to cure the party's poisons and curses
--                     with a click, those of the raid's other groups, and who
--                     lacks Mark of the Wild (druids)
--   BattleShout.lua   Battle Shout's icon left of the bars while it is up
--                     (warriors)
--   Options.lua       the addon's page in the game's options (Options > AddOns)
local ADDON_NAME, ns = ...
local L = ns.L

-- The bars, under the character.
local DEFAULT_POSITION = { point = "TOP", relativePoint = "CENTER", x = 0, y = -98 }
-- The target's bar, centered at the bottom of the screen's first quarter,
-- whatever its height.
local function defaultTargetPosition()
    return { point = "BOTTOM", relativePoint = "TOP", x = 0, y = -UIParent:GetHeight() / 4 }
end

-- Saved settings and their default values (the options' Defaults button too).
ns.DEFAULTS = {
    width = 260,
    barHeight = 20,
    fontSize = 14,
    showPercent = true,
    showValue = true,
    lowHealth = 30, -- % of health under which a red border lines the health bar
    healthOpacity = 90, -- %, each bar's own
    manaOpacity = 90, -- druids: in every form
    powerOpacity = 90, -- druids: energy and rage only
    targetOpacity = 90,
    hideWhenIdle = true, -- each bar at rest hides, out of combat
    idleDelay = 20, -- seconds out of combat before that
    targetWidth = 150, -- the target's bar, in % of the other bars' width
    onlyMyDebuffs = false, -- on the target, the player's debuffs only
    aurasUp = true, -- the target's debuffs and buffs go up from its bar, its target under it
    showTargetOfTarget = true, -- right of the target's bar
    hideBlizzardTarget = true, -- Blizzard's target frame, which the target's bar replaces
    -- What a click uses: "spell:<ID>", "item:<ID>" or "none" (BarClicks.lua).
    healthClick = "none", -- druids: Barkskin (at login, below)
    manaClick = "none", -- on the mana's row, the power bar for the other classes; druids: Innervate
    -- Druids
    sound = true, -- of the procs
    clearcasting = true, -- its alert
    eclipse = true, -- its alert
    partyCures = true, -- the party's cells, to cure poisons and curses
    poisonSpell = 2893, -- cast on a poison: Abolish Poison, or Cure Poison (8946)
    curesWidth = 260, -- the five cells together
    curesHeight = 28,
    raidCures = true, -- the raid's other groups too
    raidColumns = false, -- these groups side by side, each in a column, instead of one per line
    missingMark = true, -- Mark of the Wild's icon for each member without it
    innervateMana = 15, -- % of mana under which Innervate's border shows, while it is ready
    -- Warriors
    battleShout = true, -- its icon while it is up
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

-- Only while the diagnostics are on (/inst diag).
function ns.log(text)
    if ns.diag then ns.print(text) end
end

-- Whether the player knows the spell, nil if the game doesn't say.
function ns.isKnown(spellID)
    return ns.read(C_SpellBook.IsSpellKnown, spellID)
end

-- Whether a spell is off cooldown, the global cooldown left out: never secret.
-- The game tells whether it is the global one only during SPELL_UPDATE_COOLDOWN
-- (nil otherwise): outside this event, wasReady, what it said last.
function ns.isSpellReady(spellID, event, wasReady)
    local cooldown = ns.read(C_Spell.GetSpellCooldown, spellID)
    if not (cooldown and cooldown.isActive) then return true end
    if event == "SPELL_UPDATE_COOLDOWN" then return cooldown.isOnGCD == true end
    return wasReady
end

-- Not for a moment, probably around a loading screen: the game gives no power
-- type then (seen in game), and the spells' costs and cast times can be wrong.
function ns.isPlayerLoaded()
    return UnitPowerType("player") ~= nil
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
-- The game may refuse to move the bars in combat: the clicks' buttons hang on them.
local OUT_OF_COMBAT_COMMANDS = { unlock = true, lock = true }

-- /inst reset, and the options' Defaults button: every block back to its default
-- place. Out of combat only too.
function ns.resetPlaces()
    if InCombatLockdown() then
        ns.print(L.MOVE_IN_COMBAT)
        return
    end
    ns.db.position = CopyTable(DEFAULT_POSITION)
    ns.db.targetPosition = defaultTargetPosition()
    ns.db.curesPosition = nil -- under the bars again (PartyCures.lua)
    ns.db.raidPosition = nil -- right of the party's cells again
    ns.bars.place()
    if ns.isDruid then ns.partyCures.applySettings() end
    ns.print(L.RESET)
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
        ns.resetPlaces()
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
            ns.barClicks.diagnose()
            if ns.isDruid then
                ns.clearcasting.diagnose()
                ns.eclipse.diagnose()
                ns.druidSpells.diagnose()
                ns.partyCures.diagnose()
            end
            if ns.isWarrior then ns.battleShout.diagnose() end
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

-- Blizzard's target frame, hidden unless the options keep it: the target's bar
-- shows the same. It goes into a hidden frame, as the game shows it again for
-- each target, and back to its own parent when the option is off. The game
-- forbids moving it in combat: then at the end of combat (and again at the
-- next ones, with nothing left to do).
local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
local targetFrameHidden, targetFrameParent = false, nil
function ns.updateBlizzardTargetFrame()
    if not TargetFrame then return end -- replaced by another addon
    if InCombatLockdown() then
        hiddenParent:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if ns.db.hideBlizzardTarget and not targetFrameHidden then
        targetFrameParent = TargetFrame:GetParent()
        TargetFrame:SetParent(hiddenParent)
    elseif not ns.db.hideBlizzardTarget and targetFrameHidden then
        TargetFrame:SetParent(targetFrameParent)
    end
    targetFrameHidden = ns.db.hideBlizzardTarget
end
hiddenParent:SetScript("OnEvent", ns.updateBlizzardTargetFrame)

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    InstinctDB = InstinctDB or {}
    local db = InstinctDB
    local class = select(2, UnitClass("player"))
    ns.isDruid, ns.isWarrior = class == "DRUID", class == "WARRIOR"
    if ns.isDruid then
        ns.DEFAULTS.healthClick, ns.DEFAULTS.manaClick = "spell:22812", "spell:29166" -- Barkskin, Innervate
    end
    if db.spellClicks == false then db.healthClick, db.manaClick = "none", "none" end -- 1.0.0's option
    db.spellClicks = nil
    for key, value in pairs(ns.DEFAULTS) do
        if db[key] == nil then db[key] = value end
    end
    db.position = db.position or CopyTable(DEFAULT_POSITION)
    db.targetPosition = db.targetPosition or defaultTargetPosition()
    ns.db = db

    turnOffBlizzardBars()
    hideBlizzardBarsFromEditMode()
    ns.updateBlizzardTargetFrame()
    ns.bars.init()
    ns.barClicks.init()
    if ns.isDruid then
        ns.clearcasting.init()
        ns.eclipse.init()
        ns.druidSpells.init()
        ns.partyCures.init()
    end
    if ns.isWarrior then ns.battleShout.init() end
    ns.options.init()
    -- Last: Blizzard's aura container is the newest API the addon uses, an
    -- error there spares the rest.
    ns.targetAuras.init()
end)
