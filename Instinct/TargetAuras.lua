-- The target's debuffs and buffs. The player's own (their pet's too), centered
-- just under its bar (Bars.lua). The others', in a grid right of the bar, its
-- first line beside it, the next ones going up, or down (the options), 7 icons
-- in a line at most: debuffs first (none, in the options), on 3 lines at most,
-- then buffs on lines of their own, 2 at most. Each icon shows the stacks, and
-- the time left under it, yellow in its last 10 seconds, red in its last 5. A
-- debuff's border takes the color the game gives its dispel type (magic, curse,
-- disease, poison, bleed), like Blizzard's target frame. The mouse over an icon
-- shows its tooltip.
--
-- Auras are secret in combat: the addon can't read them. Blizzard's aura
-- container (CustomAuraContainerTemplate, made for addons) reads them itself:
-- the addon only builds each icon's parts when the game creates it, and the
-- game fills them, then forbids the addon to touch them while auras are secret.
-- So the icons follow the target's bar through the container's scale.
local _, ns = ...

local COLUMNS = 7
local DEBUFF_LINES = 3 -- at most
local BUFF_LINES = 2 -- at most
local ICON_SIZE = 24 -- before scaling: as high as the target's bar over 18 px bars
local ICON_GAP = 8 -- from the target's bar
local OWN_GAP = 4 -- the player's own, under the bar
local ICON_SPACING = 4 -- 2 px between the borders, outside each icon
local LINE_SPACING = 15 -- room for the time left under each icon (AURAS_TIME_LEFT_ROOM in Bars.lua)
local GROUP_SPACING = 20 -- between the debuffs' lines and the buffs': wider
local COUNT_SIZE = 11 -- stacks' text, before scaling
local DURATION_SIZE = 10 -- time left's text, before scaling: "57 m" fits the icon's width
-- The time left's color, by the seconds left: the game reads the color for
-- each aura, its time left being secret. Each color from its point on.
local TIME_LEFT_COLOR = C_CurveUtil.CreateColorCurve()
TIME_LEFT_COLOR:SetType(Enum.LuaCurveType.Step)
TIME_LEFT_COLOR:AddPoint(0, CreateColor(1, 0.2, 0.2)) -- red
TIME_LEFT_COLOR:AddPoint(5, CreateColor(1, 0.82, 0)) -- yellow, the gold of the game's texts
TIME_LEFT_COLOR:AddPoint(10, CreateColor(1, 1, 1)) -- white

local targetAuras = {}
ns.targetAuras = targetAuras
-- The height of the others' grid with all its lines, its top border included, in
-- heights of the target's bar: for the bar's default place (Bars.lua).
local LINES = DEBUFF_LINES + BUFF_LINES
targetAuras.GRID_HEIGHT = (LINES * ICON_SIZE + (LINES - 2) * LINE_SPACING + GROUP_SPACING + 1) / ICON_SIZE

local own, others -- the player's auras on the target, and all the others

-- The parts of an icon that the addon draws, and that the game fills: icon,
-- dispel type's color, shade of the time left, stacks. Returns the frame of its
-- texts. For the group's cells too (GroupFrames.lua).
function targetAuras.setUpIcon(button, size, countSize)
    button:SetSize(size, size)
    button:SetIcon(ns.bars.addIcon(button)) -- in a black border, for buffs

    -- Over the black border: a debuff's, in the color of its dispel type.
    for _, edge in ipairs(ns.bars.addBorder(button, { r = 1, g = 1, b = 1 }, -7)) do
        button:AddDispelTypeTexture(edge, {
            style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, -- only its color changes
            showWithoutDispelType = true,
        })
    end

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(true) -- too big for the icon: the time left is under it
    button:SetDurationCooldown(cooldown)

    -- The stacks and the time left, on a frame above the cooldown's shade.
    local texts = CreateFrame("Frame", nil, button)
    texts:SetAllPoints()
    texts:SetFrameLevel(cooldown:GetFrameLevel() + 1)
    local count = texts:CreateFontString(nil, "OVERLAY")
    count:SetPoint("BOTTOMRIGHT", 1, 0)
    ns.bars.setFont(count, countSize)
    button:SetApplicationCount(count)
    return texts
end

-- An icon whose time left the game writes too, in its format: "57 m", "8 s".
-- Returns its text, to be placed. For the enemies' bars too (Enemies.lua).
function targetAuras.setUpTimedIcon(button, size, countSize, durationSize)
    local duration = targetAuras.setUpIcon(button, size, countSize):CreateFontString(nil, "OVERLAY")
    ns.bars.setFont(duration, durationSize)
    button:SetDurationText(duration, {
        textColor = { curve = TIME_LEFT_COLOR, property = Enum.DurationTextBindingProperty.RemainingDuration },
    })
    return duration
