-- Health and power bars under the character, in place of Blizzard's personal
-- resource display: flat bars with a thin black border, the percentage on the
-- left, the value on the right, in Liberation Sans Bold (Fonts/) with a thin
-- shadow.
-- Above them, while there is a target: its health, colored by its reaction,
-- on a wider bar centered over theirs (the options' width), with its level,
-- colored by difficulty, and its name just above it on the left, and its
-- portrait on the left to tell what it is, in Blizzard's dragon for an elite,
-- a boss or a rare. Under the mouse, while it isn't full, its value gives way
-- to its health out of its total ("1500/3000").
-- Under 30% health (the options' threshold), a red outline lines the health
-- bar.
-- In cat and bear forms (druids), a mana bar too: under the health bar, where
-- a click casts Innervate (SpellButtons.lua), and the form's power (energy,
-- rage) below it. While the power is energy (cat form), the combo points on the
-- target are thin segments along the bottom of its bar, only those it has:
-- red, all gold at 5, when a finishing move is due.
-- Out of combat for a while (30 seconds by default), each bar hides while it is
-- at rest, unless the options turn that off. The target's bar stays.
-- Their size and texts come from the options (Options.lua); Blizzard's Edit
-- Mode unlocks them to be moved.
-- Other features add their own information on them (see ns.bars below).
--
-- UnitHealth is always secret for addons on this client, and so are powers,
-- even out of combat (seen in game), and combo points can be too: values go
-- straight to the widgets, to string.format and to curves, which accept
-- secrets. This file never compares nor computes with them.
local ADDON_NAME, ns = ...
local isSecret, read = ns.isSecret, ns.read

local PADDING = 8 -- between two bars: their colored outlines (3 px out of each) stay apart
local TARGET_GAP = 12 -- between the target's bar and the player's: set apart from them
local TARGET_EXTRA_HEIGHT = 6 -- the target's bar is a little higher than the others
local NAME_GAP = 5 -- between the target's bar and its level and name, above it
local LEVEL_EXTRA_SIZE = 4 -- the target's level is bigger than the texts: read at a glance
local LEVEL_SPACING = 4 -- between the target's level and its name
local TEXT_INSET = 6 -- from a bar's sides to its texts; the target's name too, in line with its percentage
local LEVEL_COLOR = { r = 1, g = 0.82, b = 0 } -- a level that can't be attacked, gold as Blizzard's
local ICON_GAP = 8 -- between a bar and an icon left of it, like a proc's (Procs.lua)
local PORTRAIT_CROP = 0.1 -- of each edge of the target's portrait: closer to its face
local PORTRAIT_SCALE = 2 -- the target's portrait is twice as high as its bar: easier to read
local TEXTURE = "Interface\\Buttons\\WHITE8X8" -- flat: the bar's color only
local BACKGROUND_COLOR = { r = 0.1, g = 0.1, b = 0.1 } -- the empty part of a bar
local SHADE = 0.35 -- how much the bottom of a bar is darkened
local FONT = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Fonts\\LiberationSans-Bold.ttf"
local FALLBACK_FONT = NumberFont_Outline_Med:GetFont() -- the game's number font (Arial Narrow)
local TEXT_LEVEL = 10 -- the texts' frame level above their bar: over what is added on it
local SMOOTH = Enum.StatusBarInterpolation.ExponentialEaseOut -- bars glide to their new value
local MANA_COLOR = { r = 0.1, g = 0.25, b = 1 } -- Blizzard's display's mana color
local ENERGY_COLOR = { r = 0.8, g = 0.65, b = 0 } -- darker than Blizzard's yellow: the white text reads on it
local MAX_COMBO_POINTS = 5
local COMBO_HEIGHT = 4
local COMBO_INSET = 1 -- from the target bar's edges: their borders touch
local COMBO_SPACING = 4 -- between two combo points
local COMBO_COLOR = { r = 1, g = 0.1, b = 0.1 } -- bright red, outlined in black
local COMBO_FULL_COLOR = { r = 1, g = 0.82, b = 0 } -- the gold of the game's proc glows
local OUTLINE_SIZE = 2 -- a colored outline's edges, around a bar
local OUTLINE_GAP = 1 -- between an outline and its bar: the bar's own black border
local LOW_HEALTH_COLOR = { r = 1, g = 0.1, b = 0.1 }
local HIGHLIGHT_COLOR = { r = 0.25, g = 0.6, b = 1, a = 0.35 } -- over the bars while they can be moved
-- The target's bar by its reaction to the player (1 hated to 8 exalted), muted
-- like the classic target frame's colors: the white text reads on them.
local HOSTILE_COLOR = { r = 0.8, g = 0.3, b = 0.22 }
local NEUTRAL_COLOR = { r = 0.9, g = 0.7, b = 0 }
local FRIENDLY_COLOR = { r = 0, g = 0.6, b = 0.1 }
local REACTION_COLORS = { HOSTILE_COLOR, HOSTILE_COLOR, HOSTILE_COLOR, NEUTRAL_COLOR,
    FRIENDLY_COLOR, FRIENDLY_COLOR, FRIENDLY_COLOR, FRIENDLY_COLOR }
local GREY = { r = 0.5, g = 0.5, b = 0.5 } -- dead, or tapped by someone else: no loot nor experience
-- Blizzard's dragon around the target's portrait, as its target frame draws it
-- on this client (Blizzard_UnitFrame/Camelot/TargetFrameUtils.lua): gold for
-- elites, gold and winged for bosses, silver and winged for rares, elite or
-- not. x, y: where the dragon's top right corner is from the portrait's, which
-- is 58 px wide there; scaled to ours.
local BLIZZARD_PORTRAIT_SIZE = 58
local BOSS_DRAGON = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged", x = 37, y = 15 }
local SILVER_DRAGON = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged", x = 34, y = 12 }
local DRAGONS = {
    elite = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold", x = 26, y = 20 },
    worldboss = BOSS_DRAGON,
    rare = SILVER_DRAGON,
    rareelite = SILVER_DRAGON,
}

-- A bar's opacity from its percentage, evaluated by the game.
local HIDE_WHEN_FULL = ns.createCurve({ { 0, 1 }, { 0.9999, 1 }, { 1, 0 } }) -- one point missing shows it
local SHOW_WHEN_FULL = ns.createCurve({ { 0, 0 }, { 0.9999, 0 }, { 1, 1 } })
local HIDE_WHEN_EMPTY = ns.createCurve({ { 0, 0 }, { 0.001, 1 }, { 1, 1 } }) -- rage, which empties out of combat

local bars = {}
ns.bars = bars

local frame, target, portrait, health, power, mana, highlight
local combo -- the combo points' row, on the target's bar
local powerColorOverrides = {} -- { source, color, manaOnly } of each proc up (Procs.lua), the latest last
local idle = false -- out of combat for the options' delay (ns.db.idleDelay)
local idleTimer
local unlocked = false
local targetHovered = false
local rowFollowers = {} -- frame -> its row, "TOP" or "BOTTOM": hidden at rest with it (bars.fadeWithRow)
local lowHealthShown -- the low health outline's opacity: a curve from the options' threshold

-- A black square one pixel larger than the frame on each side, under it: a thin
-- black border, and black wherever nothing covers the frame.
local function addBorder(region)
    local border = region:CreateTexture(nil, "BACKGROUND", nil, -8)
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0, 0, 0, 1)
    return border
