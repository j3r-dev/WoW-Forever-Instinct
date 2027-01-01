-- A left click on a bar casts a spell or uses an item, which the options choose
-- for each of the bars' two rows:
--   the health bar, the top row (Barkskin for druids by default);
--   the mana's, the bottom row: the power bar, or the druids' mana bar in cat
--   and bear forms, which takes its row (Bars.lua) (Innervate by default).
-- On oneself, but for a spell that harms: on the target. The game leaves cat or
-- bear form itself if the spell needs it.
-- Each one is a button over its bar, which shows through it. Under the mouse,
-- the bar lights up and the icon of the spell or item shows in its middle: what
-- a click uses. The icon is grey while on cooldown, its time left right of it,
-- or without any such item left. The button is on while the bars all show: not
-- while they are hidden at rest, so that nothing invisible catches clicks under
-- the character, nor while they are unlocked to be moved. Right clicks go
-- through it to the world (camera, interacting).
--
-- A button that casts a spell is a secure button: in combat, the game lets
-- addons neither show, hide, move, resize nor change it. So the buttons are set
-- up out of combat: they turn on as combat starts (PLAYER_REGEN_DISABLED comes
-- just before the restrictions), and the bars all show in combat.
-- The time left may be secret: the game writes it itself (a duration text
-- binding).
local _, ns = ...
local L = ns.L
local read = ns.read

-- key: the row's setting (ns.db): "spell:<ID>", "item:<ID>" or NOTHING.
-- side: the bars' row the button covers.
local ROWS = {
    { key = "healthClick", side = "TOP", frameName = "InstinctHealthClick", barName = "health bar" },
    { key = "manaClick", side = "BOTTOM", frameName = "InstinctManaClick", barName = "mana or power bar" },
}
local NOTHING = "none"
local TIME_LEFT_GAP = 4 -- between the icon and its time left
local BUTTON_LEVEL = 20 -- above the bars: the button's light over their texts

local barClicks = { NOTHING = NOTHING }
ns.barClicks = barClicks

local buttons -- created out of combat, in the order of ROWS

-- What a setting chose: its kind, "spell" or "item", and its ID. nil for nothing.
function barClicks.parse(value)
    local kind, id = value:match("^(%a+):(%d+)$")
    return kind, tonumber(id)
end

function barClicks.nameAndIcon(kind, id)
    if kind == "spell" then return read(C_Spell.GetSpellName, id), read(C_Spell.GetSpellTexture, id) end
    return read(C_Item.GetItemNameByID, id), read(C_Item.GetItemIconByID, id)
end

-- Calls visit(spell, slot) for each spell of the player's spellbook, but the passive ones.
local function eachSpell(visit)
    local bank = Enum.SpellBookSpellBank.Player
    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
        if line and not line.shouldHide then
            for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local spell = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                if spell and spell.itemType == Enum.SpellBookItemType.Spell and not spell.isPassive then
                    visit(spell, slot)
                end
            end
        end
    end
end

