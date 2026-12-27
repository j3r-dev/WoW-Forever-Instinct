-- Proc alerts on the resource bars (Bars.lua), for the buffs the addon detects
-- itself (Clearcasting.lua, Eclipse.lua): while one is up, its icon shows left
-- of the bars, the power bar takes its color (the bar showing mana, for a
-- mana-only proc) and the bars stay shown. Each new proc makes its icon pulse
-- and plays its sound (unless /inst sound turned it off). The icons are as high
-- as the bars: the first one shown next to them, the next ones further left.
-- With two procs up, a bar takes the latest one's color.
local _, ns = ...

local ICON_GAP = 8 -- between the bars and the first icon
local ICON_SPACING = 4 -- between two icons
local CROP = 0.08 -- of each edge of an icon: its own border

local procs = {}
ns.procs = procs

local icons = {} -- in the order of their creation

-- The icons shown, one after the other, from the bars leftwards.
local function place()
    local anchor, gap = ns.bars.frame, ICON_GAP
    for _, icon in ipairs(icons) do
        if icon:IsShown() then
            icon:ClearAllPoints()
            icon:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
            anchor, gap = icon, ICON_SPACING
        end
    end
end

local function createPulse(icon)
    local pulse = icon:CreateAnimationGroup()
    local grow = pulse:CreateAnimation("Scale")
    grow:SetScaleFrom(1, 1)
    grow:SetScaleTo(1.5, 1.5)
    grow:SetDuration(0.12)
    grow:SetOrder(1)
    local shrink = pulse:CreateAnimation("Scale")
    shrink:SetScaleFrom(1.5, 1.5)
    shrink:SetScaleTo(1, 1)
    shrink:SetDuration(0.12)
    shrink:SetOrder(2)
    return pulse
end

---------------------------------------------------------------------------
-- Called by Clearcasting.lua and Eclipse.lua
---------------------------------------------------------------------------

-- A hidden icon. name: its frame's global name; texture: its picture; color:
-- the power bar's while it shows; sound: the SOUNDKIT key played as it shows;
-- manaOnly: the color for the bar showing mana only, never energy nor rage.
function procs.createIcon(name, texture, color, sound, manaOnly)
    local bars = ns.bars.frame
    local icon = CreateFrame("Frame", name, bars)
    icon:SetSize(bars:GetHeight(), bars:GetHeight())
    bars:HookScript("OnSizeChanged", function(_, _, height) icon:SetSize(height, height) end) -- options
    icon:SetPoint("RIGHT", bars, "LEFT", -ICON_GAP, 0)
    icon:Hide()
    ns.bars.addBorder(icon)
    icon.color, icon.sound, icon.manaOnly = color, sound, manaOnly

    local picture = icon:CreateTexture(nil, "ARTWORK")
    picture:SetAllPoints()
    picture:SetTexture(texture)
    picture:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)

    local cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(false)
    icon.cooldown = cooldown

    icon.pulse = createPulse(icon)
    icons[#icons + 1] = icon
    return icon
end

-- A new proc. duration: the seconds of its countdown, nil when its time left
-- isn't known (no countdown).
function procs.show(icon, duration)
    if duration then icon.cooldown:SetCooldown(GetTime(), duration) else icon.cooldown:Clear() end
    icon:Show()
    place()
    icon.pulse:Play()
    ns.bars.setPowerColorOverride(icon, icon.color, icon.manaOnly)
    local sound = SOUNDKIT and SOUNDKIT[icon.sound]
    if ns.db.sound and sound then PlaySound(sound) end
end

-- The proc is over.
function procs.hide(icon)
    icon:Hide()
    place()
    ns.bars.setPowerColorOverride(icon, nil)
end
