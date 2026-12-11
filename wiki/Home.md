# DeathHistory

A World of Warcraft addon that will remember every death on every character you play: where it
happened, what killed you, who you were grouped with, and what happened after. WoW: Forever is the
first game client it is built for, with Retail planned once the Forever version is stable.

These pages describe version **0.40.4**.

## Where it stands

DeathHistory is not released. It has saved deaths in WoW: Forever. On Retail it loads and its
commands answer, and it has not saved a death there yet. Each time you die, it saves
where you were, what killed you, what you were doing, your talent build, and how you came back to life: by running back
to your body, at a spirit healer, or from another player's resurrection. Where the game does not show
something, the death is saved without it rather than with a guess.

It keeps every death, across every character on your account, and removes none on its own. The game can
only load so much from one saved file, so DeathHistory measures how much of that room your deaths use:
past half, a line at login says so, and past four fifths it warns that the file could be lost.
`/deathhistory size` shows how much room is left. Past nine tenths, the Settings tab and
`/deathhistory room` offer to remove your oldest deaths, enough to bring the file back under half,
keeping a copy that `/deathhistory restore pinned` brings back. When you log out, each
character also keeps its own copy of every saved death. If the game ever loses DeathHistory's saved
file, DeathHistory tells you each time you log in and keeps that character's copy until you type
`/deathhistory restore`, which brings the deaths back from it, or `/deathhistory reset`. Any deaths you
saved since then are kept too, along with anything a death recorded after the copy was saved, such as
how you came back to life. `/deathhistory reset` keeps a
copy of every death it deletes in that character's file, which no logout replaces, and
`/deathhistory restore pinned` brings them back. Copies of DeathHistory's saved file from two
computers, or taken at different times, can be merged into one outside the game, as the
project's contributing guide, CONTRIBUTING.md in the source code, describes.

## The death journal

Type `/deathhistory` or `/dh`, click DeathHistory's button on the minimap, pick DeathHistory from
the minimap's addon menu, or press the key you set for it, to open a window
listing every saved death, newest first: when, which character, its level, the kind of death, what
killed you and where. Pick a kind of death from the tabs across the top, each showing how many deaths
of that kind the other filters leave, pick a character from the menu below them, or type part of a
killer's or a zone's name in the search box, to narrow the list. Click a column's title to sort by it,
and click it again to reverse the order; the sorted column's title is drawn in full gold, and a line at
the bottom left says the order in words, such as "sorted by when, newest first". Click a death to see it in full below the list; the death you picked is drawn in gold, and a row
or a column title lights up while the pointer is over it. Press Escape
or click the X to close it. Every tab ends on a line with DeathHistory's motto at the left and its
version and author at the right.

Each character's name is drawn in its class color, in the list, the Character menu and the death's
details. On WoW: Forever a character is named by first name and surname wherever DeathHistory names it,
and sorting by Character sorts by the whole name; a character shows its first name alone until you log
in or die on it with this version. A player who killed you is drawn in their class color too, in the Killer column, the death's
details and Top killers, wherever the game told DeathHistory their class; deaths recorded before
version 0.34.0 name them in white. Each kind of death has its own color, in the list, in the details and on the tabs across the
top, where a small square of that color sits beside each name. In a small window those tabs shorten
open-world PvE, world PvP, environment and battleground to PvE, PvP, env and BG; point at one to read the
whole word. A fall, a drowning or a killer you typed
is drawn in italics. In the details, damage is drawn in red, a level in blue and the time you spent
dead in amber.

Drag the grip in the window's bottom right corner to resize it. A taller window shows more deaths in
the list, 18 at the size it first opens at and 12 at the smallest, and a wider one gives the Killer and Zone columns the extra
room. On the About, Settings and Stats tabs each half takes half the extra width, and the bars on Stats grow to fill it. The window never gets smaller than 632 by 508. The size you drag to is kept for your next
session, and the window still opens in the middle of the screen.

A death's details include your talent build: the name of the loadout you had selected, or No loadout
name if you had none. Deaths saved before version 0.21.0 have no build.

The Recap shows the game's Death Recap as a card at the right of the death's details. At its top is
how much damage you took, over how many seconds and from how many different enemies, then a row for
each hit, newest first: the spell's name, the damage, and how long before you died it landed. The first
row is the killing blow, tinted red, and a melee killing blow reads Melee, killing blow. Each spell is
drawn in its school's color, fire in orange and shadow in purple; a melee hit has a gray name and white
damage. Where the death has more hits than the card holds, the oldest are left out and the last row says
how many more the tooltip has. In a window narrower than the size it opens at, the Recap is one line
instead: the damage, the enemies and the enemy nameplates that were on screen, then the killing blow and
its damage, then how many hits came before it and the range of their damage. "at least" before the damage
means the game hid one of the amounts, and "unseen" counts hits whose attacker the game hid. Point at
the Recap to see every hit in a tooltip: who hit you, with what, for how much and how long before you
died, then the total against your maximum health. The nameplate count only counts nameplates you had
turned on and on screen. Deaths saved before version 0.22.0 show only the hits, with no damage at the
card's top.

