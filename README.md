# WritPath

A World of Warcraft: Forever addon for Craftsman's Writs (Durotar Supply and Logistics / merchant reputation).

- **Plan:** set a rep target and get the cheapest set of writs to reach it, the fastest, and the optimized mix of
  the two, starting from the
  writs you have and priced from WritPath's own auction house scan (or Auctionator's), each writ once (writs are
  one-time quests). With no target, it plans just the writs you have, in the shortest hand-in order.
- **Guided route:** a RestedXP-style step list with flight paths, zone crossings and boats. The walks between stops
  follow [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever)'s journeys, on real
  roads and around cliffs and water.
- **Buying help:** at the auction house a shopping panel buys the plan's list one click at a time, with a price cap.
- **Money:** what each writ and its item cost and what its coin pouch paid, per plan.
- **Learns as you play:** customer spots at turn-in, zone crossings, boats you take, flight times, which
  flight paths you know, and the mob levels along your way.

**Discord:** help and news: **https://discord.gg/Rw7HnghnXh** (in game: the Discord logo on the guide window, or `/writs discord`).

## Screenshots

Mockups with example data (open [mockups/writpath-mockup.html](mockups/writpath-mockup.html) in a browser to click
through it; add `#buy` to the address to start on the Buy writs plan).

![Buy writs: cheapest and fastest plans, the guide and the auction house panel](mockups/writpath-buy-writs.png)

![My writs: the writs you have, in hand-in order](mockups/writpath-my-writs.png)

## Install

WritPath needs **[Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever)**: the game
won't load WritPath without it. Get it on CurseForge, like WritPath.

