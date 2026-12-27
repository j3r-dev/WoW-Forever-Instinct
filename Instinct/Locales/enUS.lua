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
    SECTION_HIDING = "Out of combat",
    OPTION_HIDE = "Hide the full bars out of combat",
    OPTION_HIDE_DELAY = "Delay after combat",
    SECTION_TARGET = "Target",
    OPTION_ONLY_MY_DEBUFFS = "Show only my debuffs",
    OPTION_ONLY_MY_DEBUFFS_TOOLTIP = "On the target, hides the debuffs you didn't put on it. Its buffs all still show.",
    SECONDS = "%d s",
}