To set a key, open the game's key bindings and find the DeathHistory section, which has one row,
Open or close the journal. It has no key until you set one.

Out of combat, you can walk the Deaths list and the Instances tab from the keyboard. On Deaths, Up and
Down move one line, Home and End jump to the first and last, and Page Up and Page Down move by the rows
the list shows; the details below follow the selected death, and Enter opens the Type killer box when
that death offers one. On Instances, Up, Down, Home and End move through the deaths in its table and
its recap follows, Page Up and Page Down move to the instance before or after, and Enter does what Open
in Deaths does. Every other key, and every key while
you are in combat or typing in a box, goes to the game as usual.

Before your first death, the Deaths tab shows "No deaths yet." with a box for each kind of death, each
reading 0, and a Show sample deaths button. Click it to fill the journal with 40 sample deaths for
the rest of the session, so you can see how it looks; your saved deaths are not touched, and `/reload`
brings back the empty journal.

The Instances tab under the window gives each dungeon and raid you died in a card on the left: its
name, when you last died there, how many times, a small square for each death in that character's class
color, and how many deaths each boss took, with deaths outside a boss fight counted as Trash. Under the
cards, Deadliest bosses ranks the bosses that killed you most across every instance. Click a card to
show that instance on the right: your deaths there, its bosses, the time you were dead and the hardest
hit, a line for each boss with the hits that killed you, a strip of when the deaths happened, a table of
them, and the recap of the death you pick in the table, its hits laid out across the width. The table
names the killer beside the hit only where the boss on that row did not land it, as on Trash or when an
add killed you. Click a boss's line to show only that boss, which drops the table's Boss column and lets
the recap's hits use the room below, and click the instance's name above it to go back. Open in Deaths shows what you are looking at on the Deaths
tab; click Clear there to see every death again.

The Stats tab adds up your deaths. Its Overview page opens on five figures across the top: how many
deaths and characters, how long you have spent dead, your longest stretch of played time without dying
and which character it was, the hour of the day you die most often, and how much durability each death
has cost you on average by the time you are back. A figure no death has the information for shows a
dash. Below them are the levels, zones and killers you have died to most, each killer's bar in the
color of the kind of death it last gave you, and how you came back each time (at your body, at the
spirit healer, resurrected by another player or on your own) with how often you had resurrection
sickness. Practice deaths are not counted. A list no death has the information for says "none
recorded". `/deathhistory stats` prints every figure in chat, with the time played since your last
death.

A switch at the bottom left of the Stats tab moves between Overview, the figures above, Causes and
Charts, with the page you are on lit in gold. On Overview and Causes each ranked line draws a bar beside
its count. Causes shows
what kind of thing killed you (creatures, players, the environment and so on), how many deaths came
solo, in a party or in a raid (a group of six or more counts as a raid), whether you were on foot,
mounted, swimming, falling or flying, for each character how much played time goes by between
deaths, how many enemies hit you (one, two, or three or more), and which talent builds you died in
most, named by loadout. Deaths saved before DeathHistory saved builds or attackers, and deaths where
the game did not give the build, are counted on a line of their own; a fall or another death no enemy
caused counts under no number of enemies. A death mounted and falling counts under both. The played time counts only from when
DeathHistory first saw the character, so time played before you installed it does not make a
character look harder to kill.

Charts shows four tiles, counting your deaths, the characters and killers among them and your time
spent dead, and draws your deaths by week, up to a year of weeks across the page, by character and by
kind of death. It closes on three cards, Top killer, Deadliest zone and Most in one day, counting the
deaths the filters leave. The Stats tab opens on Overview each time you log in.

The type tabs, the Character menu and the search box work on these three tabs, and the search also finds instance and boss
names.

The About tab, at the bottom right of the window, names DeathHistory, its version, its author and its website,
with a Copy link button that puts the address in a box ready to copy. On the right are your records,
each on a card with its figure at the right: your longest stretch without dying, your top killer, your deadliest zone, your worst day, your longest
time dead and the highest level you have died at. They always count every saved death, so the type tabs,
the Character menu and the search box hide while it is open. Practice deaths are not counted.

