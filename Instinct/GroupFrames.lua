-- The player, the group and the raid, in place of Blizzard's frames, for every
-- class: a cell per member. The player's own group is a column, the player always
-- on top, and shown without a group too, by default where Blizzard's group is, on
-- the left of the screen. In a raid, the other
-- groups are beside it, in a second block that can be moved on its own: a column
-- per group under its number, or a line per group (the options).
--
-- A cell shows what Blizzard's frames do, and the class:
--   the icon of the class, left of it, with the level under it, except at the highest one;
--   the health in the color of the class, with the heals on their way (green),
--   the shields (light blue) and what absorbs the heals (dark red), and the power
--   under it; while the player casts a heal on the member, a green bar that
--   follows the cast, over the power;
--   the role (tank, healer, main assist), the leader's crown, the name, an icon
--   while the player rests, and for one's own group the PvP icon and the
--   percentage of health; dead, ghost or offline in its place;
--   the debuffs, then the buffs that the player cast on them;
--   in the middle, the answer to a ready check, a summon, a resurrection on its
--   way, another phase or another group;
--   a white outline for the player's target, a yellow to red one for who has the
--   enemies' attention. Out of range, the cell is dimmed.
-- In combat, the names of one's own group go above their cells, and the auras, bigger,
-- take their place. The room above is there out of combat too: the cells never move.
-- Under the mouse: the game's tooltip, and all the debuffs and buffs beside it.
-- A left click targets the member, a right click opens the game's menu. For
-- druids, squares at the end of the cell cure and heal (PartyCures.lua). Beside it, who
-- lacks the player's buffs (MissingBuffs.lua).
-- A member's pet has a cell too, lower, under its owner's: its health, its name, and
-- the happiness of the player's own (hunters).
--
-- The cells are secure buttons: the addon creates, sizes and places them out of
-- combat only. In combat, the game itself shows and hides them as the group
-- changes, with their unit watch. The raid's members get their places out of combat
-- only: a cell keeps its name and its clicks right in combat, but who joins or
-- changes group waits for its end. So does the room of a pet, kept for the classes
-- that call one, in combat too.
-- What a cell shows isn't secure: it changes in combat too. Health, the distance
-- and more are secret: they go straight to the widgets, which accept them.
local _, ns = ...
local L, read = ns.L, ns.read

-- From top to bottom. In a raid too, "party1" to "party4" are the player's own
-- group.
local UNITS = { "player", "party1", "party2", "party3", "party4" }
local MAX_RAID_GROUPS = 8
local CELL_SPACING = 6 -- the outlines of two neighbors touch, no more
local OWN_SPACING = 20 -- in one's own group: room for a name in combat
local NAME_ABOVE = 17 -- from a cell's top to the top of its name above it: clear of both outlines
local INSET = 3 -- from a cell's sides to its texts and icons
local POWER_HEIGHT = 8
local NAME_SIZE = 13 -- in one's own group
local SMALL_NAME_SIZE = 11 -- in the raid's narrower cells and the pets' low ones
local STATUS_SIZE = 10
local STATUS_ROOM = 32 -- "100%", right of the auras
local ICON_SIZE = 12 -- the role, the leader, the PvP icon: on the name's line
local REST_ICON_SIZE = 18 -- with its empty sides, as big as the others without them
local STATUS_ICON_SIZE = 20
local AURA_SIZE = 14
local AURA_STEP = AURA_SIZE + 2 -- with its border
local AURA_COUNT_SIZE = 9
local COMBAT_AURA_SCALE = 1.75 -- in one's own group
local SORT_BY_TIME_LEFT = 4 -- AuraContainerSortMethod.Expiration, which the addons don't see: the shortest first
local MAX_AURAS = 4 -- debuffs, then as many buffs: as far as the cell's room allows
local ALL_BUFF_LINES = 3 -- beside the cell under the mouse
local BUTTON_LEVEL = 15 -- above all that its cell shows, and under the block's veil
local CELL_GAP = 8 -- from a cell to what shows beside it
local GROUP_WIDTH, GROUP_HEIGHT = 16, 16 -- of the groups' numbers, left of their line or above their column
local GROUP_GAP = 4 -- between a number and its cells
local ABOVE_GAP = 24 -- over one's own group: its number, and the button that hides the squares
local INNER_GAP = 2 -- between a cell and its class's icon, its square or its pet's cell, borders included
local RAID_CLASS_SIZE = 16 -- the class's icon in the raid's cells
local PET_HEIGHT = 16
local PET_CLASSES = { HUNTER = true, WARLOCK = true } -- they can call their pet in combat
local OUT_OF_RANGE_ALPHA = 0.4
local READY_CHECK_SHOWN = 11 -- seconds the answers stay after a ready check, like Blizzard's
local UPDATE_INTERVAL = 3 -- seconds between two checks of what the game may tell late, or not at all (checkCell)
local SMOOTH = Enum.StatusBarInterpolation.ExponentialEaseOut
local FLAT = "Interface\\Buttons\\WHITE8X8" -- a bar's color only

local CLASS_SHADE = 0.8 -- the classes' colors, darker: the white name reads on them
local NO_CLASS_COLOR = { r = 0, g = 0.75, b = 0.12 } -- the pets', or while the game doesn't tell the class
local OFFLINE_COLOR = { r = 0.5, g = 0.5, b = 0.5 }
local HEALS_COLOR = { r = 0.1, g = 0.9, b = 0.45 }
local CAST_SHADE = 0.2 -- of the heals' color, behind the cast's progress
local SHIELDS_COLOR = { r = 0.65, g = 0.9, b = 1 }
local HEAL_ABSORBS_COLOR = { r = 0.45, g = 0, b = 0 }
local WHITE = { r = 1, g = 1, b = 1 }
local LEVEL_COLOR = { r = 1, g = 0.82, b = 0 } -- gold

