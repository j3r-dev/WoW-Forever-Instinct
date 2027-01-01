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
    OFFSCREEN_ON = "to keep the enemies behind you in Instinct's bars, Blizzard's option \"%s\" was turned on "
        .. "(Options > Nameplates).",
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
    OPTION_TARGET_CAST = "Show what the target casts",
    OPTION_TARGET_CAST_TOOLTIP = "Under the target's bar and your own debuffs: the spell's icon, its name, and a bar that fills until it goes off, or empties while the target channels it. Grey if it can't be interrupted. Spells without any cast time don't show.",
    OPTION_HIDE_BLIZZARD_TARGET = "Hide Blizzard's target frame",
    OPTION_HIDE_BLIZZARD_TARGET_TOOLTIP = "The target's bar shows its health, level and name: Blizzard's frame "
        .. "hides, with its cast bar and its target's target.",
    SECTION_ENEMIES = "Enemies",
    OPTION_ENEMY_BARS = "Bars of the enemies in combat",
    OPTION_ENEMY_BARS_TOOLTIP = "During your fights, from two enemies, a bar for each one that fights: its health, name and marker, a "
        .. "white outline for your target, and on its left edge, yellow if it is about to turn to you, red if it attacks "
        .. "you. Only for the enemies whose nameplate shows. The bars move on their own with /inst unlock or in Edit Mode.",
    OPTION_ENEMY_TARGETS = "Show who each enemy targets",
    OPTION_ENEMY_TARGETS_TOOLTIP = "Its name, right of the enemy's bar, in the color of the class for a player.",
    OPTION_ENEMY_AURAS = "Show the enemies' debuffs and buffs",
    OPTION_ENEMY_AURAS_TOOLTIP = "Under each bar: the crowd controls (stuns, roots, fears...), from anyone, then your own "
        .. "debuffs, then the enemy's buffs, with their time left. You can then hide those of Blizzard's nameplates, in the "
        .. "game's options: Options > Nameplates.",
    SECTION_GROUP = "Group and raid",
    OPTION_GROUP_FRAMES = "Instinct's character, group and raid frames",
    OPTION_GROUP_FRAMES_TOOLTIP = "A cell for you, always shown, and one per member of your group and of the raid's "
        .. "other groups, in place of Blizzard's frames, which hide. A left click targets the member, a right click opens the game's menu. "
        .. "They move on their own with /inst unlock or in Edit Mode. Off, Blizzard's frames are back.",
    OPTION_GROUP_WIDTH = "Width of your group's cells",
    OPTION_GROUP_HEIGHT = "Height of the cells",
    OPTION_RAID_WIDTH = "Width of the raid's other cells",
    OPTION_RAID_LINES = "One line per group of the raid",
    OPTION_RAID_LINES_TOOLTIP = "Each of the raid's other groups on its own line after its number, instead of in a "
        .. "column under it. Someone who joins or changes group during a fight shows at its end.",
    -- %d: 1 to 6, from left to right
    OPTION_SQUARE_LEFT = "Button %d, left click",
    OPTION_SQUARE_RIGHT = "Button %d, right click",
    OPTION_SQUARE_TOOLTIP = "What this click on the button, at the end of each cell, uses on the member. Once a button has a "
        .. "spell or an item, the settings of the next one show below; with nothing on both clicks, it hides. In the list: the "
        .. "cures and the heals of your class, in grey those you don't know yet, your other spells, then the items worn or in "
        .. "your bags that have a use. The button shows the icon of its left click, and the right one's in its corner.",
    OPTION_THIRD_SQUARE_TOOLTIP = " From the third one on, the buttons show in your group only, and in the other group of a raid of 10.",
    OPTION_SQUARE_WHEN = "Button %d, lights up",
    OPTION_SQUARE_WHEN_TOOLTIP = "What puts the button's icon in full color; it is grey and faint otherwise, and can still be "
        .. "clicked. Automatic: if one of its two clicks cures, it blinks while the member has a debuff to remove, in the color "
        .. "of its type; if one heals, it lights up while the member lacks health; if they do neither, it always does. My "
        .. "spell missing: while the member doesn't have the buff or the heal over time that your left click puts on it "
        .. "(the right one without any); once it does, its time left shows on the grey icon.",
    WHEN_AUTO = "Automatic",
    WHEN_ALWAYS = "Always",
    WHEN_HEALTH = "Health under %d%%",
    WHEN_POISON = "Poison",
    WHEN_CURSE = "Curse",
    WHEN_DISEASE = "Disease",
    WHEN_MAGIC = "Magic",
    WHEN_ABSENT = "My spell missing",
    OPTION_PARTY_SWIFTMEND = "Swiftmend with a click",
    OPTION_PARTY_SWIFTMEND_TOOLTIP = "Inside your group's cells, for this talent. Swiftmend's icon shows only while your "
        .. "Rejuvenation or Regrowth is on the member, with its time left, and the spell is ready: a left click on "
        .. "it casts Swiftmend.",
    OPTION_MISSING_BUFFS = "Show who lacks your buffs",
    OPTION_MISSING_BUFFS_TOOLTIP = "Out of combat, the icon of your buff shows right of the cell of each member without it "
        .. "(in the corner of the cell for the raid's other groups), you included: a left click casts it. Druids: Mark of the "
        .. "Wild. Mages: Arcane Intellect. Priests: Power Word: Fortitude, then Divine Spirit. Paladins: a blessing, for who has "
        .. "none of yours. In combat, the game hides the group's buffs from addons.",
    SQUARES_TOGGLE = "Show or hide the buttons",
    GHOST = "Ghost", -- a member who left their body
    GROUP_PLACE = "Group", -- the group's cells, while unlocked
    ENEMIES_PLACE = "Enemies", -- the enemies' bars, while unlocked
    RAID_PLACE = "Raid", -- the raid's other groups, while unlocked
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
    TARGET_PLACE = "Target", -- the target's bar without a target, while unlocked
    SECTION_WARRIOR = "Warrior",
    OPTION_BATTLE_SHOUT = "Battle Shout's icon",
    OPTION_BATTLE_SHOUT_TOOLTIP = "While Battle Shout is up on you, its icon shows left of the bars, with its time left.",
    SECONDS = "%d s",
    PERCENT = "%d%%",
}
