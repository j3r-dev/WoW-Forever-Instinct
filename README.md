<p align="center"><img src="media/logo.png" alt="Instinct logo" width="160"></p>

# Instinct — combat help for WoW Forever

An addon for **World of Warcraft: Forever** that helps in combat, with features by class (druids and warriors for now):

- **health and power bars** under your character, in place of Blizzard's personal resource display, with a **mana bar** in cat and bear forms;
- the **target's health** in the upper part of the screen (or wherever you move it), on a wider bar, colored by its reaction, with its **level** (colored by difficulty) and **name**, its **target**, its portrait (in Blizzard's dragon for an **elite**, a boss or a **rare**), its **debuffs and buffs**, and your **combo points**;
- bars that **hide at rest** out of combat;
- a **spell or an item** of your choice with a click on your health or mana bar (for druids, **Barkskin** and **Innervate** by default);
- for druids, **Clearcasting** (Omen of Clarity) and **Eclipse** alerts, the **poisons and curses** of the party and the raid cured with a click, and who lacks **Mark of the Wild**;
- for warriors, **Battle Shout**'s icon while it is up.

Current version: **1.1.0**. Available in English and French (used automatically on a French client). The settings are saved per character.

---

## Installation

| | |
|---|---|
| Game | World of Warcraft: Forever 1.60.1 (interface number `16001`) |
| Folder | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Instinct\` |

**By hand**: download `Instinct-<version>.zip` from the [releases](https://github.com/j3r-dev/WoW-Forever-Instinct/releases) and extract it into `Interface\AddOns`, which gives `Interface\AddOns\Instinct\Instinct.toc`. Then restart the game.

**From the source code**: copy the `Instinct` folder of this repository into `Interface\AddOns`. From WSL, `scripts/install.sh` does it (set `WOW_ADDONS_DIR` for another client folder).

When updating, a `/reload` is enough if only `.lua` files changed. If `Instinct.toc` changed or a file was added (the font, the icon), restart the game: it only sees new files when it starts. Until then, the bars use the game's font.

---

## What it shows

In cat form:

```
                                                        +--+
                                                        |Bu|            its buffs, above the debuffs
+------+ 12 Wolf                                        +--+            level by difficulty, then name
|      | +--------------------------------------------+ +--++--++--+
| face | | 25%               target               300 | |De||De||De|    its debuffs, 7 in a line at most
|      | | ======= =======                            | +--++--++--+    combo points (cat form), gold at 5
+------+ +--------------------------------------------+
                                                        » [o] | Tank ==== |    its target and its health
     +----+   +----------------------------------+
     |    |   | 80%          health          800 |  click: a spell or an item (red border: health < 30%)
     | CC |   +----------------------------------+
     |    |   | 60%           mana           600 |  another one (gold border: Innervate ready, mana < 15%)
     +----+   +----------------------------------+
              |              energy          100 |  energy, or rage in bear form
              +----------------------------------+

              +----+ +----+ +----+ +----+ +----+
              |    | |    | |(Po)| |    | |    |    in a group: green for a poison, purple for a curse;
              +----+ +----+ +----+ +----+ +----+    left click: cures the poison, right click: removes the curse
                Me    Bob    Lea    Tom    Zoe
                     +----+               +----+
                     | MW |               | MW |    out of combat: who lacks Mark of the Wild, a click casts it
                     +----+               +----+