-- The game's own icons.
local ROLE_ATLASES = { TANK = "roleicon-tiny-tank", HEALER = "roleicon-tiny-healer",
                       MAINASSIST = "RaidFrame-Icon-MainAssist" } -- none for the others
local HAPPINESS_ATLASES = { "UI-PetMad", "UI-PetNeutral", "UI-PetHappiness" } -- by C_PetInfo.GetPetHappiness
local LEADER_ATLAS = "UI-HUD-UnitFrame-Player-Group-LeaderIcon"
local PVP_ATLASES = { Horde = "UI-HUD-UnitFrame-SmallCircle-Horde", Alliance = "UI-HUD-UnitFrame-SmallCircle-Alliance" }
local REST_ATLAS = "UI-HUD-UnitFrame-Player-Rest-Flipbook" -- the 42 pictures of an animation, 6 in a line
local FREE_FOR_ALL_ATLAS = "UI-HUD-UnitFrame-Player-PVP-FFAIcon"
local READY_ATLASES = { ready = "UI-LFG-ReadyMark-Raid", notready = "UI-LFG-DeclineMark-Raid",
                        waiting = "UI-LFG-PendingMark-Raid" }
local SUMMON_ATLASES = {
    [Enum.SummonStatus.Pending] = "RaidFrame-Icon-SummonPending",
    [Enum.SummonStatus.Accepted] = "RaidFrame-Icon-SummonAccepted",
    [Enum.SummonStatus.Declined] = "RaidFrame-Icon-SummonDeclined",
}
local RESURRECTION_ATLAS = "RaidFrame-Icon-Rez"
local PHASE_ATLAS = "RaidFrame-Icon-Phasing"
local OTHER_GROUP_ATLAS = "RaidFrame-Icon-LFR"

local groupFrames = {}
ns.groupFrames = groupFrames

local group, raid -- the two blocks, created out of combat
local cells = {} -- every button: the members' and their pets'
local groupCells = {} -- the group's members, in the order of UNITS
local raidCells = {} -- "raid1", "raid2"..., as many as the biggest raid so far
local allAuras -- the debuffs and buffs of the member under the mouse
local readyTimer
local inCombat = false
local casting = false -- the player, a spell with a cast time
local castTime = C_DurationUtil.CreateDuration()

---------------------------------------------------------------------------
-- What a cell shows
---------------------------------------------------------------------------

-- Without a picture (nil), the icon hides.
local function showIcon(icon, atlas)
    if atlas then icon:SetAtlas(atlas) end
    icon:SetShown(atlas ~= nil)
end

