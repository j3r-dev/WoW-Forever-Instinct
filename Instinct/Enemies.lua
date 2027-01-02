-- The monsters that fight, during the player's fights: a column of bars right of the
-- character, in the order in which they joined, to follow them all at a glance. From
-- two of them: the target's bar is enough for one.
--
-- The game only tells the addons about the enemies whose nameplate shows. Those
-- that someone else's group fights are left out.
-- A bar shows the enemy's health, name and raid target marker, a white outline
-- around the player's target, and the threat on its left edge: yellow as the enemy
-- is about to turn to the player, red once it attacks them. Right of the bar, the name
-- of who the enemy targets. Under it, a line of icons, as on Blizzard's nameplates: the
-- crowd controls, from anyone, the player's own debuffs, then the enemy's buffs. The
-- options turn off the names, and the icons.
-- The bars can't be clicked: the game refuses to target a nameplate's unit for an
-- addon (seen in game).
local _, ns = ...
local L, read = ns.L, ns.read

local MIN_ENEMIES = 2
local WIDTH, HEIGHT = 200, 20
local ROW_GAP = 8 -- between two enemies, their outlines in it
local PLACE_ROWS = 5 -- the height of the block while unlocked, in bars
local NAME_SIZE = 12
local INSET = 5 -- from the bar's sides to its texts
local MARKER_GAP = 4
local TARGET_WIDTH = 120 -- the target's name, right of the bar
local TARGET_GAP = 6 -- clear of the outline
local AURA_SIZE = HEIGHT
local AURA_GAP = 5 -- between two icons, and between them and the bar, clear of the outline
local AURA_TEXT_SIZE = 10 -- the time left at the top of an icon, the stacks at its bottom
local MAX_AURAS = WIDTH / (AURA_SIZE + AURA_GAP) -- in a line as wide as the bar: 8
-- In the line's order. Those of the nameplates only are the ones that the game hides elsewhere.
local AURA_FILTERS = {
    "HARMFUL|CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY",
    "HARMFUL|PLAYER|!CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY",
    "HELPFUL|INCLUDE_NAME_PLATE_ONLY",
}
local WHITE = { r = 1, g = 1, b = 1 }
local OFFSCREEN_CVAR = "nameplateShowOffscreen" -- Blizzard's option, off by default
local SMOOTH = Enum.StatusBarInterpolation.ExponentialEaseOut

local enemies = {}
ns.enemies = enemies

local block
local enemyBars = {} -- by unit ("nameplate1"...), created as the nameplates come
local fighting = {} -- the bars shown, from top to bottom
local inCombat = false -- the player

---------------------------------------------------------------------------
-- What a bar shows
---------------------------------------------------------------------------

local function updateHealth(bar)
    local unit = bar.unit
    bar:SetMinMaxValues(0, UnitHealthMax(unit))
    bar:SetValue(UnitHealth(unit), SMOOTH)
    bar.percentText:SetText(ns.bars.percentText(UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)))
end

local function updateColor(bar)
    local color = ns.bars.healthColor(bar.unit)
    bar:SetStatusBarColor(color.r, color.g, color.b)
end

local function updateThreat(bar)
    ns.bars.updateThreat(bar.threat, bar.unit)
end

local function updateName(bar)
    bar.nameText:SetText(UnitName(bar.unit))
end

local function updateMarker(bar)
    ns.bars.updateMarker(bar.marker, bar.unit)
end

local function updateSelection(bar)
    ns.showIf(bar.selection, UnitIsUnit(bar.unit, "target"))
end

-- The name and the class can be secret: the text and the game's color accept them.
local function updateTarget(bar)
    local target = bar.unit .. "target"
    if not (ns.db.enemyTargets and UnitExists(target)) then
        bar.targetText:SetText("")
        return
    end
    local name = UnitName(target)
    if not ns.isSecret(name) then name = name or "" end
    bar.targetText:SetText(("» %s"):format(name))
    local color = UnitIsPlayer(target) and read(C_ClassColor.GetClassColor, (select(2, UnitClass(target)))) or WHITE
    bar.targetText:SetTextColor(color.r, color.g, color.b)
end

