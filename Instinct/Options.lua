-- The addon's page in the game's options (Options > AddOns > Instinct, or /inst):
-- the bars' size and texts, and their hiding out of combat. The game saves each
-- value in InstinctDB (ns.db, see ns.DEFAULTS in Core.lua), and the bars apply it
-- at once.
local ADDON_NAME, ns = ...
local L = ns.L

local options = {}
ns.options = options

local category
local changed = false -- an Instinct setting changed while the options were open

local function onChange()
    changed = true
    ns.bars.applySettings()
end

local function register(key, name, variableType)
    local setting = Settings.RegisterAddOnSetting(category, ADDON_NAME .. "_" .. key, key, ns.db,
        variableType, name, ns.DEFAULTS[key])
    setting:SetValueChangedCallback(onChange)
    return setting
end

-- format: how the value shows right of the slider (default: the number alone).
local function addSlider(key, name, minValue, maxValue, step, format)
    local sliderOptions = Settings.CreateSliderOptions(minValue, maxValue, step)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, format)
    return Settings.CreateSlider(category, register(key, name, Settings.VarType.Number), sliderOptions)
end

local function addCheckbox(key, name)
    return Settings.CreateCheckbox(category, register(key, name, Settings.VarType.Boolean))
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

    Settings.RegisterAddOnCategory(category)

    -- Out of combat, full bars are hidden: once the options close, they show
    -- again for a while, so that the changes can be seen.
    EventRegistry:RegisterCallback("SettingsPanel.OnHide", function()
        if not changed then return end
        changed = false
        ns.bars.wake()
    end, options)
end
