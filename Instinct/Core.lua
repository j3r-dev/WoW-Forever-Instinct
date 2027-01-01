-- Instinct: helps in combat on WoW Forever, with features for every class and others
-- by class (README.md).
--
-- Files (loaded in the order of Instinct.toc), sharing the addon table `ns`:
--   Locales/*.lua     strings of the addon's UI (ns.L)
--   Core.lua          helpers, saved variables (per character), /inst commands
--   Bars.lua          health, power and mana bars, combo points, in place of
--                     Blizzard's personal resource display; the target's health,
--                     level, name and target
--   TargetAuras.lua   the target's debuffs and buffs, right of its bar
--   TargetCast.lua    what the target casts, under its bar
--   Procs.lua         proc alerts on the bars: icon, power bar's color, sound
--   Clearcasting.lua  Clearcasting proc alert on the bars (druids)
--   Eclipse.lua       Eclipse proc alert: time for Starfire (druids)
--   BarClicks.lua     a click on the health or mana bar casts a spell or uses an
--                     item, chosen in the options
--   DruidSpells.lua   Barkskin's and Innervate's icons on the bars while they are
--                     up, and a border while Innervate is ready and mana is low
--   GroupFrames.lua   the player, the group and the raid, a cell per member, in
--                     place of Blizzard's frames
--   PartyCures.lua    squares at the end of these cells, to cure the poisons and
--                     the curses and to heal with a click (druids)
--   MissingBuffs.lua  beside these cells, who lacks the player's buffs (druids,
--                     mages, priests and paladins)
--   Enemies.lua       the monsters that fight, a bar per enemy
--   BattleShout.lua   Battle Shout's icon left of the bars while it is up
--                     (warriors)
--   Options.lua       the addon's page in the game's options (Options > AddOns)
local ADDON_NAME, ns = ...
local L = ns.L

-- The bars, under the character.
local DEFAULT_POSITION = { point = "TOP", relativePoint = "CENTER", x = 0, y = -98 }
-- The group's cells, on the left where Blizzard's are, beside its raid tools' tab. With
-- room above for another group, in a raid of 10, and two of its members' pets.
local DEFAULT_GROUP_POSITION = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 26, y = -330 }
-- The enemies' bars, right of the character.
local DEFAULT_ENEMIES_POSITION = { point = "TOPRIGHT", relativePoint = "RIGHT", x = -260, y = 120 }

local OUT_OF_RANGE_ALPHA = 0.4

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
    targetCast = true, -- what the target casts, under its bar
    hideBlizzardTarget = true, -- Blizzard's target frame, which the target's bar replaces
    enemyBars = true, -- the monsters that fight, from two of them, during the player's fights
    enemyTargets = true, -- who each one targets, right of its bar
    enemyAuras = true, -- its crowd controls, the player's own debuffs, its buffs, under its bar
    -- What a click uses: "spell:<ID>", "item:<ID>" or "none" (BarClicks.lua).
    healthClick = "none", -- druids: Barkskin (at login, below)
    manaClick = "none", -- on the mana's row, the power bar for the other classes; druids: Innervate
    groupFrames = true, -- the player's, the group's and the raid's cells, in place of Blizzard's frames
    ownGroupWidth = 220, -- a cell of the player's own group, with the first square (druids)
    cellHeight = 46, -- all the cells': room between the name and the auras
    raidCellWidth = 130, -- a cell of the raid's other groups, with its first square too
    raidLines = false, -- these groups one per line, instead of one per column
    missingBuffs = true, -- the player's: an icon for each member without them (MissingBuffs.lua)
    -- Druids
    -- What a click on the cells' squares casts: a spell's ID, or 0 (PartyCures.lua).
    square1Left = 2893, -- Abolish Poison
    square1Right = 2782, -- Remove Curse
    square2Left = 774, -- Rejuvenation
    square2Right = 8936, -- Regrowth
    square3Left = 5185, -- Healing Touch
    square3Right = 17116, -- Nature's Swiftness, then Healing Touch
    partySwiftmend = true, -- one in the cell, for Swiftmend
    squaresShown = true, -- these squares, all at once: the +/- button
    sound = true, -- of the procs
    clearcasting = true, -- its alert
    eclipse = true, -- its alert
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

-- Shown or not through its opacity, by a boolean that can be secret, or nil.
function ns.showIf(region, value)
    if not ns.isSecret(value) then value = value == true end
    region:SetAlphaFromBoolean(value, 1, 0)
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

-- A spell's name, the same for all its ranks, nil unless the player knows one. Cast by
-- name, it is at the highest one known.
function ns.knownSpellName(spellID)
    local name = ns.read(C_Spell.GetSpellName, spellID)
    return ns.read(C_Spell.GetSpellInfo, name) and name -- by name: the player's own spells only
end

-- The opacity of what casts a spell, by its name, on a member of the group: dimmed out of
-- range. The game says nothing (nil) when it can't tell: dimmed then only for who is too
-- far for the game to see, in another zone for instance.
function ns.rangeAlpha(spell, unit)
    local inRange = ns.read(C_Spell.IsSpellInRange, spell, unit)
    if inRange == nil then inRange = ns.read(UnitIsVisible, unit) ~= false end
    return inRange and 1 or OUT_OF_RANGE_ALPHA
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
    ns.db.targetPlace = nil -- with room for its auras again
    ns.db.groupPosition = CopyTable(DEFAULT_GROUP_POSITION)
    ns.db.raidPlace = nil -- by the group's cells again
    ns.db.enemiesPosition = CopyTable(DEFAULT_ENEMIES_POSITION)
    ns.bars.place()
    ns.groupFrames.applySettings()
    ns.enemies.applySettings()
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
            ns.groupFrames.diagnose()
            if ns.isDruid then
                ns.clearcasting.diagnose()
                ns.eclipse.diagnose()
                ns.druidSpells.diagnose()
                ns.partyCures.diagnose()
            end
            ns.missingBuffs.diagnose()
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

-- Blizzard's frames that the addon's replace, hidden unless the options (their
-- setting here) keep them. They go into a hidden frame, as the game shows them
-- again for each target or group, and back to their own parent when the option is
-- off. The game forbids moving them in combat: then at the end of combat (and
-- again at the next ones, with nothing left to do).
-- PlayerFrame holds the frame of the player's pet too, PartyFrame both styles of
-- the group's frames. Of the raid's, only the cells: the tools at the side of the
-- screen stay (ready check, markers...).
local REPLACED_FRAMES = {
    TargetFrame = "hideBlizzardTarget",
    PlayerFrame = "groupFrames",
    PartyFrame = "groupFrames",
    CompactRaidFrameContainer = "groupFrames",
}
local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
local ownParents = {} -- of the frames hidden, by name

-- The cast bar must not hide with the player's frame, where Edit Mode can lock it.
local function keepCastBar()
    if ownParents.PlayerFrame and PlayerCastingBarFrame:GetParent() == PlayerFrame then
        PlayerCastingBarFrame:SetParent(UIParent) -- still placed by the game, under the frame hidden
    end
end
hooksecurefunc("PlayerFrame_AttachCastBar", keepCastBar)

function ns.updateBlizzardFrames()
    if InCombatLockdown() then
        hiddenParent:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    for name, setting in pairs(REPLACED_FRAMES) do
        local frame, hide = _G[name], ns.db[setting]
        if frame and hide and not ownParents[name] then -- no frame: replaced by another addon
            ownParents[name] = frame:GetParent()
            frame:SetParent(hiddenParent)
        elseif not hide and ownParents[name] then
            frame:SetParent(ownParents[name])
            ownParents[name] = nil
        end
    end
    keepCastBar()
    -- Nor the shamans' totems, in there with the pet, which they don't have.
    if ns.isShaman then PlayerBottomManagedFrameContainer:SetParent(UIParent) end
end
hiddenParent:SetScript("OnEvent", ns.updateBlizzardFrames)

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    InstinctDB = InstinctDB or {}
    local db = InstinctDB
    local class = select(2, UnitClass("player"))
    ns.isDruid, ns.isWarrior, ns.isShaman = class == "DRUID", class == "WARRIOR", class == "SHAMAN"
    if ns.isDruid then
        ns.DEFAULTS.healthClick, ns.DEFAULTS.manaClick = "spell:22812", "spell:29166" -- Barkskin, Innervate
    end
    if db.spellClicks == false then db.healthClick, db.manaClick = "none", "none" end -- 1.0.0's option
    db.spellClicks = nil
    for key, value in pairs(ns.DEFAULTS) do
        if db[key] == nil then db[key] = value end
    end
    db.position = db.position or CopyTable(DEFAULT_POSITION)
    db.targetPosition = nil -- 1.0.0's: its default place, saved too, has no room for the auras
    if db.groupPosition and db.groupPosition.y == -147 then db.groupPosition = nil end -- its first default: too high
    db.groupPosition = db.groupPosition or CopyTable(DEFAULT_GROUP_POSITION)
    db.enemiesPosition = db.enemiesPosition or CopyTable(DEFAULT_ENEMIES_POSITION)
    ns.db = db

    turnOffBlizzardBars()
    hideBlizzardBarsFromEditMode()
    ns.bars.init()
    ns.barClicks.init()
    if ns.isDruid then
        ns.clearcasting.init()
        ns.eclipse.init()
        ns.druidSpells.init()
    end
    if ns.isWarrior then ns.battleShout.init() end
    ns.targetCast.init()
    ns.missingBuffs.init(class)
    ns.options.init()
    -- Last: Blizzard's aura container is the newest API the addon uses, an
    -- error there spares the rest.
    ns.targetAuras.init()
    ns.groupFrames.init()
    if ns.isDruid then ns.partyCures.init() end
    ns.updateBlizzardFrames() -- once the addon's are there
    ns.enemies.init()
end)
