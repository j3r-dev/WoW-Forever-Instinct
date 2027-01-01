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
-- In one's own group, and in the only other one of a raid of 10 (a bigger raid lacks
-- the room), a third square works the same for Healing Touch: a left click casts it,
-- a right click casts Nature's Swiftness (a talent) then Healing Touch, instant with
-- it: a macro. Nature's Swiftness's small icon shows in the corner while it is ready.
-- While it isn't, a right click casts Healing Touch alone.
-- With nothing to do, each square shows its spell's icon, grey and faint, to tell
-- one from the other.
-- In one's own group too, inside the cell, left of the percentage: Swiftmend's icon (a
-- talent). It shows only while the druid's own Rejuvenation or Regrowth, which it needs,
-- is on this member, with its time left, and it is off cooldown. A left click there casts
-- it, in any state; a right click opens the game's menu, as on the rest of the cell.
-- A button over the squares of one's own group, a minus sign, hides them all, the
-- raid's too; then a plus sign, it shows them again, in combat too. They keep their room: nothing else moves.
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
-- of Rejuvenation's icon. The aura container also finds Rejuvenation and Regrowth
-- for Swiftmend, by the spell IDs of their ranks.
--
-- A button that casts a spell is a secure button: the addon creates, sizes and
-- sets them up out of combat only (GroupFrames.lua's setUp). The squares show and
-- hide with their cell; the marks hide just before combat. The button that hides the
-- squares is a secure one: the game itself runs what its click does.
local _, ns = ...
local L, read = ns.L, ns.read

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
local SWIFTNESS = 17116 -- Nature's Swiftness: no global cooldown, so that both spells go in one click
local HEALING_TOUCH = 5185
local SWIFTMEND = 18562
-- Every rank of what it needs (the same as WoW Classic's, on Rankedboost's Forever pages).
local SWIFTMEND_NEEDS = {}
for _, id in ipairs({
    774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
    8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858, -- Regrowth
}) do SWIFTMEND_NEEDS[id] = true end
-- For an emergency: stops the cast in progress, and leaves the form, in which
-- neither can be cast. The two spells' names, the member between them.
local SWIFT_MACRO = "/stopcasting\n/cancelform\n/cast %s\n/cast [@%s] %s"
-- The buff whose absence shows. Told by its name, the same for all its ranks.
local MARK = 1126 -- Mark of the Wild
local GIFT = 21849 -- Gift of the Wild, its version for the whole group: as good
-- Every rank of both (Rankedboost's Forever pages): left out of the cells' buffs.
local MARK_RANKS = {}
for _, id in ipairs({ 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 }) do MARK_RANKS[id] = true end
local SQUARE_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 } -- with nothing to do: discreet
local IDLE_ICON_ALPHA = 0.35
local RAID_SQUARE_WIDTH = 28 -- the raid's cells are narrower
local MARK_GAP = 4 -- right of the cell
local MARGIN = 6 -- above and under Mark of the Wild's icon, and the squares in one's own group
local RAID_MARK_SIZE = 14
local TOGGLE_SIZE = 18
local TOGGLE_GAP = 4 -- over the first cell
local SIGN_LENGTH, SIGN_THICKNESS = 10, 2 -- its plus or its minus
local SWIFT_ICON_SIZE = 14 -- in the corner of Healing Touch's icon
local TIME_LEFT_SIZE = 12
local RANGE_INTERVAL = 0.3 -- seconds between two checks of the spells' range, which has no event
local OUT_OF_RANGE_ALPHA = 0.4
-- What a click on the toggle does, run by the game: allowed in combat.
local TOGGLE_SNIPPET = [[
    local shown = not self:GetAttribute("shown")
    self:SetAttribute("shown", shown)
    for i = 1, self:GetAttribute("count") do
        local squares = self:GetFrameRef("squares" .. i)
        if shown then squares:Show() else squares:Hide() end
    end
]]

local partyCures = {}
ns.partyCures = partyCures

-- Every cell's button, with its `square` (the cures'), its `heal`, its `touch`
-- (Healing Touch's), all in its `squares`, its `swiftmend` (in one's own group only),
-- in the cell, their parent `squaresFrame`, and its `mark`.
local members = {}
local toggle -- the button that hides and shows the squares
local curing, healing, touchOn, swiftmendOn = false, false, false, false -- which squares are on
local raidTouch = false -- Healing Touch's square, if on, is in the raid's other group too
local swiftOn = false -- Healing Touch's square is on, with the talent
local swiftReady, swiftmendReady -- Nature's Swiftness and Swiftmend, on and off cooldown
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
    local spells = {}
    for _, id in ipairs({ MARK, SWIFTNESS, HEALING_TOUCH, SWIFTMEND }) do
        spells[#spells + 1] = tostring(knownName(id))
    end
    for _, cure in ipairs(CURES) do spells[#spells + 1] = tostring(knownSpell(cure)) end
    for _, heal in ipairs(HEALS) do spells[#spells + 1] = tostring(knownName(heal.id)) end
    return table.concat(spells, " ")
end

-- The time left of an aura, which the game writes over `picture`, a part of its icon.
local function addTimeLeft(auraButton, picture)
    local texts = CreateFrame("Frame", nil, auraButton)
    texts:SetAllPoints()
    texts:SetFrameLevel(picture:GetFrameLevel() + 1)
    local timeLeft = texts:CreateFontString(nil, "OVERLAY")
    timeLeft:SetPoint("CENTER")
    ns.bars.setFont(timeLeft, TIME_LEFT_SIZE)
    auraButton:SetDurationText(timeLeft)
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
    addTimeLeft(auraButton, icon) -- doesn't blink: readable
end

-- Lit under the mouse.
local function addLight(button)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.25)
end

-- A secure button that casts on a member, over the cell's, as its child.
local function createCastButton(name, parent, cellButton)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:SetAttribute("unit", cellButton.unit)
    addLight(button)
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
    local square = createCastButton(name .. cellButton.unit, cellButton.squaresFrame, cellButton)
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

-- Its place is the cell's child, to be dimmed with it: showPlaces shows and hides it.
-- iconSpell: whose icon shows.
local function createHeal(name, cellButton, iconSpell)
    local square, place = createSquare(name, cellButton, cellButton.cell)
    square.place = place
    local icon = read(C_Spell.GetSpellTexture, iconSpell)
    square.idleIcon:SetTexture(icon)
    ns.bars.addIcon(square.iconPlace):SetTexture(icon)
    return square
end

local function createTouch(cellButton)
    local square = createHeal("InstinctTouch_", cellButton, HEALING_TOUCH)
    square:SetAttribute("*type2", "macro") -- its text is set by setUp, nil without the talent
    square.swiftIcon = CreateFrame("Frame", nil, square.iconPlace) -- shown by updateSwiftness
    square.swiftIcon:SetPoint("BOTTOMRIGHT")
    square.swiftIcon:SetSize(SWIFT_ICON_SIZE, SWIFT_ICON_SIZE)
    ns.bars.addIcon(square.swiftIcon):SetTexture(read(C_Spell.GetSpellTexture, SWIFTNESS))
    return square
end

-- Inside the cell: GroupFrames.lua places it. It keeps the cell's right click, and what
-- shows under the mouse. What it shows is under the cell's button too.
local function createSwiftmend(cellButton)
    local square = createCastButton("InstinctSwiftmend_" .. cellButton.unit, cellButton.squaresFrame, cellButton)
    square:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    square:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    for _, script in ipairs({ "OnEnter", "OnLeave" }) do
        square:SetScript(script, function() cellButton:GetScript(script)(cellButton) end)
    end
    local place = CreateFrame("Frame", nil, cellButton.cell)
    place:SetAllPoints(square)
    place:SetFrameLevel(cellButton.health:GetFrameLevel() + 6) -- over the auras, under the texts
    square.place = place
    square.auras = CreateFrame("AuraContainer", nil, place, "CustomAuraContainerTemplate")
    square.auras:SetAllPoints()
    square.auras:SetUnit(cellButton.unit)
    square.auras:AddAuraSlot("buff", "HELPFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = SWIFTMEND_NEEDS },
        initializeFrame = function(auraButton)
            auraButton:SetAllPoints(place)
            ns.bars.addIcon(auraButton):SetTexture(read(C_Spell.GetSpellTexture, SWIFTMEND)) -- not the buff's
            addTimeLeft(auraButton, auraButton)
        end,
    })
    return square
end

-- Whether Healing Touch's square is on in this cell.
local function hasTouch(own)
    return touchOn and (own or raidTouch)
end

-- What the toggle's click leaves to the addon, as it isn't secure: what the heals'
-- squares show, and its own sign.
local function showPlaces()
    local shown = ns.db.squaresShown
    for _, button in ipairs(members) do
        button.heal.place:SetShown(healing and shown)
        button.touch.place:SetShown(hasTouch(button.own) and shown)
        if button.own then button.swiftmend.place:SetShown(swiftmendOn and shown) end
    end
    toggle.plus:SetShown(not shown)
end

-- The game says nothing (nil) when it can't tell: dimmed only for who is too far
-- for the game to see, in another zone for instance.
local function updateRange()
    if not firstCure then return end
    for _, button in ipairs(members) do
        if button.unit ~= "player" and button:IsVisible() then
            local inRange = read(C_Spell.IsSpellInRange, firstCure, button.unit)
            if inRange == nil then inRange = read(UnitIsVisible, button.unit) ~= false end
            if inRange ~= button.inSpellRange then
                button.inSpellRange = inRange
                button.square:SetAlpha(inRange and 1 or OUT_OF_RANGE_ALPHA)
                button.mark:SetAlpha(inRange and 1 or OUT_OF_RANGE_ALPHA)
            end
        end
    end
end

-- Nature's Swiftness's small icons, and Swiftmend's. event: the one that calls
-- for it, if any.
local function updateCooldowns(event)
    local swift = (swiftOn and ns.isSpellReady(SWIFTNESS, event, swiftReady)) == true
    local mend = (swiftmendOn and ns.isSpellReady(SWIFTMEND, event, swiftmendReady)) == true
    if swift == swiftReady and mend == swiftmendReady then return end
    swiftReady, swiftmendReady = swift, mend
    for _, button in ipairs(members) do
        button.touch.swiftIcon:SetShown(swift)
        if button.own then button.swiftmend.auras:SetAlpha(mend and 1 or 0) end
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

-- The heals' icons, while the member lacks health. alive: neither dead nor offline.
function partyCures.updateHeals(button, alive)
    if not (healing or touchOn) then return end
    local alpha = 0
    if alive then alpha = UnitHealthPercent(button.unit, true, ns.bars.HIDE_WHEN_FULL) end
    button.heal.iconPlace:SetAlpha(alpha)
    button.touch.iconPlace:SetAlpha(alpha)
end

-- Before the cells. block: the player's own group's.
function partyCures.createToggle(block)
    toggle = CreateFrame("Button", "InstinctSquaresToggle", block, "SecureHandlerClickTemplate")
    toggle:SetSize(TOGGLE_SIZE, TOGGLE_SIZE)
    ns.bars.addBorder(toggle)
    local background = toggle:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 1)
    local function addLine(width, height)
        local line = toggle:CreateTexture(nil, "ARTWORK")
        line:SetPoint("CENTER")
        line:SetSize(width, height)
        line:SetColorTexture(1, 1, 1, 1)
        return line
    end
    addLine(SIGN_LENGTH, SIGN_THICKNESS)
    toggle.plus = addLine(SIGN_THICKNESS, SIGN_LENGTH) -- what makes a plus of the minus
    addLight(toggle)
    toggle:SetAttribute("_onclick", TOGGLE_SNIPPET)
    toggle:SetScript("PostClick", function()
        ns.db.squaresShown = toggle:GetAttribute("shown")
        showPlaces()
    end)
    toggle:SetScript("OnEnter", function()
        GameTooltip:SetOwner(toggle, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.SQUARES_TOGGLE)
    end)
    toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Over the first cell, at its right end: x px from the left side of the block.
