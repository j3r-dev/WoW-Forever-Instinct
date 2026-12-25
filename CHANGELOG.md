# Changelog

Changes of each version of Instinct, newest first. Each section is also the changelog of the version on GitHub.

## 1.0.0

First published version.

### Bars in place of Blizzard's personal resource display

- **Health and power bars** under your character: flat bars with a thin black border, the percentage on the left and the value on the right, in Liberation Sans Bold with a thin shadow.
- The power bar follows your form: mana, energy (dark gold) or rage. In cat and bear forms, a **mana bar** shows below (druids).
- Above them, set apart: the **target's health**, colored by its reaction (red, gold or green, grey when it is dead or tapped by someone else), with its **portrait** on the left.
- In cat form, your **combo points** on the target: red segments along the bottom of its bar, only those it has.
- Out of combat for 30 seconds, each bar **hides while at rest**: full, or empty for rage.
- **Settings** in Options > AddOns > Instinct: width, height, text size, percentage and value, hiding and its delay.
- **Move the bars** in Blizzard's Edit Mode, or with `/inst unlock`. Blizzard's own display is turned off, in its option and in Edit Mode.

### Druids

- **Clearcasting** (Omen of Clarity): the power bar turns light blue and an icon left of the bars shows the time left. Each new proc makes the icon pulse and plays a sound.
- **Barkskin and Innervate** buttons right of the bars cast the spell on yourself with a click. Innervate stays pale while your mana is at 15% or more.

### Commands

`/inst diag` checks what the game gives the addon and shows its version, for all classes.