end

-- Four edges of the given color along the outline frame's sides, inside it:
-- the frame reaches OUTLINE_GAP + OUTLINE_SIZE out of what it outlines.
local function addOutline(outline, color)
    local function addEdge(point1, point2, width, height)
        local edge = outline:CreateTexture(nil, "OVERLAY")
        edge:SetPoint(point1)
        edge:SetPoint(point2)
        if width then edge:SetWidth(width) else edge:SetHeight(height) end
        edge:SetColorTexture(color.r, color.g, color.b, 1)
    end
    addEdge("TOPLEFT", "TOPRIGHT", nil, OUTLINE_SIZE)
    addEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, OUTLINE_SIZE)
    addEdge("TOPLEFT", "BOTTOMLEFT", OUTLINE_SIZE, nil)
    addEdge("TOPRIGHT", "BOTTOMRIGHT", OUTLINE_SIZE, nil)
end

-- No outline: a thin drop shadow keeps the white text readable on light bars.
-- The game sees a new file only after a restart: until then, its own font, as
-- a text without font cannot be written.
local function setFont(text, size)
    if not text:SetFont(FONT, size) then
        text:SetFont(FALLBACK_FONT, size)
    end
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 1)
end

local function createText(parent, point, x)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetPoint(point, x, 0)
    return text
