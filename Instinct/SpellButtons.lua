-- A left click on a bar casts a druid spell on oneself (the game leaves cat or
-- bear form itself if the spell needs it):
--   Barkskin ("Écorce", level 44) on the health bar, the bars' top row;
--   Innervate ("Innervation", level 40) on the mana's: the power bar, or the
--   mana bar in cat and bear forms, which takes its row (Bars.lua): the bars'
--   bottom row in every form.
-- Each one is a button over its bar, which shows through it, lit under the
-- mouse. It is on once its spell is known, while the bars all show: not while
-- they are hidden at rest, so that nothing invisible catches clicks under the
-- character, nor while they are unlocked to be moved. Right clicks go through
-- it to the world (camera, interacting).
-- While Innervate is ready and mana is under 15%, a golden border lines the
-- mana's row: a click there casts it.
--
-- A button that casts a spell is a secure button: in combat, the game lets
-- addons neither show, hide, move nor resize it. So the buttons are set up out
-- of combat: they turn on as combat starts (PLAYER_REGEN_DISABLED comes just
-- before the restrictions), and the bars all show in combat. The border isn't
-- secure: it follows in combat too. Mana is secret, so the game turns it into
-- the border's opacity through a curve; whether a spell is on cooldown is never
-- secret. But the game tells whether it is the global cooldown only during
-- SPELL_UPDATE_COOLDOWN (nil otherwise): the border keeps what it said last.
local _, ns = ...
local read = ns.read

local LOW_MANA = 0.15
local LOW_MANA_SHOWN = ns.createCurve({ { 0, 1 }, { LOW_MANA - 0.0001, 1 }, { LOW_MANA, 0 }, { 1, 0 } })
local BORDER_COLOR = { r = 1, g = 0.82, b = 0 } -- the gold of the game's proc glows
local BORDER_SIZE = 2
local BORDER_GAP = 1 -- the bar's own black border, which stays inside it

-- side: the bars' row the button covers.
local SPELLS = {
    { id = 22812, level = 44, frameName = "InstinctBarkskinOnHealth", side = "TOP", barName = "health bar" },
    { id = 29166, level = 40, frameName = "InstinctInnervateOnMana", side = "BOTTOM", barName = "mana bar" },
}

local spellButtons = {}
ns.spellButtons = spellButtons

local INNERVATE = SPELLS[2]

local buttons -- created out of combat, in the order of SPELLS
local readyBorder -- around the mana's row while Innervate is ready
local innervateReady = false -- off cooldown, as the game said last

local function known(spell)
    return read(IsPlayerSpell, spell.id) == true
end

-- On once known, while the bars all show and stay in place. Out of combat only.
local function updateShown()
    if InCombatLockdown() then return end
    local active = ns.bars.allShown() and not ns.bars.isUnlocked()
    for _, button in ipairs(buttons) do
        button:SetShown(active and known(button.spell))
    end
end

-- As high as a bar (its height follows the options). Out of combat only: done
-- again when combat ends.
local function setUp()
    if InCombatLockdown() then return end
    for _, button in ipairs(buttons) do
        button:SetHeight(ns.db.barHeight)
    end
    updateShown()
end

-- Over its row of the bars. Not a child of the bars: they would become secure
-- too, and could no longer change in combat.
local function createButton(spell)
    local bars = ns.bars.frame
    local button = CreateFrame("Button", spell.frameName, UIParent, "SecureActionButtonTemplate")
    button:SetPoint(spell.side .. "LEFT", bars, spell.side .. "LEFT")
    button:SetPoint(spell.side .. "RIGHT", bars, spell.side .. "RIGHT")
    button:SetFrameLevel(bars:GetFrameLevel() + 20) -- its light over the bar's texts
    -- The game casts on the press or on the release, as its option "Cast on
    -- key down" says (CVar ActionButtonUseKeyDown, on by default): both are
    -- needed, the release alone casts nothing while it is on.
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetPassThroughButtons("RightButton")
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", spell.id)
    button:SetAttribute("unit", "player")
    button.spell = spell

    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.15)
    return button
end

-- A line along one edge of the border.
local function addEdge(frame, point1, point2, width, height)
    local edge = frame:CreateTexture(nil, "OVERLAY")
    edge:SetPoint(point1)
    edge:SetPoint(point2)
    if width then edge:SetWidth(width) else edge:SetHeight(height) end
    edge:SetColorTexture(BORDER_COLOR.r, BORDER_COLOR.g, BORDER_COLOR.b, 1)
end

