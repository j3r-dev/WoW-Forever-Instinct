-- Curing the party (druids): in a group, a row of cells, one for the player and
-- one per party member, with their names. It has its own place and size, and
-- moves on its own while the bars are unlocked. When a poison or a curse that
-- the druid can cure is on one of them, its cell takes the color of its type
-- (green for a poison, purple for a curse) and shows its icon, both blinking,
-- and its time left. On a cell, in any state:
--   a left click casts Abolish Poison or Cure Poison on that member: the one
--   chosen in the options, or the other one until it is learned;
--   a right click casts Remove Curse.
-- A member out of the spells' range is dimmed. The row is on once one of these
-- spells is known, unless the options turn it off.
-- Out of combat, the icon of Mark of the Wild shows under the cell of each
-- member without it, and alone for the player: a left click casts it.
--
-- Auras are secret in combat: Blizzard's aura container (as for the target's
-- auras) finds the debuff itself, by its dispel type, and shows it. The addon
-- never knows that there is one, nor its type: it can neither choose the spell
-- nor play a sound, and the cells stay clickable with nothing to cure. Nor does
-- it know who lacks a buff, which the container can't show: hence the marks out
-- of combat only.
--
-- A button that casts a spell is a secure button: the addon creates, sizes and
-- sets them up out of combat only. In combat, the game itself shows and hides
-- them as the group changes: the row with a "[group]" state driver, each
-- member's cell with its unit watch. The marks hide just before combat.
local _, ns = ...
local read = ns.read

local UNITS = { "player", "party1", "party2", "party3", "party4" } -- from left to right
-- click: the mouse button's number, in the secure buttons' attributes.
local CURES = {
    { dispelType = "Poison", click = 1, clickName = "left", spells = {
        { id = 2893, level = 26 }, -- Abolish Poison
        { id = 8946, level = 14 }, -- Cure Poison
    } },
    { dispelType = "Curse", click = 2, clickName = "right", spells = {
        { id = 2782, level = 24 }, -- Remove Curse
    } },
}
-- The buff whose absence shows. Told by its name, the same for all its ranks.
local MARK = 1126 -- Mark of the Wild
local GIFT = 21849 -- Gift of the Wild, its version for the whole group: as good
local FIRST_GAP = 14 -- under the bars' third row (the energy or rage in cat and bear forms)
local CELL_SPACING = 4
local CELL_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 } -- with nothing to cure: discreet
local NAME_SIZE = 11
local NAME_GAP = 3 -- under the cell
local MARK_GAP = 18 -- under the cell too, clear of the name
local TIME_LEFT_SIZE = 12
local BUTTON_LEVEL = 15 -- above what its cell shows, whose icon would take the mouse, and under the veil
local UPDATE_INTERVAL = 0.3 -- seconds: the game has no event for the range
local OUT_OF_RANGE_ALPHA = 0.4

local partyCures = {}
ns.partyCures = partyCures

local row -- created out of combat, with its buttons
local buttons = {} -- in the order of UNITS
local rangeSpell -- a spell known, to check the range: they all have the same (30 yards)
local markNames = {} -- Mark of the Wild's, then Gift of the Wild's

-- The spell that a cure casts, nil without any known: for the poisons, the one
-- chosen in the options if it is known.
local function knownSpell(cure)
    local known
    for _, spell in ipairs(cure.spells) do
        if ns.isKnown(spell.id) then
            if spell.id == ns.db.poisonSpell then return spell.id end
            known = known or spell.id
        end
    end
    return known
end

-- Called by the game as it creates the debuff's icon: the parts it fills.
local function setUpDebuff(auraButton, cell)
    auraButton:SetAllPoints(cell)
    local picture = CreateFrame("Frame", nil, auraButton) -- the color and the icon, which blink
    picture:SetAllPoints()
    local color = picture:CreateTexture(nil, "BACKGROUND")
    color:SetAllPoints()
    color:SetColorTexture(1, 1, 1, 1)
    auraButton:AddDispelTypeTexture(color, {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, -- only its color changes
    })
    local icon = CreateFrame("Frame", nil, picture)
    icon:SetAllPoints(cell.iconPlace)
    auraButton:SetIcon(ns.bars.addIcon(icon))
    ns.bars.addBlink(auraButton, picture)

    local texts = CreateFrame("Frame", nil, auraButton) -- over the icon; doesn't blink: readable
    texts:SetAllPoints()
    texts:SetFrameLevel(icon:GetFrameLevel() + 1)
    local timeLeft = texts:CreateFontString(nil, "OVERLAY")
    timeLeft:SetPoint("CENTER")
    ns.bars.setFont(timeLeft, TIME_LEFT_SIZE)
    auraButton:SetDurationText(timeLeft)
end

-- A secure button that casts on a member, lit under the mouse.
local function createCastButton(name, parent, unit)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:SetAttribute("unit", unit)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.25)
    return button
end

