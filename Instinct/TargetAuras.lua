-- The target's debuffs and buffs, in a grid right of its bar (Bars.lua), its
-- first line beside the bar, the next ones going down, or up (the options), 7
-- icons in a line at most: debuffs first, yours before the others'
-- (or yours only, in the options), on 3 lines at most, then buffs on lines of
-- their own, 2 at most. Each icon shows the stacks, and the time left under it,
-- yellow in its last 10 seconds, red in its last 5. A debuff's border takes the
-- color the game gives its dispel type (magic, curse, disease, poison, bleed),
-- like Blizzard's target frame. The mouse over an icon shows its tooltip.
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

local container

local function debuffFilter()
    return ns.db.onlyMyDebuffs and "HARMFUL|PLAYER" or "HARMFUL"
end

-- Called by the game for each icon it creates: the parts the addon draws, and
-- those the game fills (icon, time left, stacks, dispel type's color).
local function setUpIcon(button)
    button:SetSize(ICON_SIZE, ICON_SIZE)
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
    ns.bars.setFont(count, COUNT_SIZE)
    button:SetApplicationCount(count)
    local duration = texts:CreateFontString(nil, "OVERLAY")
    duration:SetPoint("TOP", button, "BOTTOM", 0, -1)
    ns.bars.setFont(duration, DURATION_SIZE)
    button:SetDurationText(duration, { -- the game's format: "57 m", "8 s"
        textColor = { curve = TIME_LEFT_COLOR, property = Enum.DurationTextBindingProperty.RemainingDuration },
    })
end

-- Icons as high as the target's bar, ICON_GAP away from it, the first line beside
-- it. The offset is in the container's scale.
local function place()
    local bar, up = ns.bars.target, ns.db.aurasUp
    local side = up and "BOTTOM" or "TOP" -- where the first line is
    local direction = AnchorUtil.FlowDirection
    local scale = bar:GetHeight() / ICON_SIZE
    container:SetScale(scale)
    container:SetFlowLayoutAnchorPoint(side .. "LEFT")
    container:SetFlowLayoutGrowthDirection(direction.Right, up and direction.Up or direction.Down)
    container:ClearAllPoints()
    container:SetPoint(side .. "LEFT", bar, side .. "RIGHT", ICON_GAP / scale, 0)
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- The options changed: the player's debuffs only, or all of them.
function targetAuras.applySettings()
    container:SetAuraGroupFilterString("debuffs", debuffFilter())
end

function targetAuras.init()
    container = CreateFrame("AuraContainer", "InstinctTargetAuras", ns.bars.target, "CustomAuraContainerTemplate")
    container:SetUnit("target")
    container:SetFlowLayoutMaximumLineSize(COLUMNS * (ICON_SIZE + ICON_SPACING)) -- then a new line
    container:AddAuraGroup("debuffs", debuffFilter(), {
        maxFrameCount = DEBUFF_LINES * COLUMNS,
        initializeFrame = setUpIcon,
        layout = { elementSpacing = ICON_SPACING, lineSpacing = LINE_SPACING },
    })
    container:AddAuraGroup("buffs", "HELPFUL", {
        maxFrameCount = BUFF_LINES * COLUMNS,
        initializeFrame = setUpIcon,
        layout = { elementSpacing = ICON_SPACING, lineSpacing = LINE_SPACING,
                   forceNewLine = true, groupLineSpacing = GROUP_SPACING },
    })
    place()
    ns.bars.onSettingsApplied = place -- with the bar's size, out of combat

    -- The container follows its unit's auras, but not a new target: it shows
    -- the new one's when told.
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:SetScript("OnEvent", function() container:UpdateAllAuras() end)
end
