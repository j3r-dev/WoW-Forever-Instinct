<p align="center"><img src="media/logo.png" alt="Instinct logo" width="160"></p>

# Instinct — combat help for WoW Forever

An addon for **World of Warcraft: Forever** that helps in combat, with features by class (druids and warriors for now):

- **health and power bars** under your character, in place of Blizzard's personal resource display, with a **mana bar** in cat and bear forms;
- the **target's health** above them (or wherever you move it), on a wider bar, colored by its reaction, with its **level** (colored by difficulty) and **name**, its **target**, its portrait (in Blizzard's dragon for an **elite**, a boss or a **rare**), its **debuffs and buffs**, and your **combo points**;
- bars that **hide at rest** out of combat;
- for druids, **Clearcasting** (Omen of Clarity) and **Eclipse** alerts, and **Barkskin** and **Innervate** cast on yourself with a click on the health and mana bars;
- for warriors, **Battle Shout**'s icon while it is up.

Current version: **1.0.0**. Available in English and French (used automatically on a French client). The settings are saved per character.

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
+------+ 12 Wolf                                        » [o] Tank       level by difficulty, then name; its target
|      | +--------------------------------------------+ +--++--+  +--+
| face | | 25%               target               300 | |De||De|  |Bu|  its debuffs, then buffs
|      | | ======= =======                            | +--++--+  +--+  combo points (cat form), gold at 5
+------+ +--------------------------------------------+

     +----+   +----------------------------------+
     |    |   | 80%          health          800 |  click: Barkskin (red border: health < 30%)
     | CC |   +----------------------------------+
     |    |   | 60%           mana           600 |  click: Innervate (gold border: ready, mana < 15%)
     +----+   +----------------------------------+
              |              energy          100 |  energy, or rage in bear form
              +----------------------------------+