-- The spells of the player's spellbook, at their highest rank.
function barClicks.knownSpells()
    local spells = {}
    eachSpell(function(spell, slot)
        local isLowRank = C_SpellBook.IsSpellBookItemLowRank(slot, Enum.SpellBookSpellBank.Player)
        if not isLowRank then spells[#spells + 1] = spell end
    end)
    return spells
end

-- Every rank that the player knows of a spell, by its name: a set of IDs, and their number.
function barClicks.knownRanks(name)
    local ranks, count = {}, 0
    eachSpell(function(spell)
        if spell.name == name then ranks[spell.spellID], count = true, count + 1 end
    end)
    return ranks, count
end

-- The items worn, then in the bags, that have a use: their IDs.
function barClicks.usableItems()
    local items = {}
    local function add(id)
        if id and read(C_Item.GetItemSpell, id) then items[#items + 1] = id end
    end
    for slot = INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED do add(GetInventoryItemID("player", slot)) end
    for bag = BACKPACK_CONTAINER, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do add(C_Container.GetContainerItemID(bag, slot)) end
    end
    return items
end

-- The highest rank of a spell among the ones known, nil if it isn't: the ranks
-- have the same name.
local function highestRank(id, spells)
    local name = read(C_Spell.GetSpellName, id)
    for _, spell in ipairs(spells) do
        if spell.name == name then return spell.spellID end
    end
end

-- What a click on the button's row uses, from its setting: button.kind, and
-- button.id, nil for nothing or a spell not known. spells: the ones known. Out
-- of combat only.
local function setAction(button, spells)
    local key = button.row.key
    local kind, id = barClicks.parse(ns.db[key])
    if kind == "spell" then
        id = highestRank(id, spells)
        if id then ns.db[key] = "spell:" .. id end -- a new rank: the one the options list
    end
    if kind ~= button.kind or id ~= button.id then button.ready = nil end
    button.kind, button.id = kind, id
    if not id then return end
    local harms = kind == "spell" and read(C_Spell.IsSpellHarmful, id)
    button:SetAttribute("type", kind)
    button:SetAttribute(kind, kind == "item" and "item:" .. id or id)
    button:SetAttribute("unit", not harms and "player" or nil) -- nil: the target
    button.icon:SetTexture(select(2, barClicks.nameAndIcon(kind, id)))
end

-- Out of combat only.
local function updateShown()
    if InCombatLockdown() then return end
    local active = ns.bars.allShown() and not ns.bars.isUnlocked()
    for _, button in ipairs(buttons) do
        button:SetShown(active and button.id ~= nil)
    end
end

-- The icons under the mouse: grey while on cooldown, the global cooldown left
-- out, with the time left the game writes; grey too without any item left.
local function updateCooldowns(event)
    for _, button in ipairs(buttons) do
        local id = button.id
        if id then
            local duration
            if button.kind == "spell" then
                button.ready = ns.isSpellReady(id, event, button.ready)
                duration = C_Spell.GetSpellCooldownDuration(id, true) -- without the global cooldown
            else
                local start, seconds = C_Item.GetItemCooldown(id)
                button.ready = seconds == 0 and C_Item.GetItemCount(id) > 0
                duration = C_DurationUtil.CreateDuration()
                duration:SetTimeFromStart(start, seconds)
            end
            button.icon:SetDesaturated(not button.ready)
            if duration then button.timeLeftBinding:SetDuration(duration) end
        end
    end
end

-- As high as a bar, its icon too, its time left in the bars' text size: they
-- follow the options, as what a click uses. Out of combat only: done again when
-- combat ends.
local function setUp()
    if InCombatLockdown() then return end
    local height, spells = ns.db.barHeight, barClicks.knownSpells()
    for _, button in ipairs(buttons) do
        button:SetHeight(height)
        button.icon:SetSize(height, height)
        button.iconBorder:SetSize(height + 2, height + 2)
        ns.bars.setFont(button.timeLeft, ns.db.fontSize)
        setAction(button, spells)
    end
    updateCooldowns()
    updateShown()
end

-- The time left's format: the game's for auras ("57 m", "8 s"), from its aura
-- container.
local function timeLeftFormatter()
    local inbound = AuraContainerInbound
    return inbound and inbound.GetDefaultAuraDurationFormatter() or C_StringUtil.CreateSecondsFormatter()
end

-- Over its row of the bars. Not a child of the bars: they would become secure
-- too, and could no longer change in combat.
local function createButton(row)
    local bars = ns.bars.frame
    local button = CreateFrame("Button", row.frameName, UIParent, "SecureActionButtonTemplate")
    button:SetPoint(row.side .. "LEFT", bars, row.side .. "LEFT")
    button:SetPoint(row.side .. "RIGHT", bars, row.side .. "RIGHT")
    button:SetFrameLevel(bars:GetFrameLevel() + BUTTON_LEVEL)
    -- The game casts on the press or on the release, as its option "Cast on
    -- key down" says (CVar ActionButtonUseKeyDown, on by default): both are
    -- needed, the release alone casts nothing while it is on.
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetPassThroughButtons("RightButton")
    button.row = row

    -- Under the mouse (the game shows its HIGHLIGHT layer, in combat too): the
    -- bar lights up, the icon in the middle, with a thin black border.
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.15)
    button.iconBorder = button:CreateTexture(nil, "HIGHLIGHT", nil, 1)
    button.iconBorder:SetPoint("CENTER")
    button.iconBorder:SetColorTexture(0, 0, 0, 1)
    button.icon = button:CreateTexture(nil, "HIGHLIGHT", nil, 2)
    button.icon:SetPoint("CENTER")
    ns.bars.cropIcon(button.icon)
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
    button:HookScript("OnEnter", function() updateCooldowns() end) -- a cooldown over without an event
    return button
end

local function create()
    buttons = {}
    for _, row in ipairs(ROWS) do
        buttons[#buttons + 1] = createButton(row)
    end
    ns.bars.onVisibilityChanged = updateShown -- hidden at rest, unlocked
    setUp()
end

-- PLAYER_REGEN_ENABLED: what waited for the end of combat, the buttons
-- themselves after a login in combat. SPELLS_CHANGED: a spell learned.
local function onEvent(_, event)
    if buttons then updateCooldowns(event) end
    if (event == "PLAYER_REGEN_ENABLED" or event == "SPELLS_CHANGED") and not InCombatLockdown() then
        if buttons then setUp() else create() end
    end
end

---------------------------------------------------------------------------
-- Called by Options.lua, Core.lua and PartyCures.lua, as the functions above
---------------------------------------------------------------------------

-- A list for the options, with nothing in it, and the function that adds to it a spell or
-- an item, once. text: its name by default.
function barClicks.newChoices()
    local container = Settings.CreateControlTextContainer()
    container:Add(NOTHING, L.CLICK_NOTHING)
    local added = {}
    return container, function(kind, id, text)
        local value = kind .. ":" .. id
        if added[value] then return end -- the same item, elsewhere
        added[value] = true
        local name, icon = barClicks.nameAndIcon(kind, id)
        container:Add(value, ("|T%s:16|t %s"):format(tostring(icon), text or name or value))
    end
end

-- What the options list for a row's setting: nothing, the player's spells, then
-- the items worn or in the bags that have a use.
function barClicks.choices(key)
    local container, add = barClicks.newChoices()
    for _, spell in ipairs(barClicks.knownSpells()) do add("spell", spell.spellID) end
    for _, id in ipairs(barClicks.usableItems()) do add("item", id) end
    local kind, id = barClicks.parse(ns.db[key])
    if kind then add(kind, id) end -- a spell not known yet, an item without any left
    return container:GetData()
end

-- /inst diag: what a click on each bar uses, and whether it does.
function barClicks.diagnose()
    ns.print("bar clicks act on the " .. (GetCVarBool("ActionButtonUseKeyDown") and "press" or "release"))
    for i, row in ipairs(ROWS) do
        local value = ns.db[row.key]
        local kind, id = barClicks.parse(value)
        local button = buttons and buttons[i]
        ns.print(("click on the %s: %s"):format(row.barName, not kind and "nothing (in the options)"
            or ("%s (%s), %s"):format(tostring((barClicks.nameAndIcon(kind, id))), value,
                not button and "waiting for the end of combat"
                    or not button.id and "NOT KNOWN"
                    or button:IsShown() and "active" or "off (bars hidden at rest, or unlocked)")))
    end
end

-- The options changed: the bars' height and text size, what the clicks use. In
-- combat, the buttons wait for its end.
function barClicks.applySettings()
    if buttons then setUp() end -- else created at the end of combat
end

function barClicks.init()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", onEvent)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    events:RegisterEvent("BAG_UPDATE_COOLDOWN") -- an item's
    if not InCombatLockdown() then create() end
end
