-- Builds Pathwise_Loot/Data/Loot.lua: every dungeon and raid boss of the
-- Forever client, and what QuestieDB's Forever data says each one drops.
--
--   lua5.1 tools/data/loot.lua <questiedb-dir> <wago-build-dir> [output-file]
--   (npm run loot downloads the client tables first: tools/data/loot.js)
--
-- Where each fact comes from (nothing is typed in by hand):
--   * Instances and bosses: Forever's own client tables Map, Difficulty and
--     DungeonEncounter (wago.tools, product wowf). The encounter ids are the
--     ones ENCOUNTER_START, ENCOUNTER_END and the loot history send.
--   * Which monster a boss is: a QuestieDB Forever NPC found by the boss's
--     name, or the creature the client's achievements name for the fight
--     (Criteria, CriteriaTree); the rules are at "Bosses" below. Bosses with
--     neither (a council like "The Seven") get none here; the addon learns
--     them in game.
--   * What a boss drops: QuestieDB's Forever item data (npcDrops), corrected
--     the way build.lua corrects it. Items that drop from more than
--     MAX_SOURCES monsters are world or trash drops and left out. QuestieDB
--     has no drop chances, so neither does this. A boss whose loot lies in a
--     chest has the chest's (objectDrops; CHESTS below).
--   * "Rares and others": gear of an instance's other monsters that at most
--     RARE_SOURCES monsters or chests have (Jed Runewatcher, Panzor).
--   * The items themselves: Forever's Item table (slot, type; an item the
--     client does not have is left out) and ItemSparse (name, quality, item
--     level, level, classes). ItemSparse holds only some items; for the
--     rest the name and levels are QuestieDB's and the quality is 0
--     (unknown) until the game client tells the addon.
--   * A boss's portrait: the client's Encounter Journal art
--     (Interface/EncounterJournal/UI-EJ-BOSS-<name>), found in the game's
--     file list by the boss's name (letters and digits, any case; only an
--     exact match). The file list is wago.tools' for the build
--     (ej-boss-files.json, npm run loot downloads it); it lists files of
--     every WoW client, so a portrait Forever lacks is possible: the addon
--     then shows the boss's best item instead.
--
-- Nothing here comes from AtlasLoot (GPL-2.0 only, and not Forever's data).

local QDB, WAGO = arg[1], arg[2]
local OUT = arg[3] or "Pathwise_Loot/Data/Loot.lua"
assert(QDB and WAGO, "usage: lua5.1 tools/data/loot.lua <questiedb-dir> <wago-build-dir> [output-file]")

local MAX_SOURCES = 12
local RARE_SOURCES = 2

local function log(...) io.stderr:write(table.concat({ ... }, " "), "\n") end

---------------------------------------------------------------------------
-- QuestieDB, corrected (build.lua in its data-only mode)
---------------------------------------------------------------------------

PATHWISE_DATA_ONLY = true
local saved = arg
arg = { QDB, "nothing" }
local Q = assert(dofile("tools/data/build.lua"), "build.lua returned nothing")
arg = saved
local db, NK, IK = Q.db, Q.npcKeys, Q.itemKeys
assert(IK.objectDrops, "QuestieDB's item keys have no objectDrops")

-- The QuestieDB commit, as in build.lua: PATHWISE_QUESTIEDB_COMMIT when set,
-- else QDB's own git checkout (never the repository QDB merely sits in).
local commit = os.getenv("PATHWISE_QUESTIEDB_COMMIT") or "unknown"
if commit == "unknown" then
	local p = io.popen('git -C "' .. QDB .. '" rev-parse --show-prefix --short HEAD 2>&1')
	if p then
		local prefix, head = p:read("*l"), p:read("*l")
		p:close()
		if prefix == "" and head and head:match("^%x+$") then commit = head end
	end
end

---------------------------------------------------------------------------
-- The client's tables (CSV)
---------------------------------------------------------------------------

local function csv(name)
	local path = WAGO .. "/" .. name .. ".csv"
	local f = assert(io.open(path, "rb"), "missing " .. path .. " (npm run loot downloads it)")
	local text = f:read("*a")
	f:close()
	local rows, row, field, i, q = {}, {}, {}, 1, false
	local n = #text
	while i <= n do
		local c = text:sub(i, i)
		if q then
			if c == '"' then
				if text:sub(i + 1, i + 1) == '"' then field[#field + 1] = '"' i = i + 1 else q = false end
			else field[#field + 1] = c end
		elseif c == '"' then q = true
		elseif c == "," then row[#row + 1] = table.concat(field) field = {}
		elseif c == "\n" then row[#row + 1] = table.concat(field) field = {} rows[#rows + 1] = row row = {}
		elseif c ~= "\r" then field[#field + 1] = c end
		i = i + 1
	end
	if #field > 0 or #row > 0 then row[#row + 1] = table.concat(field) rows[#rows + 1] = row end
	local head = table.remove(rows, 1)
	local out = {}
	for _, r in ipairs(rows) do
		local o = {}
		for k, h in ipairs(head) do o[h] = r[k] end
		out[#out + 1] = o
	end
	log(("read %s: %d rows"):format(name, #out))
	return out
end

local build = WAGO:match("([%d%.]+)[/\\]?$") or "unknown"

---------------------------------------------------------------------------
-- Instances: the client's Map rows that hold encounters
---------------------------------------------------------------------------

local function norm(s)
	s = tostring(s or ""):lower():gsub("^the ", ""):gsub("[^%w]", "")
	return s
end

-- Pathwise's dungeons (build.lua) by name, and their areas.
local dungeonByName, areasOf = {}, {}
for id, d in pairs(Q.dungeons) do dungeonByName[norm(d.name)] = id end
for area, id in pairs(Q.dungeonOfArea) do
	areasOf[id] = areasOf[id] or {}
	areasOf[id][area] = true
end

local maps, players = {}, {}
for _, m in ipairs(csv("Map")) do maps[tonumber(m.ID)] = m end
-- A boss row's difficulty: Forever names them all "Normal"; the player count
-- tells a raid version (10 or 20) from the dungeon (5).
for _, d in ipairs(csv("Difficulty")) do players[tonumber(d.ID)] = tonumber(d.MaxPlayers) or 0 end

local instances, encounters, unmatched = {}, {}, {}
local skippedMaps = {}
for _, e in ipairs(csv("DungeonEncounter")) do
	local mapId, id = tonumber(e.MapID), tonumber(e.ID)
	local m = maps[mapId]
	local kind = m and tonumber(m.InstanceType)
	local name = m and m.MapName_lang
	-- A dungeon (1) or raid (2) with a name; not the client's test map or
	-- rows Blizzard marks unused.
	if not (kind == 1 or kind == 2) or not name or name:find("^Test ") or e.Name_lang == "No Longer in Use" then
		skippedMaps[(name or ("map " .. tostring(mapId))) .. " (" .. tostring(e.Name_lang) .. ")"] = true
	else
		local inst = instances[mapId]
		if not inst then
			local area = tonumber(m.AreaTableID)
			local dungeon = (area and Q.dungeonOfArea[area]) or dungeonByName[norm(name)]
			inst = { map = mapId, name = name, raid = kind == 2, size = tonumber(m.MaxPlayers) or 0, dungeon = dungeon, list = {} }
			if dungeon and Q.dungeons[dungeon] then
				local lv = Q.dungeons[dungeon].levels
				inst.levels = lv and { lv[1], lv[2] } or nil
			end
			instances[mapId] = inst
		end
		inst.list[#inst.list + 1] = { id = id, order = tonumber(e.OrderIndex) or 0 }
		encounters[id] = { name = e.Name_lang, map = mapId, players = players[tonumber(e.DifficultyID) or 0] or 0, npcs = {} }
	end
end

-- Forever's raids of 9 December 2026. Build 1.60.1.71346 had their maps but
-- no boss rows; from 1.60.1.71427 on it has the bosses (names and order only:
-- the drops are QuestieDB's). Either way the client says 0 players, so
-- the sizes come from Blizzard's raid announcement ("World of Warcraft:
-- Forever Raids Now Live!"). A raid with no boss rows is still listed, so the
-- loot browser shows it; its bosses and drops fill in from what players see
-- (Pathwise_Loot/Loot/Learn.lua). Emerald Dream (169), an unused map with no
-- bosses, stays out.
local NEW_RAIDS = { [2981] = 20, [3052] = 10 } -- Hyjal Summit, The Barrow Deeps
for mapId, size in pairs(NEW_RAIDS) do
	local m = maps[mapId]
	if instances[mapId] then
		if (instances[mapId].size or 0) == 0 then instances[mapId].size = size end
	elseif m and tonumber(m.InstanceType) == 2 then
		local name = m.MapName_lang
		local area = tonumber(m.AreaTableID)
		local dungeon = (area and Q.dungeonOfArea[area]) or dungeonByName[norm(name)]
		local inst = { map = mapId, name = name, raid = true, size = size, dungeon = dungeon, list = {} }
		if dungeon and Q.dungeons[dungeon] then
			local lv = Q.dungeons[dungeon].levels
			inst.levels = lv and { lv[1], lv[2] } or nil
		end
		instances[mapId] = inst
	end
end

---------------------------------------------------------------------------
-- Bosses: the QuestieDB NPC with the boss's name, inside the instance
---------------------------------------------------------------------------

local npcsByName = {}
for nid, n in pairs(db.Npc) do
	if type(n) == "table" and type(n[NK.name]) == "string" then
		local k = norm(n[NK.name])
		npcsByName[k] = npcsByName[k] or {}
		table.insert(npcsByName[k], nid)
	end
end

local function inside(nid, areas)
	local n = db.Npc[nid]
	local spawns = type(n) == "table" and n[NK.spawns]
	if not (areas and type(spawns) == "table") then return false end
	for area in pairs(spawns) do if areas[area] then return true end end
	return false
end

local function spawnless(nid)
	local s = db.Npc[nid][NK.spawns]
	return type(s) ~= "table" or next(s) == nil
end

-- An instance's own area: the client's, and QuestieDB's (Forever's newest
-- raids, Hyjal Summit and The Barrow Deeps, have none in the client's Map).
local function addOwnArea(areas, map)
	local own = tonumber(maps[map].AreaTableID)
	if own and own > 0 then areas[own] = true end
	if Q.areaOfInstance[map] then areas[Q.areaOfInstance[map]] = true end
end

-- In this order, the first rule that finds any:
--   1. an NPC of exactly the boss's name inside the instance;
--   2. one whose name starts with the boss's, or the boss's with its, inside
--      the instance (the client says "Kirtonos", QuestieDB "Kirtonos the Herald");
--   3. the only NPC of exactly that name anywhere, when QuestieDB has no
--      spawn for it (nothing places it elsewhere);
--   4. the creature the client's own achievements name for the fight ("The
--      Wild King" is creature 250079, whatever QuestieDB calls it), unless
--      QuestieDB places that creature somewhere else.
-- Fights named after a group or a title get the rest from MEMBERS.

-- Criteria: type 0 is "kill creature <Asset>", 165 "win encounter <Asset>";
-- CriteriaTree gives each its text. The fight's names are the encounter's own
-- and those of its type 165 criteria ("Elder Minderel" for 3342).
local creaturesByText, textsOf = {}, {}
do
	local criteria = {}
	for _, c in ipairs(csv("Criteria")) do criteria[c.ID] = c end
	for _, t in ipairs(csv("CriteriaTree")) do
		local c, text = criteria[t.CriteriaID], norm(t.Description_lang)
		local asset = c and tonumber(c.Asset)
		if asset and text ~= "" then
			if c.Type == "0" then
				creaturesByText[text] = creaturesByText[text] or {}
				creaturesByText[text][asset] = true
			elseif c.Type == "165" then
				textsOf[asset] = textsOf[asset] or {}
				textsOf[asset][text] = true
			end
		end
	end
end

-- The monsters of a fight named after a group or a title, by QuestieDB's
-- name, each inside the instance; or, where QuestieDB has the monster but no
-- place for it in the instance, by its creature id.
--   3340: the row's own name.
--   3341: QuestieDB's title for Anara Chillwind, "Priestess of the Eclipse".
--   3342: the row's own name; the client's achievement counts Elder Minderel.
--   3347: QuestieDB's titles: "Druid", "Augur", "Naturalist" and "Priestess
--         of Thorns"; the client's achievement counts Elder Sendariel.
--   3339: Hyjal's only two bosses in QuestieDB that no other fight has, and
--         one loot list for both ("Vaelorian's Clutches", "Basaltus' Seal").
local MEMBERS = {
	[3340] = { "Sylvestris Dusksong", "Stormwraith" },
	[3341] = { "Anara Chillwind" },
	[3342] = { "Ala'ro" },
	[3347] = { "Elder Sendariel", "Lady Starsong", "Baelin Ashleaf", "Mave Whisperwind" },
	[3339] = { "Basaltus", "Vaelorian" },
	-- Councils and fights the client names as a group. Their members are
	-- Classic's, each with its own drops in QuestieDB.
	[715] = { "Emperor Vek'lor", "Emperor Vek'nilash" }, -- Twin Emperors
	[710] = { "Lord Kri", "Princess Yauj", "Vem" }, -- Silithid Royalty
	[230] = { "Gorosh the Dervish", "Grizzle", "Eviscerator", "Ok'thor the Breaker", "Anub'shiah", "Hedrum the Creeper" }, -- Ring of Law
	[2791] = { "Watchman Doomgrip", "Warbringer Construct" }, -- The Vault
	[548] = { "Baelog", "Eric \"The Swift\"", "Olaf" }, -- The Lost Dwarves
	[2957] = { "Ogom the Wretched" }, -- with Jammal'an the Prophet; a player saw both drop in one fight
	[2954] = { "Gasher", "Loro", "Hukku", "Zolo", "Mijan", "Zul'Lor" }, -- Atal'ai Defenders
	[2742] = { "Sneed's Shredder" }, -- Sneed climbs out of it; a player saw its Buzzer Blade under this fight
	-- Forever's own: the client's row and QuestieDB spell the boss differently.
	[3453] = { "War Handler Ashka" }, -- "Handler Ashka"
	[3451] = { "Overlord Mugg" }, -- "Overseer Mugg"; the client's achievement says Overlord Mugg
	[3355] = { "The Baron" }, -- The Butcher; a player saw its drops at two Butcher kills
	[3499] = { "Tor'Rel" }, -- Ravasaur Hunters; a player saw its drop there
	[3485] = { "Darlissa" }, -- Torment of the Sayaad
	[3478] = { "Deathless Marrow" }, -- Deathless Guardians: the only one of them QuestieDB has
	[3063] = { "Gyth" }, -- Rend Blackhand rides him in; one fight
	[3301] = { "Arcanic Enigma" }, -- Mana Elemental; a player saw its robes there
	-- Creatures of this name QuestieDB has no place for, or (Gahz'ranka, the
	-- world bosses) a place that is not the client's map of the fight. Each
	-- is the only boss of its name.
	[788] = { 15082, 15083, 15084, 15085 }, -- Edge of Madness: Gri'lek, Hazza'rah, Renataki, Wushoolay
	[790] = { 15114 }, -- Gahz'ranka
	[3026] = { 12397 }, -- Lord Kazzak
	[3027] = { 6109 }, -- Azuregos
	[3079] = { 14435 }, -- Prince Thunderaan
	[3111] = { 14889 }, [3112] = { 14888 }, [3113] = { 14890 }, [3114] = { 14887 }, -- Emeriss, Lethon, Taerar, Ysondre
}

-- Bosses whose loot lies in a chest: QuestieDB's objects, by id.
local CHESTS = {
	[671] = { 179703 }, -- Majordomo Executus: Cache of the Firelord
	[1121] = { 181366 }, -- The Four Horsemen: Four Horsemen Chest
	[243] = { 169243 }, -- The Seven: Chest of The Seven
	[230] = { 181074 }, -- Ring of Law: Arena Spoils
	[2791] = { 161495, 160836 }, -- The Vault: Secret Safe, Relic Coffer
	[3348] = { 673725 }, -- Nythus the Dreambound: Dreambound Cache
	[3487] = { 665113 }, -- Del'lynar Songwood: Del'lynar's Effects
	[3760] = { 181083 }, -- Jarien and Sothos: Sothos and Jarien's Heirlooms
	[3490] = { 651023 }, -- Sonya Darkhallow: Cache of the Warden (it holds the Signet of Darkhallow)
}

local byRule, byCriteria = { 0, 0, 0, 0 }, {}
for id, enc in pairs(encounters) do
	local inst = instances[enc.map]
	local areas = {}
	for a in pairs(inst.dungeon and areasOf[inst.dungeon] or {}) do areas[a] = true end
	addOwnArea(areas, enc.map)
	local key = norm(enc.name)
	for _, nid in ipairs(npcsByName[key] or {}) do
		if inside(nid, areas) then enc.npcs[#enc.npcs + 1] = nid end
	end
	if #enc.npcs > 0 then byRule[1] = byRule[1] + 1 end
	if #enc.npcs == 0 and #key >= 5 then
		for k, list in pairs(npcsByName) do
			if k ~= key and (k:sub(1, #key) == key or (#k >= 5 and key:sub(1, #k) == k)) then
				for _, nid in ipairs(list) do if inside(nid, areas) then enc.npcs[#enc.npcs + 1] = nid end end
			end
		end
		if #enc.npcs > 0 then byRule[2] = byRule[2] + 1 end
	end
	local same = npcsByName[key]
	if #enc.npcs == 0 and same and #same == 1 and spawnless(same[1]) then
		enc.npcs[1] = same[1]
		byRule[3] = byRule[3] + 1
	end
	if #enc.npcs == 0 then
		local texts = { [key] = true }
		for text in pairs(textsOf[id] or {}) do texts[text] = true end
		local found = {}
		for text in pairs(texts) do
			for nid in pairs(creaturesByText[text] or {}) do
				if type(db.Npc[nid]) ~= "table" or spawnless(nid) or inside(nid, areas) then found[nid] = true end
			end
		end
		for nid in pairs(found) do enc.npcs[#enc.npcs + 1] = nid end
		if #enc.npcs > 0 then
			byRule[4] = byRule[4] + 1
			table.sort(enc.npcs)
			byCriteria[#byCriteria + 1] = ("%s (%s) = %s"):format(enc.name, inst.name, table.concat(enc.npcs, ", "))
		end
	end
	for _, name in ipairs(MEMBERS[id] or {}) do
		local found = false
		local byId = type(name) == "number"
		assert(not byId or type(db.Npc[name]) == "table", "QuestieDB has no creature " .. tostring(name))
		for _, nid in ipairs(byId and { name } or npcsByName[norm(name)] or {}) do
			if byId or inside(nid, areas) then
				found = true
				local have = false
				for _, n in ipairs(enc.npcs) do have = have or n == nid end
				if not have then enc.npcs[#enc.npcs + 1] = nid end
			end
		end
		assert(found, "no " .. name .. " inside " .. inst.name)
	end
	table.sort(enc.npcs)
	if #enc.npcs == 0 then unmatched[#unmatched + 1] = ("%s (%s)"):format(enc.name, inst.name) end
end
table.sort(unmatched)

-- Fights the client keeps one row for though two bosses drop loot in them:
-- the row's name -> the shown name and the other boss's QuestieDB name.
-- Forever's DungeonEncounter has no row for Scarlet Commander Mograine; the
-- "High Inquisitor Whitemane" row (450) is the Cathedral's last fight,
-- where he is fought first.
local PARTNERS = {
	["High Inquisitor Whitemane"] = { shown = "Mograine and Whitemane", also = "Scarlet Commander Mograine" },
}
for _, enc in pairs(encounters) do
	local p = PARTNERS[enc.name]
	if p then
		local inst = instances[enc.map]
		local areas = {}
		for a in pairs(inst.dungeon and areasOf[inst.dungeon] or {}) do areas[a] = true end
		addOwnArea(areas, enc.map)
		local found = false
		for _, nid in ipairs(npcsByName[norm(p.also)] or {}) do
			if inside(nid, areas) then enc.npcs[#enc.npcs + 1] = nid found = true end
		end
		assert(found, "no " .. p.also .. " inside " .. inst.name)
		table.sort(enc.npcs)
		enc.portraitName = enc.name
		enc.name = p.shown
	end
end

---------------------------------------------------------------------------
-- Drops, and the items as Forever's client knows them
---------------------------------------------------------------------------

local sparse, itemRows = {}, {}
for _, r in ipairs(csv("ItemSparse")) do sparse[tonumber(r.ID)] = r end
for _, r in ipairs(csv("Item")) do itemRows[tonumber(r.ID)] = r end

-- Chest contents: object id -> { item ids }, the same limit on sources.
local heldBy = {}
for iid, it in pairs(db.Item) do
	local from = type(it) == "table" and it[IK.objectDrops]
	if type(from) == "table" and #from > 0 and #from <= MAX_SOURCES and itemRows[iid] then
		for _, oid in ipairs(from) do
			heldBy[oid] = heldBy[oid] or {}
			table.insert(heldBy[oid], iid)
		end
	end
end
local chestDrops = 0
for eid, list in pairs(CHESTS) do
	assert(encounters[eid], "chests: no boss " .. eid)
	for _, oid in ipairs(list) do
		assert(type(db.Object[oid]) == "table" and heldBy[oid], ("chests: QuestieDB has no loot in object %d"):format(oid))
	end
end

local dropsOf = {} -- npc id -> { item ids }
for iid, it in pairs(db.Item) do
	local drops = type(it) == "table" and it[IK.npcDrops]
	if type(drops) == "table" and #drops > 0 and #drops <= MAX_SOURCES and itemRows[iid] then
		for _, nid in ipairs(drops) do
			dropsOf[nid] = dropsOf[nid] or {}
			table.insert(dropsOf[nid], iid)
		end
	end
end

-- Drops players saw in game and sent in (/pwloot export), checked by hand:
-- tools/data/reported-drops.lua. Each must name a boss of the client's list
-- and an item of Forever's Item table.
local reportedOf, nReported = {}, 0
do
	local list = assert(dofile("tools/data/reported-drops.lua"), "tools/data/reported-drops.lua returns no list")
	for _, r in ipairs(list) do
		local eid, ids, source = r[1], r[2], r[3]
		assert(encounters[eid], ("reported drops: no boss %s in the client's list"):format(tostring(eid)))
		assert(type(source) == "string" and source ~= "", ("reported drops for boss %d: say who saw them and when"):format(eid))
		reportedOf[eid] = reportedOf[eid] or {}
		for _, iid in ipairs(ids) do
			assert(itemRows[iid], ("reported drops for boss %d: item %d is not in Forever's Item table"):format(eid, iid))
			table.insert(reportedOf[eid], iid)
			nReported = nReported + 1
		end
	end
end

local items = {}
local function quality(iid) return sparse[iid] and tonumber(sparse[iid].OverallQualityID) or 0 end
local function byQuality(a, b)
	if quality(a) ~= quality(b) then return quality(a) > quality(b) end
	return a < b
end
local function addItem(iid)
	if items[iid] then return end
	-- The client ships only some items in ItemSparse (the rest reach it
	-- from the server in game); Item has them all. Where ItemSparse has
	-- none: the name and levels are QuestieDB's, the quality unknown (0)
	-- until the game tells the addon.
	local s, r, qd = sparse[iid], itemRows[iid], db.Item[iid] or {}
	local classes = s and tonumber(s.AllowableClass) or -1
	items[iid] = {
		(s and s.Display_lang ~= "" and s.Display_lang) or qd[IK.name] or "",
		s and tonumber(s.OverallQualityID) or 0,
		(s and tonumber(s.ItemLevel)) or qd[IK.itemLevel] or 0,
		(s and tonumber(s.RequiredLevel)) or qd[IK.requiredLevel] or 0,
		tonumber(r.InventoryType) or 0, tonumber(r.ClassID) or 0, tonumber(r.SubclassID) or 0,
		(classes > 0 and classes ~= 32767 and classes ~= 4095) and classes or nil,
	}
end
for eid, enc in pairs(encounters) do
	local set, list = {}, {}
	for _, nid in ipairs(enc.npcs) do
		for _, iid in ipairs(dropsOf[nid] or {}) do
			if not set[iid] then set[iid] = true list[#list + 1] = iid end
		end
	end
	for _, oid in ipairs(CHESTS[eid] or {}) do
		for _, iid in ipairs(heldBy[oid]) do
			if not set[iid] then set[iid] = true list[#list + 1] = iid chestDrops = chestDrops + 1 end
		end
	end
	for _, iid in ipairs(reportedOf[eid] or {}) do
		if not set[iid] then set[iid] = true list[#list + 1] = iid end
	end
	table.sort(list, byQuality)
	enc.items = list
	for _, iid in ipairs(list) do addItem(iid) end
end

---------------------------------------------------------------------------
-- One boss, many rows: the client keeps a row per version of a boss (the
-- dungeon's, twice in places, and a 10- or 20-player raid's), all with the
-- same monster and loot. Rows of one instance that share a name or a monster
-- are one boss: the dungeon row's id stays (the lowest id of 5 players or
-- fewer, else the lowest), and the others point at it in SAME, since the
-- game may report any of them at a kill.
---------------------------------------------------------------------------

-- Names the client spells two ways for one boss: QuestieDB's spelling.
local SPELLING = { geilhast = "gelihast" }

local same, nMerged = {}, 0
for _, inst in pairs(instances) do
	local groups, ofKey, ofNpc = {}, {}, {}
	for _, row in ipairs(inst.list) do
		local enc = encounters[row.id]
		local key = norm(enc.name)
		key = SPELLING[key] or key
		local g = ofKey[key]
		for _, nid in ipairs(enc.npcs) do g = g or ofNpc[nid] end
		if not g then g = {} groups[#groups + 1] = g end
		g[#g + 1] = row
		ofKey[key] = g
		for _, nid in ipairs(enc.npcs) do ofNpc[nid] = g end
	end
	local list = {}
	for _, g in ipairs(groups) do
		table.sort(g, function(a, b)
			local sa, sb = encounters[a.id].players <= 5, encounters[b.id].players <= 5
			if sa ~= sb then return sa end
			return a.id < b.id
		end)
		local keep = encounters[g[1].id]
		if #g > 1 then
			local npcSet, itemSet = {}, {}
			for _, n in ipairs(keep.npcs) do npcSet[n] = true end
			for _, i in ipairs(keep.items) do itemSet[i] = true end
			for k = 2, #g do
				local other = encounters[g[k].id]
				-- The row that found its monster has the right spelling.
				if #keep.npcs == 0 and #other.npcs > 0 then keep.name = other.name end
				for _, n in ipairs(other.npcs) do if not npcSet[n] then npcSet[n] = true keep.npcs[#keep.npcs + 1] = n end end
				for _, i in ipairs(other.items) do if not itemSet[i] then itemSet[i] = true keep.items[#keep.items + 1] = i end end
				same[g[k].id] = g[1].id
				encounters[g[k].id] = nil
				nMerged = nMerged + 1
			end
			table.sort(keep.npcs)
			keep.players = 0 -- every version
		end
		list[#list + 1] = g[1]
	end
	inst.list = list
end

---------------------------------------------------------------------------
-- Rares and others: an instance's gear that no boss drops and that at most
-- RARE_SOURCES monsters or chests anywhere hold (a rare spawn, a miniboss
-- with no fight of its own, a named mob). World drops and random-stat gear
-- ("of the Bear") stay out.
---------------------------------------------------------------------------

local others, nOthers, nOtherDrops = {}, 0, 0
do
	-- The instance of each area: the one with the most bosses where the client
	-- keeps two for one place (Naxxramas, Molten Core).
	local instOfArea, bossNpc, atBoss = {}, {}, {}
	for map, inst in pairs(instances) do
		inst.others = {}
		local areas = {}
		for a in pairs(inst.dungeon and areasOf[inst.dungeon] or {}) do areas[a] = true end
		addOwnArea(areas, map)
		for a in pairs(areas) do
			local other = instOfArea[a]
			if not other or #inst.list > #other.list or (#inst.list == #other.list and map < other.map) then instOfArea[a] = inst end
		end
	end
	for _, enc in pairs(encounters) do
		for _, n in ipairs(enc.npcs) do bossNpc[n] = true end
		for _, i in ipairs(enc.items) do atBoss[i] = true end
	end
	-- A stat's suffix ("of Intellect") marks a world green with random stats.
	local SUFFIX = { Intellect = true, Stamina = true, Strength = true, Agility = true, Spirit = true }
	local function wanted(iid, name)
		local r = itemRows[iid]
		local class = r and tonumber(r.ClassID)
		if not ((class == 2 or class == 4) and (tonumber(r.InventoryType) or 0) > 0) then return false end
		if sparse[iid] and quality(iid) < 2 then return false end
		return not name:find(" of the ") and not SUFFIX[name:match(" of (%a+)$") or ""]
	end
	local function add(nid, iid)
		local n = db.Npc[nid]
		local name, spawns = type(n) == "table" and n[NK.name], type(n) == "table" and n[NK.spawns]
		if type(name) ~= "string" or type(spawns) ~= "table" or bossNpc[nid] then return end
		local done = {}
		for area in pairs(spawns) do
			local inst = instOfArea[area]
			if inst and not done[inst] then
				done[inst] = true
				local o = inst.others[name]
				if not o then o = { id = nid, name = name, items = {}, has = {} } inst.others[name] = o end
				if not o.has[iid] then o.has[iid] = true o.items[#o.items + 1] = iid end
			end
		end
	end
	for iid, it in pairs(db.Item) do
		if type(it) == "table" and not atBoss[iid] and wanted(iid, tostring(it[IK.name])) then
			local npcs = type(it[IK.npcDrops]) == "table" and it[IK.npcDrops] or {}
			local objects = type(it[IK.objectDrops]) == "table" and it[IK.objectDrops] or {}
			if #npcs + #objects > 0 and #npcs + #objects <= RARE_SOURCES then
				for _, n in ipairs(npcs) do add(n, iid) end
			end
		end
	end
	for map, inst in pairs(instances) do
		local list = {}
		for _, o in pairs(inst.others) do table.sort(o.items, byQuality) list[#list + 1] = o end
		table.sort(list, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
		if #list > 0 then
			others[map] = list
			nOthers = nOthers + #list
			for _, o in ipairs(list) do for _, iid in ipairs(o.items) do addItem(iid) nOtherDrops = nOtherDrops + 1 end end
		end
	end
end

---------------------------------------------------------------------------
-- Wings: an instance whose parts are entered apart. Forever's client has
-- one map and one dungeon-finder entry (LFGDungeons 17) for Scarlet
-- Monastery. Players report Forever keeps its four wings (2026-11-13);
-- which boss is in which is Classic's, by boss name, not yet checked in
-- Forever. Every boss of the instance must be in a wing.
---------------------------------------------------------------------------

local WINGS_BY_NAME = {
	[189] = {
		{ "Graveyard", { "Interrogator Vishas", "Bloodmage Thalnos" } },
		{ "Library", { "Houndmaster Loksey", "Arcanist Doan" } },
		{ "Armory", { "Herod" } },
		{ "Cathedral", { "High Inquisitor Fairbanks", "Mograine and Whitemane" } },
	},
}
local wings = {}
for map, parts in pairs(WINGS_BY_NAME) do
	local inst = assert(instances[map], "no instance " .. map)
	local byName, placed = {}, {}
	for _, row in ipairs(inst.list) do byName[encounters[row.id].name] = row.id end
	wings[map] = {}
	for _, w in ipairs(parts) do
		local ids = {}
		for _, name in ipairs(w[2]) do
			local id = assert(byName[name], "no boss " .. name .. " in " .. inst.name)
			ids[#ids + 1] = id
			placed[id] = true
		end
		wings[map][#wings[map] + 1] = { name = w[1], ids = ids }
	end
	for _, row in ipairs(inst.list) do
		assert(placed[row.id], encounters[row.id].name .. " of " .. inst.name .. " is in no wing")
	end
end

---------------------------------------------------------------------------
-- Writing
---------------------------------------------------------------------------

local function sortedKeys(t)
	local list = {}
	for k in pairs(t) do list[#list + 1] = k end
	table.sort(list)
	return list
end

local function list(t)
	local out = {}
	for i, v in ipairs(t) do out[i] = ("%d"):format(v) end
	return "{" .. table.concat(out, ",") .. "}"
end

-- Dungeons by their level, then raids by theirs; ties by name.
local order = {}
for _, inst in pairs(instances) do
	table.sort(inst.list, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.id < b.id end)
	order[#order + 1] = inst
end
table.sort(order, function(a, b)
	if a.raid ~= b.raid then return not a.raid end
	local la, lb = a.levels and a.levels[1] or 99, b.levels and b.levels[1] or 99
	if la ~= lb then return la < lb end
	return a.name < b.name
end)

---------------------------------------------------------------------------
-- Portraits: the Encounter Journal's boss art, by the boss's name
---------------------------------------------------------------------------

local portraits, nPortraits = {}, 0
do
	local path = WAGO .. "/ej-boss-files.json"
	local fh = assert(io.open(path, "rb"), "missing " .. path .. " (npm run loot downloads it)")
	local text = fh:read("*a")
	fh:close()
	local function key(s) return tostring(s or ""):lower():gsub("[^%w]", "") end
	local byKey = {} -- name key -> lowest file id
	for id, file in text:gmatch('"(%d+)"%s*:%s*"([^"]+)"') do
		local name = file:gsub("\\/", "/"):lower():match("^interface/encounterjournal/ui%-ej%-boss%-(.+)%.blp$")
		if name then
			local k, n = key(name), tonumber(id)
			if not byKey[k] or n < byKey[k] then byKey[k] = n end
		end
	end
	for id, e in pairs(encounters) do
		local n = e.portraitName or e.name
		local fid = byKey[key(n)] or byKey[key((n:gsub("^[Tt]he ", "")))]
		if fid then portraits[id] = fid nPortraits = nPortraits + 1 end
	end
end

local f = assert(io.open(OUT, "wb"))
f:write("-- GENERATED by tools/data/loot.lua (npm run loot). Do not edit by hand:\n")
f:write("-- change the generator or its sources and rebuild.\n")
f:write("--\n")
f:write(("-- Instances, bosses and items: Forever's client tables Map, Difficulty, DungeonEncounter,\n-- Criteria, CriteriaTree, ItemSparse and Item (build %s, via wago.tools; (c) Blizzard Entertainment).\n"):format(build))
f:write(("-- Who drops what: QuestieDB's Forever data (commit %s), by the Questie team\n-- and contributors, used under GPL-3.0 (THIRD_PARTY.md). It has no drop chances.\n"):format(commit))
f:write(("-- Also: %d drops players saw in game and sent in (tools/data/reported-drops.lua).\n"):format(nReported))
f:write("-- Nothing here comes from AtlasLoot or Wowhead.\n")
f:write("--\n")
f:write("--   INSTANCES[i]     = { map, name, raid, size, { lowLevel, highLevel } | nil, { encounter ids } }\n")
f:write("--   ENCOUNTERS[id]   = { name, map, players (0: the instance's own size), { npc ids }, { item ids } }\n")
f:write("--   OTHERS[map]      = { { npc id, name, { item ids } }, ... }: gear in the instance that no\n")
f:write("--                      boss drops: rare spawns and named monsters\n")
f:write("--   CHESTS[id]       = the chest a boss's loot lies in, by name\n")
f:write("--   ITEMS[id]        = { name, quality, itemLevel, requiredLevel, inventoryType, class, subClass, classMask | nil }\n")
f:write("--   PORTRAITS[id]    = file id of the boss's Encounter Journal art (UI-EJ-BOSS-<name>), by its name; from\n")
f:write("--                      the game's file list, which may hold files Forever lacks (the addon checks)\n")
f:write("--   WINGS[map]      = { { name, { encounter ids } }, ... }: the parts entered apart (players report\n")
f:write("--                      Forever's wings; the bosses in each are Classic's)\n")
f:write("--   SAME[id]         = the boss this id is another row of (the client keeps a row per version;\n")
f:write("--                      the game may report any of them at a kill)\n")
f:write("\nlocal ADDON, ns = ...\nlocal D = {}\nns.LootData = D\n\n")
f:write(("D.BUILD = %q\nD.QUESTIEDB = %q\n\n"):format(build, commit))

f:write("D.INSTANCES = {\n")
for _, inst in ipairs(order) do
	local ids = {}
	for i, e in ipairs(inst.list) do ids[i] = e.id end
	f:write(("\t{ %d, %q, %s, %d, %s, %s },\n"):format(inst.map, inst.name, tostring(inst.raid), inst.size,
		inst.levels and ("{ %d, %d }"):format(inst.levels[1], inst.levels[2]) or "nil", list(ids)))
end
f:write("}\n\n")

f:write("D.ENCOUNTERS = {\n")
for _, id in ipairs(sortedKeys(encounters)) do
	local e = encounters[id]
	f:write(("\t[%d] = { %q, %d, %d, %s, %s },\n"):format(id, e.name, e.map, e.players, list(e.npcs), list(e.items)))
end
f:write("}\n\n")

f:write("D.OTHERS = {\n")
for _, map in ipairs(sortedKeys(others)) do
	f:write(("\t[%d] = {\n"):format(map))
	for _, o in ipairs(others[map]) do f:write(("\t\t{ %d, %q, %s },\n"):format(o.id, o.name, list(o.items))) end
	f:write("\t},\n")
end
f:write("}\n\n")

f:write("D.CHESTS = {\n")
for _, id in ipairs(sortedKeys(CHESTS)) do
	local names = {}
	for i, oid in ipairs(CHESTS[id]) do names[i] = db.Object[oid][1] end
	f:write(("\t[%d] = %q,\n"):format(same[id] or id, table.concat(names, ", ")))
end
f:write("}\n\n")

f:write("D.PORTRAITS = {\n")
for _, id in ipairs(sortedKeys(portraits)) do f:write(("\t[%d] = %d,\n"):format(id, portraits[id])) end
f:write("}\n\n")

f:write("D.SAME = {\n")
for _, id in ipairs(sortedKeys(same)) do f:write(("\t[%d] = %d,\n"):format(id, same[id])) end
f:write("}\n\n")

f:write("D.WINGS = {\n")
for _, map in ipairs(sortedKeys(wings)) do
	local parts = {}
	for i, w in ipairs(wings[map]) do parts[i] = ("{ %q, %s }"):format(w.name, list(w.ids)) end
	f:write(("\t[%d] = { %s },\n"):format(map, table.concat(parts, ", ")))
end
f:write("}\n\n")

f:write("D.ITEMS = {\n")
for _, id in ipairs(sortedKeys(items)) do
	local it = items[id]
	f:write(("\t[%d] = { %q, %d, %d, %d, %d, %d, %d%s },\n"):format(id, it[1], it[2], it[3], it[4], it[5], it[6], it[7],
		it[8] and (", %d"):format(it[8]) or ""))
end
f:write("}\n")
f:close()

-- Counted on what the file holds: after the rows of one boss are one.
local nInst, nEnc = 0, 0
local matched, withLoot, drops = 0, 0, 0
for _ in pairs(instances) do nInst = nInst + 1 end
for _, enc in pairs(encounters) do
	nEnc = nEnc + 1
	if #enc.npcs > 0 then matched = matched + 1 end
	if #enc.items > 0 then withLoot = withLoot + 1 end
	drops = drops + #enc.items
end
log(("wrote %s: %d instances, %d bosses (%d matched to a monster, %d with loot), %d drops of %d items"):format(
	OUT, nInst, nEnc, matched, withLoot, drops, (function() local n = 0 for _ in pairs(items) do n = n + 1 end return n end)()))
log(("reported drops added: %d, from bosses' chests: %d"):format(nReported, chestDrops))
log(("rares and others: %d monsters in the instances, %d drops"):format(nOthers, nOtherDrops))
log(("rows merged into the boss they repeat: %d"):format(nMerged))
log(("portraits found by name: %d of %d bosses"):format(nPortraits, nEnc))
log(("bosses matched by name inside: %d, by a longer or shorter name inside: %d, by a unique name with no spawn: %d, by the client's achievements: %d"):format(byRule[1], byRule[2], byRule[3], byRule[4]))
table.sort(byCriteria)
log("matched by the client's achievements: " .. table.concat(byCriteria, "; "))
for k in pairs(skippedMaps) do log("left out: " .. k) end
log(("no monster in the data for %d bosses: %s"):format(#unmatched, table.concat(unmatched, "; ")))