-- Around the bars' bottom row, outside its black border. A child of the bars,
-- which stay free to change in combat: it isn't secure.
local function createReadyBorder()
    local bars = ns.bars.frame
    local out = BORDER_GAP + BORDER_SIZE
    local border = CreateFrame("Frame", "InstinctInnervateReady", bars)
    border:SetPoint("BOTTOMLEFT", bars, "BOTTOMLEFT", -out, -out)
    border:SetPoint("BOTTOMRIGHT", bars, "BOTTOMRIGHT", out, -out)
    addEdge(border, "TOPLEFT", "TOPRIGHT", nil, BORDER_SIZE)
    addEdge(border, "BOTTOMLEFT", "BOTTOMRIGHT", nil, BORDER_SIZE)
    addEdge(border, "TOPLEFT", "BOTTOMLEFT", BORDER_SIZE, nil)
    addEdge(border, "TOPRIGHT", "BOTTOMRIGHT", BORDER_SIZE, nil)
    return border
end

-- As high as a bar and its two edges (the options' height).
local function sizeReadyBorder()
    readyBorder:SetHeight(ns.db.barHeight + 2 * (BORDER_GAP + BORDER_SIZE))
end

-- Shown while Innervate is known and off cooldown (the global cooldown alone
-- doesn't count), as opaque as the game says from the mana: only under 15%.
-- A cooldown on its end is seen at once; whether a cooldown is the global one
-- only during SPELL_UPDATE_COOLDOWN.
local function updateReadyBorder(event)
    local cooldown = read(C_Spell.GetSpellCooldown, INNERVATE.id)
    if not (cooldown and cooldown.isActive) then
        innervateReady = true
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        innervateReady = cooldown.isOnGCD == true
    end
    readyBorder:SetShown(known(INNERVATE) and innervateReady)
    readyBorder:SetAlpha(UnitPowerPercent("player", Enum.PowerType.Mana, false, LOW_MANA_SHOWN))
end

local function create()
    buttons = {}
    for _, spell in ipairs(SPELLS) do
        buttons[#buttons + 1] = createButton(spell)
    end
    ns.bars.onVisibilityChanged = updateShown -- hidden at rest, unlocked
    ns.bars.frame:HookScript("OnSizeChanged", setUp) -- options
    setUp()
end

-- PLAYER_REGEN_ENABLED: what waited for the end of combat, the buttons
-- themselves after a login in combat. SPELLS_CHANGED: a spell learned.
-- SPELL_UPDATE_COOLDOWN, UNIT_POWER_FREQUENT, UNIT_MAXPOWER: Innervate's border.
local function onEvent(_, event, unit, powerToken)
    if unit == "player" and powerToken ~= "MANA" then return end -- another power
    updateReadyBorder(event)
    if (event == "PLAYER_REGEN_ENABLED" or event == "SPELLS_CHANGED") and not InCombatLockdown() then
        if buttons then setUp() else create() end
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua
---------------------------------------------------------------------------

-- /inst diag: whether each spell is known, and whether its bar casts it.
function spellButtons.diagnose()
    ns.print("bar clicks cast on the " .. (GetCVarBool("ActionButtonUseKeyDown") and "press" or "release"))
    for i, spell in ipairs(SPELLS) do
        local isKnown = read(IsPlayerSpell, spell.id)
        local button = buttons and buttons[i]
        ns.print(("%s (%d): %s, on the %s: %s"):format(tostring(read(C_Spell.GetSpellName, spell.id)), spell.id,
            isKnown == true and "known"
                or isKnown == false and ("NOT KNOWN (druid trainer, level %d)"):format(spell.level)
                or "unknown",
            spell.barName,
            not button and "waiting for the end of combat"
                or button:IsShown() and "active" or "off (bars hidden at rest, or unlocked)"))
    end
    local cooldown = read(C_Spell.GetSpellCooldown, INNERVATE.id)
    ns.print("Innervate's border (under 15% mana): " .. (not known(INNERVATE) and "not known"
        or readyBorder:IsShown() and "ready" or "on cooldown")
        .. (cooldown and (", cooldown active: %s"):format(tostring(cooldown.isActive)) or ", no cooldown info"))
end

function spellButtons.init()
    readyBorder = createReadyBorder() -- not secure: in combat too
    sizeReadyBorder()
    ns.bars.frame:HookScript("OnSizeChanged", sizeReadyBorder) -- options, in combat too
    updateReadyBorder()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("SPELLS_CHANGED") -- a spell learned
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    events:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    if not InCombatLockdown() then create() end
end