end

-- A flat bar with a border, darker at the bottom, and a text on each side.
-- Its size and font come from applyLayout.
local function createBar()
    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetStatusBarTexture(TEXTURE)
    addBorder(bar)

    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(BACKGROUND_COLOR.r, BACKGROUND_COLOR.g, BACKGROUND_COLOR.b, 1)

    local shade = bar:CreateTexture(nil, "ARTWORK", nil, 1) -- over the fill
    shade:SetAllPoints()
    shade:SetTexture(TEXTURE)
    shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, SHADE), CreateColor(0, 0, 0, 0))

    -- The texts are on their own frame, above the combo points.
    local texts = CreateFrame("Frame", nil, bar)
    texts:SetAllPoints()
    texts:SetFrameLevel(bar:GetFrameLevel() + TEXT_LEVEL)
    bar.leftText = createText(texts, "LEFT", TEXT_INSET)
    bar.rightText = createText(texts, "RIGHT", -TEXT_INSET)
    return bar
end

-- The target's portrait, a square left of its bar, with the same border. It
-- rises from the bar's bottom edge: it stays clear of the procs' icons below.
-- Its size comes from applyLayout, its look from updatePortrait.
local function createPortrait()
    local icon = CreateFrame("Frame", nil, target)
    icon:SetPoint("BOTTOMRIGHT", target, "BOTTOMLEFT", -ICON_GAP, 0)
    icon.border = addBorder(icon)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.dragon = icon:CreateTexture(nil, "OVERLAY") -- over the portrait, as Blizzard draws it
    icon.dragon:Hide()
    return icon
end

-- A bar from i - 1 to i given the number of combo points: empty below i
-- points, full from i. So the game lights it, even when the number is secret.
local function createComboSegment(parent, i, color)
    local segment = CreateFrame("StatusBar", nil, parent)
    segment:SetStatusBarTexture(TEXTURE)
    segment:SetStatusBarColor(color.r, color.g, color.b)
    segment:SetMinMaxValues(i - 1, i)
    return segment
end

-- The combo points: thin red segments along the bottom of the target's bar.
-- Each one is over a black segment one pixel larger on each side, its border,
-- given the same number: an unlit point draws nothing, not even its border.
-- Over each one, a gold segment from 4 to 5: full at 5 points only.
-- Their width comes from applyLayout.
local function createComboPoints()
    local row = CreateFrame("Frame", nil, target)
    row:SetPoint("BOTTOMLEFT", COMBO_INSET, COMBO_INSET)
    row:SetPoint("BOTTOMRIGHT", -COMBO_INSET, COMBO_INSET)
    row:SetHeight(COMBO_HEIGHT)
    for i = 1, MAX_COMBO_POINTS do
        local outline = createComboSegment(row, i, { r = 0, g = 0, b = 0 })
        local point = createComboSegment(outline, i, COMBO_COLOR)
        point:SetPoint("TOPLEFT", 1, -1)
        point:SetPoint("BOTTOMRIGHT", -1, 1)
        point.outline = outline
        point.full = createComboSegment(point, MAX_COMBO_POINTS, COMBO_FULL_COLOR)
        point.full:SetAllPoints()
        row[i] = point
    end
    return row
end

-- Like Edit Mode's frames: a blue veil over the frame, texts included, while
-- the bars can be moved.
local function createVeil(parent)
    local veil = CreateFrame("Frame", nil, parent)
    veil:SetAllPoints()
    veil:SetFrameLevel(parent:GetFrameLevel() + 2 * TEXT_LEVEL)
    local texture = veil:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints()
    texture:SetColorTexture(HIGHLIGHT_COLOR.r, HIGHLIGHT_COLOR.g, HIGHLIGHT_COLOR.b, HIGHLIGHT_COLOR.a)
    veil:Hide()
    return veil
