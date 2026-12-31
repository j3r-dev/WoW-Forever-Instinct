-- Health and power bars under the character, in place of Blizzard's personal
-- resource display: flat bars with a thin black border, the percentage on the
-- left, the value on the right, in Liberation Sans Bold (Fonts/) with a thin
-- shadow.
-- In the upper part of the screen by default, with room above for all the lines
-- of its auras (TargetAuras.lua), while there is a target: its health, colored
-- by its reaction, on a wider bar (the options' width), with its level, colored
-- by difficulty, and its name just above it on the left, and its portrait on
-- the left to tell what it is, in Blizzard's dragon for an elite, a boss or a
-- rare, with its raid target marker (skull, cross...) left of it. Under the
-- mouse, while it isn't full, its value gives way to its health out of its
-- total ("1500/3000"). Right of it, under it or above it (on the other side
-- from its auras): its target's portrait and health, the name inside, which a
-- click targets. A right click on the target's bar opens the game's menu for
-- it.
-- Under 30% health (the options' threshold), a red outline lines the health
-- bar.
-- In cat and bear forms (druids), a mana bar too: under the health bar, where
-- a click casts Innervate by default (BarClicks.lua), and the form's power
-- (energy, rage) below it. While the power is energy (cat form), the combo
-- points on the target are thin segments along the bottom of its bar, only
-- those it has: red, all gold at 5, when a finishing move is due.
-- Out of combat for a while (20 seconds by default), each bar hides while it is
-- at rest, unless the options turn that off. The target's bar stays.
-- Their size, texts and opacity come from the options (Options.lua);
-- Blizzard's Edit Mode unlocks them to be moved: the player's bars and the
-- target's each on their own.
-- Other features add their own information on them (see ns.bars below).
--
-- UnitHealth is always secret for addons on this client, and so are powers,
-- even out of combat (seen in game), and combo points can be too: values go
-- straight to the widgets, to string.format and to curves, which accept
-- secrets. This file never compares nor computes with them.
local ADDON_NAME, ns = ...
local L = ns.L
local isSecret, read = ns.isSecret, ns.read

local PADDING = 8 -- between two bars: their colored outlines (3 px out of each) stay apart
local TARGET_EXTRA_HEIGHT = 6 -- the target's bar is a little higher than the others
local NAME_GAP = 5 -- between the target's bar and its level and name, above it
local LEVEL_EXTRA_SIZE = 4 -- the target's level is bigger than the texts: read at a glance
local LEVEL_SPACING = 4 -- between the target's level and its name
local TEXT_INSET = 6 -- from a bar's sides to its texts; the target's name too, in line with its percentage
local THREAT_WIDTH = 5
local THREAT_COLOR = { r = 1, g = 0.9, b = 0.1 } -- yellow: about to attack the player
local ATTACKED_COLOR = { r = 1, g = 0, b = 0 }
local LEVEL_COLOR = { r = 1, g = 0.82, b = 0 } -- a level that can't be attacked, gold as Blizzard's
local TARGET_OF_TARGET_ARROW = "»" -- before the target's target: whose target it is
local TARGET_OF_TARGET_SCALE = 1.5 -- the target's target's portrait, in heights of the target's bar
local TARGET_OF_TARGET_BAR_SCALE = 0.5 -- its health bar's width, in widths of the player's bars
local TARGET_OF_TARGET_ARROW_WIDTH = 14 -- about, with the gap after it: where a click targets it starts
local TARGET_OF_TARGET_INTERVAL = 0.2 -- seconds: the game has no health event for the target's target
local AURAS_TIME_LEFT_ROOM = 15 / 24 -- under the auras' first line, in heights of the target's bar (TargetAuras.lua)
local MARKER_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcons" -- the raid target markers, 4 x 4 cells
local MARKER_GAP = 4 -- between a raid target marker and what it is next to
local ICON_GAP = 8 -- between a bar and an icon left of it, like a proc's (Procs.lua)
local ICON_CROP = 0.08 -- of each edge of a game's icon: its own border
local PORTRAIT_CROP = 0.1 -- of each edge of the target's portrait: closer to its face
local PORTRAIT_SCALE = 2 -- the target's portrait is twice as high as its bar: easier to read
local TEXTURE = "Interface\\Buttons\\WHITE8X8" -- flat: the bar's color only
local BLACK = { r = 0, g = 0, b = 0 }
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
local BLINK_ALPHA = 0.3 -- an icon that blinks goes down to this opacity
local BLINK_DURATION = 0.5 -- seconds, each way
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

local frame, target, portrait, targetOfTarget, health, power, mana, highlight
local targetButtons -- the secure buttons on the target's bar and its target; created out of combat
local combo -- the combo points' row, on the target's bar
local powerColorOverrides = {} -- { source, color, manaOnly } of each proc up (Procs.lua), the latest last
local idle = false -- out of combat for the options' delay (ns.db.idleDelay)
local idleTimer
local wasAllShown -- as updateVisibility last ran
local unlocked = false
local unlockedCallbacks = {} -- called when that changes (bars.onUnlockedChanged)
local settingsCallbacks = {} -- called with the bars' new sizes (bars.onSettingsApplied)
local targetHovered = false
local rowFollowers = {} -- frame -> its row, "TOP" or "BOTTOM": hidden at rest with it (bars.fadeWithRow)
local lowHealthShown -- the low health outline's opacity: a curve from the options' threshold

-- A thin border around the frame, outside it: four edges, 1 px. Not a square
-- behind the frame, which would show through once the options make it
-- transparent. Black, under the frame's textures, unless told otherwise.
local function addBorder(region, color, subLevel)
    color = color or BLACK
    local edges = {}
    local function addEdge(topLeft, x1, y1, bottomRight, x2, y2)
        local edge = region:CreateTexture(nil, "BACKGROUND", nil, subLevel or -8)
        edge:SetPoint("TOPLEFT", region, topLeft, x1, y1)
        edge:SetPoint("BOTTOMRIGHT", region, bottomRight, x2, y2)
        edge:SetColorTexture(color.r, color.g, color.b, 1)
        edges[#edges + 1] = edge
    end
    addEdge("TOPLEFT", -1, 1, "TOPRIGHT", 1, 0) -- with the corners
    addEdge("BOTTOMLEFT", -1, 0, "BOTTOMRIGHT", 1, -1)
    addEdge("TOPLEFT", -1, 0, "BOTTOMLEFT", 0, 0)
    addEdge("TOPRIGHT", 0, 0, "BOTTOMRIGHT", 1, 0)
    return edges
end

-- Without the game's own border of an icon, cut off.
local function cropIcon(icon)
    icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
end

-- A game's icon filling the frame, in a thin black border instead of its own.
-- Returns its texture, to be given its picture.
local function addIcon(region)
    addBorder(region)
    local icon = region:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    cropIcon(icon)
    return icon
end

-- Makes the picture (a frame of an aura container's icon) blink while its aura
-- is up: the game plays it.
local function addBlink(auraButton, picture)
    local blink = picture:CreateAnimationGroup()
    blink:SetLooping("BOUNCE")
    local fade = blink:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(BLINK_ALPHA)
    fade:SetDuration(BLINK_DURATION)
    auraButton:AddAuraShownAnimation(blink)
end

-- Four edges of the given color along the outline frame's sides, inside it:
-- the frame reaches OUTLINE_GAP + OUTLINE_SIZE out of what it outlines.
local function addOutline(outline, color)
    local edges = {}
    local function addEdge(point1, point2, width, height)
        local edge = outline:CreateTexture(nil, "OVERLAY")
        edge:SetPoint(point1)
        edge:SetPoint(point2)
        if width then edge:SetWidth(width) else edge:SetHeight(height) end
        edge:SetColorTexture(color.r, color.g, color.b, 1)
        edges[#edges + 1] = edge
    end
    addEdge("TOPLEFT", "TOPRIGHT", nil, OUTLINE_SIZE)
    addEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, OUTLINE_SIZE)
    addEdge("TOPLEFT", "BOTTOMLEFT", OUTLINE_SIZE, nil)
    addEdge("TOPRIGHT", "BOTTOMRIGHT", OUTLINE_SIZE, nil)
    return edges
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

-- A flat bar with a border, darker at the bottom, and a frame for its texts. Its
-- size comes from applyLayout.
local function createFlatBar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture(TEXTURE)
    addBorder(bar)

    -- From the end of the fill, not under it: it would show through a
    -- transparent bar.
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT")
    background:SetPoint("BOTTOMRIGHT")
    background:SetColorTexture(BACKGROUND_COLOR.r, BACKGROUND_COLOR.g, BACKGROUND_COLOR.b, 1)
    bar.background = background

    local shade = bar:CreateTexture(nil, "ARTWORK", nil, 1) -- over the fill
    shade:SetAllPoints()
    shade:SetTexture(TEXTURE)
    shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, SHADE), CreateColor(0, 0, 0, 0))

    -- The texts are on their own frame, above the combo points.
    bar.texts = CreateFrame("Frame", nil, bar)
    bar.texts:SetAllPoints()
    bar.texts:SetFrameLevel(bar:GetFrameLevel() + TEXT_LEVEL)
    return bar
end

-- The threat on an enemy, on the left edge of its bar: nothing, yellow, or red over it.
local function createThreat(bar)
    local threat = CreateFrame("StatusBar", nil, bar) -- all yellow from 1: updateThreat
    threat:SetPoint("TOPLEFT")
    threat:SetPoint("BOTTOMLEFT")
    threat:SetWidth(THREAT_WIDTH)
    threat:SetStatusBarTexture(TEXTURE)
    threat:SetStatusBarColor(THREAT_COLOR.r, THREAT_COLOR.g, THREAT_COLOR.b)
    threat:SetMinMaxValues(0, 1)
    threat.attacked = threat:CreateTexture(nil, "OVERLAY")
    threat.attacked:SetAllPoints()
    threat.attacked:SetColorTexture(ATTACKED_COLOR.r, ATTACKED_COLOR.g, ATTACKED_COLOR.b, 1)
    return threat
end

-- One of the player's bars or the target's: a text on each side, their font from
-- applyLayout. It is in a frame of its own, which takes the options' opacity
-- (updateOpacity).
local function createBar()
    local bar = createFlatBar(CreateFrame("Frame", nil, frame))
    bar.leftText = createText(bar.texts, "LEFT", TEXT_INSET)
    bar.rightText = createText(bar.texts, "RIGHT", -TEXT_INSET)
    return bar
end

-- A unit's raid target marker (skull, cross...), filled by updateMarker.
local function createMarker(parent)
    local marker = parent:CreateTexture(nil, "OVERLAY")
    marker:SetTexture(MARKER_TEXTURE)
    marker:Hide()
    return marker
end

-- The target's portrait, a square left of its bar, with the same border. It
-- rises from the bar's bottom edge: it stays clear of the procs' icons below.
-- Its raid target marker is left of it.
-- Its size comes from applyLayout, its look from updatePortrait.
local function createPortrait()
    local icon = CreateFrame("Frame", nil, target)
    icon:SetPoint("BOTTOMRIGHT", target, "BOTTOMLEFT", -ICON_GAP, 0)
    icon.border = addBorder(icon)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.dragon = icon:CreateTexture(nil, "OVERLAY") -- over the portrait, as Blizzard draws it
    icon.dragon:Hide()
    icon.marker = createMarker(icon) -- placed by updatePortrait
    return icon
end

-- The target's target: an arrow, its portrait (square), its health bar with its
-- name inside, and its raid target marker. Its place and size come from
-- applyLayout; a text needs its font before its text.
local function createTargetOfTarget()
    local tot = CreateFrame("Frame", nil, target)
    tot:SetWidth(1) -- its parts reach out of it
    tot.arrow = tot:CreateFontString(nil, "OVERLAY")
    tot.arrow:SetPoint("LEFT")
    setFont(tot.arrow, ns.db.fontSize)
    tot.arrow:SetText(TARGET_OF_TARGET_ARROW)
    tot.portrait = CreateFrame("Frame", nil, tot)
    tot.portrait:SetPoint("LEFT", tot.arrow, "RIGHT", LEVEL_SPACING, 0)
    addBorder(tot.portrait)
    tot.portrait.texture = tot.portrait:CreateTexture(nil, "ARTWORK")
    tot.portrait.texture:SetAllPoints()
    tot.portrait.texture:SetTexCoord(PORTRAIT_CROP, 1 - PORTRAIT_CROP, PORTRAIT_CROP, 1 - PORTRAIT_CROP)
    tot.portrait.light = tot.portrait:CreateTexture(nil, "OVERLAY") -- under the mouse: a click targets it
    tot.portrait.light:SetAllPoints()
    tot.portrait.light:SetColorTexture(1, 1, 1, 0.25)
    tot.portrait.light:Hide()
    tot.bar = createFlatBar(tot)
    tot.bar:SetPoint("LEFT", tot.portrait, "RIGHT", LEVEL_SPACING, 0)
    tot.nameText = createText(tot.bar.texts, "LEFT", TEXT_INSET)
    tot.nameText:SetPoint("RIGHT", -TEXT_INSET, 0)
    tot.nameText:SetJustifyH("LEFT")
    tot.nameText:SetWordWrap(false) -- one line, cut short
    tot.marker = createMarker(tot)
    tot.marker:SetPoint("LEFT", tot.bar, "RIGHT", MARKER_GAP, 0)
    tot:Hide()
    return tot
end

-- A right click on the target (its bar, portrait, level and name) opens the
-- game's menu for it, as on Blizzard's target frame. The other clicks go
-- through it, to the world. It takes the mouse from the bar: it tells when the
-- target is hovered.
local function createTargetMenuButton(place)
    local button = CreateFrame("Button", "InstinctTargetMenu", UIParent, "SecureUnitButtonTemplate")
    button:SetPoint("BOTTOMRIGHT", place, "BOTTOMRIGHT")
    button:SetFrameLevel(target:GetFrameLevel() + 1)
    button:RegisterForClicks("RightButtonUp")
    button:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5")
    button:SetAttribute("*type2", "togglemenu") -- with a modifier key too
    button:SetAttribute("unit", "target")
    button:SetScript("OnEnter", target:GetScript("OnEnter"))
    button:SetScript("OnLeave", target:GetScript("OnLeave"))
    return button
end

-- A click on the target's target targets it. Under the mouse, its portrait
-- lights up. Right clicks go through it, to the camera.
local function createTargetOfTargetButton()
    local button = CreateFrame("Button", "InstinctTargetOfTarget", UIParent, "SecureActionButtonTemplate")
    button:SetFrameLevel(targetOfTarget.portrait:GetFrameLevel() + 1)
    -- On the press or on the release, as the game's "Cast on key down" says:
    -- both are needed (BarClicks.lua).
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetPassThroughButtons("RightButton")
    button:SetAttribute("type", "target")
    button:SetAttribute("unit", "targettarget")
    local light = targetOfTarget.portrait.light
    button:SetScript("OnEnter", function() light:Show() end)
    button:SetScript("OnLeave", function() light:Hide() end)
    return button
end

-- A frame at its saved place (ns.db.position, ns.db.targetPlace...).
local function moveTo(moved, position)
    moved:ClearAllPoints()
    moved:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
end

-- The target's bar, or what keeps its place: where it was dragged, or centered, the
-- highest line of its auras at the top of the screen, whatever the bar's height.
local function placeTarget(moved)
    local top = -target:GetHeight() * ns.targetAuras.GRID_HEIGHT
    moveTo(moved, ns.db.targetPlace or { point = "BOTTOM", relativePoint = "TOP", x = 0, y = top })
end

-- The target's target, or its button, right of the target's bar (or of what
-- keeps its place), on the other side from the auras' lines: above it, or under
-- it, clear of the time left under their first line, when they go up.
local function placeTargetOfTarget(moved, bar)
    moved:ClearAllPoints()
    if ns.db.aurasUp then
        moved:SetPoint("TOPLEFT", bar, "BOTTOMRIGHT", ICON_GAP, -bar:GetHeight() * AURAS_TIME_LEFT_ROOM)
    else
        moved:SetPoint("BOTTOMLEFT", bar, "TOPRIGHT", ICON_GAP, NAME_GAP)
    end
end

-- On: the game itself shows the button while its unit exists (its unit watch),
-- in combat too. Off: hidden.
local function setOn(button, on)
    if on then
        RegisterUnitWatch(button)
    else
        UnregisterUnitWatch(button)
        button:Hide()
    end
end

-- The secure buttons over the target's bar and its target, as the game forbids
-- addons to target and to open its menus. In combat, it also forbids showing or
-- hiding the parents of a secure button and what it is anchored to: they hang on
-- a frame of their own, in the target's bar's place, not on the bar. Out of
-- combat only: created, placed, sized, and on, but for the menu while the bars
-- are unlocked, to be dragged, and for the target's target when the options turn
-- it off. Done again when combat ends.
local function setUpTargetButtons()
    if InCombatLockdown() then return end
    if not targetButtons then
        local place = CreateFrame("Frame", nil, UIParent)
        place:SetClampedToScreen(true) -- as the target's bar
        targetButtons = { place = place, menu = createTargetMenuButton(place),
                          targetOfTarget = createTargetOfTargetButton() }
    end
    local width, height = target:GetSize()
    targetButtons.place:SetSize(width, height)
    placeTarget(targetButtons.place)
    -- From the portrait to the bar's right, as high as the portrait: with the name.
    targetButtons.menu:SetSize(portrait:GetHeight() + ICON_GAP + width, portrait:GetHeight())
    setOn(targetButtons.menu, not unlocked)
    -- From its arrow to the end of its health bar.
    local size = targetOfTarget.portrait:GetHeight()
    targetButtons.targetOfTarget:SetSize(
        TARGET_OF_TARGET_ARROW_WIDTH + size + LEVEL_SPACING + targetOfTarget.bar:GetWidth(), size)
    placeTargetOfTarget(targetButtons.targetOfTarget, targetButtons.place)
    setOn(targetButtons.targetOfTarget, ns.db.showTargetOfTarget)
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

-- Dragged with the left button while unlocked, from its handle (default:
-- itself), its place saved in ns.db[key]. Out of combat only, for all: the spell
-- buttons hang on the player's bars. With a handle of its own, it is a block of
-- cells (GroupFrames.lua), whose size follows the group: the place of its top left
-- corner is saved, for its first cell to stay there.
local function makeMovable(moved, key, handle)
    handle = handle or moved
    moved:SetClampedToScreen(true)
    moved:SetMovable(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if not InCombatLockdown() then moved:StartMoving() end
    end)
    handle:SetScript("OnDragStop", function()
        moved:StopMovingOrSizing()
        local point, _, relativePoint, x, y = moved:GetPoint()
        if handle ~= moved then
            point, relativePoint, x, y = "TOPLEFT", "BOTTOMLEFT", moved:GetLeft(), moved:GetTop()
        end
        ns.db[key] = { point = point, relativePoint = relativePoint, x = x, y = y }
        setUpTargetButtons() -- they follow the target's bar
    end)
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
    placeTarget(target)
    setFont(target.levelText, db.fontSize + LEVEL_EXTRA_SIZE)
    setFont(target.nameText, db.fontSize)
    -- The target's target: a bar as high as the player's, beside its portrait's middle.
    local totSize = targetHeight * TARGET_OF_TARGET_SCALE
    placeTargetOfTarget(targetOfTarget, target)
    targetOfTarget:SetHeight(totSize)
    targetOfTarget.portrait:SetSize(totSize, totSize)
    targetOfTarget.bar:SetSize(db.width * TARGET_OF_TARGET_BAR_SCALE, db.barHeight)
    targetOfTarget.marker:SetSize(targetHeight, targetHeight)
    setFont(targetOfTarget.arrow, db.fontSize + LEVEL_EXTRA_SIZE)
    setFont(targetOfTarget.nameText, db.fontSize)
    portrait:SetSize(targetHeight * PORTRAIT_SCALE, targetHeight * PORTRAIT_SCALE)
    portrait.marker:SetSize(targetHeight, targetHeight)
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
    local shown = targetHovered and UnitExists("target")
    total:SetShown(shown)
    if not shown then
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

-- The unit's raid target marker, if any. Its index is always secret for addons,
-- but the game lets them test whether there is one, and the texture accepts it.
local function updateMarker(marker, unit)
    local index = GetRaidTargetIndex(unit)
    if index then
        marker:SetSpriteSheetCell(index, 4, 4)
        marker:Show()
    else
        marker:Hide()
    end
end

-- The target's dragon, if any: a dungeon's boss is classified as an elite, the
-- game tells it apart (as Blizzard's target frame does).
local function targetDragon()
    if read(UnitIsBossMob, "target") then return BOSS_DRAGON end
    return DRAGONS[read(UnitClassification, "target")]
end

-- An elite, a boss or a rare: round, with Blizzard's dragon over it, which
-- is drawn around a round portrait. The others: square, cropped closer to their face.
-- The raid target marker is left of it, clear of the dragon, which reaches out of it.
-- ns.read: neither the classification nor being a boss is secret, per the game's docs.
local function updatePortrait()
    local dragon = targetDragon()
    local atlas = dragon and read(C_Texture.GetAtlasInfo, dragon.atlas)
    SetPortraitTexture(portrait.texture, "target", not atlas) -- round in the dragon
    local crop = atlas and 0 or PORTRAIT_CROP
    portrait.texture:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
    for _, edge in ipairs(portrait.border) do edge:SetShown(not atlas) end
    portrait.dragon:SetShown(atlas ~= nil)
    local reach = 0 -- how far left of the portrait the dragon goes
    if atlas then
        local scale = portrait:GetHeight() / BLIZZARD_PORTRAIT_SIZE
        portrait.dragon:SetAtlas(dragon.atlas)
        portrait.dragon:SetSize(atlas.width * scale, atlas.height * scale)
        portrait.dragon:SetPoint("TOPRIGHT", portrait, "TOPRIGHT", dragon.x * scale, dragon.y * scale)
        reach = (atlas.width - dragon.x - BLIZZARD_PORTRAIT_SIZE) * scale
    end
    updateMarker(portrait.marker, "target")
    portrait.marker:SetPoint("RIGHT", portrait, "LEFT", -MARKER_GAP - reach, 0)
end

-- A unit's health bar's color: its reaction, grey once it is dead or tapped.
-- ns.read: neither is secret, per the game's docs.
local function healthColor(unit)
    return (read(UnitIsDead, unit) or read(UnitIsTapDenied, unit)) and GREY
        or REACTION_COLORS[read(UnitReaction, unit, "player")]
        or NEUTRAL_COLOR
end

local function updateTargetOfTargetHealth()
    local bar, color = targetOfTarget.bar, healthColor("targettarget")
    bar:SetMinMaxValues(0, UnitHealthMax("targettarget"))
    bar:SetValue(UnitHealth("targettarget"), SMOOTH)
    bar:SetStatusBarColor(color.r, color.g, color.b)
end

-- The target's target, unless the options turn it off or the target is
-- oneself (one's own target, then). Its name can be secret: the text accepts
-- it. ns.read: whether two units are the same can be secret; then it shows.
local function updateTargetOfTarget()
    local shown = ns.db.showTargetOfTarget and UnitExists("targettarget")
        and not read(UnitIsUnit, "target", "player")
    targetOfTarget:SetShown(shown)
    if not shown then return end
    SetPortraitTexture(targetOfTarget.portrait.texture, "targettarget", true) -- square
    local name = UnitName("targettarget")
    targetOfTarget.nameText:SetText(name)
    updateMarker(targetOfTarget.marker, "targettarget")
    updateTargetOfTargetHealth()
end

-- The status, from 0 to 3, is at least 1 when the player has more threat than who
-- is attacked. Nothing without any threat, on a friend for instance. Both can be secret.
local function updateThreat(threat, unit)
    local attacked, status = UnitDetailedThreatSituation("player", unit)
    if not isSecret(status) then status = status or 0 end
    threat:SetValue(status)
    ns.showIf(threat.attacked, attacked)
end

-- What changes with the target's health, often in combat: its values and its
-- color.
local function updateTargetHealth()
    setHealthValues(target, "target")
    updateTargetTotal()
    local color = healthColor("target")
    target:SetStatusBarColor(color.r, color.g, color.b)
end

-- All of the target's bar.
local function updateTarget()
    updateThreat(target.threat, "target")
    if not UnitExists("target") then
        -- Unlocked: its place, to be moved, empty but for its name.
        target:SetShown(unlocked)
        target:SetValue(0)
        target.leftText:SetText("")
        target.rightText:SetText("")
        updateTargetTotal()
        target.levelText:SetText("")
        target.nameText:SetText(L.TARGET_PLACE)
        portrait:Hide()
        targetOfTarget:Hide()
        return
    end
    target:Show()
    portrait:Show()
    updateTargetHealth()
    updateTargetName()
    updateTargetOfTarget()
    updatePortrait()
end

-- The player's power, as UnitPowerType gives it: its type, its token, its color.
-- The last one while the player isn't loaded: the game gives nothing then.
local lastPower = { Enum.PowerType.Mana, "MANA" }
local function playerPower()
    local now = { UnitPowerType("player") }
    if now[1] then lastPower = now end
    return unpack(lastPower)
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
    local powerType, powerToken = playerPower()
    setPowerValues(power, powerType, powerToken == "MANA") -- like Blizzard's: a percentage for mana only
    if mana:IsShown() then setPowerValues(mana, Enum.PowerType.Mana, true) end
    if powerToken == "ENERGY" then updateComboPoints() end
end

-- The color of a power, as UnitPowerType gives it.
local function powerTypeColor(powerType, powerToken, altR, altG, altB)
    return (powerToken == "MANA" and MANA_COLOR)
        or (powerToken == "ENERGY" and ENERGY_COLOR)
        or PowerBarColor[powerToken]
        or (altR and { r = altR, g = altG, b = altB })
        or PowerBarColor[powerType]
end

-- Each bar takes the latest proc's color: the power bar any proc's, but a
-- mana-only one's only while it shows mana; in cat and bear forms, the mana
-- bar the mana-only ones'.
local function updatePowerColor()
    local _, powerToken = playerPower()
    local isMana = powerToken == "MANA"
    local powerOverride, manaOverride
    for _, override in ipairs(powerColorOverrides) do
        if isMana or not override.manaOnly then powerOverride = override.color end
        if override.manaOnly then manaOverride = override.color end
    end
    local color = powerOverride or powerTypeColor(playerPower())
    power:SetStatusBarColor(color.r, color.g, color.b)
    color = manaOverride or MANA_COLOR
    mana:SetStatusBarColor(color.r, color.g, color.b)
end

-- The extra bars depend on the form. In cat and bear forms, the mana bar takes
-- the power bar's row, under its click's button, which can't move in combat:
-- the power bar goes below it. Each bar is cleared before being anchored: never
-- a loop between them.
local function updateLayout()
    local _, powerToken = playerPower()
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

-- The options' opacity of each bar, on the frame around it: the bar itself has
-- its hiding at rest (updateVisibility), a secret opacity, and the game
-- multiplies both. Out of cat and bear forms, a druid's power bar shows the
-- mana, and takes its opacity. Unlocked, all are opaque, to be seen and moved.
local function updateOpacity()
    local db = ns.db
    local _, powerToken = playerPower()
    local powerOpacity = ns.isDruid and powerToken == "MANA" and db.manaOpacity or db.powerOpacity
    for bar, opacity in pairs({ [health] = db.healthOpacity, [power] = powerOpacity, [mana] = db.manaOpacity,
                                [target] = db.targetOpacity }) do
        bar:GetParent():SetAlpha(unlocked and 1 or opacity / 100)
    end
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
    if bars.onVisibilityChanged then bars.onVisibilityChanged() end -- BarClicks.lua
    local shown = allShown()
    if shown and wasAllShown then return end -- opaque already: in combat, at each change of a power
    wasAllShown = shown
    local healthAlpha, powerAlpha, manaAlpha = 1, 1, 1
    if not shown then
        local powerType, powerToken = playerPower()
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
        ns.log(("%d s out of combat: each bar hides when at rest"):format(ns.db.idleDelay))
        updateVisibility()
    end)
end

-- The bars catch the mouse while unlocked, to be dragged. Out of combat only,
-- as the clicks' buttons hang on them: done again when combat ends.
local function updateMouse()
    if InCombatLockdown() then return end
    frame:EnableMouse(unlocked)
    target:SetMouseClickEnabled(unlocked)
end

local function onEvent(_, event, unit)
    if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if unit == "target" then updateTargetHealth() else updateHealth() end
    elseif event == "UNIT_THREAT_LIST_UPDATE" then
        updateThreat(target.threat, "target")
        return -- often in combat, and no bar hides for it
    -- The target's: UNIT_FACTION, UNIT_PORTRAIT_UPDATE, UNIT_CLASSIFICATION_CHANGED,
    -- UNIT_NAME_UPDATE, UNIT_LEVEL, UNIT_TARGET (its target); the player's level
    -- too, for the target's difficulty. RAID_TARGET_UPDATE: a marker changed.
    elseif unit == "target" or event == "UNIT_LEVEL" or event == "RAID_TARGET_UPDATE" then
        updateTarget()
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
        -- What the game forbade in combat: a change in the options or in Edit
        -- Mode, the target's buttons after a login.
        updateMouse()
        bars.applySettings()
    else -- PLAYER_ENTERING_WORLD, UNIT_DISPLAYPOWER (shapeshift: mana, energy, rage)
        updateLayout()
        updateOpacity()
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
-- bars (the third bar below it follows).
-- bars.target: the target's bar, hidden without a target but while unlocked;
-- it moves on its own.
-- bars.addBorder(frame, color, subLevel): the bars' thin border, black by
-- default, for what is shown next to them. Returns its four edges.
-- bars.addIcon(frame): a game's icon filling the frame, in that border. Returns
-- its texture; bars.cropIcon(texture): cuts off the game's own border of one.
-- bars.addBlink(auraButton, picture): a part of an aura container's icon blinks
-- while its aura is up.
-- bars.setFont(fontString, size): the bars' font, with its shadow.
-- bars.addOutline(frame, color): a colored outline along the frame's sides,
-- which reaches bars.OUTLINE_WIDTH out of the bar it outlines. Returns its four
-- edges.
-- bars.createFlatBar(parent): a bar like these ones, its texts to be put on its
-- `texts` frame; its `background` is its empty part. bars.percentText(percent): how they write a percentage.
-- bars.powerTypeColor(UnitPowerType(unit)): the color of a unit's power.
-- bars.healthColor(unit): the color of a unit's health, by its reaction.
-- bars.createThreat(bar), bars.updateThreat(threat, unit): the player's threat on a
-- unit, bars.THREAT_WIDTH px on the left edge of its bar.
-- bars.createMarker(parent), bars.updateMarker(marker, unit): a unit's raid
-- target marker.
-- bars.HIDE_WHEN_FULL: a curve, the opacity of what hides at 100%.
-- bars.allShown(): whether every bar shows, whatever its value: not hidden at
-- rest. Always true in combat.
-- bars.isUnlocked(): whether the bars can be dragged.
-- bars.onVisibilityChanged: called when either of them may have changed.
-- bars.onUnlockedChanged(callback): called when the bars are unlocked or locked.
-- bars.onSettingsApplied(callback): called when their sizes may have changed, out of
-- combat.
-- bars.makeMovable(frame, key, handle), bars.moveTo(frame, position),
-- bars.createVeil(frame): for another block that moves with them unlocked.
-- bars.fadeWithRow(frame, side): the frame, shown on a row of bars.frame
-- ("TOP": health; "BOTTOM": the row under it), hides at rest with it. Not
-- secure: in combat too.
bars.addBorder = addBorder
bars.addIcon = addIcon
bars.cropIcon = cropIcon
bars.addBlink = addBlink
bars.setFont = setFont
bars.addOutline = addOutline
bars.createFlatBar = createFlatBar
bars.percentText = percentText
bars.powerTypeColor = powerTypeColor
bars.healthColor = healthColor
bars.THREAT_WIDTH = THREAT_WIDTH
bars.createThreat = createThreat
bars.updateThreat = updateThreat
bars.createMarker = createMarker
bars.updateMarker = updateMarker
bars.HIDE_WHEN_FULL = HIDE_WHEN_FULL
bars.OUTLINE_WIDTH = OUTLINE_GAP + OUTLINE_SIZE
bars.allShown = allShown
bars.makeMovable = makeMovable
bars.moveTo = moveTo
bars.createVeil = createVeil
function bars.isUnlocked() return unlocked end
function bars.onUnlockedChanged(callback) table.insert(unlockedCallbacks, callback) end
function bars.onSettingsApplied(callback) table.insert(settingsCallbacks, callback) end
function bars.fadeWithRow(follower, side) rowFollowers[follower] = side end -- shown at login

-- The player's bars and the target's, each at its saved place.
function bars.place()
    moveTo(frame, ns.db.position)
    placeTarget(target)
    setUpTargetButtons()
end

-- /inst unlock and Edit Mode: the player's bars and the target's can each be
-- dragged, highlighted, and stay shown, the target's without a target too.
-- Locked, the target's bar lets the clicks through again, but for its menu's.
function bars.setUnlocked(value)
    unlocked = value
    updateMouse()
    setUpTargetButtons() -- no menu while unlocked
    highlight:SetShown(value)
    target.highlight:SetShown(value)
    updateOpacity()
    updateTarget()
    updateVisibility()
    for _, callback in ipairs(unlockedCallbacks) do callback() end
end

-- The options changed: new sizes, texts, threshold, opacity or hiding. A new
-- delay counts from the next fight, or from closing the options (bars.wake).
-- The options stay open as a fight starts, but the game forbids sizing the bars
-- in combat, as the clicks' buttons hang on them: done again when combat ends.
function bars.applySettings()
    if InCombatLockdown() then return end
    applyLayout()
    updateOpacity()
    setUpTargetButtons() -- the sizes, the target's target on or off
    updateHealth() -- the low health threshold
    updateTarget() -- the dragon's scale
    updateVisibility()
    for _, callback in ipairs(settingsCallbacks) do callback() end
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
    makeMovable(frame, "position") -- dragged from the health bar or the one under it
    bars.frame = frame

    target = createBar()
    target:Hide()
    target.threat = createThreat(target)
    target.leftText:SetPoint("LEFT", THREAT_WIDTH + TEXT_INSET, 0) -- clear of it
    target.totalText = createText(target.rightText:GetParent(), "RIGHT", -TEXT_INSET)
    target.totalText:Hide()
    -- Just above it, on the portrait's side, in line with its percentage: its
    -- level, bigger, then its name, cut short in line with its value.
    local texts = target.leftText:GetParent()
    target.levelText = texts:CreateFontString(nil, "OVERLAY")
    target.levelText:SetPoint("BOTTOMLEFT", target, "TOPLEFT", THREAT_WIDTH + TEXT_INSET, NAME_GAP)
    target.nameText = texts:CreateFontString(nil, "OVERLAY")
    target.nameText:SetPoint("BOTTOMLEFT", target.levelText, "BOTTOMRIGHT", LEVEL_SPACING, 0)
    target.nameText:SetPoint("BOTTOMRIGHT", target, "TOPRIGHT", -TEXT_INSET, NAME_GAP)
    target.nameText:SetJustifyH("LEFT")
    target.nameText:SetWordWrap(false) -- one line, cut short
    target:SetMouseMotionEnabled(true) -- hovered, without catching the clicks, but when unlocked
    makeMovable(target, "targetPlace")
    target:SetScript("OnEnter", function()
        targetHovered = true
        updateTargetTotal()
    end)
    target:SetScript("OnLeave", function()
        targetHovered = false
        updateTargetTotal()
    end)
    portrait = createPortrait()
    targetOfTarget = createTargetOfTarget()
    bars.target = target

    health = createBar()
    health:SetPoint("TOP", frame, "TOP")
    local out = OUTLINE_GAP + OUTLINE_SIZE
    -- Low health. Not a child of the bar: bright even if the bar is transparent.
    health.lowOutline = CreateFrame("Frame", nil, frame)
    health.lowOutline:SetPoint("TOPLEFT", health, "TOPLEFT", -out, out)
    health.lowOutline:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT", out, -out)
    addOutline(health.lowOutline, LOW_HEALTH_COLOR)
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
    frame:RegisterEvent("RAID_TARGET_UPDATE")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterUnitEvent("UNIT_HEALTH", "player", "target")
    frame:RegisterUnitEvent("UNIT_MAXHEALTH", "player", "target")
    frame:RegisterUnitEvent("UNIT_FACTION", "target") -- its reaction or tapped state changed
    frame:RegisterUnitEvent("UNIT_PORTRAIT_UPDATE", "target") -- its look changed
    frame:RegisterUnitEvent("UNIT_CLASSIFICATION_CHANGED", "target") -- became elite or rare, or no longer
    frame:RegisterUnitEvent("UNIT_NAME_UPDATE", "target")
    frame:RegisterUnitEvent("UNIT_LEVEL", "player", "target") -- the target's difficulty
    frame:RegisterUnitEvent("UNIT_TARGET", "target") -- the target's target
    frame:RegisterUnitEvent("UNIT_THREAT_LIST_UPDATE", "target")
    for _, event in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
        frame:RegisterUnitEvent(event, "player")
    end
    C_Timer.NewTicker(TARGET_OF_TARGET_INTERVAL, function()
        if targetOfTarget:IsVisible() then updateTargetOfTargetHealth() end
    end)
    if not InCombatLockdown() then startIdleTimer() end -- logged in or reloaded out of combat

    -- Blizzard's Edit Mode moves the bars too.
    EventRegistry:RegisterCallback("EditMode.Enter", function() bars.setUnlocked(true) end, bars)
    EventRegistry:RegisterCallback("EditMode.Exit", function() bars.setUnlocked(false) end, bars)
end