function partyCures.placeToggle(x)
    toggle:SetPoint("BOTTOMRIGHT", toggle:GetParent(), "TOPLEFT", x, TOGGLE_GAP)
end

-- A new cell: its squares and its mark, which follows the member's buffs.
function partyCures.addSquares(cellButton)
    cellButton.squaresFrame = CreateFrame("Frame", nil, cellButton, "SecureFrameTemplate")
    cellButton.squaresFrame:SetAllPoints()
    cellButton.square = createCure(cellButton)
    cellButton.heal = createHeal("InstinctHeal_", cellButton, HEALS[1].id)
    cellButton.touch = createTouch(cellButton)
    if cellButton.own then cellButton.swiftmend = createSwiftmend(cellButton) end
    cellButton.squares = { cellButton.square, cellButton.heal, cellButton.touch } -- placed in this order
    cellButton.mark = createMark(cellButton)
    members[#members + 1] = cellButton
    toggle:SetFrameRef("squares" .. #members, cellButton.squaresFrame)
    toggle:SetAttribute("count", #members)
    local buffs = CreateFrame("Frame", nil, cellButton)
    buffs:RegisterUnitEvent("UNIT_AURA", cellButton.unit)
    buffs:SetScript("OnEvent", function()
        if cellButton:IsVisible() then partyCures.updateMark(cellButton) end
    end)
end

-- A square's width and height. own: in the player's own group, as big as Mark of
-- the Wild's icon, else in the raid's others, as high as the cell.
local function squareSize(own)
    local height = ns.db.cellHeight
    if not own then return RAID_SQUARE_WIDTH, height end
    local side = height - 2 * MARGIN
    return side, side
end

-- The room of the squares on, with a gap before each: the cures', which the cell
-- leaves it, then the heals', added to it.
function partyCures.rooms(own, gap)
    local room = gap + squareSize(own)
    return curing and room or 0, (healing and room or 0) + (hasTouch(own) and room or 0)
end

-- spell: nil for none.
local function setClick(square, click, spell)
    square:SetAttribute("*type" .. click, spell and "spell")
    square:SetAttribute("*spell" .. click, spell)
end

local function setUpSquare(square, on, width, height)
    square:SetSize(width, height)
    square.iconPlace:SetSize(width, width)
    square:SetShown(on)
end

-- The spells known, the squares' sizes, on or off. Out of combat only.
-- oneGroup: the raid has one other group at most, with the room for Healing Touch.
function partyCures.setUp(oneGroup)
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
    local swiftness, touch = knownName(SWIFTNESS), knownName(HEALING_TOUCH)
    touchOn = ns.db.partyTouch and touch ~= nil
    raidTouch = oneGroup
    swiftOn = touchOn and swiftness ~= nil
    local swiftmend = knownName(SWIFTMEND)
    swiftmendOn = ns.db.partySwiftmend and swiftmend ~= nil
    updateCooldowns()
    markNames = { read(C_Spell.GetSpellName, MARK), read(C_Spell.GetSpellName, GIFT) }
    markOn = ns.db.missingMark and knownName(MARK) ~= nil
    spellsSetUp = knownSpells()

    curing = ns.db.partyCures and firstCure ~= nil
    local cureIcon = firstCure and read(C_Spell.GetSpellTexture, firstCure)
    healing = ns.db.partyHeals and knowsHeal
    for _, button in ipairs(members) do
        local width, height = squareSize(button.own)
        button.squaresFrame:SetShown(ns.db.squaresShown)
        setUpSquare(button.square, curing, width, height)
        button.square.idleIcon:SetTexture(cureIcon)
        button.square.auras:SetAuraSlotCandidateFilters("debuff", { includeDispelTypes = dispelTypes })
        setUpSquare(button.heal, healing, width, height)
        if button.own then
            setClick(button.swiftmend, 1, swiftmend)
            button.swiftmend:SetShown(swiftmendOn)
        end
        setUpSquare(button.touch, hasTouch(button.own), width, height)
        setClick(button.touch, 1, touch)
        button.touch:SetAttribute("*macrotext2",
            swiftOn and SWIFT_MACRO:format(swiftness, button.unit, touch) or nil)
        button.touch.swiftIcon:SetShown(swiftReady) -- a new cell's too
        button.mark:SetAttribute("spell", markNames[1]) -- by name: its highest rank known
        if button.own then button.mark:SetSize(width, height) end
        -- Its absence shows: its presence takes the room of the heals for nothing.
        button.auras:SetAuraGroupCandidateFilters("buffs", { excludeSpellIDs = markOn and MARK_RANKS or nil })
    end
    toggle:SetAttribute("shown", ns.db.squaresShown)
    toggle:SetShown(curing or healing or touchOn or swiftmendOn)
    showPlaces()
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
    ns.print("Healing Touch, left click: " .. (not ns.db.partyTouch and "OFF in the options"
        or touchOn and "on" or "NOT KNOWN"))
    ns.print("Nature's Swiftness, right click: " .. (not swiftOn and "off, or NOT KNOWN"
        or swiftReady and "ready" or "on cooldown"))
    ns.print("Swiftmend, in the cell: " .. (not ns.db.partySwiftmend and "OFF in the options"
        or not swiftmendOn and "NOT KNOWN (a talent)" or swiftmendReady and "ready" or "on cooldown"))
    ns.print("Cure and heal squares: " .. (ns.db.squaresShown and "shown" or "HIDDEN by the +/- button"))
    ns.print(("Missing buff: %s, %s"):format(tostring(markNames[1]),
        not ns.db.missingMark and "OFF in the options" or knownName(MARK) and "known" or "NOT KNOWN"))
end

-- PLAYER_REGEN_DISABLED: just before combat, the last time the marks can hide.
-- SPELLS_CHANGED: a spell learned, or anything else in the spellbook.
-- SPELL_UPDATE_COOLDOWN: for Nature's Swiftness and Swiftmend, whose cooldown can end
-- without it.
function partyCures.init()
    C_Timer.NewTicker(RANGE_INTERVAL, function()
        updateRange()
        if swiftOn and not swiftReady or swiftmendOn and not swiftmendReady then updateCooldowns() end
    end)
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            for _, button in ipairs(members) do button.mark:Hide() end
        elseif event == "SPELL_UPDATE_COOLDOWN" then
            if swiftOn or swiftmendOn then updateCooldowns(event) end
        elseif knownSpells() ~= spellsSetUp then
            ns.groupFrames.applySettings()
        end
    end)
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
end
