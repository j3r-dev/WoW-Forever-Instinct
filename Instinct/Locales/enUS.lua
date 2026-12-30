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
    UNLOCKED  = "bars unlocked: drag each blue block with the left button, then /inst lock.",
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
    SECTION_OPACITY = "Opacity of the bars",
    HEALTH_BAR = "Health bar",
    MANA_BAR = "Mana bar",
    POWER_BAR = "Power bar",
    FORM_POWER_BAR = "Energy or rage bar",
    TARGET_BAR = "Target's bar",
    OPTION_TARGET_OPACITY_TOOLTIP = "With its portrait, its name, its buffs and debuffs, and its target.",
    SECTION_HIDING = "Out of combat",
    OPTION_HIDE = "Hide the full bars out of combat",
    OPTION_HIDE_DELAY = "Delay after combat",
    SECTION_CLICKS = "Left click on the bars",
    OPTION_CLICK_TOOLTIP = "The spell or the item that a left click on this bar uses: on yourself, or on your target "
        .. "for a spell that harms. In the list: the spells you know, at their highest rank, then the items worn or "
        .. "in your bags that have a use.",
    CLICK_NOTHING = "Nothing",
    SECTION_TARGET = "Target",
    OPTION_TARGET_WIDTH = "Width of the target's bar",
    OPTION_TARGET_WIDTH_TOOLTIP = "Compared with the width of your bars: wider, it's told apart at a glance.",
    OPTION_ONLY_MY_DEBUFFS = "Show only my debuffs",
    OPTION_ONLY_MY_DEBUFFS_TOOLTIP = "On the target, hides the debuffs you didn't put on it. Its buffs all still show.",
    OPTION_AURAS_UP = "Debuffs and buffs upwards",
    OPTION_AURAS_UP_TOOLTIP = "The lines of the target's debuffs and buffs go up from its bar, and its target shows "
        .. "under it. Off, the lines go down, and its target shows above the bar.",
    OPTION_TARGET_OF_TARGET = "Show the target's target",
    OPTION_TARGET_OF_TARGET_TOOLTIP = "Its portrait, health and name right of the target's bar, above or under it: "
        .. "who the target is attacking.",
    OPTION_HIDE_BLIZZARD_TARGET = "Hide Blizzard's target frame",
    OPTION_HIDE_BLIZZARD_TARGET_TOOLTIP = "The target's bar shows its health, level and name: Blizzard's frame "
        .. "hides, with its cast bar and its target's target.",
    SECTION_DRUID = "Druid",
    OPTION_SOUND = "Sound of the procs",
    OPTION_SOUND_TOOLTIP = "Plays a sound on each new Clearcasting or Eclipse proc. /inst sound does the same.",
    OPTION_CLEARCASTING = "Clearcasting alert",
    OPTION_CLEARCASTING_TOOLTIP = "While Omen of Clarity's Clearcasting is up: the power bar turns light blue, "
        .. "and its icon shows left of the bars.",
    OPTION_ECLIPSE = "Eclipse alert",
    OPTION_ECLIPSE_TOOLTIP = "While a Wrath's Eclipse charges are up, time for Starfire: the mana turns violet, "
        .. "and Starfire's icon shows left of the bars.",
    OPTION_INNERVATE_MANA = "Innervate's border under",
    OPTION_INNERVATE_MANA_TOOLTIP = "A golden border lines the mana bar while Innervate is ready and your mana is "
        .. "under this.",
    OPTION_PARTY_CURES = "Cure the party's poisons and curses",
    OPTION_PARTY_CURES_TOOLTIP = "In a group, a row of cells, one per member. A poison (green) or a curse (purple) "
        .. "blinks there: a left click cures the poison, a right click removes the curse. It moves on its own with "
        .. "/inst unlock or in Edit Mode.",
    OPTION_POISON_SPELL = "Spell against the poisons",
    OPTION_POISON_SPELL_TOOLTIP = "The one a left click on a cell casts. Until you know it, the other one is cast.",
    OPTION_CURES_WIDTH = "Width of the party's cells",
    OPTION_CURES_HEIGHT = "Height of the party's cells",
    OPTION_RAID_CURES = "Show the raid's other groups",
    OPTION_RAID_CURES_TOOLTIP = "In a raid, the same cells for the other groups, one line per group with its number, "
        .. "right of yours. They move on their own with /inst unlock or in Edit Mode. Someone who joins or changes "
        .. "group during a fight shows at its end.",
    OPTION_RAID_COLUMNS = "The raid's groups side by side",
    OPTION_RAID_COLUMNS_TOOLTIP = "The raid's other groups all on the same line, each one in a column under its "
        .. "number, instead of one group per line.",
    OPTION_MISSING_MARK = "Show who lacks Mark of the Wild",
    OPTION_MISSING_MARK_TOOLTIP = "Out of combat, the spell's icon shows under the cell of each member without it (in the "
        .. "corner of the cell for the raid's other groups), and "
        .. "for you alone too: a left click casts it. In combat, the game hides the party's buffs from addons.",
    CURES_PLACE = "Party", -- the party's cells, while unlocked
    RAID_PLACE = "Raid", -- the raid's other groups, while unlocked
    TARGET_PLACE = "Target", -- the target's bar without a target, while unlocked
    SECTION_WARRIOR = "Warrior",
    OPTION_BATTLE_SHOUT = "Battle Shout's icon",
    OPTION_BATTLE_SHOUT_TOOLTIP = "While Battle Shout is up on you, its icon shows left of the bars, with its time left.",
    SECONDS = "%d s",
    PERCENT = "%d%%",
}