1. Install Shortest Path Forever if you don't have it.
2. Open the [latest release](https://github.com/eekanti/WritPath/releases/latest) and download
   **WritPath-x.y.z.zip** (under Assets).
3. Unzip it into `World of Warcraft/_forever_/Interface/AddOns/`, so you have `AddOns/WritPath/WritPath.toc`.
4. Restart the game the first time (a `/reload` doesn't load a new addon).

(Downloading **Code > Download ZIP** works too, but its folder is called `WritPath-main`: rename it to `WritPath`.)

What Shortest Path Forever does for WritPath: each step's spot is handed to it as a walking journey, along the
ground (around cliffs, water and buildings) and on roads, by your own *Follow roads* and road detour settings, with
its route line on the maps. Its arrow leads, and WritPath's own arrow steps aside so there's one arrow. Turn its
arrow off (its Interface settings) and WritPath's arrow follows the same path instead. A journey you start yourself
in Shortest Path Forever is left alone. WritPath also asks it how far each customer is from the others on the
ground, so plans are timed by the real way, not a straight line.

Optional addons WritPath uses when you have them:

- **Auctionator**: not needed (WritPath scans writ prices itself). If you have it, the newer of the two scans is
  used, and Auctionator fills in items WritPath's scan didn't see.
- **EllesmereUI**: WritPath's windows take its look; otherwise they use a plain dark style.

First time: open any flight master's map once on each continent, so WritPath learns which flight paths you know.
Crossings, boats and flight times you use are learned as you travel.

### Staying up to date

Install and update WritPath with the CurseForge app, or download the newest zip from the
[releases page](https://github.com/eekanti/WritPath/releases/latest). In game, WritPath says in chat when a newer
version is out (it hears it from friends, guild or group members who already have it).

## How to use

### Before you start

1. **Scan writ prices at the auction house**: press **Scan** in the **WritPath Scanner** panel above the auction
   house window. It runs a detailed scan (every listing, stack sizes too) when the game allows one, once every 15
   minutes, and otherwise a quick summary scan (lowest price per item) with no wait. The panel shows how old the
   prices are and which kind of scan they came from. If you also use Auctionator, the newer prices are used.
2. **Open a flight master's map once on each continent.** That's how WritPath learns which flight paths you know.
   Until then routes can't use flights (`/writs travel` shows what it knows).
3. Find the **minimap button** (a note icon). Left-click shows or hides the guide window; right-click opens the
   planner. The guide window's header has the same buttons: map icon = Plan, bag icon = Report,
   red X = Clear.

### Each writ once, ever

Since WoW: Forever's writ update, each writ is a one-time quest (they were daily). Journeyman writs give 175 rep,
Expert 225 and Artisan 300; Expert writs need level 20 and Artisan writs level 35. The planner leaves out writs
you've handed in and writs above your level, and a copy of a writ you've already handed in is listed as one to
sell. A customer takes as many *different* writs as you bring, so writs for the same customer are handed in at
one stop. `/writs done` shows how many of each tier you've done and lists the rest; the planner shows the count
too.

### Plan

Open the planner (map icon). There is one **Plan** button:

- **Leave the rep target empty** for just the writs you have: every writ in your bags or quest log in the fastest
  hand-in order from where you stand, with the customer, the zone and the travel time. Click **Start route**.
- **Type a rep target** (for example 1000) to reach it, starting from the writs you have:

1. Type a **Rep target** and press **Plan**.
2. A loading bar fills while the plans are worked out (a few seconds for a big target), then three plans appear:
   - **Cheapest**: the least gold that reaches the target.
   - **Optimized**: the best trade of gold for time. It pays for a minute saved only where the minute comes cheap,
     at the going rate between Cheapest and Fastest, so it often takes far less time than Cheapest for little more
     gold.
   - **Fastest**: the quickest trip to the target. It starts from the customers next to your flight paths (fly in,
     hand in, fly out), adds the quickest other writs, and doesn't overpay for a minute or two: of the plans within
     about 10% of the quickest, it takes the cheapest.
   The three cards sit side by side: the gold up front, the time, the rep and the net gold (coin pouches minus
   what you spend). Hover a card for the details; the one you picked has a highlighted border.
   Your own writs whose items you have are always used; ones that still need an item compete on price.
3. Click a card to see its writs. "yours" means you already have it; a price means it has to be bought.
   Customers known only by their zone are included too: when their writ is opened on the way, its map pin gives
   the exact spot before you travel.
4. If the target can't be reached, the plan says how close you can get and why.
5. Click **Start route**. This sets the guide, starts tracking the plan's money, and makes the shopping list.

### Merchant's Favor: the cheapest Waylaid Crates

In the planner, click **Rep** to switch it to **Favor**, type how much Merchant's Favor you
want and press **Plan**. WritPath works out which Waylaid Crates and fillings cost the least per Favor at your
last scan's prices, counting the silver each crate pays back and anything already in your bags as free (untick
**Bags** to buy everything and leave your bags alone). When the
cheapest crate or material runs out on the auction house, the next best takes over, until the target is reached
(or it tells you how far the auction house can get you). **Start buying** puts the crates and materials on the
shopping list, next to any writ shopping. Right-click each crate to fill it and talk to Dokimi
at the Durotar Supply camp, just west of the Crossroads (Alliance: Marcy Baker at Three Corners, Redridge): your
Sealed crates are handed in for you (`/writs accept` turns that off).
Artisan crates aren't planned until what they pay is known.

### Buy: the Writ shopping list at the auction house

Open the auction house and the **Writ shopping** list opens beside it with everything the plan needs (it only opens
while a plan has something left to buy).

- Every writ and item has a row with what it costs on the auction house right now (looked up as soon as you open
  it), and the top line shows the total left to buy, what you've bought and the plan's estimate.
- **Buy** walks down the list, one click each. For potions and other stackable goods the game first gives a firm
  price; when it matches what the list showed, WritPath confirms it for you. A higher price asks first (**Confirm**).
  Click a row to buy that one next.
- The **x** on a row skips it, and its writ or item with it. Anything not on the auction house is skipped by itself.
  Either way the route is rebuilt at once without that writ, and the plan's cost, rep and time follow.
- More than 25% over the plan's price stops and asks first, and an item only sold as a whole stack bigger than you
  need says so.
- Purchases that go to your mailbox count as yours straight away.
- **When you close the auction house** with the list done (everything bought or skipped), the route is rebuilt
  from what you actually bought. Leave with things still to buy and the route stays as planned until you come
  back and finish.

No need to open your writs: when a customer is your next stop, WritPath opens their writ from your bags and
accepts it, so your quest log only holds what you're about to hand in. It waits until you're out of combat and not
talking to anyone (`/writs accept` turns this off).

### Follow the guide

The guide window shows the next steps. The arrow leads you along the ground to the current one, on the way Shortest
Path Forever finds (its route line shows on the maps). It looks and stands just like Shortest Path Forever's own arrow:
the step's number, the distance, and "Stop 3 of 9" with the step's name; when you get there, the gold pin. Its arrow
steps aside while WritPath's leads, and is back for journeys of your own. To go somewhere that isn't a writ, plan a
journey in Shortest Path Forever (Shift-click the world map).

Scroll over the steps with the mouse wheel to see the rest of the route (or the finished steps); it jumps back to
the current step when that one is done.

- **Fly** steps finish when you take the flight. At that step's flight master, the flight map rings the stop to
  fly to in green. Tick **Auto-fly** at the bottom of the planner (or type `/writs autofly`) and talking to that
  flight master takes the flight for you. It only does this on the fly step itself, at the flight master the step
  names; hold Shift as you talk to choose your flight yourself.
- **Road crossings, docks and zeppelin towers** finish once you're within 200 yards. If you take another road and reach a later
  one first, the guide catches up.
- **Hearthstone / teleport** steps: routes use your Hearthstone (to where it's bound), a shaman's Astral Recall, a
  mage's city teleports (with Runes of Teleportation) and a druid's Teleport: Moonglade on the legs where they save
  the most time, as their cooldowns allow. WritPath learns your hearth's spot when you set it at an innkeeper or
  land from it; until then it uses your bind town's flight point. A mage teleport's landing spot is learned the
  first time you cast it; until then the planner allows a minute's walk from where you land to the flight master.
- **Customer** steps finish only when you hand the writ in. Talk to the customer and WritPath hands it in for you
  (`/writs accept` turns that off).
- **Learn the flight path** steps appear for any zone the route takes you to where you don't have its flight
  path, on your way in or right after the hand-in. They finish when you learn it ("New flight path discovered!") or open that flight master's map
  (tick its box to skip one you don't want). As soon as you enter a zone whose flight path
  you don't have, the guide says so at the top (with the flight master's spot), and learning one re-plans the
  rest of the trip.
- **Learn the flight path at X, then fly to Y**: routes also use your faction's flight paths you haven't learned
  yet. Riding up to one learns it, and you can take off from it straight away to any you have.
- The rest of the trip is worked out again from where you stand after each hand-in, whenever you gain a flight
  path, and when you enter a new zone. The order you're on is kept unless another is at
  least 90 seconds, and 5% of the trip left, quicker (chat only says so when the way ahead changes).
- If a step gets stuck, tick its box to skip it; untick it to undo that.

The footer under the guide shows the running plan's money: **cost** (what you actually paid once you've bought,
plus anything still to buy; the planned cost is shown next to it), **pouches** from turn-ins so far, and **net**.
The bag icon (**Report**) prints every turn-in's cost and pouch in chat, then your lifetime total: writs, rep earned, spent, net and cost per rep.

Every route is timed: when its last writ is in, chat compares your real travel time (and buying time) with
the planner's estimate. The clock stops while you stand still for more than a minute (a break, a fight, a chat),
but not while you wait for a boat or zeppelin. After three finished runs, the planner's minutes are scaled to your
pace (the median of your last five). Only runs timed by the current planner count, so a planner update that changes
its times starts your pace over.

**Clear** (the button in the planner, or the red X in the guide header) clears the route, the plan and its shopping
list after asking. What WritPath has learned stays.

### What WritPath learns as you play

- **Customer spots**: the map pin when you accept a writ, and your exact spot when you hand one in. Customers
  that were "zone only" become exact.
- **Zone crossings, boats and zeppelins** you ride, and **flight times** of flights you take.
- **Winding paths** (while you follow a writ route): when the way you rode to a border was much longer than a straight line (around mountains),
  its turns are saved. Once two of your rides agree, routes follow it, with a guide step at each turn
  (`/writs travel` shows how many it knows).
- **Your hearthstone's spot**, when you set it at an innkeeper or land from it, and where each mage city teleport
  lands, the first time you cast it.
- **Map roads**: WritPath ships the roads and trails of every outdoor zone, traced from the zone maps. The planner
  uses them to time a route and to choose between roads, flights and boats before Shortest Path Forever has measured
  the walk; on the ground, Shortest Path Forever's own roads lead. Route times use your own mount's speed once
  WritPath has seen you mounted.
- **Dangerous stretches**: on a route, WritPath notes the hostile mobs around you (from enemy nameplates, so turn
  those on) and the level of anyone who dies. A guide step warns in red when the way ahead has mobs 3 or more levels
  above you, elites at your level, "??" mobs, or deaths of players near your level, and routes go round those roads
  when they can. WritPath ships the mob levels other WritPath players have seen from the road (right by towns, only
  what your own faction saw counts: the other faction's guards show up as hostile), so you're warned on roads you haven't ridden yet; what you see yourself
  wins. Where nothing is known about the way, the zone's level range decides: a zone whose mobs start 3 or more
  levels above you gets the warning, and the stop's row in the plan gets a red "lvl 55-60 zone" chip.
- **Safe routing** (the planner's Safe box, or `/writs safe`; per character, off unless you tick it): a filter on top
  of Cheapest, Optimized and Fastest. Plans leave out customers with mobs more than 5 levels above you seen near
  them (where nobody has been, a zone whose mobs all start that far above you), writs you already have for such a
  customer stay off the route with the reason, and routes go round roads with such mobs wherever there's another way.
  Flights and boats are always fine. It uses the same mob levels as the warnings, so the more WritPath players ride a
  road, the better it knows it. Shortest Path Forever leads the last walk to each stop and doesn't know mob levels:
  the guide's red warning still tells you when that walk passes trouble.
- **Flight paths you know**, each time you open a flight master's map.

It starts from what ships with it (customer spots from community sources and QuestieDB, flight points and times
from RestedXP and Polestar, boats, roads traced from the zone maps, and trips other WritPath players recorded), and
what you learn always wins. [CREDITS.md](CREDITS.md) lists every source.

### Slash commands

Most things are buttons: the minimap button (shift-click it for the Discord link), and on the guide
window's header Plan (map), Report (bag), Discord (its logo) and Clear (red X). The commands that are left (`/writs help` lists them in game):

| Command | What it does |
|---|---|
| `/writs` | Show or hide the guide window |
| `/writs plan` | Open the planner (writs for a rep target, or Merchant's Favor) |
| `/writs done` | How many writs of each tier you've handed in, the rep the rest would give, and the ones still to do |
| `/writs runs` | Your last runs: the planner's time estimate against your real travel and buying time |
| `/writs accept` | Turn off (or back on) opening and accepting writs for you, handing them in at their customer, and handing Sealed crates in at the camp |
| `/writs autofly` | Turn on (or off) taking the guide's flight when you talk to its flight master (the planner's Auto-fly box) |
| `/writs hearth` | Turn off (or back on) using your Hearthstone in plans, for this character (the planner's Hearth box) |
| `/writs safe` | Turn on (or off) Safe routing for this character: no customers or roads with mobs more than 5 levels above you (the planner's Safe box) |
| `/writs travel` | Which flight paths, roads and ships WritPath knows (when a route walks everywhere) |
| `/writs leg` | Why the way to the next customer looks the way it does (to report a bad route) |
| `/writs discord` | The WritPath Discord's invite link, selected so Ctrl+C copies it |
| `/writs mail` | Turns mailbox stops off (and back on). With them on, a route whose writs and items don't fit in your bags stops at mailboxes on the way |
| `/writs export` | Your learned roads, customer spots, route timings and what happened on your last routes as text, selected for Ctrl+C, to paste in the Discord's #share-your-data |
| `/writs share` | Turn off (or back on) sharing what you learn with WritPath's author (see below) |
| `/writs help` | This list, in game |

### Troubleshooting

- **The route walks everywhere**: run `/writs travel`. If flight paths are missing or "not placed", open a flight
  master's map and plan again.
- **"No AH price"** or writs missing from plans: press **Scan** in the WritPath Scanner panel at the auction house; the planner says why the rest are left out.
- **The Writ shopping panel doesn't open**: it only opens while a running plan still has something to buy.
- **A customer's spot is wrong**: accept the writ (its map pin corrects it) or hand it in (your spot is saved).

## Sharing what you learn

WritPath players help each other's routes get better. What your copy learns while travelling (road crossings you
rode, winding paths, boat and zeppelin trips, flight times, writ customers' spots from your hand-ins and from the
map pins of writs you open, and trouble spots on your writ routes: high-level mobs and deaths) is passed from player to player until it reaches the author, who checks
it and ships the good parts to everyone in later versions.

- **Anonymous:** your records travel under a random id your copy makes once, never under your character's name. No
  gold, items or anything else about your character is sent.
- **Player to player:** every half hour your copy asks the WritPath players it can reach (guild, party or raid,
  instance group, online in-game friends) for what they have, and keeps it to pass on when asked. Records are checked
  before they're kept, and anything malformed is dropped.
- **Limited:** what's passed on to others is at most 40 hidden messages at a time, at most once every 15 minutes per
  player and to at most 4 players in 10 minutes, sent at the pace most addons keep to. Your copy keeps at most 5,000
  records from others, each for 3 weeks, and accepts at most 2,000 a day from any one player.

**Not reaching anyone?** If you play alone or few WritPath players are around you, type `/writs export`: it shows the same
records (yours, and what others passed on to you, still under random ids) selected for Ctrl+C. Paste them in the
WritPath Discord's #share-your-data channel; a long paste becomes a file, which is fine.
It also holds your finished routes, timed stop by stop against the planner's estimate, so slow legs can be found and
fixed. For your last 5 routes, and the one you're on, it also has what happened along the way: your WritPath and Shortest
Path Forever versions and settings, faction, class and level, the flight paths you know, each time the route changed and
why, each guide step, the way WritPath and Shortest Path Forever would have gone and how long each stretch took you, sharp turns of the arrow, where you rode (a point about every 10 seconds) and time spent in combat,
dead, flying or waiting for ships. That shows why a route went wrong. The channel is public, so others can see it; there
are no character names, gold, items or chat in it. All of this is only in the export, never passed on in game.

`/writs share` turns all of this off (and back on).

## License

[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) (see [LICENSE](LICENSE)): free to use, share and change with credit, not for commercial use, and changed versions must use the same license. Versions before 1.14.3 were MIT. Data sources are credited in [CREDITS.md](CREDITS.md).