-- Mark of the Wild's icon, under the member's cell: the button's child, to hide
-- with it. But not the player's, which shows without a group too, at the same
-- place. updateMarks shows it.
local function createMark(button, unit)
    local mark = createCastButton("InstinctMark_" .. unit, unit == "player" and UIParent or button, unit)
    mark:SetPoint("TOP", button, "BOTTOM", 0, -MARK_GAP)
    mark:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    mark:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    mark:SetAttribute("type", "spell")
    ns.bars.addIcon(mark):SetTexture(read(C_Spell.GetSpellTexture, MARK))
    return mark
end

-- A member's button, and its cell under it: what it shows. The cell is the
-- button's child, to hide with it, but isn't secure: it changes in combat too.
local function createButton(unit)
    local button = createCastButton("InstinctCure_" .. unit, row, unit)
    button:SetFrameLevel(row:GetFrameLevel() + BUTTON_LEVEL)
    -- On the press or on the release, as the game's "Cast on key down" says:
    -- both are needed (SpellButtons.lua).
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonDown", "RightButtonUp")
    button:SetPassThroughButtons("MiddleButton", "Button4", "Button5")
    button.mark = createMark(button, unit)

    local cell = CreateFrame("Frame", nil, button)
    cell:SetAllPoints()
    cell:SetFrameLevel(row:GetFrameLevel() + 1)
    ns.bars.addBorder(cell)
    local background = cell:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(CELL_COLOR.r, CELL_COLOR.g, CELL_COLOR.b, CELL_COLOR.a)
    cell.iconPlace = CreateFrame("Frame", nil, cell) -- sized by setUp
    cell.iconPlace:SetPoint("CENTER")
    cell.nameText = cell:CreateFontString(nil, "OVERLAY")
    cell.nameText:SetPoint("TOPLEFT", cell, "BOTTOMLEFT", 0, -NAME_GAP)
    cell.nameText:SetPoint("TOPRIGHT", cell, "BOTTOMRIGHT", 0, -NAME_GAP)
    cell.nameText:SetWordWrap(false) -- one line, cut short
    ns.bars.setFont(cell.nameText, NAME_SIZE)
    button.cell = cell

    local container = CreateFrame("AuraContainer", nil, cell, "CustomAuraContainerTemplate")
    container:SetAllPoints()
    container:SetFrameLevel(cell:GetFrameLevel() + 1)
    container:SetUnit(unit)
    container:AddAuraSlot("debuff", "HARMFUL", {
        candidateFilters = { includeDispelTypes = {} }, -- those of the spells known: setUp
        initializeFrame = function(auraButton) setUpDebuff(auraButton, cell) end,
    })
    button.container = container
    return button
end

-- The names, which can be secret: the texts accept them. The containers follow
-- their unit's auras, but not another member taking its place.
local function updateMembers()
    for i, button in ipairs(buttons) do
        local name = UnitName(UNITS[i])
        button.cell.nameText:SetText(name)
        button.container:UpdateAllAuras()
    end
end

-- The game says nothing (nil) when it can't tell: not dimmed.
local function updateRange()
    if not (row and row:IsVisible() and rangeSpell) then return end
    for i, button in ipairs(buttons) do
        local inRange = UNITS[i] == "player" or read(C_Spell.IsSpellInRange, rangeSpell, UNITS[i])
        button:SetAlpha(inRange == false and OUT_OF_RANGE_ALPHA or 1)
    end
end

local function knowsMark()
    return read(C_Spell.GetSpellInfo, markNames[1]) ~= nil -- by name: the player's own spells only
end

