-- A left click on a bar casts a druid spell on oneself (the game leaves cat or
-- bear form itself if the spell needs it):
--   Barkskin ("Écorce", level 44) on the health bar, the bars' top row;
--   Innervate ("Innervation", level 40) on the mana's: the power bar, or the
--   mana bar in cat and bear forms, which takes its row (Bars.lua): the bars'
--   bottom row in every form.
-- Each one is a button over its bar, which shows through it. Under the mouse,
-- the bar lights up and the spell's icon shows in its middle: what a click
-- casts; while the spell is on cooldown, the icon is grey and its time left
-- shows right of it. It is on once its spell is known, unless the options turn
-- the clicks off, while the bars all show: not while they are hidden at rest,
-- so that nothing invisible catches clicks under the character, nor while they
-- are unlocked to be moved. Right clicks go through it to the world (camera,
-- interacting).
-- While Innervate is ready and mana is under 15% (the options' threshold), a
-- golden border lines the mana's row: a click there casts it.
-- While the spell's buff is up on oneself, its icon stays in the middle of its
-- bar, blinking, its time left on its left: with the clicks or without, hidden
-- with the bar at rest.
--
-- A button that casts a spell is a secure button: in combat, the game lets
-- addons neither show, hide, move nor resize it. So the buttons are set up out
-- of combat: they turn on as combat starts (PLAYER_REGEN_DISABLED comes just
-- before the restrictions), and the bars all show in combat. The border isn't
-- secure: it follows in combat too. Mana is secret, so the game turns it into
-- the border's opacity through a curve; whether a spell is on cooldown is never
-- secret. But the game tells whether it is the global cooldown only during
-- SPELL_UPDATE_COOLDOWN (nil otherwise): the border keeps what it said last.
-- The time left may be secret: the game writes it itself (a duration text
-- binding). Auras are secret in combat: Blizzard's aura container (as for the
-- target's auras) reads the buff itself, shows its icon, writes its time left
-- and plays its blinking.
local _, ns = ...
local read = ns.read

local BORDER_COLOR = { r = 1, g = 0.82, b = 0 } -- the gold of the game's proc glows

-- side: the bars' row the button covers. icon: if the game doesn't give the
-- spell's. The buff has the spell's ID.
local SPELLS = {
    { id = 22812, level = 44, frameName = "InstinctBarkskinOnHealth", activeName = "InstinctBarkskinActive",
      side = "TOP", barName = "health bar", icon = "Interface\\Icons\\Spell_Nature_StoneClawTotem" },
    { id = 29166, level = 40, frameName = "InstinctInnervateOnMana", activeName = "InstinctInnervateActive",
      side = "BOTTOM", barName = "mana bar", icon = "Interface\\Icons\\Spell_Nature_Lightning" },
}
local ICON_CROP = 0.08 -- of each edge of the spell's icon: its own border
local TIME_LEFT_GAP = 4 -- between the spell's icon and its time left
local BUTTON_LEVEL = 20 -- above the bars: the button's light over their texts
local ACTIVE_LEVEL = 15 -- the active spell's icon: over the bars' texts, under the button's light and icon
local BLINK_ALPHA = 0.3 -- the active spell's icon blinks down to this opacity
local BLINK_DURATION = 0.5 -- seconds, each way

local spellButtons = {}
ns.spellButtons = spellButtons

local INNERVATE = SPELLS[2]

local buttons -- created out of combat, in the order of SPELLS
local readyBorder -- around the mana's row while Innervate is ready
local lowManaShown -- the border's opacity: a curve from the options' threshold

local function known(spell)
    return read(IsPlayerSpell, spell.id) == true
end

-- On once known, unless the options turn the clicks off, while the bars all
-- show and stay in place. Out of combat only.
local function updateShown()
    if InCombatLockdown() then return end
    local active = ns.db.spellClicks and ns.bars.allShown() and not ns.bars.isUnlocked()
    for _, button in ipairs(buttons) do
        button:SetShown(active and known(button.spell))
    end
end

-- As high as a bar, its spell's icon too, its time left in the bars' text
-- size, the buff's too: they follow the options. Out of combat only: done
-- again when combat ends.
local function setUp()
    if InCombatLockdown() then return end
    local height = ns.db.barHeight
    for _, button in ipairs(buttons) do
        button:SetHeight(height)
        button.icon:SetSize(height, height)
        button.iconBorder:SetSize(height + 2, height + 2)
        ns.bars.setFont(button.timeLeft, ns.db.fontSize)
    end
    -- The game denies the addon its aura icons while auras are secret: the
    -- buff's time left then keeps its size, until the end of combat.
    for _, spell in ipairs(SPELLS) do pcall(ns.bars.setFont, spell.activeTimeLeft, ns.db.fontSize) end
    updateShown()
end

-- Whether each spell is off cooldown (the global cooldown alone doesn't count),
-- as the game said last: a cooldown on its end is seen at once, whether a
-- cooldown is the global one only during SPELL_UPDATE_COOLDOWN. Then the icons
-- under the mouse: grey while on cooldown, with the time left the game writes.
local function updateCooldowns(event)
    for i, spell in ipairs(SPELLS) do
        local cooldown = read(C_Spell.GetSpellCooldown, spell.id)
        if not (cooldown and cooldown.isActive) then
            spell.ready = true
        elseif event == "SPELL_UPDATE_COOLDOWN" then
            spell.ready = cooldown.isOnGCD == true
        end
        local button = buttons and buttons[i]
        if button then
            button.icon:SetDesaturated(not spell.ready)
            local duration = C_Spell.GetSpellCooldownDuration(spell.id, true) -- without the global cooldown
            if duration then button.timeLeftBinding:SetDuration(duration) end
        end
    end
end

-- The time left's format: the game's for auras ("57 m", "8 s"), from its aura
-- container (TargetAuras.lua uses it too).
local function timeLeftFormatter()
    local inbound = AuraContainerInbound
    return inbound and inbound.GetDefaultAuraDurationFormatter() or C_StringUtil.CreateSecondsFormatter()
end

-- Over its row of the bars. Not a child of the bars: they would become secure
-- too, and could no longer change in combat.
local function createButton(spell)
    local bars = ns.bars.frame
    local button = CreateFrame("Button", spell.frameName, UIParent, "SecureActionButtonTemplate")
    button:SetPoint(spell.side .. "LEFT", bars, spell.side .. "LEFT")
    button:SetPoint(spell.side .. "RIGHT", bars, spell.side .. "RIGHT")
    button:SetFrameLevel(bars:GetFrameLevel() + BUTTON_LEVEL)
    -- The game casts on the press or on the release, as its option "Cast on
    -- key down" says (CVar ActionButtonUseKeyDown, on by default): both are
    -- needed, the release alone casts nothing while it is on.
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetPassThroughButtons("RightButton")
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", spell.id)
    button:SetAttribute("unit", "player")
    button.spell = spell

    -- Under the mouse (the game shows its HIGHLIGHT layer, in combat too): the
    -- bar lights up, its spell's icon in the middle, with a thin black border.
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.15)
    button.iconBorder = button:CreateTexture(nil, "HIGHLIGHT", nil, 1)
    button.iconBorder:SetPoint("CENTER")
    button.iconBorder:SetColorTexture(0, 0, 0, 1)
    button.icon = button:CreateTexture(nil, "HIGHLIGHT", nil, 2)
    button.icon:SetPoint("CENTER")
    button.icon:SetTexture(read(C_Spell.GetSpellTexture, spell.id) or spell.icon)
    button.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    -- Right of the icon, its cooldown's time left; nothing once it's over.
    button.timeLeft = button:CreateFontString(nil, "HIGHLIGHT")
    button.timeLeft:SetPoint("LEFT", button.iconBorder, "RIGHT", TIME_LEFT_GAP, 0)
    local binding = C_DurationUtil.CreateDurationTextBinding()
    binding:SetFontString(button.timeLeft)
    binding:SetFormatter(timeLeftFormatter())
    binding:SetZeroDurationText("")
    binding:SetExpiredText("")
    binding:SetEnabled(true)
    button.timeLeftBinding = binding
    button:HookScript("OnEnter", function() updateCooldowns("OnEnter") end) -- a cooldown over without an event
    return button
end

-- Around the bars' bottom row, outside its black border. A child of the bars,
-- which stay free to change in combat: it isn't secure.
local function createReadyBorder()
    local bars = ns.bars.frame
    local out = ns.bars.OUTLINE_WIDTH
    local border = CreateFrame("Frame", "InstinctInnervateReady", bars)
    border:SetPoint("BOTTOMLEFT", bars, "BOTTOMLEFT", -out, -out)
    border:SetPoint("BOTTOMRIGHT", bars, "BOTTOMRIGHT", out, -out)
    ns.bars.addOutline(border, BORDER_COLOR)
    return border
end

-- While the spell's buff is up, its icon in the middle of its row, blinking,
-- and its time left on its left: the game shows them, writes the time and plays
-- the blinking. Under the mouse, the button's icon covers it, with the spell's
-- cooldown on its right. A child of the bars, not secure.
local function createActiveIcon(spell)
    local bars = ns.bars.frame
    local container = CreateFrame("AuraContainer", spell.activeName, bars, "CustomAuraContainerTemplate")
    container:SetPoint(spell.side, bars, spell.side)
    container:SetFrameLevel(bars:GetFrameLevel() + ACTIVE_LEVEL)
    container:SetUnit("player")
    ns.bars.fadeWithRow(container, spell.side) -- hidden at rest with its bar, its time left too
    container:AddAuraSlot("active", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [spell.id] = true } },
        initializeFrame = function(button)
            button:SetAllPoints(container)
            local picture = CreateFrame("Frame", nil, button) -- the icon and its border, which blink
            picture:SetAllPoints()
            ns.bars.addBorder(picture)
            local icon = picture:CreateTexture(nil, "ARTWORK")
            icon:SetAllPoints()
            icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
            button:SetIcon(icon)
            local timeLeft = button:CreateFontString(nil, "OVERLAY") -- doesn't blink: readable
            timeLeft:SetPoint("RIGHT", button, "LEFT", -TIME_LEFT_GAP - 1, 0) -- past the border
            ns.bars.setFont(timeLeft, ns.db.fontSize)
            button:SetDurationText(timeLeft)
            spell.activeTimeLeft = timeLeft
            local blink = picture:CreateAnimationGroup()
            blink:SetLooping("BOUNCE")
            local fade = blink:CreateAnimation("Alpha")
            fade:SetFromAlpha(1)
            fade:SetToAlpha(BLINK_ALPHA)
            fade:SetDuration(BLINK_DURATION)
            button:AddAuraShownAnimation(blink)
        end,
    })
    return container
