<p align="center"><img src="media/logo.png" alt="Instinct logo" width="160"></p>

# Instinct — combat help for WoW Forever

An addon for **World of Warcraft: Forever** that helps in combat, with features for every class and others by class (most of them for druids for now):

- **health and power bars** under your character, in place of Blizzard's personal resource display, with a **mana bar** in cat and bear forms;
- the **target's health** in the upper part of the screen (or wherever you move it), on a wider bar, colored by its reaction, with its **level** (colored by difficulty) and **name**, its **target**, its portrait (in Blizzard's dragon for an **elite**, a boss or a **rare**), its **debuffs and buffs**, yours apart from the others', and your **combo points**;
- the **enemies in combat**, a bar for each, from two of them;
- the **threat**, on the bars of the target and of these enemies: who attacks you, and who is about to;
- **you, the group and the raid** in cells of its own, in place of Blizzard's frames, with the same information;
- bars that **hide at rest** out of combat;
- a **spell or an item** of your choice with a click on your health or mana bar (for druids, **Barkskin** and **Innervate** by default);
- at the end of each of these cells, up to six **buttons of your choice**: a cure, a heal, any other spell or an item, used on the member with a left or a right click. They blink for what they cure, and light up for who needs a heal, or when you choose. For druids, three by default: **poisons and curses**, **Rejuvenation and Regrowth**, **Healing Touch**;
- for druids, **Clearcasting** (Omen of Clarity) and **Eclipse** alerts, and **Swiftmend** in the cell itself;
- for druids, mages, priests and paladins, **who lacks their buff** in the group and the raid (Mark of the Wild, Arcane Intellect, Fortitude...), cast with a click;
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
                                                        |Bu|            the others' buffs, above their debuffs
+------+ 12 Wolf                                        +--+            level by difficulty, then name
|      | +--------------------------------------------+ +--++--++--+
| face | | 25%               target               300 | |De||De||De|    the others' debuffs, 7 in a line at most
|      | | ======= =======                            | +--++--++--+    combo points (cat form), gold at 5
+------+ +--------------------------------------------+
                         +--++--++--+                   » [o] | Tank ==== |    its target and its health
                         |De||De||Bu|                                          your own debuffs and buffs
                         +--++--++--+
         +--+ +---------------------------------------+
         |  | | Fireball ======                       |            what the target casts
         +--+ +---------------------------------------+
     +----+   +----------------------------------+
     |    |   | 80%          health          800 |  click: a spell or an item (red border: health < 30%)
     | CC |   +----------------------------------+
     |    |   | 60%           mana           600 |  another one (gold border: Innervate ready, mana < 15%)
     +----+   +----------------------------------+
              |              energy          100 |  energy, or rage in bear form
              +----------------------------------+
```

On the left of the screen, you, then your group, for a druid:

```
                               [-]
     +---------------------------+
