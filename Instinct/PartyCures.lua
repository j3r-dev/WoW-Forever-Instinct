-- Curing and healing the group (druids): a square at the end of each cell of the group's and
-- the raid's frames (GroupFrames.lua). When a poison or a curse that the druid
-- can cure is on this member, the square takes the color of its type (green for a
-- poison, purple for a curse) and shows its icon, both blinking, and its time
-- left. On the square, in any state:
--   a left click casts Abolish Poison or Cure Poison on that member: the one
--   chosen in the options, or the other one until it is learned;
--   a right click casts Remove Curse.
-- Out of the spells' range, it is dimmed. The squares are on once one of these
-- spells is known, unless the options turn them off.
-- A second square heals: while the member lacks health, Rejuvenation's icon shows
-- in it. In any state too, a left click casts Rejuvenation, a right click Regrowth,
-- at their highest rank known. Both have the range that dims the cell (40 yards):
-- what the square shows is dimmed with it.
-- With nothing to do, each square shows its spell's icon, grey and faint, to tell
-- one from the other.
-- Out of combat, the icon of Mark of the Wild shows beside the cell of each member
-- without it (in the cell's corner for the raid's other groups): a left click
-- casts it.
--
-- Auras are secret in combat: Blizzard's aura container (as for the target's
-- auras) finds the debuff itself, by its dispel type, and shows it. The addon
-- never knows that there is one, nor its type: it can neither choose the spell
-- nor play a sound, and the squares stay clickable with nothing to cure. Nor does
-- it know who lacks a buff, which the container can't show: hence the marks out
-- of combat only. The health is always secret: the game turns it into the opacity
-- of Rejuvenation's icon.
--
-- A button that casts a spell is a secure button: the addon creates, sizes and
-- sets them up out of combat only (GroupFrames.lua's setUp). The squares show and
-- hide with their cell; the marks hide just before combat.
local _, ns = ...
local read = ns.read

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
local HEALS = {
    { id = 774, click = 1, clickName = "left" }, -- Rejuvenation: the square's icon
    { id = 8936, click = 2, clickName = "right" }, -- Regrowth
}
-- The buff whose absence shows. Told by its name, the same for all its ranks.
local MARK = 1126 -- Mark of the Wild
local GIFT = 21849 -- Gift of the Wild, its version for the whole group: as good
local SQUARE_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 } -- with nothing to do: discreet
local IDLE_ICON_ALPHA = 0.35
local RAID_SQUARE_WIDTH = 2 / 3 -- of its height: the raid's cells are narrow
local MARK_GAP = 4 -- right of the cell
local RAID_MARK_SIZE = 14
local TIME_LEFT_SIZE = 12
local RANGE_INTERVAL = 0.3 -- seconds between two checks of the spells' range, which has no event
local OUT_OF_RANGE_ALPHA = 0.4

local partyCures = {}
ns.partyCures = partyCures

