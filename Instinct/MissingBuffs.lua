-- Who lacks the player's buffs: out of combat, an icon beside the cell of each member
-- of the group (GroupFrames.lua), in the cell's corner for the raid's other groups. A
-- left click casts the buff on the member, at the highest rank known:
--   druids: Mark of the Wild;
--   mages: Arcane Intellect, for who has mana;
--   priests: Power Word: Fortitude, then Divine Spirit for who has mana;
--   paladins: a blessing. Each paladin has one at a time on a member: any of the
--   player's own is enough. Else the first one that the player knows and that nobody
--   put on the member: Kings, Wisdom for who has mana, Might.
-- The version for the whole group is as good. There is one icon per member: with two
-- buffs missing, it shows the second one once the first one is cast. The other classes
-- have no lasting buff to cast on a member.
--
-- Blizzard's aura container shows the auras that are there, not those that aren't: the
-- addon reads the buffs itself. They are secret in combat, and in a battleground out of
-- combat too: no icon there. The icons are secure buttons, which an addon can't hide in
-- combat: they hide just before it.
local _, ns = ...
local read = ns.read

-- By class, in the order in which they are cast.
-- id: the one to cast, by its name, the same for all its ranks. group: its version for
-- the whole group. mana: useless to who has none.
-- ranks: every one of both (Rankedboost's Forever pages), left out of the cells' buffs:
-- their absence shows, and the room is for the heals. Not the blessings, which differ.
local BUFFS = {
    DRUID = {
        { id = 1126, group = 21849, -- Mark of the Wild, Gift of the Wild
          ranks = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 } },
    },
    MAGE = {
        { id = 1459, group = 23028, mana = true, -- Arcane Intellect, Arcane Brilliance
          ranks = { 1459, 1460, 1461, 10156, 10157, 23028 } },
    },
    PRIEST = {
        { id = 1243, group = 21562, -- Power Word: Fortitude, Prayer of Fortitude
          ranks = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 } },
        { id = 14752, group = 27681, mana = true, -- Divine Spirit, Prayer of Spirit
          ranks = { 14752, 14818, 14819, 27841, 27681 } },
    },
    PALADIN = {
        onlyOne = true, -- of the player's own, on a member
        { id = 20217, group = 25898, ranks = {} }, -- Blessing of Kings
        { id = 19742, group = 25894, mana = true, ranks = {} }, -- Blessing of Wisdom
        { id = 19740, group = 25782, ranks = {} }, -- Blessing of Might
    },
}
local NO_MANA = { WARRIOR = true, ROGUE = true }
local ICON_GAP = 4 -- right of the cell
local RAID_ICON_SIZE = 14
local RANGE_INTERVAL = 0.3 -- seconds between two checks of the spell's range, which has no event

local missingBuffs = {}
ns.missingBuffs = missingBuffs

-- The class's, nil if it has none. setUp adds to each one its `names`, with its group's
-- version, and `spell`, the name to cast, nil unless the player knows it.
local buffs
local members = {} -- every cell's button, with its `missingBuff`, the icon
local on = false -- in the options

-- Returns whether the player knows other ones than before.
local function readSpells()
    local changed = false
    for _, buff in ipairs(buffs) do
        local spell = ns.knownSpellName(buff.id)
        if spell ~= buff.spell then buff.spell, changed = spell, true end
    end
    return changed
end

local function has(unit, buff, filter)
    for _, name in ipairs(buff.names) do
        if read(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter) then return true end
    end
    return false
end

-- The buff to cast on a member, nil for none. Nor on a member too far for the game to
-- know their buffs, nor on a dead one.
local function buffFor(unit)
    if not read(UnitIsVisible, unit) or read(UnitIsDeadOrGhost, unit) then return nil end
    local noMana = NO_MANA[read(UnitClassBase, unit)]
    local missing
    for _, buff in ipairs(buffs) do
        if buff.spell then
            if buffs.onlyOne and has(unit, buff, "HELPFUL|PLAYER") then return nil end
            if not missing and not (buff.mana and noMana) and not has(unit, buff, "HELPFUL") then missing = buff end
        end
    end
    return missing