```

### Health and power

Two flat bars with a thin black border, which glide to their new value. The percentage is on the left, the value on the right, in Liberation Sans Bold (size 14 by default), with a thin shadow to stay readable on light colors. Under 30% health (a setting), a red border lines the health bar, outside its black border.

The power bar follows your form: mana (blue), energy (dark gold, darker than Blizzard's yellow) or rage. Like Blizzard's display, only mana shows a percentage. In cat and bear forms (druids), a mana bar takes the power bar's place, under the health bar, and the energy or rage shows below it.

### The target

At the bottom of the screen's first quarter by default, centered, a bar shows the target's health while you have one: wider than the others (150% of their width, a setting) and 6 px higher, to tell it apart at a glance. It can be moved elsewhere, on its own (see [Settings](#settings)). Just above it on the left, next to the portrait, in line with its percentage: the target's level, in bigger type, then its name, cut short in line with its value. The level takes the color Blizzard's target frame gives it, by how hard the target is for you: grey (trivial), green (easy), yellow (fair), orange (difficult), red (impossible), gold for a target you can't attack, and "??" when it is too high to tell. Its color tells its reaction: red (hostile), gold (neutral), green (friendly), grey when it is dead or tapped by another player (no loot, no experience). Its portrait, twice as high as the bar, tells what you are targeting. For an elite, a boss or a rare, it becomes round, framed by the dragon of Blizzard's target frame, drawn over it and placed as Blizzard places it on WoW Forever: gold for an elite, gold and winged for a boss (a dungeon's too), silver and winged for a rare (elite or not). Left of the portrait, clear of the dragon: its **raid target marker** (skull, cross...), when it has one. Right of the bar and under it (or above it, see below): the **target's target**, an arrow, its square portrait, 1.5 times as high as the bar, and its **health bar** with its name inside, half as wide as your bars and colored like the target's, while the target has one (not while you target yourself), to see who it attacks; its own raid target marker follows its bar; a left click on it targets it, its portrait lights up under the mouse; the settings can turn it off. Hover the bar while the target isn't full: its value gives way to its health out of its total (1500/3000). A **right click** on the target (its bar, portrait, level or name) opens the game's menu for it, as on Blizzard's target frame. The other clicks still reach the world, except while the bars are unlocked, to move them. This bar doesn't hide out of combat.

Right of it, going up in a grid of 7 icons in a line and 5 lines at most, each icon as high as the bar: the target's debuffs first, yours before the others' (or yours only, in the settings), on 3 lines at most, then its buffs on lines of their own, 2 at most. Each icon shows the stacks, and the time left under it in small type ("57 m", "8 s"): white, yellow in its last 10 seconds, red in its last 5. A debuff's border takes the color the game gives its dispel type (magic, curse, disease, poison, bleed), as on Blizzard's target frame. Hover an icon for its tooltip.

The first line is beside the bar and the next ones above it, with the target's target on the other side: under the bar, clear of the time left of the first line. Untick **Debuffs and buffs upwards** in the settings to have the lines go **down**, and the target's target above the bar.

### Combo points

In cat form, your combo points on the target show along the bottom of its bar: bright red segments outlined in black, only those it has. At 5, they all turn gold: time for a finishing move. Without combo points, nothing is drawn.

### Hiding at rest

Out of combat for 20 seconds, each bar hides while it is at rest: health, mana and energy full, rage empty. A bar comes back as soon as it moves (damage, a spell cast), and all of them come back in combat, while Clearcasting or Eclipse is up and while they are unlocked (Edit Mode or `/inst unlock`). The delay can be changed, and the hiding turned off, in the settings.

Each bar hides on its own: the game doesn't let addons compare these values, even out of combat (see [Secret values](#secret-values)), so it can't hide them all together. Barkskin's and Innervate's icons, while their buff is up, hide with their bar.

### Opacity

Each bar has its own opacity in the settings, from 10 to 100% (opaque), 90% by default: health, mana, energy or rage, and the target's bar. The mana's applies in every form, in caster form as in cat and bear forms. It covers the whole bar, texts included, and for the target's its portrait, level, name, auras and target. What warns you stays bright: the low health border, Innervate's border and the icons on or next to your bars. While the bars are unlocked, they are all opaque.

### Clearcasting (druids)

While the **Clearcasting** buff (from Omen of Clarity) is up:

- the power bar turns light blue;
- an icon left of the bars shows the time left (15 s).

Each new proc makes the icon pulse and plays a sound (`/inst sound` or the settings turn it off). The settings can turn the alert off.

### Eclipse (druids)

On WoW Forever, the Balance talent **Eclipse** gives charges with each Wrath (4 at most, for 15 s), and each charge makes a Starfire quicker. While a charge is up, it's time for Starfire:

- the mana turns violet: the power bar, or the mana bar in cat and bear forms (energy and rage keep their color);
- Starfire's icon shows left of the bars, with the number of charges (bottom right) and their time left.

Each new proc makes the icon pulse and plays its own sound, another one than Clearcasting's. The settings can turn the alert off, for instance without the talent. With both procs up, their icons show side by side, Clearcasting's next to the bars. In caster form, the power bar takes the latest one's color; in cat and bear forms, the energy or rage takes Clearcasting's, and the mana bar Eclipse's.

### A spell or an item with a click on the bars

A left click on a bar casts the spell or uses the item you choose for it in the settings, one for each bar:

- the **health bar**: Barkskin by default for druids;
- the **mana bar**: Innervate by default for druids. It is the power bar in caster form, the mana bar in cat and bear forms, always the row under the health bar. For the other classes, it is the power bar, whatever their power.

For the other classes, a click does nothing by default: the bars let the clicks through, as they do once you choose "Nothing".

The list has the spells you know, at their highest rank, then the items you wear or have in your bags that have a use (potions, bandages, trinkets...). A click uses them **on yourself**, or on your target for a spell that harms; the game leaves cat or bear form itself if the spell needs it. When you learn a new rank, the click casts it. A spell you don't know yet waits for you to learn it (Innervate at level 40, Barkskin at level 44).

Under the mouse, the bar lights up and the icon shows in its middle, to tell what a click uses. On cooldown, the icon is grey and the time left shows right of it ("45 s", "5 m"), the global cooldown left out. It is grey too when you have none left of the item. Like the action bars, the clicks act on the press or on the release, as the game's "Cast on key down" option says.

### Barkskin and Innervate (druids)

While Innervate is ready (its cooldown is over) and your mana is under 15% (a setting), a **golden border** lines the mana bar.

While Barkskin or Innervate is up on you, its icon stays in the middle of its bar, **blinking**, with the buff's **time left** on its left, until it ends (under the mouse, the icon of the click takes its place, its time left on the right). At rest, it hides with its bar. Barkskin's shows on the health bar and Innervate's on the mana bar, as the golden border, whatever a click there uses.

These clicks are off while the bars are hidden at rest, so that nothing invisible catches your clicks under your character, and while they are unlocked to be moved. Right clicks go through the bars, to the camera and the world.

### The party's poisons and curses (druids)

In a group, a row of cells shows: yours, always the first on the left, then one per party member, with their names. It first shows under your bars, clear of the third one, then wherever you move it. They are dark and discreet, until a member gets a poison or a curse that you can cure: the cell takes its color, **green for a poison, purple for a curse**, and shows its icon, both blinking, with its time left. Then, on this cell:

- a **left click** casts Abolish Poison or Cure Poison on this member: the one chosen in the settings (Abolish Poison by default), or the other one until you learn it;
- a **right click** casts Remove Curse.

Nothing is cured on its own: the game wants a click for each spell. The color tells which one, as the addon can't know what the debuff is (see [Secret values](#secret-values)); for the same reason, it can't play a sound. With several debuffs on a member, the cell shows one of them, then the next one.

A member out of range (30 yards) is dimmed. The cells take the clicks even with nothing to cure: a click then casts the spell for nothing.

A **tank** and a **healer** have their role's icon in the top left corner of their cell, over a debuff too; nothing for the others. It is the role set in the game: by each player, by the group's leader (right click on a portrait > Set Role) or by the role check; the raid's main tanks count as tanks. Someone who set none has no icon.

**In a raid**, this row is your own group, you first. The **other groups** have the same cells, with the same clicks, in a second block: one line per group, with its number on its left. A setting puts them **side by side** instead, all on the same line: one column per group, under its number. The names are in the cells, where a debuff covers them. The block first shows right of your row, growing upward, and follows it until you move it on its own. Someone who joins or changes group during a fight shows in the right place at its end; meanwhile, a click always goes to the member named in the cell. The settings can turn these groups off.

```
                         One group per line:          Side by side:
                                                         1       4
                         1 | Ann | | Cid |            | Ann | | Dan |
