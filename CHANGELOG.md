# Changelog

Changes of each version of Instinct, newest first. Each section is also the changelog of the version on GitHub.

## 1.1.0

- **You, the group and the raid in Instinct's own cells**, in place of Blizzard's frames, for every class. On the left of the screen, a cell for you, always shown, then one per member of your group: the icon of the class, with the level under it for who isn't at the highest one, health in the color of the class with its percentage, heals on their way, shields, power, a green bar in its place while you cast a heal on the member, name, a resting icon for you, tank, healer and leader, PvP, dead, ghost or offline, its pet under it (with the happiness of your own, for hunters), debuffs and your own buffs (bigger in combat, when your group's names go above their cells), ready check, summon and resurrection, your target and who is attacked outlined, dimmed out of range. A left click targets, a right click opens the game's menu; under the mouse, all the member's debuffs and buffs show beside its cell. In a raid, your group has its number above it; the other group of a raid of 10 shows just above, and those of a bigger raid right of it, one column per group under its number, or one line per group (a setting). Your group and the raid's others move each on their own in Edit Mode or with `/inst unlock`, and the settings have their sizes. A setting brings Blizzard's frames back, the one of your character too.
- Druids: **cure your poisons and curses, and your group's, with a click**, in the raid too. At the end of each cell, a square blinks for a poison (green) or a curse (purple), with its icon and its time left: a left click on it casts Abolish Poison or Cure Poison, as you choose in the settings, and a right click Remove Curse. It is dimmed out of the spells' range. A setting turns the squares off.
- Druids: **heal your group with a click**, in the raid too. A second square at the end of each cell shows Rejuvenation's icon in full color while the member's health isn't full, grey otherwise: a left click on it casts Rejuvenation, a right click Regrowth, at your highest rank. A setting turns it off.
- Druids: **Healing Touch with a click** on a member of your group, or of the other one in a raid of 10, instant with Nature's Swiftness. A third square at the end of their cells shows Healing Touch's icon in full color while the member's health isn't full: a left click on it casts Healing Touch, a right click Nature's Swiftness, if you have this talent, then Healing Touch. A small icon in its corner tells that Nature's Swiftness is ready. A setting turns the square off.
- Druids: **Swiftmend with a click** on a member of your group, with this talent. In the cell itself, left of the percentage, its icon shows only while your Rejuvenation or your Regrowth is on the member, with its time left, and the spell is off cooldown: a left click on it casts it. A setting turns it off.
- Druids: **hide all these squares with one click**, or show them again, in combat too: a small − just above your cell, a + while they are hidden.
- Druids: **see who lacks Mark of the Wild**. Out of combat, its icon shows right of the cell of each member of your group without it (nor Gift of the Wild), you included, in the corner of the cells of the raid's other groups: a left click casts it. In combat, the game hides the group's buffs from addons, so the icons hide. The buff itself doesn't show in the cells, which leaves its room to your heals. A setting turns this off.
- **The enemies in combat**, a bar for each, right of your character during your fights, from two of them: its health, its name, its raid target marker, a white outline around your target, and right of it, the name of who it targets, in the color of the class (a setting turns the names off). Under it, as on Blizzard's nameplates, the crowd controls on it, your own debuffs, then its buffs, with their time left (a setting turns them off). Only the enemies whose nameplate shows are there, as the game tells addons about no other: Instinct turns on Blizzard's option that keeps the nameplates of the enemies off screen, once per character. The bars can't be clicked, as the game refuses to target them for an addon. The bars move on their own in Edit Mode or with `/inst unlock`. A setting turns them off.
- **The threat**, on the left edge of the target's bar and of these enemies': yellow when the enemy is about to turn to you, red while it attacks you.
- **Choose the spell or the item** that a left click on your health bar and on your mana bar uses, in the settings: any spell you know, or any usable item you wear or have in your bags. On yourself, or on your target for a spell that harms. For druids, it is still Barkskin and Innervate by default; the other classes can now use these clicks too, on their health and power bars. "Nothing" lets the clicks through the bar: it replaces the setting that turned the clicks off, and if you had turned them off, they stay off.
- **What the target casts** shows under its bar and your own debuffs: the spell's icon, its name, and a bar that fills until it goes off, or empties for a channel, grey when it can't be interrupted. A setting turns it off.
- **Your own debuffs and buffs on the target** show just under its bar, centered, apart from the others'.
- The **others' debuffs and buffs show in a grid** right of the target's bar, 7 in a line, instead of a single row: up to 21 debuffs on 3 lines, then up to 14 buffs on 2 lines (it was 8 of each). The lines go **up** from the bar, and the target's target shows under it; a setting makes them go down, with the target's target above the bar.
- The **target's target** has a **health bar**, with its name inside, and a bigger portrait, 1.5 times as high as the target's bar.
- The **target's bar** is now in the upper part of the screen by default, centered, instead of just above your bars: the highest line of its debuffs and buffs touches the top of the screen. If you already used Instinct, it goes there too, once, even if you had moved it: move it again as you like.
- New default settings: the bars are 20 px high (it was 18), their text is of size 14 (13), the target's bar is 150% of your bars' width (130%), up to **200%** in the settings (150%), all the bars have an opacity of 90% (100%), and those at rest hide after 20 seconds out of combat (30). If you already used Instinct, your settings don't change: the **Defaults** button applies the new ones.
- The **Defaults** button of the settings also puts your bars back in their default places.
- Druids: the **Eclipse** alert no longer misses charges during a whole fight after opening it with Wrath, after a `/reload` with charges up, or while something slows your casts. It no longer shows without a charge after a critical strike with Nature's Grace.
- No more Lua error, nor false alert, while the game hasn't loaded your character yet (around a loading screen).