end

-- The options' sizes and texts (ns.db), applied to every bar.
local function applyLayout()
    local db = ns.db
    frame:SetSize(db.width, db.barHeight * 2 + PADDING) -- the health bar and the one under it
    for _, bar in ipairs({ target, health, power, mana }) do
        bar:SetSize(db.width, db.barHeight)
        setFont(bar.leftText, db.fontSize)
        setFont(bar.rightText, db.fontSize)
        bar.leftText:SetShown(db.showPercent)
        bar.rightText:SetShown(db.showValue)
    end
    setFont(target.totalText, db.fontSize)
    lowHealthShown = ns.createLowCurve(db.lowHealth / 100)
    -- Wider than the others (the options' percentage): told apart at a glance.
    local targetWidth, targetHeight = db.width * db.targetWidth / 100, db.barHeight + TARGET_EXTRA_HEIGHT
    target:SetSize(targetWidth, targetHeight)
    setFont(target.levelText, db.fontSize + LEVEL_EXTRA_SIZE)
    setFont(target.nameText, db.fontSize)
    portrait:SetSize(targetHeight * PORTRAIT_SCALE, targetHeight * PORTRAIT_SCALE)
    local width = (targetWidth - 2 * COMBO_INSET - (MAX_COMBO_POINTS - 1) * COMBO_SPACING) / MAX_COMBO_POINTS
    for i = 1, MAX_COMBO_POINTS do -- the red point inside, its border around it
        combo[i].outline:SetSize(width + 2, COMBO_HEIGHT + 2)
        combo[i].outline:SetPoint("LEFT", (i - 1) * (width + COMBO_SPACING) - 1, 0)
    end
end

local function percentText(percent)
    return ("%.0f%%"):format(percent)
end

local function setHealthValues(bar, unit)
    local value = UnitHealth(unit)
    bar:SetMinMaxValues(0, UnitHealthMax(unit))
    bar:SetValue(value, SMOOTH)
    bar.leftText:SetText(percentText(UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)))
    bar.rightText:SetText(("%d"):format(value))
end

local function updateHealth()
    setHealthValues(health, "player")
    health.lowOutline:SetAlpha(UnitHealthPercent("player", false, lowHealthShown))
end

-- Hovered: the target's health out of its total, in place of its value while
-- it isn't full. Health is secret: the game shows one text or the other
-- through curves.
local function updateTargetTotal()
    local total = target.totalText
    total:SetShown(targetHovered)
    if not targetHovered then
        target.rightText:SetAlpha(1)
        return
    end
    total:SetText(("%d/%d"):format(UnitHealth("target"), UnitHealthMax("target")))
    total:SetAlpha(UnitHealthPercent("target", false, HIDE_WHEN_FULL))
    target.rightText:SetAlpha(UnitHealthPercent("target", false, SHOW_WHEN_FULL))
end

