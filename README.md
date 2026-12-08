# DeathHistory

[![publish](https://github.com/xenulive/wow-death-history/actions/workflows/publish.yml/badge.svg)](https://github.com/xenulive/wow-death-history/actions/workflows/publish.yml)

**A World of Warcraft addon that remembers every death on every character you play.**

Each time you die, DeathHistory saves where it happened, what killed you, the hits that did it, your
talent build, and how you came back to life. Open the journal to look back over every death, see
where you die on the world map, and find out what keeps killing you.

Everything stays in the game's own addon files on your computer. It needs no account, website or
companion app.

[Download the latest release](https://github.com/xenulive/wow-death-history/releases) or get it
[on CurseForge](https://www.curseforge.com/wow/addons/deathhistory) or
[on Wago](https://addons.wago.io/addons/wow-death-history), read
[the guide](https://github.com/xenulive/wow-death-history/wiki), visit
[the website](https://deathhistory.xenu.live), or
[report a problem](https://github.com/xenulive/wow-death-history/issues).

## What it does

- A journal listing every saved death, newest first. Tabs across the top count each kind of death, a
  Character menu and a search box narrow the list, and each column sorts. Each character's name draws in
  its class color, and so does a player who killed you. On Forever a character shows its first name and
  surname.
- The selected death in full: its killer, where it happened, your level and class, your talent build's
  loadout, your group, your gear's durability, the time, and how you came back.
- The game's Death Recap kept with each death: a card beside the death's details with the total damage,
  how long it took and how many enemies, then a row per hit, newest first, the killing blow at the top in
  red. Point at it to see every hit.
- Drag the corner to resize the journal: a taller window lists more deaths, a wider one gives killers
  and zones more room, and the size is kept for next time.
- The arrow keys, Home, End, Page Up and Page Down move through the list. Enter types the killer of the
  selected death, or lists the deaths of the selected instance or boss.
- An Instances tab counting your dungeon and raid deaths by instance and boss.
- A Stats tab with three pages. Overview opens on your deaths, time dead, longest time alive, deadliest
  hour and durability lost, then the levels, zones and killers you die to most and how you came back.
  Causes shows what kind of thing killed you, whether you were alone or grouped, how you were moving,
  how many enemies hit you, your time played per death and your deaths by talent build. Charts shows
  your deaths by week, by character and by type.
- An About tab with your records, such as your top killer and your deadliest zone.
- A Settings tab with every setting, the share of the saved file's room your deaths use, and your
  backups.
- Type the killer of a death the game didn't name.
- Each saved death on the world map as a point, or as a heatmap of where you die most.
- A short message each time you come back to life naming what killed you and how many times it has, and
  a chat line when a death sets a new best or reaches a milestone. A sound can play for each.
- How many times a creature or player has killed you, on its tooltip, and an entry on its right-click
  menu that lists those deaths.
- Chat lines that link a death to the journal, and a killer or zone to a search of your deaths.
- A minimap button, an entry in the addon menu beside the minimap, a key you can bind, and a feed of
  today's deaths for an addon that shows a data bar.
- Every death is kept. A line at login warns you as your deaths fill the saved file, and past nine tenths
  of its room the Settings tab offers to remove your oldest deaths, keeping a copy that brings them back.
- A copy of every saved death in each character's own file, written when you log out, which brings the
  deaths back if the game ever loses the main file.
- Turn recording off on one character, choose the chat window DeathHistory prints in, scale the journal,
  draw its text larger, and pick a 12-hour or 24-hour clock.

## Install

1. Download the zip from the newest [release](https://github.com/xenulive/wow-death-history/releases).
2. Close the game.
3. Unzip it into `World of Warcraft\_forever_\Interface\AddOns`, so a `DeathHistory` folder sits there.
   On Retail, unzip the same zip into `World of Warcraft\_retail_\Interface\AddOns`.
4. Log in. Recording starts on its own; there's nothing to set up.

To check it worked, click **AddOns** on the character select screen: **DeathHistory** should be in the
list, under the **Combat** heading. If it isn't, look for `DeathHistory.toc` one folder too deep, such as
`AddOns\DeathHistory-VERSION\DeathHistory`, and move the inner `DeathHistory` folder up into `AddOns`.

Every release is also on CurseForge and on Wago as the same zip, on the
[CurseForge page](https://www.curseforge.com/wow/addons/deathhistory) and the
[Wago page](https://addons.wago.io/addons/wow-death-history): install it from either with its app to keep
it up to date. A release candidate shows on CurseForge and Wago as a beta.

Built for the WoW: Forever client first. The zip declares Forever 1.60.1 and Retail 12.1.7, so Retail
loads it too. Releases marked **Pre-release** are release candidates.

**Updating:** exit the game, delete the old `DeathHistory` folder, and unzip the new one in its place.
Your deaths aren't stored in that folder, so they're kept.

## Use

Open the journal any of these ways:

- type `/dh` or `/deathhistory`
- click the minimap button, or pick DeathHistory from the addon menu beside the minimap
- bind a key under **Key Bindings**, in the **DeathHistory** section

The commands you'll use most:

| Command | What it does |
| --- | --- |
| `/dh` | Opens or closes the journal |
| `/dh last` | Prints your last death in full |
| `/dh stats` | Prints your death stats |
| `/dh killer <number> <name>` | Types the killer of a death the game didn't name |
| `/dh settings` | Opens the settings |
| `/dh size` | Shows how much room is left in the saved file |
| `/dh backup` | Shows what your character's copy of your deaths holds |
| `/dh restore` | Brings your deaths back from that copy |

The full list is in the guide's [Commands](https://github.com/xenulive/wow-death-history/wiki/Home#commands)
section.

## Limits

The game decides what an addon can read at a death, so some deaths are saved with less:

- The Death Recap keeps up to ten hits. A death with more saves the ten newest and how many there were.
- Your health just before you died and your buffs and debuffs aren't saved, since the game doesn't let
  addons read them at a death.
- Where the Death Recap holds nothing from this death, the killer is your target at the time, shown as
  "probably", or no killer at all. You can type the killer of a death like that.
- A player who killed you draws in their class color only where the game gave the addon their class.
- A second death within two seconds of the first, such as one right after a soulstone, isn't saved.
- The count of enemies near you comes from the enemy nameplates shown, so it reads zero with enemy
  nameplates turned off.

## Your data

Your deaths live in the game's `WTF` folder, not in the addon:

- `WTF\Account\ACCOUNT\SavedVariables\DeathHistory.lua` holds every saved death and your settings,
  shared by all characters on the account.
- `WTF\Account\ACCOUNT\REALM\CHARACTER\SavedVariables\DeathHistory.lua` holds that character's copy of
  your deaths and a short debug log.

`ACCOUNT`, `REALM` and `CHARACTER` stand for your own account, realm and character folders.

Nothing is sent anywhere. A saved death can name the players you were grouped with and a player who
killed you, so keep the files private.

## Problems and feedback

[Open an issue](https://github.com/xenulive/wow-death-history/issues) with your version, which the
journal's About tab shows, what happened, and, if you can, what `/dh debug` prints after the death that
went wrong.

## License

[MIT](https://github.com/xenulive/wow-death-history/blob/main/LICENSE), copyright 2026 Xenu Live
([xenu.live](https://xenu.live)).

The bundled Barlow Semi Condensed and IBM Plex Mono fonts are under the
[SIL Open Font License](https://github.com/xenulive/wow-death-history/blob/main/DeathHistory/fonts/OFL.txt).

World of Warcraft is a trademark of Blizzard Entertainment, Inc. This addon is not affiliated with or
endorsed by Blizzard.

<!-- reviewed at 0.39.2 -->
