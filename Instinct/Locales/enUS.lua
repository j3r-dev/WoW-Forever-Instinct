-- English strings, used by default. A translation (see frFR.lua) replaces the
-- strings it defines; any string it leaves out stays in English.
-- /inst diag output is not translated: it is meant to be pasted back to the developer.
local _, ns = ...

ns.L = {
    PREFIX = "|cffff7d0aInstinct|r: ",

    USAGE = "commands: /inst (options), /inst unlock (move the bars, or use Edit Mode), /inst lock, "
        .. "/inst reset (bars back to their place), /inst test (fake Clearcasting and Eclipse procs), "
        .. "/inst sound (sound on or off), "
        .. "/inst diag (diagnostics)",
    DRUID_ONLY = "this command is for druids.",
    -- %s: the name of Blizzard's option, as the game writes it
    BLIZZARD_BARS_OFF = "Instinct's bars replace Blizzard's: \"%s\" was turned off (Options > Combat).",
    BLIZZARD_EDIT_MODE_OFF = "Edit Mode now shows Instinct's bars only, not Blizzard's (/reload if they are still there).",
    UNLOCKED  = "bars unlocked: drag them with the left button, then /inst lock.",
    LOCKED    = "bars locked.",
    RESET     = "bars back to their default place.",
    SOUND_ON  = "sound on.",
    SOUND_OFF = "sound off.",
    -- %s: the addon's version
    DIAG_ON   = "diagnostics on (version %s): events are logged in the chat until /inst diag again.",
    DIAG_OFF  = "diagnostics off.",
    OPTIONS_IN_COMBAT = "the options open out of combat only.",
    MOVE_IN_COMBAT = "the bars can be unlocked, locked or reset out of combat only.",

    -- Options > AddOns > Instinct
    SECTION_BARS = "Bars",
    OPTION_WIDTH = "Bar width",
    OPTION_HEIGHT = "Bar height",
    OPTION_FONT_SIZE = "Text size",
    OPTION_SHOW_PERCENT = "Show the percentage",
    OPTION_SHOW_VALUE = "Show the value",
    OPTION_LOW_HEALTH = "Low health border under",
    OPTION_LOW_HEALTH_TOOLTIP = "A red border lines the health bar while your health is under this.",
    SECTION_HIDING = "Out of combat",
    OPTION_HIDE = "Hide the full bars out of combat",
    OPTION_HIDE_DELAY = "Delay after combat",
    SECTION_TARGET = "Target",
    OPTION_TARGET_WIDTH = "Width of the target's bar",
    OPTION_TARGET_WIDTH_TOOLTIP = "Compared with the width of your bars: wider, it's told apart at a glance.",
    OPTION_ONLY_MY_DEBUFFS = "Show only my debuffs",
    OPTION_ONLY_MY_DEBUFFS_TOOLTIP = "On the target, hides the debuffs you didn't put on it. Its buffs all still show.",
    SECTION_DRUID = "Druid",
    OPTION_SOUND = "Sound of the procs",
    OPTION_SOUND_TOOLTIP = "Plays a sound on each new Clearcasting or Eclipse proc. /inst sound does the same.",
    OPTION_CLEARCASTING = "Clearcasting alert",
    OPTION_CLEARCASTING_TOOLTIP = "While Omen of Clarity's Clearcasting is up: the power bar turns light blue, "
        .. "and its icon shows left of the bars.",
    OPTION_ECLIPSE = "Eclipse alert",
    OPTION_ECLIPSE_TOOLTIP = "While a Wrath's Eclipse charges are up, time for Starfire: the mana turns violet, "
        .. "and Starfire's icon shows left of the bars.",
    OPTION_SPELL_CLICKS = "Barkskin and Innervate with a click on the bars",
    OPTION_SPELL_CLICKS_TOOLTIP = "A left click on the health bar casts Barkskin on yourself, one on the mana bar "
        .. "Innervate.",
    OPTION_INNERVATE_MANA = "Innervate's border under",
    OPTION_INNERVATE_MANA_TOOLTIP = "A golden border lines the mana bar while Innervate is ready and your mana is "
        .. "under this.",
    SECONDS = "%d s",
    PERCENT = "%d%%",
}
