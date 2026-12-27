# DeathHistory

[![publish](https://github.com/xenulive/wow-death-history/actions/workflows/publish.yml/badge.svg)](https://github.com/xenulive/wow-death-history/actions/workflows/publish.yml)

**Every death, every killer, every corpse run, remembered.**

Each time you die, DeathHistory saves what killed you, the hits that did it, where it happened, your
talent build and how you came back. Every death on every character goes into one journal, so you can
look back over all of them and find out what keeps killing you.

Everything stays in the game's own addon files on your computer. It needs no account, website or
companion app.

[Download the latest release](https://github.com/xenulive/wow-death-history/releases) or get it
[on CurseForge](https://www.curseforge.com/wow/addons/deathhistory) or
[on Wago](https://addons.wago.io/addons/wow-death-history) or
[on WoWInterface](https://www.wowinterface.com/downloads/info27369-DeathHistory.html), read
[the guide](https://github.com/xenulive/wow-death-history/wiki), visit
[the website](https://deathhistory.xenu.live), or
[report a problem](https://github.com/xenulive/wow-death-history/issues).

![The death journal, with the newest death open and the hits that killed you](screenshots/01-death-journal.png)

## What it does

- Every death goes into one journal, newest first, with its killer, zone, level and type. Narrow it by
  kind of death, by character or by search, and pick any death to see it as a card: what killed you,
  where it happened, the killing blow, your build, your group, your gear's durability and how you came
  back. Class icons stand beside your characters and the players who killed you. A band over the list
  counts the deaths you're looking at, today's, your longest time alive, how long you've been dead and
  your top killer.
- The game's Death Recap is kept with each death: the hits that killed you, newest first, the total
  damage, how long it took and how many enemies were on you. Each hit has a bar, longer for a harder
  hit, in the color of its school of magic.
- The **Instances** tab gives each dungeon and raid you died in a card. Pick one to see its bosses, when
  you died there, each death and its recap; click a boss to narrow it to that boss.
- The **Stats** tab answers what kills you most, where, at what level and at what hour, how long you
  stay dead, how you come back, and whether you die more alone or grouped, with charts of your deaths
  by day or week, by character and by type.
- Every death on the world map, as a dot, skull, gravestone or cross in the color you pick, over a
  heatmap glowing where you die most, and the same on the Zone Map Shift-M opens.
- When you come back to life, a short message names what killed you and how many times it has, and you
  can drag it where you want it. The
  tooltip of a creature or player that has killed you says how often and when last, and its right-click
  menu lists those deaths.
- Type the killer of a death the game didn't name.
- With PvPHistory installed, a battleground, arena or world PvP death names the match it happened in,
  and a click opens that match in PvPHistory, which can open the deaths of a match here in turn.
- Every death is kept, with no limit. A line at login warns you as your deaths fill the saved file, and
  a copy in each character's own file, written when you log out, brings them back if the game ever loses
  the main one. Every character that had deaths in it is told at login.
- The **Settings** tab holds every setting on seven pages with a find box, among them a flat dark look,
  shorter rows and death type colors told apart under color blindness.
- A minimap button with a right-click menu, an entry in the addon menu beside the minimap, a key you can
  bind, and a feed of today's deaths for an addon that shows a data bar. With PvPHistory installed, the
  two minimap buttons fold into one, or stay apart if you prefer.

<p align="center">
  <img src="screenshots/02-stats-overview.png" alt="The Stats tab's Overview page" width="720">
</p>

<p align="center">
  <img src="screenshots/03-world-map.png" alt="Deaths on the world map, each point tinted by its kind of death" width="720">
</p>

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
it up to date. A release candidate shows on CurseForge and Wago as a beta. Every final release is also on
the [WoWInterface page](https://www.wowinterface.com/downloads/info27369-DeathHistory.html), and a release
candidate is not, since WoWInterface has no beta channel.

Built for the WoW: Forever client first, and Retail loads the same zip. Releases marked
**Pre-release** are release candidates.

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
| `/dh size` | Shows how much room is left in your saved deaths, and how full this character's own saved file is |
| `/dh backup` | Shows what your character's copy of your deaths holds |
| `/dh restore` | Brings your deaths back from that copy |

The full list is in the guide's [Commands](https://github.com/xenulive/wow-death-history/wiki/Home#commands)
section.

## Documentation

[The guide](https://github.com/xenulive/wow-death-history/wiki) covers every view and setting:

- [The death journal](https://github.com/xenulive/wow-death-history/wiki/Home#the-death-journal), and
  [typing a killer](https://github.com/xenulive/wow-death-history/wiki/Home#typing-a-killer)
- [The message when you come back](https://github.com/xenulive/wow-death-history/wiki/Home#the-toast)
- [Tooltips](https://github.com/xenulive/wow-death-history/wiki/Home#tooltips) and
  [the right-click menu](https://github.com/xenulive/wow-death-history/wiki/Home#the-right-click-menu)
- [The login line](https://github.com/xenulive/wow-death-history/wiki/Home#the-login-line)
- [Links in chat](https://github.com/xenulive/wow-death-history/wiki/Home#links-in-chat)
- [Settings](https://github.com/xenulive/wow-death-history/wiki/Home#settings)
- [The world map](https://github.com/xenulive/wow-death-history/wiki/Home#the-world-map)
- [The minimap button](https://github.com/xenulive/wow-death-history/wiki/Home#the-minimap-button) and
  [the data bar feed](https://github.com/xenulive/wow-death-history/wiki/Home#in-a-dock)
- [Commands](https://github.com/xenulive/wow-death-history/wiki/Home#commands)

## Limits

Blizzard decides what an addon can read at a death. Your health just before you died and your buffs and
debuffs aren't saved, since addons can't read them then. The Death Recap keeps up to ten hits; a death
with more saves the ten newest and how many there were. Where the recap holds nothing from this death,
the killer is your target at the time, shown as "Probably", or none at all, and you can type it. A
second death within two seconds of the first, such as one right after a soulstone, isn't saved. The
count of enemies near you comes from the enemy nameplates shown, so it reads zero with them turned off.

## Your data

Your deaths live in the game's `WTF` folder, not in the addon:

- `WTF\Account\ACCOUNT\SavedVariables\DeathHistory.lua` holds every saved death and your settings,
  shared by all characters on the account.
- `WTF\Account\ACCOUNT\REALM\CHARACTER\SavedVariables\DeathHistory.lua` holds that character's copy of
  your deaths and a short debug log.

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

<!-- reviewed at 0.61.0 -->