-- Called by the game for each icon that it creates.
local function initializeAura(icon)
    ns.targetAuras.setUpTimedIcon(icon, AURA_SIZE, AURA_TEXT_SIZE, AURA_TEXT_SIZE):SetPoint("TOP")
    icon:SetMouseClickEnabled(false) -- the clicks go through, as on the bar: only for its tooltip
end

-- The auras are secret in combat: the game itself fills the icons, and follows them
-- while they show. It doesn't tell how many there are: what doesn't fit is cut.
local function createAuras(bar)
    local line = CreateFrame("Frame", nil, bar)
    line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", -1, 1 - AURA_GAP) -- with the icons' borders
    line:SetSize(WIDTH, AURA_SIZE + 2)
    line:SetClipsChildren(true)
    local auras = CreateFrame("AuraContainer", nil, line, "CustomAuraContainerTemplate")
    auras:SetPoint("TOPLEFT", 1, -1)
    auras:SetUnit(bar.unit)
    for _, filter in ipairs(AURA_FILTERS) do
        auras:AddAuraGroup(filter, filter, {
            maxFrameCount = MAX_AURAS,
            initializeFrame = initializeAura,
            layout = { elementSpacing = AURA_GAP },
        })
    end
    bar.auras = line
end

-- Created for the bars seen only: many icons, for many nameplates that never fight.
local function updateAuras(bar)
    if ns.db.enemyAuras and not bar.auras then createAuras(bar) end
    if bar.auras then bar.auras:SetShown(ns.db.enemyAuras) end
end

local function updateBar(bar)
    updateHealth(bar)
    updateColor(bar)
    updateThreat(bar)
    updateName(bar)
    updateMarker(bar)
    updateSelection(bar)
    updateTarget(bar)
    updateAuras(bar)
end

-- From an enemy to the next one.
local function rowHeight()
    return HEIGHT + ROW_GAP + (ns.db.enemyAuras and AURA_GAP + AURA_SIZE or 0)
end

local function placeBars()
    for i, bar in ipairs(fighting) do bar:SetPoint("TOPLEFT", 0, (1 - i) * rowHeight()) end
end

