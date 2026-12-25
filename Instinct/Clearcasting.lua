-- Clearcasting ("Idées claires"), the buff that Omen of Clarity ("Augure de
-- clarté") procs, shown on the resource bars (Bars.lua): while it is up, the
-- power bar turns light blue and an icon left of the bars shows the remaining
-- time. Each new proc makes the icon pulse and plays a sound.
--
-- In combat, the game hides auras from addons and the combat log is closed to
-- them. But spell costs are never secret, and the buff makes the next spell
-- free: the buff is up while Healing Touch costs nothing. Costs change without
-- an event of their own, so they are checked every 0.1 s.
-- Checked in game: the aura APIs and the spell alerts
-- (SPELL_ACTIVATION_OVERLAY_SHOW) never see the buff in combat; the cost does.
local _, ns = ...
local isSecret, read = ns.isSecret, ns.read

-- Omen of Clarity: a passive learned at level 20, ~2 procs a minute (spells and
-- melee hits, 10 s at least between two procs). IDs from Wowhead's WoW Forever data.
local OMEN_OF_CLARITY = 16864
local CLEARCASTING = 16870 -- the buff, for its icon
-- Spells the buff makes free (not Wrath: the buff doesn't apply to it). The
-- first one the player knows is the probe: its cost drops to 0 while the buff is up.
local PROBE_SPELLS = { 5185, 774, 8921 } -- Healing Touch, Rejuvenation, Moonfire
local DURATION = 15 -- seconds, the buff's duration
local POWER_COLOR = { r = 0.45, g = 0.85, b = 1 } -- light blue power bar while the buff is up
local DEFAULT_ICON = "Interface\\Icons\\Spell_Shadow_ManaBurn" -- Clearcasting's icon

local clearcasting = {}
ns.clearcasting = clearcasting

local icon -- the icon frame, built by init()
local probe -- the spell of PROBE_SPELLS whose cost is watched, set by init()
local lastCost -- for /inst diag: the probe's cost is logged when it changes
local testUntil = 0 -- GetTime() at which a /inst test ends
local active = false -- the buff is up

local function log(text)
    if ns.diag then ns.print(text) end
end

-- The probe spell's total cost now (0 while the buff is up), or nil if unknown.
local function probeCost()
    local costs = read(C_Spell.GetSpellPowerCost, probe)
    -- An empty list would read as free: unknown rather than a false proc.
    if type(costs) ~= "table" or #costs == 0 then return nil end
    local total = 0
    for _, info in ipairs(costs) do
        if isSecret(info.cost) then return nil end
        total = total + info.cost
    end
    return total
end

local function update()
    local cost = probeCost()
    if cost ~= lastCost then
        log(("%s cost: %s"):format(tostring(read(C_Spell.GetSpellName, probe)), tostring(cost)))
        lastCost = cost
    end
    local now = cost == 0 or GetTime() < testUntil

    if now and not active then
        log(cost == 0 and "proc" or "test")
        icon.cooldown:SetCooldown(GetTime(), DURATION)
        icon:Show()
        icon.pulse:Play()
        ns.bars.setPowerColorOverride(POWER_COLOR)
        if ns.db.sound and SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3 then
            PlaySound(SOUNDKIT.ALARM_CLOCK_WARNING_3)
        end
    elseif active and not now then
        log("buff gone")
        icon:Hide()
        ns.bars.setPowerColorOverride(nil)
    end
    active = now
end

-- A square as high as both bars, left of them.
local function createIcon()
    local bars = ns.bars.frame
    local size = bars:GetHeight()
    local frame = CreateFrame("Frame", "InstinctClearcasting", bars)
    frame:SetSize(size, size)
    bars:HookScript("OnSizeChanged", function(_, _, height) frame:SetSize(height, height) end) -- options
    frame:SetPoint("RIGHT", bars, "LEFT", -8, 0)
    frame:Hide()
    ns.bars.addBorder(frame)

    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints()
    texture:SetTexture(read(C_Spell.GetSpellTexture, CLEARCASTING) or DEFAULT_ICON)
    texture:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- crops the icon's own border

    local cooldown = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(false)
    frame.cooldown = cooldown

    -- Pulse on each new proc.
    local pulse = frame:CreateAnimationGroup()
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
    frame.pulse = pulse

    return frame
end

---------------------------------------------------------------------------
-- Called by Core.lua
---------------------------------------------------------------------------

-- Shows a fake proc for the buff's duration.
function clearcasting.test()
    testUntil = GetTime() + DURATION
    update()
end

-- Prints whether Omen of Clarity is learned and the probe's cost now.
function clearcasting.diagnose()
    local known = read(C_SpellBook.IsSpellKnown, OMEN_OF_CLARITY)
    ns.print(("%s (%d): %s"):format(tostring(read(C_Spell.GetSpellName, OMEN_OF_CLARITY)), OMEN_OF_CLARITY,
        known == true and "learned" or known == false and "NOT LEARNED (druid trainer, level 20)" or "unknown"))
    ns.print(("%s (%d) cost: %s (0 while the buff is up)"):format(tostring(read(C_Spell.GetSpellName, probe)),
        probe, tostring(probeCost())))
end

function clearcasting.init()
    probe = PROBE_SPELLS[1]
    for _, spellID in ipairs(PROBE_SPELLS) do
        if read(C_SpellBook.IsSpellKnown, spellID) then
            probe = spellID
            break
        end
    end
    icon = createIcon()
    C_Timer.NewTicker(0.1, update)
end