| Me | | Bob | | Zoe |   4 | Dan | | Eve |            | Cid | | Eve |     you are in group 2
```

The row shows once you know one of these spells: Cure Poison (level 14, from a quest), Remove Curse (level 24) or Abolish Poison (level 26). It is independent of your bars: it has its own place (see [Settings](#settings)) and its own size, and isn't hidden at rest, as a poison can outlast the fight. The settings can turn it off.

### Who lacks Mark of the Wild (druids)

Out of combat, the icon of **Mark of the Wild** shows under the party's cells, below the name of each member without it, you included, and in a raid, in the top right corner of the other groups' cells (higher cells make it bigger): a left click casts it on them, at its highest rank you know. Gift of the Wild counts too. Nothing shows under a dead member, nor one too far away for the game to know its buffs.

Yours shows without a group too, at the same place, without the cells, and even while your bars are hidden at rest.

In combat, and in battlegrounds, the game hides the party's buffs from addons: the icons go as the fight starts and come back at its end. The settings can turn them off; they also go with the party's cells, when these are off.

### Battle Shout (warriors)

While **Battle Shout** is up on you, yours or another warrior's, its icon shows left of the bars, where the druid's Clearcasting is, as high as them, with its time left. Hover it for its tooltip. At rest, it hides with the health bar. Every rank counts, the seventh too (learned from a book). The settings can turn it off.

---

## Commands

`/instinct` works too, instead of `/inst`.

| Command | Effect |
|---|---|
| `/inst` | Opens the settings (out of combat) |
| `/inst help` | Lists the commands |
| `/inst unlock` | Lets you drag your bars, the target's, the party's cells and the raid's, each on its own, with the left button (out of combat) |
| `/inst lock` | Locks the bars in place (out of combat) |
| `/inst reset` | Puts your bars, the target's, the party's cells and the raid's back in their default place (out of combat), as the settings' Defaults button does |
| `/inst test` | Shows fake Clearcasting and Eclipse procs for 15 s (druids) |
| `/inst sound` | Turns the sound of the procs on or off (druids), like its setting |
| `/inst diag` | Diagnostics: the addon's version, what the game hides from it, the target's classification and its dragon, why the bars stay shown, what a click on the health and mana bars uses, whether it is on, and whether it acts on the press or the release; for druids, Omen of Clarity, Starfire's and Wrath's cast times for Eclipse and its buff (out of combat), Innervate's border with its cooldown, the spells that cure the party, and whether Mark of the Wild is known; for warriors, Battle Shout's highest rank known, its buff (out of combat) and whether its icon is on. Then logs the procs and the cast times in the chat, until `/inst diag` again |

When something doesn't work, paste the output of `/inst diag` in an issue: it isn't translated, so that the developer can read it.

---

## Settings

In **Options > AddOns > Instinct**, with `/inst`, or from the minimap's addons menu (its button lists the addons: click Instinct), out of combat:

| Setting | Default | |
|---|---|---|
| Bar width | 260 | 120 to 400 |
| Bar height | 20 | 8 to 32; the target's bar is 6 px higher |
| Text size | 14 | 8 to 20 |
| Show the percentage | on | left of each bar |
| Show the value | on | right of each bar |
| Low health border under | 30% | 10 to 50% of your health |
| Opacity: health bar | 90% | 10 to 100%, see [Opacity](#opacity) |
| Opacity: mana bar | 90% | druids, in every form |
| Opacity: energy or rage bar | 90% | "Power bar" for the other classes, whatever their power |
| Opacity: target's bar | 90% | with its portrait, its name, its auras and its target |
| Hide the full bars out of combat | on | see [Hiding at rest](#hiding-at-rest) |
| Delay after combat | 20 s | 5 to 120 s |
| Left click on the bars: health bar | Barkskin for druids, nothing for the others | a spell or an item, see [A spell or an item with a click on the bars](#a-spell-or-an-item-with-a-click-on-the-bars) |
| Left click on the bars: mana bar | Innervate for druids, nothing for the others | "Power bar" for the other classes |
| Width of the target's bar | 150% | 100 to 200% of the other bars' width |
| Show only my debuffs | off | on the target, hides the debuffs you didn't put on it; its buffs all show |
| Debuffs and buffs upwards | on | on the target: from its bar up, its target under it; off, from its bar down, its target above it |
| Show the target's target | on | right of the target's bar, above or under it; a click targets it |
| Hide Blizzard's target frame | on | see [Blizzard's target frame](#blizzards-target-frame) |
| Sound of the procs | on | druids; `/inst sound` does the same |
| Clearcasting alert | on | druids |
| Eclipse alert | on | druids |
| Innervate's border under | 15% | druids; 5 to 50% of your mana |
| Cure the party's poisons and curses | on | druids; see [The party's poisons and curses](#the-partys-poisons-and-curses-druids) |
| Spell against the poisons | Abolish Poison | druids; or Cure Poison, on a left click |
| Width of the party's cells | 260 | druids; 120 to 400, the five cells together |
| Height of the party's cells | 28 | druids; 16 to 48 |
| Show the raid's other groups | on | druids; with the cells' width and height above |
| The raid's groups side by side | off | druids; one column per group, instead of one line |
| Show who lacks Mark of the Wild | on | druids; see [Who lacks Mark of the Wild](#who-lacks-mark-of-the-wild-druids) |
| Battle Shout's icon | on | warriors |

They apply at once, but for the bars' (size, texts, opacity, hiding, clicks) and the party's cells' changed as a fight goes on with the settings still open: they wait for its end. If a setting changed, the bars show again when the settings close, for the chosen delay, so that you can see the result.

To move the bars, open Blizzard's **Edit Mode** (Esc > Edit Mode): they turn blue and can be dragged with the left button, like the rest of the interface. Your bars move together, dragged from the health bar or the one under it; the target's bar moves on its own, dragged from it. Without a target, its bar shows its place, empty, named "Target". The druid's row of party cells moves on its own too: its place shows without a group, named "Party", and its cells don't take the clicks meanwhile. So do the raid's other groups, named "Raid", also out of a raid. Out of Edit Mode, the target's bar lets the clicks through again. `/inst unlock` does the same without Edit Mode, then `/inst lock` locks them; `/inst reset`, or the **Defaults** button of the settings, puts them all back in their default place (out of combat): the target's bar centered at the bottom of the screen's first quarter, yours under the character, the party's cells under them, the raid's other groups right of these.

---

## How it works

### Blizzard's personal resource display

At login, Instinct turns off Blizzard's **Personal Resource Display** option (Options > Combat), and the checkbox of the same name in the Edit Mode window: otherwise, Edit Mode would still show Blizzard's block next to Instinct's. If that block is still there the first time, type `/reload`.

If you disable Instinct, turn the option back on in Options > Combat, then the checkbox in Edit Mode, to get Blizzard's bars back.

### Blizzard's target frame

Instinct's target bar shows the target's health, level and name, as Blizzard's target frame does. So only Instinct's shows by default: Blizzard's frame goes into a hidden frame, with its cast bar, its target's target and its combo points, as the game would show it again with each new target. To get it back, untick **Hide Blizzard's target frame** in the settings. The game forbids moving it in combat: a change then waits for the end of the fight, as at a `/reload` in combat. The focus frame stays.

### Secret values

WoW Forever runs on the Midnight client. The game hides some values from addons ("secret values"): an addon may pass them on, but neither compare them nor compute with them.

- **Health and power** are always secret, even out of combat. They go as they are to the bars and their texts, which accept them: the bars work in combat too. To hide a full bar, the game itself turns its value into the bar's opacity, through a curve. Likewise for the low health border, and for the target's total under the mouse, which takes the value's place only while the target isn't full.
- **The target's target's health** is secret like the others: it goes as it is to its bar. The game has no event for it, so it is read again every 0.2 s while it shows; Blizzard's own frame reads it at each image.
- **The target's name** may be secret, when the game restricts who a unit is: it goes as it is to its text, which accepts it. Likewise for its target's name. Whether the target is you may be secret too: then its target shows.
- **Which raid target marker** a unit has is always secret. But addons may test whether it has one, and the game's image of the markers accepts the secret number to show the right one.
- **The time left of a spell's cooldown**, on the bar whose click casts it, may be secret: the game writes it itself into its text (a duration text binding, `C_DurationUtil`), from the cooldown it gives without the global one.
- **Mana for Innervate's border**: likewise, the game turns the mana into the border's opacity. Whether a spell is on cooldown is never secret. But the game only tells whether it is the global cooldown during the `SPELL_UPDATE_COOLDOWN` event: the border keeps what it said last, so a spell cast under 15% mana doesn't make it blink.
- **Combo points** can be secret too. Each segment is a small bar that the game fills itself from their number, without the addon reading it. The gold over each one is a bar from 4 to 5: full at 5 points only.
- **Battle Shout's buff on you** is secret in combat too: Blizzard's aura container reads it itself, by the spell IDs of its seven ranks on WoW Forever (6673, 5242, 6192, 11549, 11550, 11551, 25289), and shows its icon and its time left. The game sizes an aura container to its groups of icons, 1 px without any: this icon, like Barkskin's and Innervate's, fills a frame of its own, which keeps its size.
- **Barkskin's and Innervate's buffs on you** are secret in combat too: Blizzard's aura container reads them itself, by their spell ID, shows their icon and plays its blinking, which the addon only built, and writes their time left.
- **The party's poisons and curses** are secret in combat too: Blizzard's aura container finds them itself, by their dispel type, then shows the debuff's icon, its time left and its type's color. The addon never knows that there is one, so it can neither choose the spell for the click, nor play a sound, nor show the cells only when they are needed. A member's name may be secret: it goes as it is to its text. So may a role: the last one known stays.
- **Who lacks Mark of the Wild**: Blizzard's aura container shows the buffs that are there, not those that aren't. So the addon reads the members' buffs itself, by the spells' names, the same for all their ranks, while the game lets it (`C_Secrets.ShouldAurasBeSecret`): out of combat, every 0.3 s.
- **The target's debuffs and buffs** are secret in combat: the addon can't read them. Blizzard's aura container, made for addons (`CustomAuraContainerTemplate`), reads them itself. The addon only builds each icon's parts (its border, the icon, the countdown's shade, the stacks, the time left) when the game creates it, and the game fills them. The time left's color comes from a curve that the game reads with the seconds left. Afterwards, the game forbids the addon to touch them while auras are secret, so the icons follow the height of the target's bar through the container's scale. The container places them itself, on a new line once the maximum size of a line is reached.
- **Clearcasting**: in combat, the game hides auras from addons. But spell costs stay visible, and Clearcasting makes the next spell free: the buff is up while Healing Touch costs nothing (Rejuvenation or Moonfire if Healing Touch isn't known). Costs change without an event of their own, so they are checked every 0.1 s. The time left starts from 15 s at the proc.
- **Eclipse**: likewise, cast times stay visible. A charge is up while Starfire is at least 0.1 s quicker than usual, compared with Wrath: haste (Nature's Grace gives 10% on WoW Forever) and what slows casts change both by the same percentage, so the ratio between them stays the same. The usual ratio is the one that stays the same for 16 s out of combat, longer than the charges last, so it follows talents and ranks. Being out of combat isn't enough: the Wrath that opens a fight gives its charges just before it. After a `/reload`, until such a quiet moment, it is the highest one seen. After a talent change that lowers it, the alert can show without a charge until the new one is measured, 16 s later. The number of charges and their time left are secret in combat: Blizzard's aura container reads the buff itself, by its spell ID (408255, per the Warcraft Wiki), and fills them in on the icon.

### Secure buttons in combat

Clicking a bar to cast a spell or use an item goes through a secure button over it: in combat, the game lets addons neither show, hide, move nor resize it. So the clicks are set up out of combat: they turn on as combat starts (the game still allows it then), and only turn off out of combat. Innervate's border isn't a secure button: it follows the mana and the cooldown in combat too. A spell learned in combat is cast from its bar at the end of the fight; after a `/reload` in combat, the clicks come at the end of the fight. So does a choice changed in the settings during a fight.

The party's cells are secure buttons too, set up out of combat (after a `/reload` in combat, at the end of the fight). In combat, the game itself shows and hides them as the group changes: the row with a state driver (`[group]`), each member's cell with its unit watch. The raid's cells are created in your first raid, one per place in it (`raid1` to `raid40`), and put in their group's line or column out of combat only. The Mark of the Wild icons are secure buttons too: they hide just before combat, while the game still allows it. The blue veils that take the mouse to drag the cells aren't secure: if Edit Mode closes in combat, they go at once, and the cells can be clicked.

Likewise, the target's menu and the click on its target go through secure buttons over them, set up out of combat (after a `/reload` in combat, at the end of the fight). In combat, the game itself shows each one while its unit exists, and hides it otherwise (its unit watch). The menu is the game's own (`togglemenu`, made for addons' unit frames); for a player of the enemy faction, it opens the menu of the other players, whose entries differ a little from those of Blizzard's target frame. The buttons aren't children of the target's bar, nor anchored to it: in combat, the game also forbids showing or hiding the parents of a secure button and [what it is anchored to](https://warcraft.wiki.gg/wiki/API_ScriptRegion_IsProtected), so the bar could neither show for a new target nor hide. They hang on an empty frame that keeps the bar's place and size. While you target yourself, nothing shows there, but a click still targets your target's target: yourself.

The buttons of the bars hang on them, so in combat the game refuses to move and size the bars too: `/inst unlock`, `/inst lock`, `/inst reset` and dragging only work out of combat, and a new size waits for the end of the fight. Likewise if Edit Mode opens or closes in combat: the bars turn blue or not at once, but catch the mouse, or let it through again, at the end of the fight.

### Saved data

`InstinctDB`, per character (`WTF\Account\<account>\<server>\<character>\SavedVariables\Instinct.lua`): the settings above, the sound of the procs, the place of your bars, the target's, the party's cells and the raid's (once moved). A setting missing from it (from an older version) takes its default value.

---

## Development

```
WoW-Forever-Instinct/
├── README.md
├── CHANGELOG.md              ← changes of each version
├── LICENSE
├── .luacheckrc               ← Luacheck configuration (static analysis)
├── .github/
│   ├── workflows/
│   │   └── build.yml         ← CI: Luacheck, tests, zip, GitHub release
│   └── luacheck-matcher.json ← Luacheck warnings as annotations of the CI
├── scripts/
│   ├── package.sh            ← builds the addon zip in dist/
│   ├── changelog.sh          ← prints a version's section of CHANGELOG.md
│   └── install.sh            ← copies the addon into the game, from WSL
├── media/
│   ├── Instinct.png          ← original logo (1024 × 1024)
│   └── logo.png              ← logo of this README
├── Instinct/                 ← folder to copy into Interface\AddOns
│   ├── Instinct.toc          ← metadata and load order of the files
│   ├── Icon.tga              ← icon in the game's AddOns list (64 × 64, transparent)
│   ├── Fonts/
│   │   ├── LiberationSans-Bold.ttf    ← font of the bars, like Arial (Liberation Fonts 2.1.5)
│   │   └── LiberationSans-LICENSE.txt ← its license (SIL Open Font License 1.1)
│   ├── Locales/
│   │   ├── enUS.lua          ← English strings (default)
│   │   └── frFR.lua          ← French translation
│   ├── Core.lua              ← helpers, saved variables, /inst commands, Blizzard's display
│   ├── Bars.lua              ← health, power, mana and target bars, combo points, hiding
│   ├── TargetAuras.lua       ← the target's debuffs and buffs
│   ├── Procs.lua             ← proc alerts on the bars: icon, color, pulse, sound
│   ├── Clearcasting.lua      ← Clearcasting alert (druids)
│   ├── Eclipse.lua           ← Eclipse alert, time for Starfire (druids)
│   ├── BarClicks.lua         ← a spell or an item with a click on the health and mana bars
│   ├── DruidSpells.lua       ← Barkskin's and Innervate's icons while they are up, Innervate's border (druids)
│   ├── PartyCures.lua        ← the party's and the raid's poisons and curses, cured with a click, and who lacks Mark of the Wild (druids)
│   ├── BattleShout.lua       ← Battle Shout's icon while it is up (warriors)
│   └── Options.lua           ← settings panel
└── tests/                    ← tests outside the game (simulated WoW API)
    ├── wowmock.lua
    └── test_instinct.lua