-- The block shows during the player's fights, and to be moved.
local function updateBlock()
    block:SetShown(ns.bars.isUnlocked() or inCombat and #fighting >= MIN_ENEMIES)
end

local function setShown(bar, shown)
    if shown == bar:IsShown() then return end
    bar:SetShown(shown)
    if shown then
        table.insert(fighting, bar)
    else
        tDeleteItem(fighting, bar)
    end
    placeBars()
    updateBlock()
end

-- Never with the option off. None of these is secret, per the game's docs.
local function isFighting(unit)
    return ns.db.enemyBars and UnitAffectingCombat(unit) and UnitCanAttack("player", unit) and not UnitIsTapDenied(unit)
end

-- Each one for its own bar. All tell too whether it fights: the event for it can be missing.
local UNIT_EVENTS = {
    UNIT_HEALTH = updateHealth,
    UNIT_MAXHEALTH = updateHealth,
    UNIT_FACTION = updateColor,
    UNIT_FLAGS = updateColor, -- dead
    UNIT_THREAT_LIST_UPDATE = updateThreat,
    UNIT_NAME_UPDATE = updateName,
    UNIT_TARGET = updateTarget,
}
-- For all the bars shown.
local EVENTS = {
    PLAYER_TARGET_CHANGED = updateSelection,
    RAID_TARGET_UPDATE = updateMarker,
}

---------------------------------------------------------------------------
-- Their creation
---------------------------------------------------------------------------

local function createBar(unit)
    local bar = ns.bars.createFlatBar(block)
    bar.unit = unit
    bar:Hide()
    bar:SetSize(WIDTH, HEIGHT)

    bar.threat = ns.bars.createThreat(bar)
    bar.percentText = bar.texts:CreateFontString(nil, "OVERLAY")
    bar.percentText:SetPoint("RIGHT", -INSET, 0)
    ns.bars.setFont(bar.percentText, NAME_SIZE)
    bar.nameText = bar.texts:CreateFontString(nil, "OVERLAY")
    bar.nameText:SetPoint("LEFT", ns.bars.THREAT_WIDTH + INSET, 0)
    bar.nameText:SetPoint("RIGHT", bar.percentText, "LEFT", -INSET, 0)
    bar.nameText:SetJustifyH("LEFT")
    bar.nameText:SetWordWrap(false) -- one line, cut short
    ns.bars.setFont(bar.nameText, NAME_SIZE)
    bar.targetText = bar.texts:CreateFontString(nil, "OVERLAY")
    bar.targetText:SetPoint("LEFT", bar, "RIGHT", TARGET_GAP, 0)
    bar.targetText:SetWidth(TARGET_WIDTH)
    bar.targetText:SetJustifyH("LEFT")
    bar.targetText:SetWordWrap(false)
    ns.bars.setFont(bar.targetText, NAME_SIZE)
    bar.marker = ns.bars.createMarker(bar)
    bar.marker:SetSize(HEIGHT, HEIGHT)
    bar.marker:SetPoint("RIGHT", bar, "LEFT", -MARKER_GAP, 0)

    local out = ns.bars.OUTLINE_WIDTH
    bar.selection = CreateFrame("Frame", nil, bar)
    bar.selection:SetPoint("TOPLEFT", -out, out)
    bar.selection:SetPoint("BOTTOMRIGHT", out, -out)
    ns.bars.addOutline(bar.selection, WHITE)

    -- The bars hidden, with their block too, aren't kept up to date: they are as they show.
    for event in pairs(UNIT_EVENTS) do bar:RegisterUnitEvent(event, unit) end
    bar:SetScript("OnEvent", function(_, event)
        setShown(bar, isFighting(unit))
        if bar:IsVisible() then UNIT_EVENTS[event](bar) end
    end)
    bar:SetScript("OnShow", updateBar)
    enemyBars[unit] = bar
    return bar
end

-- The enemies out of the screen, behind the player, only keep their nameplate, and so
-- their bar, with an option of Blizzard's: turned on, once per character, for who turns
-- it off afterwards to have it stay off. Only as the session ends (logout or /reload),
-- just before the game saves its options: see REPLACED_FRAMES in Core.lua.
local function keepOffscreenNameplates(sessionEnds)
    if GetCVarBool(OFFSCREEN_CVAR) then ns.db.offscreenDone = true end
    if ns.db.offscreenDone or not ns.db.enemyBars then return end
    if not sessionEnds then
        ns.print(L.OFFSCREEN_LATER:format(UNIT_NAMEPLATES_SHOW_OFFSCREEN or "Show Offscreen Nameplates"))
    elseif not InCombatLockdown() then -- the game may refuse it in combat
        SetCVar(OFFSCREEN_CVAR, "1")
    end
end

-- The options, and the block's place. Nothing in it is secure: all this applies in
-- combat too.
local function setUp()
    local unlocked = ns.bars.isUnlocked()
    ns.bars.moveTo(block, ns.db.enemiesPosition)
    block:SetSize(WIDTH, PLACE_ROWS * rowHeight())
    updateBlock()
    block.veil:SetShown(unlocked and ns.db.enemyBars)
    for unit, bar in pairs(enemyBars) do
        setShown(bar, isFighting(unit))
        if bar:IsVisible() then updateBar(bar) end
    end
    placeBars()
end

local function onEvent(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        setShown(enemyBars[unit] or createBar(unit), isFighting(unit))
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if enemyBars[unit] then setShown(enemyBars[unit], false) end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        inCombat = event == "PLAYER_REGEN_DISABLED"
        updateBlock()
    elseif event == "PLAYER_LOGOUT" then
        keepOffscreenNameplates(true)
    elseif block:IsShown() then
        for _, bar in ipairs(fighting) do EVENTS[event](bar) end
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- An option changed, or /inst reset moved the block.
enemies.applySettings = setUp

function enemies.init()
    block = ns.groupFrames.createBlock("InstinctEnemies", "enemiesPosition", L.ENEMIES_PLACE)
    inCombat = InCombatLockdown()
    ns.bars.onUnlockedChanged(setUp)
    setUp()
    keepOffscreenNameplates()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_DISABLED",
                             "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }) do
        events:RegisterEvent(event)
    end
    for event in pairs(EVENTS) do events:RegisterEvent(event) end
end
