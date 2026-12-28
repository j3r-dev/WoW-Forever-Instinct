# Changelog

Changes of each version of Instinct, newest first. Each section is also the changelog of the version on GitHub.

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
