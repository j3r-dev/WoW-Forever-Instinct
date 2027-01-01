-- The addon's page in the game's options (Options > AddOns > Instinct, /inst,
-- or the minimap's addons menu): the bars' size, texts and low health border,
-- their opacity, their hiding out of combat, what a click on them uses, the
-- target's bar, debuffs and target, Blizzard's target frame, the enemies' bars, the
-- group's and the raid's cells (their buttons, for druids Swiftmend, and who lacks the
-- player's buffs, for the classes that have some), for druids the procs' sound and alerts and
-- Innervate's border, and for warriors Battle Shout's icon. The game saves each value
-- in InstinctDB (ns.db, see ns.DEFAULTS in Core.lua), and it applies at once (the bars'
-- and the cells', once out of combat).
local ADDON_NAME, ns = ...
local L = ns.L

local options = {}
ns.options = options

local category
local changed = false -- an Instinct setting changed while the options were open

-- The bars, and what hangs on them.
local function applyBars()
    ns.bars.applySettings()
    ns.barClicks.applySettings()
    if ns.isDruid then ns.druidSpells.applySettings() end
end

-- apply: what changes with the value (default: the bars).
local function register(key, name, variableType, apply)
    apply = apply or applyBars
    local setting = Settings.RegisterAddOnSetting(category, ADDON_NAME .. "_" .. key, key, ns.db,
        variableType, name, ns.DEFAULTS[key])
    setting:SetValueChangedCallback(function()
        changed = true
        apply()
    end)
    return setting
end

-- format: how the value shows right of the slider (default: the number alone).
-- tooltip: a description, under the mouse (default: none).
local function addSlider(key, name, minValue, maxValue, step, format, apply, tooltip)
    local sliderOptions = Settings.CreateSliderOptions(minValue, maxValue, step)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, format)
    return Settings.CreateSlider(category, register(key, name, Settings.VarType.Number, apply), sliderOptions, tooltip)
end

-- tooltip: a description, under the mouse (default: none).
local function addCheckbox(key, name, apply, tooltip)
    return Settings.CreateCheckbox(category, register(key, name, Settings.VarType.Boolean, apply), tooltip)
end

function options.open()
    Settings.OpenToCategory(category:GetID())
end

local function percent(value) return L.PERCENT:format(value) end
-- A bar's opacity, 10% at least: it can't be lost.
local function addOpacity(key, name, tooltip)
    addSlider(key, name, 10, 100, 5, percent, nil, tooltip)
end
-- What a left click on a bar uses.
local function addClick(key, name)
    Settings.CreateDropdown(category,
        register(key, name, Settings.VarType.String, function() ns.barClicks.applySettings() end),
        function() return ns.barClicks.choices(key) end, L.OPTION_CLICK_TOOLTIP)
end
local function nothing() end -- the feature reads the setting itself, when it needs it

function options.init()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory(ADDON_NAME)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_BARS))
    addSlider("width", L.OPTION_WIDTH, 120, 400, 10)
    addSlider("barHeight", L.OPTION_HEIGHT, 8, 32, 1)
    addSlider("fontSize", L.OPTION_FONT_SIZE, 8, 20, 1)
    addCheckbox("showPercent", L.OPTION_SHOW_PERCENT)
    addCheckbox("showValue", L.OPTION_SHOW_VALUE)
    addSlider("lowHealth", L.OPTION_LOW_HEALTH, 10, 50, 5, percent, nil, L.OPTION_LOW_HEALTH_TOOLTIP)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_OPACITY))
    addOpacity("healthOpacity", L.HEALTH_BAR)
    if ns.isDruid then -- two powers: the mana, and the form's
        addOpacity("manaOpacity", L.MANA_BAR)
        addOpacity("powerOpacity", L.FORM_POWER_BAR)
    else
        addOpacity("powerOpacity", L.POWER_BAR)
    end
    addOpacity("targetOpacity", L.TARGET_BAR, L.OPTION_TARGET_OPACITY_TOOLTIP)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_HIDING))
    local hide = addCheckbox("hideWhenIdle", L.OPTION_HIDE)
    local delay = addSlider("idleDelay", L.OPTION_HIDE_DELAY, 5, 120, 5,
        function(value) return L.SECONDS:format(value) end)
    delay:SetParentInitializer(hide, function() return ns.db.hideWhenIdle end) -- greyed out when off

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_CLICKS))
    addClick("healthClick", L.HEALTH_BAR)
    addClick("manaClick", ns.isDruid and L.MANA_BAR or L.POWER_BAR)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_TARGET))
    addSlider("targetWidth", L.OPTION_TARGET_WIDTH, 100, 200, 5, percent, nil, L.OPTION_TARGET_WIDTH_TOOLTIP)
    addCheckbox("onlyMyDebuffs", L.OPTION_ONLY_MY_DEBUFFS, function() ns.targetAuras.applySettings() end,
        L.OPTION_ONLY_MY_DEBUFFS_TOOLTIP)
    addCheckbox("aurasUp", L.OPTION_AURAS_UP, nil, L.OPTION_AURAS_UP_TOOLTIP)
    addCheckbox("showTargetOfTarget", L.OPTION_TARGET_OF_TARGET, nil, L.OPTION_TARGET_OF_TARGET_TOOLTIP)
    addCheckbox("targetCast", L.OPTION_TARGET_CAST, function() ns.targetCast.applySettings() end,
        L.OPTION_TARGET_CAST_TOOLTIP)
    addCheckbox("hideBlizzardTarget", L.OPTION_HIDE_BLIZZARD_TARGET, function() ns.updateBlizzardFrames() end,
        L.OPTION_HIDE_BLIZZARD_TARGET_TOOLTIP)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_ENEMIES))
    local function applyEnemies() ns.enemies.applySettings() end
    local enemyBars = addCheckbox("enemyBars", L.OPTION_ENEMY_BARS, applyEnemies, L.OPTION_ENEMY_BARS_TOOLTIP)
    local enemyTargets = addCheckbox("enemyTargets", L.OPTION_ENEMY_TARGETS, applyEnemies,
        L.OPTION_ENEMY_TARGETS_TOOLTIP)
    local enemyAuras = addCheckbox("enemyAuras", L.OPTION_ENEMY_AURAS, applyEnemies, L.OPTION_ENEMY_AURAS_TOOLTIP)
    for _, option in ipairs({ enemyTargets, enemyAuras }) do
        option:SetParentInitializer(enemyBars, function() return ns.db.enemyBars end) -- greyed out when off
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_GROUP))
    local function applyGroup() ns.groupFrames.applySettings() end
    local group = addCheckbox("groupFrames", L.OPTION_GROUP_FRAMES, function()
        applyGroup()
        ns.updateBlizzardFrames()
    end, L.OPTION_GROUP_FRAMES_TOOLTIP)
    local groupOptions = {
        addSlider("ownGroupWidth", L.OPTION_GROUP_WIDTH, 120, 300, 10, nil, applyGroup),
        addSlider("cellHeight", L.OPTION_GROUP_HEIGHT, 44, 56, 2, nil, applyGroup),
        addSlider("raidCellWidth", L.OPTION_RAID_WIDTH, 60, 160, 5, nil, applyGroup),
        addCheckbox("raidLines", L.OPTION_RAID_LINES, applyGroup, L.OPTION_RAID_LINES_TOOLTIP),
    }
    -- What lights a square up, and the clicks of the next one, show once it has something to do.
    for number, square in ipairs(ns.partyCures.SQUARES) do
        local tooltip = L.OPTION_SQUARE_TOOLTIP .. (number > 2 and L.OPTION_THIRD_SQUARE_TOOLTIP or "")
        for click, key in ipairs(square.settings) do
            local name = click == 1 and L.OPTION_SQUARE_LEFT or L.OPTION_SQUARE_RIGHT
            local option = Settings.CreateDropdown(category,
                register(key, name:format(number), Settings.VarType.String, applyGroup),
                function() return ns.partyCures.choices(key) end, tooltip)
            option:AddShownPredicate(function() return ns.partyCures.isOffered(number) end)
            table.insert(groupOptions, option)
        end
        local when = Settings.CreateDropdown(category,
            register(square.when, L.OPTION_SQUARE_WHEN:format(number), Settings.VarType.String, applyGroup),
            ns.partyCures.conditions, L.OPTION_SQUARE_WHEN_TOOLTIP)
        when:AddShownPredicate(function() return ns.partyCures.isUsed(number) end)
        table.insert(groupOptions, when)
    end
    if ns.isDruid then
        table.insert(groupOptions, addCheckbox("partySwiftmend", L.OPTION_PARTY_SWIFTMEND, applyGroup,
            L.OPTION_PARTY_SWIFTMEND_TOOLTIP))
    end
    if ns.missingBuffs.exist() then
        table.insert(groupOptions, addCheckbox("missingBuffs", L.OPTION_MISSING_BUFFS, applyGroup,
            L.OPTION_MISSING_BUFFS_TOOLTIP))
    end
    for _, option in ipairs(groupOptions) do
        option:SetParentInitializer(group, function() return ns.db.groupFrames end) -- greyed out when off
    end

    if ns.isDruid then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_DRUID))
        addCheckbox("sound", L.OPTION_SOUND, nothing, L.OPTION_SOUND_TOOLTIP)
        addCheckbox("clearcasting", L.OPTION_CLEARCASTING, nothing, L.OPTION_CLEARCASTING_TOOLTIP)
        addCheckbox("eclipse", L.OPTION_ECLIPSE, nothing, L.OPTION_ECLIPSE_TOOLTIP)
        addSlider("innervateMana", L.OPTION_INNERVATE_MANA, 5, 50, 5, percent,
            function() ns.druidSpells.applySettings() end, L.OPTION_INNERVATE_MANA_TOOLTIP)
    end
    if ns.isWarrior then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_WARRIOR))
        addCheckbox("battleShout", L.OPTION_BATTLE_SHOUT, function() ns.battleShout.applySettings() end,
            L.OPTION_BATTLE_SHOUT_TOOLTIP)
    end

    Settings.RegisterAddOnCategory(category)

    -- The game's Defaults button only knows the settings above, not the places:
    -- "Settings.CategoryDefaulted" for the page shown, "Settings.Defaulted" for all.
    local function resetPlaces()
        changed = true
        ns.resetPlaces()
    end
    EventRegistry:RegisterCallback("Settings.Defaulted", resetPlaces, options)
    EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, defaulted)
        if defaulted == category then resetPlaces() end
    end, options)

    -- Out of combat, full bars are hidden: once the options close, they show
    -- again for a while, so that the changes can be seen.
    EventRegistry:RegisterCallback("SettingsPanel.OnHide", function()
        if not changed then return end
        changed = false
        ns.bars.wake()
    end, options)
end
