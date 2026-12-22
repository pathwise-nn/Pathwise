-- Pathwise's own route fixes, applied by tools/port/polestar.lua after it
-- converts a route. They are ours: each one is checked against Pathwise's
-- data (QuestieDB) or in game, says why, and is written in our own words.
-- Other guides' changes can be a lead for a fix, never its source: their
-- text and positions are not copied here.
--
-- FIXES[route id] = { fix, ... }. A goal is named { verb, quest } (verb "*"
-- for every goal of that quest). Each fix has a `why` and one of:
--   drop = goal                 remove the goal(s) from the route
--   move = goal, after = goal   move a goal to just after another goal
--                               (into that goal's step); `before` likewise
--   add = { goal, ... }, after = goal  new goals just after another goal
--                               (or `before`), into that goal's step
--   when = goal, k = "turnedin" | "onquest", q = quest
--                               the step holding `goal` shows only then
--   optional = goal             the goal(s) no longer hold the step
--   at = goal, place = { map, x, y }   where the goal leads; take the
--                               numbers from the data (Quests.Giver and the
--                               like), never from another guide
--   step = "title", note = "..."       a step's note, in our words
--   open = goal                 the goal(s) for every race and class (and a
--                               step that holds only them)
--   levels = { min, max }       the route's level range
--   reagent = goal, item = id, count = n   how many of an item each craft
--                               takes (from the client's SpellReagents)
--   total = goal, count = n     how many of an item a "have" goal asks for
-- A fix that no longer finds its goal or step stops the build, so a fix
-- never rots silently when the routes change.

local FIXES = {
	-- Sentinel's Sabatons: the converted route said 20 Thorium Bars each.
	["forever/professions/blacksmithing"] = {
		{ why = "the client's SpellReagents (build 1.60.1.71542): 12 Thorium Bars, not 20",
			reagent = { "craft", 1252311 }, item = 12359, count = 12 },
		{ why = "26 Sentinel's Sabatons at 12 bars and 51 Huge Thorium Battleaxes at 40",
			total = { "have", 12359 }, count = 2352 },
	},
	-- Ursangous's Paw, Sharptalon's Claw and Shadumbra's Head start quests
	-- (23, 2, 24) that need The Ashenvale Hunt (6383) handed in (the data's
	-- prerequisite); a player reported the trophies did not drop without it.
	-- This route never offered 6383 (only the Stonetalon route does), so a
	-- player who skipped that route hunted for nothing.
	["forever/horde/07-ashenvale"] = {
		{ why = "the hunts wait for The Ashenvale Hunt", when = { "have", 16303 }, k = "turnedin", q = 6383 },
		{ why = "the hunts wait for The Ashenvale Hunt", when = { "have", 16305 }, k = "turnedin", q = 6383 },
		{ why = "the hunts wait for The Ashenvale Hunt", when = { "have", 16304 }, k = "turnedin", q = 6383 },
		{ why = "Senani gives The Ashenvale Hunt on the first Splintertree stop (hidden once done)",
			add = { { "accept", 6383, at = { 1440, 73.78, 61.46 }, who = "Senani Thunderheart" },
				{ "turnin", 6383, at = { 1440, 73.78, 61.46 }, who = "Senani Thunderheart" } },
			before = { "turnin", 23 } },
		-- The Assassination Note (12564) drops only from the Galak Messenger
		-- (10617, the data's one source), who can be missed; Protect Kanati
		-- Greycloud already waits for the plot (its prerequisite, 4881).
		{ why = "the Galak Messenger's note can be missed", optional = { "have", 12564 } },
		{ why = "the plot needs the note", optional = { "accept", 4881 } },
		{ why = "Dizzywig's letter rides to Ratchet (see the Arathi route)",
			add = { { "accept", 1111, at = { 1441, 77.79, 77.27 }, who = "Kravel Koalbeard", optional = true },
				{ "note", "Wharfmaster Dizzywig is a letter for Ratchet: keep it until the guide flies there, after the Badlands." } },
			after = { "accept", 1106 } },
		{ why = "Goblin Sponsorship: Pozzik's word for Gazlowe in Ratchet (see the Arathi route)",
			add = { { "accept", 1178, at = { 1441, 80.18, 75.88 }, who = "Pozzik", optional = true } },
			after = { "turnin", 1176 } },
		-- Tideress drops the Befouled Water Globe only with Stonetalon
		-- Standstill (25) taken (players' reports, via Polestar); the route
		-- meets her before Splintertree, where 25 is given. The first visit
		-- does not hold; the Mystral Lake trip for 25 passes her again.
		{ why = "Tideress's globe needs Stonetalon Standstill taken", optional = { "have", 16408 } },
		{ why = "Tideress's globe needs Stonetalon Standstill taken", optional = { "accept", 1918 } },
		{ why = "Tideress again, on the Mystral Lake trip for Stonetalon Standstill",
			add = { { "have", 16408, 1, at = { 1440, 46, 70 }, name = "Befouled Water Globe", optional = true },
				{ "accept", 1918, optional = true } },
			after = { "complete", 25 } },
		-- A globe found on that second trip went nowhere: the route hands
		-- The Befouled Element in (and takes Je'neu of the Earthen Ring, 824,
		-- its follow-up, from the same Mastok Wrilehiss) only on the first
		-- Splintertree stop. The hearth back to Splintertree passes Mastok
		-- again; once done, these show as done.
		{ why = "a globe from the second Mystral Lake trip, handed in at Splintertree",
			add = { { "turnin", 1918, at = { 1440, 73.67, 60 }, who = "Mastok Wrilehiss", optional = true },
				{ "accept", 824, at = { 1440, 73.67, 60 }, who = "Mastok Wrilehiss", optional = true } },
			after = { "turnin", 25 } },
	},
	-- The Apes of Un'Goro (4289) has no prerequisite and opens at 47 (the
	-- data), so Torwa gives it on the first visit; the route came back to
	-- him for it alone (tools/routes/efficiency.lua: a comeback stop).
	["forever/alliance/40-50/07-un-goro-crater"] = {
		{ why = "take The Apes of Un'Goro on the first visit to Torwa", move = { "accept", 4289 }, after = { "turnin", 4291 } },
	},
	-- Lightforge Ingots (526) needs Lightforge Iron (321) handed in (the data's
	-- prerequisite), which comes on the 30-40 Ashenvale route, after this one:
	-- here it is never offered.
	-- Wharfmaster Dizzywig (1111): Kravel Koalbeard at the Mirage Raceway
	-- sends a letter to Ratchet's dock (the data: start 4452, end 3453). The
	-- route stands by Kravel at the raceway and flies to Ratchet before
	-- Dustwallow Marsh: about 1,400 XP for no detour (a player's Insights
	-- numbers, issue 92). Its follow-up goes back to the raceway: left.
	["forever/horde/30-40/03-arathi-highlands"] = {
		{ why = "Dizzywig's letter, carried from the Mirage Raceway",
			add = { { "turnin", 1111, at = { 1413, 63.35, 38.45 }, who = "Wharfmaster Dizzywig", optional = true },
				{ "note", "Wharfmaster Dizzywig's next task, Parts for Kravel, goes back to the Shimmering Flats: leave it." } },
			after = { "have", 3713 } },
		{ why = "Goblin Sponsorship: Gazlowe sends you on to Booty Bay (see the Stranglethorn 40-50 route)",
			add = { { "turnin", 1178, at = { 1413, 62.68, 36.23 }, who = "Gazlowe", optional = true },
				{ "accept", 1180, at = { 1413, 62.68, 36.23 }, who = "Gazlowe", optional = true } },
			after = { "turnin", 1111 } },
	},
	-- Letters and errands on the way: quests with nothing to do but carry a
	-- word, from a person the route stands by to one it reaches later, for
	-- anyone of the faction, the prerequisite handed in by then (the data:
	-- start and end NPCs, prerequisites, no objectives). Found with
	-- tools/routes/audit.lua --free; each is optional.
	["forever/horde/40-50/01-stranglethorn-vale"] = {
		{ why = "Goblin Sponsorship, carried from Ratchet: Lozgil, then Baron Revilgaz",
			add = { { "turnin", 1180, at = { 1434, 26.35, 73.56 }, who = "Wharfmaster Lozgil", optional = true },
				{ "accept", 1181, at = { 1434, 26.35, 73.56 }, who = "Wharfmaster Lozgil", optional = true },
				{ "turnin", 1181, at = { 1434, 27.23, 76.87 }, who = "Baron Revilgaz", optional = true },
				{ "note", "Baron Revilgaz's next Goblin Sponsorship wants blueprints from the Venture Co.: leave it." } },
			after = { "turnin", 617 } },
		-- Anything of Value (97328, Forever's): the supplies that start it lie
		-- in the Ruins of Zul'Kunda, where the route already goes for the
		-- Bloodscalp heads, and Wharfmaster Lozgil takes the haul in Booty
		-- Bay (the data). A player's Insights log (issue 114) did it in 34
		-- minutes at level 41.
		{ why = "Anything of Value, picked up at Zul'Kunda",
			add = { { "accept", 97328, at = { 1434, 31.5, 12.86 }, who = "Thoroughly Scavenged Supplies", optional = true } },
			before = { "complete", 584 } },
		{ why = "Anything of Value: the stolen shipments in the ruins",
			add = { { "complete", 97328, optional = true } },
			after = { "complete", 584 } },
		{ why = "Anything of Value, to Lozgil",
			add = { { "turnin", 97328, at = { 1434, 26.35, 73.56 }, who = "Wharfmaster Lozgil", optional = true } },
			after = { "turnin", 1181 } },
	},
	-- Forever's quests in Tanaris (the data: givers, drops, levels), from a
	-- player's Insights log (issue 114). Gritty Business (97534): Quinn in
	-- Gadgetzan, the Gnomish Garbage that holds the Desert Debris lies along
	-- the route's loop north of the Noxious Lair. Dunemaul Dues (97530):
	-- Bilgewhizzle at Steamwheedle Port (taken on the Feralas route's port
	-- visit), the bangle from the Dunemaul ogres the route kills for 5863,
	-- handed in beside Torta at the end of Tooga's escort.
	["forever/horde/40-50/02-feralas"] = {
		{ why = "Dunemaul Dues, for the Tanaris route's Dunemaul stop",
			add = { { "accept", 97530, at = { 1446, 67.06, 23.89 }, who = "Security Chief Bilgewhizzle", optional = true } },
			after = { "accept", 8366 } },
	},
	["forever/horde/40-50/04-tanaris"] = {
		{ why = "Gritty Business, from Quinn",
			add = { { "accept", 97534, at = { 1446, 51.12, 27.88 }, who = "Quinn", optional = true } },
			after = { "accept", 992 } },
		{ why = "Gritty Business: the Gnomish Garbage on the way to Caliph Scorpidsting",
			add = { { "complete", 97534, optional = true } },
			after = { "complete", 2781 } },
		{ why = "Gritty Business, to Quinn",
			add = { { "turnin", 97534, at = { 1446, 51.12, 27.88 }, who = "Quinn", optional = true } },
			after = { "turnin", 2781 } },
		{ why = "Dunemaul Dues: the bangle drops from the ogres",
			add = { { "complete", 97530, optional = true } },
			after = { "complete", 5863 } },
		{ why = "Dunemaul Dues, to Bilgewhizzle beside Torta",
			add = { { "turnin", 97530, at = { 1446, 67.06, 23.89 }, who = "Security Chief Bilgewhizzle", optional = true } },
			after = { "turnin", 1560 } },
	},
	-- Witch Doctor Ti'ik (98203, Forever's): Qujo in Revantusk; Ti'ik keeps
	-- to a cave in the west (the data: 24-27, 63-67), a short ride south of
	-- Gilveradin's camp on the way to the Vilebranch soothsayers. 5,700 XP
	-- in a player's Insights log (issue 114).
	["forever/horde/40-50/05-the-hinterlands"] = {
		{ why = "Witch Doctor Ti'ik, from Qujo",
			add = { { "accept", 98203, at = { 1425, 77.95, 77.83 }, who = "Qujo", optional = true } },
			after = { "accept", 7839 } },
		{ why = "Witch Doctor Ti'ik's cave, south of Gilveradin's camp",
			add = { { "complete", 98203, optional = true } },
			after = { "accept", 81 } },
		{ why = "Witch Doctor Ti'ik, to Qujo",
			add = { { "turnin", 98203, at = { 1425, 77.95, 77.83 }, who = "Qujo", optional = true } },
			before = { "turnin", 7815 } },
	},
	-- Forever's Valormok quests (the data: givers, drops, levels), from a
	-- player's Insights log (issue 114): Kurll's Mosshoof hides (6 minutes,
	-- 737 XP a minute) and wild honey (9 minutes) are next to the
	-- hippogryphs the route hunts; Izvi's treasure fragments come from the
	-- Makrinni and the loose sand by the Ruins of Eldarath.
	["forever/horde/40-50/06-azshara"] = {
		{ why = "Kurll and Izvi in Valormok",
			add = { { "accept", 91488, at = { 1447, 21.82, 52.1 }, who = "Kurll", optional = true },
				{ "accept", 91568, at = { 1447, 22.53, 51.84 }, who = "Izvi Gildfizz", optional = true } },
			after = { "accept", 3517 } },
		{ why = "Home on the Range and Gettin' Buzzed, by the hippogryphs",
			add = { { "complete", 91488, optional = true },
				{ "turnin", 91488, at = { 1447, 21.82, 52.1 }, who = "Kurll", optional = true },
				{ "accept", 91608, at = { 1447, 21.82, 52.1 }, who = "Kurll", optional = true },
				{ "complete", 91608, optional = true },
				{ "turnin", 91608, at = { 1447, 21.82, 52.1 }, who = "Kurll", optional = true } },
			after = { "complete", 3381 } },
		{ why = "Long Walks on the Beach, at the Ruins of Eldarath",
			add = { { "complete", 91568, optional = true } },
			after = { "complete", 5534 } },
		{ why = "Long Walks on the Beach, to Izvi",
			add = { { "turnin", 91568, at = { 1447, 22.53, 51.84 }, who = "Izvi Gildfizz", optional = true } },
			before = { "turnin", 3517 } },
		{ why = "Beneath Nordrassil, for Nara Wildmane in Thunder Bluff (see the Winterspring route)",
			add = { { "accept", 92346, at = { 1447, 22.56, 51.42 }, who = "Jediga", optional = true },
				{ "note", "Beneath Nordrassil is a letter for Thunder Bluff: keep it until the guide goes there, at the end of the Winterspring route." } },
			after = { "accept", 3517 } },
	},
	-- Darsok gives Letter to Jin'Zil once Serena Bloodfeather (876) is in;
	-- the Stonetalon route goes to Jin'Zil's cave for his own quest.
	["forever/horde/04-the-barrens"] = {
		{ why = "Letter to Jin'Zil, for the Stonetalon route's Malaka'jin stop",
			add = { { "accept", 1060, at = { 1413, 51.62, 30.9 }, who = "Darsok Swiftdagger", optional = true } },
			after = { "turnin", 876 } },
	},
	["forever/horde/05-stonetalon-mountains"] = {
		{ why = "Darsok's letter, from the Crossroads",
			add = { { "turnin", 1060, at = { 1442, 74.54, 97.94 }, who = "Witch Doctor Jin'Zil", optional = true } },
			before = { "accept", 1058 } },
	},
	-- Speak with Sevren: Coleman Farthing's word, once 354 and 362 are in,
	-- for the magistrate a few steps away in Brill.
	["forever/horde/undead/01-tirisfal-glades"] = {
		{ why = "Speak with Sevren, in Brill",
			add = { { "accept", 355, at = { 1420, 61.72, 52.29 }, who = "Coleman Farthing", optional = true },
				{ "turnin", 355, at = { 1420, 61.26, 50.84 }, who = "Magistrate Sevren", optional = true } },
			after = { "turnin", 427 } },
	},
	-- Grove of the Ancients: Fandral's message for Onu, once 940 is in; the
	-- Darkshore route visits Onu.
	["forever/alliance/nightelf/01-teldrassil"] = {
		{ why = "Fandral's message for Onu (Darkshore route)",
			add = { { "accept", 952, at = { 1457, 34.81, 9.26 }, who = "Arch Druid Fandral Staghelm", optional = true } },
			after = { "turnin", 940 } },
	},
	["forever/alliance/03-darkshore"] = {
		{ why = "Fandral's message, from Darnassus",
			add = { { "turnin", 952, at = { 1439, 43.55, 76.29 }, who = "Onu", optional = true } },
			before = { "turnin", 948 } },
		-- Swelling Forces (98013) opens once Return to Onu (950) is handed in
		-- (QuestieDB e3c3bc4): Arbal sleeps beside Onu.
		{ why = "Swelling Forces opens after Return to Onu", move = { "accept", 98013 }, after = { "turnin", 950 } },
	},
	["forever/alliance/30-40/01-hillsbrad-foothills"] = {
		{ why = "Old Habits is offered only while Nek'rosh's Gambit is in the log", move = { "accept", 98223 }, before = { "turnin", 465 } },
		-- This Land Was Their Land (98230) is offered once Defeat Nek'rosh
		-- (474, an elite the route skips) and Old Habits are handed in
		-- (QuestieDB e3c3bc4, from players' traces): it does not hold.
		{ why = "This Land Was Their Land needs Defeat Nek'rosh, which the route skips", optional = { "accept", 98230 } },
		{ why = "This Land Was Their Land needs Defeat Nek'rosh, which the route skips", optional = { "turnin", 98230 } },
	},
	-- Prompt Potion Runner (97891) is a level 16 quest (the data), a timed
	-- run across the Undercity; at the route's 55-60 it gives next to no XP.
	["forever/horde/50-60/04-azshara"] = {
		{ why = "a level 16 timed run gives next to no XP at 57", optional = { "*", 97891 } },
		-- On Forever, Betrayed (3505) leads on to Seals of the Sin'dorei
		-- (91497), An Explosive Gambit (91500) and Revenge Exacted (91531),
		-- not the old parts (the data's chain and prerequisites; the old
		-- parts are optional above). A player's Insights log (issue 114) took
		-- exactly this way. Remote Contact (91735) is Jes'rimon's word for
		-- Jediga; Blue Gold (91569) is Izvi's wand from the camp's arcanists.
		{ why = "Remote Contact, from Jes'rimon",
			add = { { "accept", 91735, at = { 1454, 55.52, 34.08 }, who = "Jes'rimon", optional = true } },
			after = { "turnin", 4300 } },
		{ why = "Remote Contact, to Jediga; Blue Gold, from Izvi",
			add = { { "turnin", 91735, at = { 1447, 22.56, 51.42 }, who = "Jediga", optional = true },
				{ "accept", 91569, at = { 1447, 22.53, 51.84 }, who = "Izvi Gildfizz", optional = true } },
			after = { "accept", 3505 } },
		{ why = "the Sin'dorei seals, then Rimtori",
			add = { { "accept", 91497, at = { 1447, 59.53, 31.24 }, who = "Sin'dorei Tome of Summoning", optional = true },
				{ "complete", 91497, optional = true },
				{ "turnin", 91497, at = { 1447, 59.53, 31.24 }, who = "Sin'dorei Tome of Summoning", optional = true },
				{ "accept", 91500, at = { 1447, 59.53, 31.24 }, who = "Sin'dorei Tome of Summoning", optional = true },
				{ "complete", 91500, optional = true },
				{ "complete", 91569, optional = true } },
			after = { "turnin", 3505 } },
		{ step = "Magus Rimtori's camp", why = "the Forever chain, in our words",
			note = "Rimtori's camp is at the east end of the base camp. Hand Betrayed in at the tome, then take the three seals from Lieutenant Suncrest, Magister Hawkhelm and Ranger Lydrea around the camp, break them and kill the Magus. The Blood Elf Arcanists carry Izvi's wand." },
		{ why = "An Explosive Gambit and Blue Gold, back in Valormok",
			add = { { "turnin", 91500, at = { 1447, 22.26, 51.48 }, who = "Ag'tor Bloodfist", optional = true },
				{ "accept", 91531, at = { 1447, 22.26, 51.48 }, who = "Ag'tor Bloodfist", optional = true },
				{ "turnin", 91569, at = { 1447, 22.53, 51.84 }, who = "Izvi Gildfizz", optional = true } },
			before = { "turnin", 3506 } },
		{ why = "Revenge Exacted, to Belgrom",
			add = { { "turnin", 91531, at = { 1454, 75.23, 34.24 }, who = "Belgrom Rockmaul", optional = true } },
			before = { "turnin", 3507 } },
	},
	-- Old Habits (98223) is offered only while Nek'rosh's Gambit (465) is in
	-- the log (players' reports, via Polestar): take it before handing 465 in.
	-- Whuut's the Rush (97275) opens once Yelmak's Medley (97242) is handed
	-- in (players' reports, via Polestar): take it back at Kor'geld.
	["forever/horde/03-silverpine-forest"] = {
		{ why = "Whuut's the Rush opens after Yelmak's Medley", move = { "accept", 97275 }, after = { "turnin", 97242 } },
		{ why = "Whuut's the Rush opens after Yelmak's Medley", move = { "turnin", 97275 }, after = { "accept", 97275 } },
		-- Rocks to Rests (97326) opens once Favorite Food (97249) is handed in
		-- (the data): Migi sits beside Thra.
		{ why = "Rocks to Rests opens after Favorite Food", move = { "turnin", 97249 }, before = { "accept", 97326 } },
	},
	-- Eagan Peltskinner (5261) leads to Wolves Across the Border (33, the
	-- data's breadcrumb): hand it in to Eagan before taking his quest.
	["forever/alliance/human/01-elwynn-forest"] = {
		{ why = "hand in the breadcrumb before taking the quest it leads to", move = { "turnin", 5261 }, before = { "accept", 33 } },
	},
	-- Alba Fairmoon's chain in Westfall is open to every Alliance race (the
	-- data's race mask), Humans too.
	["forever/alliance/02-westfall"] = {
		{ why = "the data opens Alba Fairmoon's chain to Humans too", open = { "*", 92742 } },
		{ why = "the data opens Alba Fairmoon's chain to Humans too", open = { "*", 92744 } },
		{ why = "the data opens Alba Fairmoon's chain to Humans too", open = { "*", 92745 } },
		{ why = "the data opens Alba Fairmoon's chain to Humans too", open = { "*", 92747 } },
		{ why = "the data opens Alba Fairmoon's chain to Humans too", open = { "*", 92748 } },
	},
	["forever/alliance/30-40/05-arathi-highlands"] = {
		{ why = "Krazek's ore comes from the Lesser Bloodstone Deposits, not the kobolds (the data)", step = "Drywhisker Gorge",
			note = "The Drywhisker kobolds dig in the gorge east of Hammerfall (Horde); skirt the town to the north. They drop the motes. Krazek's Lesser Bloodstone Ore is mined from the Lesser Bloodstone Deposits in the gorge: Mining only." },
		{ why = "The Visiting Mage, from Magtoor",
			add = { { "accept", 93464, at = { 1435, 25.98, 31.4 }, who = "Magtoor", optional = true },
				{ "note", "The Visiting Mage is for Azore Aldamort in Desolace: keep it until the guide goes there, in the Badlands route." } },
			after = { "turnin", 1389 } },
		{ why = "An Acquaintance in Southshore, carried from Brother Nimetz",
			add = { { "turnin", 95786, at = { 1424, 50.57, 57.09 }, who = "Loremaster Dibbs", optional = true } },
			after = { "turnin", 538 } },
		-- The Caravan Chest for The Lost Caravan (1421) stands in the Fallow
		-- Sanctuary beside Galen's cage (the data: object 28024 at 64.46,18.3;
		-- Galen 65.47,18.16), where the route goes for Galen; it went there and
		-- back from Watcher Biggs first (tools/routes/efficiency.lua: an
		-- out-and-back). Biggs guards the junction the road out to Deadwind
		-- Pass passes on the way back to Darkshire.
		{ why = "the Caravan Chest, beside Galen's cage", move = { "complete", 1421 }, before = { "accept", 1393 } },
		{ why = "the reagents to Biggs, on the road out", move = { "turnin", 1421 }, before = { "note", "Fly to Stormwind" } },
		{ step = "Galen Goodward", why = "the Caravan Chest, beside Galen's cage",
			note = "Galen is caged at the north end of the sanctuary, and the Caravan Chest Biggs sent you for lies beside the cage: take the reagents first. Then free Galen and keep him alive on the walk out; his strongbox waits by the road afterwards." },
		{ step = "Fly to Stormwind", why = "the reagents to Biggs, on the road out",
			note = "Back south along the road to Watcher Biggs at the junction, then west through Deadwind Pass to Darkshire." },
	},
	["forever/alliance/07-thousand-needles"] = {
		{ why = "Lightforge Ingots is not offered this early", drop = { "*", 526 } },
	},
	-- They Call Him Smiling Jim (1282): Guard Byron's word for Captain Garran
	-- Vimes, both in Theramore (the data: start 4921, end 4944, no
	-- objectives, no prerequisite, level 35). The route binds at the inn by
	-- Byron, then walks to Tervosh beside the citadel where Vimes waits.
	["forever/alliance/40-50/01-stranglethorn-vale"] = {
		{ why = "They Call Him Smiling Jim, from Guard Byron",
			add = { { "accept", 1282, at = { 1445, 66.15, 46.07 }, who = "Guard Byron", optional = true } },
			after = { "accept", 1204 } },
		{ why = "They Call Him Smiling Jim, to Vimes at the top of the citadel",
			add = { { "turnin", 1282, at = { 1445, 68.21, 48.62 }, who = "Captain Garran Vimes", optional = true } },
			after = { "accept", 1266 } },
	},
	-- Raven Hill (163): Elaine Carevin sends you to Jitters (the data: start
	-- 633, end 288, no objectives, no prerequisite, level 20). The route takes
	-- her two quests in Darkshire and stands by Jitters later. His next,
	-- Jitters' Growling Gut (5), is for Chef Grual back in Darkshire, which
	-- the route has left by then.
	["forever/alliance/05-duskwood"] = {
		{ why = "Raven Hill, from Elaine Carevin",
			add = { { "accept", 163, at = { 1431, 75.34, 48.75 }, who = "Elaine Carevin", optional = true } },
			after = { "accept", 165 } },
		{ why = "Raven Hill, to Jitters",
			add = { { "turnin", 163, at = { 1431, 18.38, 56.37 }, who = "Jitters", optional = true },
				{ "note", "Jitters' next, Jitters' Growling Gut, is for Chef Grual in Darkshire: leave it." } },
			after = { "turnin", 453 } },
	},
	-- Feathermoon Stronghold (7494): Herald Moonstalker's call to Latronicus
	-- Moonspear (the data: start 10878, end 7877, no objectives, level 57,
	-- from 54). The route takes The New Frontier from the same herald and
	-- flies to Feathermoon three stops later. Latronicus's next,
	-- Lethtendris's Web (7488), is in Dire Maul.
	-- Beneath Nordrassil (92345): Commander Truesong's word for Mathrengyl
	-- Bearwalker (the data: start 239822, end 4217, no objectives, level 55,
	-- from 45), carried from Talrendis Point (the Burning Steppes route) to
	-- the Cenarion Enclave, where this route hands two quests in to him.
	-- His next, Get to the Roots of It (92344), wants Nordrassil Root Caps
	-- from Blackmaw Hold.
	["forever/alliance/50-60/04-western-plaguelands"] = {
		{ why = "Beneath Nordrassil, carried from Talrendis Point",
			add = { { "turnin", 92345, at = { 1457, 35.37, 8.4 }, who = "Mathrengyl Bearwalker", optional = true },
				{ "note", "Mathrengyl's next, Get to the Roots of It, sends you to Blackmaw Hold: leave it." } },
			after = { "turnin", 4986 } },
		{ why = "Feathermoon Stronghold, from Herald Moonstalker",
			add = { { "accept", 7494, at = { 1457, 47.81, 81.97 }, who = "Herald Moonstalker", optional = true } },
			after = { "accept", 1047 } },
		{ why = "Feathermoon Stronghold, to Latronicus Moonspear",
			add = { { "turnin", 7494, at = { 1444, 30.38, 46.17 }, who = "Latronicus Moonspear", optional = true },
				{ "note", "Latronicus's next, Lethtendris's Web, is in Dire Maul: leave it." } },
			after = { "accept", 3445 } },
	},
	["forever/alliance/50-60/01-burning-steppes"] = {
		{ why = "Beneath Nordrassil, for Mathrengyl in Darnassus (see the Western Plaguelands route)",
			add = { { "accept", 92345, at = { 1447, 11.81, 78.36 }, who = "Commander Truesong", optional = true },
				{ "note", "Beneath Nordrassil is a letter for Darnassus: keep it until the guide goes there, in the Western Plaguelands route." } },
			after = { "accept", 5536 } },
	},
	-- Beneath Nordrassil (92346): Jediga's word for Nara Wildmane, carried
	-- from Valormok to Elder Rise (see the Azshara 40-50 fix above).
	["forever/horde/50-60/03-winterspring"] = {
		{ why = "Beneath Nordrassil, carried from Valormok",
			add = { { "turnin", 92346, at = { 1456, 75.65, 31.61 }, who = "Nara Wildmane", optional = true },
				{ "note", "Nara's next, Get to the Roots of It, sends you to Blackmaw Hold: leave it." } },
			after = { "turnin", 4987 } },
	},
	["forever/alliance/30-40/04-stranglethorn-vale"] = {
		{ why = "An Acquaintance in Southshore, for Dibbs (see the Arathi route)",
			add = { { "accept", 95786, at = { 1434, 37.83, 3.56 }, who = "Brother Nimetz", optional = true },
				{ "note", "An Acquaintance in Southshore is for Loremaster Dibbs: keep it until the guide goes to Southshore, in the Arathi route." } },
			after = { "turnin", 205 } },
	},
	["forever/alliance/30-40/06-badlands"] = {
		{ why = "The Visiting Mage, carried from Magtoor",
			add = { { "turnin", 93464, at = { 1443, 38.88, 27.16 }, who = "Azore Aldamort", optional = true } },
			before = { "accept", 6027 } },
	},
	-- The Waterspring Field Wastewanders (1691's rogues, shadow mages and
	-- assassins, and the water pouches for 1878) camp around Caliph
	-- Scorpidsting (the data: their spawns 58-66, 32-40; Caliph 61.77,38.17),
	-- whom the route already rides out to near its end, then hearths to
	-- Gadgetzan. The route also went there and back early on for them alone
	-- (tools/routes/efficiency.lua: an out-and-back; this saves about 1,270
	-- yards). Gadgetzan's other quests, taken on that return, need nothing
	-- 1691 or 1878 opens (the data: no prerequisites) and are open at 45.
	["forever/alliance/40-50/04-tanaris"] = {
		{ why = "More Wastewander Justice, with Caliph", move = { "complete", 1691 }, before = { "complete", 2781 } },
		{ why = "Water Pouch Bounty, with Caliph", move = { "complete", 1878 }, after = { "complete", 1691 } },
		{ why = "Water Pouch Bounty, after the hearth", move = { "turnin", 1878 }, after = { "turnin", 2781 } },
		{ why = "More Wastewander Justice, after the hearth", move = { "turnin", 1691 }, after = { "turnin", 1878 } },
		{ why = "Gadgetzan's quests on the first return", move = { "accept", 2605 }, after = { "accept", 1691 } },
		{ why = "Gadgetzan's quests on the first return", move = { "accept", 5863 }, after = { "accept", 2605 } },
		{ why = "Gadgetzan's quests on the first return", move = { "accept", 3022 }, after = { "accept", 5863 } },
		{ why = "Gadgetzan's quests on the first return", move = { "accept", 3362 }, after = { "accept", 3022 } },
		{ why = "Gadgetzan's quests on the first return", move = { "accept", 992 }, after = { "accept", 3362 } },
		{ step = "Caliph Scorpidsting", why = "the Wastewander camp, all at once",
			note = "Ride south-east to Waterspring Field. The Wastewander rogues, shadow mages and assassins camp all around Caliph and carry the water pouches: work through them for Bilgewhizzle and Luglunket on the way in, and clear around Caliph before you pull him." },
	},
	-- Winna Hazzard and Trull Failbane stand at Bloodvenom Post, a short ride
	-- north of the Jaedenar braziers (the data: Winna 34.21,52.34, Trull
	-- 34.73,52.79; the braziers about 36,56). The route did the braziers,
	-- rode back to Greta at the Sanctuary twice, then rode all the way north
	-- again for the two hand-ins (tools/routes/efficiency.lua: an
	-- out-and-back; this saves about 680 yards). Both are ready by then:
	-- A Strange One is a word from Everlook, Wild Guardians was finished in
	-- Winterspring.
	["forever/horde/50-60/07-felwood"] = {
		{ why = "A Strange One, at Bloodvenom Post beside the braziers", move = { "turnin", 6605 }, after = { "complete", 5165 } },
		{ why = "Wild Guardians, at Bloodvenom Post beside the braziers", move = { "turnin", 4741 }, after = { "turnin", 6605 } },
		{ why = "Trull's word goes with his hand-in", move = { "note", "Trull's next Wild Guardians would bring you back here from Winterspring. Skip it." }, after = { "turnin", 4741 } },
		{ step = "Dousing the Flames of Protection", why = "Bloodvenom Post, on the braziers' trip",
			note = "Ride north-west to Jaedenar. The four braziers stand among the Shadow Council's buildings; use the Cleansed Water on each one. Bloodvenom Post is just up the road to the north: see Winna Hazzard and Trull Failbane there before riding back to Greta." },
	},
	-- Stolen Booty (888) goes to Gazlowe, beside Sputtervalve in Ratchet; the
	-- route comes back to Sputtervalve later for Samophlange (902). Keeping
	-- the boots and the lens until then spares a walk from the beach north
	-- to Ratchet and west again (tools/routes/efficiency.lua: an
	-- out-and-back). Nothing waits on 888 (the data: no follow-up).
	["forever/horde/02-the-barrens"] = {
		{ why = "Stolen Booty, to Gazlowe on the later Ratchet visit", move = { "turnin", 888 }, after = { "turnin", 902 } },
	},
	["forever/horde/orc-troll/02-the-barrens"] = {
		{ why = "Stolen Booty, to Gazlowe on the later Ratchet visit", move = { "turnin", 888 }, after = { "turnin", 902 } },
	},
}

-- Goals that should not hold their step: rare or roaming sources, short
-- timers, group fights, and givers players report never offering. Leads
-- from players' reports in Polestar (fitzforge/polestar, since 2026-10-22)
-- and from our data, checked in the data where it can be; the why says.
local OPTIONAL = {
	["forever/alliance/03-darkshore"] = {
		{ "accept", 990, "Sentinel Selarin stands by Terenthis only a few minutes after an escort" },
	},
	["forever/alliance/05-duskwood"] = {
		{ "have", 4371, "Herble's Bronze Tubes are often out of stock: the Auction House is the other way" },
	},
	["forever/alliance/06-ashenvale"] = {
		{ "*", 1090, "a five-minute defence against waves; it fails if Piznik dies" },
	},
	["forever/alliance/07-thousand-needles"] = {
		{ "have", 4371, "Herble's Bronze Tubes are often out of stock: the Auction House is the other way" },
	},
	["forever/alliance/30-40/01-hillsbrad-foothills"] = {
		{ "*", 87318, "Hearts of the Lost is reported missing from the live game" },
		{ "accept", 98463, "players who walked past Barkeep Kelly were never offered Talk of the Town" },
		{ "*", 565, "Bartolo's cloak needs a Hillman's Cloak and Woolen Cloth: crafted, sold by no one" },
		{ "*", 98059, "Captain McManus rarely offers Hillsbrad's Hoard" },
		{ "*", 98310, "the hearts drop only from summoned elites" },
		{ "*", 87491, "an escort through Dun Modr's elites" },
	},
	["forever/alliance/30-40/04-stranglethorn-vale"] = {
		{ "*", 627, "Krazek's ore is mined from Lesser Bloodstone Deposits (the data: object 2653, no creature drops it): Mining only" },
		{ "accept", 215, "Private Thorsen gives Jungle Secrets only while he walks outside the camp" },
	},
	["forever/alliance/30-40/05-arathi-highlands"] = {
		{ "*", 93176, "My Little Friends' giver is reported never seen in game" },
		{ "*", 212, "A Meal Served Cold has a timer far shorter than the route's way to its hand-in" },
		{ "*", 627, "Krazek's ore is mined from Lesser Bloodstone Deposits (the data: object 2653, no creature drops it): Mining only" },
		{ "*", 1392, "Noboru's cudgel drops only from the roaming Noboru" },
		{ "have", 6196, "Noboru's cudgel drops only from the roaming Noboru" },
		{ "*", 522, "the contract drops only from one stealthed, roaming assassin" },
		{ "have", 3668, "the contract drops only from one stealthed, roaming assassin" },
		{ "*", 565, "Bartolo's cloak needs a Hillman's Cloak and Woolen Cloth: crafted, sold by no one" },
	},
	["forever/alliance/30-40/06-badlands"] = {
		{ "accept", 5943, "the Gizelton Caravan sets out about once an hour; the quest is offered only then" },
		{ "*", 709, "the chest stands in Uldaman's mouth, by elite golems" },
	},
	["forever/alliance/40-50/01-stranglethorn-vale"] = {
		{ "*", 1288, "Vimes's Report is not in our data, and players report Vimes never offers it" },
		{ "*", 93176, "My Little Friends' giver is reported never seen in game" },
		{ "*", 212, "A Meal Served Cold has a timer far shorter than the route's way to its hand-in" },
		{ "*", 627, "Krazek's ore is mined from Lesser Bloodstone Deposits (the data: object 2653, no creature drops it): Mining only" },
		{ "*", 624, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "have", 4056, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "accept", 608, "The Bloodsail Buccaneers' work is optional already" },
	},
	["forever/alliance/40-50/02-badlands"] = {
		{ "accept", 706, "Fiery Blaze Enchantments' work is optional already (a rare drop)" },
	},
	["forever/alliance/40-50/06-searing-gorge"] = {
		{ "*", 3377, "Zamael stands among elite guards" },
	},
	["forever/alliance/40-50/07-un-goro-crater"] = {
		{ "*", 3701, "the relics stand among mobs well above your level" },
	},
	["forever/alliance/50-60/01-burning-steppes"] = {
		{ "*", 3701, "the relics stand among mobs well above your level" },
	},
	["forever/alliance/50-60/03-winterspring"] = {
		{ "*", 5211, "Carlin is reported to offer Defenders of Darrowshire only once Uncle Carlin is in" },
	},
	["forever/alliance/50-60/04-western-plaguelands"] = {
		{ "*", 5781, "Taelan's Hammer drops from an elite with guards (optional on the Alliance routes already)" },
	},
	["forever/alliance/50-60/05-silithus"] = {
		{ "*", 5781, "Taelan's Hammer drops from an elite with guards (optional on the Alliance routes already)" },
		{ "*", 3701, "the relics stand among mobs well above your level" },
	},
	["forever/alliance/50-60/06-silithus"] = {
		{ "*", 5781, "Taelan's Hammer drops from an elite with guards (optional on the Alliance routes already)" },
	},
	["forever/horde/05-stonetalon-mountains"] = {
		{ "*", 1090, "a five-minute defence against waves; it fails if Piznik dies" },
	},
	["forever/horde/06-hillsbrad-foothills"] = {
		{ "accept", 515, "Elixir of Agony's work is optional already; its accept should not hold the step" },
	},
	["forever/horde/30-40/03-arathi-highlands"] = {
		{ "*", 8263, "Defiler's Basic Care Package wants reputation with the Defilers, which the route never earns" },
		{ "*", 709, "the chest stands in Uldaman's mouth, by elite golems" },
	},
	["forever/horde/30-40/04-dustwallow-marsh"] = {
		{ "accept", 5943, "the Gizelton Caravan sets out about once an hour; the quest is offered only then" },
	},
	["forever/horde/40-50/01-stranglethorn-vale"] = {
		{ "*", 1392, "Noboru's cudgel drops only from the roaming Noboru" },
		{ "have", 6196, "Noboru's cudgel drops only from the roaming Noboru" },
		{ "*", 624, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "have", 4056, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "accept", 608, "The Bloodsail Buccaneers' work is optional already" },
	},
	["forever/horde/40-50/03-feralas"] = {
		{ "*", 624, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "*", 625, "Cortello's scroll lies among Bloodsail crews well above your level" },
		{ "*", 1173, "Overlord Mok'Morokk is a group fight" },
	},
	["forever/horde/40-50/05-the-hinterlands"] = {
		{ "*", 7849, "every troll in Jintha'Alor is elite: a group quest" },
		{ "*", 7845, "every troll in Jintha'Alor is elite: a group quest" },
		{ "*", 7850, "every troll in Jintha'Alor is elite: a group quest" },
	},
	["forever/horde/40-50/06-azshara"] = {
		{ "*", 3504, "Belgrom does not offer Betrayed on Forever; Ag'tor gives the next part (players' reports, via Polestar)" },
	},
	["forever/horde/50-60/01-un-goro-crater"] = {
		{ "*", 5211, "Carlin is reported to offer Defenders of Darrowshire only once Uncle Carlin is in" },
	},
	["forever/horde/50-60/03-winterspring"] = {
		{ "*", 3786, "growing Morrowgrain is random and its pouch has a cooldown" },
		{ "*", 3804, "growing Morrowgrain is random and its pouch has a cooldown" },
	},
	["forever/horde/50-60/04-azshara"] = {
		{ "*", 3504, "Belgrom does not offer Betrayed on Forever; Ag'tor gives the next part (players' reports, via Polestar)" },
		{ "*", 3506, "the old Betrayed parts are not offered after Ag'tor's (players' reports, via Polestar)" },
		{ "*", 3507, "the old Betrayed parts are not offered after Ag'tor's (players' reports, via Polestar)" },
	},
	["forever/horde/50-60/06-silithus"] = {
		{ "*", 5781, "Taelan's Hammer drops from an elite with guards (optional on the Alliance routes already)" },
	},
	["forever/horde/orc-troll/01-durotar"] = {
		{ "accept", 832, "the Eye of Burning Shadow drops only from Gazz'uz at the back of Skull Rock" },
		{ "have", 4903, "the Eye of Burning Shadow drops only from Gazz'uz at the back of Skull Rock" },
	},
	["forever/alliance/40-50/05-the-hinterlands"] = {
		{ "*", 704, "Agmond's Fate is a level 38 quest at 46-48: little experience for the walk back to Ironband's camp" },
	},
}
for id, list in pairs(OPTIONAL) do
	FIXES[id] = FIXES[id] or {}
	for _, o in ipairs(list) do
		table.insert(FIXES[id], { why = o[3], optional = { o[1], o[2] } })
	end
end


local M = {}

local function matches(goal, ref)
	return goal[2] == ref[2] and (ref[1] == "*" or goal[1] == ref[1])
end

local function find(route, ref)
	for s, step in ipairs(route.steps) do
		for g, goal in ipairs(step) do
			if matches(goal, ref) then return s, g end
		end
	end
end

local function fail(route, fix, what)
	error(("tools/port/fixes.lua: %s: %s (%s)"):format(route.id, what, fix.why or "no why"), 0)
end

local used = {}

function M.apply(route, D)
	local list = FIXES[route.id]
	if not list then return route end
	used[route.id] = true
	for _, fix in ipairs(list) do
		if not fix.why then fail(route, fix, "a fix needs a why") end
		if fix.drop then
			local n = 0
			for _, step in ipairs(route.steps) do
				for g = #step, 1, -1 do
					if matches(step[g], fix.drop) then table.remove(step, g) n = n + 1 end
				end
			end
			if n == 0 then fail(route, fix, "nothing to drop for quest " .. tostring(fix.drop[2])) end
			-- A step left with nothing to do goes.
			for s = #route.steps, 1, -1 do if #route.steps[s] == 0 then table.remove(route.steps, s) end end
		elseif fix.move then
			local s, g = find(route, fix.move)
			if not s then fail(route, fix, "no goal to move for quest " .. tostring(fix.move[2])) end
			local goal = table.remove(route.steps[s], g)
			local anchor = fix.after or fix.before
			local ts, tg = find(route, anchor)
			if not ts then fail(route, fix, "no goal to move next to: quest " .. tostring(anchor[2])) end
			table.insert(route.steps[ts], fix.after and tg + 1 or tg, goal)
			if #route.steps[s] == 0 then table.remove(route.steps, s) end
		elseif fix.add then
			local anchor = fix.after or fix.before
			local ts, tg = find(route, anchor or {})
			if not ts then fail(route, fix, "no goal to add next to: quest " .. tostring(anchor and anchor[2])) end
			local at = fix.after and tg + 1 or tg
			for i, goal in ipairs(fix.add) do table.insert(route.steps[ts], at + i - 1, goal) end
		elseif fix.when then
			local s = find(route, fix.when)
			if not s then fail(route, fix, "no step to hold for " .. tostring(fix.when[2])) end
			local step = route.steps[s]
			step.when = step.when or {}
			step.when[#step.when + 1] = { k = fix.k, q = fix.q }
		elseif fix.optional then
			local n = 0
			for _, step in ipairs(route.steps) do
				for _, goal in ipairs(step) do
					if matches(goal, fix.optional) then goal.optional = true n = n + 1 end
				end
			end
			if n == 0 then fail(route, fix, "nothing to make optional for " .. tostring(fix.optional[2])) end
		elseif fix.open then
			-- The goal(s), and a step holding only them, for everyone again.
			local n = 0
			for _, step in ipairs(route.steps) do
				local hit, other
				for _, goal in ipairs(step) do
					if matches(goal, fix.open) then goal.only = nil n = n + 1 hit = true
					elseif type(goal[2]) == "number" then other = true end
				end
				if hit and not other then step.only = nil end
			end
			if n == 0 then fail(route, fix, "nothing to open for " .. tostring(fix.open[2])) end
		elseif fix.at then
			local s, g = find(route, fix.at)
			if not s then fail(route, fix, "no goal to place for quest " .. tostring(fix.at[2])) end
			route.steps[s][g].at = { fix.place[1], fix.place[2], fix.place[3] }
		elseif fix.step then
			local hit
			for _, step in ipairs(route.steps) do
				if step.title == fix.step then step.note = fix.note hit = true break end
			end
			if not hit then fail(route, fix, "no step titled " .. fix.step) end
		elseif fix.reagent then
			local s, g = find(route, fix.reagent)
			local hit
			for _, r in ipairs(s and route.steps[s][g].reagents or {}) do
				if r[1] == fix.item then r[2] = fix.count hit = true end
			end
			if not hit then fail(route, fix, "no reagent " .. tostring(fix.item) .. " in craft " .. tostring(fix.reagent[2])) end
		elseif fix.total then
			local s, g = find(route, fix.total)
			if not s then fail(route, fix, "no goal to count for item " .. tostring(fix.total[2])) end
			route.steps[s][g][3] = fix.count
		elseif fix.levels then
			route.levels = { fix.levels[1], fix.levels[2] }
		else
			fail(route, fix, "a fix with nothing to do")
		end
	end
	return route
end

-- Route ids with fixes that never met their route (renamed or gone).
function M.Unused()
	local out = {}
	for id in pairs(FIXES) do if not used[id] then out[#out + 1] = id end end
	table.sort(out)
	return out
end

M.FIXES = FIXES
return M
