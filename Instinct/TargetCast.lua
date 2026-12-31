-- What the target casts: the spell's icon, its name, and a bar that fills until the
-- spell goes off, or empties while the target channels it. Grey when it can't be
-- interrupted. Under the first line of the player's auras on the target
-- (TargetAuras.lua), as wide as the target's bar.
--
-- All this is secret, but for the player's own casts: the game's widgets take it as it
-- is. The bar goes from the cast's start to its end, and the time now is its value.
-- Its instant spells don't show, as on Blizzard's cast bars.
local _, ns = ...

local GAP = 4 -- between the icon and the bar
local INSET = 5 -- from the bar's sides to the name
local CAST_COLOR = CreateColor(0.85, 0.5, 0.1) -- orange: no reaction has it
local LOCKED_COLOR = CreateColor(0.5, 0.5, 0.5) -- can't be interrupted
local EMPTY_COLOR = CreateColor(0.1, 0.1, 0.1) -- as the other bars'

local targetCast = {}
ns.targetCast = targetCast

local cast

-- A secret can't be compared, not even with nil, but it is there.
local function isThere(value)
    return ns.isSecret(value) or value ~= nil
end

-- Whether it is a channel, the spell's name and icon, its start and its end, whether it
-- can't be interrupted. No name: nothing is cast.
local function targetCasting()
    local _, name, icon, startTime, endTime, _, _, locked = UnitCastingInfo("target")
    if isThere(name) then return false, name, icon, startTime, endTime, locked end
    _, name, icon, startTime, endTime, _, locked = UnitChannelInfo("target")
    return true, name, icon, startTime, endTime, locked
end

local function update()
    cast:Hide()
    if not ns.db.targetCast then return end
    local isChannel, name, icon, startTime, endTime, locked = targetCasting()
    if not isThere(name) then return end
    cast.icon:SetTexture(icon)
    cast.nameText:SetText(name)
    cast.bar:SetMinMaxValues(startTime, endTime)
    -- The time left of a channel is what the bar's fill hasn't covered yet.
    local lit, empty = cast.bar:GetStatusBarTexture(), cast.bar.background
    if isChannel then lit, empty = empty, lit end
    if not ns.isSecret(locked) then locked = locked == true end
    lit:SetVertexColorFromBoolean(locked, LOCKED_COLOR, CAST_COLOR)
    empty:SetVertexColor(EMPTY_COLOR:GetRGB())
    cast:Show()
end

-- As high as the player's bars.
local function place()
    local bar, height = ns.bars.target, ns.db.barHeight
    cast:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -ns.targetAuras.ownHeight())
    cast:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -ns.targetAuras.ownHeight())
    cast:SetHeight(height)
    cast.iconFrame:SetSize(height, height)
    ns.bars.setFont(cast.nameText, ns.db.fontSize)
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- The option changed. Nothing here is secure: in combat too.
targetCast.applySettings = update

function targetCast.init()
    cast = CreateFrame("Frame", "InstinctTargetCast", ns.bars.target) -- hides with it, with its opacity
    cast:Hide()
    cast.iconFrame = CreateFrame("Frame", nil, cast)
    cast.iconFrame:SetPoint("LEFT")
    cast.icon = ns.bars.addIcon(cast.iconFrame)
    cast.bar = ns.bars.createFlatBar(cast)
    cast.bar:SetPoint("TOPLEFT", cast.iconFrame, "TOPRIGHT", GAP, 0)
    cast.bar:SetPoint("BOTTOMRIGHT")
    cast.bar.background:SetColorTexture(1, 1, 1, 1) -- white: update colors it
    cast.nameText = cast.bar.texts:CreateFontString(nil, "OVERLAY")
    cast.nameText:SetPoint("LEFT", INSET, 0)
    cast.nameText:SetPoint("RIGHT", -INSET, 0)
    cast.nameText:SetJustifyH("LEFT")
    cast.nameText:SetWordWrap(false) -- one line, cut short
    place()
    ns.bars.onSettingsApplied(place)

    cast:SetScript("OnUpdate", function() cast.bar:SetValue(GetTime() * 1000) end) -- while it shows only
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", update)
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    for _, event in ipairs({ "START", "DELAYED", "STOP", "FAILED", "INTERRUPTED", "CHANNEL_START", "CHANNEL_UPDATE",
                             "CHANNEL_STOP", "INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }) do
        events:RegisterUnitEvent("UNIT_SPELLCAST_" .. event, "target")
    end
end