The Settings tab, beside About, holds every DeathHistory setting in a column you scroll, in cards named
Recording, Chat, Sounds, Unit, Toast, Journal, World map and Minimap, the same settings as the
[settings page](#settings). Next to them it shows how many deaths are saved and how
much of the saved file's room they use, with a line under the bar past half,
and this character's two backup copies, the one written when you log out and the one a reset keeps.
Past nine tenths a Make room card names how many of your oldest deaths would go: click Make room, then
click again within five seconds, and a copy is kept first.
Pick a copy, click Read copy to see what it holds, then Restore copy to bring
its deaths back. Reset deletes every saved death and keeps a copy first: click it, then click again
within five seconds.

### Typing a killer

When the game could not tell what killed you, the death's Killer line reads "missing", and when it
only guessed from your target it reads "probably". On either, a Type killer button sits at the right
of that line: click it, type the name, and press Enter to save it, or Escape to leave it as it was.
The name shows with "(typed)" after it in the journal, the toast, the map and `/deathhistory last`,
and it never counts toward the Stats tab or the toast's count. Names are up to 40 bytes: a name with
accented letters can be refused even though it fits the box. Typing an empty name clears it. A
killer the game named cannot be typed over.

## The toast

Each time you come back to life, a small box at the top of the screen shows for 8 seconds: what
killed you, a player in their class color, and how many times it has, or the name you typed with no count, where you died, which
character it was, in its class color, and how you came back, with an edge in the color of the kind of
death. Click it to open the
journal on that death. You can turn it off, or keep it up for 3 to 30 seconds, in the settings.

When that death set a new best for the character, or reached a milestone, one line in chat says so
just before the toast shows, for example
`new best: 14 hours 3 minutes played without dying; milestone: your 50th death on this character [Open death #312]`.
The two bests are your longest stretch of played time without dying and your fastest run back to your
body, and they wait until the character has five deaths before this one. The milestones are your 10th,
25th and 50th death on the character, then every 100th, and a killer that has now killed you more than
any other, once it has done so three times. A name you typed never counts toward a top killer.
`/deathhistory last` shows the same line again for your last death.

## Tooltips

Point at a creature or a player that has killed one of your characters, and its tooltip gains two
lines: how many times it has killed you, the number in red, and when and where it last did.

```text
DeathHistory          Killed you 3 times
Last Nov 25, 20:00, Durotar
```

Creatures of one kind count together, so every boar of the same kind shares one count, and a pet
counts with every pet of the same name. Anything that never killed you gets no lines. Practice deaths
count, and a name you typed does not. You can turn the lines off in the settings.

## The right-click menu

Right-click a player, or a creature's portrait on your target or focus frame, that has killed one of
your characters, and its menu gains a DeathHistory entry, `Deaths to <name> (<count>)`. Click
it to open the journal with that name in the search box. Anything that never killed you gets no
entry.

## The login line

Each time you log in or reload, DeathHistory prints one line in chat naming the version that loaded,
for example `DeathHistory: 0.19.0 loaded. /dh opens the journal`. Where it has something to warn you
about, it prints that instead, the most serious first: saved deaths missing from the main file, a file
saved by a newer version, a saved file past half or four fifths of the room the game can load, a
backup your last logout could not write, or failures it counted while
loading, which `/deathhistory drops` lists. You can turn off the version line in the settings; the
warnings always print.

## Links in chat

Some of what DeathHistory prints in chat can be clicked. In `/deathhistory last`, the killer's name
opens the journal on that death; in `/deathhistory stats`, a zone or a killer under Deadliest zones or
Top killers opens the journal searched for it; in `/deathhistory killer`, the death's number opens it;
and `[Open death #312]` at the end of a best's line opens that death. A death opened this way is
scrolled into view, and the journal's type tabs, Character menu and search are cleared first. If the death is no longer
saved, chat says so.

## Settings

Open the game's options, pick AddOns, then DeathHistory, or type `/deathhistory settings`. The page
does not open during combat. It holds:

| Setting | What it does |
| --- | --- |
| Show the toast on each return to life | Turns the toast on or off |
| Seconds the toast stays | 3 to 30 seconds, 8 to start |
| Points on the world map, Heatmap on the world map | The map's two boxes |
| Show what killed you on the unit tooltip | The tooltip lines |
| Unit menu entry | The DeathHistory entry in a right-click menu |
| Print a line at each login | The version line; warnings always print |
| Chat line after a best or a milestone | The line before the toast |
| Messages print in | Which chat window DeathHistory's lines go to: Main chat or one of your other chat windows. If that window is closed, the lines go to the main window. The Settings tab's New chat window button opens a window named DeathHistory |
| Sound when a death sets a best or a milestone | Off to start; the Settings tab's Play button plays it |
| Sound when a death is recorded | Off to start; the Settings tab's Play button plays it |
| Remember the selected tab, Remember the search and filters | The journal opens where you left it: its tab, and its type tab, Character menu, search and sort. Both on to start |
| Window scale | The journal's size, 70% to 150% in steps of 5 |
| Large text | Larger text in the journal, with taller rows |
| Clock | How times are written: As the game's, which follows the game's own 24-hour clock setting, 24-hour or 12-hour |
| Record on this character | Untick it and this character's deaths are not saved; the other characters go on as before |
| Show the minimap button | Shows or hides the button |
| Minimap button position | Reset position puts the button back where it started and shows it |

Messages print in and Record on this character are kept for each character. The rest are kept across
characters and sessions.

## The world map

Open the world map and each saved death on that map shows as a small square, colored by the kind of
death: red for creatures in the open world, violet for other players, blue for falls, drowning and the
like, copper for dungeons, teal for raids, pink for battlegrounds and arenas, and gray where the kind
is unknown. Zoom out to a continent or the whole world and the deaths in the zones below it show there
too. Point at a square to see what killed you, where, how you came back and when; click it to open the
journal on that death. Right-click a square to zoom the map out, as anywhere else on the map. A square
drawn for the first time during a fight lets the right click through once the map has been opened
again out of combat.

Two boxes in the map's top right corner switch the squares and a heatmap. The heatmap shades the map
in red where you have died, darkest where you have died most on that map. Your choice is kept across
characters and sessions.

Deaths inside dungeons and raids often have no position, so they stay in the journal and do not show
on the map.

## The minimap button

A round button with DeathHistory's headstone sits on the edge of the minimap. Click it to open or
close the journal, and right-click it to open the journal's Settings tab, which works in combat too. Point at it to see your
last death. Drag it to move it around the edge of the minimap; it stays where you leave it. To hide
it, untick "Show the minimap button" on the settings page or the Settings tab, and tick it again to
bring it back. Reset position, beside it, puts the button back where it started and shows it.

## In a dock

With a dock addon that shows data feeds, such as Titan Panel, ElvUI's data texts or Bazooka, a
DeathHistory entry shows DeathHistory's headstone and reads how many times you have died today and what killed you last, for example
`2 today, last: Invented Boar`. Point at it to see your last death; click it to open the journal. The
count starts again at midnight. DeathHistory brings no library of its own for this, so without a dock
addon nothing changes.

## Looking at every view

To see every DeathHistory window with plenty of deaths in it, on a character with few, type
`/dh debug sandbox`. For the rest of the session every window shows a temporary, empty set of deaths
instead of your saved ones, and `/dh debug fixture` fills it with 40 sample deaths: one of the
author's characters beside two made-up ones, and made-up killers, dungeons and bosses, on the maps of
Duskwood and Wetlands. Nothing you do there
reaches your saved deaths, and a setting you change there is put back afterwards. Type `/reload` to
see your own deaths again; dying does the same, and your death is saved as usual. While the sandbox
is up, the commands that change your saved deaths are turned down: typing a killer, practice deaths,
the backup, restore, reset and making room. `/dh debug ceiling <number>` measures the sandbox
against a smaller limit, so the Make room card can be seen over the made-up deaths.

`/dh window` opens each window for you, which the runner's screenshot check uses:

| Command | What it does |
| --- | --- |
| `/dh window journal deaths` | Opens the journal on the Deaths tab, with the type tabs and the Character menu set to All. `instances`, `stats`, `about` and `settings` open those tabs, and `causes` and `charts` open the Stats tab on that page. `/dh window journal settings foot` opens the Settings tab scrolled to its last card, and `/dh window journal instances boss` opens the Instances tab with its first instance showing only its first boss |
| `/dh window look scale 130` | Changes the journal's look while the sandbox is up, and only then: `scale` takes 70 to 150, `large` takes `on` or `off`, and `clock` takes `game`, `24` or `12`. It is put back with the rest of the sandbox |
| `/dh window recap` | Opens the journal on your newest death and shows its Recap tooltip, as pointing at the Recap would |
| `/dh window toast` | Shows the toast for your newest death |
| `/dh window tooltip` | Shows a sample tooltip in the middle of the screen for whatever killed you last, even with the tooltip lines turned off |
| `/dh window map points` | Opens the world map where you have died most, showing the squares. `heat` shows the heatmap instead, for this session only |
| `/dh window addons` | Opens the game's AddOns list with its search box cleared |
| `/dh window close` | Closes the journal with its Recap tooltip, the toast, the sample tooltip and an AddOns list `/dh window addons` opened, and the map shows what its boxes say again |
| `/dh window size 900 700` | Sizes the journal for this session only, keeping the size you saved for later; it stays within the screen and never goes under 632 by 508. `/dh window size default` forgets the size you saved and puts the journal back at 760 by 604 |
| `/dh window rect journal` | Prints where a window sits on your screen, in pixels: `journal`, `detail`, `recap`, `toast`, `tooltip`, `map`, `settings`, `minimap` or `addons`, or that it is not shown |


## Commands

`/dh` is the short form of `/deathhistory`, and every command below works with either: `/dh last` does what `/deathhistory last` does.

| Command | What it does |
| --- | --- |
| `/deathhistory` | Opens the death journal, or closes it when it is open |
| `/deathhistory last` | Shows how many deaths are saved, then your last death in full: the killer, the place, your level, class and talents, your talent build, who you were grouped with, your gear, how long you had been playing, and how you came back, then the line naming a best or a milestone it set, if it set one. The killer's name opens the journal on that death |
| `/deathhistory stats` | Shows the Stats tab's figures in chat, counting every saved death whatever the journal's filters are set to. Each zone and killer opens the journal searched for it |
| `/deathhistory killer <number> <name>` | Types the killer of death number `<number>` where the game named none or only guessed, as the journal's Type killer button does; `/deathhistory killer <number>` alone clears it |
| `/deathhistory simulate` | Saves a practice death from where you are standing, marked as simulated |
| `/deathhistory simulate clear` | Deletes every practice death and keeps your real ones |
| `/deathhistory settings` | Opens DeathHistory's page in the game's options, outside combat |
| `/deathhistory backup` | Shows how many deaths this character's copy holds and when it was saved, and why the last logout saved no copy, if it didn't, then the copy the last reset kept, if there is one |
| `/deathhistory restore` | Asks you to type `/dh restore confirm`, which adds the deaths in this character's copy back to your saved deaths |
| `/deathhistory restore pinned` | Asks you to type `/dh restore pinned confirm`, which adds back the deaths the last reset deleted |
| `/deathhistory reset` | Asks you to type `/dh reset confirm`, which keeps a copy of every saved death in this character's file and then deletes them. Where the copy cannot be kept, nothing is deleted |
| `/deathhistory size` | Shows how much room is left in the saved file, in deaths once 20 are saved, how many deaths are saved, how many of the values the game can load they use, and the file's size |
| `/deathhistory room` | Past nine tenths of the room, shows how many of your oldest deaths would go to bring the file under half, and asks you to type `/dh room confirm`, which keeps a copy and then removes them; below that, says there is room |
| `/deathhistory drops` | Lists each error the addon caught, how many times, and the first message |
| `/deathhistory perf` | Shows how much of the game's frame time DeathHistory takes, from the game's addon profiler, and saves the figures to the debug log. Each boss fight saves the same figures for that fight |
| `/deathhistory perf trace` | Times one write to the debug log and shows it, for a bug report |
| `/deathhistory debug` | Lists the 20 newest lines of this character's debug log, what the addon decided at each login, each death, each return to life, each boss pull, each `/dh` command you type, each backup and each error, for a bug report. It holds no names and none of the words you type after a command |
| `/deathhistory debug clear` | Empties this character's debug log |
| `/deathhistory debug forbidden` | Asks the game to do something only Blizzard's own interface may do, so the game refuses and shows a message naming DeathHistory: press Ignore, since Disable turns DeathHistory off. Two seconds later it says whether the refusal reached the debug log. It exists for testing; every refusal the game sends DeathHistory is saved to the debug log, beside the last map, AddOns list, settings or key bindings command you typed |
| `/deathhistory debug sandbox` | Shows a temporary, empty set of deaths in every window for this session, leaving your saved deaths alone, until `/reload` or your next death |
| `/deathhistory debug fixture` | Fills the sandbox with 40 made-up deaths; `/deathhistory debug fixture clear` empties it. Only works while the sandbox is up |
| `/deathhistory debug ceiling <number>` | Measures the sandbox against a limit of that many values in place of the game's, so the warnings and the Make room card show over made-up deaths; `/deathhistory debug ceiling clear` puts the game's limit back. Only works while the sandbox is up |
| `/deathhistory window <word>` | Opens a window or tells you where it sits on screen, as [Looking at every view](#looking-at-every-view) lists |

When the killer shows as "probably", the game's death recap named nobody and DeathHistory used the
enemy you had targeted.
