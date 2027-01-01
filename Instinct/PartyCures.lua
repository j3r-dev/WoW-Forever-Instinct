-- The square buttons at the end of each cell of the group's and the raid's frames
-- (GroupFrames.lua): a left and a right click cast a spell or use an item on the member,
-- chosen in the options, for every class. There are as many squares as have something to
-- do, MAX_SQUARES at most. From the third one on, they show in one's own group, and in the
-- only other one of a raid of 10: a bigger raid lacks the room. A spell is cast at the
-- highest rank known. Druids have three squares by default, the other classes none:
--   the first one: Abolish Poison (Cure Poison until it is learned), Remove Curse;
--   the second one: Rejuvenation, Regrowth;
--   the third one: Healing Touch, and Nature's Swiftness (a talent) then Healing Touch,
--   instant with it: a macro.
-- A square shows the icon of its left click, or of the right one without any. What it
-- tells depends on what they cast:
--   a cure: when a debuff that it removes is on the member, the square takes the color of
--   its type (green for a poison, purple for a curse...) and shows its icon, both blinking,
--   and its time left;
--   a heal: its icon is bright while the member lacks health;
--   with nothing to do, its icon is grey and faint; always bright if it does neither.
-- Out of the range of the spell whose icon shows, it is dimmed: with the cell for the
-- heals (40 yards) and the items, checked here for the others. Nature's Swiftness's small
-- icon shows in the corner while it is ready. While it isn't, its click casts Healing
-- Touch alone.
-- In a druid's own group, inside the cell, left of the percentage: Swiftmend's icon (a
-- talent). It shows only while the druid's own Rejuvenation or Regrowth, which it needs,
-- is on this member, with its time left, and it is off cooldown. A left click there casts
-- it, in any state; a right click opens the game's menu, as on the rest of the cell.
-- A button over the squares of one's own group, a minus sign, hides them all, the
-- raid's too; then a plus sign, it shows them again, in combat too. They keep their room: nothing else moves.
--
-- Auras are secret in combat: Blizzard's aura container (as for the target's
-- auras) finds the debuff itself, by its dispel type, and shows it. The addon
-- never knows that there is one, nor its type: it can neither choose the spell
-- nor play a sound, and the squares stay clickable with nothing to cure. The health
-- is always secret: the game turns it into the opacity of the heals' icons. The aura
-- container also finds Rejuvenation and Regrowth for Swiftmend, by the spell IDs of
-- their ranks.
--
-- A button that casts a spell is a secure button: the addon creates, sizes and
-- sets them up out of combat only (GroupFrames.lua's setUp). The squares show and
-- hide with their cell. The button that hides the squares is a secure one: the game
-- itself runs what its click does.
local _, ns = ...
local L, read = ns.L, ns.read

local SWIFTNESS = 17116 -- Nature's Swiftness: no global cooldown, so that both spells go in one click
local HEALING_TOUCH = 5185
local SWIFTMEND = 18562
local MAX_SQUARES = 6

-- The spells that cure or heal, by class, in the options' order: a square tells when they
-- are needed. Their IDs: Rankedboost's Forever pages and warcraft.wiki.gg.
-- cures: the types of the debuffs it removes. heals: for who lacks health.
-- orElse: what is cast until it is learned.
local CLASS_SPELLS = {
    DRUID = {
        { id = 2893, cures = { "Poison" }, orElse = 8946 }, -- Abolish Poison
        { id = 8946, cures = { "Poison" } }, -- Cure Poison
        { id = 2782, cures = { "Curse" } }, -- Remove Curse
        { id = 774, heals = true }, -- Rejuvenation
        { id = 8936, heals = true }, -- Regrowth
        { id = HEALING_TOUCH, heals = true },
        { id = SWIFTNESS, heals = true }, -- then Healing Touch
        { id = SWIFTMEND, heals = true },
        { id = 408120, heals = true }, -- Wild Growth, a talent
    },
    PRIEST = {
        { id = 527, cures = { "Magic" } }, -- Dispel Magic
        { id = 552, cures = { "Disease" }, orElse = 528 }, -- Abolish Disease
        { id = 528, cures = { "Disease" } }, -- Cure Disease
        { id = 139, heals = true }, -- Renew
        { id = 2050, heals = true }, -- Lesser Heal
        { id = 2054, heals = true }, -- Heal
        { id = 2061, heals = true }, -- Flash Heal
        { id = 2060, heals = true }, -- Greater Heal
        { id = 596, heals = true }, -- Prayer of Healing
        { id = 402174, heals = true }, -- Penance, a talent
        { id = 401859, heals = true }, -- Prayer of Mending, a talent
    },
    PALADIN = {
        { id = 4987, cures = { "Poison", "Disease", "Magic" }, orElse = 1152 }, -- Cleanse
        { id = 1152, cures = { "Poison", "Disease" } }, -- Purify
        { id = 635, heals = true }, -- Holy Light
        { id = 19750, heals = true }, -- Flash of Light
        { id = 1311606, heals = true }, -- Holy Shock, a talent
        { id = 633, heals = true }, -- Lay on Hands
    },
    SHAMAN = {
        { id = 526, cures = { "Poison" } }, -- Cure Poison
        { id = 2870, cures = { "Disease" } }, -- Cure Disease
        { id = 331, heals = true }, -- Healing Wave
        { id = 8004, heals = true }, -- Lesser Healing Wave
        { id = 1064, heals = true }, -- Chain Heal
        { id = 408521, heals = true }, -- Riptide, a talent
    },
    MAGE = {
        { id = 475, cures = { "Curse" } }, -- Remove Lesser Curse
    },
}
local DRUID_SQUARES = { { 2893, 2782 }, { 774, 8936 }, { HEALING_TOUCH, SWIFTNESS } } -- by default: left, right

-- The squares, in their order.
-- settings: of its left click, then of its right one (ns.db), as the bars' (BarClicks.lua).
-- What setUp makes of them:
--   1 and 2: what each click does (actionFor), nil for nothing; first: the one whose icon
--   shows, nil if the square is off; debuffs: the types it cures, nil for none;
--   heals, swift: whether a click heals, and casts Nature's Swiftness;
--   near: whether its range is checked here.
local SQUARES = {}
for number = 1, MAX_SQUARES do
    SQUARES[number] = { settings = { "button" .. number .. "Left", "button" .. number .. "Right" } }
end
local RAID_SQUARES = 2 -- in the cells of a raid bigger than 10

-- Every rank of what Swiftmend needs (the same as WoW Classic's, on Rankedboost's Forever pages).
local SWIFTMEND_NEEDS = {}
for _, id in ipairs({
    774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
    8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858, -- Regrowth
}) do SWIFTMEND_NEEDS[id] = true end
-- For an emergency: stops the cast in progress, and leaves the form, in which
-- neither can be cast. The two spells' names, the member between them.
local SWIFT_MACRO = "/stopcasting\n/cancelform\n/cast %s\n/cast [@%s] %s"
local SQUARE_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 } -- with nothing to do: discreet
local IDLE_ICON_ALPHA = 0.35
local UNKNOWN_SPELL = "|cff808080%s|r" -- in the options: grey
local RAID_SQUARE_WIDTH = 28 -- the raid's cells are narrower
local MARGIN = 6 -- above and under the squares in one's own group
local TOGGLE_SIZE = 18
local TOGGLE_GAP = 4 -- over the first cell
local SIGN_LENGTH, SIGN_THICKNESS = 10, 2 -- its plus or its minus
local SWIFT_ICON_SIZE = 14 -- in the corner of its square's icon
local TIME_LEFT_SIZE = 12
local RANGE_INTERVAL = 0.3 -- seconds between two checks of the spells' range, which has no event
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