-- Its level, colored by how hard it is for the player as Blizzard's target
-- frame colors it (gold when it can't be attacked), "??" when too high, then
-- its name. The name can be secret: the text accepts it. ns.read: neither the
-- level nor the difficulty is secret, per the game's docs.
local function updateTargetName()
    local level = read(UnitEffectiveLevel, "target")
    local color = LEVEL_COLOR
    if read(UnitCanAttack, "player", "target") then
        local difficulty = C_PlayerInfo and read(C_PlayerInfo.GetContentDifficultyCreatureForPlayer, "target")
        color = difficulty and read(GetDifficultyColor, difficulty) or LEVEL_COLOR
    end
    target.levelText:SetText(level and level > 0 and tostring(level) or "??")
    target.levelText:SetTextColor(color.r, color.g, color.b)
    local name = UnitName("target")
    target.nameText:SetText(name)
end

-- The target's dragon, if any: a dungeon's boss is classified as an elite, the
-- game tells it apart (as Blizzard's target frame does).
local function targetDragon()
    if read(UnitIsBossMob, "target") then return BOSS_DRAGON end
    return DRAGONS[read(UnitClassification, "target")]
end

-- An elite, a boss or a rare: round, with Blizzard's dragon over it, which
-- is drawn around a round portrait. The others: square, cropped closer to their face.
-- ns.read: neither the classification nor being a boss is secret, per the game's docs.
local function updatePortrait()
    local dragon = targetDragon()
    local atlas = dragon and read(C_Texture.GetAtlasInfo, dragon.atlas)
    SetPortraitTexture(portrait.texture, "target", not atlas) -- round in the dragon
    local crop = atlas and 0 or PORTRAIT_CROP
    portrait.texture:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
    portrait.border:SetShown(not atlas)
    portrait.dragon:SetShown(atlas ~= nil)
    if not atlas then return end
    local scale = portrait:GetHeight() / BLIZZARD_PORTRAIT_SIZE
    portrait.dragon:SetAtlas(dragon.atlas)
    portrait.dragon:SetSize(atlas.width * scale, atlas.height * scale)
    portrait.dragon:SetPoint("TOPRIGHT", portrait, "TOPRIGHT", dragon.x * scale, dragon.y * scale)
end

-- Whether the target is dead or tapped can change with its health: both are
-- checked again on each update. ns.read: neither is secret, per the game's docs.
local function updateTarget()
    if not UnitExists("target") then
        target:Hide()
        return
    end
    target:Show()
    setHealthValues(target, "target")
    updateTargetName()
    updateTargetTotal()
    updatePortrait()
    local color = (read(UnitIsDead, "target") or read(UnitIsTapDenied, "target")) and GREY
        or REACTION_COLORS[read(UnitReaction, "target", "player")]
        or NEUTRAL_COLOR
    target:SetStatusBarColor(color.r, color.g, color.b)
end

local function setPowerValues(bar, powerType, showPercent)
    local value = UnitPower("player", powerType)
    bar:SetMinMaxValues(0, UnitPowerMax("player", powerType))
    bar:SetValue(value, SMOOTH)
    if showPercent then
        bar.leftText:SetText(percentText(UnitPowerPercent("player", powerType, false, CurveConstants.ScaleTo100)))
    else
        bar.leftText:SetText("")
    end
    bar.rightText:SetText(("%d"):format(value))
end

-- Combo points are on the target in WoW Forever, as in Blizzard's own bar.
local function updateComboPoints()
    local points = GetComboPoints("player", "target")
    for i = 1, MAX_COMBO_POINTS do
        combo[i]:SetValue(points)
        combo[i].outline:SetValue(points)
        combo[i].full:SetValue(points)
    end
end

local function updatePower()
    local powerType, powerToken = UnitPowerType("player")
    setPowerValues(power, powerType, powerToken == "MANA") -- like Blizzard's: a percentage for mana only
    if mana:IsShown() then setPowerValues(mana, Enum.PowerType.Mana, true) end
    if powerToken == "ENERGY" then updateComboPoints() end
end

-- Each bar takes the latest proc's color: the power bar any proc's, but a
-- mana-only one's only while it shows mana; in cat and bear forms, the mana
-- bar the mana-only ones'.
local function updatePowerColor()
    local powerType, powerToken, altR, altG, altB = UnitPowerType("player")
    local isMana = powerToken == "MANA"
    local powerOverride, manaOverride
    for _, override in ipairs(powerColorOverrides) do
        if isMana or not override.manaOnly then powerOverride = override.color end
        if override.manaOnly then manaOverride = override.color end
    end
    local color = powerOverride
        or (isMana and MANA_COLOR)
        or (powerToken == "ENERGY" and ENERGY_COLOR)
        or PowerBarColor[powerToken]
        or (altR and { r = altR, g = altG, b = altB })
        or PowerBarColor[powerType]
    power:SetStatusBarColor(color.r, color.g, color.b)
    color = manaOverride or MANA_COLOR
    mana:SetStatusBarColor(color.r, color.g, color.b)
end

-- The extra bars depend on the form. In cat and bear forms, the mana bar takes
-- the power bar's row, under Innervate's button, which can't move in combat:
-- the power bar goes below it. Each bar is cleared before being anchored: never
-- a loop between them.
local function updateLayout()
    local _, powerToken = UnitPowerType("player")
    local showMana = ns.isDruid and powerToken ~= "MANA"
    local second, third = power, mana
    if showMana then second, third = mana, power end
    second:ClearAllPoints()
    second:SetPoint("TOP", health, "BOTTOM", 0, -PADDING)
    third:ClearAllPoints()
    third:SetPoint("TOP", second, "BOTTOM", 0, -PADDING)
    mana:SetShown(showMana)
    combo:SetShown(powerToken == "ENERGY")
end

-- When idle, each bar hides while at rest: full, or empty for rage. Values are
-- secret, so the game turns each one into its bar's opacity through a curve:
-- they cannot be combined to hide the bars all together. All bars stay shown
-- while being placed or while a feature shows something on them (a proc's
-- color), and always when the options turn the hiding off. What shows on a
-- row hides with it (bars.fadeWithRow).
local function allShown()
    return not idle or not ns.db.hideWhenIdle or unlocked or #powerColorOverrides > 0
end

local function updateVisibility()
    if bars.onVisibilityChanged then bars.onVisibilityChanged() end -- SpellButtons.lua
    local healthAlpha, powerAlpha, manaAlpha = 1, 1, 1
    if not allShown() then
        local powerType, powerToken = UnitPowerType("player")
        healthAlpha = UnitHealthPercent("player", false, HIDE_WHEN_FULL)
        powerAlpha = UnitPowerPercent("player", powerType, false,
            powerToken == "RAGE" and HIDE_WHEN_EMPTY or HIDE_WHEN_FULL)
        manaAlpha = UnitPowerPercent("player", Enum.PowerType.Mana, false, HIDE_WHEN_FULL)
    end
    health:SetAlpha(healthAlpha)
    power:SetAlpha(powerAlpha)
    mana:SetAlpha(manaAlpha)
    local secondAlpha = mana:IsShown() and manaAlpha or powerAlpha -- the row under the health bar
    for follower, side in pairs(rowFollowers) do
        follower:SetAlpha(side == "TOP" and healthAlpha or secondAlpha)
    end
end

local function stopIdleTimer()
    if idleTimer then idleTimer:Cancel() end
    idle = false
end

local function startIdleTimer()
    stopIdleTimer()
    idleTimer = C_Timer.NewTimer(ns.db.idleDelay, function()
        idle = true
        if ns.diag then ns.print(("%d s out of combat: each bar hides when at rest"):format(ns.db.idleDelay)) end
        updateVisibility()
    end)
end

local function onEvent(_, event, unit)
    -- The target's: UNIT_HEALTH, UNIT_MAXHEALTH, UNIT_FACTION, UNIT_PORTRAIT_UPDATE,
    -- UNIT_CLASSIFICATION_CHANGED, UNIT_NAME_UPDATE, UNIT_LEVEL; the player's
    -- level too, for the target's difficulty.
    if unit == "target" or event == "UNIT_LEVEL" then
        updateTarget()
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        updateHealth()
    elseif event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
        updatePower() -- all powers, combo points included
    elseif event == "PLAYER_TARGET_CHANGED" then
        updateTarget()
        updateComboPoints()
    elseif event == "COMBO_TARGET_CHANGED" then
        updateComboPoints()
    elseif event == "PLAYER_REGEN_DISABLED" then -- entering combat
        stopIdleTimer()
    elseif event == "PLAYER_REGEN_ENABLED" then -- leaving combat
        startIdleTimer()
    else -- PLAYER_ENTERING_WORLD, UNIT_DISPLAYPOWER (shapeshift: mana, energy, rage)
        updateLayout()
        updateTarget()
        updateHealth()
        updatePower()
        updatePowerColor()
    end
    updateVisibility()
end

---------------------------------------------------------------------------
-- Used by Core.lua and the other features
---------------------------------------------------------------------------

-- bars.frame: the frame holding the health bar and the one under it (power, or
-- mana in cat and bear forms), which moves when unlocked, dragged from these
-- bars or the target's (the target's bar above it and the third bar below it
-- follow).
-- bars.target: the target's bar, hidden without a target.
-- bars.addBorder(frame): the bars' thin black border, for what is shown next to them.
-- bars.setFont(fontString, size): the bars' font, with its shadow.
-- bars.addOutline(frame, color): a colored outline along the frame's sides,
-- which reaches bars.OUTLINE_WIDTH out of the bar it outlines.
-- bars.allShown(): whether every bar shows, whatever its value: not hidden at
-- rest. Always true in combat.
-- bars.isUnlocked(): whether the bars can be dragged.
-- bars.onVisibilityChanged: called when either of them may have changed.
-- bars.fadeWithRow(frame, side): the frame, shown on a row of bars.frame
-- ("TOP": health; "BOTTOM": the row under it), hides at rest with it. Not
-- secure: in combat too.
bars.addBorder = addBorder
bars.setFont = setFont
bars.addOutline = addOutline
bars.OUTLINE_WIDTH = OUTLINE_GAP + OUTLINE_SIZE
bars.allShown = allShown
function bars.isUnlocked() return unlocked end
function bars.fadeWithRow(follower, side) rowFollowers[follower] = side end -- shown at login

function bars.place()
    local position = ns.db.position
    frame:ClearAllPoints()
    frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
end

-- /inst unlock and Edit Mode: the bars can be dragged, from the target's bar
-- too, highlighted, and stay shown. Locked, the target's bar lets the clicks
-- through again, but still knows when it is hovered.
function bars.setUnlocked(value)
    unlocked = value
    frame:EnableMouse(value)
    target:SetMouseClickEnabled(value)
    highlight:SetShown(value)
    target.highlight:SetShown(value)
    updateVisibility()
end

-- The options changed: new sizes, texts, threshold or hiding. A new delay counts from the
-- next fight, or from closing the options (bars.wake).
function bars.applySettings()
    applyLayout()
    updateHealth() -- the low health threshold
    updateTarget() -- the dragon's scale
    updateVisibility()
end

-- Shows the bars again for the options' delay out of combat, as after a fight.
function bars.wake()
    if not InCombatLockdown() then startIdleTimer() end
    updateVisibility()
end

-- A color for the power bar instead of its power type's one, from a source (a
-- proc); nil takes the source's color away. manaOnly: for the bar showing mana
-- only, never energy nor rage (the power bar, or the mana bar in cat and bear
-- forms). With several sources, the latest one's color shows; without any, the
-- power type's. While one is set, the bars stay shown.
function bars.setPowerColorOverride(source, color, manaOnly)
    for i, override in ipairs(powerColorOverrides) do
        if override.source == source then
            table.remove(powerColorOverrides, i)
            break
        end
    end
    if color then table.insert(powerColorOverrides, { source = source, color = color, manaOnly = manaOnly }) end
    updatePowerColor()
    updateVisibility()