```

### Health and power

Two flat bars with a thin black border, which glide to their new value. The percentage is on the left, the value on the right, in Liberation Sans Bold (size 13 by default), with a thin shadow to stay readable on light colors. Under 30% health (a setting), a red border lines the health bar, outside its black border.

The power bar follows your form: mana (blue), energy (dark gold, darker than Blizzard's yellow) or rage. Like Blizzard's display, only mana shows a percentage. In cat and bear forms (druids), a mana bar takes the power bar's place, under the health bar, and the energy or rage shows below it.

### The target

Above the bars by default, set apart, a bar shows the target's health while you have one: wider than the others (130% of their width, a setting), centered over them, and 6 px higher, to tell it apart at a glance. It can be moved elsewhere, on its own (see [Settings](#settings)). Just above it on the left, next to the portrait, in line with its percentage: the target's level, in bigger type, then its name, cut short in line with its value. The level takes the color Blizzard's target frame gives it, by how hard the target is for you: grey (trivial), green (easy), yellow (fair), orange (difficult), red (impossible), gold for a target you can't attack, and "??" when it is too high to tell. Its color tells its reaction: red (hostile), gold (neutral), green (friendly), grey when it is dead or tapped by another player (no loot, no experience). Its portrait, twice as high as the bar, tells what you are targeting. For an elite, a boss or a rare, it becomes round, framed by the dragon of Blizzard's target frame, drawn over it and placed as Blizzard places it on WoW Forever: gold for an elite, gold and winged for a boss (a dungeon's too), silver and winged for a rare (elite or not). Left of the portrait, clear of the dragon: its **raid target marker** (skull, cross...), when it has one. Right of the bar, on the line of its name: the **target's target**, an arrow, its square portrait and its name, in the level's bigger type, while the target has one (not while you target yourself), to see who it attacks; its own raid target marker follows its name; a left click on it targets it, its portrait lights up under the mouse; the settings can turn it off. Hover the bar while the target isn't full: its value gives way to its health out of its total (1500/3000). A **right click** on the target (its bar, portrait, level or name) opens the game's menu for it, as on Blizzard's target frame. The other clicks still reach the world, except while the bars are unlocked, to move them. This bar doesn't hide out of combat.

Right of it, in a row of icons as high as the bar: the target's debuffs first, yours before the others' (or yours only, in the settings), then its buffs, 8 of each at most. Each icon shows the stacks, and the time left under it in small type ("57 m", "8 s"): white, yellow in its last 10 seconds, red in its last 5. A debuff's border takes the color the game gives its dispel type (magic, curse, disease, poison, bleed), as on Blizzard's target frame. Hover an icon for its tooltip.

### Combo points

In cat form, your combo points on the target show along the bottom of its bar: bright red segments outlined in black, only those it has. At 5, they all turn gold: time for a finishing move. Without combo points, nothing is drawn.

### Hiding at rest

Out of combat for 30 seconds, each bar hides while it is at rest: health, mana and energy full, rage empty. A bar comes back as soon as it moves (damage, a spell cast), and all of them come back in combat, while Clearcasting or Eclipse is up and while they are unlocked (Edit Mode or `/inst unlock`). The delay can be changed, and the hiding turned off, in the settings.

Each bar hides on its own: the game doesn't let addons compare these values, even out of combat (see [Secret values](#secret-values)), so it can't hide them all together. Barkskin's and Innervate's icons, while their buff is up, hide with their bar.

### Opacity

Each bar has its own opacity in the settings, from 10 to 100% (opaque, the default): health, mana, energy or rage, and the target's bar. The mana's applies in every form, in caster form as in cat and bear forms. It covers the whole bar, texts included, and for the target's its portrait, level, name, auras and target. What warns you stays bright: the low health border, Innervate's border and the icons on or next to your bars. While the bars are unlocked, they are all opaque.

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

### Barkskin and Innervate (druids)

A left click on a bar casts a spell on yourself (the game leaves cat or bear form itself if the spell needs it). Under the mouse, the bar lights up and the spell's icon shows in its middle, to tell what a click casts. While the spell is on cooldown, the icon is grey and its time left shows right of it ("45 s", "5 m"), the global cooldown left out:

- on the **health bar**, Barkskin;
- on the **mana bar**, Innervate: the power bar in caster form, the mana bar in cat and bear forms, always the row under the health bar.

Like the action bars, they cast on the press or on the release, as the game's "Cast on key down" option says. A bar casts its spell once you have learned it from the druid trainer (Innervate at level 40, Barkskin at level 44).

While Innervate is ready (its cooldown is over) and your mana is under 15% (a setting), a **golden border** lines the mana bar: one click there casts it.

While Barkskin or Innervate is up on you, its icon stays in the middle of its bar, **blinking**, with the buff's **time left** on its left, until it ends (under the mouse, the icon with the cooldown takes its place, its time left on the right). At rest, it hides with its bar.

The settings can turn these clicks off: the bars then let the clicks through, and the golden border and the blinking icons still show.

These clicks are off while the bars are hidden at rest, so that nothing invisible catches your clicks under your character, and while they are unlocked to be moved. Right clicks go through the bars, to the camera and the world.

### Battle Shout (warriors)

While **Battle Shout** is up on you, yours or another warrior's, its icon shows left of the bars, where the druid's Clearcasting is, as high as them, with its time left. Hover it for its tooltip. At rest, it hides with the health bar. Every rank counts, the seventh too (learned from a book). The settings can turn it off.

---

## Commands

`/instinct` works too, instead of `/inst`.

| Command | Effect |
|---|---|
| `/inst` | Opens the settings (out of combat) |
| `/inst help` | Lists the commands |
| `/inst unlock` | Lets you drag your bars and the target's, each on its own, with the left button (out of combat) |
| `/inst lock` | Locks the bars in place (out of combat) |
| `/inst reset` | Puts your bars and the target's back in their default place (out of combat) |
| `/inst test` | Shows fake Clearcasting and Eclipse procs for 15 s (druids) |
| `/inst sound` | Turns the sound of the procs on or off (druids), like its setting |
| `/inst diag` | Diagnostics: the addon's version, what the game hides from it, the target's classification and its dragon, why the bars stay shown; for druids, Omen of Clarity, Starfire's and Wrath's cast times for Eclipse and its buff (out of combat), Barkskin and Innervate, whether a click casts on the press or the release, whether the clicks on the health and mana bars are on, and Innervate's border with its cooldown; for warriors, Battle Shout's highest rank known, its buff (out of combat) and whether its icon is on. Then logs the procs and the cast times in the chat, until `/inst diag` again |

When something doesn't work, paste the output of `/inst diag` in an issue: it isn't translated, so that the developer can read it.

---

## Settings

In **Options > AddOns > Instinct**, with `/inst`, or from the minimap's addons menu (its button lists the addons: click Instinct), out of combat:

| Setting | Default | |
|---|---|---|
| Bar width | 260 | 120 to 400 |
| Bar height | 18 | 8 to 32; the target's bar is 6 px higher |
| Text size | 13 | 8 to 20 |
| Show the percentage | on | left of each bar |
| Show the value | on | right of each bar |
| Low health border under | 30% | 10 to 50% of your health |
| Opacity: health bar | 100% | 10 to 100%, see [Opacity](#opacity) |
| Opacity: mana bar | 100% | druids, in every form |
| Opacity: energy or rage bar | 100% | "Power bar" for the other classes, whatever their power |
| Opacity: target's bar | 100% | with its portrait, its name, its auras and its target |
| Hide the full bars out of combat | on | see [Hiding at rest](#hiding-at-rest) |
| Delay after combat | 30 s | 5 to 120 s |
| Width of the target's bar | 130% | 100 to 150% of the other bars' width |
| Show only my debuffs | off | on the target, hides the debuffs you didn't put on it; its buffs all show |
| Show the target's target | on | right of the target's bar, on the line of its name; a click targets it |
| Hide Blizzard's target frame | off | see [Blizzard's target frame](#blizzards-target-frame) |
| Sound of the procs | on | druids; `/inst sound` does the same |
| Clearcasting alert | on | druids |
| Eclipse alert | on | druids |
| Barkskin and Innervate with a click on the bars | on | druids |
| Innervate's border under | 15% | druids; 5 to 50% of your mana |
| Battle Shout's icon | on | warriors |

They apply at once, but for the bars' (size, texts, opacity, hiding) changed as a fight goes on with the settings still open: they wait for its end. If a setting changed, the bars show again when the settings close, for the chosen delay, so that you can see the result.

To move the bars, open Blizzard's **Edit Mode** (Esc > Edit Mode): they turn blue and can be dragged with the left button, like the rest of the interface. Your bars move together, dragged from the health bar or the one under it; the target's bar moves on its own, dragged from it. Without a target, its bar shows its place, empty, named "Target". Out of Edit Mode, the target's bar lets the clicks through again. `/inst unlock` does the same without Edit Mode, then `/inst lock` locks them; `/inst reset` puts both back in their default place, the target's bar above yours.

---

## How it works

### Blizzard's personal resource display

At login, Instinct turns off Blizzard's **Personal Resource Display** option (Options > Combat), and the checkbox of the same name in the Edit Mode window: otherwise, Edit Mode would still show Blizzard's block next to Instinct's. If that block is still there the first time, type `/reload`.

If you disable Instinct, turn the option back on in Options > Combat, then the checkbox in Edit Mode, to get Blizzard's bars back.

### Blizzard's target frame

Instinct's target bar shows the target's health, level and name, as Blizzard's target frame does. To keep only Instinct's, tick **Hide Blizzard's target frame** in the settings: Blizzard's frame goes into a hidden frame, with its cast bar, its target's target and its combo points, as the game would show it again with each new target. Untick it and it comes back. The game forbids moving it in combat: a change then waits for the end of the fight, as at a `/reload` in combat. The focus frame stays.

### Secret values

WoW Forever runs on the Midnight client. The game hides some values from addons ("secret values"): an addon may pass them on, but neither compare them nor compute with them.

- **Health and power** are always secret, even out of combat. They go as they are to the bars and their texts, which accept them: the bars work in combat too. To hide a full bar, the game itself turns its value into the bar's opacity, through a curve. Likewise for the low health border, and for the target's total under the mouse, which takes the value's place only while the target isn't full.
- **The target's name** may be secret, when the game restricts who a unit is: it goes as it is to its text, which accepts it. Likewise for its target's name. Whether the target is you may be secret too: then its target shows.
- **Which raid target marker** a unit has is always secret. But addons may test whether it has one, and the game's image of the markers accepts the secret number to show the right one.
- **The time left of Barkskin's and Innervate's cooldowns** may be secret: the game writes it itself into its text (a duration text binding, `C_DurationUtil`), from the cooldown it gives without the global one.
- **Mana for Innervate's border**: likewise, the game turns the mana into the border's opacity. Whether Innervate is on cooldown is never secret. But the game only tells whether it is the global cooldown during the `SPELL_UPDATE_COOLDOWN` event: the border keeps what it said last, so a spell cast under 15% mana doesn't make it blink.
- **Combo points** can be secret too. Each segment is a small bar that the game fills itself from their number, without the addon reading it. The gold over each one is a bar from 4 to 5: full at 5 points only.
- **Battle Shout's buff on you** is secret in combat too: Blizzard's aura container reads it itself, by the spell IDs of its seven ranks on WoW Forever (6673, 5242, 6192, 11549, 11550, 11551, 25289), and shows its icon and its time left. The game sizes an aura container to its groups of icons, 1 px without any: this icon, like Barkskin's and Innervate's, fills a frame of its own, which keeps its size.
- **Barkskin's and Innervate's buffs on you** are secret in combat too: Blizzard's aura container reads them itself, by their spell ID, shows their icon and plays its blinking, which the addon only built, and writes their time left.
- **The target's debuffs and buffs** are secret in combat: the addon can't read them. Blizzard's aura container, made for addons (`CustomAuraContainerTemplate`), reads them itself. The addon only builds each icon's parts (its border, the icon, the countdown's shade, the stacks, the time left) when the game creates it, and the game fills them. The time left's color comes from a curve that the game reads with the seconds left. Afterwards, the game forbids the addon to touch them while auras are secret, so the icons follow the height of the target's bar through the container's scale.
- **Clearcasting**: in combat, the game hides auras from addons. But spell costs stay visible, and Clearcasting makes the next spell free: the buff is up while Healing Touch costs nothing (Rejuvenation or Moonfire if Healing Touch isn't known). Costs change without an event of their own, so they are checked every 0.1 s. The time left starts from 15 s at the proc.
- **Eclipse**: likewise, cast times stay visible. A charge is up while Starfire is at least 0.1 s quicker than usual, compared with Wrath: Nature's Grace makes the next spell quicker, Wrath as well as Starfire, so their gap stays the same. The usual gap is the one seen out of combat, 16 s after the fight (the charges have run out), so it follows talents and ranks. A haste effect would shorten both cast times, and so their gap: it could pass for a charge. The number of charges and their time left are secret in combat: Blizzard's aura container reads the buff itself, by its spell ID (408255, per the Warcraft Wiki), and fills them in on the icon.

### Secure buttons in combat

Clicking a bar to cast a spell goes through a secure button over it: in combat, the game lets addons neither show, hide, move nor resize it. So the clicks are set up out of combat: they turn on as combat starts (the game still allows it then), and only turn off out of combat. Innervate's border isn't a secure button: it follows the mana and the cooldown in combat too. A spell learned in combat is cast from its bar at the end of the fight; after a `/reload` in combat, the clicks come at the end of the fight.

Likewise, the target's menu and the click on its target go through secure buttons over them, set up out of combat (after a `/reload` in combat, at the end of the fight). In combat, the game itself shows each one while its unit exists, and hides it otherwise (its unit watch). The menu is the game's own (`togglemenu`, made for addons' unit frames); for a player of the enemy faction, it opens the menu of the other players, whose entries differ a little from those of Blizzard's target frame. The buttons aren't children of the target's bar, nor anchored to it: in combat, the game also forbids showing or hiding the parents of a secure button and [what it is anchored to](https://warcraft.wiki.gg/wiki/API_ScriptRegion_IsProtected), so the bar could neither show for a new target nor hide. They hang on an empty frame that keeps the bar's place and size. While you target yourself, nothing shows there, but a click still targets your target's target: yourself.

The buttons of the bars hang on them, so in combat the game refuses to move and size the bars too: `/inst unlock`, `/inst lock`, `/inst reset` and dragging only work out of combat, and a new size waits for the end of the fight. Likewise if Edit Mode opens or closes in combat: the bars turn blue or not at once, but catch the mouse, or let it through again, at the end of the fight.

### Saved data

`InstinctDB`, per character (`WTF\Account\<account>\<server>\<character>\SavedVariables\Instinct.lua`): the settings above, the sound of the procs, the place of your bars and the target's. A setting missing from it (from an older version) takes its default value.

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
│   ├── SpellButtons.lua      ← Barkskin and Innervate on a click on the bars (druids)
│   ├── BattleShout.lua       ← Battle Shout's icon while it is up (warriors)
│   └── Options.lua           ← settings panel
└── tests/                    ← tests outside the game (simulated WoW API)
    ├── wowmock.lua
    └── test_instinct.lua
```

