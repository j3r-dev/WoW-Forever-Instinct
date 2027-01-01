-- Simulated WoW API, just enough to load and drive Instinct outside the game.
-- It enforces the rules of the Midnight client that matter to the addon:
--   secret values: Lua may store them and pass them to widgets and to
--   string.format, but comparing, computing with, concatenating or printing one
--   raises an error;
--   secure buttons: in combat, what the game forbids addons is not done, and
--   recorded in W.blocked (the game's "action blocked" message).
-- Every call from the game into the addon (events, scripts, timers, commands,
-- callbacks) is protected: an error is recorded in W.errors, as the game shows it
-- and goes on.
local M = {}

local KNOWN_EVENTS = {
    PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_TARGET_CHANGED = true,
    COMBO_TARGET_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true,
    UNIT_HEALTH = true, UNIT_MAXHEALTH = true, UNIT_FACTION = true, UNIT_PORTRAIT_UPDATE = true,
    UNIT_CLASSIFICATION_CHANGED = true, UNIT_NAME_UPDATE = true, UNIT_LEVEL = true, UNIT_TARGET = true,
    UNIT_POWER_FREQUENT = true, UNIT_MAXPOWER = true, UNIT_DISPLAYPOWER = true,
    SPELLS_CHANGED = true, SPELL_UPDATE_COOLDOWN = true, RAID_TARGET_UPDATE = true,
    GROUP_ROSTER_UPDATE = true, BAG_UPDATE_COOLDOWN = true, PARTY_LEADER_CHANGED = true, PLAYER_ROLES_ASSIGNED = true,
    READY_CHECK = true, READY_CHECK_CONFIRM = true, READY_CHECK_FINISHED = true,
    INCOMING_SUMMON_CHANGED = true, INCOMING_RESURRECT_CHANGED = true,
    UNIT_HEAL_PREDICTION = true, UNIT_ABSORB_AMOUNT_CHANGED = true, UNIT_HEAL_ABSORB_AMOUNT_CHANGED = true,
    UNIT_POWER_UPDATE = true, UNIT_FLAGS = true, UNIT_CONNECTION = true, UNIT_PHASE = true,
    UNIT_OTHER_PARTY_CHANGED = true, UNIT_IN_RANGE_UPDATE = true, UNIT_THREAT_SITUATION_UPDATE = true,
    UNIT_PET = true, UNIT_HAPPINESS = true, PLAYER_UPDATE_RESTING = true, UNIT_AURA = true,
    NAME_PLATE_UNIT_ADDED = true, NAME_PLATE_UNIT_REMOVED = true, UNIT_THREAT_LIST_UPDATE = true,
    UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_DELAYED = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true,
    UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_UPDATE = true,
    UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_SPELLCAST_INTERRUPTIBLE = true, UNIT_SPELLCAST_NOT_INTERRUPTIBLE = true,
}

---------------------------------------------------------------------------
-- Secret values: a table holding the value, which refuses everything but
-- being stored and passed on. M.reveal reads it back, for the widgets.
---------------------------------------------------------------------------

local Secret = {}
local function refuse(what) return function() error(what .. " a secret value", 2) end end
Secret.__index = refuse("indexing")
Secret.__lt, Secret.__le = refuse("comparing"), refuse("comparing")
Secret.__add, Secret.__sub, Secret.__mul = refuse("arithmetic on"), refuse("arithmetic on"), refuse("arithmetic on")
Secret.__div, Secret.__mod, Secret.__pow = refuse("arithmetic on"), refuse("arithmetic on"), refuse("arithmetic on")
Secret.__unm, Secret.__len = refuse("arithmetic on"), refuse("length of")
Secret.__concat, Secret.__tostring = refuse("concatenating"), refuse("converting to text")

local function isSecret(value) return getmetatable(value) == Secret end
function M.secret(value) return setmetatable({ value }, Secret) end
function M.reveal(value)
    if isSecret(value) then return rawget(value, 1) end
    return value
end
M.isSecret = isSecret

-- string.format accepts secrets, and its result is secret then. Strings share
-- one metatable: ("%d"):format(x) goes through string.format too.
local format = string.format
string.format = function(pattern, ...) -- luacheck: ignore 122
    local n, args, secret = select("#", ...), { ... }, false
    for i = 1, n do
        if isSecret(args[i]) then secret, args[i] = true, rawget(args[i], 1) end
    end
    local text = format(pattern, unpack(args, 1, n))
    if secret then return M.secret(text) end
    return text
end

local function deepcopy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = deepcopy(v) end
    return c
end
M.deepcopy = deepcopy

---------------------------------------------------------------------------
-- The addon's files
---------------------------------------------------------------------------

-- Files listed in the addon's .toc, in load order.
function M.tocFiles(addonDir)
    local files = {}
    for line in io.lines(addonDir .. "/Instinct.toc") do
        line = line:gsub("\r$", ""):match("^%s*(.-)%s*$")
        if line ~= "" and not line:find("^#") then
            files[#files + 1] = addonDir .. "/" .. line:gsub("\\", "/")
        end
    end
    return files
end

-- A "## Field: value" line of the .toc.
function M.tocField(addonDir, field)
    for line in io.lines(addonDir .. "/Instinct.toc") do
        local value = line:gsub("\r$", ""):match("^## " .. field:gsub("%-", "%%-") .. ":%s*(.-)%s*$")
        if value then return value end
    end
end

-- Runs a Lua file the way WoW runs an addon file: in env, with (addonName, ns) as `...`.
function M.loadAddonFile(path, env, ns)
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk("Instinct", ns)
end

---------------------------------------------------------------------------
-- A world: the game, a character and the addon in it.
-- opts: locale, screenHeight, inCombat (logged in in combat), secret (health and powers are
-- secret), class ("WARRIOR"...), missingFiles (paths the game doesn't see yet),
-- noTargetFrame, noGroupFrames (Blizzard's replaced by another addon), and the saved state of
-- an earlier session: db, cvars, editMode.
---------------------------------------------------------------------------

function M.newWorld(opts)
    opts = opts or {}
    local env = setmetatable({}, { __index = _G })
    env._G = env -- in WoW, _G is the addon's global environment
    local W = {
        env = env, ns = {}, printed = {}, errors = {}, blocked = {}, sounds = {}, casts = {}, macros = {}, targeted = {}, menus = {},
        timers = {}, frames = {}, callbacks = {},
        now = 1000, inCombat = opts.inCombat or false, secret = opts.secret or false,
        missingFiles = opts.missingFiles or {},
        cvars = opts.cvars or { nameplateShowSelf = "1", ActionButtonUseKeyDown = "1" },
        settings = {},
    }
    local PRD_SETTING = 25 -- Enum.EditModeAccountSetting.ShowPersonalResourceDisplay
    W.editMode = opts.editMode or { [PRD_SETTING] = 1, [3] = 1 }
    W.PRD_SETTING = PRD_SETTING

    -- Health and powers of the character, combo points on the target.
    W.player = {
        class = opts.class or "DRUID", className = opts.class and "Warrior" or "Druid",
        health = 800, healthMax = 1000,
        powerType = 0, -- Enum.PowerType: 0 mana, 1 rage, 3 energy
        power = { [0] = 600, [1] = 0, [3] = 100 },
        powerMax = { [0] = 1000, [1] = 100, [3] = 100 },
        comboPoints = 0,
        name = "Me", level = 40,
    }
    -- { health, healthMax, reaction, dead, tapDenied, name, level, difficulty
    -- (Enum.RelativeContentDifficulty, Fair by default), canAttack (else by its reaction),
    -- target (its own: another such table, or W.player) }
    W.target = nil
    -- The other members, 1 to 4: { name, outOfRange (of the spells, 30 yards), notInRange (40 yards),
    -- far (the game doesn't know its buffs), dead, ghost, offline, buffs, class, health, healthMax, powerType,
    -- power, powerMax (by type, as the player's), heals, shields, healAbsorbs, role, leader, pvp ("FFA" or true),
    -- faction, ready, summon (Enum.SummonStatus), resurrected, phase, otherGroup, threat, pet (another such table;
    -- W.player's too) }
    W.party = {}
    W.raid = {} -- all its members, W.player too, in the raid's order, each with its `group`
    -- The units whose nameplate shows, by its number, as W.target; fighting, attacksPlayer, threatStatus (0 to 3, nil
    -- without any threat from the player).
    W.nameplates = {}
    W.buffs = {} -- the player's: { name, spellId, applications }, hidden in combat like the game's
    -- Spells: known or not, cost (Clearcasting's probe), cooldown; harmful, and in the
    -- spellbook passive, lowRank (a higher one is known) or hidden (in a hidden page).
    W.spells = {
        [22812] = { name = "Barkskin", known = true, texture = "barkskin.blp" },
        [29166] = { name = "Innervate", known = true, texture = "innervate.blp" },
        [2782] = { name = "Remove Curse", known = true, texture = "curse.blp" },
        [2893] = { name = "Abolish Poison", known = true, texture = "abolish.blp" },
        [8946] = { name = "Cure Poison", known = true, texture = "cure.blp" },
        [1126] = { name = "Mark of the Wild", known = true, texture = "mark.blp" },
        [21849] = { name = "Gift of the Wild" },
        [17116] = { name = "Nature's Swiftness", texture = "swiftness.blp" }, -- a talent
        [18562] = { name = "Swiftmend", texture = "swiftmend.blp" }, -- a talent
        [408120] = { name = "Wild Growth", texture = "growth.blp" }, -- a talent
        [467] = { name = "Thorns", texture = "thorns.blp" },
        [20484] = { name = "Rebirth", texture = "rebirth.blp" },
        [437138] = { name = "Revive", texture = "revive.blp" },
        [5185] = { name = "Healing Touch", known = true, cost = 50, texture = "touch.blp" },
        [774] = { name = "Rejuvenation", known = true, cost = 40, texture = "rejuvenation.blp" },
        [8936] = { name = "Regrowth", known = true, texture = "regrowth.blp" },
        [8921] = { name = "Moonfire", known = true, cost = 30, harmful = true },
        [16864] = { name = "Omen of Clarity", known = true, passive = true },
        [16870] = { name = "Clearcasting", texture = "clearcasting.blp" },
        [2912] = { name = "Starfire", known = true, castTime = 3500, texture = "starfire.blp", harmful = true },
        [5176] = { name = "Wrath", known = true, castTime = 2000, harmful = true },
    }
    -- Items: use (they have one), count, cooldown = { start, duration }; no name for one the game hasn't loaded.
    W.items = {
        [118] = { name = "Minor Healing Potion", icon = 134829, use = true, count = 5 },
        [2589] = { name = "Linen Cloth", icon = 132889, count = 20 },
        [11832] = { name = "Burst of Knowledge", icon = 133738, use = true, count = 1 },
        [6948] = { name = "Hearthstone", icon = 134414, use = true, count = 1 },
        [3385] = { name = "Lesser Mana Potion", icon = 134853, use = true, count = 0 },
    }
    W.bags = { [0] = { 118, 2589, 118 }, [4] = { 6948 } } -- each bag's items by slot, 0 the backpack
    W.worn = { [13] = 11832 } -- by inventory slot

    local function hide(value) -- what the game gives addons
        if W.secret then return M.secret(value) end
        return value
    end

    -- Calls from the game into the addon.
    local callDepth, showWatched = 0, {} -- the frames with an OnShow script -> whether they were visible
    function W.call(fn, ...)
        if not fn then return end
        callDepth = callDepth + 1
        local ok, err = pcall(fn, ...)
        callDepth = callDepth - 1
        if not ok then W.errors[#W.errors + 1] = tostring(err) end
        if callDepth == 0 then W.runOnShow() end
    end
    -- OnShow, for the frames that became visible, their parents' visibility included.
    -- The game runs it at once; here, at the end of the call.
    function W.runOnShow()
        for frame, wasVisible in pairs(showWatched) do
            local visible = frame:IsVisible()
            showWatched[frame] = visible
            if visible and not wasVisible then W.call(frame.scripts.OnShow, frame) end
        end
    end

    -- Output, locale, time ----------------------------------------------------
    env.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        W.printed[#W.printed + 1] = table.concat(parts, " ")
    end
    env.type = function(value) -- secrets are numbers or strings in the game
        if isSecret(value) then return type(rawget(value, 1)) end
        return type(value)
    end
    env.issecretvalue = isSecret
    env.GetLocale = function() return opts.locale or "enUS" end
    env.GetTime = function() return W.now end
    env.CopyTable = deepcopy
    env.tDeleteItem = function(list, item)
        for i = #list, 1, -1 do if list[i] == item then table.remove(list, i) end end
    end
    env.InCombatLockdown = function() return W.inCombat end

    local function addTimer(delay, fn, interval)
        local timer = { at = W.now + delay, fn = fn, interval = interval }
        W.timers[#W.timers + 1] = timer
        return { Cancel = function() timer.cancelled = true end }
    end
    env.C_Timer = {
        NewTimer = function(delay, fn) return addTimer(delay, fn) end,
        NewTicker = function(interval, fn) return addTimer(interval, fn, interval) end,
    }
    -- Moves time forward, running due timers in order.
    function W.advance(seconds)
        local target = W.now + seconds + 1e-9
        while true do
            local best, index
            for i, t in ipairs(W.timers) do
                if not t.cancelled and t.at <= target and (not best or t.at < best.at) then best, index = t, i end
            end
            if not best then break end
            table.remove(W.timers, index)
            if best.at > W.now then W.now = best.at end
            if best.interval then
                best.at = best.at + best.interval
                W.timers[#W.timers + 1] = best
            end
            W.call(best.fn)
        end
        W.now = target - 1e-9
    end

    -- Units ------------------------------------------------------------------
    local POWER_TOKENS = { [0] = "MANA", [1] = "RAGE", [3] = "ENERGY" }
    local unit
    function unit(name)
        local prefix, index = name:match("^(%a*)pet(%d*)$")
        if prefix then
            local owner = unit(prefix .. index == "" and "player" or prefix .. index)
            return owner and owner.pet
        end
        if name == "player" then return W.player end
        if name == "target" then return W.target end
        if name == "targettarget" then return W.target and W.target.target end
        local member = name:match("^party([1-4])$")
        if member then return W.party[tonumber(member)] end
        member = name:match("^nameplate(%d+)$")
        if member then return W.nameplates[tonumber(member)] end
        member = name:match("^(nameplate%d+)target$")
        if member then return (unit(member) or {}).target end
        member = name:match("^raid(%d+)$")
        if member then return W.raid[tonumber(member)] end
    end
    -- The role set for a member (`role`), or by the raid's leader (`mainTank`).
    env.UnitGroupRolesAssigned = function(name) return hide(unit(name) and unit(name).role or "NONE") end
    env.GetPartyAssignment = function(assignment, name)
        local field = assert(({ MAINTANK = "mainTank", MAINASSIST = "mainAssist" })[assignment], "unknown assignment")
        return hide(unit(name) ~= nil and unit(name)[field] == true)
    end
    env.IsInRaid = function() return W.raid[1] ~= nil end
    env.UnitInRaid = function(name)
        for i, member in ipairs(W.raid) do if member == unit(name) then return hide(i) end end
    end
    -- Without this member, no name but a group all the same.
    env.GetRaidRosterInfo = function(index)
        local member = W.raid[index] or {}
        return hide(member.name), 0, hide(member.group or 1)
    end
    env.GetNumGroupMembers = function() return W.raid[1] and #W.raid or W.party[1] and #W.party + 1 or 0 end
    env.UnitIsPlayer = function(name)
        local u = unit(name)
        for _, list in ipairs({ { W.player }, W.party, W.raid }) do
            for _, member in ipairs(list) do if member == u then return true end end
        end
        return false
    end
    -- A unit's cast: { name, icon, from, to (seconds), channel, locked }. Always secret, but for the player's.
    local function castInfo(name, channel)
        local u = unit(name)
        local cast = u and u.cast
        if not cast or (cast.channel == true) ~= channel then return end
        local function give(value)
            if u == W.player or value == nil then return value end
            return M.secret(value)
        end
        return give(cast.name .. " (internal)"), give(cast.name), give(cast.icon), give(cast.from * 1000), give(cast.to * 1000), false,
            give(cast.locked), give
    end
    env.UnitCastingInfo = function(name)
        local title, text, icon, from, to, tradeskill, locked, give = castInfo(name, false)
        if give then return title, text, icon, from, to, tradeskill, give("Cast-1"), locked, give(1), 1, 0 end
    end
    env.UnitChannelInfo = function(name)
        local title, text, icon, from, to, tradeskill, locked, give = castInfo(name, true)
        if give then return title, text, icon, from, to, tradeskill, locked, give(1), false, 0, 1 end
    end
    env.UnitClass = function(name)
        if name == "player" then return W.player.className, W.player.class, W.player.class == "DRUID" and 11 or 1 end
        local class = unit(name) and unit(name).class
        if class then return hide(class), hide(class), hide(1) end
    end
    env.UnitClassBase = function(name) return (select(2, env.UnitClass(name))) end
    env.RAID_CLASS_COLORS = {
        DRUID = { r = 1, g = 0.49, b = 0.04 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 },
        HUNTER = { r = 0.67, g = 0.83, b = 0.45 },
    }
    -- Takes a secret class too, for a secret color.
    env.C_ClassColor = { GetClassColor = function(className)
        assert(className ~= nil, "GetClassColor: no class")
        local color, hidden = env.RAID_CLASS_COLORS[M.reveal(className)], env.issecretvalue(className)
        if color and hidden then return { r = M.secret(color.r), g = M.secret(color.g), b = M.secret(color.b) } end
        return color
    end }
    -- What the group's frames show, per member (W.party).
    local function memberField(name, key) return unit(name) and unit(name)[key] end
    env.PLAYER_OFFLINE, env.DEAD = "Offline", "Dead"
    env.UnitIsConnected = function(name) return unit(name) ~= nil and not memberField(name, "offline") end
    env.UnitIsGhost = function(name) return memberField(name, "ghost") == true end
    env.UnitIsGroupLeader = function(name) return hide(memberField(name, "leader") == true) end
    env.UnitIsPVPFreeForAll = function(name) return memberField(name, "pvp") == "FFA" end
    env.UnitIsPVP = function(name) return hide(memberField(name, "pvp") ~= nil) end
    env.UnitFactionGroup = function(name) return memberField(name, "faction") or "Alliance", "Alliance" end
    env.UnitThreatSituation = function(name) return hide(memberField(name, "threat")) end
    env.GetClassAtlas = function(className) return "classicon-" .. className end
    env.GetThreatStatusColor = function(status)
        return unpack(({ [0] = { 0.7, 0.7, 0.7 }, { 1, 1, 0.5 }, { 1, 0.6, 0 }, { 1, 0, 0 } })[status])
    end
    env.UnitPhaseReason = function(name) return hide(memberField(name, "phase")) end
    env.UnitInOtherParty = function(name) return memberField(name, "otherGroup") == true end
    env.UnitHasIncomingResurrection = function(name) return memberField(name, "resurrected") == true end
    env.GetReadyCheckStatus = function(name) return memberField(name, "ready") end
    env.C_IncomingSummon = {
        HasIncomingSummon = function(name) return memberField(name, "summon") ~= nil end,
        IncomingSummonStatus = function(name) return memberField(name, "summon") or 0 end,
    }
    -- Always secret: whether it is in range, and whether the game could check it (not for the player).
    env.UnitInRange = function(name)
        return M.secret(unit(name) ~= nil and name ~= "player" and not memberField(name, "notInRange")),
            M.secret(unit(name) ~= nil and name ~= "player")
    end
    -- Always secret, but nil without any heal. myHeals: the player's, among the unit's heals.
    env.UnitGetIncomingHeals = function(name, healer)
        local heals = memberField(name, healer == "player" and "myHeals" or "heals")
        return heals and M.secret(heals)
    end
    env.UnitGetTotalAbsorbs = function(name) return M.secret(memberField(name, "shields") or 0) end
    env.UnitGetTotalHealAbsorbs = function(name) return M.secret(memberField(name, "healAbsorbs") or 0) end
    -- Blizzard's tooltip of a unit's frame.
    env.UnitFrame_OnEnter = function(frame) W.tooltip = frame.unit end
    env.UnitFrame_OnLeave = function() W.tooltip = nil end
    env.GameTooltip = {
        SetOwner = function(_, frame) W.tooltipOwner = frame end,
        SetText = function(_, text) W.tooltip = text end,
        Hide = function() W.tooltip = nil end,
    }
    env.UnitExists = function(name) return unit(name) ~= nil end
    -- Secret while the game restricts comparing units: here, with the other secrets.
    env.UnitIsUnit = function(a, b) return hide(unit(a) ~= nil and unit(a) == unit(b)) end
    env.UnitIsDead = function(name) return unit(name) and unit(name).dead or false end
    env.UnitIsDeadOrGhost = function(name) return env.UnitIsDead(name) or env.UnitIsGhost(name) end
    env.UnitIsVisible = function(name) return unit(name) ~= nil and not unit(name).far end
    env.UnitIsTapDenied = function(name) return unit(name) and unit(name).tapDenied or false end
    env.UnitAffectingCombat = function(name) return unit(name) ~= nil and unit(name).fighting == true end
    env.UnitDetailedThreatSituation = function(name, mob)
        assert(name == "player")
        local u = unit(mob)
        if u and u.threatStatus then return hide(u.attacksPlayer == true), hide(u.threatStatus) end
    end
    env.UnitClassification = function(name) return unit(name) and unit(name).classification or "normal" end
    env.UnitIsBossMob = function(name) return unit(name) and unit(name).boss or false end
    -- Always secret for addons, but nil without a marker; anything without the unit.
    env.GetRaidTargetIndex = function(name)
        if not unit(name) then return M.secret(1) end
        return unit(name).marker and M.secret(unit(name).marker)
    end
    env.UnitReaction = function(name, other)
        assert(other == "player")
        return unit(name) and unit(name).reaction
    end
    -- The name is secret while the game restricts the unit's identity: here, with the other secrets.
    env.UnitName = function(name) return hide(unit(name) and (unit(name).name or "Wolf")) end
    env.GetMaxPlayerLevel = function() return 60 end
    env.UnitEffectiveLevel = function(name) return unit(name) and (unit(name).level or 10) or 0 end
    env.UnitCanAttack = function(name, other)
        assert(name == "player")
        local u = unit(other)
        if not u then return false end
        if u.canAttack ~= nil then return u.canAttack end
        return (u.reaction or 4) <= 4 -- hostile or neutral
    end
    env.C_PlayerInfo = {
        GetContentDifficultyCreatureForPlayer = function(name)
            assert(name == "target")
            return W.target and W.target.difficulty or 2
        end,
    }
    -- Blizzard's QuestDifficultyColors, by Enum.RelativeContentDifficulty.
    local DIFFICULTY_COLORS = {
        [0] = { r = 0.5, g = 0.5, b = 0.5 }, [1] = { r = 0.25, g = 0.75, b = 0.25 }, [2] = { r = 1, g = 0.82, b = 0 },
        [3] = { r = 1, g = 0.5, b = 0.25 }, [4] = { r = 1, g = 0.1, b = 0.1 },
    }
    env.GetDifficultyColor = function(difficulty) return DIFFICULTY_COLORS[difficulty] or DIFFICULTY_COLORS[2] end
    env.UnitHealth = function(name) return hide(unit(name) and unit(name).health or 0) end
    env.UnitHealthMax = function(name) return hide(unit(name) and unit(name).healthMax or 0) end
    -- Curves: given, the game evaluates the percentage (0 to 1) through it.
    env.UnitHealthPercent = function(name, _, curve)
        local u = unit(name)
        local percent = u and u.health and u.health / u.healthMax or 0
        return hide(curve and curve:value(percent) or percent)
    end
    env.UnitPowerType = function(name)
        if W.loading then return end -- W.loading: the player isn't loaded, the game returns nothing
        local powerType = memberField(name, "powerType") or 0
        return powerType, POWER_TOKENS[powerType]
    end
    local function powerOf(name, key, powerType)
        return hide((memberField(name, key) or {})[powerType or memberField(name, "powerType") or 0] or 0)
    end
    env.UnitPower = function(name, powerType) return powerOf(name, "power", powerType) end
    env.UnitPowerMax = function(name, powerType) return powerOf(name, "powerMax", powerType) end
    env.UnitPowerPercent = function(name, powerType, _, curve)
        assert(name == "player")
        powerType = powerType or W.player.powerType
        local percent = W.player.power[powerType] / W.player.powerMax[powerType]
        return hide(curve and curve:value(percent) or percent)
    end
    env.GetComboPoints = function(name, on)
        assert(name == "player" and on == "target")
        return hide(W.target and W.player.comboPoints or 0)
    end
    -- W.battleground: the auras are secret there out of combat too.
    local function aurasSecret() return W.inCombat or W.battleground == true end
    env.C_Secrets = { GetPowerTypeSecrecy = function() return 1 end, ShouldAurasBeSecret = aurasSecret }
    -- The player's buffs: secret in combat.
    local function readableBuff(buff)
        if not buff or not W.inCombat then return buff end
        return { name = M.secret(buff.name), spellId = M.secret(buff.spellId), applications = M.secret(buff.applications) }
    end
    env.C_UnitAuras = {
        GetPlayerAuraBySpellID = function(spellID)
            for _, buff in ipairs(W.buffs) do
                if buff.spellId == spellID then return readableBuff(buff) end
            end
        end,
        -- Nothing for a secret aura, nor for a unit too far.
        GetAuraDataBySpellName = function(unitName, spellName, filter)
            W.auraReads = (W.auraReads or 0) + 1
            local mine = filter == "HELPFUL|PLAYER" -- the buffs cast by the player only: those with `mine`
            assert(type(spellName) == "string" and (mine or filter == "HELPFUL"), "GetAuraDataBySpellName: a buff's name")
            local u = unit(unitName)
            if aurasSecret() or not u or u.far then return end
            for _, buff in ipairs(unitName == "player" and W.buffs or u.buffs or {}) do
                if buff.name == spellName and (buff.mine or not mine) then return buff end
            end
        end,
        GetAuraDataByIndex = function(unitName, index, filter)
            assert(unitName == "player" and filter == "HELPFUL", "GetAuraDataByIndex: the player's buffs only")
            return readableBuff(W.buffs[index])
        end,
    }

    -- Spells -----------------------------------------------------------------
    local function known(id) return W.spells[id] ~= nil and W.spells[id].known == true end
    -- The spellbook: a hidden page, then the player's, with the spells not learned yet, by ID.
    local function spellBook()
        local lines, slots = { { shouldHide = true }, { shouldHide = false } }, {}
        for _, line in ipairs(lines) do
            line.itemIndexOffset = #slots
            for id, spell in pairs(W.spells) do
                if (spell.hidden == true) == line.shouldHide then slots[#slots + 1] = id end
            end
            line.numSpellBookItems = #slots - line.itemIndexOffset
        end
        table.sort(slots, function(a, b)
            local hiddenA, hiddenB = W.spells[a].hidden == true, W.spells[b].hidden == true
            if hiddenA ~= hiddenB then return hiddenA end
            return a < b
        end)
        return lines, slots
    end
    env.C_SpellBook = {
        IsSpellKnown = known,
        GetNumSpellBookSkillLines = function() return #(spellBook()) end,
        GetSpellBookSkillLineInfo = function(i) return (spellBook())[i] end,
        GetSpellBookItemInfo = function(slot, bank)
            assert(bank == env.Enum.SpellBookSpellBank.Player, "the player's spellbook")
            local id = select(2, spellBook())[slot]
            local spell = id and W.spells[id]
            if not spell then return end
            local types = env.Enum.SpellBookItemType
            return { spellID = id, name = spell.name, isPassive = spell.passive == true,
                     itemType = spell.known and types.Spell or types.FutureSpell }
        end,
        IsSpellBookItemLowRank = function(slot, bank)
            assert(bank == env.Enum.SpellBookSpellBank.Player, "the player's spellbook")
            return W.spells[select(2, spellBook())[slot]].lowRank == true
        end,
    }
    -- Items ------------------------------------------------------------------
    env.C_Item = {
        GetItemNameByID = function(id) return W.items[id] and W.items[id].name end,
        GetItemIconByID = function(id) return W.items[id] and W.items[id].icon end,
        GetItemSpell = function(id) if W.items[id] and W.items[id].use then return "Use", 1 end end,
        GetItemCount = function(id) return W.items[id].count end,
        GetItemCooldown = function(id) return unpack(W.items[id].cooldown or { 0, 0 }) end,
    }
    env.C_Container = {
        GetContainerNumSlots = function(bag) return #(W.bags[bag] or {}) end,
        GetContainerItemID = function(bag, slot) return W.bags[bag][slot] end,
    }
    env.GetInventoryItemID = function(name, slot)
        assert(name == "player")
        return W.worn[slot]
    end
    env.INVSLOT_FIRST_EQUIPPED, env.INVSLOT_LAST_EQUIPPED = 1, 19
    env.BACKPACK_CONTAINER, env.NUM_BAG_SLOTS = 0, 4
    env.C_Spell = {
        GetSpellName = function(id) return W.spells[id] and W.spells[id].name end,
        -- nil when it can't tell: a spell not known, no such unit, or one too far.
        IsSpellInRange = function(spellName, name)
            local u = unit(name)
            for _, spell in pairs(W.spells) do
                if u and not u.far and spell.name == spellName and spell.known then return not u.outOfRange end
            end
        end,
        GetSpellTexture = function(id) return W.spells[id] and W.spells[id].texture end,
        IsSpellHarmful = function(id) return W.spells[id] ~= nil and W.spells[id].harmful == true end,
        -- By name: the player's own spells only. W.secretCastTimes: the game hides cast times.
        GetSpellInfo = function(nameOrID)
            for id, spell in pairs(W.spells) do
                if id == nameOrID or (spell.name == nameOrID and spell.known) then
                    local castTime = spell.castTime or 0
                    return { name = spell.name, spellID = id,
                             castTime = W.secretCastTimes and M.secret(castTime) or castTime }
                end
            end
        end,
        -- W.secretCosts: the game hides costs (it never did in game).
        GetSpellPowerCost = function(id)
            local spell = W.spells[id]
            if not spell or spell.cost == nil then return {} end
            return { { type = 0, cost = W.secretCosts and M.secret(spell.cost) or spell.cost } }
        end,
        -- Like the game: isOnGCD only during SPELL_UPDATE_COOLDOWN, nil otherwise.
        GetSpellCooldown = function(id)
            local spell = W.spells[id]
            if not spell then return nil end
            local cooldown = spell.cooldown or { isActive = false, isOnGCD = false }
            local onGCD = W.firing == "SPELL_UPDATE_COOLDOWN" and cooldown.isOnGCD or nil
            return { isActive = cooldown.isActive, isOnGCD = onGCD }
        end,
        -- A duration object: the cooldown's seconds left (spell.cooldown.left), the
        -- global cooldown's left out if asked.
        GetSpellCooldownDuration = function(id, ignoreGCD)
            local spell = W.spells[id]
            if not spell then return nil end
            local cooldown = spell.cooldown or {}
            local left = (cooldown.isOnGCD and ignoreGCD) and 0 or cooldown.left or 0
            return { spellID = id, ignoreGCD = ignoreGCD, left = left }
        end,
    }
    -- The game writes a duration's time left into its font string: "<n> s" here.
    local Binding = {}
    Binding.__index = Binding
    function Binding:SetFontString(fontString) self.fontString = fontString end
    function Binding:SetFormatter(formatter) self.formatter = formatter end
    function Binding:SetZeroDurationText(text) self.zeroText = text end
    function Binding:SetExpiredText(text) self.expiredText = text end
    function Binding:SetEnabled(enabled) self.enabled = enabled end
    function Binding:SetDuration(duration)
        self.duration = duration
        if self.enabled and self.fontString then
            self.fontString:SetText(duration.left > 0 and ("%d s"):format(duration.left) or self.zeroText)
        end
    end
    env.C_DurationUtil = {
        CreateDurationTextBinding = function() return setmetatable({}, Binding) end,
        CreateDuration = function()
            local duration = { left = 0 }
            function duration:SetTimeFromStart(start, seconds)
                self.left = math.max(start + seconds - env.GetTime(), 0)
            end
            function duration:SetTimeSpan(from, to) self.from, self.to = from, to end
            return duration
        end,
    }
    env.AuraContainerInbound = { GetDefaultAuraDurationFormatter = function() return { kind = "aura durations" } end }
    env.SOUNDKIT = { ALARM_CLOCK_WARNING_2 = 12867, ALARM_CLOCK_WARNING_3 = 12889 }
    env.PlaySound = function(id) W.sounds[#W.sounds + 1] = id end

    -- Game settings ----------------------------------------------------------
    env.GetCVarBool = function(name) return W.cvars[name] == "1" end
    env.SetCVar = function(name, value)
        if W.inCombat then W.blocked[#W.blocked + 1] = "SetCVar " .. name; return end
        W.cvars[name] = tostring(value)
    end
    env.C_EditMode = {
        GetAccountSettings = function()
            local list = {}
            for setting, value in pairs(W.editMode) do list[#list + 1] = { setting = setting, value = value } end
            return list
        end,
        SetAccountSetting = function(setting, value) W.editMode[setting] = value end,
    }
    env.C_AddOns = {
        GetAddOnMetadata = function(name, field)
            assert(name == "Instinct")
            return M.tocField(M.ADDON_DIR, field)
        end,
    }
    env.DISPLAY_PERSONAL_RESOURCE = "Personal Resource Display"

    -- Constants ----------------------------------------------------------------
    env.Enum = {
        PowerType = { Mana = 0, Rage = 1, Focus = 2, Energy = 3, ComboPoints = 4 },
        LuaCurveType = { Linear = 0, Step = 1 },
        DurationTextBindingProperty = { RemainingDuration = 0, RemainingPercent = 1 },
        StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
        EditModeAccountSetting = { ShowPersonalResourceDisplay = PRD_SETTING },
        CustomAuraButtonDispelTypeTextureStyle = { Border = 0, BorderWithIcon = 1, Icon = 2, PreserveAsset = 3,
                                                   CustomAsset = 4 },
        SpellBookSpellBank = { Player = 0, Pet = 1 },
        SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 },
        SummonStatus = { None = 0, Pending = 1, Accepted = 2, Declined = 3 },
        RelativeContentDifficulty = { Trivial = 0, Easy = 1, Fair = 2, Difficult = 3, Impossible = 4 },
    }
    env.PowerBarColor = {
        MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 }, ENERGY = { r = 1, g = 1, b = 0 },
    }
    env.PowerBarColor[0], env.PowerBarColor[1], env.PowerBarColor[3] =
        env.PowerBarColor.MANA, env.PowerBarColor.RAGE, env.PowerBarColor.ENERGY
    env.CreateColor = function(r, g, b, a)
        return { r = r, g = g, b = b, a = a, GetRGB = function(self) return self.r, self.g, self.b end }
    end

    -- Curves: linear between their points, or in steps, flat beyond them. The
    -- game evaluates them (value), secret values included.
    local Curve = {}
    Curve.__index = Curve
    function Curve:SetType(curveType) self.curveType = curveType end
    function Curve:AddPoint(x, y)
        self.points[#self.points + 1] = { x, y }
        table.sort(self.points, function(a, b) return a[1] < b[1] end)
    end
    function Curve:value(x)
        local p = self.points
        if self.curveType == env.Enum.LuaCurveType.Step then -- the last point at or before x
            local y = p[1][2]
            for i = 2, #p do
                if x >= p[i][1] then y = p[i][2] end
            end
            return y
        end
        if x <= p[1][1] then return p[1][2] end
        for i = 2, #p do
            if x <= p[i][1] then
                local a, b = p[i - 1], p[i]
                return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
            end
        end
        return p[#p][2]
    end
    local function newCurve() return setmetatable({ points = {} }, Curve) end
    -- One value or the other, by a boolean that can be secret: secret then, or if they are.
    local function chooseValue(boolean, ifTrue, ifFalse)
        assert(type(M.reveal(boolean)) == "boolean" and type(M.reveal(ifTrue)) == "number"
            and type(M.reveal(ifFalse)) == "number", "a boolean and two values")
        local value = M.reveal(M.reveal(boolean) and ifTrue or ifFalse)
        return (isSecret(boolean) or isSecret(ifTrue) or isSecret(ifFalse)) and M.secret(value) or value
    end
    env.C_CurveUtil = { CreateCurve = newCurve, CreateColorCurve = newCurve, -- colors: Step curves only
                        EvaluateColorValueFromBoolean = chooseValue }
    env.C_StringUtil = { CreateAbbreviatedNumberFormatter = function() return { kind = "abbreviated number" } end }
    -- The game's atlases the addon uses, nil for the others. Their sizes on
    -- WoW Forever aren't known: made up.
    local ATLASES = {
        ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold"] = { 99, 96 },
        ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged"] = { 120, 100 },
        ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged"] = { 110, 98 },
    }
    env.C_Texture = {
        GetAtlasInfo = function(name)
            local a = ATLASES[name]
            return a and { width = a[1], height = a[2] }
        end,
    }
    local scaleTo100 = newCurve()
    scaleTo100:AddPoint(0, 0)
    scaleTo100:AddPoint(1, 100)
    env.CurveConstants = { ScaleTo100 = scaleTo100 }

    ---------------------------------------------------------------------------
    -- Widgets. Each one records what it was given, secrets revealed.
    ---------------------------------------------------------------------------

    -- What the game forbids addons in combat, on a secure frame and on all it
    -- hangs on: its parents and the frames it is anchored to, and theirs
    -- (warcraft.wiki.gg, API_ScriptRegion_IsProtected). Stopping a drag begun
    -- before the fight is allowed.
    local PROTECTED = {
        Show = true, Hide = true, SetPoint = true, ClearAllPoints = true, SetAllPoints = true, StartMoving = true,
        SetSize = true, SetWidth = true, SetHeight = true, SetScale = true, SetFrameLevel = true, SetParent = true,
        EnableMouse = true, SetMouseClickEnabled = true, SetMouseMotionEnabled = true, SetPassThroughButtons = true,
        SetClampedToScreen = true, SetAttribute = true, RegisterForClicks = true,
    }
    W.secureFrames = {}
    function W.isProtected(region)
        local seen = {}
        local function hangsOnIt(frame)
            if not frame or frame == W.UIParent or seen[frame] then return false end
            if frame == region then return true end
            seen[frame] = true
            if hangsOnIt(frame.parent) then return true end
            for _, point in ipairs(frame.points) do
                if hangsOnIt(point[2]) then return true end
            end
            return false
        end
        for _, frame in ipairs(W.secureFrames) do
            if hangsOnIt(frame) then return true end
        end
        return false
    end
    local function blocked(region, method)
        if not (W.inCombat and PROTECTED[method] and W.isProtected(region)) then return false end
        W.blocked[#W.blocked + 1] = (region.name or region.objectType) .. ":" .. method
        return true
    end

    local function runScript(frame, name, ...)
        W.call(frame.scripts and frame.scripts[name], frame, ...)
        for _, hook in ipairs(frame.hooks and frame.hooks[name] or {}) do W.call(hook, frame, ...) end
    end

    -- A frame's child frames are in its `children`, its textures and texts in
    -- its `regions`, in the order of their creation.
    local Region = {}
    Region.__index = Region
    local function newRegion(class, objectType, parent, list)
        local region = setmetatable({
            objectType = objectType, parent = parent, points = {}, shown = true, alpha = 1,
            width = 0, height = 0, children = {}, regions = {},
        }, class)
        if parent then table.insert(parent[list], region) end
        return region
    end
    function Region:GetParent() return self.parent end
    function Region:SetParent(parent)
        if blocked(self, "SetParent") then return end
        self.parent = parent
    end
    function Region:Show() if not blocked(self, "Show") then self.shown = true end end
    function Region:Hide() if not blocked(self, "Hide") then self.shown = false end end
    function Region:SetShown(shown) if shown then self:Show() else self:Hide() end end
    function Region:IsShown() return self.shown end
    function Region:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function Region:SetAlpha(alpha) self.alpha = M.reveal(alpha) end
    function Region:SetAlphaFromBoolean(boolean, ifTrue, ifFalse) self:SetAlpha(chooseValue(boolean, ifTrue, ifFalse)) end
    -- Test helper: the opacity seen, its parents' included.
    function Region:seenAlpha() return self.alpha * (self.parent and self.parent:seenAlpha() or 1) end
    -- SetPoint(point [, relativeTo [, relativePoint]] [, x, y]), stored as
    -- { point, relativeTo, relativePoint, x, y }. The same point is replaced.
    function Region:SetPoint(point, a, b, c, d)
        if blocked(self, "SetPoint") then return end
        local relativeTo, relativePoint, x, y
        if type(a) == "table" then
            relativeTo = a
            if type(b) == "string" then relativePoint, x, y = b, c, d else relativePoint, x, y = point, b, c end
        else
            relativeTo, relativePoint, x, y = self.parent, point, a, b
        end
        for i, p in ipairs(self.points) do
            if p[1] == point then table.remove(self.points, i); break end
        end
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x or 0, y or 0 }
    end
    function Region:SetAllPoints(relativeTo)
        if blocked(self, "SetAllPoints") then return end
        self.points = { { "ALL", relativeTo or self.parent } }
    end
    function Region:ClearAllPoints() if not blocked(self, "ClearAllPoints") then self.points = {} end end
    function Region:GetPoint(i) return unpack(self.points[i or 1]) end
    -- Test helper: the anchor of a point ({ point, relativeTo, relativePoint, x, y }).
    function Region:anchor(point)
        for _, p in ipairs(self.points) do if p[1] == point then return p end end
    end
    function Region:resize(width, height)
        local changed = width ~= self.width or height ~= self.height
        self.width, self.height = width, height
        if changed then runScript(self, "OnSizeChanged", width, height) end
    end
    function Region:SetSize(width, height) if not blocked(self, "SetSize") then self:resize(width, height) end end
    function Region:SetWidth(width) if not blocked(self, "SetWidth") then self:resize(width, self.height) end end
    function Region:SetHeight(height) if not blocked(self, "SetHeight") then self:resize(self.width, height) end end
    function Region:GetHeight() return self.height end
    function Region:GetWidth() return self.width end
    -- From the bottom left of the screen, for a frame anchored to it.
    local function side(region, axis, size, sides)
        local point = region.points[1]
        assert(point[2] == W.UIParent, "not on the screen's sides")
        local function share(name) return name:find(sides[1]) and 0 or name:find(sides[2]) and 1 or 0.5 end
        return W.UIParent[size] * share(point[3]) + point[axis] - region[size] * share(point[1])
    end
    function Region:GetLeft() return side(self, 4, "width", { "LEFT", "RIGHT" }) end
    function Region:GetTop() return side(self, 5, "height", { "BOTTOM", "TOP" }) + self.height end
    function Region:GetSize() return self.width, self.height end

    local Texture = setmetatable({}, { __index = Region })
    Texture.__index = Texture
    function Texture:SetTexture(path) self.texture = M.reveal(path) end
    function Texture:SetVertexColor(r, g, b) self.vertexColor = env.CreateColor(r, g, b) end
    function Texture:SetVertexColorFromBoolean(boolean, ifTrue, ifFalse)
        assert(type(M.reveal(boolean)) == "boolean" and ifTrue.GetRGB and ifFalse.GetRGB, "a boolean and two colors")
        self.vertexColor = M.reveal(boolean) and ifTrue or ifFalse
    end
    function Texture:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
    function Texture:SetGradient(orientation, from, to) self.gradient = { orientation, from, to } end
    function Texture:SetTexCoord(...) self.texCoord = { ... } end
    function Texture:SetAtlas(name) self.atlas = name end
    function Texture:SetSpriteSheetCell(cell, rows, columns)
        assert(not isSecret(rows) and not isSecret(columns), "secret rows or columns")
        self.cell = ("%d of %dx%d"):format(M.reveal(cell), rows, columns)
    end
    function Texture:SetDesaturated(desaturated) self.desaturated = desaturated end

    local FontString = setmetatable({}, { __index = Region })
    FontString.__index = FontString
    -- False for a file the game doesn't see yet (added since it started).
    function FontString:SetFont(path, size, flags)
        if W.missingFiles[path] then return false end
        self.font = { path, size, flags }
        self.fontChanges = (self.fontChanges or 0) + 1
        return true
    end
    function FontString:GetFont() return unpack(self.font) end
    function FontString:SetShadowOffset(x, y) self.shadowOffset = { x, y } end
    function FontString:SetShadowColor(r, g, b, a) self.shadowColor = { r, g, b, a } end
    function FontString:SetText(text)
        self.textSecret = isSecret(text)
        self.text = M.reveal(text)
    end
    function FontString:SetWordWrap(wrap) self.wordWrap = wrap end
    function FontString:SetJustifyH(justify) self.justifyH = justify end
    function FontString:SetTextColor(r, g, b) self.textColor = { M.reveal(r), M.reveal(g), M.reveal(b) } end

    local Frame = setmetatable({}, { __index = Region })
    Frame.__index = Frame
    function Frame:CreateTexture(_, layer, _, subLevel)
        local texture = newRegion(Texture, "Texture", self, "regions")
        texture.layer, texture.subLevel = layer, subLevel
        return texture
    end
    function Frame:CreateFontString(_, layer)
        local text = newRegion(FontString, "FontString", self, "regions")
        text.layer = layer
        return text
    end
    function Frame:SetScale(scale) if not blocked(self, "SetScale") then self.scale = scale end end
    function Frame:GetScale() return self.scale or 1 end
    function Frame:SetFrameLevel(level) if not blocked(self, "SetFrameLevel") then self.level = level end end
    function Frame:SetPassThroughButtons(...)
        if not blocked(self, "SetPassThroughButtons") then self.passThrough = { ... } end
    end
    function Frame:GetFrameLevel() return self.level end
    function Frame:EnableMouse(enabled) if not blocked(self, "EnableMouse") then self.mouse = enabled end end
    function Frame:SetMouseMotionEnabled(enabled)
        if not blocked(self, "SetMouseMotionEnabled") then self.mouseMotion = enabled end
    end
    function Frame:SetMouseClickEnabled(enabled)
        if not blocked(self, "SetMouseClickEnabled") then self.mouseClick = enabled end
    end
    function Frame:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnShow" then showWatched[self] = self:IsVisible() end
    end
    function Frame:SetClipsChildren(clips) self.clips = clips end
    function Frame:SetFrameStrata(strata) self.strata = strata end
    function Frame:GetScript(name) return self.scripts[name] end
    function Frame:HookScript(name, fn)
        self.hooks[name] = self.hooks[name] or {}
        table.insert(self.hooks[name], fn)
    end
    function Frame:RegisterEvent(event)
        assert(KNOWN_EVENTS[event], "unknown event " .. event)
        self.events[event] = true
    end
    function Frame:RegisterUnitEvent(event, ...)
        assert(KNOWN_EVENTS[event], "unknown event " .. event)
        self.events[event] = { ... }
    end
    function Frame:SetClampedToScreen(clamped)
        if not blocked(self, "SetClampedToScreen") then self.clamped = clamped end
    end
    function Frame:SetMovable(movable) self.movable = movable end
    function Frame:RegisterForDrag(button) self.dragButton = button end
    function Frame:StartMoving() if not blocked(self, "StartMoving") then self.moving = true end end
    function Frame:StopMovingOrSizing() self.moving = false end
    local Animation = {}
    Animation.__index = Animation
    function Animation:SetScaleFrom(x, y) self.from = { x, y } end
    function Animation:SetScaleTo(x, y) self.to = { x, y } end
    function Animation:SetFromAlpha(alpha) self.fromAlpha = alpha end
    function Animation:SetToAlpha(alpha) self.toAlpha = alpha end
    function Animation:SetDuration(duration) self.duration = duration end
    function Animation:SetOrder(order) self.order = order end
    local AnimationGroup = {}
    AnimationGroup.__index = AnimationGroup
    function AnimationGroup:CreateAnimation(animationType)
        local animation = setmetatable({ animationType = animationType }, Animation)
        self.animations[#self.animations + 1] = animation
        return animation
    end
    function AnimationGroup:Play() self.plays = self.plays + 1 end
    function AnimationGroup:Stop() self.stops = self.stops + 1 end
    function AnimationGroup:SetPlaying(playing) self.playing = playing end
    function AnimationGroup:SetLooping(looping) self.looping = looping end
    function Animation:SetFlipBookRows(rows) self.rows = rows end
    function Animation:SetFlipBookColumns(columns) self.columns = columns end
    function Animation:SetFlipBookFrames(frames) self.frames = frames end
    function Region:CreateAnimationGroup()
        return setmetatable({ parent = self, plays = 0, stops = 0, animations = {} }, AnimationGroup)
    end

    local StatusBar = setmetatable({}, { __index = Frame })
    StatusBar.__index = StatusBar
    -- The fill, apart from the regions the addon creates.
    function StatusBar:SetStatusBarTexture(path)
        self.fills = {}
        newRegion(Texture, "Texture", self, "fills"):SetTexture(path)
    end
    function StatusBar:GetStatusBarTexture() return self.fills[1] end
    function StatusBar:SetStatusBarColor(r, g, b) self.color = { r, g, b } end
    function StatusBar:SetReverseFill(reversed) self.reversed = reversed end
    function StatusBar:SetMinMaxValues(min, max) self.min, self.max = M.reveal(min), M.reveal(max) end
    function StatusBar:SetValue(value, interpolation)
        self.value, self.interpolation = M.reveal(value), interpolation
    end
    -- From then on, the game moves the bar by itself.
    function StatusBar:SetTimerDuration(duration) self.timer = { from = duration.from, to = duration.to } end

    local Button = setmetatable({}, { __index = Frame })
    Button.__index = Button
    function Button:RegisterForClicks(...)
        if not blocked(self, "RegisterForClicks") then self.clicks = { ... } end
    end
    function Button:SetAttribute(name, value)
        if not blocked(self, "SetAttribute") then self.attributes[name] = value end
    end
    function Button:GetAttribute(name) return self.attributes[name] end
    -- Test helper: a left click with the mouse, press then release, as the game
    -- gives it to a secure action button (SecureActionButton_OnClick): it acts
    -- on the press if "useOnKeyDown" (or else the CVar ActionButtonUseKeyDown)
    -- says so, on the release otherwise, and only on what it is registered for.
    -- A secure unit button (SecureUnitButton_OnClick) acts on each click it is
    -- registered for. mouseButton: "LeftButton" by default.
    -- W.casts: { spell or item, unit } of each spell cast or item used;
    -- W.macros: the text of each macro run;
    -- W.targeted: each unit targeted; W.menus: the unit of each menu opened.
    function Button:click(mouseButton)
        if not self:IsVisible() then return end -- a hidden button can't be clicked
        mouseButton = mouseButton or "LeftButton"
        for _, name in ipairs(self.passThrough or {}) do if name == mouseButton then return end end
        local registered = {}
        for _, kind in ipairs(self.clicks or {}) do registered[kind] = true end
        local number = mouseButton == "RightButton" and 2 or 1
        local actionType = self.attributes["*type" .. number] or self.attributes.type
        local useOnKeyDown = self.attributes.useOnKeyDown
        if useOnKeyDown == nil then useOnKeyDown = W.cvars.ActionButtonUseKeyDown == "1" end
        for _, down in ipairs({ true, false }) do
            local suffix = down and "Down" or "Up"
            local acts = (registered[mouseButton .. suffix] or registered["Any" .. suffix])
                and (self.template == "SecureUnitButtonTemplate" or down == useOnKeyDown)
            if acts and actionType == "spell" then
                W.casts[#W.casts + 1] = { self.attributes["*spell" .. number] or self.attributes.spell, self.attributes.unit }
            elseif acts and actionType == "macro" then
                W.macros[#W.macros + 1] = self.attributes["*macrotext" .. number]
            elseif acts and actionType == "item" then
                W.casts[#W.casts + 1] = { self.attributes["*item" .. number] or self.attributes.item, self.attributes.unit }
            elseif acts and actionType == "target" then
                W.targeted[#W.targeted + 1] = self.attributes.unit
            elseif acts and actionType == "togglemenu" then
                W.menus[#W.menus + 1] = self.attributes.unit
            end
        end
    end

    -- Blizzard's SecureHandlerClickTemplate: a click runs the "_onclick" snippet, in
    -- combat too. The snippet sees no global, and of the frames only handles, with
    -- these methods, and in combat for secure frames only (RestrictedFrames.lua).
    local function handleOf(frame)
        assert(not W.inCombat or W.isProtected(frame), "Invalid frame handle")
        return {
            GetAttribute = function(_, name) return frame.attributes[name] end,
            SetAttribute = function(_, name, value)
                assert(not name:match("^_"), "Invalid attribute name")
                frame.attributes[name] = value
            end,
            GetFrameRef = function(_, label)
                local ref = frame.attributes["frameref-" .. label]
                return ref and handleOf(ref)
            end,
            Show = function() frame.shown = true end,
            Hide = function() frame.shown = false end,
        }
    end
    local SecureHandler = setmetatable({}, { __index = Button })
    SecureHandler.__index = SecureHandler
    function SecureHandler:SetFrameRef(label, frame) self:SetAttribute("frameref-" .. label, frame) end
    -- Test helper: a left click, which such a button takes on its release.
    function SecureHandler:click()
        if not self:IsVisible() then return end
        W.call(setfenv(assert(loadstring("local self = ...\n" .. self.attributes._onclick)), {}), handleOf(self))
        runScript(self, "PostClick", "LeftButton", false)
    end

    local Cooldown = setmetatable({}, { __index = Frame })
    Cooldown.__index = Cooldown
    function Cooldown:SetCooldown(start, duration) self.cooldown = { start, duration } end
    function Cooldown:Clear() self.cooldown = nil end
    function Cooldown:SetReverse(reverse) self.reverse = reverse end
    function Cooldown:SetHideCountdownNumbers(hideNumbers) self.hideNumbers = hideNumbers end

    local FRAME_TYPES = { Frame = Frame, StatusBar = StatusBar, Button = Button, Cooldown = Cooldown }
    local function newFrame(frameType, name, parent, template)
        local class = assert(FRAME_TYPES[frameType], "unknown frame type " .. frameType)
        if template == "SecureHandlerClickTemplate" then class = SecureHandler end
        local frame = newRegion(class, frameType, parent, "children")
        frame.name, frame.template = name, template
        frame.scripts, frame.hooks, frame.events, frame.attributes = {}, {}, {}, {}
        frame.level = parent and parent.level + 1 or 0
        if name then env[name] = frame end
        W.frames[#W.frames + 1] = frame
        return frame
    end
    W.UIParent = newFrame("Frame", "UIParent")
    W.UIParent:SetSize(1365, opts.screenHeight or 768)
    -- Blizzard's target frame: a secure unit button (TargetFrame), unless
    -- opts.noTargetFrame (replaced by another addon).
    if not opts.noTargetFrame then
        W.targetFrame = newFrame("Button", "TargetFrame", W.UIParent, "TargetFrameTemplate")
        table.insert(W.secureFrames, W.targetFrame)
    end

    -- Its player's frame, its group's, both styles in PartyFrame, and its raid's
    -- cells, unless opts.noGroupFrames.
    if not opts.noGroupFrames then
        for _, name in ipairs({ "PlayerFrame", "PartyFrame", "CompactRaidFrameContainer" }) do
            table.insert(W.secureFrames, newFrame("Frame", name, W.UIParent))
        end
    end
    -- In the player's frame: its pet's and its totems, and the cast bar once Edit
    -- Mode locks it there (PlayerFrame_AttachCastBar).
    newFrame("Frame", "PlayerBottomManagedFrameContainer", env.PlayerFrame or W.UIParent)
    newFrame("StatusBar", "PlayerCastingBarFrame", W.UIParent)
    env.PlayerFrame_AttachCastBar = function() env.PlayerCastingBarFrame:SetParent(env.PlayerFrame) end
    env.hooksecurefunc = function(name, hook)
        local original = env[name]
        env[name] = function(...)
            original(...)
            W.call(hook, ...)
        end
    end
    -- W.player.pet's `happiness` (1 to 3, for a hunter's), always told by the game but in no return for the others'.
    env.IsResting = function() return W.player.resting == true end
    env.HasPetUI = function() return W.player.pet ~= nil, W.player.pet ~= nil and W.player.class == "HUNTER" end
    env.C_PetInfo = { GetPetHappiness = function()
        if W.player.pet and W.player.pet.happiness then return hide(W.player.pet.happiness), 100, 0 end
    end }

    -- Blizzard's aura container for addons (CustomAuraContainerTemplate). For
    -- each group, the game creates icons in batches of 10 and lets the addon
    -- build their parts (initializeFrame); then it fills them itself, so the
    -- auras aren't simulated. Like the game, it refuses parts of the wrong type
    -- or outside the icon, and unknown aura filters.
    local AURA_BATCH = 10
    local AURA_FILTERS = {
        HELPFUL = true, HARMFUL = true, PLAYER = true, RAID = true, CANCELABLE = true,
        INCLUDE_NAME_PLATE_ONLY = true, CROWD_CONTROL = true, DISPELLABLE = true, IMPORTANT = true,
    }
    local function isDescendant(region, ancestor)
        local parent = region.parent
        while parent do
            if parent == ancestor then return true end
            parent = parent.parent
        end
        return false
    end
    -- An icon's part the game fills: button.bound[field], its options in button.boundOptions.
    local function bind(button, part, objectType, field, options)
        assert(type(part) == "table" and part.objectType == objectType, field .. ": expected a " .. objectType)
        assert(isDescendant(part, button), field .. ": must be a descendant of the aura button")
        button.bound[field], button.boundOptions[field] = part, options
    end
    local AuraButton = setmetatable({}, { __index = Frame })
    AuraButton.__index = AuraButton
    function AuraButton:SetIcon(texture) bind(self, texture, "Texture", "icon") end
    function AuraButton:SetDurationCooldown(cooldown) bind(self, cooldown, "Cooldown", "cooldown") end
    function AuraButton:SetApplicationCount(text, options) bind(self, text, "FontString", "count", options) end
    function AuraButton:SetDurationText(text, options) bind(self, text, "FontString", "duration", options) end
    -- dispelTextures: the textures it was given, several being allowed.
    function AuraButton:AddDispelTypeTexture(texture, options)
        bind(self, texture, "Texture", "dispel", options)
        self.dispelTextures = self.dispelTextures or {}
        table.insert(self.dispelTextures, texture)
    end
    -- Played by the game as an aura shows on the icon, stopped as it goes: its
    -- own animation group (its animations play on their group's frame).
    function AuraButton:AddAuraShownAnimation(group)
        assert(getmetatable(group) == AnimationGroup, "AddAuraShownAnimation: expected an AnimationGroup")
        assert(group.parent == self or isDescendant(group.parent, self),
            "AddAuraShownAnimation: must be the aura button's or a descendant's")
        self.shownAnimations[#self.shownAnimations + 1] = group
    end

    local AuraContainer = setmetatable({}, { __index = Frame })
    AuraContainer.__index = AuraContainer
    function AuraContainer:SetUnit(unitToken) self.unit = unitToken end
    function AuraContainer:GetUnit() return self.unit end
    function AuraContainer:UpdateAllAuras() self.refreshes = self.refreshes + 1 end
    local function checkFilter(filterString)
        for component in filterString:gmatch("[^| ]+") do
            assert(AURA_FILTERS[component:gsub("^!", "")], "unknown aura filter " .. component)
        end
    end
    -- The first batch comes with the group, the next ones once the auras need them, in combat too.
    function W.createAuraBatch(container, group)
        for _ = 1, AURA_BATCH do
            local button = newFrame("AuraButton", nil, container, "CustomAuraButtonTemplate")
            button.shown, button.bound, button.boundOptions = false, {}, {} -- until an aura is assigned
            button.shownAnimations = {}
            W.call(group.options.initializeFrame, button)
            group.frames[#group.frames + 1] = button
        end
    end
    local LAYOUT_OPTIONS = { elementSpacing = "number", lineSpacing = "number", groupSpacing = "number",
                             groupLineSpacing = "number", forceNewLine = "boolean" }
    function AuraContainer:AddAuraGroup(key, filterString, options)
        assert(type(key) == "string" and key ~= "" and not self.groupsByKey[key], "AddAuraGroup: bad or used key")
        checkFilter(filterString)
        local group = { key = key, filter = filterString, options = options or {}, frames = {} }
        for option, value in pairs(group.options.layout or {}) do
            assert(type(value) == LAYOUT_OPTIONS[option], "AddAuraGroup: bad layout option " .. option)
        end
        W.createAuraBatch(self, group)
        self.groups[#self.groups + 1] = group
        self.groupsByKey[key] = group
    end
    function AuraContainer:SetFlowLayoutMaximumLineSize(size)
        assert(size == nil or type(size) == "number", "maximumLineSize must be a number or nil")
        self.maximumLineSize = size
    end
    env.AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
    function AuraContainer:SetFlowLayoutAnchorPoint(point)
        assert(type(point) == "string", "anchorPoint must be a string")
        self.flowAnchor = point
    end
    function AuraContainer:SetFlowLayoutGrowthDirection(horizontal, vertical)
        assert(math.abs(horizontal) == 1 and math.abs(vertical) == 1, "a direction must be valid")
        self.flowX, self.flowY = horizontal, vertical
    end
    -- Where the game lays out each group's icons, "x,y" from the container's
    -- corner (flowAnchor), x to the right and y in the direction of the lines, for
    -- these numbers of auras: by group's key (Blizzard's AnchorUtil.ApplyFlowLayout).
    function W.auraPlaces(container, counts)
        local maximum = container.maximumLineSize or math.huge
        local places, x, y, lineHeight = {}, 0, 0, 0
        local function newLine(gap) x, y, lineHeight = 0, y + lineHeight + (gap or 0), 0 end
        for _, group in ipairs(container.groups) do
            local layout, list = group.options.layout or {}, {}
            local count = group.disabled and 0 or math.min(counts[group.key], group.options.maxFrameCount or math.huge)
            local gap = layout.groupSpacing or 0
            if x > 0 and count > 0 then -- after another group
                if layout.forceNewLine or gap > 0 and x + gap > maximum then
                    newLine(layout.groupLineSpacing)
                else
                    x = x + gap
                end
            end
            for i = 1, count do
                local width, height = group.frames[1]:GetSize()
                if x > 0 and x + width > maximum then newLine(layout.lineSpacing) end
                list[i] = ("%g,%g"):format(x, y)
                x, lineHeight = x + width + (layout.elementSpacing or 0), math.max(lineHeight, height)
            end
            places[group.key] = table.concat(list, " ")
        end
        return places
    end
    local function checkCandidateFilters(filters)
        assert(filters == nil or type(filters) == "table", "candidateFilters must be a table or nil")
        for _, field in ipairs({ "includeSpellIDs", "excludeSpellIDs", "includeDispelTypes" }) do
            assert(not filters or filters[field] == nil or type(filters[field]) == "table", field .. " must be a table or nil")
        end
    end
    -- One aura's icon, placed by the addon: built at once (initializeFrame).
    function AuraContainer:AddAuraSlot(key, filterString, options)
        assert(type(key) == "string" and key ~= "" and not self.slots[key], "AddAuraSlot: bad or used key")
        checkFilter(filterString)
        options = options or {}
        checkCandidateFilters(options.candidateFilters)
        local button = newFrame("AuraButton", nil, self, "CustomAuraButtonTemplate")
        button.shown, button.bound, button.boundOptions = false, {}, {} -- until an aura is assigned
        button.shownAnimations = {}
        W.call(options.initializeFrame, button)
        self.slots[key] = { key = key, filter = filterString, options = options, frame = button }
        return button
    end
    function AuraContainer:SetAuraSlotCandidateFilters(key, filters)
        local slot = assert(self.slots[key], "SetAuraSlotCandidateFilters: unknown slot")
        checkCandidateFilters(filters)
        slot.options.candidateFilters = filters
        self:UpdateAllAuras()
    end
    -- Like the game: a known group, a valid filter, and a refresh if it changed.
    function AuraContainer:SetAuraGroupFilterString(key, filterString)
        local group = assert(self.groupsByKey[key], "SetAuraGroupFilterString: unknown group")
        checkFilter(filterString)
        if group.filter ~= filterString then
            group.filter = filterString
            self:UpdateAllAuras()
        end
    end
    function AuraContainer:SetAuraGroupCandidateFilters(key, filters)
        local group = assert(self.groupsByKey[key], "SetAuraGroupCandidateFilters: unknown group")
        checkCandidateFilters(filters)
        group.options.candidateFilters = filters
        self:UpdateAllAuras()
    end
    function AuraContainer:SetAuraGroupEnabled(key, enabled)
        assert(type(enabled) == "boolean", "enabled must be a boolean")
        assert(self.groupsByKey[key], "SetAuraGroupEnabled: unknown group").disabled = not enabled
    end
    FRAME_TYPES.AuraButton, FRAME_TYPES.AuraContainer = AuraButton, AuraContainer

    env.CreateFrame = function(frameType, name, parent, template)
        assert(frameType ~= "AuraButton", "aura buttons are created by their container")
        local isSecure = template and template:match("^Secure")
        if isSecure and W.inCombat then
            W.blocked[#W.blocked + 1] = "CreateFrame " .. tostring(name)
        end
        local frame = newFrame(frameType, name, parent, template)
        if frameType == "AuraContainer" then
            assert(template == "CustomAuraContainerTemplate", "an aura container needs its template")
            frame.groups, frame.groupsByKey, frame.slots, frame.refreshes = {}, {}, {}, 0
        end
        if isSecure then
            table.insert(W.secureFrames, frame)
        end
        return frame
    end
    env.SetPortraitTexture = function(texture, unitName, disableMasking)
        texture.portrait, texture.masked = unitName, not disableMasking
        texture.draws = (texture.draws or 0) + 1
    end
    env.NumberFont_Outline_Med = { GetFont = function() return "Fonts\\ARIALN.TTF", 14, "OUTLINE" end }

    -- Events, to the frames registered for them, in the order of their creation.
    -- A unit event only goes to the frames registered for that unit.
    -- The game's unit watch (SecureStateDriver.lua): it shows a watched frame
    -- while its "unit" attribute exists, and hides it otherwise, in combat too.
    -- Registering is forbidden to addons in combat.
    local function refreshUnitWatch()
        for _, frame in ipairs(W.frames) do
            if frame.unitWatch then frame.shown = env.UnitExists(frame.attributes.unit) end
        end
    end
    env.RegisterUnitWatch = function(frame)
        if W.inCombat then W.blocked[#W.blocked + 1] = "RegisterUnitWatch"; return end
        frame.unitWatch = true
        refreshUnitWatch()
    end
    env.UnregisterUnitWatch = function(frame)
        if W.inCombat then W.blocked[#W.blocked + 1] = "UnregisterUnitWatch"; return end
        frame.unitWatch = nil
    end

    function W.fire(event, ...)
        assert(KNOWN_EVENTS[event], "unknown event " .. event)
        local unitName = ...
        local outer = W.firing
        W.firing = event
        for _, frame in ipairs(W.frames) do
            local registration = frame.events[event]
            local wanted = registration == true
            if type(registration) == "table" then
                for _, u in ipairs(registration) do wanted = wanted or u == unitName end
            end
            if wanted then W.call(frame.scripts.OnEvent, frame, event, ...) end
        end
        W.firing = outer
        refreshUnitWatch() -- the game checks units on its own
        W.runOnShow()
    end
    -- Callbacks of Blizzard's EventRegistry ("EditMode.Enter"...).
    env.EventRegistry = {
        RegisterCallback = function(_, event, fn, owner)
            W.callbacks[event] = W.callbacks[event] or {}
            table.insert(W.callbacks[event], { fn, owner })
        end,
    }
    function W.trigger(event, ...)
        for _, callback in ipairs(W.callbacks[event] or {}) do W.call(callback[1], callback[2], ...) end
    end

    -- The options' panel ----------------------------------------------------------
    env.Settings = {
        VarType = { Number = "number", Boolean = "boolean", String = "string" },
        RegisterVerticalLayoutCategory = function(name)
            local category = { name = name, id = 77, initializers = {} }
            function category:GetID() return self.id end
            W.category = category
            local layout = {
                AddInitializer = function(_, initializer) table.insert(category.initializers, initializer) end,
            }
            return category, layout
        end,
        RegisterAddOnSetting = function(category, variable, key, tbl, varType, name, default)
            assert(category == W.category, "setting outside the category")
            assert(type(tbl[key]) == varType, "setting " .. key .. " is not a " .. varType)
            local setting = { variable = variable, key = key, varType = varType, name = name, default = default }
            function setting:SetValueChangedCallback(fn) self.callback = fn end
            -- The player changes the value in the panel.
            function setting:SetValue(value)
                tbl[key] = value
                W.call(self.callback, self, value)
            end
            W.settings[key] = setting
            return setting
        end,
        CreateSliderOptions = function(min, max, step)
            local options = { min = min, max = max, step = step, formatters = {} }
            function options:SetLabelFormatter(labelType, fn) self.formatters[labelType] = fn end
            return options
        end,
        CreateSlider = function(category, setting, options, tooltip)
            local initializer = { kind = "slider", setting = setting, options = options, tooltip = tooltip }
            function initializer:SetParentInitializer(parent, modifier) self.parent, self.modifier = parent, modifier end
            setting.initializer = initializer
            table.insert(category.initializers, initializer)
            return initializer
        end,
        CreateControlTextContainer = function()
            local container = { data = {} }
            function container:Add(value, label)
                assert(type(label) == "string", "a choice without a label")
                table.insert(self.data, { value = value, label = label })
            end
            function container:GetData() return self.data end
            return container
        end,
        CreateDropdown = function(category, setting, options, tooltip)
            assert(type(options) == "function", "a dropdown's choices are a function")
            local initializer = { kind = "dropdown", setting = setting, options = options, tooltip = tooltip, predicates = {} }
            -- In the panel only while they all say so; the game checks them again at each change of a setting.
            function initializer:AddShownPredicate(predicate) table.insert(self.predicates, predicate) end
            function initializer:ShouldShow()
                for _, predicate in ipairs(self.predicates) do if not predicate() then return false end end
                return true
            end
            function initializer:SetParentInitializer(parent, modifier) self.parent, self.modifier = parent, modifier end
            setting.initializer = initializer
            table.insert(category.initializers, initializer)
            return initializer
        end,
        CreateCheckbox = function(category, setting, tooltip)
            local initializer = { kind = "checkbox", setting = setting, tooltip = tooltip }
            function initializer:SetParentInitializer(parent, modifier) self.parent, self.modifier = parent, modifier end
            setting.initializer = initializer
            table.insert(category.initializers, initializer)
            return initializer
        end,
        RegisterAddOnCategory = function(category) W.registeredCategory = category end,
        OpenToCategory = function(id) W.openedCategory = id end,
    }
    env.MinimalSliderWithSteppersMixin = { Label = { Right = 3 } }
    env.CreateSettingsListSectionHeaderInitializer = function(text) return { kind = "header", text = text } end

    -- Commands: W.slash("/inst diag").
    env.SlashCmdList = {}
    function W.slash(line)
        local command, message = line:match("^(%S+)%s*(.*)$")
        for key, fn in pairs(env.SlashCmdList) do
            for i = 1, 9 do
                if env["SLASH_" .. key .. i] == command then return W.call(fn, message) end
            end
        end
        error("unknown command " .. command)
    end

    ---------------------------------------------------------------------------
    -- Driving the game
    ---------------------------------------------------------------------------

    -- Loads the addon's files, with the saved variables.
    function W.load()
        if opts.db then env.InstinctDB = deepcopy(opts.db) end
        for _, path in ipairs(M.tocFiles(M.ADDON_DIR)) do M.loadAddonFile(path, env, W.ns) end
        W.loaded = true
    end
    function W.login()
        if not W.loaded then W.load() end
        W.fire("PLAYER_LOGIN")
        W.fire("PLAYER_ENTERING_WORLD", true, false)
    end
    -- The next session (/reload): the saved variables and game settings stay.
    function W.reload()
        return M.newWorld({ db = env.InstinctDB, cvars = W.cvars, editMode = W.editMode,
                            locale = opts.locale, class = opts.class, secret = opts.secret })
    end
    -- A nameplate showing for a unit, or hiding (nil): the unit is still there during the event.
    function W.setNameplate(index, shownUnit)
        if shownUnit then W.nameplates[index] = shownUnit end
        W.fire(shownUnit and "NAME_PLATE_UNIT_ADDED" or "NAME_PLATE_UNIT_REMOVED", "nameplate" .. index)
        W.nameplates[index] = shownUnit
    end
    -- Entering combat: PLAYER_REGEN_DISABLED comes just before the restrictions,
    -- PLAYER_REGEN_ENABLED just after them.
    function W.enterCombat()
        W.fire("PLAYER_REGEN_DISABLED")
        W.inCombat = true
    end
    function W.leaveCombat()
        W.inCombat = false
        W.fire("PLAYER_REGEN_ENABLED")
    end
    -- Shapeshifting: 0 mana (caster), 1 rage (bear), 3 energy (cat).
    function W.shift(powerType)
        W.player.powerType = powerType
        W.fire("UNIT_DISPLAYPOWER", "player")
    end
    function W.setPower(powerType, value)
        W.player.power[powerType] = value
        W.fire("UNIT_POWER_FREQUENT", "player", POWER_TOKENS[powerType])
    end
    function W.setHealth(value)
        W.player.health = value
        W.fire("UNIT_HEALTH", "player")
    end
    function W.setTarget(target)
        W.target = target
        W.fire("PLAYER_TARGET_CHANGED")
    end
    -- The target changing its own target (nil: none).
    function W.setTargetOfTarget(other)
        W.target.target = other
        W.fire("UNIT_TARGET", "target")
    end
    -- The other members of the group (none: out of it).
    function W.setParty(...)
        W.party, W.raid = { ... }, {}
        W.fire("GROUP_ROSTER_UPDATE")
    end
    -- A raid: its members with their `group`, W.player too. "party1" to "party4"
    -- are then the others of the player's own group.
    function W.setRaid(...)
        W.party, W.raid = {}, { ... }
        for _, member in ipairs(W.raid) do
            if member ~= W.player and member.group == W.player.group then W.party[#W.party + 1] = member end
        end
        W.fire("GROUP_ROSTER_UPDATE")
    end
    -- A raid target marker set on a unit, 1 (star) to 8 (skull), or taken away (nil).
    function W.setMarker(name, index)
        unit(name).marker = index
        W.fire("RAID_TARGET_UPDATE")
    end
    function W.setComboPoints(points)
        W.player.comboPoints = points
        W.fire("UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
    end
    -- The mouse entering a frame, or leaving it, if it takes the mouse's motion.
    function W.hover(frame, entering)
        if not (frame.mouse or frame.mouseMotion or frame.objectType == "Button") then return end -- buttons take it
        runScript(frame, entering and "OnEnter" or "OnLeave")
    end
    -- The game giving an aura to an icon of an aura container (true), or taking
    -- it away (false): it shows the icon and plays its animations, or hides it
    -- and stops them, as Blizzard's CustomAuraButton does. Then it lays its
    -- groups' icons out and sizes the container to them, 1 px without any
    -- group (Blizzard's FlowLayout).
    function W.setAura(button, up)
        local wasShown = button.shown
        button.shown = up
        for _, group in ipairs(button.shownAnimations) do
            if up and not wasShown then group:Play() elseif not up then group:Stop() end
        end
        local container = button.parent
        if #container.groups == 0 then container.width, container.height = 1, 1 end
    end
    -- Dragging a frame with the mouse, if it takes the clicks: the frame its
    -- script started moving (itself or another one) goes to a new place.
    function W.drag(frame, point, x, y)
        if not (frame.mouse or frame.mouseClick) then return end
        runScript(frame, "OnDragStart", "LeftButton")
        for _, moved in ipairs(W.frames) do
            if moved.moving then moved.points = { { point, W.UIParent, point, x, y } } end
        end
        runScript(frame, "OnDragStop")
    end

    -- The addon's frames: the bars' frame holds the target's, health, power and
    -- mana bars (in that order), then the highlight. The portrait, the target's
    -- target and the combo points' row are on the target's bar, after its texts and its threat.
    function W.bars()
        local frame = env.InstinctResourceBars
        local c = frame.children -- each bar in a frame of its own; c[3]: the low health outline
        local target = c[1].children[1]
        local t = target.children
        return { frame = frame, target = target, health = c[2].children[1], power = c[4].children[1],
                 mana = c[5].children[1], highlight = c[6],
                 threat = t[2], portrait = t[3], targetOfTarget = t[4], combo = t[5], targetHighlight = t[6] }
    end

    return W
end

return M
