-- Eclipse ("Éclipse"), the Balance talent of WoW Forever: each Wrath
-- ("Colère") gives charges (4 at most, for 15 s) that shorten the next
-- Starfires ("Feu stellaire") by 0.17, 0.33 or 0.5 s, by rank. While a charge
-- is up, Starfire's icon shows left of the bars and the mana turns violet
-- (Procs.lua): time for Starfire. In cat and bear forms, that's the mana bar,
-- never energy nor rage. Each new proc makes the icon pulse and plays a sound,
-- another one than Clearcasting's. The options can turn the alert off.
--
-- In combat, the game hides auras from addons, but not cast times, like
-- Clearcasting's costs: a charge is up while Starfire is quicker than usual.
-- It is measured against Wrath, as haste (Nature's Grace, "Grâce de la nature":
-- 10%) and slowed casts change both by the same percentage: their ratio stays.
-- The usual ratio is the one that stays the same out of combat for longer than
-- the charges last: being out of combat isn't enough, as the Wrath that opens a
-- fight gives its charges just before it. Until then, the highest one seen.
--
-- The charges and their time left show on the icon: Blizzard's aura container
-- (CustomAuraContainerTemplate, as for the target's auras) reads the buff
-- itself, by its spell ID, and fills them in, though they are secret to the
-- addon in combat. Out of combat, /inst diag reads the buff, to check its ID.
local _, ns = ...
local isSecret, read = ns.isSecret, ns.read

local STARFIRE = 2912
local WRATH = 5176
local ECLIPSE_BUFF = 408255 -- the charges, per the Warcraft Wiki (its Forever section)
local DURATION = 15 -- seconds, the charges' duration
local STEADY = DURATION + 1 -- a ratio unchanged out of combat for this long: no charge up
local MARGIN = 100 -- ms: a charge takes 170 ms off at least (rank 1)
local POWER_COLOR = { r = 0.7, g = 0.45, b = 1 } -- violet mana while a charge is up
local DEFAULT_ICON = "Interface\\Icons\\Spell_Arcane_StarFire" -- Starfire's icon
local SOUND = "ALARM_CLOCK_WARNING_2"
local ICON_SIZE = 44 -- the icon's size for the charges' scale 1: two 18 px bars and the 8 px between them
local COUNT_SIZE = 16 -- the charges' number, at that size

local eclipse = {}
ns.eclipse = eclipse

local icon -- built by init()
local usualRatio -- Starfire's cast time over Wrath's without a charge, nil until seen
local lastRatio, steadySince -- the ratio last seen, and GetTime() since when it is the same out of combat
local lastStarfire, lastWrath -- for /inst diag: the cast times are logged when they change
local names = {} -- the two spells', by ID
local testUntil = 0 -- GetTime() at which a /inst test ends
local active = false -- a charge is up

-- The spell's cast time now (ms), for the rank the player knows: by its name.
-- nil if it isn't known or can't be read.
local function castTime(spellID)
    names[spellID] = names[spellID] or read(C_Spell.GetSpellName, spellID)
    local info = names[spellID] and read(C_Spell.GetSpellInfo, names[spellID])
    if type(info) ~= "table" or isSecret(info.castTime) then return nil end
    return info.castTime
end

local function update()
    if not (ns.db.eclipse or active) or not ns.isPlayerLoaded() then return end
    local starfire, wrath = castTime(STARFIRE), castTime(WRATH)
    if starfire ~= lastStarfire or wrath ~= lastWrath then
        ns.log(("Starfire %s ms, Wrath %s ms"):format(tostring(starfire), tostring(wrath)))
        lastStarfire, lastWrath = starfire, wrath
    end

    local ratio = starfire and wrath and wrath > 0 and starfire / wrath or nil
    if InCombatLockdown() or ratio ~= lastRatio or not steadySince then
        lastRatio, steadySince = ratio, GetTime()
    end
    if ratio then
        local steady = GetTime() - steadySince >= STEADY
        usualRatio = steady and ratio or math.max(usualRatio or ratio, ratio) -- talents, ranks change it
    end

    local charged = ratio ~= nil and starfire < usualRatio * wrath - MARGIN
    local now = ns.db.eclipse and (charged or GetTime() < testUntil)
    if now and not active then
        ns.log(charged and "Eclipse" or "Eclipse test")
        ns.procs.show(icon)
    elseif active and not now then
        ns.log("Eclipse gone")
        ns.procs.hide(icon)
    end
    active = now
end

-- The charges' number and their time left, over the icon, filled by the game:
-- it shows them while the buff is up, 1 charge too. The addon only builds
-- their parts when the game creates them: it can't touch them afterwards, so
-- they follow the icon's size through the container's scale.
local function addCharges()
    local container = CreateFrame("AuraContainer", "InstinctEclipseCharges", icon, "CustomAuraContainerTemplate")
    container:SetAllPoints()
    container:SetUnit("player")
    container:AddAuraSlot("charges", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [ECLIPSE_BUFF] = true } },
        initializeFrame = function(button)
            button:SetAllPoints(icon)
            local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            cooldown:SetAllPoints()
            cooldown:SetReverse(true)
            button:SetDurationCooldown(cooldown)
            local texts = CreateFrame("Frame", nil, button) -- above the cooldown's shade
            texts:SetAllPoints()
            texts:SetFrameLevel(cooldown:GetFrameLevel() + 1)
            local count = texts:CreateFontString(nil, "OVERLAY")
            count:SetPoint("BOTTOMRIGHT", -2, 2)
            ns.bars.setFont(count, COUNT_SIZE)
            button:SetApplicationCount(count, { formatter = C_StringUtil.CreateAbbreviatedNumberFormatter() })
        end,
    })
    local function fit(height) container:SetScale(height / ICON_SIZE) end
    fit(icon:GetHeight())
    icon:HookScript("OnSizeChanged", function(_, _, height) fit(height) end) -- options
