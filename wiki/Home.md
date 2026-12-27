# DeathHistory

**Every death, every killer, every corpse run, remembered.**

DeathHistory is a World of Warcraft addon that remembers every death on every character you play: where
it happened, what killed you, who you were grouped with, and how you came back to life. It is built for
the WoW: Forever client first, and Retail loads the same download.

These pages describe version **0.61.0**.

## Where it stands

DeathHistory is released. Download it from
[GitHub](https://github.com/xenulive/wow-death-history/releases),
[CurseForge](https://www.curseforge.com/wow/addons/deathhistory),
[Wago](https://addons.wago.io/addons/wow-death-history) or
[WoWInterface](https://www.wowinterface.com/downloads/info27369-DeathHistory.html). It has saved deaths
in WoW: Forever. On Retail it loads and its commands answer, and it has not saved a death there yet.

Each time you die, it saves
where you were, what killed you, what you were doing, your talent build, and how you came back to life: by running back
to your body, at a spirit healer, from another player's resurrection, or on your own, such as with a
soulstone. Where the game does not show
something, the death is saved without it rather than with a guess. If reading one of these fails, that one
figure is left out and the death is still saved. When a death could not be saved at all, one line in chat says
`this death was not saved: /dh drops says why`, and typing `/dh drops` shows the reason. If
something else in DeathHistory fails while you play, one line in chat says so and names `/dh drops`, which
lists what failed. It prints for the first failure only, until you log in again or reload.

It keeps every death, across every character on your account, and removes none on its own. The game can
only load so much from one saved file, so DeathHistory measures how much of that room your deaths use:
past half, a line at login says so, and past four fifths it warns that the file could be lost. That line
uses a size counted as you logged out, so it can be a few deaths behind.
`/deathhistory size` counts again and shows how much room is left. Each character also has a file of its own, holding its
backup and its debug log, and DeathHistory measures that one the same way. Past nine tenths of the room for your deaths, the Settings tab and
`/deathhistory room` offer to remove your oldest deaths, enough to bring the file back under half,
keeping a copy that `/deathhistory restore pinned` brings back. When you log out, each
character also keeps its own copy of every saved death. If the game ever loses DeathHistory's saved
file, it tells you at login on every character that had deaths in it, unless a restore on another
character already brought back every death that character saw. The line prints each time you log in, and
that character's copy is kept, until you type
`/deathhistory restore`, which brings the deaths back from it, `/deathhistory reset`, or
`/deathhistory lost accept`. `/deathhistory lost` says what was lost. Accepting the loss ends the warning
without bringing anything back, and the next time you log out, a new copy replaces that character's old
one, so if you change your mind, restore before you log out. Any deaths you
saved since then are kept too, along with anything a death recorded after the copy was saved, such as
how you came back to life. `/deathhistory reset` keeps a
copy of every death it deletes in that character's file, which no logout replaces, and
`/deathhistory restore pinned` brings them back.

## The death journal

Type `/deathhistory` or `/dh`, click DeathHistory's button on the minimap, pick DeathHistory from
the minimap's addon menu, or press the key you set for it, to open a window
listing every saved death, newest first: when, which character, its level, the kind of death, what
killed you and where. Pick a kind of death from the tabs across the top, each showing how many deaths
of that kind the other filters leave, pick a character from the menu below them, or type part of a
killer's, a character's or a zone's name in the search box, to narrow the list. The list follows a moment after the last letter you type. A band over the list shows five figures
for the deaths your filters leave: DEATHS, TODAY, LONGEST ALIVE, TIME DEAD and TOP KILLER, where a long killer's name is drawn smaller so it shows whole. Click a column's title to sort by it,
and click it again to reverse the order; the sorted column's title is drawn in full gold, and a line at
the bottom left says the order in words, such as "sorted by when, newest first". Click a death to see it in full below the list; the death you picked is drawn in gold, and a row
or a column title lights up while the pointer is over it. Press Escape
or click the X to close it. Every tab ends on a line with DeathHistory's motto at the left and its
version and author at the right.

Each character's name is drawn in its class color with its class icon before it, in the list, the
Character menu and the death's details. The Character menu opens on a solid panel listing All first with your total, then each character
with its deaths beside it, counted under the type tab and the search you picked. On WoW: Forever a character is named by first name and surname wherever DeathHistory names it,
and sorting by Character sorts by the whole name; a character shows its first name alone until you log
in or die on it with this version. Where the list is too narrow for a whole name it shows the first name alone, unless another of your
characters shares it. A player who killed you has their class icon and color too, in the Killer column, the death's
details and Top killers, wherever the game told DeathHistory their class; deaths recorded before
version 0.34.0 name them in white. Each kind of death has its own color, in the list, in the details and on the tabs across the
top, where a small square of that color sits beside each name. In a small window those tabs shorten
Open-world PvE, World PvP, Environment and Battleground to PvE, PvP, Env and BG; point at one to read the
whole word. A fall, a drowning or a killer you typed
is drawn in italics. In the details, damage is drawn in red and the time you spent dead in amber.

Drag the grip in the window's bottom right corner to resize it. A taller window shows more deaths in
the list, 10 at the size it first opens at and at the smallest, and a wider one gives the Killer and Zone columns the extra
room. On the About, Settings and Stats tabs each half takes half the extra width, and the bars on Stats grow to fill it. The window never gets smaller than 632 by 700. The size you drag to is kept for your next
session, and the window still opens in the middle of the screen. Drag the window anywhere you like while
you play: it stays where you put it when you change Window scale, until you reload.

The death you click is drawn as a card below the list, headed by what killed you and the kind of death,
with where and when under it. Its tiles show the killing blow, how long you were dead and how you came
back, the character's time played, and your gear's durability. With Large text on, the first
tile is headed BLOW where KILLING BLOW does not fit. Under them are your character with its
faction, class and level, your talent build, who you were grouped with and, with PvPHistory, the match.
The build is the name of the loadout you had selected, or No loadout name if you had none. Deaths saved
before version 0.21.0 have no build. `/deathhistory last` prints more about your newest death, such as
each group member's level.

The Recap shows the game's Death Recap as a card beside it. At its top is how much damage you took, over
how many seconds and from how many different enemies, then a row for each hit, newest first: the spell's
name, the damage, and how long before you died it landed, over a bar as long as its share of the hardest
hit. The first row is the killing blow, its bar in red. Each spell is drawn in its school's color, fire in
orange and shadow in purple, and a melee hit in white. Where the death has more hits than the card holds,
the oldest are left out and the last row says how many more the tooltip has; in a wide window the card
takes a second column instead and shows every hit, newest first down the left column and on at the top of
the right. In a window narrower than the size it opens at, the damage is a tile on the death's card
instead, with the number of hits, the seconds and the enemies under it. "at least" before the damage, or a
plus after it on the tile, means the game hid one of the amounts. Point at the Recap or the tile to see
every hit in a tooltip, with the total against your maximum health at its top and who hit you, named once
where one enemy dealt them all. Deaths saved before version 0.22.0 show only the hits, with no damage at
the card's top.

To set a key, open the game's key bindings and find the DeathHistory section, which has two rows,
Open or close the journal and Open the last death, which opens the journal on your newest death.
Neither has a key until you set one.

Out of combat, you can walk the Deaths list and the Instances tab from the keyboard. On Deaths, Up and
Down move one line, Home and End jump to the first and last, and Page Up and Page Down move by the rows
the list shows; the details below follow the selected death, and Enter opens the Type killer box when
that death offers one. On Instances, Up, Down, Home and End move through the deaths in its table and
its recap follows, Page Up and Page Down move to the instance before or after, and Enter does what Open
in Deaths does. Every other key, and every key while
you are in combat or typing in a box, goes to the game as usual. A line under the list, between the sort
line and the count, names the keys that tab answers, with arrows for Up and Down; in a narrow window it leaves off the last keys whole rather than cutting a word.

Before your first death, the Deaths tab shows "No deaths yet." with a box for each kind of death, each
reading 0, and a Show sample deaths button. Click it to fill the journal with 40 sample deaths for
the rest of the session, so you can see how it looks; your saved deaths are not touched, and `/reload`
brings back the empty journal.

The Instances tab under the window gives each dungeon and raid you died in a card on the left: its
name, when you last died there, how many times, a small square for each death in that character's class
color, and how many deaths each boss took, with deaths outside a boss fight counted as Trash. Under the
cards, Deadliest bosses ranks every boss that killed you across every instance, with Trash last, and
By character under it counts each character's deaths in those instances, as many lines of the two as
the column holds. Click a card to
show that instance on the right: your deaths there, its bosses, the time you were dead and the hardest
hit, a line for each boss with the hits that killed you, a strip of when the deaths happened, a table of
them, and the recap of the death you pick in the table, a tile for each hit across the width with a bar as long as its share of the hardest. The table
names the killer beside the hit only where the boss on that row did not land it, as on Trash or when an
add killed you. A character name too long for the table shows the first name alone, unless another
character there shares it, and a boss name too long for it shows its first word, such as Grimtooth for
Grimtooth Overseer, unless another boss there shares that word. In a narrow window the Killing blow column gives up its room first: its heading reads BLOW, and a long hit's name is shortened with dots so the damage still shows, such as Light... 637. The dates under the strip never run into each other, and the newest day is always named. Click a boss's line to show only that boss, which drops the table's Boss column and lets
the recap's hits use the room below, and click the instance's name above it to go back. Open in Deaths shows what you are looking at on the Deaths
tab; click Clear there to see every death again.

The Stats tab adds up your deaths. Its Overview page opens on five figures across the top: how many
deaths and characters, how long you have spent dead, your longest stretch of played time without dying
and which character it was, the hour of the day you die most often, and how much durability each death
has cost you on average by the time you are back. A figure no death has the information for shows a
dash. Below them are the levels, zones and killers you have died to most, as many of each as the
window's height holds, so a taller window shows more, each killer's bar in the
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
most, named by loadout behind the specialization's icon. Across its bottom, By hour of day draws a bar for each hour, the hours you die
in most in gold and a short mark on an hour with no deaths, with a line counting deaths that have no time. Deaths saved before DeathHistory saved builds or attackers, and deaths where
the game did not give the build, are counted on a line of their own; a fall or another death no enemy
caused counts under no number of enemies. A death mounted and falling counts under both. The played time counts only from when
DeathHistory first saw the character, so time played before you installed it does not make a
character look harder to kill.

Charts shows four tiles, counting your deaths, the characters and killers among them and your time
spent dead, and draws your deaths by day while they span under two months, and by week past that, up
to a year of weeks across the page, a short tick on the baseline marking each day or week with no deaths, then by character and by kind of death. The chart takes the height those two leave. It closes on three cards at
the bottom of the page, Top killer, Deadliest zone and Most in one day, counting the
deaths the filters leave. The Stats tab opens on Overview each time you log in.

The type tabs, the Character menu and the search box work on these three tabs, and the search also finds instance and boss
names.

The About tab, at the bottom right of the window, names DeathHistory, its version and what it does
across the top. Under that are your records, two to a row,
each on a card with its figure at the right: your longest stretch without dying, your top killer, your deadliest zone, your worst day, your longest
time dead and the highest level you have died at. Under them, By character lists each of your characters
with its faction, class and level, a bar splitting its deaths by kind, how many there are, the time of the
last, and its played time per death, most deaths first. Point at a bar to count each kind; a character with no played time yet leaves that column empty. Along the bottom are its author, its license and its
website, with a Copy link button that puts the address in a box ready to copy. The records always count every saved death, so the type tabs,
the Character menu and the search box hide while it is open. Practice deaths are not counted.

The Settings tab, beside About, holds every DeathHistory setting on seven pages: General, Appearance,
Alerts, Killers, World map, Recording, and Data and backups. Pick a page from the list at the left, or
type in the box above the list to find a setting on any page. The box looks through each
setting's name, its buttons and what its tooltip says. Each setting is a toggle reading On or Off,
a stepper with a minus and a plus, a dropdown or a button, and pointing at one says what it does. They are the same
settings as the [page in the game's options](#settings), with the same names in the same order. The Data and backups page shows how many deaths are saved and how
much of the saved file's room they use, with a line under the bar past half,
and this character's two backup copies, the one written when you log out and the one a reset keeps.
Pick a copy, click Read copy to see what it holds, then Restore copy to bring
its deaths back. Past nine tenths a Make room card names how many of your oldest deaths would go: click
Make room, then click again within five seconds, and a copy is kept first. Reset, at the foot of the page,
deletes every saved death and keeps a copy first: click it, then click again within five seconds.

### Typing a killer

When the game could not tell what killed you, the death's card reads Killer not read, and when it
only guessed from your target it reads "Probably" before the name. On either, a Type killer button sits at the card's
top right: click it, type the name, and press Enter to save it, or Escape to leave it as it was.
The name shows with "(typed)" after it in the journal, the toast, the map and `/deathhistory last`,
and it never counts toward the Stats tab or the toast's count. Names are up to 40 bytes: a name with
accented letters can be refused even though it fits the box. Typing an empty name clears it. A
killer the game named cannot be typed over.

### With PvPHistory

With PvPHistory installed and up to date, a death in a battleground, an arena or world PvP shows MATCH on its card, naming the match it happened in and its map. Click it to open that
match in PvPHistory. A death outside any match PvPHistory recorded, such as one in a match you left
before it ended, shows no MATCH, and neither does any death while the sandbox is up. PvPHistory
can list the deaths you had in one of its matches and open one in the journal in turn. Without
PvPHistory nothing changes.

## The toast

Each time you come back to life, a card at the top of the screen shows for 8 seconds: what
killed you in large letters, with the kind of death and how many times it has at the right, where you died
and which character it was, and how you came back, how long you were dead and the killing blow. A killer
you typed has no count. The card's edge is in the color of the kind of death. Click it to open the
journal on that death. A right click does the same unless you set Right-click on the toast to Dismisses the toast, in the settings, which puts the toast away without opening the journal. You can turn it off, or keep it up for 3 to 30 seconds, in the settings. To move
it, find the Toast position card at the end of the Settings tab's Alerts page, turn off Lock the toast in
place, click Preview to draw a sample, and drag it where you want it; Reset on the same card puts it back at
the top of the screen.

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
it to open the journal with that name in the search box. A character of yours whose name holds the same word is listed too. Anything that never killed you gets no
entry.

## The login line

Each time you log in or reload, DeathHistory prints one line in chat naming the version that loaded,
for example `DeathHistory: 0.19.0 loaded. /dh opens the journal`. Where it has something to warn you
about, it prints that instead, the most serious first: saved deaths missing from the main file, a file
saved by a newer version, a file from an older version it could not bring up to date, a saved file past half or four fifths of the room the game can load, the same for this character's own file, a
backup your last logout could not write, or failures it counted while
loading, which `/deathhistory drops` lists. You can turn off the version line with
Print a line at login in the settings; the warnings always print.

## Links in chat

Some of what DeathHistory prints in chat can be clicked. In `/deathhistory last`, the killer's name
opens the journal on that death; in `/deathhistory stats`, a zone or a killer under Deadliest zones or
Top killers opens the journal searched for it; in `/deathhistory killer`, the death's number opens it;
and `[Open death #312]` at the end of a best's line opens that death. A death opened this way is
scrolled into view, and the journal's type tabs, Character menu and search are cleared first. If the death is no longer
saved, chat says so.

## Settings

Every setting is in two places: the journal's Settings tab, which `/deathhistory settings` opens, and
DeathHistory's page in the game's options. To reach that page, press Escape, then pick Options, AddOns and
DeathHistory; `/deathhistory settings addons` prints the way there. Both list the settings below in this
order. Hold the pointer over a setting for its full description.

| Page | Setting | What it does |
| --- | --- | --- |
| General | Show the minimap button | Shows or hides the button |
| General | Minimap button position | Reset puts the button back where it started and shows it |
| General | Group minimap buttons | One button for DeathHistory and the author's other addons that have this button, or a button each. On to start. It applies when two or more of them are loaded, and the addons share the choice |
| General | Print a line at login | The version line; warnings always print |
| General | Messages print in | Which chat window DeathHistory's lines go to: Main chat or one of your other chat windows. If that window is closed, the lines go to the main window. The Settings tab's New chat window button opens a window named DeathHistory |
| General | Remember the selected tab, Remember the search and filters | The journal opens where you left it: its tab, and its type tab, Character menu, search and sort. Both on to start |
| General | Window position and size | Reset puts the journal back in the middle of the screen at the size it first had |
| Appearance | Look | Match the game keeps the game's stone window art; Dark panel draws the journal as a flat dark window, as PvPHistory's Dark panel does. It changes at once, with no reload |
| Appearance | Window scale | The journal's size, 70% to 150% in steps of 5 |
| Appearance | Large text | Larger text in the journal |
| Appearance | Dense rows | Draws the Deaths and Instances rows shorter, so more of them fit. Off to start |
| Appearance | Clock | How times are written: As the game's, which follows the game's own 24-hour clock setting, 24-hour or 12-hour |
| Appearance | Death type colors | Standard, the colors below, or Colorblind, a set of colors told apart under the common red-green color blindness: orange, pink, sky blue, amber, deep blue, green and yellow |
| Alerts | Toast on each return to life | Turns the toast on or off |
| Alerts | Toast time | How long the toast stays, 3 to 30 seconds, 8 to start |
| Alerts | Right-click on the toast | Opens the journal, to start, or Dismisses the toast, which puts it away. A left click always opens the journal |
| Alerts | Bests and milestones in chat | The line before the toast |
| Alerts | Sound on a best or milestone | Off to start; the Settings tab's Play button plays it |
| Alerts | Sound when a death is recorded | Off to start; the Settings tab's Play button plays it |
| Killers | Killer count on unit tooltips | The tooltip lines |
| Killers | Right-click menu entry | The DeathHistory entry in a right-click menu |
| World map | Points on the world map, Heatmap on the world map | The map's two boxes |
| World map | Map marker | The shape each death draws on the map: Dot, Skull, Gravestone or Cross. Dot to start |
| World map | Map marker color | By death type, the colors below, or one color for every marker: Red, White, Yellow, Green, Blue or Purple |
| World map | Deaths on the Zone Map | The same markers and heatmap on the Zone Map Shift-M opens. On to start |
| Recording | Record on this character | Turn it off and this character's deaths are not saved; the other characters go on as before |

The Settings tab also has a Toast position card at the end of Alerts and the Data and backups page, which
the page in the game's options does not.

Messages print in and Record on this character are kept for each character. The rest are kept across
characters and sessions.

## The world map

Open the world map and each saved death on that map shows as a marker, a round dot unless you pick a
skull, a gravestone or a cross under Map marker in the settings, colored by the kind of death: red for
creatures in the open world, violet for other players, blue for falls, drowning and the like, copper for
dungeons, teal for raids, pink for battlegrounds, yellow-green for arenas, and gray where the kind is
unknown, or the Colorblind set's colors where you picked it under Death type colors. Map marker
color can paint every marker one color instead. Zoom out to a continent or the whole world and the deaths
in the zones below it show there too. Point at a marker to see what killed you, where, how you came back
and when; click it to open the journal on that death. Right-click a marker to zoom the map out, as
anywhere else on the map. A marker drawn for the first time during a fight lets the right click through
once the map has been opened again out of combat.

Two boxes in the map's top right corner switch the markers and a heatmap, each on its own. The heatmap
is a soft glow where you have died, yellow where few deaths fell and deep red where you have died most
on that map, and with both boxes ticked the markers sit on top of it. Your choices are kept across
characters and sessions.

The Zone Map, the small map Shift-M opens, shows the same deaths the same way: the markers in the shape
and color you picked, the heatmap where its box is ticked, the same card when you point at a marker and
the journal when you click one. It follows you from zone to zone. Its markers are smaller, as the game's
own icons there are, and they keep their strength when you fade the Zone Map. It has no boxes of its
own; Deaths on the Zone Map in the settings turns it off.

Deaths inside dungeons and raids often have no position, so they stay in the journal and do not show
on the map.

## The minimap button

A round button with DeathHistory's headstone, on the same dark square plate as PvPHistory's button, sits on the edge of the minimap, at its bottom left until you drag it, where PvPHistory's button also starts. Click it to open or
close the journal. Right-click it for a menu: the journal, Instances, Stats, Settings, Reset button position and Hide this button. If your game shows no menu there, a right click opens the journal's Settings tab, which works in combat too. Point at it to see how many times you
have died today, your total, how long you have been alive, and your last death: when it was, what
killed you and its type, and the zone with how long you were dead. Drag it to move it around the edge of the minimap; it stays where you leave it. Hold Shift while you drag
to place it anywhere on the screen, off the minimap's edge. To hide
it, pick Hide this button in its menu, or turn off Show the minimap button in the settings, and turn it on again to
bring it back. Reset, on the Minimap button position row under it, puts the button back where it started and shows it.

With another of the author's addons that has the same button loaded, the buttons fold into one, showing an open book. Click it for a menu with a row for each addon. A row does what that addon's own button does: click DeathHistory's row to open or close the journal, right-click it for DeathHistory's menu, and point at it for the same lines. Point at the one button to see which addons it holds, and drag it as you would drag DeathHistory's own. A restore from a copy puts the one button back where the copy had it, unless a place or a choice is already saved.

Right-click the one button for two choices: Show separate buttons, which gives every addon its own button back, and Reset button position. Show separate buttons is also the last entry of DeathHistory's own menu while the buttons are folded. With separate buttons, Group addon buttons at the end of that menu folds them again. Group minimap buttons, under General in the settings, is the same choice.

## In a dock

With a dock addon that shows data feeds, such as Titan Panel, ElvUI's data texts or Bazooka, a
DeathHistory entry shows DeathHistory's headstone and reads how many times you have died today and what killed you last, for example
`2 today, last: Invented Boar`. Point at it to see the same lines the minimap button shows, at the same width. Click it to open or close the journal, or right-click it for the minimap button's menu. The
count starts again at midnight. DeathHistory brings no library of its own for this, so without a dock
addon nothing changes.

## Looking at every view

To see every DeathHistory window with plenty of deaths in it, on a character with few, type
`/dh debug sandbox`. For the rest of the session every window shows a temporary, empty set of deaths
instead of your saved ones, and `/dh debug fixture` fills it with 40 sample deaths, or with as many as you ask for, from 40 to 5000, as in `/dh debug fixture 500`: one of the
author's characters from the game you are playing beside two made-up ones, and made-up killers, dungeons
and bosses, on that game's maps of Duskwood and Wetlands, each character with a talent spec that game has. On WoW: Forever the three carry surnames. Nothing you do there
reaches your saved deaths, and a setting you change there is put back afterwards; where you move the
minimap button, and whether it shows, are kept, as the toast's place is. Type
`/dh debug sandbox off`, or `/reload`, to see your own deaths again; dying does the same, and your death is saved as usual. While the sandbox
is up, the commands that change your saved deaths are turned down: typing a killer, practice deaths,
the backup, restore, reset, accepting a loss and making room. `/dh debug ceiling <number>` measures the sandbox
against a smaller limit, so the Make room card can be seen over the made-up deaths.

`/dh window` opens each window for you, which the runner's screenshot check uses:

| Command | What it does |
| --- | --- |
| `/dh window journal deaths` | Opens the journal on the Deaths tab, with the type tabs and the Character menu set to All. `instances`, `stats`, `about` and `settings` open those tabs, and `causes` and `charts` open the Stats tab on that page. `/dh window journal settings alerts` opens the Settings tab on that page, and `/dh window journal instances boss` opens the Instances tab with its first instance showing only its first boss |
| `/dh window look scale 130` | Changes the journal's look while the sandbox is up, and only then: `scale` takes 70 to 150, `large` takes `on` or `off`, `clock` takes `game`, `24` or `12`, and `toastclick` takes `open` or `dismiss`. It is put back with the rest of the sandbox |
| `/dh window recap` | Opens the journal on your newest death and shows its Recap tooltip, as pointing at the Recap would |
| `/dh window toast` | Shows the toast for your newest death |
| `/dh window toast click right` | Clicks the toast shown with that button, `left` or `right`, and says what happened: `right dismiss`, `right open`, or no toast shown |
| `/dh window tooltip` | Shows a sample tooltip in the middle of the screen for whatever killed you last, even with the tooltip lines turned off |
| `/dh window map points` | Opens the world map where you have died most, showing the markers. `heat` shows the heatmap alone and `both` shows the markers over it, and a marker after `points` or `both`, such as `/dh window map points skull`, draws that one, all for this session only |
| `/dh window zonemap points` | Opens the Zone Map on the map where you have died most, as `/dh window map` does for the world map, with the same `heat`, `both` and marker words. It leaves the game's own Shift-M setting as it was |
| `/dh window addons` | Opens the game's AddOns list with its search box cleared, scrolled to DeathHistory's row |
| `/dh window minimap tip` | Shows the lines pointing at the minimap button shows, beside the button, and keeps them up until `/dh window close` |
| `/dh window minimap menu` | Right-clicks the minimap button and prints where its menu opened. `/dh window minimap menu hidden` hides the button for the click, as an addon that gathers minimap buttons does, so the menu opens on the screen |
| `/dh window minimap group` | Prints whether the minimap buttons are folded into one, how many addons show a button, which choice is stored and whether the one button's menu is open. `/dh window minimap group open` and `close` open and close that menu. `/dh window minimap group separate` gives DeathHistory its own button back while the buttons are folded, and `/dh window minimap group back` folds them again if `separate` was what changed it. With the menu open, `/dh window minimap group hover` prints, for the tooltip of the one button and of each row, the width asked for and the width drawn, such as `480 asked, 480 drawn`, and `/dh window minimap group ground` prints the one button's color beside the color the look gives it |
| `/dh window escape` | Opens the journal, closes it the way the Escape key does, and prints whether it closed and whether the game menu opened |
| `/dh window grip press` | Presses the grip in the open journal's corner without moving the pointer, and prints the journal's size before and after, so a jump shows. `/dh window grip release` lets go of it and prints the size, and `/dh window grip reach` prints where the grip can be pressed and whether anything covers it |
| `/dh window minimap angle` | Prints where the minimap button is saved: its angle, or the point you Shift-dragged it to. While the sandbox is up, a number from 0 to 359 after it, such as `/dh window minimap angle 200`, moves the button there and saves it as a drag would, and `/dh window minimap angle back` puts it back where it was before |
| `/dh window close` | Closes the journal with its Recap tooltip, the toast, the sample tooltip, the minimap button's tooltip, the one button's menu, an AddOns list `/dh window addons` opened and a Zone Map `/dh window zonemap` opened, puts a Zone Map you already had open back on your own map, and the maps show what their boxes and the marker setting say again |
| `/dh window size 900 700` | Sizes the journal for this session only, keeping the size you saved for later; it stays within the screen and never goes under 632 by 700. `/dh window size stored` puts back the size you saved, and `/dh window size default` forgets it and puts the journal back at 760 by 710 |
| `/dh window drag 200 -40` | Moves the journal for this session only, its middle that far right of the middle of the screen and that far up, so a minus sign moves it left or down. `/dh window drag 0 0` puts it back in the middle |
| `/dh window rect journal` | Prints where a window sits on your screen, in pixels: `journal`, `detail`, `recap`, `toast`, `tooltip`, `map`, `zonemap`, `settings`, `minimap`, `minimaptip`, `group` for the one button's menu, or `addons`, or that it is not shown |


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
| `/deathhistory settings` | Opens the journal on the Settings tab. A page name after it opens that page: `general`, `appearance`, `alerts`, `killers`, `map`, `recording` or `data` |
| `/deathhistory settings find sound` | Opens the Settings tab with that text in its find box, showing the settings whose name, buttons or tooltip has a word starting with it; `/deathhistory settings find` clears it |
| `/deathhistory settings addons` | Says where DeathHistory's page is in the game's options: Escape, then Options, AddOns and DeathHistory. It opens nothing |
| `/deathhistory settings read` | Prints what each control on that page shows beside the value saved, then the same for the Settings tab while it is open, for a bug report |
| `/deathhistory backup` | Shows how many deaths this character's copy holds and when it was saved, and why the last logout saved no copy, if it didn't, then the copy the last reset kept, if there is one |
| `/deathhistory restore` | Asks you to type `/dh restore confirm`, which adds the deaths in this character's copy back to your saved deaths |
| `/deathhistory restore pinned` | Asks you to type `/dh restore pinned confirm`, which adds back the deaths the last reset deleted |
| `/deathhistory lost` | Says what loss of the saved deaths this character recorded, or that it recorded none |
| `/deathhistory lost accept` | Ends the login warning about that loss without a restore or a reset. The next time you log out, a new copy replaces this character's old one, so restore before then if you want the deaths back |
| `/deathhistory reset` | Asks you to type `/dh reset confirm`, which keeps a copy of every saved death in this character's file and then deletes them. Where the copy cannot be kept, nothing is deleted |
| `/deathhistory size` | Shows how much room is left in the saved file, in deaths once 20 are saved, how many deaths are saved, how many of the values the game can load they use, and the file's size. The last line measures this character's own file, which holds its backup and debug log |
| `/deathhistory room` | Past nine tenths of the room, shows how many of your oldest deaths would go to bring the file under half, and asks you to type `/dh room confirm`, which keeps a copy and then removes them; below that, says there is room |
| `/deathhistory drops` | Shows DeathHistory's version and the game's, then each failure the addon caught since you logged in or reloaded, how many times, and the first message, including why a death was not saved, or `no failures caught` |
| `/deathhistory perf` | Shows how much of the game's frame time DeathHistory takes, from the game's addon profiler, and saves the figures to the debug log. Each boss fight saves the same figures for that fight |
| `/deathhistory perf trace` | Times one write to the debug log and shows it, for a bug report |
| `/deathhistory debug` | Lists the 20 newest lines of this character's debug log, what the addon decided at each login, each death, each return to life, each boss pull, each `/dh` command you type, each backup and each error, for a bug report. It holds no names and none of the words you type after a command |
| `/deathhistory debug clear` | Empties this character's debug log |
| `/deathhistory debug forbidden` | Asks the game to do something only Blizzard's own interface may do, so the game refuses and shows a message naming DeathHistory: press Ignore, since Disable turns DeathHistory off. Two seconds later it says whether the refusal reached the debug log. It exists for testing; every refusal the game sends DeathHistory is saved to the debug log, beside the last map, AddOns list, settings or key bindings command you typed |
| `/deathhistory debug sandbox` | Shows a temporary, empty set of deaths in every window for this session, leaving your saved deaths alone, until `/deathhistory debug sandbox off`, `/reload` or your next death |
| `/deathhistory debug fixture` | Fills the sandbox with 40 made-up deaths. A whole number from 40 to 5000 after it, such as `/deathhistory debug fixture 500`, fills it with that many instead, and `/deathhistory debug fixture clear` empties it. Only works while the sandbox is up |
| `/deathhistory debug ceiling <number>` | Measures the sandbox against a limit of that many values in place of the game's, so the warnings and the Make room card show over made-up deaths; `/deathhistory debug ceiling clear` puts the game's limit back. Only works while the sandbox is up |
| `/deathhistory window <word>` | Opens a window or tells you where it sits on screen, as [Looking at every view](#looking-at-every-view) lists |

When the killer shows as "Probably", the game's death recap named nobody and DeathHistory used the
enemy you had targeted.
