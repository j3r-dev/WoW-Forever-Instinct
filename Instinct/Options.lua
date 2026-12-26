-- The addon's page in the game's options (Options > AddOns > Instinct, or /inst):
-- the bars' size and texts, their hiding out of combat, and the target's
-- debuffs. The game saves each value in InstinctDB (ns.db, see ns.DEFAULTS in
-- Core.lua), and it applies at once.
local ADDON_NAME, ns = ...
local L = ns.L

local options = {}
ns.options = options

local category
local changed = false -- an Instinct setting changed while the options were open

-- apply: what changes with the value (default: the bars).
local function register(key, name, variableType, apply)
    local setting = Settings.RegisterAddOnSetting(category, ADDON_NAME .. "_" .. key, key, ns.db,
        variableType, name, ns.DEFAULTS[key])
    setting:SetValueChangedCallback(function()
        changed = true
        if apply then apply() else ns.bars.applySettings() end
    end)
    return setting
end

-- format: how the value shows right of the slider (default: the number alone).
local function addSlider(key, name, minValue, maxValue, step, format)
    local sliderOptions = Settings.CreateSliderOptions(minValue, maxValue, step)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, format)
    return Settings.CreateSlider(category, register(key, name, Settings.VarType.Number), sliderOptions)
end

-- tooltip: a description, under the mouse (default: none).
local function addCheckbox(key, name, apply, tooltip)
    return Settings.CreateCheckbox(category, register(key, name, Settings.VarType.Boolean, apply), tooltip)
end

function options.open()
    Settings.OpenToCategory(category:GetID())
end

function options.init()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory(ADDON_NAME)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_BARS))
    addSlider("width", L.OPTION_WIDTH, 120, 400, 10)
    addSlider("barHeight", L.OPTION_HEIGHT, 8, 32, 1)
    addSlider("fontSize", L.OPTION_FONT_SIZE, 8, 20, 1)
    addCheckbox("showPercent", L.OPTION_SHOW_PERCENT)
    addCheckbox("showValue", L.OPTION_SHOW_VALUE)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_HIDING))
    local hide = addCheckbox("hideWhenIdle", L.OPTION_HIDE)
    local delay = addSlider("idleDelay", L.OPTION_HIDE_DELAY, 5, 120, 5,
        function(value) return L.SECONDS:format(value) end)
    delay:SetParentInitializer(hide, function() return ns.db.hideWhenIdle end) -- greyed out when off

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.SECTION_TARGET))
    addCheckbox("onlyMyDebuffs", L.OPTION_ONLY_MY_DEBUFFS, function() ns.targetAuras.applySettings() end,
        L.OPTION_ONLY_MY_DEBUFFS_TOOLTIP)

    Settings.RegisterAddOnCategory(category)

    -- Out of combat, full bars are hidden: once the options close, they show
    -- again for a while, so that the changes can be seen.
    EventRegistry:RegisterCallback("SettingsPanel.OnHide", function()
        if not changed then return end
        changed = false
        ns.bars.wake()
    end, options)
end
