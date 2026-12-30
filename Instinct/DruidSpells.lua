-- Barkskin ("Écorce", level 44) and Innervate ("Innervation", level 40) on the
-- bars, whatever a click on them uses (BarClicks.lua):
--   while the spell's buff is up on oneself, its icon stays in the middle of its
--   bar, blinking, its time left on its left: Barkskin's on the health bar,
--   Innervate's on the mana's. Hidden with the bar at rest;
--   while Innervate is ready and mana is under 15% (the options' threshold), a
--   golden border lines the mana's row.
--
-- Nothing here is secure: it all follows in combat too. Mana is secret, so the
-- game turns it into the border's opacity through a curve. Auras are secret in
-- combat: Blizzard's aura container (as for the target's auras) reads the buff
-- itself, shows its icon, writes its time left and plays its blinking.
local _, ns = ...
local read = ns.read

local BORDER_COLOR = { r = 1, g = 0.82, b = 0 } -- the gold of the game's proc glows
local INNERVATE = 29166

-- side: the bars' row of its icon. The buff has the spell's ID.
local SPELLS = {
    { id = 22812, frameName = "InstinctBarkskinActive", side = "TOP" },
    { id = INNERVATE, frameName = "InstinctInnervateActive", side = "BOTTOM" },
}
local TIME_LEFT_GAP = 5 -- between the icon and its time left, past the icon's border
local ACTIVE_LEVEL = 15 -- over the bars' texts, under the light and icon of the clicks' buttons

local druidSpells = {}
ns.druidSpells = druidSpells

local readyBorder -- around the mana's row while Innervate is ready
local lowManaShown -- the border's opacity: a curve from the options' threshold
local innervateReady -- off cooldown

-- Around the bars' bottom row, outside its black border. A child of the bars,
-- which stay free to change in combat.
local function createReadyBorder()
    local bars = ns.bars.frame
    local out = ns.bars.OUTLINE_WIDTH
    local border = CreateFrame("Frame", "InstinctInnervateReady", bars)
    border:SetPoint("BOTTOMLEFT", bars, "BOTTOMLEFT", -out, -out)
    border:SetPoint("BOTTOMRIGHT", bars, "BOTTOMRIGHT", out, -out)
    ns.bars.addOutline(border, BORDER_COLOR)
    return border
end

-- The spell's icon and its time left while its buff is up: the game shows them,
-- writes the time and plays the blinking. Under the mouse, the button's icon
-- covers it, with a cooldown on its right (BarClicks.lua). The icon fills its
-- place (spell.place): the game sizes the container to its groups' icons, 1 px
-- without any.
local function createActiveIcon(spell)
    local bars = ns.bars.frame
    local place = CreateFrame("Frame", nil, bars)
    place:SetPoint(spell.side, bars, spell.side)
    spell.place = place
    local container = CreateFrame("AuraContainer", spell.frameName, bars, "CustomAuraContainerTemplate")
    container:SetAllPoints(place)
    container:SetFrameLevel(bars:GetFrameLevel() + ACTIVE_LEVEL)
    container:SetUnit("player")
    ns.bars.fadeWithRow(container, spell.side) -- hidden at rest with its bar, its time left too
    container:AddAuraSlot("active", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [spell.id] = true } },
        initializeFrame = function(button)
            button:SetAllPoints(place)
            local picture = CreateFrame("Frame", nil, button) -- the icon and its border, which blink
            picture:SetAllPoints()
            button:SetIcon(ns.bars.addIcon(picture))
            local timeLeft = button:CreateFontString(nil, "OVERLAY") -- doesn't blink: readable
            timeLeft:SetPoint("RIGHT", button, "LEFT", -TIME_LEFT_GAP, 0)
            ns.bars.setFont(timeLeft, ns.db.fontSize)
            button:SetDurationText(timeLeft)
            spell.timeLeft = timeLeft
            ns.bars.addBlink(button, picture)
        end,
    })
end

-- What follows the bars' height (the options): the border, as high as a bar
-- and its two edges, and the active spells' icons, as high as a bar.
local function fitBars()
    local height = ns.db.barHeight
    readyBorder:SetHeight(height + 2 * ns.bars.OUTLINE_WIDTH)
    for _, spell in ipairs(SPELLS) do spell.place:SetSize(height, height) end
end

-- The buffs' time left in the bars' text size. The game denies the addon its
-- aura icons while auras are secret: done again when combat ends.
local function updateFonts()
    for _, spell in ipairs(SPELLS) do pcall(ns.bars.setFont, spell.timeLeft, ns.db.fontSize) end
end

-- Shown while Innervate is known and off cooldown, as opaque as the game says
-- from the mana: only under the options' threshold.
local function updateReadyBorder(event)
    innervateReady = ns.isSpellReady(INNERVATE, event, innervateReady)
    readyBorder:SetShown(ns.isKnown(INNERVATE) == true and innervateReady == true)
    readyBorder:SetAlpha(UnitPowerPercent("player", Enum.PowerType.Mana, false, lowManaShown))
end

local function onEvent(_, event, unit, powerToken)
    if unit == "player" and powerToken ~= "MANA" then return end -- another power
    updateReadyBorder(event)
    if event == "PLAYER_REGEN_ENABLED" then updateFonts() end
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- /inst diag
function druidSpells.diagnose()
    local cooldown = read(C_Spell.GetSpellCooldown, INNERVATE)
    ns.print(("Innervate's border (under %d%% mana): "):format(ns.db.innervateMana)
        .. (ns.isKnown(INNERVATE) ~= true and "not known" or readyBorder:IsShown() and "ready" or "on cooldown")
        .. (cooldown and (", cooldown active: %s"):format(tostring(cooldown.isActive)) or ", no cooldown info"))
end

-- The options changed: the bars' text size, the border's threshold.
function druidSpells.applySettings()
    lowManaShown = ns.createLowCurve(ns.db.innervateMana / 100)
    updateReadyBorder()
    updateFonts()
end

function druidSpells.init()
    readyBorder = createReadyBorder()
    for _, spell in ipairs(SPELLS) do createActiveIcon(spell) end
    fitBars()
    ns.bars.frame:HookScript("OnSizeChanged", fitBars) -- the options
    druidSpells.applySettings()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("SPELLS_CHANGED") -- a spell learned
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    events:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
end