|Cl| | (T) Bob         +--+      | +----+ +----+ +----+  +----+
+--+ | [De][Bu]        |Sw|  75% | | Po | | Re | | HT |  | MW |
|42| | ======== mana =========   | +----+ +----+ +----+  +----+
     +---------------------------+
  Cl: the class, with the level under it, except at the highest one
  Po, Re and HT: the druid's three buttons by default; yours to choose, up to six, for every class;
      the right click's icon is small, in the bottom right corner:
  Po: green for a poison, purple for a curse, with its time left; left click: cures the poison, right click: removes the curse
  Re: while health is missing; left click: Rejuvenation, right click: Regrowth
  HT: while health is missing; left click: Healing Touch
  Sw: while your Rejuvenation or Regrowth is on, with its time left; left click: Swiftmend (a talent)
  [-]: hides Po, Re, HT and Sw for everyone at once, then [+] shows them again
  MW: out of combat, who lacks Mark of the Wild (your own class's buff for the others); a click casts it
  the rest of the cell: left click: targets, right click: the game's menu
```

### Health and power

Two flat bars with a thin black border, which glide to their new value. The percentage is on the left, the value on the right, in Liberation Sans Bold (size 14 by default), with a thin shadow to stay readable on light colors. Under 30% health (a setting), a red border lines the health bar, outside its black border.

The power bar follows your form: mana (blue), energy (dark gold, darker than Blizzard's yellow) or rage. Like Blizzard's display, only mana shows a percentage. In cat and bear forms (druids), a mana bar takes the power bar's place, under the health bar, and the energy or rage shows below it.

### The target

In the upper part of the screen by default, centered, a bar shows the target's health while you have one: wider than the others (150% of their width, a setting) and 6 px higher, to tell it apart at a glance. It can be moved elsewhere, on its own (see [Settings](#settings)). Just above it on the left, next to the portrait, in line with its percentage: the target's level, in bigger type, then its name, cut short in line with its value. The level takes the color Blizzard's target frame gives it, by how hard the target is for you: grey (trivial), green (easy), yellow (fair), orange (difficult), red (impossible), gold for a target you can't attack, and "??" when it is too high to tell. Its color tells its reaction: red (hostile), gold (neutral), green (friendly), grey when it is dead or tapped by another player (no loot, no experience). Its portrait, twice as high as the bar, tells what you are targeting. For an elite, a boss or a rare, it becomes round, framed by the dragon of Blizzard's target frame, drawn over it and placed as Blizzard places it on WoW Forever: gold for an elite, gold and winged for a boss (a dungeon's too), silver and winged for a rare (elite or not). Left of the portrait, clear of the dragon: its **raid target marker** (skull, cross...), when it has one. Right of the bar and under it (or above it, see below): the **target's target**, an arrow, its square portrait, 1.5 times as high as the bar, and its **health bar** with its name inside, half as wide as your bars and colored like the target's, while the target has one (not while you target yourself), to see who it attacks; its own raid target marker follows its bar; a left click on it targets it, its portrait lights up under the mouse; the settings can turn it off. Hover the bar while the target isn't full: its value gives way to its health out of its total (1500/3000). A **right click** on the target (its bar, portrait, level or name) opens the game's menu for it, as on Blizzard's target frame. The other clicks still reach the world, except while the bars are unlocked, to move them. This bar doesn't hide out of combat.

On the left edge of the bar, the **threat**: **yellow** when you have more than who the target attacks, so it is about to turn to you, **red** while it attacks you. Nothing on a friend, or while it isn't fighting you.

Just under it, centered: **your own debuffs and buffs** on the target (your pet's too), on one line as wide as the bar at most, then on a new one.

Under this line, as on Blizzard's target frame: **what the target casts**, the spell's icon, its name, and an orange bar that fills until the spell goes off, or empties while the target channels it. It is **grey when the spell can't be interrupted**. Its instant spells don't show, as on Blizzard's cast bars. A setting turns it off.

Right of it, going up in a grid of 7 icons in a line and 5 lines at most: **the others'** debuffs first (the settings can hide them), on 3 lines at most, then the others' buffs on lines of their own, 2 at most. All these icons are as high as the bar. Each one shows the stacks, and the time left under it in small type ("57 m", "8 s"): white, yellow in its last 10 seconds, red in its last 5. A debuff's border takes the color the game gives its dispel type (magic, curse, disease, poison, bleed), as on Blizzard's target frame. Hover an icon for its tooltip.

The first line of this grid is beside the bar and the next ones above it, with the target's target on the other side: under the grid, clear of the time left of its first line. Untick **Debuffs and buffs upwards** in the settings to have the lines go **down**, and the target's target above the bar. The bar's default place leaves the exact room for the 5 lines going up: the highest one touches the top of the screen, whatever the height of the bars.

### The enemies in combat

During your fights, **from two enemies**, a column of bars right of your character shows those that fight (for one alone, the target's bar is enough), in the order in which they joined: when one dies or leaves, the next ones move up. Each bar shows:

- its **health**, in the color of its reaction as on the target's bar, its percentage and its **name**;
- its **raid target marker** (skull, cross...), left of the bar;
- a **white outline** around your target;
- the **threat**, on its left edge, yellow or red, as on the target's bar;
- **who it targets**, right of the bar, after an arrow: the name, in the color of the class for a player, in white for a pet. A setting turns it off;
- its **debuffs and buffs**, in a line of 8 icons at most under the bar, as on Blizzard's nameplates: first the crowd controls (stuns, roots, fears...), from anyone, then your own other debuffs, then the enemy's buffs. Each icon shows its time left at the top, in the same colors as on the target, and its stacks at the bottom. Hover it for its tooltip. A setting turns them off, and the bars close up.

To see them only there, hide those of Blizzard's nameplates in the game's own settings (Options > Nameplates): for the enemies' auras, untick buffs, debuffs and crowd controls.

The enemies that someone out of your group fights (grey, no loot) are left out, and so are those that don't fight.

The game only tells addons about the enemies **whose nameplate shows**: turn on the enemies' nameplates (V by default). To keep the enemies behind you too, Instinct turns on Blizzard's option for the nameplates off screen (**Show Offscreen Nameplates**, in Options > Nameplates), once per character, out of combat, and says so in the chat: if you turn it off afterwards, it stays off. The bars can't be clicked: the game refuses to target an enemy by its nameplate for an addon. The clicks go through them, to the world.

They move on their own (see [Settings](#settings)), and the settings can turn them off.

### Combo points

In cat form, your combo points on the target show along the bottom of its bar: bright red segments outlined in black, only those it has. At 5, they all turn gold: time for a finishing move. Without combo points, nothing is drawn.

### Hiding at rest

Out of combat for 20 seconds, each bar hides while it is at rest: health, mana and energy full, rage empty. A bar comes back as soon as it moves (damage, a spell cast), and all of them come back in combat, while Clearcasting or Eclipse is up and while they are unlocked (Edit Mode or `/inst unlock`). The delay can be changed, and the hiding turned off, in the settings.

Each bar hides on its own: the game doesn't let addons compare these values, even out of combat (see [Secret values](#secret-values)), so it can't hide them all together. Barkskin's and Innervate's icons, while their buff is up, hide with their bar.

### Opacity

Each bar has its own opacity in the settings, from 10 to 100% (opaque), 90% by default: health, mana, energy or rage, and the target's bar. The mana's applies in every form, in caster form as in cat and bear forms. It covers the whole bar, texts included, and for the target's its portrait, level, name, auras and target. What warns you stays bright: the low health border, Innervate's border and the icons on or next to your bars. While the bars are unlocked, they are all opaque. The enemies' bars and the cells of the group and the raid always are, but for the cells out of range.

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

### The group and the raid

On the left of the screen, Instinct shows a **cell for you**, always, in a group or not, then one per member of your group, from top to bottom. Blizzard's frames, yours included, hide. Each cell shows what Blizzard's do, and the class:

- the **icon of the class**, left of the health, with the **level** under it, in a black square, for you and everyone who isn't at the highest one yet;
- the **health**, in the color of the class, and its percentage; over it, the **heals on their way** (green), the **shields** (light blue) and what **absorbs the heals** (dark red); "Dead", "Ghost" or "Offline" in place of the percentage; and the **power** under it (mana, energy or rage);
- **your heal being cast** on the member: in place of its power, a green bar that fills until the end of the cast. It shows for the spells with a cast time only, not for the instant ones or the channeled ones, and lights up every member that the heal will reach;
- the **name**, after the icon of a **tank**, a **healer** or the raid's main assist, and the **leader**'s crown; on the right, the **PvP** icon while it is on, and in your cell the **resting** one;
- its **debuffs**, then the **buffs you cast** on it, as many as fit, bigger in combat;
- its **pet**, in a lower cell under it: its name, its health and its percentage, and for a hunter, the happiness of your own;
- in the middle, the answer to a **ready check**, a **summon**, a **resurrection** on its way, **another phase** or another group;
- a **white outline** for your target, a **yellow to red** one for who draws the enemies' attention; out of range (40 yards), the cell is dimmed.

**In combat**, the names of your group, with their icons, go **above the cells**, and the debuffs and buffs take their place: they are almost twice as big (25 px instead of 14), so fewer fit, five for a druid and four with Swiftmend, six for the other classes. The debuffs come first, then your buffs, those that end first before the long ones: your heals before Thorns. The names come back in the cells at the end of the fight. Their room above each cell is there out of combat too, as the game forbids moving the cells during a fight. The pets and the raid's other groups don't change.

A **left click** targets the member, a **right click** opens the game's menu, as on Blizzard's frames. Under the mouse, the game's tooltip shows, and all the member's debuffs and buffs beside its cell, with their time left.

A hunter and a warlock always have the room of their pet under their cell, as they can call it during a fight, when the game forbids moving the cells. The others have it while they have a pet: one that comes during a fight shows at its end.

**In a raid**, this column is your own group, under its number, you first. The **other groups** are in smaller cells: a column per group, under its number. In a raid of 10, the other group shows **just above** yours; in a bigger one, they show right of it. A setting puts each group on **a line** instead, after its number. These cells don't have the percentage nor the PvP icon; the pets are under their owners too. Someone who joins or changes group during a fight shows in the right place at its end; meanwhile, a click always goes to the member named in the cell. With two buttons per cell, the columns of a raid of more than 30 don't fit beside your group on a 16:9 screen at the default scale: choose the lines, or narrower cells.

```
You are in group 2:

A raid of 10:       A bigger one:                   A line per group (setting):

   1
| Ann |                2         1       4             2
| Cid |             | Me  |   | Ann | | Dan |       | Me  |   1 | Ann | | Cid |
   2                | Bob |   | Cid | | Eve |       | Bob |   4 | Dan | | Eve |
| Me  |             | Zoe |                         | Zoe |
| Bob |
```

The role is the one set in the game: by each player, by the group's leader (right click on a cell > Set Role) or by the role check; the raid's main tanks count as tanks. Someone who set none has no icon.

Your group's cells and the raid's move each on their own (see [Settings](#settings)), and have their own width; the raid's follow your group's until you move them. The settings can turn all of it off: Blizzard's frames come back at once. Not taken over from them: the portraits, the voice chat's icon, and from your own frame, the time left before your PvP ends and your pet's power.

### The buttons at the end of the cells

At the end of each cell, up to six **square buttons** each use a spell or an item on the member with a left click, and another one with a right click. You choose them in the settings, for **every class**: they first show the two clicks of one button, then those of the next one as soon as it has something to do. As many buttons show as you have set up: one if you set up one, three if you set up three. With nothing on both clicks, a button goes and leaves its room.

Druids have three of them by default; the other classes have none:

| Button | Left click | Right click |
|---|---|---|
| 1 | Abolish Poison | Remove Curse |
| 2 | Rejuvenation | Regrowth |
| 3 | Healing Touch | nothing |

In the list of each click:

- the **cures and the heals** of your class (druid, priest, paladin, shaman, mage), in grey those you don't know yet. Until you learn it, Abolish Poison is replaced by Cure Poison, Abolish Disease by Cure Disease, and Cleanse by Purify;
- your **other spells** but those that harm: a buff, Innervate, a resurrection... Not all of them can be cast on someone else: the game then casts them on you, or refuses them;
- the **items** you wear or have in your bags that have a use: a bandage for instance.

Spells are cast at the highest rank you know. A button shows the icon of its left click, and in its **bottom right corner**, over a quarter of it, the icon of its **right click**. With only one of them, its icon takes the whole button. By default, what it tells follows its two clicks:

- **one cures**: when the member gets a debuff that it removes, the button takes the color of its type, **green for a poison, purple for a curse, blue for a magic effect, brown for a disease**, and shows its icon, both blinking, with its time left. With several of them, it shows one, then the next one;
- **one heals**: its icon is in full color while the member's health isn't full;
- **with nothing to do**, its icon is grey and faint. If it neither cures nor heals, it always stays in full color: an item, a buff...

A third list, for each button that you have set up, lets you choose **what lights it up** instead:

| Choice | The button's icon is in full color |
|---|---|
| Automatic (default) | as above |
| Always | all the time |
| Health under 100, 90, 75, 50 or 35% | while the member's health is under this threshold |
| Poison, Curse, Disease, Magic | while the member has a debuff of this type, whatever the clicks do: the button blinks with the debuff's icon, as above |
| My spell missing | while the member doesn't have the buff or the heal over time that your left click puts on it (your right click without a left one), at any rank you know; once it does, the icon is grey with the spell's time left |

The rest of the time, the icon is grey and faint, and the button still takes the clicks. Only your own spell counts, not another player's; a spell that leaves no buff, or an item, is always missing. For someone dead or offline, neither the health nor your spell missing lights it up.

It is dimmed out of the range of the spell whose icon is the big one, and with the cell, at 40 yards, for the heals and the items.

Nothing is cast on its own: the game wants a click for each spell. As it hides the health and the debuffs from addons (see [Secret values](#secret-values)), the addon can't play a sound for them, and the buttons take the clicks at full health or with nothing to cure too: a click then casts the spell for nothing.

The first button takes its room from the cell; the others add to its width. **From the third one on**, they show in your own group only, and in the other group of a raid of 10: in a bigger raid, the columns would no longer fit on the screen. The cells change width out of combat only: a third group that comes during a fight, or a button added in the settings, waits for its end.

### Swiftmend (druids)

With the **Swiftmend** talent, its icon shows **inside your group's cells**, left of the percentage, only while you can use it: your Rejuvenation or your Regrowth, which the spell needs, is on this member, and Swiftmend is off cooldown (15 seconds). It shows the time left of one of them. A **left click** on it casts Swiftmend on this member; a right click opens the game's menu, as on the rest of the cell.

Only yours count, as for the spell: not another druid's. The icon is dimmed with the cell, out of range (40 yards, the spell's). As the game hides the auras from addons in combat (see [Secret values](#secret-values)), its place, which lights up under the mouse, takes the left clicks without the icon too: the spell is then refused, and the member isn't targeted. It shows in your own group only, as the raid's other cells are narrower; the settings can turn it off, and the button below hides it with the others.

### Hide the buttons

A small button just above your cell, at its right end, a **−**, **hides all these buttons at once**, the raid's too. It then turns into a **+**, which shows them again. Both work in combat. The choice is kept, also after a `/reload`. Hidden, they don't take the clicks and keep their room, so that nothing else moves; the settings turn off for good those you never use, and give their room back. The icons of the missing buffs aren't concerned. It shows only if the cells have any button.

### Who lacks your buffs (druids, mages, priests, paladins)

Out of combat, the icon of **your buff** shows right of the cell of each member of your group without it, you included, and in a raid, in the top right corner of the other groups' cells: a left click casts it on them, at its highest rank you know.

| Class | Buff | For whom |
|---|---|---|
| Druid | Mark of the Wild | everyone |
| Mage | Arcane Intellect | who has mana: not the warriors nor the rogues |
| Priest | Power Word: Fortitude, then Divine Spirit | everyone, then who has mana |
| Paladin | a blessing: Kings, Wisdom (for who has mana) or Might, the first one you know that the member doesn't have yet | who has none of yours, as you can only have one on a member |

The version for the whole group counts too: Gift of the Wild, Arcane Brilliance, Prayer of Fortitude, Prayer of Spirit, the Greater Blessings. There is one icon per member: for a priest, it turns into Divine Spirit's once Fortitude is cast. A spell you don't know yet shows nothing. The other classes have no lasting buff to cast on a member.

As its absence shows, the buff itself isn't among the cell's: the room is left to your heals. The blessings stay there, to tell which one is on. All the member's buffs are still beside the cell under the mouse, with their time left. Nothing shows for a dead member, nor one too far away for the game to know their buffs.

In combat, and in battlegrounds, the game hides the group's buffs from addons: the icons go as the fight starts and come back at its end. The settings can turn them off; they also go with the cells, when these are off.

### Battle Shout (warriors)

While **Battle Shout** is up on you, yours or another warrior's, its icon shows left of the bars, where the druid's Clearcasting is, as high as them, with its time left. Hover it for its tooltip. At rest, it hides with the health bar. Every rank counts, the seventh too (learned from a book). The settings can turn it off.

---

## Commands

`/instinct` works too, instead of `/inst`.

| Command | Effect |
|---|---|
| `/inst` | Opens the settings (out of combat) |
| `/inst help` | Lists the commands |
| `/inst unlock` | Lets you drag your bars, the target's, the enemies', your group's cells and the raid's, each on its own, with the left button (out of combat) |
| `/inst lock` | Locks the bars in place (out of combat) |
| `/inst reset` | Puts your bars, the target's, the enemies', your group's cells and the raid's back in their default place (out of combat), as the settings' Defaults button does |
| `/inst test` | Shows fake Clearcasting and Eclipse procs for 15 s (druids) |
| `/inst sound` | Turns the sound of the procs on or off (druids), like its setting |
| `/inst diag` | Diagnostics: the addon's version, what the game hides from it, the target's classification and its dragon, why the bars stay shown, what a click on the health and mana bars uses, whether it is on, and whether it acts on the press or the release, whether the group's cells show, your group in the raid, what each click on the cells' buttons uses, what lights them up if it isn't automatic, and whether they are hidden; for druids, Omen of Clarity, Starfire's and Wrath's cast times for Eclipse and its buff (out of combat), Innervate's border with its cooldown, and whether Swiftmend is ready; for druids, mages, priests and paladins, whether their buffs are known; for warriors, Battle Shout's highest rank known, its buff (out of combat) and whether its icon is on. Then logs the procs and the cast times in the chat, until `/inst diag` again |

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
| Show what the target casts | on | under the target's bar and your own debuffs |
| Hide Blizzard's target frame | on | see [Blizzard's target frame](#blizzards-target-frame) |
| Bars of the enemies in combat | on | see [The enemies in combat](#the-enemies-in-combat) |
| Show who each enemy targets | on | right of these bars |
| Show the enemies' debuffs and buffs | on | under these bars: crowd controls, your own debuffs, the enemy's buffs |
| Instinct's character, group and raid frames | on | off, Blizzard's come back; see [The group and the raid](#the-group-and-the-raid) |
| Width of your group's cells | 220 | yours too; 120 to 300, the first button included; the class's icon and the other buttons add to it |
| Height of the cells | 46 | 44 to 56; the raid's too |
| Width of the raid's other cells | 130 | 60 to 160, the icon and the buttons likewise |
| One line per group of the raid | off | instead of one column per group |
| Button 1 to 6, left and right click | druids: see [The buttons](#the-buttons-at-the-end-of-the-cells); nothing for the others | the spell or the item that each click uses; the settings of a button show once the one before has something to do; from the third one on, in your group and in the other one of a raid of 10 |
| Button 1 to 6, lights up | automatic | what puts the button's icon in full color, for the buttons that have something to do: see [The buttons](#the-buttons-at-the-end-of-the-cells) |
| Swiftmend with a click | on | druids with this talent; its icon inside your group's cells, see [Swiftmend](#swiftmend-druids) |
| Show who lacks your buffs | on | druids, mages, priests, paladins; off, the buff shows in the cells again; see [Who lacks your buffs](#who-lacks-your-buffs-druids-mages-priests-paladins) |
| Sound of the procs | on | druids; `/inst sound` does the same |
| Clearcasting alert | on | druids |
| Eclipse alert | on | druids |
| Innervate's border under | 15% | druids; 5 to 50% of your mana |
| Battle Shout's icon | on | warriors |

They apply at once, but for the bars' (size, texts, opacity, hiding, clicks) and the group's and raid's cells' changed as a fight goes on with the settings still open: they wait for its end. If a setting changed, the bars show again when the settings close, for the chosen delay, so that you can see the result.

To move the bars, open Blizzard's **Edit Mode** (Esc > Edit Mode): they turn blue and can be dragged with the left button, like the rest of the interface. Your bars move together, dragged from the health bar or the one under it; the target's bar moves on its own, dragged from it. Without a target, its bar shows its place, empty, named "Target". Your cell and your group's move together, on their own too: their whole place shows, named "Group", and they don't take the clicks meanwhile. So do the raid's other groups, named "Raid", also out of a raid, and the enemies' bars, named "Enemies", also out of combat. Out of Edit Mode, the target's bar lets the clicks through again. `/inst unlock` does the same without Edit Mode, then `/inst lock` locks them; `/inst reset`, or the **Defaults** button of the settings, puts them all back in their default place (out of combat): the target's bar centered in the upper part of the screen, with room above for its debuffs and buffs, yours under the character, the enemies' right of it, your group's cells on the left where Blizzard's frames are, the raid's other group just above these, or right of them when there are several, or no room above.

---

## How it works

### Blizzard's personal resource display

At login, Instinct turns off Blizzard's **Personal Resource Display** option (Options > Combat), and the checkbox of the same name in the Edit Mode window: otherwise, Edit Mode would still show Blizzard's block next to Instinct's. If that block is still there the first time, type `/reload`.

If you disable Instinct, turn the option back on in Options > Combat, then the checkbox in Edit Mode, to get Blizzard's bars back.

### Blizzard's target frame

Instinct's target bar shows the target's health, level and name, as Blizzard's target frame does. So only Instinct's shows by default: Blizzard's frame goes into a hidden frame, with its cast bar, its target's target and its combo points, as the game would show it again with each new target. To get it back, untick **Hide Blizzard's target frame** in the settings. The game forbids moving it in combat: a change then waits for the end of the fight, as at a `/reload` in combat. The focus frame stays.

### Blizzard's player, group and raid frames

Likewise, Blizzard's frame of your character, with your pet's, its group frames (in both their styles) and its raid cells go into a hidden frame while Instinct's show. Of the raid's, only the cells: the tools on the left edge of the screen stay (ready check, role check, markers, the raid's options). What the game attaches to your frame stays at the same place: your cast bar, if you lock it there in Edit Mode, and the shamans' totems. To get the frames back, untick **Instinct's character, group and raid frames** in the settings, at once, or at the end of the fight. Meanwhile, what Edit Mode sets for them doesn't show.

### Secret values

WoW Forever runs on the Midnight client. The game hides some values from addons ("secret values"): an addon may pass them on, but neither compare them nor compute with them.

- **Health and power** are always secret, even out of combat. They go as they are to the bars and their texts, which accept them: the bars work in combat too. To hide a full bar, the game itself turns its value into the bar's opacity, through a curve. Likewise for the low health border, and for the target's total under the mouse, which takes the value's place only while the target isn't full.
- **What the target casts** (its name, its icon, its times, whether it can be interrupted) is always secret, but for your own casts: it goes as it is to the texts and to the bar. The bar runs from the cast's start to its end, and its value is the time now, set at each image while something is cast: the addon computes nothing. The game itself chooses between the orange and the grey (`SetVertexColorFromBoolean`).
- **The target's target's health** is secret like the others: it goes as it is to its bar. The game has no event for it, so it is read again every 0.2 s while it shows; Blizzard's own frame reads it at each image.
- **The target's name** may be secret, when the game restricts who a unit is: it goes as it is to its text, which accepts it. Likewise for its target's name. Whether the target is you may be secret too: then its target shows.
- **Which raid target marker** a unit has is always secret. But addons may test whether it has one, and the game's image of the markers accepts the secret number to show the right one.
- **The time left of a spell's cooldown**, on the bar whose click casts it, may be secret: the game writes it itself into its text (a duration text binding, `C_DurationUtil`), from the cooldown it gives without the global one.
- **Mana for Innervate's border**: likewise, the game turns the mana into the border's opacity. Whether a spell is on cooldown is never secret. But the game only tells whether it is the global cooldown during the `SPELL_UPDATE_COOLDOWN` event: the border keeps what it said last, so a spell cast under 15% mana doesn't make it blink.
- **Combo points** can be secret too. Each segment is a small bar that the game fills itself from their number, without the addon reading it. The gold over each one is a bar from 4 to 5: full at 5 points only.
- **Battle Shout's buff on you** is secret in combat too: Blizzard's aura container reads it itself, by the spell IDs of its seven ranks on WoW Forever (6673, 5242, 6192, 11549, 11550, 11551, 25289), and shows its icon and its time left. The game sizes an aura container to its groups of icons, 1 px without any: this icon, like Barkskin's and Innervate's, fills a frame of its own, which keeps its size.
- **Barkskin's and Innervate's buffs on you** are secret in combat too: Blizzard's aura container reads them itself, by their spell ID, shows their icon and plays its blinking, which the addon only built, and writes their time left.
- **The group's and the raid's health and power**, the heals on their way, the shields and what absorbs the heals are always secret: they go as they are to their bars. Each of these three starts where another bar's fill ends, and what goes beyond the full health is cut off, without the addon computing anything. Whether a member is in range is secret too: the game itself turns it into the cell's opacity (`C_CurveUtil.EvaluateColorValueFromBoolean`), as it does for the outline of your target. Who you are casting a heal on isn't told either, but how much your own cast will heal each member is, as a secret: the green bar over the power is as wide as another bar, which any amount fills and which stays empty without one. The auras in the cells come from Blizzard's aura container, like the target's.
- **The enemies' health and names**, and those of who they target, go as they are to their bars, like the target's. The class of who they target may be secret too: the game turns it into a color, which the text accepts (`C_ClassColor`). The threat can be secret too: the game itself fills the yellow edge from the threat's level (0 to 3), without the addon reading it, and turns whether the enemy attacks you into the opacity of the red one. The exact threat isn't shown. The debuffs and buffs come from Blizzard's aura container, like the target's: the game sorts them itself (the `CROWD_CONTROL` and `PLAYER` filters), and doesn't tell the addon how many there are, so their line always keeps its room. Whether an enemy fights isn't secret: the addon can choose which bars show, in combat too, as they aren't secure. The bars only follow the game's events, without any timer, and only whether the enemies fight is read while the bars are hidden.
- **The poisons and curses** are secret in combat too: Blizzard's aura container finds them itself, by their dispel type, then shows the debuff's icon, its time left and its type's color. The addon never knows that there is one, so it can neither choose the spell for the click, nor play a sound, nor show the square only when it is needed. A member's name may be secret: it goes as it is to its text. So may a role: the last one known stays.
- **Who needs a heal** is as secret as the health: the game itself turns it into the opacity of the buttons' icons, through a curve for each threshold of health, as it does to hide a full bar. The addon doesn't know the result, so these buttons can't turn their clicks off at full health.
- **Your Rejuvenation and Regrowth on a member** are secret in combat too: Blizzard's aura container finds them itself, by the spell IDs of their ranks (11 and 9 on WoW Forever, the same as WoW Classic's), and shows Swiftmend's icon with their time left. The addon doesn't know the result, so the icon's place can't turn its clicks off without them; nor can the game do it for the addon, as it keeps the buttons in an aura's icon from working.
- **Your spell missing on a member**, for the buttons that light up then: the aura container shows a buff that is there, never that it isn't. So the button's icon is in full color all the time, and the buff, found by the spell IDs of the ranks in your spellbook, covers it with the grey one and its time left.
- **Whether Swiftmend is ready** isn't secret.
- **Who lacks your buffs**: Blizzard's aura container shows the buffs that are there, not those that aren't. So the addon reads the members' buffs itself, by the spells' names, the same for all their ranks, while the game lets it (`C_Secrets.ShouldAurasBeSecret`): out of combat, as the game says that their buffs changed (`UNIT_AURA`), and every 3 s for who comes closer or back to life.
- **The target's debuffs and buffs** are secret in combat: the addon can't read them. Blizzard's aura container, made for addons (`CustomAuraContainerTemplate`), reads them itself. The addon only builds each icon's parts (its border, the icon, the countdown's shade, the stacks, the time left) when the game creates it, and the game fills them. The time left's color comes from a curve that the game reads with the seconds left. Afterwards, the game forbids the addon to touch them while auras are secret, so the icons follow the height of the target's bar through the container's scale. The container places them itself, on a new line once the maximum size of a line is reached, and takes the size of its icons: this is what centers yours under the bar. The game tells yours from the others' too (the `PLAYER` and `!PLAYER` filters).
- **Clearcasting**: in combat, the game hides auras from addons. But spell costs stay visible, and Clearcasting makes the next spell free: the buff is up while Healing Touch costs nothing (Rejuvenation or Moonfire if Healing Touch isn't known). Costs change without an event of their own, so they are checked every 0.1 s. The time left starts from 15 s at the proc.
- **Eclipse**: likewise, cast times stay visible. A charge is up while Starfire is at least 0.1 s quicker than usual, compared with Wrath: haste (Nature's Grace gives 10% on WoW Forever) and what slows casts change both by the same percentage, so the ratio between them stays the same. The usual ratio is the one that stays the same for 16 s out of combat, longer than the charges last, so it follows talents and ranks. Being out of combat isn't enough: the Wrath that opens a fight gives its charges just before it. After a `/reload`, until such a quiet moment, it is the highest one seen. After a talent change that lowers it, the alert can show without a charge until the new one is measured, 16 s later. The number of charges and their time left are secret in combat: Blizzard's aura container reads the buff itself, by its spell ID (408255, per the Warcraft Wiki), and fills them in on the icon.

### Secure buttons in combat

Clicking a bar to cast a spell or use an item goes through a secure button over it: in combat, the game lets addons neither show, hide, move nor resize it. So the clicks are set up out of combat: they turn on as combat starts (the game still allows it then), and only turn off out of combat. Innervate's border isn't a secure button: it follows the mana and the cooldown in combat too. A spell learned in combat is cast from its bar at the end of the fight; after a `/reload` in combat, the clicks come at the end of the fight. So does a choice changed in the settings during a fight.

The group's cells and the buttons at their end are secure buttons too, set up out of combat (after a `/reload` in combat, at the end of the fight). In combat, the game itself shows and hides each member's cell as the group changes, and its pet's (their unit watch). The raid's cells are created as members join (`raid1` to `raid40`), and put in their group's column or line out of combat only. What a cell shows isn't secure: it follows in combat too. The cells follow the game's events, each one updating only what it changes; every 3 s, they also check what the game may tell late: who the member is, the health, the icons and the distance. The range of the buttons' spells (but the heals, dimmed with the cell) and of the missing buffs, which has no event, is checked every 0.3 s, for what shows only. The icons of the missing buffs are secure buttons too: they hide just before combat, while the game still allows it. The button that hides all the others works in combat, as the game itself runs what its click does (its `SecureHandlerClickTemplate`): it shows or hides one frame per cell, the parent of its buttons. The blue veils that take the mouse to drag the cells aren't secure: if Edit Mode closes in combat, they go at once, and the cells can be clicked.

Likewise, the target's menu and the click on its target go through secure buttons over them, set up out of combat (after a `/reload` in combat, at the end of the fight). In combat, the game itself shows each one while its unit exists, and hides it otherwise (its unit watch). The menu is the game's own (`togglemenu`, made for addons' unit frames); for a player of the enemy faction, it opens the menu of the other players, whose entries differ a little from those of Blizzard's target frame. The buttons aren't children of the target's bar, nor anchored to it: in combat, the game also forbids showing or hiding the parents of a secure button and [what it is anchored to](https://warcraft.wiki.gg/wiki/API_ScriptRegion_IsProtected), so the bar could neither show for a new target nor hide. They hang on an empty frame that keeps the bar's place and size. While you target yourself, nothing shows there, but a click still targets your target's target: yourself.

The buttons of the bars hang on them, so in combat the game refuses to move and size the bars too: `/inst unlock`, `/inst lock`, `/inst reset` and dragging only work out of combat, and a new size waits for the end of the fight. Likewise if Edit Mode opens or closes in combat: the bars turn blue or not at once, but catch the mouse, or let it through again, at the end of the fight.

### Saved data

`InstinctDB`, per character (`WTF\Account\<account>\<server>\<character>\SavedVariables\Instinct.lua`): the settings above, whether the cells' buttons are hidden, the place of your bars, the target's, the enemies', your group's cells and the raid's (once moved). A setting missing from it (from an older version) takes its default value.

---

## Development

```
WoW-Forever-Instinct/
├── README.md
├── CHANGELOG.md              ← changes of each version
├── CURSEFORGE.md             ← description of the addon's page on CurseForge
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
│   ├── Core.lua              ← helpers, saved variables, /inst commands, Blizzard's frames hidden
│   ├── Bars.lua              ← health, power, mana and target bars, combo points, hiding
│   ├── TargetAuras.lua       ← the target's debuffs and buffs
│   ├── TargetCast.lua        ← what the target casts
│   ├── Procs.lua             ← proc alerts on the bars: icon, color, pulse, sound
│   ├── Clearcasting.lua      ← Clearcasting alert (druids)
│   ├── Eclipse.lua           ← Eclipse alert, time for Starfire (druids)
│   ├── BarClicks.lua         ← a spell or an item with a click on the health and mana bars
│   ├── DruidSpells.lua       ← Barkskin's and Innervate's icons while they are up, Innervate's border (druids)
│   ├── GroupFrames.lua       ← the player's, the group's and the raid's cells, in place of Blizzard's frames
│   ├── PartyCures.lua        ← the buttons at the end of the cells, chosen in the options: cures, heals, other spells and items, and the one that hides them
│   ├── MissingBuffs.lua      ← beside the cells, who lacks the player's buffs (druids, mages, priests, paladins)
│   ├── Enemies.lua           ← the enemies in combat, a bar for each, with the threat
│   ├── BattleShout.lua       ← Battle Shout's icon while it is up (warriors)
│   └── Options.lua           ← settings panel
└── tests/                    ← tests outside the game (simulated WoW API)
    ├── wowmock.lua
    └── test_instinct.lua
```

The files share the addon table (`local ADDON_NAME, ns = ...`) and only create the globals WoW requires: the saved variables, the `/inst` command, the function of the minimap's addons menu (`Instinct_OnAddonCompartmentClick`, declared in `Instinct.toc`) and the named frames (`InstinctResourceBars`, `InstinctTargetAuras`, `InstinctTargetOwnAuras`, `InstinctTargetCast`, `InstinctClearcasting`, `InstinctEclipse`, `InstinctEclipseCharges`, `InstinctHealthClick`, `InstinctManaClick`, `InstinctInnervateReady`, `InstinctBarkskinActive`, `InstinctInnervateActive`, `InstinctBattleShout`, `InstinctTargetOfTarget`, `InstinctTargetMenu`, `InstinctEnemies`, `InstinctGroup`, `InstinctRaid`, `InstinctGroupAuras`, `InstinctSquaresToggle`, and for each member, from `player` and `party1` to `raid40`, `InstinctGroup_<unit>`, `InstinctSquare1_<unit>` to `InstinctSquare6_<unit>` (its buttons, those in use), `InstinctSwiftmend_<unit>` (your group only) and `InstinctBuff_<unit>`, and for its pet, from `pet` to `raidpet40`, `InstinctGroup_<unit>`).

**A feature for another class**: a file of its own, like `Clearcasting.lua`, added to `Instinct.toc` and started in `Core.lua` for that class only (`ns.isDruid` for the druid's, `ns.isWarrior` for the warrior's, like `BattleShout.lua`). A buff to cast on the members of the group only needs its line in `MissingBuffs.lua`. A feature may add its information on the bars through `ns.bars` (see the end of `Bars.lua`).

**Translations**: every displayed string is in `Locales/enUS.lua`. A translation is a file that only applies on its client language (`GetLocale()`) and replaces the strings it defines; missing strings stay in English. Add the file to `Instinct.toc` after `enUS.lua`. The output of `/inst diag` stays in English.

**Tests**: they load the addon with Lua 5.1, the version used by WoW, in the order of the `.toc`, with a simulated WoW API that enforces the client's rules: a secret value can't be compared, computed with, concatenated or printed, and what the game forbids addons in combat, on the secure buttons and all they hang on, isn't done and is recorded as blocked. They replay the main scenarios: login and Blizzard's display, saved settings, forms and the mana bar, low health border, the bars' opacity, target (wider bar, level by difficulty and name, its target and its click, its menu on a right click (secure buttons the game shows, in combat too), reactions, dead, tapped, portrait, dragon of elites and rares, raid target markers, total under the mouse), the target's auras (Blizzard's aura container: groups, their places in the grid, down or up with the target's target on the other side, icons' parts, time left under them and its colors, size, new target, only yours), what the target casts (a cast and a channel, delayed, stopped, not interruptible, a target already casting, its place and size, option), combo points (gold at 5), secret values, the player not loaded yet (a loading screen), hiding at rest (delay, combat, rage, Edit Mode, option), settings panel (each setting applied at once, the druid's only for druids, the warrior's for warriors; Blizzard's target frame hidden and back, in combat, at login in combat; the Defaults button, which resets the places too), the minimap's addons menu, moving the bars (Edit Mode, commands, dragging, the target's bar on its own and its place without a target, in combat), commands, `/inst diag`, Clearcasting (proc, sound, test, probe spell, unreadable costs), Eclipse (charges, Nature's Grace, the violet mana bar in cat and bear forms, both procs side by side, slowed casts, usual ratio, a fight opened with Wrath, a `/reload` with charges up, unreadable cast times, the charges' number by the aura container, its buff in `/inst diag`), the clicks on the bars (secure buttons, press or release, the icon under the mouse, grey with its time left on cooldown, on and off with the bars, spells learned, in combat, login in combat, the choices listed, another spell, on oneself or on the target, an item, its cooldown and none left, nothing, a new rank, the other classes, 1.0.0's setting), Barkskin and Innervate (their icon blinking with its time left while the buff is up (Blizzard's aura container), hidden at rest with its bar, Innervate's border by mana and cooldown), Battle Shout (Blizzard's aura container, its ranks, size, hidden at rest, option, `/inst diag`), the group's cells (secure buttons and their clicks, what each one shows and the event that changes it, the levels below the highest one, the player resting, the member under the mouse, alone, the group changing in combat, a ready check, options, moved on their own and their place without a group, login in combat, `/inst diag`; Blizzard's frames hidden and back, its cast bar and totems left), the cells' buttons (what each click uses, chosen in the options, a spell or an item, by class, as many as set up, the right click's icon in the corner, what lights them up (a threshold of health, a type of debuff, the player's spell missing), in the cells and in the options, in a bigger raid, in combat), the poisons and curses (the spell of each click, Blizzard's aura container by dispel type, range, spells learned, option, `/inst diag`), the heals and Healing Touch (the spell of each click, the icon by the missing health, spells learned, options, `/inst diag`), Swiftmend (Blizzard's aura container by the ranks it needs, its click, its cooldown, its place in the cell, the talent, option, `/inst diag`), the button that hides the others (in a raid and in combat too, kept at login, with some of them off in the options), who lacks the player's buffs (their click, yours without a group, the whole group's version, dead or too far, hidden in combat and in battlegrounds, option, spell learned, `/inst diag`; who has no mana, a priest's two buffs, a paladin's only blessing, the classes without any), the raid's other groups (their columns or lines and their numbers, one's own left out, a full raid, members who leave, join or change group, in combat too, size, option, moved on their own, their missing buffs), the pets (under their owners, in the group and in the raid, their room, called, replaced and dismissed in combat, their happiness), how often the cells are checked, the enemies in combat (which ones show and in which order, from two, what each bar shows, who each one targets, their debuffs and buffs (Blizzard's aura container: groups, places, clicks through, created for the bars seen only, option), the nameplates off screen turned on once, option, moved on their own), the threat on the target's bar and on theirs, other classes, French client. They also check that the French translation has the same strings and placeholders as English, that the icon declared in the `.toc` is a 64 × 64, 32-bit TGA, and that Liberation Sans Bold is a TrueType file of the addon, with its license.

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

- [ ] The cells: yours alone, always, then one per member in a group, in and out of combat, also when someone joins or leaves during a fight. Blizzard's player, group and raid frames never show, nor its pet frame; your cast bar still does. The raid's tools on the left edge of the screen still show and aren't covered.
- [ ] What the cells show: health and power that follow, heals on their way, shields, class colors, names, leader, tank and healer, PvP icon, dead, ghost, offline, out of range, your target's outline, the one of who is attacked. Readable at the default size.
- [ ] Your heal being cast, in place of the member's power: on the right member only, yourself too, with a click on a button of its cell or from your action bar, in a group and in a raid. It fills until the end of the cast, later when you are hit, and goes at once when you stop. It doesn't show when you cast something else while your Rejuvenation is on the member.
- [ ] The icon of each member's class left of its health, in a group and, smaller, in a raid; the right one after someone joins or leaves during a fight.
- [ ] A ready check, a summon and a resurrection show in the middle of the cells, then go.
- [ ] A left click targets, a right click opens the game's menu, in and out of combat, without an "action blocked" message.
- [ ] The levels under the classes' icons, in a group and, smaller, in a raid, yours included, also just after gaining one; none at the highest level, the icon then in the middle.
- [ ] Your cell: the resting icon, animated, in an inn or a city, gone out of it.
- [ ] A hunter's own pet: its happiness left of its name, which changes when you feed it.
- [ ] The pets under their owners, with their name and their health, in a group and in a raid; one called, dismissed or replaced during a fight, without an "action blocked" message.
- [ ] The debuffs and your own buffs in the cells; under the mouse, the tooltip and all the debuffs and buffs beside the cell.
- [ ] In combat, your group's names above their cells, readable, clear of the cell above, of your raid group's number and of the − button; the debuffs and buffs bigger, your heals before Thorns, not under Swiftmend's icon. All back at rest at the end of the fight, without an "action blocked" message.
- [ ] The group's cells moved on their own with `/inst unlock` and in Edit Mode, also without a group; still there after a `/reload`.
- [ ] "Instinct's character, group and raid frames" unticked: Blizzard's frames come back, up to date, alone, in a group and in a raid; ticked again, they go.
- [ ] In a raid: your group on the left under its number, you first; in a raid of 10, the other group just above it, both numbers readable, nothing over the +/- button; in a bigger one, the other groups right of it, each in its column under its number, or on its line (setting). Someone who joins, leaves or changes group, in and out of combat, without an "action blocked" message. In a battleground too.
- [ ] Mark of the Wild's icon in the corner of the other groups' cells: big enough to click, and it casts on the right member.
- [ ] The raid's other groups moved on their own, also out of a raid; still there after a `/reload`.
- [ ] The buttons in the settings, with a class that has none by default: only the first one's two lists show; a choice there shows the next one's at once, and the button in the cells; "Nothing" on both clicks takes it away. The lists show the spells' and the items' names and icons, in grey the cures and heals not known. Each click uses its choice on the right member, a bandage too, in and out of combat, without an "action blocked" message. Wild Growth, new in WoW Forever, has its name in the druid's list.
- [ ] What lights a button up, in the settings: a third list shows under the two clicks once one is chosen. Health under 50%: the icon lights up right at this threshold, in combat too. My spell missing, with Rejuvenation: in full color, then grey with the time left once cast, at a lower rank too, and in full color again when it ends; another druid's doesn't count.
- [ ] What a priest, a paladin, a shaman or a mage cures and heals: the button blinks for the right types of debuffs (magic in blue, disease in brown), and the heal lights up for who lacks health.
- [ ] A poison on a member: the button blinks green, with its icon and its time left, in and out of combat; a left click cures it. A curse: purple, a right click removes it. On yourself too.
- [ ] Rejuvenation's icon on the second button: while a member lacks health, gone at full health, in and out of combat, on yourself too. A left click casts Rejuvenation, a right click Regrowth, at your highest rank, without an "action blocked" message.
- [ ] Healing Touch's button: a left click casts it on the right member, in the other group of a raid of 10 too; with a third group, only your own group keeps it.
- [ ] The right click's icon in the corner of the buttons: readable in your group and in the raid, grey and faint with the big one, in full color with it, and still there over a debuff's icon, under its time left.
- [ ] Swiftmend's icon in the cells, with this talent: it shows with your Rejuvenation or your Regrowth on a member, at any rank, with its time left, in and out of combat, on yourself too; not with another druid's, and nothing shows without them. A left click casts it on the right member, without an "action blocked" message; then no icon for the 15 seconds of the cooldown. A right click there opens the game's menu, and the member's tooltip and auras still show under the mouse.
- [ ] The cells with all their buttons: nothing overlaps, in a group and in a raid. With nothing to do, their grey icons tell one from the other, and don't look like something to cure or heal.
- [ ] The − above the right end of your cell: a click hides them all and makes a + of it, in a group and in a raid, another one shows them, in and out of combat, without an "action blocked" message; the spells still cast afterwards. Still hidden after a `/reload`.
- [ ] With a mage, a priest or a paladin: the icon of each member without the buff, and its click, as for Mark of the Wild. For a mage, none beside the warriors and the rogues; for a priest, Divine Spirit's once Fortitude is cast; for a paladin, it goes with any of your blessings, and not with another paladin's.
- [ ] Mark of the Wild's icon right of each member without it, out of combat: a left click casts it, at your highest rank, and the icon goes. Also with Gift of the Wild, on a low-level member, and on yourself without a group. Once cast, it isn't among the buffs in the cell, at any rank. The icons go as a fight starts and come back at its end, without an "action blocked" message.
- [ ] From cat or bear form, a click casts the spell (the game leaves the form itself) or is refused.
- [ ] The button of a member out of its spell's range is dimmed, also when far away or in another zone.
- [ ] The clicks on the bars: the settings list your spells and the usable items of your bags, with their icons; each choice works on yourself, in and out of combat (a potion, a bandage, a heal at its highest rank), and an attack spell on your target. Without an "action blocked" message.
- [ ] An item's icon under the mouse: grey with its time left on cooldown, grey without any left.
- [ ] Barkskin's and Innervate's icons still blink while their buff is up.
- [ ] Eclipse: the alert shows from the first Wrath of a fight opened from range, and for the whole fight; never after a critical strike alone (Nature's Grace).
- [ ] What the target casts, under its bar and your debuffs: the icon, the name, a bar that fills with the time, or empties for a channel; gone as soon as the spell goes off, is interrupted or its caster dies; grey if it can't be interrupted. In a battleground too, without a Lua error.
- [ ] The enemies' bars: during your fights, from two enemies, those that fight, only them, in a group too; each one goes as its enemy dies, without a hole. Their health and names follow, the white outline is around your target.
- [ ] Who each enemy targets, right of its bar: you, a member of your group, a pet; it follows as the enemy turns to someone else, in the color of the class, in a dungeon too, without a Lua error. Long names are cut short, and nothing covers them.
- [ ] The enemies' debuffs and buffs, under each bar: a root or a stun first, yours or someone else's, then your own debuffs, then the enemy's buffs, with their time left and their stacks, readable; a click on an icon goes through it. No Lua error as enemies join in the middle of a fight. The setting unticked, the bars close up.
- [ ] Blizzard's "Show Offscreen Nameplates" turned on at the first login, with a message; an enemy behind you keeps its bar. Turned off, it stays off after a `/reload`.
- [ ] The threat on the target's bar and on the enemies': red while one attacks you, yellow just before it turns to you, in a group. On the target's bar, it doesn't get in the way of the percentage nor of the combo points.
- [ ] The enemies' bars moved on their own, with `/inst unlock` and in Edit Mode; still there after a `/reload`. "Bars of the enemies in combat" unticked, they go at once.
- [ ] The target's debuffs and buffs going up, or down (setting): the first line beside the bar; the target's target on the other side, not over the time left, and a click on it targets it.
- [ ] The target's target's portrait and health bar: readable, its health follows in combat, its color tells its reaction. In a battleground too, without a Lua error.
- [ ] Your own debuffs and buffs on the target: under its bar, centered, on an enemy and on a friend, in and out of combat; none of them in the grid, where only the others' show, in a group too.
- [ ] The target's bar at its default place: with 3 lines of debuffs and 2 of buffs, the highest one touches the top of the screen, not cut off.
- [ ] The target's debuffs and buffs in a grid: 7 in a line, the buffs on their own lines after the debuffs, the time left readable under each icon between two lines.

---

## License

[MIT](LICENSE). The Liberation Sans font in `Instinct/Fonts` is under the [SIL Open Font License 1.1](Instinct/Fonts/LiberationSans-LICENSE.txt).