-- Not a member too far for the game to know its buffs, nor a dead one.
local function lacksMark(unit)
    if not read(UnitIsVisible, unit) or read(UnitIsDeadOrGhost, unit) then return false end
    for _, name in ipairs(markNames) do
        if read(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL") then return false end
    end
    return true
end

-- Out of combat only: the marks are secure buttons, and the buffs are secret
-- in combat. In a battleground, they are out of combat too: no marks there.
local function updateMarks()
    if InCombatLockdown() then return end
    local on = ns.db.partyCures and ns.db.missingMark and knowsMark()
        and read(C_Secrets.ShouldAurasBeSecret) == false
    for i, button in ipairs(buttons) do
        button.mark:SetShown(on and lacksMark(UNITS[i]))
    end
end

local function update()
    updateRange()
    updateMarks()
end

-- While unlocked, a veil over the cells takes the mouse, to drag the row, and
-- names it.
local function create()
    row = CreateFrame("Frame", "InstinctPartyCures", UIParent)
    row:Hide()
    for i, unit in ipairs(UNITS) do
        buttons[i] = createButton(unit)
        if unit ~= "player" then RegisterUnitWatch(buttons[i]) end
    end
    row.veil = ns.bars.createVeil(row)
    row.veil:EnableMouse(true)
    local label = row.veil:CreateFontString(nil, "OVERLAY")
    label:SetPoint("CENTER")
    ns.bars.setFont(label, NAME_SIZE)
    label:SetText(ns.L.CURES_PLACE)
    ns.bars.makeMovable(row, "curesPosition", row.veil)
end

-- The row's place until it is moved: under the bars, wherever they are, clear of
-- their third row. From their anchor point to the row's same one.
local function firstPosition()
    local position = CopyTable(ns.db.position)
    local barsHeight, height = ns.bars.frame:GetHeight(), ns.db.curesHeight
    local down = ns.bars.PADDING + ns.db.barHeight + FIRST_GAP -- from the bars' bottom to the row's top
    if position.point:find("TOP") then
        down = down + barsHeight
    elseif position.point:find("BOTTOM") then
        down = down + height
    else
        down = down + (barsHeight + height) / 2
    end
    position.y = position.y - down
    return position
end

-- The spells known, the place, the sizes, on or off. Out of combat only: done
-- again when combat ends. But for the veil, not secure: hidden at once, as it
-- covers the cells.
local function setUp()
    local unlocked = ns.bars.isUnlocked()
    if row and not unlocked then row.veil:Hide() end
    if InCombatLockdown() then return end
    if not row then create() end

    local dispelTypes = {}
    rangeSpell = nil
    for _, cure in ipairs(CURES) do
        local spell = knownSpell(cure)
        if spell then
            dispelTypes[cure.dispelType] = true
            rangeSpell = spell
        end
        for _, button in ipairs(buttons) do
            button:SetAttribute("*type" .. cure.click, spell and "spell")
            button:SetAttribute("*spell" .. cure.click, spell)
        end
    end

    markNames = { read(C_Spell.GetSpellName, MARK), read(C_Spell.GetSpellName, GIFT) }

    ns.db.curesPosition = ns.db.curesPosition or firstPosition()
    ns.bars.moveTo(row, ns.db.curesPosition)
    local width, height = ns.db.curesWidth, ns.db.curesHeight -- the width of the five cells together
    local cellWidth = (width - (#UNITS - 1) * CELL_SPACING) / #UNITS
    row:SetSize(width, height)
    for i, button in ipairs(buttons) do
        button:SetSize(cellWidth, height)
        button:SetPoint("LEFT", (i - 1) * (cellWidth + CELL_SPACING), 0)
        local iconSize = math.min(cellWidth, height)
        button.cell.iconPlace:SetSize(iconSize, iconSize)
        button.mark:SetSize(iconSize, iconSize)
        button.mark:SetAttribute("spell", markNames[1]) -- by name: its highest rank known
        button.container:SetAuraSlotCandidateFilters("debuff", { includeDispelTypes = dispelTypes })
    end

    -- Unlocked, it shows without a group too.
    local on = ns.db.partyCures and rangeSpell ~= nil
    if on and not unlocked then
        RegisterStateDriver(row, "visibility", "[group] show; hide")
    else
        UnregisterStateDriver(row, "visibility")
        row:SetShown(on)
    end
    row.veil:SetShown(unlocked)
    updateMembers()
    updateMarks()
end

-- PLAYER_REGEN_ENABLED: what waited for the end of combat, the row itself after
-- a login in combat. SPELLS_CHANGED: a spell learned. PLAYER_REGEN_DISABLED:
-- just before combat, the last time the marks can hide. GROUP_ROSTER_UPDATE,
-- UNIT_NAME_UPDATE, PLAYER_ENTERING_WORLD: who is in the group.
local function onEvent(_, event)
    if event == "PLAYER_REGEN_ENABLED" or event == "SPELLS_CHANGED" then
        setUp()
    elseif event == "PLAYER_REGEN_DISABLED" then
        for _, button in ipairs(buttons) do button.mark:Hide() end
    else
        updateMembers()
        update()
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

partyCures.POISON_SPELLS = CURES[1].spells -- the options' choices

-- The options changed: the row on or off, its size, the poisons' spell, the
-- marks. Or /inst reset forgot its place.
partyCures.applySettings = setUp

-- /inst diag: the spell each click casts, whether the marks and the row are on.
function partyCures.diagnose()
    for _, cure in ipairs(CURES) do
        local spell = knownSpell(cure)
        local first = cure.spells[#cure.spells] -- the first one learned
        ns.print(("Party cures, %s click (%s): %s"):format(cure.clickName, cure.dispelType,
            spell and ("%s (%d)"):format(tostring(read(C_Spell.GetSpellName, spell)), spell)
                or ("NOT KNOWN (level %d)"):format(first.level)))
    end
    ns.print(("Party cures, missing buff: %s, %s"):format(tostring(markNames[1]),
        not ns.db.missingMark and "OFF in the options" or knowsMark() and "known" or "NOT KNOWN"))
    ns.print("Party cures: " .. (not ns.db.partyCures and "OFF in the options"
        or not row and "waiting for the end of combat"
        or row:IsShown() and "shown" or "hidden (no group, or no spell known)"))
end

function partyCures.init()
    ns.bars.onUnlockedChanged = setUp
    setUp()
    C_Timer.NewTicker(UPDATE_INTERVAL, update)
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:RegisterUnitEvent("UNIT_NAME_UPDATE", "party1", "party2", "party3", "party4")
end