end

-- The icon of the buff that a cell's member lacks. Out of combat only. Also called every
-- few seconds (GroupFrames.lua), for who comes closer or back to life.
function missingBuffs.update(button)
    if InCombatLockdown() then return end
    local icon = button.missingBuff
    local buff = on and read(C_Secrets.ShouldAurasBeSecret) == false and buffFor(button.unit) or nil
    icon:SetShown(buff ~= nil)
    if buff and buff ~= icon.buff then
        icon.buff = buff
        icon.picture:SetTexture(read(C_Spell.GetSpellTexture, buff.id))
        icon:SetAttribute("spell", buff.spell)
    end
end

-- For the icons shown only. For druids, the squares may have checked it already
-- (PartyCures.lua): the same range.
local function updateRange()
    for _, button in ipairs(members) do
        local icon = button.missingBuff
        if button.unit ~= "player" and icon:IsVisible() then
            icon:SetAlpha(button.nearAlpha or ns.rangeAlpha(icon.buff.spell, button.unit))
        end
    end
end

---------------------------------------------------------------------------
-- Called by GroupFrames.lua, Core.lua and Options.lua
---------------------------------------------------------------------------

-- Whether the player's class has any.
function missingBuffs.exist()
    return buffs ~= nil
end

-- A new cell: its icon, the cell's child, to hide with it. It follows the member's buffs.
function missingBuffs.addIcon(cellButton)
    if not buffs then return end
    local icon = ns.partyCures.createCastButton("InstinctBuff_" .. cellButton.unit, cellButton, cellButton)
    icon:Hide()
    icon:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    icon:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    icon:SetAttribute("type", "spell")
    icon.picture = ns.bars.addIcon(icon)
    if cellButton.own then
        icon:SetPoint("LEFT", cellButton, "RIGHT", ICON_GAP, 0)
    else
        icon:SetPoint("TOPRIGHT", cellButton.cell)
        icon:SetSize(RAID_ICON_SIZE, RAID_ICON_SIZE)
    end
    cellButton.missingBuff = icon
    members[#members + 1] = cellButton
    local events = CreateFrame("Frame", nil, cellButton)
    events:RegisterUnitEvent("UNIT_AURA", cellButton.unit)
    events:SetScript("OnEvent", function()
        if cellButton:IsVisible() then missingBuffs.update(cellButton) end
    end)
end

-- The spells known, on or off, the icons' size. Out of combat only.
function missingBuffs.setUp()
    if not buffs then return end
    readSpells()
    on = ns.db.missingBuffs
    local ranks = {}
    for _, buff in ipairs(buffs) do
        buff.names = { read(C_Spell.GetSpellName, buff.id) }
        buff.names[#buff.names + 1] = read(C_Spell.GetSpellName, buff.group)
        for _, id in ipairs(on and buff.spell and buff.ranks or {}) do ranks[id] = true end
    end
    for _, button in ipairs(members) do
        if button.own then button.missingBuff:SetSize(ns.partyCures.squareSize(true)) end
        button.auras:SetAuraGroupCandidateFilters("buffs", { excludeSpellIDs = next(ranks) and ranks or nil })
    end
end

-- /inst diag: which ones the player knows.
function missingBuffs.diagnose()
    for _, buff in ipairs(buffs or {}) do
        ns.print(("Missing buff: %s, %s"):format(tostring(buff.names and buff.names[1]),
            not on and "OFF in the options" or buff.spell and "known" or "NOT KNOWN"))
    end
end

-- Before the options and the cells, which ask whether the class has any.
-- PLAYER_REGEN_DISABLED: just before combat, the last time the icons can hide.
-- SPELLS_CHANGED: a spell learned, or anything else in the spellbook.
function missingBuffs.init(class)
    buffs = BUFFS[class]
    if not buffs then return end
    C_Timer.NewTicker(RANGE_INTERVAL, updateRange)
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            for _, button in ipairs(members) do button.missingBuff:Hide() end
        elseif readSpells() then
            ns.groupFrames.applySettings()
        end
    end)
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("SPELLS_CHANGED")
end