The files share the addon table (`local ADDON_NAME, ns = ...`) and only create the globals WoW requires: the saved variables, the `/inst` command, the function of the minimap's addons menu (`Instinct_OnAddonCompartmentClick`, declared in `Instinct.toc`) and the named frames (`InstinctResourceBars`, `InstinctTargetAuras`, `InstinctClearcasting`, `InstinctEclipse`, `InstinctEclipseCharges`, `InstinctBarkskinOnHealth`, `InstinctInnervateOnMana`, `InstinctInnervateReady`, `InstinctBarkskinActive`, `InstinctInnervateActive`, `InstinctBattleShout`, `InstinctTargetOfTarget`, `InstinctTargetMenu`).

**A feature for another class**: a file of its own, like `Clearcasting.lua`, added to `Instinct.toc` and started in `Core.lua` for that class only (`ns.isDruid` for the druid's, `ns.isWarrior` for the warrior's, like `BattleShout.lua`). It may add its information on the bars through `ns.bars` (see the end of `Bars.lua`).

**Translations**: every displayed string is in `Locales/enUS.lua`. A translation is a file that only applies on its client language (`GetLocale()`) and replaces the strings it defines; missing strings stay in English. Add the file to `Instinct.toc` after `enUS.lua`. The output of `/inst diag` stays in English.