end

-- Called by the game for each icon that it creates: with the time left under it.
local function initializeIcon(button)
    local duration = targetAuras.setUpTimedIcon(button, ICON_SIZE, COUNT_SIZE, DURATION_SIZE)
    duration:SetPoint("TOP", button, "BOTTOM", 0, -1)
end

-- The same, without a tooltip: the mouse goes through.
local function initializeMouselessIcon(button)
    initializeIcon(button)
    button:EnableMouse(false)
end

-- A grid of a unit's debuffs, then its buffs on lines of their own, buffLines at
-- most. whose: a filter to add, "" for all. mouseless: no tooltips. For a member
-- of the group too (GroupFrames.lua).
function targetAuras.createGrid(name, parent, buffLines, whose, mouseless)
    local initialize = mouseless and initializeMouselessIcon or initializeIcon
    local grid = CreateFrame("AuraContainer", name, parent, "CustomAuraContainerTemplate")
    grid:SetFlowLayoutMaximumLineSize(COLUMNS * (ICON_SIZE + ICON_SPACING)) -- then a new line
    grid:AddAuraGroup("debuffs", "HARMFUL" .. whose, {
        maxFrameCount = DEBUFF_LINES * COLUMNS,
        initializeFrame = initialize,
        layout = { elementSpacing = ICON_SPACING, lineSpacing = LINE_SPACING },
    })
    grid:AddAuraGroup("buffs", "HELPFUL" .. whose, {
        maxFrameCount = buffLines * COLUMNS,
        initializeFrame = initialize,
        layout = { elementSpacing = ICON_SPACING, lineSpacing = LINE_SPACING,
                   forceNewLine = true, groupLineSpacing = GROUP_SPACING },
    })
    return grid
end

-- The player's debuffs, then their buffs, on the same line.
local function createOwn()
    local container = CreateFrame("AuraContainer", "InstinctTargetOwnAuras", ns.bars.target,
        "CustomAuraContainerTemplate")
    for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
        container:AddAuraGroup(filter, filter .. "|PLAYER", {
            initializeFrame = initializeIcon,
            layout = { elementSpacing = ICON_SPACING, lineSpacing = LINE_SPACING },
        })
    end
    return container
end

-- Icons as high as the target's bar. The offsets are in the containers' scale.
local function place()
    local bar, up = ns.bars.target, ns.db.aurasUp
    local side = up and "BOTTOM" or "TOP" -- where the first line is
    local direction = AnchorUtil.FlowDirection
    local scale = bar:GetHeight() / ICON_SIZE
    others:SetScale(scale)
    others:SetFlowLayoutAnchorPoint(side .. "LEFT")
    others:SetFlowLayoutGrowthDirection(direction.Right, up and direction.Up or direction.Down)
    others:ClearAllPoints()
    others:SetPoint(side .. "LEFT", bar, side .. "RIGHT", ICON_GAP / scale, 0)
    -- Centered: the game sizes the container to its icons. No wider than the bar,
    -- clear of the target's target.
    own:SetScale(scale)
    own:SetFlowLayoutMaximumLineSize(bar:GetWidth() / scale)
    own:SetPoint("TOP", bar, "BOTTOM", 0, -OWN_GAP / scale)
end

-- From the target's bar down to under the first line of the player's own, with their
-- time left. For what the target casts (TargetCast.lua).
function targetAuras.ownHeight()
    return OWN_GAP + ns.bars.target:GetHeight() * (1 + LINE_SPACING / ICON_SIZE)
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- The options changed: the others' debuffs, or none of them.
function targetAuras.applySettings()
    others:SetAuraGroupEnabled("debuffs", not ns.db.onlyMyDebuffs)
end

function targetAuras.init()
    own = createOwn()
    others = targetAuras.createGrid("InstinctTargetAuras", ns.bars.target, BUFF_LINES, "|!PLAYER")
    own:SetUnit("target")
    others:SetUnit("target")
    targetAuras.applySettings()
    place()
    ns.bars.onSettingsApplied(place) -- with the bar's size, out of combat

    -- The containers follow their unit's auras, but not a new target: they show
    -- the new one's when told.
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:SetScript("OnEvent", function()
        own:UpdateAllAuras()
        others:UpdateAllAuras()
    end)
end