```

The files share the addon table (`local ADDON_NAME, ns = ...`) and only create the globals WoW requires: the saved variables, the `/inst` command, the function of the minimap's addons menu (`Instinct_OnAddonCompartmentClick`, declared in `Instinct.toc`) and the named frames (`InstinctResourceBars`, `InstinctTargetAuras`, `InstinctClearcasting`, `InstinctEclipse`, `InstinctEclipseCharges`, `InstinctHealthClick`, `InstinctManaClick`, `InstinctInnervateReady`, `InstinctBarkskinActive`, `InstinctInnervateActive`, `InstinctBattleShout`, `InstinctTargetOfTarget`, `InstinctTargetMenu`, `InstinctPartyCures`, `InstinctRaidCures`, `InstinctCure_player`, `InstinctCure_party1` to `4` and `InstinctCure_raid1` to `40`, `InstinctMark_player`, `InstinctMark_party1` to `4` and `InstinctMark_raid1` to `40`).

**A feature for another class**: a file of its own, like `Clearcasting.lua`, added to `Instinct.toc` and started in `Core.lua` for that class only (`ns.isDruid` for the druid's, `ns.isWarrior` for the warrior's, like `BattleShout.lua`). It may add its information on the bars through `ns.bars` (see the end of `Bars.lua`).

**Translations**: every displayed string is in `Locales/enUS.lua`. A translation is a file that only applies on its client language (`GetLocale()`) and replaces the strings it defines; missing strings stay in English. Add the file to `Instinct.toc` after `enUS.lua`. The output of `/inst diag` stays in English.

**Tests**: they load the addon with Lua 5.1, the version used by WoW, in the order of the `.toc`, with a simulated WoW API that enforces the client's rules: a secret value can't be compared, computed with, concatenated or printed, and what the game forbids addons in combat, on the secure buttons and all they hang on, isn't done and is recorded as blocked. They replay the main scenarios: login and Blizzard's display, saved settings, forms and the mana bar, low health border, the bars' opacity, target (wider bar, level by difficulty and name, its target and its click, its menu on a right click (secure buttons the game shows, in combat too), reactions, dead, tapped, portrait, dragon of elites and rares, raid target markers, total under the mouse), the target's auras (Blizzard's aura container: groups, their places in the grid, down or up with the target's target on the other side, icons' parts, time left under them and its colors, size, new target, only yours), combo points (gold at 5), secret values, the player not loaded yet (a loading screen), hiding at rest (delay, combat, rage, Edit Mode, option), settings panel (each setting applied at once, the druid's only for druids, the warrior's for warriors; Blizzard's target frame hidden and back, in combat, at login in combat; the Defaults button, which resets the places too), the minimap's addons menu, moving the bars (Edit Mode, commands, dragging, the target's bar on its own and its place without a target, in combat), commands, `/inst diag`, Clearcasting (proc, sound, test, probe spell, unreadable costs), Eclipse (charges, Nature's Grace, the violet mana bar in cat and bear forms, both procs side by side, slowed casts, usual ratio, a fight opened with Wrath, a `/reload` with charges up, unreadable cast times, the charges' number by the aura container, its buff in `/inst diag`), the clicks on the bars (secure buttons, press or release, the icon under the mouse, grey with its time left on cooldown, on and off with the bars, spells learned, in combat, login in combat, the choices listed, another spell, on oneself or on the target, an item, its cooldown and none left, nothing, a new rank, the other classes, 1.0.0's setting), Barkskin and Innervate (their icon blinking with its time left while the buff is up (Blizzard's aura container), hidden at rest with its bar, Innervate's border by mana and cooldown), Battle Shout (Blizzard's aura container, its ranks, size, hidden at rest, option, `/inst diag`), the party's poisons and curses (secure buttons, the spell of each click, Blizzard's aura container by dispel type, names, range, group changing in combat, spells learned, the poisons' spell chosen, their own size, moved on their own and their place without a group, option, login in combat, `/inst diag`), who lacks Mark of the Wild (its click, yours without a group, Gift of the Wild, dead or too far, hidden in combat and in battlegrounds, option, spell learned, `/inst diag`), the raid's other groups (their lines and numbers, one's own left out, a full raid, members who leave, join or change group, in combat too, size, side by side, option, moved on their own, their Mark of the Wild), the tanks' and healers' icons, how often the cells are checked, other classes, French client. They also check that the French translation has the same strings and placeholders as English, that the icon declared in the `.toc` is a 64 × 64, 32-bit TGA, and that Liberation Sans Bold is a TrueType file of the addon, with its license.

Install Lua 5.1 with `sudo apt install lua5.1`, then run them from the repository root:

```bash
lua5.1 tests/test_instinct.lua
```

**Static analysis**: [Luacheck](https://github.com/lunarmodules/luacheck) checks the Lua code: undefined or accidental global variables, unused variables, shadowing, line length. Its configuration, `.luacheckrc`, lists the game functions the addon uses: add a new one there when the addon starts using it. Install it with `sudo apt install lua-check` (or `luarocks install luacheck`), then run it from the repository root:

```bash
luacheck .
```

Bump `## Version` in `Instinct.toc` on every change to the addon's files (`Instinct` folder): `/inst diag` shows the version, which tells which version is loaded in game. Describe the change for players in the version's section of [CHANGELOG.md](CHANGELOG.md) (`## 1.1.0`). A change to the tests, the CI or the documentation alone doesn't need a new version. Versions follow [semantic versioning](https://semver.org/): the last number goes up for a fix (1.0.1), the middle one for a new feature (1.1.0), the first one for an incompatible change (2.0.0).