local members = {} -- every cell's button, with its `square` (the cures'), its `heal` (the heals') and its `mark`
local firstCure -- the first cure known: the square's icon, and to check the range, the same for all (30 yards)
local markNames = {} -- Mark of the Wild's, then Gift of the Wild's
local markOn -- in the options, and known
local spellsSetUp -- the spells known as setUp last ran: knownSpells()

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

-- A spell's name, the same for all its ranks, nil if the player knows none: cast
-- by name, it is at the highest one.
local function knownName(id)
    local name = read(C_Spell.GetSpellName, id)
    return read(C_Spell.GetSpellInfo, name) and name -- by name: the player's own spells only
end

-- What setUp makes of the player's spells, to tell whether it changed.
local function knownSpells()
    local spells = { tostring(knownName(MARK)) }
    for _, cure in ipairs(CURES) do spells[#spells + 1] = tostring(knownSpell(cure)) end
    for _, heal in ipairs(HEALS) do spells[#spells + 1] = tostring(knownName(heal.id)) end
    return table.concat(spells, " ")
end

-- Called by the game as it creates the debuff's icon: the parts it fills.
local function setUpDebuff(auraButton, place, iconPlace)
    auraButton:SetAllPoints(place)
    local picture = CreateFrame("Frame", nil, auraButton) -- the color and the icon, which blink
    picture:SetAllPoints()
    local color = picture:CreateTexture(nil, "BACKGROUND")
    color:SetAllPoints()
    color:SetColorTexture(1, 1, 1, 1)
    auraButton:AddDispelTypeTexture(color, {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, -- only its color changes
    })
    local icon = CreateFrame("Frame", nil, picture)
    icon:SetAllPoints(iconPlace)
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

-- A secure button that casts on a member, lit under the mouse, over the cell's.
local function createCastButton(name, parent, cellButton)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:SetFrameLevel(cellButton:GetFrameLevel() + 1)
    button:SetAttribute("unit", cellButton.unit)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.25)
    return button
end

-- Mark of the Wild's icon: the cell's child, to hide with it. updateMark shows it.
local function createMark(cellButton)
    local mark = createCastButton("InstinctMark_" .. cellButton.unit, cellButton, cellButton)
    mark:Hide()
    mark:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    mark:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    mark:SetAttribute("type", "spell")
    ns.bars.addIcon(mark):SetTexture(read(C_Spell.GetSpellTexture, MARK))
    if cellButton.own then
        mark:SetPoint("LEFT", cellButton, "RIGHT", MARK_GAP, 0)
    else
        mark:SetPoint("TOPRIGHT", cellButton.cell)
        mark:SetSize(RAID_MARK_SIZE, RAID_MARK_SIZE)
    end
    return mark
end

-- A square, with a spell for each click. What it shows is in `parent`, under the
-- cell's button too, whose icons would take the mouse. Returns it and its place.
local function createSquare(name, cellButton, parent)
    local square = createCastButton(name .. cellButton.unit, cellButton, cellButton)
    -- On the press or on the release, as the game's "Cast on key down" says:
    -- both are needed (BarClicks.lua).
    square:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonDown", "RightButtonUp")
    square:SetPassThroughButtons("MiddleButton", "Button4", "Button5")

    local place = CreateFrame("Frame", nil, parent or square)
    place:SetAllPoints(square)
    place:SetFrameLevel(cellButton.cell:GetFrameLevel())
    ns.bars.addBorder(place)
    local background = place:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(SQUARE_COLOR.r, SQUARE_COLOR.g, SQUARE_COLOR.b, SQUARE_COLOR.a)
    square.iconPlace = CreateFrame("Frame", nil, place) -- sized by setUp
    square.iconPlace:SetPoint("CENTER")
    square.idleIcon = place:CreateTexture(nil, "ARTWORK") -- under what iconPlace shows
    square.idleIcon:SetAllPoints(square.iconPlace)
    square.idleIcon:SetDesaturated(true)
    square.idleIcon:SetAlpha(IDLE_ICON_ALPHA)
    ns.bars.cropIcon(square.idleIcon)
    return square, place
end

local function createCure(cellButton)
    local square, place = createSquare("InstinctCure_", cellButton)
    square.auras = CreateFrame("AuraContainer", nil, place, "CustomAuraContainerTemplate")
    square.auras:SetAllPoints()
    square.auras:SetUnit(cellButton.unit)
    square.auras:AddAuraSlot("debuff", "HARMFUL", {
        candidateFilters = { includeDispelTypes = {} }, -- those of the spells known: setUp
        initializeFrame = function(auraButton) setUpDebuff(auraButton, place, square.iconPlace) end,
    })
    return square
end

-- Its place is the cell's child, to be dimmed with it.
local function createHeal(cellButton)
    local square, place = createSquare("InstinctHeal_", cellButton, cellButton.cell)
    square:SetPoint("RIGHT")
    square.place = place
    local icon = read(C_Spell.GetSpellTexture, HEALS[1].id)
    square.idleIcon:SetTexture(icon)
    ns.bars.addIcon(square.iconPlace):SetTexture(icon)
    return square
end

-- The game says nothing (nil) when it can't tell: not dimmed.
local function updateRange()
    if not firstCure then return end
    for _, button in ipairs(members) do
        if button.unit ~= "player" and button:IsVisible() then
            local inRange = read(C_Spell.IsSpellInRange, firstCure, button.unit) ~= false
            if inRange ~= button.inSpellRange then
                button.inSpellRange = inRange
                button.square:SetAlpha(inRange and 1 or OUT_OF_RANGE_ALPHA)
                button.mark:SetAlpha(inRange and 1 or OUT_OF_RANGE_ALPHA)
            end
        end
    end
end

-- Not a member too far for the game to know its buffs, nor a dead one.
local function lacksMark(unit)
    if not read(UnitIsVisible, unit) or read(UnitIsDeadOrGhost, unit) then return false end
    for _, name in ipairs(markNames) do
        if read(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL") then return false end
    end
    return true
end

---------------------------------------------------------------------------
-- Called by GroupFrames.lua, Core.lua and Options.lua
---------------------------------------------------------------------------

partyCures.POISON_SPELLS = CURES[1].spells -- the options' choices

-- Whether a cell's member lacks Mark of the Wild.
-- Out of combat only: the marks are secure buttons, and the buffs are secret
-- in combat. In a battleground, they are out of combat too: no marks there.
function partyCures.updateMark(button)
    if InCombatLockdown() then return end
    button.mark:SetShown(markOn and read(C_Secrets.ShouldAurasBeSecret) == false and lacksMark(button.unit))
end

-- The heals' icon, while the member lacks health. alive: neither dead nor offline.
function partyCures.updateHeal(button, alive)
    local square = button.heal
    if not square:IsShown() then return end
    if alive then
        square.iconPlace:SetAlpha(UnitHealthPercent(button.unit, true, ns.bars.HIDE_WHEN_FULL))
    else
        square.iconPlace:SetAlpha(0)
    end
end

-- A new cell: its squares and its mark, which follows the member's buffs.
function partyCures.addSquares(cellButton)
    cellButton.square = createCure(cellButton) -- placed by GroupFrames.lua
    cellButton.heal = createHeal(cellButton)
    cellButton.mark = createMark(cellButton)
    members[#members + 1] = cellButton
    local buffs = CreateFrame("Frame", nil, cellButton)
    buffs:RegisterUnitEvent("UNIT_AURA", cellButton.unit)
    buffs:SetScript("OnEvent", function()
        if cellButton:IsVisible() then partyCures.updateMark(cellButton) end
    end)
end

-- own: in the player's own group, else in the raid's others.
function partyCures.squareWidth(own)
    return own and ns.db.memberHeight or ns.db.memberHeight * RAID_SQUARE_WIDTH
end

-- spell: nil for none.
local function setClick(square, click, spell)
    square:SetAttribute("*type" .. click, spell and "spell")
    square:SetAttribute("*spell" .. click, spell)
end

local function sizeSquare(square, width, height)
    square:SetSize(width, height)
    square.iconPlace:SetSize(width, width)
end

-- The spells known, the squares' sizes, on or off. Returns whether the cures' are
-- on, then the heals'. Out of combat only.
function partyCures.setUp()
    local dispelTypes = {}
    firstCure = nil
    for _, cure in ipairs(CURES) do
        local spell = knownSpell(cure)
        if spell then
            dispelTypes[cure.dispelType] = true
            firstCure = firstCure or spell
        end
        for _, button in ipairs(members) do setClick(button.square, cure.click, spell) end
    end
    local knowsHeal = false
    for _, heal in ipairs(HEALS) do
        local name = knownName(heal.id)
        knowsHeal = knowsHeal or name ~= nil
        for _, button in ipairs(members) do setClick(button.heal, heal.click, name) end
    end
    markNames = { read(C_Spell.GetSpellName, MARK), read(C_Spell.GetSpellName, GIFT) }
    markOn = ns.db.missingMark and knownName(MARK) ~= nil
    spellsSetUp = knownSpells()

    local curing = ns.db.partyCures and firstCure ~= nil
    local cureIcon = firstCure and read(C_Spell.GetSpellTexture, firstCure)
    local healing = ns.db.partyHeals and knowsHeal
    local height = ns.db.memberHeight
    for _, button in ipairs(members) do
        local square, heal = button.square, button.heal
        local width = partyCures.squareWidth(button.own)
        sizeSquare(square, width, height)
        square:SetShown(curing)
        square.idleIcon:SetTexture(cureIcon)
        square.auras:SetAuraSlotCandidateFilters("debuff", { includeDispelTypes = dispelTypes })
        sizeSquare(heal, width, height)
        heal:SetShown(healing)
        heal.place:SetShown(healing)
        button.mark:SetAttribute("spell", markNames[1]) -- by name: its highest rank known
        if button.own then button.mark:SetSize(height - 2 * MARK_GAP, height - 2 * MARK_GAP) end
    end
    return curing, healing
end

-- /inst diag: the spell each click casts, whether the squares and the marks are on.
function partyCures.diagnose()
    for _, cure in ipairs(CURES) do
        local spell = knownSpell(cure)
        local first = cure.spells[#cure.spells] -- the first one learned
        ns.print(("Party cures, %s click (%s): %s"):format(cure.clickName, cure.dispelType,
            spell and ("%s (%d)"):format(tostring(read(C_Spell.GetSpellName, spell)), spell)
                or ("NOT KNOWN (level %d)"):format(first.level)))
    end
    ns.print("Party cures: " .. (ns.db.partyCures and "on" or "OFF in the options"))
    for _, heal in ipairs(HEALS) do
        ns.print(("Party heals, %s click: %s"):format(heal.clickName, knownName(heal.id)
            or tostring(read(C_Spell.GetSpellName, heal.id)) .. ", NOT KNOWN"))
    end
    ns.print("Party heals: " .. (ns.db.partyHeals and "on" or "OFF in the options"))
    ns.print(("Missing buff: %s, %s"):format(tostring(markNames[1]),
        not ns.db.missingMark and "OFF in the options" or knownName(MARK) and "known" or "NOT KNOWN"))
end

-- PLAYER_REGEN_DISABLED: just before combat, the last time the marks can hide.
-- SPELLS_CHANGED: a spell learned, or anything else in the spellbook.
function partyCures.init()
    C_Timer.NewTicker(RANGE_INTERVAL, updateRange)
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            for _, button in ipairs(members) do button.mark:Hide() end
        elseif knownSpells() ~= spellsSetUp then
            ns.groupFrames.applySettings()
        end
    end)
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("SPELLS_CHANGED")
end
