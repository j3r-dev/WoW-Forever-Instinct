Instinct puts what you need in a fight in flat, readable bars: your health and power under your character, your target at the top of the screen, the enemies you are fighting, your group and your raid.

Most of it works for **every class**. **Druids** start with click-healing and click-curing set up, and get proc alerts, **druids, mages, priests and paladins** see who lacks their buff, and **warriors** have a Battle Shout timer. The addon is made for **World of Warcraft: Forever** only.

*Instinct s'affiche en français sur un client français.*

## For every class

- **Your health and power**, under your character. A red border warns you when your health is low, and the bars hide out of combat once they are full.
- **Your target**: health, name, level colored by difficulty, elite and rare dragon, raid marker, combo points. Its debuffs and buffs show in a grid, with yours apart from everyone else's. A cast bar shows the spell it is casting, in grey when it can't be interrupted. You also see its own target, and a click selects it.
- **The enemies in combat**: from two enemies, one bar for each, with its health, name, raid marker and who it is targeting. Under it, the crowd controls on it, your own debuffs and its buffs, with their time left.
- **Threat**, on the bars of your target and of these enemies: yellow when one is about to turn to you, red while it attacks you.
- **You, your group and your raid** in compact cells: class, level, health, incoming heals, the heal you are casting, shields, power, role, debuffs, your own buffs, pets, range, ready checks, summons. Left click to target, right click for the game's menu.
- **Your own buttons on each member**: up to six at the end of each cell, with a spell or an item on the left click and another one on the right click, whose icon shows in the corner. Cures blink when there is something to cure, heals light up when someone needs one, or choose what lights each button up: a health threshold, a type of debuff, your spell missing. One small button hides them all, or shows them again, even in combat.
- **A spell or an item on your bars**: choose what a left click on your health bar and on your power bar uses, such as a potion, a bandage or a defensive spell.

## For druids, mages, priests and paladins

- **Who lacks your buff**: out of combat, its icon shows next to each member of your group and your raid without it. Click it to cast.
- Mark of the Wild for druids, Arcane Intellect for mages, Fortitude then Divine Spirit for priests, and a blessing for paladins: Kings, Wisdom or Might.

## For druids

- **Cure poisons and curses with a click**: a button at the end of each member's cell blinks green for a poison and purple for a curse. Left click cures the poison, right click removes the curse.
- **Heal with a click**: Rejuvenation or Regrowth on one button, Healing Touch on another.
- **Swiftmend with a click**, with the talent: its icon shows inside the cell while your Rejuvenation or Regrowth is on the member.
- **Clearcasting and Eclipse alerts**, with an icon, a color on your bars and a sound.
- **Your mana** stays visible in cat and bear forms.
- **Barkskin and Innervate** on a click on your bars, with a golden border when your mana is low and Innervate is ready.

## For warriors

- **Battle Shout**: its icon and its time left show next to your bars while it is up.

## Getting started

- `/inst` opens the settings: sizes, opacity, hiding, and an on/off switch for most features.
- To move things, use Blizzard's Edit Mode or `/inst unlock`, then drag the blue blocks. `/inst reset` puts everything back in place.
- Instinct replaces Blizzard's personal resource display, target frame, and player, group and raid frames. Two checkboxes in the settings bring back the target frame, and the player, group and raid frames.

Settings are saved per character.

## Good to know

- **Nothing is cast for you.** Every spell needs your click.
- The game only tells addons about enemies whose nameplate shows, so turn on enemy nameplates (V by default). At first login, Instinct also turns on Blizzard's "Show Offscreen Nameplates" option, to keep the enemies behind you on the list.
- The enemies' bars can't be clicked: the game doesn't let addons target enemies that way.
- The game hides health values from addons, so the healing buttons stay clickable at full health.
- If you remove Instinct, turn Blizzard's Personal Resource Display back on in Options > Combat and in Edit Mode.

## Help and source code

Something wrong? Type `/inst diag`, then open an issue with what it prints on [GitHub](https://github.com/j3r-dev/WoW-Forever-Instinct/issues). The code is [open source](https://github.com/j3r-dev/WoW-Forever-Instinct), under the MIT license.