end

-- What follows the bars' height (the options): the border, as high as a bar
-- and its two edges, and the active spells' icons, as high as a bar.
local function fitBars()
    local height = ns.db.barHeight
    readyBorder:SetHeight(height + 2 * ns.bars.OUTLINE_WIDTH)
    for _, spell in ipairs(SPELLS) do spell.active:SetSize(height, height) end
end

-- Shown while Innervate is known and off cooldown (updateCooldowns), as opaque
-- as the game says from the mana: only under the options' threshold.
local function updateReadyBorder()
    readyBorder:SetShown(known(INNERVATE) and INNERVATE.ready == true)
    readyBorder:SetAlpha(UnitPowerPercent("player", Enum.PowerType.Mana, false, lowManaShown))
end

local function create()
    buttons = {}
    for _, spell in ipairs(SPELLS) do
        buttons[#buttons + 1] = createButton(spell)
    end
    ns.bars.onVisibilityChanged = setUp -- hidden at rest, unlocked, the options
    setUp()
    updateCooldowns()
end

-- PLAYER_REGEN_ENABLED: what waited for the end of combat, the buttons
-- themselves after a login in combat. SPELLS_CHANGED: a spell learned.
-- SPELL_UPDATE_COOLDOWN, UNIT_POWER_FREQUENT, UNIT_MAXPOWER: the cooldowns and
-- Innervate's border.
local function onEvent(_, event, unit, powerToken)
    if unit == "player" and powerToken ~= "MANA" then return end -- another power
    updateCooldowns(event)
    updateReadyBorder()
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
                or button:IsShown() and "active" or "off (in the options, bars hidden at rest, or unlocked)"))
    end
    local cooldown = read(C_Spell.GetSpellCooldown, INNERVATE.id)
    ns.print(("Innervate's border (under %d%% mana): "):format(ns.db.innervateMana)
        .. (not known(INNERVATE) and "not known" or readyBorder:IsShown() and "ready" or "on cooldown")
        .. (cooldown and (", cooldown active: %s"):format(tostring(cooldown.isActive)) or ", no cooldown info"))
end

-- The options changed: the clicks on or off, Innervate's border's threshold.
-- The options open out of combat only.
function spellButtons.applySettings()
    lowManaShown = ns.createLowCurve(ns.db.innervateMana / 100)
    updateReadyBorder()
    if buttons then setUp() end -- else created at the end of combat
end

function spellButtons.init()
    readyBorder = createReadyBorder() -- not secure: in combat too
    for _, spell in ipairs(SPELLS) do spell.active = createActiveIcon(spell) end
    fitBars()
    ns.bars.frame:HookScript("OnSizeChanged", fitBars) -- the options
    updateCooldowns()
    lowManaShown = ns.createLowCurve(ns.db.innervateMana / 100)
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