### Release

The [Build](.github/workflows/build.yml) workflow runs Luacheck and the tests, checks that `CHANGELOG.md` has a section for the version, and builds the zip on every push and pull request. The zip is attached to the run, as `Instinct-<version>-<branch>.zip` in its artifacts. It contains the `Instinct` folder and the license. `<branch>` is the branch name, normalized: lowercase, `a-z` and `0-9` kept, anything else turned into `-`, cut to its first 8 characters (`feat/first-version` gives `feat-fir`). The zip of a release has no suffix: `Instinct-<version>.zip`.

To publish a version:

1. Set the version in `## Version` of `Instinct.toc` and in "Current version" at the top of this README, and describe it in its `## <version>` section of `CHANGELOG.md`.
2. Merge into `main`, then tag and push the tag: `git tag v1.0.0 && git push origin v1.0.0`.
3. The workflow checks that the tag matches both versions and that the changelog has the section. Then it creates the GitHub release with the zip, and the section as notes.

To build the zip locally (committed files only): `scripts/package.sh` writes `dist/Instinct-<version>-<branch>.zip` for the current branch, and `scripts/package.sh ""` writes the release zip, without suffix.

### Still to verify in game

- [ ] The party's cells: hidden alone, one per member in a group, in and out of combat, also when someone joins or leaves during a fight.
- [ ] The party's cells moved on their own with `/inst unlock` and in Edit Mode, also without a group; still there after a `/reload`, and when the bars move.
- [ ] In a raid: your group in the row, you first, the other groups right of it, each on its line with its number; a poison, a curse and the clicks there too. Someone who joins, leaves or changes group, in and out of combat, without an "action blocked" message. In a battleground too.
- [ ] The raid's groups side by side (setting): one column per group, under its number, changed at once.
- [ ] Mark of the Wild's icon in the corner of the other groups' cells: big enough to click, and it casts on the right member.
- [ ] A tank's and a healer's icon in the corner of their cell, once their role is set, in a group and in a raid, also in combat; none for the others.
- [ ] The raid's other groups moved on their own, also out of a raid; still there after a `/reload`.
- [ ] "Spell against the poisons" in the settings: its two choices are named, and a left click casts the chosen one.
- [ ] A poison on a member: the cell blinks green, with its icon and its time left, in and out of combat; a left click cures it. A curse: purple, a right click removes it. On yourself too.
- [ ] Mark of the Wild's icon under each member without it, out of combat: a left click casts it, at your highest rank, and the icon goes. Also with Gift of the Wild, on a low-level member, and on yourself without a group. The icons go as a fight starts and come back at its end, without an "action blocked" message.
- [ ] From cat or bear form, a click casts the spell (the game leaves the form itself) or is refused.
- [ ] A member out of range is dimmed, also when far away or in another zone.
- [ ] The clicks on the bars: the settings list your spells and the usable items of your bags, with their icons; each choice works on yourself, in and out of combat (a potion, a bandage, a heal at its highest rank), and an attack spell on your target. Without an "action blocked" message.
- [ ] An item's icon under the mouse: grey with its time left on cooldown, grey without any left.
- [ ] Barkskin's and Innervate's icons still blink while their buff is up.
- [ ] Eclipse: the alert shows from the first Wrath of a fight opened from range, and for the whole fight; never after a critical strike alone (Nature's Grace).
- [ ] The target's debuffs and buffs going up, or down (setting): the first line beside the bar; the target's target on the other side, not over the time left, and a click on it targets it.
- [ ] The target's target's portrait and health bar: readable, its health follows in combat, its color tells its reaction. In a battleground too, without a Lua error.
- [ ] The target's debuffs and buffs in a grid: 7 in a line, the buffs on their own lines after the debuffs, the time left readable under each icon between two lines.

---

## License

[MIT](LICENSE). The Liberation Sans font in `Instinct/Fonts` is under the [SIL Open Font License 1.1](Instinct/Fonts/LiberationSans-LICENSE.txt).
