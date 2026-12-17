-- Travel data recorded in game by WritPath players and shipped with WritPath (2026-11-15).
-- Only trips taken in game go here; nothing is copied from another addon. What you learn in your own game
-- always wins over this file.
-- A map that is a whole continent (1414 Kalimdor, 1415 Eastern Kingdoms) means the spot was recorded at sea;
-- WritPath finds the zone itself.
WritPath_Data = {
  -- ships: { from zone, x, y (the dock), to zone, tx, ty (where you land) }
  transports = {
    -- the Riverglades boat, both ways: Powderfuse Port (Riverglades) <-> Steamwheedle Port (Tanaris)
    { from = 2548, x = 80.5, y = 55.0, to = 1414, tx = 60.7, ty = 79.4 },
    { from = 1446, x = 68.5, y = 23.3, to = 1415, tx = 62.6, ty = 66.7 },
    -- (No zeppelins here: an Orgrimmar -> Badlands one was a summon, removed 2026-11-17, and a Thunder Bluff ->
    -- Undercity one was a portal, removed 2026-11-21. Neither exists.)
  },
  -- zone pairs with no road between them on Forever (later versions of the game added one): imported or guide
  -- data that says otherwise is ignored, unless you ride across yourself
  noRoad = {
    { 1433, 1435 },   -- Redridge Mountains / Swamp of Sorrows: only the mountain path below (2026-11-16)
    { 1427, 1432, "H" },   -- Searing Gorge / Loch Modan: a locked gate, its key is an Alliance quest (2026-11-28)
    -- Mount Hyjal (Forever): the only way in on foot is Darkwhisper Gorge, from Winterspring. A route walked in from
    -- Azshara over the mountains (CurseForge comment, 2026-12-07)
    { 1447, 2482 }, { 1448, 2482 }, { 1440, 2482 }, { 1450, 2482 },
  },
  -- paths that wind through mountains: waypoints on the "from" zone's map, in order, then the crossing
  paths = {
    -- Redridge Mountains -> Swamp of Sorrows (player, 2026-11-16): 77.1, 33.5, then 64.6, 24.2, then over at 94.3, 59.4
    { from = 1433, to = 1435, via = { { 77.1, 33.5 }, { 64.6, 24.2 } }, x = 94.3, y = 59.4 },
  },
  -- road crossings ridden: { from zone, to zone, x, y } (the spot on the zone you leave)
  crossings = {
    { from = 1413, to = 1441, x = 47.7, y = 95.4 },   -- The Barrens -> Thousand Needles
    { from = 1441, to = 1413, x = 40.3, y = 29.6 },   -- Thousand Needles -> The Barrens
    { from = 1456, to = 1412, x = 40.6, y = 12.1 },   -- Thunder Bluff -> Mulgore (lift)
    { from = 1412, to = 1456, x = 39.8, y = 29.2 },   -- Mulgore -> Thunder Bluff (lift)
    { from = 1458, to = 1420, x = 66.3, y = 0.8 },    -- Undercity -> Tirisfal Glades
    { from = 1431, to = 1434, x = 44.8, y = 84.6 },   -- Duskwood -> Stranglethorn Vale (the road south)
    { from = 1452, to = 2482, x = 50.3, y = 83.0 },   -- Winterspring -> Mount Hyjal (Darkwhisper Gorge; a player's export, 2026-12-07)
    -- without these, a fresh install only knew Deadwind Pass by way of Swamp of Sorrows, and a route from
    -- Stranglethorn went straight over the mountains into it (bug report, 2026-11-24)
    { from = 1431, to = 1430, x = 90.5, y = 41.0 },   -- Duskwood -> Deadwind Pass (the road east from Darkshire)
    { from = 1431, to = 1433, x = 94.2, y = 10.4 },   -- Duskwood -> Redridge Mountains (the road north-east)
    -- the road north out of Ashenvale into southern Felwood (the Emerald Sanctuary): missing, so a route from
    -- Splintertree went round by Astranaar and Darkshore, 990 s for a 394 s ride. The spot is where Shortest Path
    -- Forever's ground path crosses the border (2026-11-25)
    { from = 1440, to = 1448, x = 55.6, y = 33.0 },   -- Ashenvale -> Felwood
    { from = 1448, to = 1440, x = 55.5, y = 94.6 },   -- Felwood -> Ashenvale
    -- the Horde's way from Searing Gorge to Loch Modan is round by the Badlands (ridden by 2+ players, 2026-11-28)
    { from = 1418, to = 1432, x = 49.1, y = 6.9 },    -- Badlands -> Loch Modan
    { from = 1432, to = 1418, x = 47.2, y = 82.0 },   -- Loch Modan -> Badlands
  },
  -- flight times in seconds between flight points (taxi node ids), either direction
  flights = {
    { 40, 30, 87 }, { 23, 22, 224 }, { 11, 21, 336 },
    -- Forever's own flight points, missing from RestedXP's and Polestar's lists (timed in game, 2026-12-06):
    -- 3203 Rog'mar (Riverglades), 3242 Tainted Foothills and 559 Summit of Eternity (Mount Hyjal)
    { 11, 3203, 582 }, { 13, 3203, 443 }, { 21, 3203, 128 }, { 56, 3203, 154 },
    { 23, 3242, 309 }, { 25, 3242, 379 }, { 44, 3242, 161 }, { 53, 3242, 80 },
    { 23, 559, 346 }, { 53, 559, 116 }, { 559, 3242, 37 },
    { 52, 3242, 80 },   -- Alliance Everlook: the same short hop as the Horde's, their flight masters stand side by side
  },
  -- where every flight master stands (QuestieDB's WoW Forever data, GPL-3.0: facts only, 2026-11-16):
  -- { zone, x, y, faction (H, A or AH) }. A safety net for placing the flight points you know.
  flightMasters = {
    { 1413, 44.5, 59.1, "H" },   -- Omusa Thunderhorn, Wind Rider Master
    { 1413, 63.1, 37.2, "AH" },   -- Bragok, Flight Master
    { 1417, 45.7, 46.1, "A" },   -- Cedrik Prose, Gryphon Master
    { 1417, 73.0, 32.7, "H" },   -- Urda, Wind Rider Master
    { 1418, 4.0, 44.8, "H" },   -- Gorrik, Wind Rider Master
    { 1419, 65.5, 24.3, "A" },   -- Alexandra Constantine, Gryphon Master
    { 1421, 45.6, 42.6, "H" },   -- Karos Razok, Bat Handler
    { 1422, 42.9, 85.1, "A" },   -- Bibilfaz Featherwhistle, Gryphon Master
    { 1423, 70.5, 47.5, "H" },   -- Georgia, Bat Handler
    { 1423, 71.8, 49.6, "A" },   -- Khaelyn Steelwing, Gryphon Master
    { 1424, 49.3, 52.3, "A" },   -- Darla Harris, Gryphon Master
    { 1424, 60.1, 18.6, "H" },   -- Zarise, Bat Handler
    { 1425, 11.1, 46.1, "A" },   -- Guthrum Thunderfist, Gryphon Master
    { 1425, 81.7, 81.8, "H" },   -- Gorkas, Wind Rider Master
    { 1427, 34.8, 30.9, "H" },   -- Grisha, Wind Rider Master
    { 1427, 37.9, 30.9, "A" },   -- Lanie Reed, Gryphon Master
    { 1428, 65.7, 24.2, "H" },   -- Vahgruk, Wind Rider Master
    { 1428, 84.3, 68.3, "A" },   -- Borgus Stoutarm, Gryphon Master
    { 1431, 77.5, 44.3, "A" },   -- Felicia Maline, Gryphon Master
    { 1432, 33.9, 51.0, "A" },   -- Thorgrum Borrelson, Gryphon Master
    { 1434, 26.9, 77.1, "H" },   -- Gringer, Wind Rider Master
    { 1434, 27.5, 77.8, "A" },   -- Gyll, Gryphon Master
    { 1434, 32.5, 29.4, "H" },   -- Thysta, Wind Rider Master
    { 1435, 46.1, 54.8, "H" },   -- Breyk, Wind Rider Master
    { 1436, 56.5, 52.6, "A" },   -- Thor, Gryphon Master
    { 1437, 9.5, 59.7, "A" },   -- Shellei Brondir, Gryphon Master
    { 1438, 58.4, 94.0, "A" },   -- Vesprystus, Hippogryph Master
    { 1439, 36.3, 45.6, "A" },   -- Caylais Moonfeather, Hippogryph Master
    { 1440, 12.2, 33.8, "H" },   -- Andruk, Wind Rider Master
    { 1440, 34.4, 48.0, "A" },   -- Daelyshia, Hippogryph Master
    { 1440, 73.2, 61.6, "H" },   -- Vhulgra, Wind Rider Master
    { 1441, 45.1, 49.1, "H" },   -- Nyse, Wind Rider Master
    { 1442, 36.4, 7.2, "A" },   -- Teloren, Hippogryph Master
    { 1442, 45.1, 59.8, "H" },   -- Tharm, Wind Rider Master
    { 1443, 21.6, 74.1, "H" },   -- Thalon, Wind Rider Master
    { 1443, 64.7, 10.5, "A" },   -- Baritanas Skyriver, Hippogryph Master
    { 1444, 30.2, 0.0, "A" },   -- Fyldren Moonfeather, Hippogryph Master
    { 1444, 75.5, 44.4, "H" },   -- Shyn, Wind Rider Master
    { 1445, 35.6, 31.9, "H" },   -- Shardi, Wind Rider Master
    { 1445, 67.5, 51.3, "A" },   -- Baldruc, Gryphon Master
    { 1446, 51.0, 29.3, "A" },   -- Bera Stonehammer, Gryphon Master
    { 1446, 51.6, 25.4, "H" },   -- Bulkrek Ragefist, Wind Rider Master
    { 1447, 11.9, 77.6, "A" },   -- Jarrodenus, Hippogryph Master
    { 1447, 22.0, 49.6, "H" },   -- Kroum, Wind Rider Master
    { 1448, 34.4, 54.0, "H" },   -- Brakkar, Wind Rider Master
    { 1448, 62.5, 24.2, "A" },   -- Mishellena, Hippogryph Master
    { 1449, 45.2, 5.8, "AH" },   -- Gryfe, Flight Master
    { 1450, 32.1, 66.3, "H" },   -- Faustron, Wind Rider Master
    { 1450, 44.1, 45.2, "D" },   -- Silva Fil'naveth, Darnassus Flight Master (druids only)
    { 1450, 44.3, 45.9, "D" },   -- Bunthen Plainswind, Thunder Bluff Flight Master (druids only)
    { 1450, 48.1, 67.3, "A" },   -- Sindrayl, Hippogryph Master
    { 1451, 48.7, 36.7, "H" },   -- Runk Windtamer, Wind Rider Master
    { 1451, 50.6, 34.5, "A" },   -- Cloud Skydancer, Hippogryph Master
    { 1452, 60.5, 36.3, "H" },   -- Yugrek, Wind Rider Master
    { 1452, 62.3, 36.6, "A" },   -- Maethrya, Hippogryph Master
    { 1453, 71.3, 72.2, "A" },   -- Dungar Longdrink, Gryphon Master
    { 1454, 45.1, 63.9, "H" },   -- Doras, Wind Rider Master
    { 1456, 47.0, 49.8, "H" },   -- Tal, Wind Rider Master
  },
  -- mailboxes: { zone, x, y, faction, town } (1.22.0). Their spots are from the classic-db game object list as Shortest
  -- Path Forever's data/Services.lua gives it (GPL-3.0; only these facts were used), turned into zone coordinates;
  -- factions and towns filled in by hand. Ones you open that aren't here are learned (Mail.lua).
  mailboxes = {
    { 1455, 71.3, 72.2, "A", "Ironforge" },
    { 1455, 20.9, 52.4, "A", "Ironforge" },
    { 1455, 72.3, 49.1, "A", "Ironforge" },
    { 1455, 33.2, 64.6, "A", "Ironforge" },
    { 1426, 47.0, 52.6, "A", "Kharanos" },
    { 1418, 3.8, 47.3, "H", "Kargath" },
    { 1432, 34.8, 47.7, "A", "Thelsamar" },
    { 1419, 64.0, 19.2, "A", "Nethergarde Keep" },
    { 1437, 10.8, 59.7, "A", "Menethil Harbor" },
    { 1431, 73.7, 46.1, "A", "Darkshire" },
    { 1417, 73.8, 33.1, "H", "Hammerfall" },
    { 1434, 32.5, 28.6, "H", "Grom'gol" },
    { 1434, 27.3, 77.4, "AH", "Booty Bay" },
    { 1434, 26.7, 76.4, "AH", "Booty Bay" },
    { 1424, 62.4, 19.7, "H", "Tarren Mill" },
    { 1424, 50.4, 58.7, "A", "Southshore" },
    { 1435, 45.4, 55.1, "H", "Stonard" },
    { 1436, 53.1, 53.3, "A", "Sentinel Hill" },
    { 1421, 43.4, 41.5, "H", "The Sepulcher" },
    { 1433, 21.3, 46.5, "A", "Lakeshire" },
    { 1453, 36.8, 69.2, "A", "Stormwind" },
    { 1453, 74.5, 55.4, "A", "Stormwind" },
    { 1453, 50.6, 89.8, "A", "Stormwind" },
    { 1453, 61.6, 76.1, "A", "Stormwind" },
    { 1420, 61.5, 53.1, "H", "Brill" },
    { 1458, 68.2, 38.3, "H", "Undercity" },
    { 1423, 71.2, 48.9, "AH", "Light's Hope Chapel" },
    { 1425, 14.0, 45.7, "A", "Aerie Peak" },
    { 1425, 78.8, 80.5, "H", "Revantusk Village" },
    { 1429, 42.9, 65.5, "A", "Goldshire" },
    { 1446, 52.3, 27.8, "AH", "Gadgetzan" },
    { 1413, 52.0, 30.4, "H", "The Crossroads" },
    { 1413, 62.2, 39.2, "AH", "Ratchet" },
    { 1413, 45.1, 58.7, "H", "Camp Taurajo" },
    { 1411, 51.9, 42.1, "H", "Razor Hill" },
    { 1445, 66.0, 45.3, "A", "Theramore" },
    { 1412, 46.2, 63.5, "H", "Bloodhoof Village" },
    { 1456, 45.3, 59.4, "H", "Thunder Bluff" },
    { 1454, 62.3, 40.5, "H", "Orgrimmar" },
    { 1454, 50.7, 70.3, "H", "Orgrimmar" },
    { 1443, 24.8, 68.8, "H", "Shadowprey Village" },
    { 1443, 65.4, 6.8, "A", "Nijel's Point" },
    { 1441, 45.9, 51.1, "H", "Freewind Post" },
    { 1442, 48.0, 61.1, "H", "Sun Rock Retreat" },
    { 1442, 36.0, 7.2, "A", "Stonetalon Peak" },
    { 1440, 36.3, 50.2, "A", "Astranaar" },
    { 1440, 73.6, 60.9, "H", "Splintertree Post" },
    { 1439, 37.3, 43.7, "A", "Auberdine" },
    -- (1.23.13) no mailbox at Bloodvenom Post in Forever, though classic-db lists one there (checked in game)
    { 1452, 61.3, 38.6, "AH", "Everlook" },
    { 1451, 51.8, 38.0, "AH", "Cenarion Hold" },
    { 1438, 56.1, 58.4, "A", "Dolanaar" },
    { 1457, 41.6, 41.8, "A", "Darnassus" },
    { 1457, 67.2, 16.4, "A", "Darnassus" },
    { 1444, 31.3, 43.8, "A", "Feathermoon Stronghold" },
    { 1444, 74.9, 44.0, "H", "Camp Mojache" },
  },
  -- places reached by an NPC's teleport, not on foot (customers name theirs: lift = "xylem" in WritDB.lua): where to
  -- talk to whom, the spot it takes you to, and who takes you down. Azshara: the tower of Archmage Xylem and Rayan
  -- Dawnrisen stands on a cliff nobody can walk up (warcraft.wiki.gg: Sanath Lim-yo, "Meeting with the Master",
  -- Nyrill; 2026-11-30, not yet confirmed on Forever)
  lifts = {
    xylem = { map = 1447, x = 28.1, y = 50.1, npc = "Sanath Lim-yo", topX = 29.6, topY = 40.2, down = "Nyrill",
              what = "Archmage Xylem's tower", level = 45 },
  },
  -- every flight point, by the game's taxi node id: { zone, x, y, faction, name as the flight map shows it }.
  -- Flight points never move, so WritPath always takes their spot from here; your game only says which you know.
  -- Built 2026-11-16 from RestedXP's node list (ids, names, factions) and QuestieDB's flight masters (spots),
  -- with city flight masters and a few QuestieDB lacks filled in by hand.
  flightNodes = {
    [2] = { 1453, 71.3, 72.2, "A", "Stormwind, Elwynn" },   -- Dungar Longdrink
    [4] = { 1436, 56.5, 52.6, "A", "Sentinel Hill, Westfall" },   -- Thor
    [5] = { 1433, 30.6, 59.4, "A", "Lakeshire, Redridge" },   -- Ariena Stormfeather
    [6] = { 1455, 55.5, 47.8, "A", "Ironforge, Dun Morogh" },   -- Gryth Thurden
    [7] = { 1437, 9.5, 59.7, "A", "Menethil Harbor, Wetlands" },   -- Shellei Brondir
    [8] = { 1432, 33.9, 51.0, "A", "Thelsamar, Loch Modan" },   -- Thorgrum Borrelson
    [10] = { 1421, 45.6, 42.6, "H", "The Sepulcher, Silverpine Forest" },   -- Karos Razok
    [11] = { 1458, 63.2, 48.6, "H", "Undercity, Tirisfal" },   -- Michael Garrett
    [12] = { 1431, 77.5, 44.3, "A", "Darkshire, Duskwood" },   -- Felicia Maline
    [13] = { 1424, 60.1, 18.6, "H", "Tarren Mill, Hillsbrad" },   -- Zarise
    [14] = { 1424, 49.3, 52.3, "A", "Southshore, Hillsbrad" },   -- Darla Harris
    [16] = { 1417, 45.7, 46.1, "A", "Refuge Pointe, Arathi" },   -- Cedrik Prose
    [17] = { 1417, 73.0, 32.7, "H", "Hammerfall, Arathi" },   -- Urda
    [18] = { 1434, 26.9, 77.1, "H", "Booty Bay, Stranglethorn" },   -- Gringer
    [19] = { 1434, 27.5, 77.8, "A", "Booty Bay, Stranglethorn" },   -- Gyll
    [20] = { 1434, 32.5, 29.4, "H", "Grom'gol, Stranglethorn" },   -- Thysta
    [21] = { 1418, 4.0, 44.8, "H", "Kargath, Badlands" },   -- Gorrik
    [22] = { 1456, 47.0, 49.8, "H", "Thunder Bluff, Mulgore" },   -- Tal
    [23] = { 1454, 45.1, 63.9, "H", "Orgrimmar, Durotar" },   -- Doras
    [25] = { 1413, 51.5, 30.3, "H", "Crossroads, The Barrens" },   -- Devrak
    [26] = { 1439, 36.3, 45.6, "A", "Auberdine, Darkshore" },   -- Caylais Moonfeather
    [27] = { 1438, 58.4, 94.0, "A", "Rut'theran Village, Teldrassil" },   -- Vesprystus
    [28] = { 1440, 34.4, 48.0, "A", "Astranaar, Ashenvale" },   -- Daelyshia
    [29] = { 1442, 45.1, 59.8, "H", "Sun Rock Retreat, Stonetalon Mountains" },   -- Tharm
    [30] = { 1441, 45.1, 49.1, "H", "Freewind Post, Thousand Needles" },   -- Nyse
    [31] = { 1444, 89.5, 45.8, "A", "Thalanaar, Feralas" },   -- Thyssiana
    [32] = { 1445, 67.5, 51.3, "A", "Theramore, Dustwallow Marsh" },   -- Baldruc
    [33] = { 1442, 36.4, 7.2, "A", "Stonetalon Peak, Stonetalon Mountains" },   -- Teloren
    [37] = { 1443, 64.7, 10.5, "A", "Nijel's Point, Desolace" },   -- Baritanas Skyriver
    [38] = { 1443, 21.6, 74.1, "H", "Shadowprey Village, Desolace" },   -- Thalon
    [39] = { 1446, 51.0, 29.3, "A", "Gadgetzan, Tanaris" },   -- Bera Stonehammer
    [40] = { 1446, 51.6, 25.4, "H", "Gadgetzan, Tanaris" },   -- Bulkrek Ragefist
    [41] = { 1444, 30.2, 43.2, "A", "Feathermoon, Feralas" },   -- Fyldren Moonfeather
    [42] = { 1444, 75.5, 44.4, "H", "Camp Mojache, Feralas" },   -- Shyn
    [43] = { 1425, 11.1, 46.1, "A", "Aerie Peak, The Hinterlands" },   -- Guthrum Thunderfist
    [44] = { 1447, 22.0, 49.6, "H", "Valormok, Azshara" },   -- Kroum
    [45] = { 1419, 65.5, 24.3, "A", "Nethergarde Keep, Blasted Lands" },   -- Alexandra Constantine
    [48] = { 1448, 34.4, 54.0, "H", "Bloodvenom Post, Felwood" },   -- Brakkar
    [49] = { 1450, 48.1, 67.3, "A", "Nighthaven, Moonglade" },   -- Sindrayl
    [52] = { 1452, 62.3, 36.6, "A", "Everlook, Winterspring" },   -- Maethrya
    [53] = { 1452, 60.5, 36.3, "H", "Everlook, Winterspring" },   -- Yugrek
    [55] = { 1445, 35.6, 31.9, "H", "Brackenwall Village, Dustwallow Marsh" },   -- Shardi
    [56] = { 1435, 46.1, 54.8, "H", "Stonard, Swamp of Sorrows" },   -- Breyk
    [58] = { 1440, 12.2, 33.8, "H", "Zoram'gar Outpost, Ashenvale" },   -- Andruk
    [61] = { 1440, 73.2, 61.6, "H", "Splintertree Post, Ashenvale" },   -- Vhulgra
    [64] = { 1447, 11.9, 77.6, "A", "Talrendis Point, Azshara" },   -- Jarrodenus
    [65] = { 1448, 62.5, 24.2, "A", "Talonbranch Glade, Felwood" },   -- Mishellena
    [66] = { 1422, 42.9, 85.1, "A", "Chillwind Camp, Western Plaguelands" },   -- Bibilfaz Featherwhistle
    [67] = { 1423, 71.8, 49.6, "A", "Light's Hope Chapel, Eastern Plaguelands" },   -- Khaelyn Steelwing
    [68] = { 1423, 70.5, 47.5, "H", "Light's Hope Chapel, Eastern Plaguelands" },   -- Georgia
    [69] = { 1450, 32.1, 66.3, "H", "Nighthaven, Moonglade" },   -- Faustron (Bunthen Plainswind at 44.3, 45.9 flies druids only; fixed 2026-11-17)
    [70] = { 1428, 65.7, 24.2, "H", "Flame Crest, Burning Steppes" },   -- Vahgruk
    [71] = { 1428, 84.3, 68.3, "A", "Morgan's Vigil, Burning Steppes" },   -- Borgus Stoutarm
    [72] = { 1451, 48.7, 36.7, "H", "Cenarion Hold, Silithus" },   -- Runk Windtamer
    [73] = { 1451, 50.6, 34.5, "A", "Cenarion Hold, Silithus" },   -- Cloud Skydancer
    [74] = { 1427, 37.9, 30.9, "A", "Thorium Point, Searing Gorge" },   -- Lanie Reed
    [75] = { 1427, 34.8, 30.9, "H", "Thorium Point, Searing Gorge" },   -- Grisha
    [76] = { 1425, 81.7, 81.8, "H", "Revantusk Village, The Hinterlands" },   -- Gorkas
    [77] = { 1413, 44.5, 59.1, "H", "Camp Taurajo, The Barrens" },   -- Omusa Thunderhorn
    [79] = { 1449, 45.2, 5.8, "AH", "Marshal's Refuge, Un'Goro Crater" },   -- Gryfe
    [80] = { 1413, 63.1, 37.2, "AH", "Ratchet, The Barrens" },   -- Bragok
    [3203] = { 2548, 59.6, 45.1, "H", "Rog'mar, Riverglades" },   -- Grakna (Forever); spot from the player 2026-11-16 (57.9, 44.8 was the innkeeper)
    [3276] = { 2548, 60.6, 81.6, "A", "Farholde Keep, Riverglades" },
    [3242] = { 2482, 55.1, 82.5, "AH", "Tainted Foothills, Mount Hyjal" },   -- (Forever); spot from the player's flight map 2026-12-07
    [559] = { 2482, 68.6, 44.1, "AH", "Summit of Eternity, Mount Hyjal" },   -- (Forever); spot from the player's flight map 2026-12-07   -- (Forever); spot from deanyo's flight map 2026-11-18
  },
}