**Tests**: they load the addon with Lua 5.1, the version used by WoW, in the order of the `.toc`, with a simulated WoW API that enforces the client's rules: a secret value can't be compared, computed with, concatenated or printed, and what the game forbids addons in combat, on the secure buttons and all they hang on, isn't done and is recorded as blocked. They replay the main scenarios: login and Blizzard's display, saved settings, forms and the mana bar, low health border, the bars' opacity, target (wider bar, level by difficulty and name, its target and its click, its menu on a right click (secure buttons the game shows, in combat too), reactions, dead, tapped, portrait, dragon of elites and rares, raid target markers, total under the mouse), the target's auras (Blizzard's aura container: groups, icons' parts, time left under them and its colors, size, new target, only yours), combo points (gold at 5), secret values, hiding at rest (delay, combat, rage, Edit Mode, option), settings panel (each setting applied at once, the druid's only for druids, the warrior's for warriors; Blizzard's target frame hidden and back, in combat, at login in combat), the minimap's addons menu, moving the bars (Edit Mode, commands, dragging, the target's bar on its own and its place without a target, in combat), commands, `/inst diag`, Clearcasting (proc, sound, test, probe spell, unreadable costs), Eclipse (charges, Nature's Grace, the violet mana bar in cat and bear forms, both procs side by side, usual gap, unreadable cast times, the charges' number by the aura container, its buff in `/inst diag`), Barkskin and Innervate on the bars (secure buttons, press or release, the spell's icon under the mouse, grey with its time left on cooldown, its icon blinking with its time left while its buff is up (Blizzard's aura container), hidden at rest with its bar, on and off with the bars, Innervate's border by mana and cooldown, spells learned, in combat, login in combat), Battle Shout (Blizzard's aura container, its ranks, size, hidden at rest, option, `/inst diag`), other classes, French client. They also check that the French translation has the same strings and placeholders as English, that the icon declared in the `.toc` is a 64 × 64, 32-bit TGA, and that Liberation Sans Bold is a TrueType file of the addon, with its license.

Install Lua 5.1 with `sudo apt install lua5.1`, then run them from the repository root:

```bash
lua5.1 tests/test_instinct.lua
```

**Static analysis**: [Luacheck](https://github.com/lunarmodules/luacheck) checks the Lua code: undefined or accidental global variables, unused variables, shadowing, line length. Its configuration, `.luacheckrc`, lists the game functions the addon uses: add a new one there when the addon starts using it. Install it with `sudo apt install lua-check` (or `luarocks install luacheck`), then run it from the repository root:

```bash
luacheck .
```

Until the first version is released, the version stays 1.0.0: a change to the addon goes into the `## 1.0.0` section of [CHANGELOG.md](CHANGELOG.md). After that, bump `## Version` in `Instinct.toc` on every change to the addon's files (`Instinct` folder): `/inst diag` shows the version, which tells which version is loaded in game. Describe the change for players in the version's section of the changelog (`## 1.1.0`). A change to the tests, the CI or the documentation alone doesn't need a new version. Versions follow [semantic versioning](https://semver.org/): the last number goes up for a fix (1.0.1), the middle one for a new feature (1.1.0), the first one for an incompatible change (2.0.0).

### Release

The [Build](.github/workflows/build.yml) workflow runs Luacheck and the tests, checks that `CHANGELOG.md` has a section for the version, and builds the zip on every push and pull request. The zip is attached to the run, as `Instinct-<version>-<branch>.zip` in its artifacts. It contains the `Instinct` folder and the license. `<branch>` is the branch name, normalized: lowercase, `a-z` and `0-9` kept, anything else turned into `-`, cut to its first 8 characters (`feat/first-version` gives `feat-fir`). The zip of a release has no suffix: `Instinct-<version>.zip`.

To publish a version:

1. Set the version in `## Version` of `Instinct.toc` and in "Current version" at the top of this README, and describe it in its `## <version>` section of `CHANGELOG.md`.
2. Merge into `main`, then tag and push the tag: `git tag v1.0.0 && git push origin v1.0.0`.
3. The workflow checks that the tag matches both versions and that the changelog has the section. Then it creates the GitHub release with the zip, and the section as notes.

To build the zip locally (committed files only): `scripts/package.sh` writes `dist/Instinct-<version>-<branch>.zip` for the current branch, and `scripts/package.sh ""` writes the release zip, without suffix.

### Still to verify in game

- [x] Hiding at rest: each bar hides on its own, 30 s after combat, and comes back when it moves.
- [x] Settings panel: each setting applies at once; the bars show again when it closes after a change.
- [x] Edit Mode: only Instinct's bars show, not Blizzard's block (after one `/reload` at most).
- [x] Liberation Sans Bold: the texts show in this font after a restart of the game.
- [x] Target's bar: reaction colors, grey when tapped by another player, portrait twice as high as the bar; for an elite, a boss or a rare, round, Blizzard's dragon over it, centered on it, without covering the bar (`/inst diag` says if the game lacks the dragon); under the mouse, its health out of its total while it isn't full, and clicks through the bar still reach the world.
- [x] Combo points: lit on the target's bar in cat form, in and out of combat.
- [x] The target's debuffs and buffs: Blizzard's aura container fills the icons in and out of combat, with the time left readable under each icon, the stacks, the dispel type's border and the tooltip; they follow a new target and the height of the bar; "Show only my debuffs" keeps yours only.
- [x] Cat and bear forms: the mana bar under the health bar, the energy or rage below it, also when shifting in combat.
- [x] Barkskin on the health bar and Innervate on the mana bar: a left click casts them, in caster, cat and bear forms; lit under the mouse; right clicks still turn the camera; off while the bars are hidden at rest or unlocked.
- [x] Innervate's golden border: around the mana bar under 15% mana while Innervate is ready, gone on cooldown, kept during the global cooldown of other spells, in caster, cat and bear forms.
- [x] Barkskin (22812) and Innervate (29166): the spell IDs of Classic, known on WoW Forever; cast on yourself with "Cast on key down" on or off, from cat or bear form.
- [x] Icon of the AddOns list: shows after a restart of the game.
- [x] Eclipse: Starfire's icon and the violet mana while a Wrath's charges are up (the mana bar in cat form, energy keeping its color), gone once they are spent, also with Nature's Grace; `/inst diag` logs Starfire's and Wrath's cast times (to check that the game shortens Starfire's); the number of charges and their time left on the icon; out of combat right after a Wrath, `/inst diag` sees the buff 408255 (else it names a buff called Eclipse, with its ID).
- [x] Barkskin and Innervate: under the mouse, the spell's icon in the middle of the health or mana bar, in and out of combat; on cooldown, the icon grey and the time left right of it, not during the global cooldown alone.
- [x] Low health: the red border around the health bar under 30% health, in and out of combat.
- [x] Combo points: all gold at 5, red again once spent.
- [x] The time left of the target's auras: yellow in its last 10 seconds, red in its last 5.
- [ ] Barkskin and Innervate up on you: the spell's icon blinks in the middle of its bar until the buff ends, the buff's time left on its left (not blinking), in and out of combat, hidden with its bar at rest (mana full during Innervate); not for an Innervate cast on someone else; under the mouse, the icon with the cooldown over it.
- [ ] Battle Shout (warrior): its icon left of the bars while it is up, yours or another warrior's, with its time left, in and out of combat; its tooltip on hover; hidden at rest with the health bar; `/inst diag` says the rank known and sees the buff out of combat.
- [ ] Target's target: right of the target's bar, on the line of its name, the arrow, its portrait and its name, clear of the auras below; follows the target's new target in combat (UNIT_TARGET); gone without one and while targeting yourself; your own name when the target attacks you; a left click on it targets it, in and out of combat, its portrait lit under the mouse, right clicks still turning the camera.
- [ ] Raid target markers: the right one, left of the target's portrait (clear of the dragon of an elite, a boss or a rare) and right of its target's name; they follow a marker set, changed or removed, and a new target, in and out of combat.
- [ ] Opacity: each bar's own, at once, the world showing through evenly (neither the empty part under the fill, nor the black border behind the bar); an empty rage bar still has its dark background; the debuffs' borders still take their dispel type's color; the low health border and the icons stay bright; opaque in Edit Mode.
- [ ] A right click on the target's bar, portrait or name opens its menu, in and out of combat, for a creature, a player, a group member, your pet and yourself; its entries work (focus, inspect, whisper); left clicks still reach the world; the total still shows under the mouse.
- [ ] In combat, no "action blocked" message, and: the target's bar shows for a new target and hides without one; a bar size changed with the settings still open applies at the end of the fight; Edit Mode closed in combat lets the clicks through again after it.
- [ ] Hide Blizzard's target frame: gone at once, with its cast bar and its target's target, even with a new target and in combat; back when unticked; still hidden after a `/reload`; Edit Mode opens and closes without an error.
- [ ] Minimap's addons menu: Instinct is listed with its icon, and a click on it opens the settings.
- [ ] Settings: the low health and Innervate thresholds, the width of the target's bar, the sound, the Clearcasting and Eclipse alerts and the clicks on the bars each apply at once; the druid's section only shows for a druid, the warrior's (Battle Shout's icon) for a warrior.
- [ ] Edit Mode: the target's bar turns blue too, shows its place without a target, and moves on its own, your bars staying in place (and the other way round); both places kept after a `/reload`; once Edit Mode is closed, clicks through it reach the world again.
- [ ] Target's bar wider than the others and, by default, centered over them; just above it on the left, its level in bigger type, colored by difficulty (grey, green, yellow, orange, red; gold for a friendly target; "??" for a boss or a target far above you), then its name, in line with the percentage, cut short in line with the value, in and out of combat, clear of the dragon of an elite, a boss or a rare.

---

## License

[MIT](LICENSE). The Liberation Sans font in `Instinct/Fonts` is under the [SIL Open Font License 1.1](Instinct/Fonts/LiberationSans-LICENSE.txt).
