-- Icons right of the bars that cast a druid spell on oneself when clicked (the
-- game leaves cat or bear form itself if the spell needs it), each next to the
-- bar it helps:
--   Barkskin ("Écorce", level 44), next to the health bar;
--   Innervate ("Innervation", level 40), next to the power bar, pale unless
--   mana is under 15%.
-- An icon shows once its spell is known, and is grey while it is on cooldown.
--
-- A button that casts a spell is a secure button: in combat, the game lets
-- addons neither show, hide, move it nor stop it from being clicked, only change
-- its opacity. Mana is secret, so the game turns it into that opacity through a
-- curve. Everything else is set out of combat. Whether a spell is on cooldown is
-- never secret.
local _, ns = ...
local read = ns.read

local GAP = 8 -- from the bars, like Clearcasting's icon on the other side
local LOW_MANA = 0.15
local PALE = 0.25 -- Innervate's opacity while mana is at 15% or more
local LOW_MANA_OPACITY = ns.createCurve({ { 0, 1 }, { LOW_MANA - 0.0001, 1 }, { LOW_MANA, PALE }, { 1, PALE } })

-- side: the edge of the bars' frame it is next to: its top bar (health) or its
-- bottom one (power). icon: if the game gives none.
local SPELLS = {
    { id = 22812, level = 44, frameName = "InstinctBarkskin", side = "TOP",
        icon = "Interface\\Icons\\Spell_Nature_StoneClawTotem" },
    { id = 29166, level = 40, frameName = "InstinctInnervate", side = "BOTTOM", lowManaOnly = true,
        icon = "Interface\\Icons\\Spell_Nature_Lightning" },
}

local spellButtons = {}
ns.spellButtons = spellButtons

local buttons -- created out of combat

-- Innervate: the game turns mana into opacity, in combat too.
local function updateOpacity()
    for _, button in ipairs(buttons) do
        if button.spell.lowManaOnly then
            button:SetAlpha(UnitPowerPercent("player", Enum.PowerType.Mana, false, LOW_MANA_OPACITY))
        end
    end
end

-- Grey while on cooldown, not for the global cooldown alone.
local function updateCooldowns()
    for _, button in ipairs(buttons) do
        local info = read(C_Spell.GetSpellCooldown, button.spell.id)
        button.icon:SetDesaturated(info ~= nil and info.isActive and not info.isOnGCD)
    end
end

-- Shown once known, as high as a bar (its height follows the options).
-- Out of combat only: done again when combat ends.
local function setUp()
    if InCombatLockdown() then return end
    for _, button in ipairs(buttons) do
        button:SetSize(ns.db.barHeight, ns.db.barHeight)
        button:SetShown(read(IsPlayerSpell, button.spell.id) == true)
    end
end

local function createButton(spell)
    local bars = ns.bars.frame
    -- Not a child of the bars: they would become secure too, and could no longer
    -- change in combat.
    local button = CreateFrame("Button", spell.frameName, UIParent, "SecureActionButtonTemplate")
    button:SetPoint(spell.side .. "LEFT", bars, spell.side .. "RIGHT", GAP, 0)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", spell.id)
    button:SetAttribute("unit", "player")
    button.spell = spell
    ns.bars.addBorder(button)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexture(read(C_Spell.GetSpellTexture, spell.id) or spell.icon)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- crops the icon's own border
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD") -- under the mouse
    return button
end

local function create()
    buttons = {}
    for _, spell in ipairs(SPELLS) do
        buttons[#buttons + 1] = createButton(spell)
    end
    ns.bars.frame:HookScript("OnSizeChanged", setUp) -- options
    setUp()
    updateOpacity()
    updateCooldowns()
end

local function onEvent(_, event, unit, powerToken)
    if not buttons then
        if event == "PLAYER_REGEN_ENABLED" then create() end -- logged in or reloaded in combat
        return
    end
    if event == "PLAYER_REGEN_ENABLED" or event == "SPELLS_CHANGED" then
        setUp()
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        updateCooldowns()
    elseif unit == "player" and powerToken == "MANA" then -- UNIT_POWER_FREQUENT, UNIT_MAXPOWER
        updateOpacity()
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua
---------------------------------------------------------------------------

-- /inst diag: whether each spell is known.
function spellButtons.diagnose()
    for i, spell in ipairs(SPELLS) do
        local known = read(IsPlayerSpell, spell.id)
        local button = buttons and buttons[i]
        ns.print(("%s (%d): %s, button %s"):format(tostring(read(C_Spell.GetSpellName, spell.id)), spell.id,
            known == true and "known" or known == false and ("NOT KNOWN (druid trainer, level %d)"):format(spell.level)
                or "unknown",
            button and (button:IsShown() and "shown" or "hidden") or "waiting for the end of combat"))
    end
end

function spellButtons.init()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("SPELLS_CHANGED") -- a spell learned
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    events:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    if not InCombatLockdown() then create() end
end
