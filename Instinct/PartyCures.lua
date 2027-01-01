-- Curing and healing the group (druids): three squares at the end of each cell of the
-- group's and the raid's frames (GroupFrames.lua). The options choose what a left and a
-- right click on each one cast on the member, at the highest rank known. By default:
--   the first one: Abolish Poison (Cure Poison until it is learned), Remove Curse;
--   the second one: Rejuvenation, Regrowth;
--   the third one: Healing Touch, and Nature's Swiftness (a talent) then Healing Touch,
--   instant with it: a macro. It shows in one's own group, and in the only other one of
--   a raid of 10: a bigger raid lacks the room.
-- A square shows the icon of its left click, or of the right one without any, and hides
-- without both. What it tells depends on what they cast:
--   a cure: when a poison or a curse that it removes is on the member, the square takes
--   the color of its type (green for a poison, purple for a curse) and shows its icon,
--   both blinking, and its time left;
--   a heal: its icon is bright while the member lacks health;
--   with nothing to do, its icon is grey and faint; always bright if it does neither.
-- Out of the range of the spell whose icon shows, it is dimmed: with the cell for the
-- heals (40 yards), checked here for the others (30 yards). Nature's Swiftness's small
-- icon shows in the corner while it is ready. While it isn't, its click casts Healing
-- Touch alone.
-- In one's own group, inside the cell, left of the percentage: Swiftmend's icon (a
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
-- of the heals' icons. The aura container also finds Rejuvenation and Regrowth
-- for Swiftmend, by the spell IDs of their ranks.
--
-- A button that casts a spell is a secure button: the addon creates, sizes and
-- sets them up out of combat only (GroupFrames.lua's setUp). The squares show and
-- hide with their cell; the marks hide just before combat. The button that hides the
-- squares is a secure one: the game itself runs what its click does.
local _, ns = ...
local L, read = ns.L, ns.read

local SWIFTNESS = 17116 -- Nature's Swiftness: no global cooldown, so that both spells go in one click
local HEALING_TOUCH = 5185
local SWIFTMEND = 18562
-- The buff whose absence shows. Told by its name, the same for all its ranks.
local MARK = 1126 -- Mark of the Wild
local GIFT = 21849 -- Gift of the Wild, its version for the whole group: as good

-- What a click on a square can cast: the options' choices, in this order.
-- cures: the type of the debuffs it removes. heals: for who lacks health.
-- name: nil unless the player knows it (readSpells).
local SPELLS = {
    { id = 2893, cures = "Poison" }, -- Abolish Poison
    { id = 8946, cures = "Poison" }, -- Cure Poison
    { id = 2782, cures = "Curse" }, -- Remove Curse
    { id = 774, heals = true }, -- Rejuvenation
    { id = 8936, heals = true }, -- Regrowth
    { id = HEALING_TOUCH, heals = true },
    { id = SWIFTNESS, heals = true }, -- then Healing Touch
    { id = SWIFTMEND, heals = true },
    { id = 408120, heals = true }, -- Wild Growth, a talent
    { id = 29166 }, -- Innervate
    { id = MARK },
    { id = GIFT },
    { id = 467 }, -- Thorns
    { id = 20484 }, -- Rebirth
    { id = 437138 }, -- Revive
}
local SPELL_BY_ID = {}
for _, spell in ipairs(SPELLS) do SPELL_BY_ID[spell.id] = spell end
local NOTHING = 0 -- the options' other choice
local SIDES = { "Left", "Right" } -- of a click, by its number in the secure buttons' attributes

-- The squares, in their order, with what setUp makes of the options:
--   1 and 2: the spell of each click, nil for none; first: the one whose icon shows, nil
--   if the square is off; debuffs: the types it cures, nil for none;
--   heals, swift: whether a click heals, and casts Nature's Swiftness.
-- key: of its two settings, with the side of the click.
local SQUARES = { { key = "square1" }, { key = "square2" }, { key = "square3" } }

-- Every rank of what Swiftmend needs (the same as WoW Classic's, on Rankedboost's Forever pages).
local SWIFTMEND_NEEDS = {}
for _, id in ipairs({
    774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
    8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858, -- Regrowth
}) do SWIFTMEND_NEEDS[id] = true end
-- For an emergency: stops the cast in progress, and leaves the form, in which
-- neither can be cast. The two spells' names, the member between them.
local SWIFT_MACRO = "/stopcasting\n/cancelform\n/cast %s\n/cast [@%s] %s"
-- Every rank of Mark and Gift of the Wild (Rankedboost's Forever pages): left out of the cells' buffs.
local MARK_RANKS = {}
for _, id in ipairs({ 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 }) do MARK_RANKS[id] = true end
local SQUARE_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 } -- with nothing to do: discreet
local IDLE_ICON_ALPHA = 0.35
local UNKNOWN_SPELL = "|cff808080%s|r" -- in the options: grey
local RAID_SQUARE_WIDTH = 28 -- the raid's cells are narrower
local MARK_GAP = 4 -- right of the cell
local MARGIN = 6 -- above and under Mark of the Wild's icon, and the squares in one's own group
local RAID_MARK_SIZE = 14
local TOGGLE_SIZE = 18
local TOGGLE_GAP = 4 -- over the first cell
local SIGN_LENGTH, SIGN_THICKNESS = 10, 2 -- its plus or its minus
local SWIFT_ICON_SIZE = 14 -- in the corner of its square's icon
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

-- Every cell's button, with its `squares`, in the order of SQUARES, its `swiftmend` (in
-- one's own group only), in the cell, their parent `squaresFrame`, and its `mark`.
local members = {}
local toggle -- the button that hides and shows the squares
local healing = false -- a square heals
local thirdInRaid = false -- the third square, if on, is in the raid's other group too
local swiftOn, swiftmendOn = false, false -- Nature's Swiftness in a square, Swiftmend in the cells
local swiftReady, swiftmendReady -- both on and off cooldown
local nearSpell -- to check the range of what reaches 30 yards, the same for all: a spell's name, if any shows
local markNames = {} -- Mark of the Wild's, then Gift of the Wild's
local markOn -- in the options, and known

-- Which spells the player knows: their names, the same for all their ranks. Cast by
-- name, they are at the highest one known. Returns whether any changed.
local function readSpells()
    local changed = false
    for _, spell in ipairs(SPELLS) do
        local name = read(C_Spell.GetSpellName, spell.id)
        name = read(C_Spell.GetSpellInfo, name) and name -- by name: the player's own spells only
        if name ~= spell.name then spell.name, changed = name, true end
    end
    return changed
end

-- The spell that a click casts, nil for none or one not known: the options' choice. For
-- a cure not known, the other one of the same debuffs.
local function spellFor(setting)
    local chosen = SPELL_BY_ID[ns.db[setting]]
    if not chosen or chosen.name then return chosen end
    for _, spell in ipairs(SPELLS) do
        if chosen.cures and spell.cures == chosen.cures and spell.name then return spell end
    end
end

-- Whether a square, by its number, shows in this cell. own: in one's own group.
local function isOn(number, own)
    return SQUARES[number].first ~= nil and (number < 3 or own or thirdInRaid)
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

-- A square. What it shows is in its `place`, under the cell's button too, whose icons
-- would take the mouse.
local function createSquare(number, cellButton)
    local name = "InstinctSquare" .. number .. "_" .. cellButton.unit
    local square = createCastButton(name, cellButton.squaresFrame, cellButton)
    -- On the press or on the release, as the game's "Cast on key down" says:
    -- both are needed (BarClicks.lua).
    square:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonDown", "RightButtonUp")
    square:SetPassThroughButtons("MiddleButton", "Button4", "Button5")

    local place = CreateFrame("Frame", nil, square)
    square.place = place
    place:SetAllPoints()
    place:SetFrameLevel(cellButton.cell:GetFrameLevel())
    ns.bars.addBorder(place)
    local background = place:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(SQUARE_COLOR.r, SQUARE_COLOR.g, SQUARE_COLOR.b, SQUARE_COLOR.a)
    square.iconPlace = CreateFrame("Frame", nil, place) -- the bright icon, sized by setUp
    square.iconPlace:SetPoint("CENTER")
    square.icon = ns.bars.addIcon(square.iconPlace)
    square.idleIcon = place:CreateTexture(nil, "ARTWORK") -- under it
    square.idleIcon:SetAllPoints(square.iconPlace)
    square.idleIcon:SetDesaturated(true)
    square.idleIcon:SetAlpha(IDLE_ICON_ALPHA)
    ns.bars.cropIcon(square.idleIcon)
    square.swiftIcon = CreateFrame("Frame", nil, square.iconPlace) -- shown by updateCooldowns
    square.swiftIcon:SetPoint("BOTTOMRIGHT")
    square.swiftIcon:SetSize(SWIFT_ICON_SIZE, SWIFT_ICON_SIZE)
    ns.bars.addIcon(square.swiftIcon):SetTexture(read(C_Spell.GetSpellTexture, SWIFTNESS))
    return square
end

-- The debuff that a square cures, found and shown by the game. Created once needed.
local function createDebuff(square, unit)
    square.auras = CreateFrame("AuraContainer", nil, square.place, "CustomAuraContainerTemplate")
    square.auras:SetAllPoints()
    square.auras:SetUnit(unit)
    square.auras:AddAuraSlot("debuff", "HARMFUL", {
        candidateFilters = { includeDispelTypes = {} }, -- setUp's
        initializeFrame = function(auraButton) setUpDebuff(auraButton, square.place, square.iconPlace) end,
    })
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

-- What the toggle's click leaves to the addon, as it isn't secure: what Swiftmend's
-- button shows, in the cell, and its own sign.
local function followToggle()
    local shown = ns.db.squaresShown
    for _, button in ipairs(members) do
        if button.own then button.swiftmend.place:SetShown(swiftmendOn and shown) end
    end
    toggle.plus:SetShown(not shown)
end

-- The opacity of what reaches 30 yards, by the last check of its member.
local function nearAlpha(button)
    return button.inSpellRange == false and OUT_OF_RANGE_ALPHA or 1
end

-- The game says nothing (nil) when it can't tell: dimmed only for who is too far
-- for the game to see, in another zone for instance.
local function updateRange()
    if not nearSpell then return end
    for _, button in ipairs(members) do
        if button.unit ~= "player" and button:IsVisible() then
            local inRange = read(C_Spell.IsSpellInRange, nearSpell, button.unit)
            if inRange == nil then inRange = read(UnitIsVisible, button.unit) ~= false end
            if inRange ~= button.inSpellRange then
                button.inSpellRange = inRange
                for number, square in ipairs(button.squares) do
                    if SQUARES[number].near then square.place:SetAlpha(nearAlpha(button)) end
                end
                button.mark:SetAlpha(nearAlpha(button))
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
        for number, square in ipairs(button.squares) do
            square.swiftIcon:SetShown(swift and SQUARES[number].swift)
        end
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

-- What the options list for a click: nothing, then the spells, in grey those that the
-- player doesn't know.
function partyCures.choices()
    local container = Settings.CreateControlTextContainer()
    container:Add(NOTHING, L.CLICK_NOTHING)
    for _, spell in ipairs(SPELLS) do
        local name = read(C_Spell.GetSpellName, spell.id)
        if name then -- else not in the game
            if spell.id == SWIFTNESS then
                name = name .. " + " .. tostring(read(C_Spell.GetSpellName, HEALING_TOUCH))
            end
            container:Add(spell.id, ("|T%s:16|t %s"):format(tostring(read(C_Spell.GetSpellTexture, spell.id)),
                spell.name and name or UNKNOWN_SPELL:format(name)))
        end
    end
    return container:GetData()
end

-- Whether a cell's member lacks Mark of the Wild.
-- Out of combat only: the marks are secure buttons, and the buffs are secret
-- in combat. In a battleground, they are out of combat too: no marks there.
function partyCures.updateMark(button)
    if InCombatLockdown() then return end
    button.mark:SetShown(markOn and read(C_Secrets.ShouldAurasBeSecret) == false and lacksMark(button.unit))
end

-- The heals' icons, while the member lacks health. alive: neither dead nor offline.
function partyCures.updateHeals(button, alive)
    if not healing then return end
    local alpha = 0
    if alive then alpha = UnitHealthPercent(button.unit, true, ns.bars.HIDE_WHEN_FULL) end
    for number, square in ipairs(button.squares) do
        if SQUARES[number].heals then square.iconPlace:SetAlpha(alpha) end
    end
end

-- The heals' squares, as opaque as the cell: dimmed out of their range, 40 yards.
function partyCures.updateOpacity(button, alpha)
    for number, square in ipairs(button.squares) do
        if not SQUARES[number].near then square.place:SetAlpha(alpha) end
    end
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
        followToggle()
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
    cellButton.squares = {}
    for number in ipairs(SQUARES) do cellButton.squares[number] = createSquare(number, cellButton) end
    if cellButton.own then cellButton.swiftmend = createSwiftmend(cellButton) end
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

-- The room of the squares on, with a gap before each: the first one's, which the cell
-- leaves it, then the others', added to it.
function partyCures.rooms(own, gap)
    local room = gap + squareSize(own)
    return isOn(1, own) and room or 0, (isOn(2, own) and room or 0) + (isOn(3, own) and room or 0)
end

-- spell: nil for none.
local function setClick(button, click, spell, unit)
    local swift = spell ~= nil and spell.id == SWIFTNESS
    button:SetAttribute("*type" .. click, spell and (swift and "macro" or "spell"))
    button:SetAttribute("*spell" .. click, spell and spell.name)
    button:SetAttribute("*macrotext" .. click,
        swift and SWIFT_MACRO:format(spell.name, unit, tostring(read(C_Spell.GetSpellName, HEALING_TOUCH))) or nil)
end

-- What each square does, from the options and the spells known.
local function readOptions()
    healing, swiftOn, markOn = false, false, ns.db.missingMark and SPELL_BY_ID[MARK].name ~= nil
    local near = markOn
    for _, square in ipairs(SQUARES) do
        square.debuffs, square.heals, square.swift = nil, false, false
        for click, side in ipairs(SIDES) do
            local spell = spellFor(square.key .. side)
            square[click] = spell
            if spell then
                if spell.cures then
                    square.debuffs = square.debuffs or {}
                    square.debuffs[spell.cures] = true
                end
                square.heals = square.heals or spell.heals == true
                square.swift = square.swift or spell.id == SWIFTNESS
            end
        end
        square.first = square[1] or square[2]
        square.near = square.first ~= nil and not square.first.heals
        healing, swiftOn, near = healing or square.heals, swiftOn or square.swift, near or square.near
    end
    nearSpell = near and SPELL_BY_ID[MARK].name or nil -- it reaches 30 yards, and who is alive
    swiftmendOn = ns.db.partySwiftmend and SPELL_BY_ID[SWIFTMEND].name ~= nil
end

-- number: in SQUARES.
local function setUpSquare(square, number, cellButton)
    local does, width, height = SQUARES[number], squareSize(cellButton.own)
    square:SetSize(width, height)
    square.iconPlace:SetSize(width, width)
    square:SetShown(isOn(number, cellButton.own))
    if not square:IsShown() then return end
    for click in ipairs(SIDES) do setClick(square, click, does[click], cellButton.unit) end
    local icon = read(C_Spell.GetSpellTexture, does.first.id)
    square.icon:SetTexture(icon)
    square.idleIcon:SetTexture(icon)
    if not does.heals then square.iconPlace:SetAlpha(does.debuffs and 0 or 1) end -- else by updateHeals
    if does.near then square.place:SetAlpha(nearAlpha(cellButton)) end -- else by updateOpacity
    square.swiftIcon:SetShown(does.swift and swiftReady)
    if does.debuffs then
        if not square.auras then createDebuff(square, cellButton.unit) end
        square.auras:SetAuraSlotCandidateFilters("debuff", { includeDispelTypes = does.debuffs })
    end
    if square.auras then square.auras:SetShown(does.debuffs ~= nil) end
end

-- The spells known, what the squares do, their sizes, on or off. Out of combat only.
-- oneGroup: the raid has one other group at most, with the room for the third square.
function partyCures.setUp(oneGroup)
    thirdInRaid = oneGroup
    readSpells()
    readOptions()
    updateCooldowns()
    markNames = { read(C_Spell.GetSpellName, MARK), read(C_Spell.GetSpellName, GIFT) }
    for _, button in ipairs(members) do
        button.squaresFrame:SetShown(ns.db.squaresShown)
        for number, square in ipairs(button.squares) do setUpSquare(square, number, button) end
        if button.own then
            setClick(button.swiftmend, 1, SPELL_BY_ID[SWIFTMEND])
            button.swiftmend:SetShown(swiftmendOn)
            button.mark:SetSize(squareSize(true))
        end
        button.mark:SetAttribute("spell", markNames[1]) -- by name: its highest rank known
        -- Its absence shows: its presence takes the room of the heals for nothing.
        button.auras:SetAuraGroupCandidateFilters("buffs", { excludeSpellIDs = markOn and MARK_RANKS or nil })
    end
    toggle:SetAttribute("shown", ns.db.squaresShown)
    toggle:SetShown(isOn(1, true) or isOn(2, true) or isOn(3, true) or swiftmendOn)
    followToggle()
end

-- /inst diag: the spell each click casts, whether the squares are hidden and the marks on.
function partyCures.diagnose()
    for number, square in ipairs(SQUARES) do
        for click, side in ipairs(SIDES) do
            local chosen, spell = ns.db[square.key .. side], square[click]
            ns.print(("Square %d, %s click: %s"):format(number, side:lower(), spell and spell.name
                or chosen == NOTHING and "nothing (in the options)"
                or tostring(read(C_Spell.GetSpellName, chosen)) .. ", NOT KNOWN"))
        end
    end
    ns.print("Nature's Swiftness: " .. (not swiftOn and "in no square, or NOT KNOWN"
        or swiftReady and "ready" or "on cooldown"))
    ns.print("Swiftmend, in the cell: " .. (not ns.db.partySwiftmend and "OFF in the options"
        or not swiftmendOn and "NOT KNOWN (a talent)" or swiftmendReady and "ready" or "on cooldown"))
    ns.print("Squares: " .. (ns.db.squaresShown and "shown" or "HIDDEN by the +/- button"))
    ns.print(("Missing buff: %s, %s"):format(tostring(markNames[1]),
        not ns.db.missingMark and "OFF in the options" or SPELL_BY_ID[MARK].name and "known" or "NOT KNOWN"))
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
        elseif readSpells() then
            ns.groupFrames.applySettings()
        end
    end)
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
end