end

-- The buff out of combat, by its ID; else a buff named like it, to find its ID.
local function diagnoseBuff()
    if InCombatLockdown() then
        ns.print(("Eclipse buff (%d): hidden in combat, see it out of combat"):format(ECLIPSE_BUFF))
        return
    end
    local aura = read(C_UnitAuras.GetPlayerAuraBySpellID, ECLIPSE_BUFF)
    if aura and not isSecret(aura.applications) then
        ns.print(("Eclipse buff (%d): up, %d charges"):format(ECLIPSE_BUFF, aura.applications))
        return
    end
    ns.print(("Eclipse buff (%d): not seen (out of combat, right after a Wrath, it should be)"):format(ECLIPSE_BUFF))
    for i = 1, 40 do
        local other = read(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not other then break end
        local name = other.name
        if not isSecret(name) and type(name) == "string" and name:find("clipse") and not isSecret(other.spellId) then
            ns.print(("a buff named %s: %s"):format(name, tostring(other.spellId)))
        end
    end
end

---------------------------------------------------------------------------
-- Called by Core.lua
---------------------------------------------------------------------------

-- Shows a fake proc for the charges' duration.
function eclipse.test()
    testUntil = GetTime() + DURATION
    update()
end

-- Prints the cast times now, and Starfire's without a charge.
function eclipse.diagnose()
    local starfire, wrath = castTime(STARFIRE), castTime(WRATH)
    local function ms(value) return value and value .. " ms" or "not known" end
    local usual = usualRatio and wrath and math.floor(usualRatio * wrath + 0.5)
    ns.print(("Eclipse: Starfire (%d) %s, Wrath (%d) %s, Starfire without a charge %s, quicker: %s, alert: %s"):format(
        STARFIRE, ms(starfire), WRATH, ms(wrath), ms(usual),
        active and "yes" or "no", ns.db.eclipse and "on" or "OFF in the options"))
    diagnoseBuff()
end

function eclipse.init()
    icon = ns.procs.createIcon("InstinctEclipse", read(C_Spell.GetSpellTexture, STARFIRE) or DEFAULT_ICON,
        POWER_COLOR, SOUND, true)
    addCharges()
    C_Timer.NewTicker(0.1, update)
end
