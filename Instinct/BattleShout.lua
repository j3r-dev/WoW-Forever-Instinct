-- Battle Shout ("Cri de guerre"), the warrior's shout that buffs the party:
-- while it is up on the warrior, its icon shows left of the bars, where the
-- druid's proc alerts are (Procs.lua), with its time left. Hovered, its
-- tooltip. At rest, it hides with the health bar. The options can turn it off.
--
-- Auras are secret in combat: Blizzard's aura container (as for the target's
-- auras) reads the buff itself, by the spell IDs of its ranks, and shows its
-- icon and its time left. Out of combat, /inst diag reads the buff, to check
-- them.
local _, ns = ...
local read = ns.read

-- Its ranks on WoW Forever (Wowhead's and Method's Forever pages): 1 to 6
-- from the trainer, at levels 1, 12, 22, 32, 42 and 52; 7 from a book.
local RANKS = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 }
local ICON_GAP = 8 -- from the bars, as the procs' icons

local battleShout = {}
ns.battleShout = battleShout

local place -- the icon's: the game sizes the container to its groups' icons, 1 px without any
local container

-- Called by the game as it creates the icon: the parts it fills (the icon,
-- the time left), as on the procs' icons.
local function setUpIcon(button)
    button:SetAllPoints(place)
    button:SetIcon(ns.bars.addIcon(button))
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(false) -- its time left
    button:SetDurationCooldown(cooldown)
end

-- As high as the bars (the options' height). Its place isn't the game's
-- icon: the addon may size it in combat too.
local function fit(height)
    place:SetSize(height, height)
end

---------------------------------------------------------------------------
-- Called by Core.lua and Options.lua
---------------------------------------------------------------------------

-- The options changed: the icon on or off.
function battleShout.applySettings()
    container:SetShown(ns.db.battleShout)
end

-- /inst diag: the rank known, and the buff, readable out of combat only.
function battleShout.diagnose()
    local known
    for rank, id in ipairs(RANKS) do
        if ns.isKnown(id) then known = rank end
    end
    local buff = "hidden in combat"
    if not InCombatLockdown() then
        buff = "not up"
        for _, id in ipairs(RANKS) do
            if read(C_UnitAuras.GetPlayerAuraBySpellID, id) then buff = ("up (%d)"):format(id) end
        end
    end
    ns.print(("Battle Shout: %s, buff %s, icon: %s"):format(
        known and ("rank %d (%d) known"):format(known, RANKS[known]) or "not known (warrior trainer)",
        buff, ns.db.battleShout and "on" or "OFF in the options"))
end

function battleShout.init()
    local bars = ns.bars.frame
    place = CreateFrame("Frame", nil, bars)
    place:SetPoint("RIGHT", bars, "LEFT", -ICON_GAP, 0)
    container = CreateFrame("AuraContainer", "InstinctBattleShout", bars, "CustomAuraContainerTemplate")
    container:SetAllPoints(place)
    container:SetUnit("player")
    local ids = {}
    for _, id in ipairs(RANKS) do ids[id] = true end
    container:AddAuraSlot("buff", "HELPFUL", {
        candidateFilters = { includeSpellIDs = ids },
        initializeFrame = setUpIcon,
    })
    fit(bars:GetHeight())
    bars:HookScript("OnSizeChanged", function(_, _, height) fit(height) end) -- options
    ns.bars.fadeWithRow(container, "TOP")
    battleShout.applySettings()
end