local spells = {} -- the class's, in CLASS_SPELLS
local spellByID = {}
-- Every cell's button, with its `squares`, in the order of SQUARES, its `swiftmend` (in
-- a druid's own group only), in the cell, and their parent `squaresFrame`.
local members = {}
local toggle -- the button that hides and shows the squares
local healing = false -- a square heals
local allInRaid = false -- every square on is in the raid's other group too
local swiftOn, swiftmendOn = false, false -- Nature's Swiftness in a square, Swiftmend in the cells
local swiftReady, swiftmendReady -- both on and off cooldown
local namesSetUp -- the spells' that the clicks cast, as set up

-- What a click does, from its setting: nil for nothing, or for a spell not known.
-- kind: "spell" or "item". name: the spell's.
local function actionFor(setting)
    local kind, id = ns.barClicks.parse(ns.db[setting])
    if kind ~= "spell" then return kind and { kind = kind, id = id } or nil end
    local spell, name = spellByID[id] or { id = id }, ns.knownSpellName(id)
    if not name and spell.orElse then spell, name = spellByID[spell.orElse], ns.knownSpellName(spell.orElse) end
    return name and { kind = kind, id = spell.id, name = name, cures = spell.cures, heals = spell.heals } or nil
end

-- The names of the spells that the clicks cast, in a row: another one once any is learned.
local function spellNames()
    local names = { tostring(ns.knownSpellName(SWIFTMEND)) }
    for _, square in ipairs(SQUARES) do
        for _, setting in ipairs(square.settings) do
            local action = actionFor(setting)
            names[#names + 1] = action and action.name or ""
        end
    end
    return table.concat(names, ",")
end

-- Whether a square, by its number, shows in this cell. own: in one's own group.
local function isOn(number, own)
    return SQUARES[number].first ~= nil and (number <= RAID_SQUARES or own or allInRaid)
end

local function countOn(own)
    local count = 0
    for number in ipairs(SQUARES) do
        if isOn(number, own) then count = count + 1 end
    end
    return count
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

-- A secure button that casts on a member, over the cell's, as its child. Who lacks a
-- buff has one too (MissingBuffs.lua).
function partyCures.createCastButton(name, parent, cellButton)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:SetAttribute("unit", cellButton.unit)
    addLight(button)
    return button
end

-- A square. What it shows is in its `place`, under the cell's button too, whose icons
-- would take the mouse.
local function createSquare(number, cellButton)
    local name = "InstinctSquare" .. number .. "_" .. cellButton.unit
    local square = partyCures.createCastButton(name, cellButton.squaresFrame, cellButton)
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
    local name = "InstinctSwiftmend_" .. cellButton.unit
    local square = partyCures.createCastButton(name, cellButton.squaresFrame, cellButton)
    square:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    square:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    square:SetAttribute("type", "spell") -- Swiftmend: setUp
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
        if button.swiftmend then button.swiftmend.place:SetShown(swiftmendOn and shown) end
    end
    toggle.plus:SetShown(not shown)
end

-- The range of the spells but the heals, for the squares that show only.
local function updateRange()
    for _, button in ipairs(members) do
        for number, square in ipairs(button.squares) do
            local does = SQUARES[number]
            if does.near and button.unit ~= "player" and square:IsVisible() then
                ns.dimOutOfRange(square.place, does.first.name, button.unit)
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
        if button.swiftmend then button.swiftmend.auras:SetAlpha(mend and 1 or 0) end
    end
end

---------------------------------------------------------------------------
-- Called by GroupFrames.lua, Core.lua, Options.lua and MissingBuffs.lua
---------------------------------------------------------------------------

-- The class's spells, and the settings' default values: before the saved ones are read.
function partyCures.setClass(class)
    spells = CLASS_SPELLS[class] or spells
    for _, spell in ipairs(spells) do spellByID[spell.id] = spell end
    for number, square in ipairs(SQUARES) do
        local defaults = class == "DRUID" and DRUID_SQUARES[number] or {}
        for click, setting in ipairs(square.settings) do
            ns.DEFAULTS[setting] = defaults[click] and "spell:" .. defaults[click] or ns.barClicks.NOTHING
        end
    end
end

-- For the options: the settings of each square, left and right.
partyCures.SQUARES = SQUARES

-- Whether the options show a square's settings: of those used, and of the next one.
function partyCures.isOffered(number)
    if number == 1 then return true end
    for other = number - 1, MAX_SQUARES do
        for _, setting in ipairs(SQUARES[other].settings) do
            if ns.db[setting] ~= ns.barClicks.NOTHING then return true end
        end
    end
    return false
end

-- What the options list for a click: nothing, the class's cures and heals, in grey those
-- that the player doesn't know, their other spells but those that harm, then the items
-- worn or in the bags that have a use.
function partyCures.choices(setting)
    local container, add = ns.barClicks.newChoices()
    local listed = {} -- by name, the same for all the ranks
    for _, spell in ipairs(spells) do
        local name = read(C_Spell.GetSpellName, spell.id)
        if name then -- else not in the game
            listed[name] = true
            local known = ns.knownSpellName(spell.id)
            if spell.id == SWIFTNESS then
                name = name .. " + " .. tostring(read(C_Spell.GetSpellName, HEALING_TOUCH))
            end
            add("spell", spell.id, known and name or UNKNOWN_SPELL:format(name))
        end
    end
    local kind, id = ns.barClicks.parse(ns.db[setting])
    local chosen = kind == "spell" and read(C_Spell.GetSpellName, id)
    for _, spell in ipairs(ns.barClicks.knownSpells()) do
        if not listed[spell.name] and not read(C_Spell.IsSpellHarmful, spell.spellID) then
            add("spell", spell.name == chosen and id or spell.spellID) -- chosen at a lower rank: still this one
        end
    end
    for _, item in ipairs(ns.barClicks.usableItems()) do add("item", item) end
    if kind then add(kind, id) end -- a spell no longer known, an item without any left
    return container:GetData()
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

-- A new cell: its squares come with setUp, as they are needed.
function partyCures.addSquares(cellButton)
    cellButton.squaresFrame = CreateFrame("Frame", nil, cellButton, "SecureFrameTemplate")
    cellButton.squaresFrame:SetAllPoints()
    cellButton.squares = {}
    if cellButton.own and ns.isDruid then cellButton.swiftmend = createSwiftmend(cellButton) end
    members[#members + 1] = cellButton
    toggle:SetFrameRef("squares" .. #members, cellButton.squaresFrame)
    toggle:SetAttribute("count", #members)
end

-- A square's width and height. own: in the player's own group, as big as the icon of a
-- missing buff, else in the raid's others, as high as the cell.
function partyCures.squareSize(own)
    local height = ns.db.cellHeight
    if not own then return RAID_SQUARE_WIDTH, height end
    local side = height - 2 * MARGIN
    return side, side
end

-- The room of the squares on, with a gap before each: the first one's, which the cell
-- leaves it, then the others', added to it.
function partyCures.rooms(own, gap)
    local room, count = gap + partyCures.squareSize(own), countOn(own)
    return math.min(count, 1) * room, math.max(count - 1, 0) * room
end

-- action: nil for nothing.
local function setClick(square, click, action)
    local isItem = action ~= nil and action.kind == "item"
    local macro
    if action and action.id == SWIFTNESS and not isItem then
        macro = SWIFT_MACRO:format(action.name, square:GetAttribute("unit"),
            tostring(read(C_Spell.GetSpellName, HEALING_TOUCH)))
    end
    square:SetAttribute("*type" .. click, macro and "macro" or action and action.kind)
    square:SetAttribute("*spell" .. click, action and action.name) -- by name: the highest rank known
    square:SetAttribute("*item" .. click, isItem and "item:" .. action.id or nil)
    square:SetAttribute("*macrotext" .. click, macro)
end

-- What each square does, from the options and the spells known.
local function readOptions()
    healing, swiftOn = false, false
    for _, square in ipairs(SQUARES) do
        square.debuffs, square.heals, square.swift = nil, false, false
        for click, setting in ipairs(square.settings) do
            local action = actionFor(setting)
            square[click] = action
            if action then
                for _, dispelType in ipairs(action.cures or {}) do
                    square.debuffs = square.debuffs or {}
                    square.debuffs[dispelType] = true
                end
                square.heals = square.heals or action.heals == true
                square.swift = square.swift or action.kind == "spell" and action.id == SWIFTNESS
            end
        end
        square.first = square[1] or square[2]
        square.near = square.first ~= nil and square.first.kind == "spell" and not square.first.heals
        healing, swiftOn = healing or square.heals, swiftOn or square.swift
    end
    swiftmendOn = ns.isDruid and ns.db.partySwiftmend and ns.knownSpellName(SWIFTMEND) ~= nil
end

-- number: in SQUARES.
local function setUpSquare(square, number, cellButton)
    local does, width, height = SQUARES[number], partyCures.squareSize(cellButton.own)
    square:SetSize(width, height)
    square.iconPlace:SetSize(width, width)
    for click in ipairs(does.settings) do setClick(square, click, does[click]) end
    local _, icon = ns.barClicks.nameAndIcon(does.first.kind, does.first.id)
    square.icon:SetTexture(icon)
    square.idleIcon:SetTexture(icon)
    if not does.heals then square.iconPlace:SetAlpha(does.debuffs and 0 or 1) end -- else by updateHeals
    square.place.rangeAlpha = nil -- it may have followed the cell's opacity since (updateOpacity)
    if does.near then ns.dimOutOfRange(square.place, does.first.name, cellButton.unit) end
    square.swiftIcon:SetShown(does.swift and swiftReady)
    if does.debuffs then
        if not square.auras then createDebuff(square, cellButton.unit) end
        square.auras:SetAuraSlotCandidateFilters("debuff", { includeDispelTypes = does.debuffs })
    end
    if square.auras then square.auras:SetShown(does.debuffs ~= nil) end
end

-- Creates those needed, in their order.
local function setUpSquares(cellButton)
    local squares = cellButton.squares
    for number in ipairs(SQUARES) do
        local on = isOn(number, cellButton.own)
        while on and #squares < number do squares[#squares + 1] = createSquare(#squares + 1, cellButton) end
        if squares[number] then squares[number]:SetShown(on) end
        if on then setUpSquare(squares[number], number, cellButton) end
    end
end

-- What the squares do, their sizes, on or off. Out of combat only.
-- oneGroup: the raid has one other group at most, with the room for all the squares.
function partyCures.setUp(oneGroup)
    allInRaid = oneGroup
    namesSetUp = spellNames()
    readOptions()
    updateCooldowns()
    for _, button in ipairs(members) do
        button.squaresFrame:SetShown(ns.db.squaresShown)
        setUpSquares(button)
        if button.swiftmend then
            button.swiftmend:SetAttribute("spell", ns.knownSpellName(SWIFTMEND))
            button.swiftmend:SetShown(swiftmendOn)
        end
    end
    toggle:SetAttribute("shown", ns.db.squaresShown)
    toggle:SetShown(countOn(true) > 0 or swiftmendOn)
    followToggle()
end

-- /inst diag: what each click of the squares does, and whether they are hidden.
function partyCures.diagnose()
    for number, square in ipairs(SQUARES) do
        for click, setting in ipairs(square.settings) do
            local kind, id = ns.barClicks.parse(ns.db[setting])
            if kind then
                local action = square[click]
                ns.print(("Button %d, %s click: %s"):format(number, click == 1 and "left" or "right",
                    action and action.name
                        or tostring((ns.barClicks.nameAndIcon(kind, id))) .. (action and "" or ", NOT KNOWN")))
            end
        end
    end
    ns.print("Buttons: " .. (countOn(true) == 0 and "none" or ns.db.squaresShown and "shown"
        or "HIDDEN by the +/- button"))
    if not ns.isDruid then return end
    ns.print("Nature's Swiftness: " .. (not swiftOn and "on no button, or NOT KNOWN"
        or swiftReady and "ready" or "on cooldown"))
    ns.print("Swiftmend, in the cell: " .. (not ns.db.partySwiftmend and "OFF in the options"
        or not swiftmendOn and "NOT KNOWN (a talent)" or swiftmendReady and "ready" or "on cooldown"))
end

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
        if event == "SPELL_UPDATE_COOLDOWN" then
            if swiftOn or swiftmendOn then updateCooldowns(event) end
        elseif spellNames() ~= namesSetUp then
            ns.groupFrames.applySettings()
        end
    end)
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
end