local function updateHealth(button)
    local unit, health = button.unit, button.health
    local connected = UnitIsConnected(unit)
    local max = UnitHealthMax(unit)
    health:SetMinMaxValues(0, max)
    if connected then health:SetValue(UnitHealth(unit), SMOOTH) else health:SetValue(max) end

    local status, alive = "", false
    if not connected then
        status = PLAYER_OFFLINE
    elseif UnitIsGhost(unit) then
        status = L.GHOST
    elseif UnitIsDead(unit) then
        status = DEAD
    else
        alive = true
        if button.own then
            status = ns.bars.percentText(UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
        end
    end
    button.statusText:SetText(status)
    if button.squares then ns.partyCures.updateHeals(button, alive) end
end

-- Secret, but for 0 without any. healer: that one's only.
local function incomingHeals(unit, healer)
    local heals = UnitGetIncomingHeals(unit, healer)
    if ns.isSecret(heals) then return heals end
    return heals or 0
end

-- The game tells no one's name, but how much the player's cast will heal the
-- member: any amount fills the cast's bar, and none leaves it empty.
local function updateCast(button)
    if casting and button.cast then button.cast:SetValue(incomingHeals(button.unit, "player")) end
end

-- The heals, the shields and what absorbs the heals. They follow the health's
-- end by themselves: nothing to do as it changes.
local function updatePredictions(button)
    local unit = button.unit
    local max = UnitHealthMax(unit)
    local function set(bar, amount)
        bar:SetMinMaxValues(0, max)
        bar:SetValue(amount)
    end
    set(button.heals, incomingHeals(unit))
    set(button.shields, UnitGetTotalAbsorbs(unit))
    set(button.healAbsorbs, UnitGetTotalHealAbsorbs(unit))
    updateCast(button)
end

local function updateMaxHealth(button)
    updateHealth(button)
    updatePredictions(button)
end

local function updatePower(button)
    if button.isPet then return end -- it doesn't show
    local power = button.power
    power:SetMinMaxValues(0, UnitPowerMax(button.unit))
    power:SetValue(UnitPower(button.unit), SMOOTH)
    local color = ns.bars.powerTypeColor(UnitPowerType(button.unit))
    if color then power:SetStatusBarColor(color.r, color.g, color.b) end
end

local function classOf(unit)
    return (select(2, UnitClass(unit)))
end

-- The role set in the game for this member. The raid's main tank and main assist
-- come first. nil if the game doesn't tell.
local function roleOf(unit)
    if read(GetPartyAssignment, "MAINTANK", unit) then return "TANK" end
    if read(GetPartyAssignment, "MAINASSIST", unit) then return "MAINASSIST" end
    return read(UnitGroupRolesAssigned, unit)
end

-- The game only tells the happiness of the player's own pet, and only a hunter's has one.
local function happinessAtlas(unit)
    local _, isHunterPet = HasPetUI()
    if unit == "pet" and isHunterPet then return HAPPINESS_ATLASES[read(C_PetInfo.GetPetHappiness)] end
end

local function pvpAtlas(unit)
    if read(UnitIsPVPFreeForAll, unit) then return FREE_FOR_ALL_ATLAS end
    if read(UnitIsPVP, unit) then return PVP_ATLASES[read(UnitFactionGroup, unit)] end
end

-- Resting: the player only, the icon left of the PvP one, `right` away from the
-- cell's side. An animation stops when its icon hides: played again each time.
-- Returns whether the player rests.
local function updateRest(button, right)
    local resting = IsResting()
    button.restIcon:SetShown(resting)
    button.restIcon.loop:SetPlaying(resting)
    local around = (REST_ICON_SIZE - ICON_SIZE) / 2
    button.restIcon:SetPoint("TOPRIGHT", around - right, around - INSET + 1)
    return resting
end

-- The level, under the class's icon while it isn't the highest one: both in the
-- middle of the cell's height, or the icon alone. 0 while the game doesn't know it.
local function updateLevel(button)
    local level = UnitEffectiveLevel(button.unit)
    local shown = level > 0 and level < GetMaxPlayerLevel()
    button.levelText:SetText(level)
    button.levelSquare:SetShown(shown)
    button.classIcon:SetPoint("LEFT", button, "LEFT", 0, shown and (button.classIcon:GetHeight() + INNER_GAP) / 2 or 0)
end

-- Whether the member's name goes above its cell.
local function isRaised(button)
    return inCombat and button.own and not button.isPet
end

-- Who it is. The name can be secret: the text accepts it. The icons left of it
-- give it their room when they hide.
local function updateMember(button)
    local unit = button.unit
    local class = not button.isPet and read(classOf, unit) -- the game gives a pet one, not its owner's
    local color = OFFLINE_COLOR
    if UnitIsConnected(unit) then color = RAID_CLASS_COLORS[class] or NO_CLASS_COLOR end
    button.health:SetStatusBarColor(color.r * CLASS_SHADE, color.g * CLASS_SHADE, color.b * CLASS_SHADE)

    if button.isPet then
        showIcon(button.roleIcon, happinessAtlas(unit)) -- a pet has no role
    else
        if class then button.classIcon.texture:SetAtlas(GetClassAtlas(class)) end
        button.classIcon:SetShown(class ~= nil)
        updateLevel(button)
        local role = roleOf(unit)
        if role then showIcon(button.roleIcon, ROLE_ATLASES[role]) end -- the last one known while it is secret
    end
    showIcon(button.leaderIcon, read(UnitIsGroupLeader, unit) and LEADER_ATLAS or nil)
    showIcon(button.pvpIcon, button.own and not button.isPet and pvpAtlas(unit) or nil)
    local left, right = INSET, button.isPet and button.own and STATUS_ROOM or INSET -- a pet's are on one line
    local above = isRaised(button)
    local top = above and NAME_ABOVE or -INSET + 1
    for _, icon in ipairs(button.nameIcons) do
        if icon:IsShown() then
            icon:SetPoint("TOPLEFT", left, top)
            left = left + ICON_SIZE + 1
        end
    end
    if button.pvpIcon:IsShown() then right = right + ICON_SIZE + 1 end
    if unit == "player" and updateRest(button, right) then right = right + ICON_SIZE + 1 end
    local rightEdge = "TOPRIGHT"
    if above then -- one's own, short of the raid group's number, in the middle
        if unit == "player" then rightEdge, right = "TOP", GROUP_WIDTH / 2 else right = INSET end
    end
    button.nameText:SetText(UnitName(unit))
    button.nameText:SetPoint("TOPLEFT", left, top)
    button.nameText:SetPoint("TOPRIGHT", button.health, rightEdge, -right, top)
end

-- In the middle, one at a time: what is asked of the member first.
local function updateStatusIcon(button)
    local unit = button.unit
    showIcon(button.statusIcon, READY_ATLASES[button.ready]
        or C_IncomingSummon.HasIncomingSummon(unit) and SUMMON_ATLASES[C_IncomingSummon.IncomingSummonStatus(unit)]
        or read(UnitHasIncomingResurrection, unit) and RESURRECTION_ATLAS
        or UnitIsConnected(unit) and read(UnitPhaseReason, unit) and PHASE_ATLAS
        or UnitInOtherParty(unit) and OTHER_GROUP_ATLAS
        or nil)
end

local function updateReady(button)
    button.ready = read(GetReadyCheckStatus, button.unit)
    updateStatusIcon(button)
end

-- Both answers of the game are secret: it evaluates them. Not dimmed when it
-- can't check, as for the player.
local function updateRange(button)
    local inRange, checked = UnitInRange(button.unit)
    local choose = C_CurveUtil.EvaluateColorValueFromBoolean
    local alpha = choose(checked, choose(inRange, 1, OUT_OF_RANGE_ALPHA), 1)
    button.cell:SetAlpha(alpha)
    if button.squares then ns.partyCures.updateOpacity(button, alpha) end
end

-- In Blizzard's colors: from yellow, close to drawing an enemy, to red, attacked.
local function updateThreat(button)
    local status = read(UnitThreatSituation, button.unit) or 0
    button.threat:SetShown(status > 0)
    if status > 0 then
        for _, edge in ipairs(button.threat.edges) do edge:SetColorTexture(GetThreatStatusColor(status)) end
    end
end

local function updateSelection(button)
    button.selection:SetAlphaFromBoolean(UnitIsUnit(button.unit, "target"), 1, 0)
end

-- What the game may tell late, or not at all: checked again every UPDATE_INTERVAL.
local function checkCell(button)
    updateMember(button)
    updateHealth(button)
    updateStatusIcon(button)
    updateRange(button)
    if button.missingBuff then ns.missingBuffs.update(button) end
end

local function updateCell(button)
    checkCell(button)
    updatePredictions(button)
    updatePower(button)
    updateThreat(button)
    updateSelection(button)
end

-- Another member may have taken its place. The aura containers follow their
-- unit's auras, but not this.
local function renewCell(button)
    updateCell(button)
    if button.auras then button.auras:UpdateAllAuras() end
    for _, square in ipairs(button.squares or {}) do
        if square.auras then square.auras:UpdateAllAuras() end
    end
    if button.swiftmend then button.swiftmend.auras:UpdateAllAuras() end
end

local function forShown(update)
    for _, button in ipairs(cells) do
        if button:IsVisible() then update(button) end
    end
end

-- Whether the room of a pet is kept under a member's cell.
local function needsPetRoom(button)
    return UnitExists(button.pet.unit) or PET_CLASSES[read(classOf, button.unit)] == true
end

-- A member's pet comes, goes, or gives its place to another one.
local function updatePet(button)
    local pet = button.pet
    if not pet then return end -- a pet itself
    if needsPetRoom(button) ~= pet.hasRoom then
        groupFrames.applySettings()
    elseif pet:IsVisible() then
        renewCell(pet)
    end
end

-- Each one for its own cell.
local UNIT_EVENTS = {
    UNIT_HEALTH = updateHealth,
    UNIT_MAXHEALTH = updateMaxHealth,
    UNIT_HEAL_PREDICTION = updatePredictions,
    UNIT_ABSORB_AMOUNT_CHANGED = updatePredictions,
    UNIT_HEAL_ABSORB_AMOUNT_CHANGED = updatePredictions,
    UNIT_FLAGS = updateHealth, -- dead, or no longer
    UNIT_POWER_UPDATE = updatePower,
    UNIT_MAXPOWER = updatePower,
    UNIT_DISPLAYPOWER = updatePower,
    UNIT_NAME_UPDATE = updateMember,
    UNIT_LEVEL = updateMember,
    UNIT_FACTION = updateMember, -- PvP on or off
    UNIT_HAPPINESS = updateMember,
    UNIT_CONNECTION = updateCell,
    UNIT_PHASE = updateStatusIcon,
    UNIT_OTHER_PARTY_CHANGED = updateStatusIcon,
    UNIT_IN_RANGE_UPDATE = updateRange,
    UNIT_THREAT_SITUATION_UPDATE = updateThreat,
    UNIT_PET = updatePet,
}
-- For all the cells shown.
local GROUP_EVENTS = {
    PLAYER_TARGET_CHANGED = updateSelection,
    PARTY_LEADER_CHANGED = updateMember,
    PLAYER_ROLES_ASSIGNED = updateMember,
    PLAYER_UPDATE_RESTING = updateMember,
    INCOMING_SUMMON_CHANGED = updateStatusIcon,
    INCOMING_RESURRECT_CHANGED = updateStatusIcon,
    READY_CHECK = updateReady,
    READY_CHECK_CONFIRM = updateReady,
}

---------------------------------------------------------------------------
-- Their creation
---------------------------------------------------------------------------

-- A part of the health, from the end of `after` (the health's fill, or the
-- previous part's): back over it if reversed. Its width comes from setUp.
local function createPrediction(clip, after, color, reversed)
    local bar = CreateFrame("StatusBar", nil, clip)
    bar:SetStatusBarTexture(FLAT)
    bar:SetStatusBarColor(color.r, color.g, color.b)
    bar:SetReverseFill(reversed)
    local side = reversed and "RIGHT" or "LEFT"
    bar:SetPoint("TOP" .. side, after, "TOPRIGHT")
    bar:SetPoint("BOTTOM" .. side, after, "BOTTOMRIGHT")
    return bar
end

-- The animated icon of Blizzard's frame of the player.
local function createRestIcon(texts)
    local icon = texts:CreateTexture(nil, "OVERLAY")
    icon:SetSize(REST_ICON_SIZE, REST_ICON_SIZE)
    icon:SetAtlas(REST_ATLAS)
    icon.loop = icon:CreateAnimationGroup()
    icon.loop:SetLooping("REPEAT")
    local flipBook = icon.loop:CreateAnimation("FlipBook")
    flipBook:SetFlipBookRows(7)
    flipBook:SetFlipBookColumns(6)
    flipBook:SetFlipBookFrames(42)
    flipBook:SetDuration(1.5)
    return icon
end

-- The bars, and what shows on them. A pet's power doesn't show.
-- The player's heal being cast, over the power: a dark bar, full for who will get
-- it, and the cast's progress as wide as its fill, so nothing for the others.
local function createCast(power)
    local cast = CreateFrame("StatusBar", nil, power)
    cast:SetAllPoints()
    cast:SetStatusBarTexture(FLAT)
    cast:SetStatusBarColor(HEALS_COLOR.r * CAST_SHADE, HEALS_COLOR.g * CAST_SHADE, HEALS_COLOR.b * CAST_SHADE)
    cast:SetMinMaxValues(0, 1)
    cast:Hide()
    cast.progress = CreateFrame("StatusBar", nil, cast)
    cast.progress:SetAllPoints(cast:GetStatusBarTexture())
    cast.progress:SetStatusBarTexture(FLAT)
    cast.progress:SetStatusBarColor(HEALS_COLOR.r, HEALS_COLOR.g, HEALS_COLOR.b)
    return cast
end

local function createContent(button, cell)
    local health = ns.bars.createFlatBar(cell)
    health:SetPoint("TOPLEFT")
    health:SetPoint("BOTTOMRIGHT", 0, button.isPet and 0 or POWER_HEIGHT + 1)
    local power = ns.bars.createFlatBar(cell)
    power:SetPoint("BOTTOMLEFT")
    power:SetPoint("BOTTOMRIGHT")
    power:SetHeight(POWER_HEIGHT)
    power:SetShown(not button.isPet)
    button.health, button.power = health, power
    if not button.isPet then button.cast = createCast(power) end

    local clip = CreateFrame("Frame", nil, health) -- what is beyond the full health is cut off
    clip:SetAllPoints()
    clip:SetClipsChildren(true)
    local fill = health:GetStatusBarTexture()
    button.heals = createPrediction(clip, fill, HEALS_COLOR, false)
    button.shields = createPrediction(clip, button.heals:GetStatusBarTexture(), SHIELDS_COLOR, false)
    button.healAbsorbs = createPrediction(clip, fill, HEAL_ABSORBS_COLOR, true)

    local texts = health.texts
    local function createIcon(size)
        local icon = texts:CreateTexture(nil, "OVERLAY")
        icon:SetSize(size, size)
        icon:Hide()
        return icon
    end
    button.roleIcon, button.leaderIcon = createIcon(ICON_SIZE), createIcon(ICON_SIZE)
    button.nameIcons = { button.roleIcon, button.leaderIcon }
    button.pvpIcon = createIcon(ICON_SIZE)
    button.pvpIcon:SetPoint("TOPRIGHT", -INSET, -INSET + 1)
    if button.unit == "player" then button.restIcon = createRestIcon(texts) end
    button.statusIcon = createIcon(STATUS_ICON_SIZE)
    button.statusIcon:SetPoint("CENTER")
    button.nameText = texts:CreateFontString(nil, "OVERLAY") -- placed by updateMember
    button.nameText:SetJustifyH("LEFT")
    button.nameText:SetWordWrap(false) -- one line, cut short
    ns.bars.setFont(button.nameText, button.own and not button.isPet and NAME_SIZE or SMALL_NAME_SIZE)
    button.statusText = texts:CreateFontString(nil, "OVERLAY")
    button.statusText:SetPoint("BOTTOMRIGHT", -INSET, INSET)
    ns.bars.setFont(button.statusText, STATUS_SIZE)

    local out = ns.bars.OUTLINE_WIDTH
    button.threat = CreateFrame("Frame", nil, cell) -- around the cell
    button.threat:SetPoint("TOPLEFT", -out, out)
    button.threat:SetPoint("BOTTOMRIGHT", out, -out)
    button.threat.edges = ns.bars.addOutline(button.threat, WHITE) -- colored by updateThreat
    button.threat:Hide()
    button.selection = CreateFrame("Frame", nil, cell) -- inside it
    button.selection:SetAllPoints()
    button.selection:SetFrameLevel(texts:GetFrameLevel())
    ns.bars.addOutline(button.selection, WHITE)
end

-- The class's icon, at the start of the button, and the level under it, in a black
-- square as big: the cell's children, to be dimmed with it. sizeMember sizes them,
-- updateMember gives the picture and the level, and places them.
local function createClassIcon(button, cell)
    local icon = CreateFrame("Frame", nil, cell)
    ns.bars.addBorder(icon)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    button.classIcon = icon
    local square = CreateFrame("Frame", nil, cell)
    square:SetPoint("TOP", icon, "BOTTOM", 0, -INNER_GAP)
    ns.bars.addBorder(square)
    local background = square:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 1)
    button.levelSquare = square
    button.levelText = square:CreateFontString(nil, "OVERLAY")
    button.levelText:SetPoint("CENTER")
    ns.bars.setFont(button.levelText, button.own and NAME_SIZE or SMALL_NAME_SIZE)
    button.levelText:SetTextColor(LEVEL_COLOR.r, LEVEL_COLOR.g, LEVEL_COLOR.b)
end

-- The debuffs, then the player's own buffs, on one line at the bottom of the
-- health. The game places them, without telling how many: those that don't fit
-- are cut off.
local function createAuras(button, cell)
    local clip = CreateFrame("Frame", nil, cell) -- placed by sizeAuras
    clip:SetHeight(AURA_STEP)
    clip:SetFrameLevel(button.health:GetFrameLevel() + 3) -- over the heals and shields, under the texts
    clip:SetClipsChildren(true)
    local auras = CreateFrame("AuraContainer", nil, clip, "CustomAuraContainerTemplate")
    auras:SetPoint("TOPLEFT", 1, -1)
    auras:SetUnit(button.unit)
    for _, kind in ipairs({
        { key = "debuffs", filter = "HARMFUL" },
        -- The player's, of those that can be cast on others. The heals before the
        -- long ones (Thorns), as few fit in combat.
        { key = "buffs", filter = "HELPFUL|PLAYER|RAID", sortMethod = SORT_BY_TIME_LEFT },
    }) do
        auras:AddAuraGroup(kind.key, kind.filter, {
            maxFrameCount = MAX_AURAS,
            sortMethod = kind.sortMethod,
            initializeFrame = function(icon) ns.targetAuras.setUpIcon(icon, AURA_SIZE, AURA_COUNT_SIZE) end,
            layout = { elementSpacing = AURA_STEP - AURA_SIZE },
        })
    end
    button.auras, button.aurasClip = auras, clip
end

local function onEnter(button)
    UnitFrame_OnEnter(button) -- Blizzard's: the member's tooltip
    allAuras:SetUnit(button.unit)
    allAuras:ClearAllPoints()
    allAuras:SetPoint("TOPLEFT", button, "TOPRIGHT", CELL_GAP, 0)
    allAuras:Show()
end

local function onLeave(button)
    UnitFrame_OnLeave(button)
    allAuras:Hide()
end

-- "player" -> "pet", "party1" -> "partypet1", "raid12" -> "raidpet12"
local function petUnit(unit)
    return unit == "player" and "pet" or (unit:gsub("%d+", "pet%0"))
end

-- A member's button in a block, and its cell under it: what it shows. The cell is
-- the button's child, to hide with it. So is its pet's button, just under it
-- (owner: the member's button, for a pet).
local function createCell(unit, block, owner)
    local button = CreateFrame("Button", "InstinctGroup_" .. unit, owner or block, "SecureUnitButtonTemplate")
    button.unit, button.own, button.isPet = unit, block == group, owner ~= nil
    button:SetFrameLevel(block:GetFrameLevel() + BUTTON_LEVEL)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetPassThroughButtons("MiddleButton", "Button4", "Button5")
    button:SetAttribute("unit", unit)
    button:SetAttribute("*type1", "target") -- with a modifier key too
    button:SetAttribute("*type2", "togglemenu")
    button:SetScript("OnEnter", onEnter)
    button:SetScript("OnLeave", onLeave)

    local cell = CreateFrame("Frame", nil, button) -- placed by setUp, between its class's icon and its squares
    cell:SetFrameLevel(block:GetFrameLevel() + 1)
    button.cell = cell
    createContent(button, cell)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints(cell)
    light:SetColorTexture(1, 1, 1, 0.15)
    if owner then
        button.statusText:SetShown(button.own) -- no room for it with the name in the raid's cells
    else
        createClassIcon(button, cell)
        createAuras(button, cell)
        button.groupText = cell:CreateFontString(nil, "OVERLAY") -- by a group's first cell: placeRaid
        button.groupText:SetPoint("BOTTOM", cell, "TOP", 0, GROUP_GAP)
        ns.bars.setFont(button.groupText, SMALL_NAME_SIZE)
        if ns.isDruid then ns.partyCures.addSquares(button) end
        ns.missingBuffs.addIcon(button)
        button.pet = createCell(petUnit(unit), block, button)
    end

    -- The cells hidden aren't kept up to date: they are as they show.
    for event in pairs(UNIT_EVENTS) do cell:RegisterUnitEvent(event, unit) end
    cell:SetScript("OnEvent", function(_, event)
        if cell:IsVisible() then UNIT_EVENTS[event](button) end
    end)
    cell:SetScript("OnShow", function() updateCell(button) end)
    cells[#cells + 1] = button
    return button
end

-- A block of cells. While unlocked, a veil over them takes the mouse, to drag the
-- block, and names it. The enemies' block too (Enemies.lua).
function groupFrames.createBlock(name, positionKey, title)
    local block = CreateFrame("Frame", name, UIParent)
    block:Hide()
    block.veil = ns.bars.createVeil(block)
    block.veil:EnableMouse(true)
    local label = block.veil:CreateFontString(nil, "OVERLAY")
    label:SetPoint("CENTER")
    ns.bars.setFont(label, NAME_SIZE)
    label:SetText(title)
    ns.bars.makeMovable(block, positionKey, block.veil)
    return block
end

local function create()
    group = groupFrames.createBlock("InstinctGroup", "groupPosition", L.GROUP_PLACE)
    raid = groupFrames.createBlock("InstinctRaid", "raidPlace", L.RAID_PLACE)
    -- Moved, it may have room above for the raid's, or no longer.
    group.veil:HookScript("OnDragStop", function() groupFrames.applySettings() end)
    if ns.isDruid then ns.partyCures.createToggle(group) end
    for i, unit in ipairs(UNITS) do
        groupCells[i] = createCell(unit, group)
        if unit ~= "player" then RegisterUnitWatch(groupCells[i]) end
    end
    -- Mouseless: it hides as the mouse leaves the cell, and the game empties the icons
    -- of a hidden grid only as it shows again. A tooltip opened on the way would then
    -- raise an error in Blizzard's code (AuraButton's UpdateTooltip).
    allAuras = ns.targetAuras.createGrid("InstinctGroupAuras", UIParent, ALL_BUFF_LINES, "", true)
    allAuras:SetFrameStrata("TOOLTIP")
    allAuras:SetClampedToScreen(true)
    allAuras:Hide()
end

---------------------------------------------------------------------------
-- Their place
---------------------------------------------------------------------------

-- left: from the button's side. width: the cell's, without its squares.
local function sizeCell(button, left, width)
    button.cell:SetPoint("TOPLEFT", left, 0)
    button.cell:SetPoint("BOTTOMRIGHT", button, "BOTTOMLEFT", left + width, 0)
    for _, bar in ipairs({ button.heals, button.shields, button.healAbsorbs }) do bar:SetWidth(width) end
end

-- The game shows a button while its unit exists, in combat too; or it stays hidden.
local function watch(button, on)
    if on then
        RegisterUnitWatch(button)
    else
        UnregisterUnitWatch(button)
        button:Hide()
    end
end

-- The side of the class's icon: in one's own group, the level's square, as big,
-- fits under it.
local function classSize(own)
    return own and (ns.db.cellHeight - INNER_GAP) / 2 or RAID_CLASS_SIZE
end

-- The widths of a member's button and of its cell. The square that cures is taken
-- from the options' width, the class's icon and the squares that heal are added to it.
local function widthsOf(own)
    local width = own and ns.db.ownGroupWidth or ns.db.raidCellWidth
    local cures, heals = 0, 0
    if ns.isDruid then cures, heals = ns.partyCures.rooms(own, INNER_GAP) end
    return classSize(own) + INNER_GAP + width + heals, width - cures
end

-- The line of auras: at the bottom of the health, or bigger, in the middle of its
-- height, without the name. Not secure: in combat too.
local function sizeAuras(button)
    local clip, raised = button.aurasClip, isRaised(button)
    local scale = raised and COMBAT_AURA_SCALE or 1
    local point, y = "BOTTOMLEFT", INSET - 1
    if raised then point, y = "LEFT", 0 end
    clip:SetScale(scale)
    clip:ClearAllPoints()
    clip:SetPoint(point, button.health, point, (INSET - 1) / scale, y)
    clip:SetWidth(math.floor(button.auraRoom / (AURA_STEP * scale)) * AURA_STEP) -- no icon cut in two
end

-- A member's button, its class's icon, its cell and its pet's, under it.
local function sizeMember(button, height, width, cellWidth)
    local iconSize = classSize(button.own)
    local left = iconSize + INNER_GAP
    button:SetSize(width, height)
    button.classIcon:SetSize(iconSize, iconSize)
    button.levelSquare:SetSize(iconSize, iconSize)
    sizeCell(button, left, cellWidth)
    local x = left + cellWidth + INNER_GAP
    for _, square in ipairs(button.squares or {}) do
        if square:IsShown() then
            square:SetPoint("LEFT", x, 0)
            x = x + square:GetWidth() + INNER_GAP
        end
    end
    button.auraRoom = cellWidth - 2 * INSET - (button.own and STATUS_ROOM or 0)
    if button.swiftmend then -- druids: in the health, left of the percentage
        local side = height - POWER_HEIGHT - 1 - 2 * INNER_GAP
        button.swiftmend:SetSize(side, side)
        button.swiftmend:SetPoint("TOPRIGHT", button.squaresFrame, "TOPLEFT",
            left + cellWidth - STATUS_ROOM, -INNER_GAP)
        if button.swiftmend:IsShown() then button.auraRoom = button.auraRoom - side end
    end
    sizeAuras(button)
    local pet = button.pet
    pet:SetPoint("TOPLEFT", button, "BOTTOMLEFT", left, -INNER_GAP)
    pet:SetSize(cellWidth, PET_HEIGHT)
    sizeCell(pet, 0, cellWidth)
    pet.hasRoom = needsPetRoom(button)
    watch(pet, pet.hasRoom)
end

-- From the top of a member's cell to the next one's.
local function lineHeight(button)
    return button:GetHeight() + (button.pet.hasRoom and INNER_GAP + PET_HEIGHT or 0)
        + (button.own and OWN_SPACING or CELL_SPACING)
end

local function placeGroup(width)
    local y = 0
    for _, button in ipairs(groupCells) do
        button:SetPoint("TOPLEFT", 0, -y)
        y = y + lineHeight(button)
    end
    group:SetSize(width, y - OWN_SPACING)
    ns.bars.moveTo(group, ns.db.groupPosition)
end

-- The number, 1 to 8, of the group of the raid's member with this index.
local function raidGroup(index)
    local _, _, number = GetRaidRosterInfo(index)
    return number
end

local function ownRaidGroup()
    local index = read(UnitInRaid, "player")
    return index and read(raidGroup, index)
end

-- The raid's other groups, by number: their members' buttons. And how many they are.
-- The player's own group is already in its block, under its number too: its members'
-- buttons here hide, as those of nobody.
local function otherGroups()
    local ownGroup = ownRaidGroup()
    groupCells[1].groupText:SetText(ownGroup or "")
    local groups, count = {}, 0
    for i, button in ipairs(raidCells) do
        local number = UnitExists(button.unit) and read(raidGroup, i)
        if number and number ~= ownGroup then
            if not groups[number] then groups[number], count = {}, count + 1 end
            table.insert(groups[number], button)
        else
            watch(button, false)
        end
    end
    return groups, count
end

-- groups: the raid's others, one column per group under its number, in their order,
-- or one line per group (raidLines), as high as its highest cell, pet included.
-- oneGroup: there is one at most. The block is as big as its cells, and has room for
-- one group at least: its place while unlocked, out of a raid too.
local function placeRaid(groups, oneGroup, width, height)
    local inLines = ns.db.raidLines
    local left, top = 0, GROUP_HEIGHT -- the numbers' room
    if inLines then left, top = GROUP_WIDTH, 0 end
    local columnWidth = width + CELL_SPACING
    local right = left + (inLines and #UNITS or 1) * columnWidth
    local bottom = top + (inLines and 1 or #UNITS) * (height + CELL_SPACING)
    local x, y = left, top
    for number = 1, MAX_RAID_GROUPS do
        for i, button in ipairs(groups[number] or {}) do
            button:SetPoint("TOPLEFT", x, -y)
            watch(button, true)
            right, bottom = math.max(right, x + columnWidth), math.max(bottom, y + lineHeight(button))
            if inLines then x = x + columnWidth else y = y + lineHeight(button) end
            button.groupText:SetText(i == 1 and number or "")
            button.groupText:ClearAllPoints()
            if inLines then
                button.groupText:SetPoint("RIGHT", button, "LEFT", -GROUP_GAP, 0)
            else
                button.groupText:SetPoint("BOTTOM", button.cell, "TOP", 0, GROUP_GAP)
            end
        end
        if groups[number] then -- the next one starts under it, or beside it
            if inLines then x, y = left, bottom else x, y = right, top end
        end
    end
    raid:SetSize(right - CELL_SPACING, bottom - CELL_SPACING)
    if ns.db.raidPlace then
        ns.bars.moveTo(raid, ns.db.raidPlace)
        return
    end
    raid:ClearAllPoints()
    if oneGroup and group:GetTop() + ABOVE_GAP + raid:GetHeight() <= UIParent:GetHeight() then
        raid:SetPoint("BOTTOMLEFT", group, "TOPLEFT", 0, ABOVE_GAP) -- a raid of 10: just above the group
    else -- beside it, their first cells level, clear of the missing buffs' icons
        raid:SetPoint("TOPLEFT", group, "TOPRIGHT", CELL_GAP + (ns.missingBuffs.exist() and height or 0), top)
    end
end

-- The sizes and the places, on or off. Out of combat only: done again when combat
-- ends. But for the veils, not secure: hidden at once, as they cover the cells.
local function setUp()
    local unlocked = ns.bars.isUnlocked()
    if group and not unlocked then
        group.veil:Hide()
        raid.veil:Hide()
    end
    if InCombatLockdown() then return end
    if not group then create() end
    if IsInRaid() then
        for i = #raidCells + 1, GetNumGroupMembers() do raidCells[i] = createCell("raid" .. i, raid) end
    end

    local height = ns.db.cellHeight
    local groups, count = otherGroups()
    local oneGroup = count <= 1 -- a raid of 10
    if ns.isDruid then ns.partyCures.setUp(oneGroup) end -- their squares, sized
    ns.missingBuffs.setUp()
    for _, button in ipairs(cells) do
        if button.pet then sizeMember(button, height, widthsOf(button.own)) end
    end
    local width, cellWidth = widthsOf(true)
    placeGroup(width)
    if ns.isDruid then ns.partyCures.placeToggle(classSize(true) + INNER_GAP + cellWidth) end
    placeRaid(groups, oneGroup, (widthsOf(false)), height)

    group:SetShown(ns.db.groupFrames)
    raid:SetShown(ns.db.groupFrames) -- out of a raid, its cells are all hidden
    group.veil:SetShown(unlocked)
    raid.veil:SetShown(unlocked)
    forShown(renewCell)
end

-- The answers stay a while; who didn't answer isn't ready.
local function finishReadyCheck()
    forShown(function(button)
        if button.ready == "waiting" then button.ready = "notready" end
        updateStatusIcon(button)
    end)
    readyTimer = C_Timer.NewTimer(READY_CHECK_SHOWN, function()
        for _, button in ipairs(cells) do button.ready = nil end
        forShown(updateStatusIcon)
    end)
end

-- Just before its restrictions: the names go up, and the auras grow.
local function startCombat()
    inCombat = true
    for _, button in ipairs(groupCells) do
        sizeAuras(button)
        if button:IsVisible() then updateMember(button) end
    end
end

-- The player starts a cast, is hit during it (it takes longer), or ends it.
local function onCast()
    local _, _, _, from, to = UnitCastingInfo("player") -- never secret for the player
    casting = from ~= nil
    if casting then castTime:SetTimeSpan(from / 1000, to / 1000) end
    for _, button in ipairs(cells) do
        if button.cast then
            button.cast:SetShown(casting)
            if casting then button.cast.progress:SetTimerDuration(castTime) end
        end
    end
    forShown(updateCast)
end

-- PLAYER_REGEN_ENABLED: what waited for the end of combat, the blocks themselves
-- after a login in combat. GROUP_ROSTER_UPDATE, PLAYER_ENTERING_WORLD: who is in
-- the group, in combat too.
local function onEvent(_, event)
    if event == "PLAYER_REGEN_ENABLED" then inCombat = false end
    if event == "PLAYER_REGEN_DISABLED" then
        startCombat()
    elseif event == "READY_CHECK_FINISHED" then
        finishReadyCheck()
    elseif GROUP_EVENTS[event] then
        if event == "READY_CHECK" and readyTimer then readyTimer:Cancel() end -- the last one's answers
        forShown(GROUP_EVENTS[event])
    elseif InCombatLockdown() then
        forShown(renewCell)
    else
        setUp()
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua, Options.lua, PartyCures.lua and MissingBuffs.lua
---------------------------------------------------------------------------

-- The options changed, or /inst reset the places, or a spell was learned.
groupFrames.applySettings = setUp

-- /inst diag: whether the blocks are on, and the player's own group in a raid.
function groupFrames.diagnose()
    ns.print("Group frames: " .. (not ns.db.groupFrames and "OFF in the options"
        or not group and "waiting for the end of combat" or "shown"))
    ns.print("Raid: " .. (not IsInRaid() and "not in one" or "own group " .. tostring(ownRaidGroup())))
end

function groupFrames.init()
    ns.bars.onUnlockedChanged(setUp)
    setUp()
    C_Timer.NewTicker(UPDATE_INTERVAL, function() forShown(checkCell) end)
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    for event in pairs(GROUP_EVENTS) do events:RegisterEvent(event) end
    for _, event in ipairs({ "READY_CHECK_FINISHED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
                             "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do
        events:RegisterEvent(event)
    end
    local casts = CreateFrame("Frame")
    casts:SetScript("OnEvent", onCast)
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_STOP" }) do
        casts:RegisterUnitEvent(event, "player")
    end
end