Restart the game after updating: it only sees the addon's new files when it starts.

## 1.0.0

First published version.

### Bars in place of Blizzard's personal resource display

- **Health and power bars** under your character: flat bars with a thin black border, the percentage on the left and the value on the right, in Liberation Sans Bold with a thin shadow. Under 30% health (a setting), a **red border** lines the health bar.
- The power bar follows your form: mana, energy (dark gold) or rage. In cat and bear forms, a **mana bar** takes its place, under the health bar, and the energy or rage shows below it (druids).
- Above them by default, set apart: the **target's health**, on a wider bar centered over them, colored by its reaction (red, gold or green, grey when it is dead or tapped by someone else). Just above it on the left, its **level** in bigger type, colored by difficulty as on Blizzard's target frame, then its **name**; on the right, its **target**'s portrait and name, which a click targets. On its left, its **portrait**: for an **elite**, a boss or a **rare**, round, framed by the dragon of Blizzard's target frame, over it (gold, gold and winged for a boss, or silver and winged). The **raid target markers** (skull, cross...) show left of its portrait and right of its target's name. Hover the bar to see its health out of its total (1500/3000) while it isn't full. A **right click** on the target opens the game's menu for it, as on Blizzard's target frame.
- Right of the target's bar, its **debuffs and buffs**: debuffs first, yours before the others' (or yours only, in the settings), then buffs, 8 of each at most, with the stacks, and the time left under each icon, yellow in its last 10 seconds, red in its last 5. A debuff's border shows its dispel type. Hover an icon for its tooltip.
- In cat form, your **combo points** on the target: red segments along the bottom of its bar, only those it has, all gold at 5.
- Out of combat for 30 seconds, each bar **hides while at rest**: full, or empty for rage.
- **Settings** in Options > AddOns > Instinct, with `/inst` or from the minimap's addons menu: width, height, text size, percentage and value, low health threshold, the **opacity of each bar**, hiding and its delay, the target's bar width, only your debuffs on the target, its target, hiding Blizzard's target frame (hidden by default); for druids, the sound of the procs, the Clearcasting and Eclipse alerts, the clicks on the bars and Innervate's border threshold; for warriors, Battle Shout's icon.
- **Move the bars** in Blizzard's Edit Mode, or with `/inst unlock`, by dragging them: yours together, the target's on its own (its place shows without a target). Blizzard's own display is turned off, in its option and in Edit Mode.

### Druids

- **Clearcasting** (Omen of Clarity): the power bar turns light blue and an icon left of the bars shows the time left. Each new proc makes the icon pulse and plays a sound.
- **Eclipse** (Balance talent of WoW Forever): while a Wrath's charges are up, time for Starfire: the mana turns violet (the mana bar in cat and bear forms, never energy nor rage) and Starfire's icon shows left of the bars, with the number of charges and their time left, and its own sound. With Clearcasting too, both icons show side by side.
- **Barkskin and Innervate**: a left click on the **health bar** casts Barkskin on yourself, one on the **mana bar** Innervate. Under the mouse, the bar lights up and shows the spell's icon in its middle: grey with the time left while the spell is on cooldown. While Innervate is ready and your mana is under 15% (a setting), a **golden border** lines the mana bar. While Barkskin or Innervate is up on you, its icon **blinks** in the middle of its bar, with the buff's time left on its left, and hides with its bar at rest.

### Warriors

- **Battle Shout**: while it is up on you, its icon shows left of the bars, with its time left, and hides with the health bar at rest. A setting turns it off.

### Commands

`/inst diag` checks what the game gives the addon and shows its version, for all classes.