end

-- /inst diag: whether the game hides each power from addons.
function bars.diagnose()
    local parts = {}
    for _, name in ipairs({ "Mana", "Energy", "Rage", "ComboPoints" }) do
        parts[#parts + 1] = ("%s %s"):format(name, tostring(read(C_Secrets.GetPowerTypeSecrecy, Enum.PowerType[name])))
    end
    ns.print("power secrecy (0 never, 1 always, 2 depending on the situation): " .. table.concat(parts, ", "))
    local points = GetComboPoints("player", "target")
    ns.print("combo points on the target: " .. (isSecret(points) and "secret" or tostring(points)))
    local dragon = targetDragon()
    local atlas = dragon and read(C_Texture.GetAtlasInfo, dragon.atlas)
    ns.print(("target: %s, boss: %s, dragon: %s"):format(tostring(read(UnitClassification, "target")),
        tostring(read(UnitIsBossMob, "target")), not dragon and "none"
        or atlas and ("%s %gx%g"):format(dragon.atlas, atlas.width, atlas.height)
        or "MISSING from the game (" .. dragon.atlas .. ")"))

    -- What keeps all bars shown: each part must be "yes" for a bar at rest to hide.
    local function yesNo(value) return value and "yes" or "no" end
    ns.print(("hiding: on: %s, %d s out of combat: %s, locked: %s, no proc: %s"):format(
        yesNo(ns.db.hideWhenIdle), ns.db.idleDelay, yesNo(idle), yesNo(not unlocked), yesNo(#powerColorOverrides == 0)))
end

function bars.init()
    frame = CreateFrame("Frame", "InstinctResourceBars", UIParent)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    -- Dragged from the health bar, the one under it or the target's bar.
    local function startMoving()
        if not InCombatLockdown() then frame:StartMoving() end -- the spell buttons hang on the bars
    end
    local function stopMoving()
        frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint()
        ns.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
    end
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", startMoving)
    frame:SetScript("OnDragStop", stopMoving)
    bars.frame = frame

    target = createBar()
    target:Hide()
    target.totalText = createText(target.rightText:GetParent(), "RIGHT", -TEXT_INSET)
    target.totalText:Hide()
    -- Just above it, on the portrait's side, in line with its percentage: its
    -- level, bigger, then its name, cut short in line with its value.
    local texts = target.leftText:GetParent()
    target.levelText = texts:CreateFontString(nil, "OVERLAY")
    target.levelText:SetPoint("BOTTOMLEFT", target, "TOPLEFT", TEXT_INSET, NAME_GAP)
    target.nameText = texts:CreateFontString(nil, "OVERLAY")
    target.nameText:SetPoint("BOTTOMLEFT", target.levelText, "BOTTOMRIGHT", LEVEL_SPACING, 0)
    target.nameText:SetPoint("BOTTOMRIGHT", target, "TOPRIGHT", -TEXT_INSET, NAME_GAP)
    target.nameText:SetJustifyH("LEFT")
    target.nameText:SetWordWrap(false) -- one line, cut short
    target:SetMouseMotionEnabled(true) -- hovered, without catching the clicks, but when unlocked
    target:RegisterForDrag("LeftButton")
    target:SetScript("OnDragStart", startMoving)
    target:SetScript("OnDragStop", stopMoving)
    target:SetScript("OnEnter", function()
        targetHovered = true
        updateTarget()
    end)
    target:SetScript("OnLeave", function()
        targetHovered = false
        updateTarget()
    end)
    portrait = createPortrait()
    bars.target = target

    health = createBar()
    health:SetPoint("TOP")
    local out = OUTLINE_GAP + OUTLINE_SIZE
    health.lowOutline = CreateFrame("Frame", nil, health) -- low health
    health.lowOutline:SetPoint("TOPLEFT", -out, out)
    health.lowOutline:SetPoint("BOTTOMRIGHT", out, -out)
    addOutline(health.lowOutline, LOW_HEALTH_COLOR)
    target:SetPoint("BOTTOM", health, "TOP", 0, TARGET_GAP)
    -- Blizzard's display's green
    health:SetStatusBarColor((PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR or CreateColor(0, 0.8, 0)):GetRGB())

    power = createBar() -- placed by updateLayout, like the mana bar

    mana = createBar() -- colored by updatePowerColor
    mana:Hide()

    combo = createComboPoints()
    combo:Hide()

    highlight = createVeil(frame)
    target.highlight = createVeil(target)

    applyLayout()
    bars.place()
    frame:SetScript("OnEvent", onEvent)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("COMBO_TARGET_CHANGED") -- points moved to a new target: same count, no power event
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterUnitEvent("UNIT_HEALTH", "player", "target")
    frame:RegisterUnitEvent("UNIT_MAXHEALTH", "player", "target")
    frame:RegisterUnitEvent("UNIT_FACTION", "target") -- its reaction or tapped state changed
    frame:RegisterUnitEvent("UNIT_PORTRAIT_UPDATE", "target") -- its look changed
    frame:RegisterUnitEvent("UNIT_CLASSIFICATION_CHANGED", "target") -- became elite or rare, or no longer
    frame:RegisterUnitEvent("UNIT_NAME_UPDATE", "target")
    frame:RegisterUnitEvent("UNIT_LEVEL", "player", "target") -- the target's difficulty
    for _, event in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
        frame:RegisterUnitEvent(event, "player")
    end
    if not InCombatLockdown() then startIdleTimer() end -- logged in or reloaded out of combat

    -- Blizzard's Edit Mode moves the bars too.
    EventRegistry:RegisterCallback("EditMode.Enter", function() bars.setUnlocked(true) end, bars)
    EventRegistry:RegisterCallback("EditMode.Exit", function() bars.setUnlocked(false) end, bars)
end
