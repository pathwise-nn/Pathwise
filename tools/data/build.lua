-- Builds Pathwise/Data/Data.lua from QuestieDB's Forever sources.
--
--   lua5.1 tools/data/build.lua [questiedb-dir] [output-file]
--   (defaults: data/sources/questiedb, Pathwise/Data/Data.lua; run from the repo root)
--
-- What it does, in QuestieDB's own order (src/config.lua ownedCorrections):
--   1. loads the schemas (src/meta) and constants (src/corrections/enum);
--   2. loads the four Forever entity files (data/Forever/*.lua);
--   3. applies every Forever Static Correction, replacement fields and the
--      _add/_remove operations (src/corrections/tablePatch.lua's rules);
--   4. maps Questie's AreaTable zone ids to the game's UiMap ids
--      (support/Forever/Zones/areaIdToUiMapId.lua, overrides first);
--   5. writes only what Pathwise reads, as plain Lua tables.
-- Not applied: Dynamic Corrections (LoadFactionFixes, LoadDynamic), which
-- QuestieDB runs in the game per character. Documented in docs/DATA.md.
--
-- Every QuestieDB file is run in a sandbox: an environment holding only pure
-- functions (no io, os, require, load, dofile, debug), so a data file can do
-- nothing but build tables.

local SRC = arg[1] or "data/sources/questiedb"
local OUT = arg[2] or "Pathwise/Data/Data.lua"

local function log(...) io.stderr:write(table.concat({ ... }, " "), "\n") end

---------------------------------------------------------------------------
-- Sandbox
---------------------------------------------------------------------------

local SAFE = {
	pairs = pairs, ipairs = ipairs, next = next, type = type, tostring = tostring, tonumber = tonumber,
	select = select, unpack = unpack, error = error, assert = assert, pcall = pcall,
	setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal,
	string = { format = string.format, sub = string.sub, gsub = string.gsub, find = string.find, match = string.match,
		gmatch = string.gmatch, lower = string.lower, upper = string.upper, len = string.len, rep = string.rep,
		byte = string.byte, char = string.char, reverse = string.reverse },
	table = { insert = table.insert, remove = table.remove, concat = table.concat, sort = table.sort },
	math = { floor = math.floor, ceil = math.ceil, max = math.max, min = math.min, abs = math.abs,
		huge = math.huge, sqrt = math.sqrt, fmod = math.fmod, pi = math.pi },
}

local function env(extra)
	local e = {}
	for k, v in pairs(SAFE) do e[k] = v end
	for k, v in pairs(extra or {}) do e[k] = v end
	e._G = e
	return e
end

local function readFile(path)
	local f = assert(io.open(SRC .. "/" .. path, "rb"), "missing " .. SRC .. "/" .. path)
	local text = f:read("*a")
	f:close()
	return text
end

-- Runs a QuestieDB file in a sandbox `e`, passing `...` = (name, namespace).
local function run(path, e, ...)
	local chunk, err = loadstring(readFile(path), "@" .. path)
	if not chunk then error(err, 0) end
	setfenv(chunk, e)
	return chunk(...)
end

-- A string holding `return { ... }` (QuestieDB's deferred tables).
local function runString(text, name, e)
	local chunk, err = loadstring(text, "=" .. name)
	if not chunk then error(err, 0) end
	setfenv(chunk, e or env())
	return chunk()
end

---------------------------------------------------------------------------
-- Schemas and constants
---------------------------------------------------------------------------

local Lib = { Meta = {}, Enum = nil }
local ENTITIES = {
	{ name = "Quest", keysField = "questKeys", dataField = "questData", meta = "questMeta", file = "foreverQuestDB" },
	{ name = "Npc", keysField = "npcKeys", dataField = "npcData", meta = "npcMeta", file = "foreverNpcDB" },
	{ name = "Item", keysField = "itemKeys", dataField = "itemData", meta = "itemMeta", file = "foreverItemDB" },
	{ name = "Object", keysField = "objectKeys", dataField = "objectData", meta = "objectMeta", file = "foreverObjectDB" },
}
local metaOf = {}
for _, t in ipairs(ENTITIES) do
	metaOf[t.name] = run("src/meta/" .. t.meta .. ".lua", env(), "QuestieDB", Lib)
end

for _, f in ipairs({ "constants", "items", "npcs", "quests", "professions", "factions", "zones", "phases", "icons", "waypoints", "expansions" }) do
	run("src/corrections/enum/" .. f .. ".lua", env(), "QuestieDB", Lib)
end
local C = assert(Lib.Enum, "constants did not load")

-- Forever reads its own tables first, then Classic's (config: rules = "Classic").
local function pick(name)
	if name ~= "classKeys" and name ~= "npcFlags" and C[name] ~= nil then return C[name] end
	local v = C.byExpansion.Forever[name]
	if v == nil then v = C.byExpansion.Classic[name] end
	return v
end

-- Field keys with the operation aliases: name_add = i + 1000, name_remove = i - 1000.
local keys = {}
for _, t in ipairs(ENTITIES) do
	local k = {}
	for name, i in pairs(metaOf[t.name].keys) do
		k[name], k[name .. "_add"], k[name .. "_remove"] = i, i + 1000, i - 1000
	end
	keys[t.name] = k
end

---------------------------------------------------------------------------
-- Entity data
---------------------------------------------------------------------------

local captured = { Quest = {}, Npc = {}, Item = {}, Object = {} }
local QuestieDB = {
	questKeys = keys.Quest, npcKeys = keys.Npc, itemKeys = keys.Item, objectKeys = keys.Object,
	raceKeys = pick("raceKeys"), classKeys = pick("classKeys"), sortKeys = pick("sortKeys"),
	specialFlags = pick("specialFlags"), factionIDs = pick("factionIDs"), questFlags = pick("questFlags"),
	npcFlags = pick("npcFlags"), npcRanks = pick("npcRanks"), itemClasses = pick("itemClasses"), waypointPresets = pick("waypointPresets"),
	questData = captured.Quest, npcData = captured.Npc, itemData = captured.Item, objectData = captured.Object,
}
local hints = { killCreditObjectiveFirst = {}, objectObjectiveFirst = {}, itemObjectiveFirst = {}, eventObjectiveFirst = {}, spellObjectiveFirst = {} }
local modules = {
	QuestieDB = QuestieDB,
	ZoneDB = { zoneIDs = pick("zoneIDs"), private = {} },
	QuestieProfessions = { professionKeys = pick("professionKeys"), specializationKeys = pick("specializationKeys"), rankNames = pick("rankNames") },
	QuestieCorrections = hints,
	Phasing = { phases = pick("phases") },
	l10n = setmetatable({}, { __call = function(_, text) return text end }),
	Expansions = { Era = 1, Classic = 1, Tbc = 2, Wotlk = 3, Cata = 4, MoP = 5, Current = 1 },
}
local Loader = {
	ImportModule = function(_, name) modules[name] = modules[name] or {} return modules[name] end,
	CreateModule = function(_, name) modules[name] = modules[name] or {} return modules[name] end,
}
local questie = {}
for k, v in pairs(C.iconTypes or {}) do questie[k] = v end
local function questieEnv() return env({ QuestieLoader = Loader, Questie = questie }) end

local db = {}
for _, t in ipairs(ENTITIES) do
	-- The file sets QuestieDB[<keysField>] (ignored: the schema is authoritative)
	-- and QuestieDB[<dataField>] = "return { ... }".
	local holder = { questKeys = {}, npcKeys = {}, itemKeys = {}, objectKeys = {} }
	local e = env({ QuestieLoader = { ImportModule = function() return holder end, CreateModule = function() return holder end } })
	run("data/Forever/" .. t.file .. ".lua", e)
	local text = holder[t.dataField]
	assert(type(text) == "string", t.file .. ": no " .. t.dataField)
	db[t.name] = runString(text, t.file)
	local n = 0
	for _ in pairs(db[t.name]) do n = n + 1 end
	log(("loaded %d %s rows"):format(n, t.name))
end

---------------------------------------------------------------------------
-- Static Corrections
---------------------------------------------------------------------------

local OFFSET = 1000
local grouped = { questgivers = true, objectives = true, spawnlist = true, waypointlist = true }
local atomic = { pair = true, trigger = true }

local function copy(v)
	if type(v) ~= "table" then return v end
	local o = {}
	for k, c in pairs(v) do o[k] = copy(c) end
	return o
end

local function equal(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not equal(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function contains(list, v)
	for _, x in ipairs(list or {}) do if equal(x, v) then return true end end
	return false
end

-- One list (or atomic value) with additions and removals applied.
local function patchList(current, add, remove, isAtomic)
	if isAtomic then
		if remove and next(remove) and equal(current, remove) then current = nil end
		if add and next(add) then current = copy(add) end
		return current
	end
	local kept = {}
	for _, v in ipairs(current or {}) do if not contains(remove, v) then kept[#kept + 1] = v end end
	for _, v in ipairs(add or {}) do if not contains(kept, v) then kept[#kept + 1] = copy(v) end end
	return next(kept) and kept or nil
end

-- A spawn list's groups are keyed by zone, a giver list's by position.
local function patchField(meta, field, existing, add, remove)
	local shape = meta.structures[field]
	if grouped[shape] then
		local out = copy(existing or {})
		local touched = {}
		for g in pairs(add or {}) do touched[g] = true end
		for g in pairs(remove or {}) do touched[g] = true end
		for g in pairs(touched) do
			local objectivePair = shape == "objectives" and g == 4
			out[g] = patchList(out[g], add and add[g], remove and remove[g], objectivePair)
		end
		return next(out) and out or nil
	end
	return patchList(existing, add, remove, atomic[shape])
end

local stats = { rows = 0, fields = 0, ops = 0, created = 0, providers = 0 }

local function applyRow(datatype, id, fields, options)
	local meta = metaOf[datatype]
	local rows = db[datatype]
	local row = rows[id]
	if not row then
		if options and options.noNewEntries then return end
		row = {}
		rows[id] = row
		stats.created = stats.created + 1
	end
	stats.rows = stats.rows + 1
	local ops = {}
	for key, value in pairs(fields) do
		if type(key) == "number" and (key <= 0 or key >= OFFSET) then
			local field = key >= OFFSET and key - OFFSET or key + OFFSET
			ops[field] = ops[field] or {}
			ops[field][key >= OFFSET and "add" or "remove"] = value
		elseif type(key) == "number" then
			if not (options and options.noOverwrites and row[key] ~= nil) then
				row[key] = copy(value)
				stats.fields = stats.fields + 1
			end
		end
	end
	for field, op in pairs(ops) do
		row[field] = patchField(meta, field, row[field], op.add, op.remove)
		stats.ops = stats.ops + 1
	end
end

-- QuestieDB's ownedCorrections for Forever, Static functions, in order.
local PROVIDERS = {
	{ "Forever/legacy/classicQuestFixes.lua", "QuestieQuestFixes", "Quest", { "Load" } },
	{ "Forever/legacy/classicNPCFixes.lua", "QuestieNPCFixes", "Npc", { "Load" } },
	{ "Forever/legacy/classicItemFixes.lua", "QuestieItemFixes", "Item", { "Load" } },
	{ "Forever/legacy/classicObjectFixes.lua", "QuestieObjectFixes", "Object", { "Load" } },
	{ "Forever/legacy/classicQuestReputationFixes.lua", "QuestieClassicQuestReputationFixes", "Quest", { "Load" } },
	{ "Forever/legacy/itemStartFixes.lua", "QuestieItemStartFixes", "Item", { "LoadAutomaticQuestStarts" }, { noNewEntries = true, noOverwrites = true } },
	{ "Forever/generated/foreverBaseNpc.lua", "ForeverBaseNpc", "Npc", { "Load" } },
	{ "Forever/generated/foreverBaseObject.lua", "ForeverBaseObject", "Object", { "Load" } },
	{ "Forever/generated/foreverBaseQuest.lua", "ForeverBaseQuest", "Quest", { "Load" } },
	{ "Forever/generated/foreverBaseItem.lua", "ForeverBaseItem", "Item", { "Load" } },
	{ "Forever/traces/foreverQuestTraces.lua", "ForeverQuestTraces", "Quest", { "Load" } },
	{ "Forever/traces/foreverNpcTraces.lua", "ForeverNpcTraces", "Npc", { "Load" } },
	{ "Forever/traces/foreverItemTraces.lua", "ForeverItemTraces", "Item", { "Load" } },
	{ "Forever/traces/foreverObjectTraces.lua", "ForeverObjectTraces", "Object", { "Load" } },
	{ "Forever/foreverQuestFixes.lua", "ForeverQuestFixes", "Quest", { "Load" } },
	{ "Forever/foreverNPCFixes.lua", "ForeverNpcFixes", "Npc", { "Load" } },
	{ "Forever/foreverItemFixes.lua", "ForeverItemFixes", "Item", { "Load" } },
	{ "Forever/foreverObjectFixes.lua", "ForeverObjectFixes", "Object", { "Load" } },
}

for _, p in ipairs(PROVIDERS) do
	local file, module, datatype, fns, options = p[1], p[2], p[3], p[4], p[5]
	for _, buf in pairs(captured) do for k in pairs(buf) do buf[k] = nil end end
	run("src/corrections/" .. file, questieEnv())
	local mod = modules[module]
	for _, fn in ipairs(fns) do
		assert(mod and type(mod[fn]) == "function", file .. ": no " .. module .. ":" .. fn)
		local result = mod[fn](mod)
		for _, buf in pairs({ captured[datatype] }) do
			for id, row in pairs(buf) do
				if type(row) == "table" and not db[datatype][id] then db[datatype][id] = copy(row) stats.created = stats.created + 1 end
			end
		end
		for id, fields in pairs(result or {}) do
			if type(fields) == "table" then applyRow(datatype, id, fields, options) end
		end
	end
	stats.providers = stats.providers + 1
end
log(("applied %d providers: %d rows, %d replaced fields, %d add/remove operations, %d new entities"):format(
	stats.providers, stats.rows, stats.fields, stats.ops, stats.created))

---------------------------------------------------------------------------
-- Zones: AreaTable id -> UiMap id
---------------------------------------------------------------------------

local zoneEnv = env({ QuestieLoader = Loader })
modules.ZoneDB.private = {}
run("support/Forever/Zones/areaIdToUiMapId.lua", zoneEnv)
local priv = modules.ZoneDB.private
local areaToMap = runString(assert(priv.areaIdToUiMapId, "no areaIdToUiMapId"), "areaIdToUiMapId")
for area, map in pairs(runString(priv.areaIdToUiMapIdOverride or "return {}", "override")) do areaToMap[area] = map end

local function mapOf(area)
	local m = area and areaToMap[area]
	if not m or m == 0 then return nil end
	return m
end

---------------------------------------------------------------------------
-- What Pathwise ships
---------------------------------------------------------------------------

local QK, NK, OK, IK = metaOf.Quest.keys, metaOf.Npc.keys, metaOf.Object.keys, metaOf.Item.keys
local MAX_SPAWNS = 12 -- per map per entity, spread over the list

local function round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- { [uiMap] = { x, y, x, y, ... } }, at most MAX_SPAWNS points per map.
local function spawnsOf(spawns)
	if type(spawns) ~= "table" then return nil end
	local out, any = {}, false
	for area, list in pairs(spawns) do
		local map = mapOf(area)
		if map and type(list) == "table" and #list > 0 then
			local pts = out[map] or {}
			local step = math.max(1, math.floor(#list / MAX_SPAWNS))
			for i = 1, #list, step do
				local c = list[i]
				if type(c) == "table" and c[1] and c[2] and c[1] >= 0 and c[2] >= 0 and #pts < MAX_SPAWNS * 2 then
					pts[#pts + 1] = round2(c[1])
					pts[#pts + 1] = round2(c[2])
				end
			end
			if #pts > 0 then out[map] = pts any = true end
		end
	end
	return any and out or nil
end

local function ids(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	local out = {}
	for _, v in ipairs(list) do if type(v) == "number" then out[#out + 1] = v end end
	return #out > 0 and out or nil
end

local npcsUsed, objectsUsed, itemsUsed = {}, {}, {}
local quests = {}
for id, q in pairs(db.Quest) do
	if type(q) == "table" and type(q[QK.name]) == "string" then
		local starts = q[QK.startedBy] or {}
		local ends = q[QK.finishedBy] or {}
		local objectives = {}
		local o = q[QK.objectives] or {}
		for _, row in ipairs(o[1] or {}) do objectives[#objectives + 1] = { "m", row[1], row[2] } npcsUsed[row[1]] = true end
		for _, row in ipairs(o[2] or {}) do objectives[#objectives + 1] = { "o", row[1], row[2] } objectsUsed[row[1]] = true end
		for _, row in ipairs(o[3] or {}) do objectives[#objectives + 1] = { "i", row[1], row[2] } itemsUsed[row[1]] = true end
		for _, row in ipairs(o[5] or {}) do
			objectives[#objectives + 1] = { "k", row[2], row[3], ids(row[1]) }
			for _, n in ipairs(row[1] or {}) do npcsUsed[n] = true end
		end
		for _, n in ipairs(starts[1] or {}) do npcsUsed[n] = true end
		for _, n in ipairs(ends[1] or {}) do npcsUsed[n] = true end
		for _, n in ipairs(starts[2] or {}) do objectsUsed[n] = true end
		for _, n in ipairs(ends[2] or {}) do objectsUsed[n] = true end
		local zone = q[QK.zoneOrSort]
		quests[id] = {
			q[QK.name], q[QK.questLevel] or 0, q[QK.requiredLevel] or 0,
			q[QK.requiredRaces] or 0, q[QK.requiredClasses] or 0,
			(type(zone) == "number" and zone > 0) and mapOf(zone) or nil,
			ids(starts[1]), ids(starts[2]), ids(starts[3]), ids(ends[1]), ids(ends[2]),
			#objectives > 0 and objectives or nil,
			ids(q[QK.preQuestSingle]), ids(q[QK.preQuestGroup]), ids(q[QK.exclusiveTo]),
			q[QK.specialFlags] ~= 0 and q[QK.specialFlags] or nil,
			q[QK.breadcrumbForQuestId] ~= 0 and q[QK.breadcrumbForQuestId] or nil,
			q[QK.nextQuestInChain] ~= 0 and q[QK.nextQuestInChain] or nil,
			(type(q[QK.objectivesText]) == "table" and q[QK.objectivesText][1]) or nil,
		}
		for _, item in ipairs(starts[3] or {}) do itemsUsed[item] = true end
	end
end

-- What the Forever client's own tables say (data/client.lua, made by
-- tools/data/client.js): the levels Blizzard gives each dungeon and every
-- quest id the client knows.
local client = dofile("data/client.lua")

-- Quests the data has but nobody can take in Forever: left in the data (a
-- quest log that has one still shows it), never suggested. One is closed when
--   * the client has no such quest (QuestV2; it lists only quests that count
--     as done once, so repeatable and event quests are left alone), or
--   * its name says so (<NYI>, <UNUSED>, REUSE), or
--   * it is one of Season of Discovery's Nightmare Incursion missions,
-- and no player has ever handed it in (QuestieDB's quest XP, measured from
-- players' own trace files).
local measured = {}
do
	modules.QuestXP = { db = {} }
	run("support/Forever/QuestXP/xpDB-traces.lua", env({ QuestieLoader = Loader }))
	measured = modules.QuestXP.db
end
-- Taken by players in Forever, though the rule would close it: Veenix's
-- lockpicks for the Horn of Xelthos (the route is players' own reports; the
-- quest can be done again, which the data does not say).
local TAKEN = { [78270] = true }
local closed, nClosed = {}, 0
do
	local known = {}
	for i = 1, #client.quests, 2 do for id = client.quests[i], client.quests[i + 1] do known[id] = true end end
	for id, q in pairs(quests) do
		local name = q[1]
		local dead = (not q[16] and not known[id]) or name:find("<NYI>") or name:find("<UNUSED>") or name:find("^REUSE")
			or name:find("^%a+ Mission [IVX]+: ")
		if dead and not measured[id] and not TAKEN[id] then closed[id] = true nClosed = nClosed + 1 end
		-- The level players' logs showed wins over the older one.
		if measured[id] and q[2] > 0 and measured[id][1] > 0 then q[2] = measured[id][1] end
	end
	log(("%d quests nobody can take in Forever (%d of the data's quests measured by players)"):format(nClosed, (function() local n = 0 for id in pairs(measured) do if quests[id] then n = n + 1 end end return n end)()))
end

-- Items an objective needs: where they drop.
local items = {}
for id in pairs(itemsUsed) do
	local it = db.Item[id]
	if type(it) == "table" and it[IK.name] then
		local drops = ids(it[IK.npcDrops])
		local objs = ids(it[IK.objectDrops])
		if drops then while #drops > 8 do table.remove(drops) end for _, n in ipairs(drops) do npcsUsed[n] = true end end
		if objs then while #objs > 8 do table.remove(objs) end for _, n in ipairs(objs) do objectsUsed[n] = true end end
		items[id] = { it[IK.name], drops, objs }
	end
end

-- Weapons and armour (item class 2 and 4) a player can get while levelling:
-- the facts Pathwise Gear's "Best in Slot (Level)" list needs to say where an
-- item comes from. Stats, slot and quality are read from the game client in
-- game (C_Item), so they are always Forever's own.
--   gear[id] = { requiredLevel, itemLevel, class, subClass, rewardQuests,
--                dropNpcs (nil when it drops from many: a world drop), vendors,
--                worldDrop, dungeon (area id, filled in below) }
local gear = {}
local MAX_DROPS = 6
for id, it in pairs(db.Item) do
	if type(it) == "table" and it[IK.name] then
		local class, req = it[IK.class], it[IK.requiredLevel] or 0
		if (class == 2 or class == 4) and req <= 60 then
			local quests = ids(it[IK.questRewards])
			if quests then
				for i = #quests, 1, -1 do if closed[quests[i]] then table.remove(quests, i) end end
				if #quests == 0 then quests = nil end
			end
			local drops = ids(it[IK.npcDrops])
			local vendors = ids(it[IK.vendors])
			if quests or drops or vendors then
				local world = drops and #drops > MAX_DROPS or nil
				if world then drops = nil end
				if quests then while #quests > 3 do table.remove(quests) end end
				if vendors then while #vendors > 3 do table.remove(vendors) end end
				for _, n in ipairs(drops or {}) do npcsUsed[n] = true end
				for _, n in ipairs(vendors or {}) do npcsUsed[n] = true end
				gear[id] = { req, it[IK.itemLevel] or 0, class, it[IK.subClass] or 0, quests, drops, vendors, world }
			end
		end
	end
end

-- Crafted weapons and armour (data/recipes.lua, from the Forever client's
-- tables by tools/data/recipes.js). Kept when QuestieDB's Forever data knows
-- the item made, which is also the evidence a Season of Discovery recipe is
-- in Forever. The recipe item that teaches it (QuestieDB's teachesSpell),
-- with where it drops or is sold, goes in `items`.
--   gear[id][10] = { skillLine, skill, spell, recipeItem, sod, bindsOnPickup }
-- The item made is kept when it is a weapon or armour by QuestieDB's facts or,
-- for items QuestieDB does not know (most Season of Discovery ones), the
-- client's own tables. Season of Discovery recipes are marked `sod`: the
-- client has them, some were found in Forever, not all are confirmed.
local crafted, sodKept = 0, 0
do
	local f = io.open("data/recipes.lua", "rb")
	if f then
		f:close()
		local R = dofile("data/recipes.lua")
		-- One recipe item per spell: one someone sells, else one that drops,
		-- else the lowest id (QuestieDB says where each comes from).
		local function rank(x)
			local t = db.Item[x]
			if type(t) ~= "table" then return 3 end
			return (ids(t[IK.vendors]) and 0) or (ids(t[IK.npcDrops]) and 1) or 2
		end
		for spell, r in pairs(R.recipes) do
			local line, skill, made, auto, sod = r[1], r[2], r[3], r[4], r[5]
			-- The item made: QuestieDB's facts, else the client's own (Item, ItemSparse).
			local it = db.Item[made]
			local class = (type(it) == "table" and it[IK.class]) or r[6]
			local sub = (type(it) == "table" and it[IK.subClass]) or r[7] or 0
			local req = (type(it) == "table" and it[IK.requiredLevel]) or r[8] or 0
			local ilvl = (type(it) == "table" and it[IK.itemLevel]) or r[9] or 0
			if (class == 2 or class == 4) and req <= 60 then
				local g = gear[made]
				if not g then
					g = { req, ilvl, class, sub }
					gear[made] = g
				end
				local recipeItem
				if not auto then
					for _, x in ipairs(r[11] or {}) do
						if not recipeItem or rank(x) < rank(recipeItem) then recipeItem = x end
					end
				end
				if not g[10] or skill < g[10][2] then
					g[10] = { line, skill, spell, recipeItem, sod or nil, r[10] or nil }
				end
				if recipeItem and not items[recipeItem] and type(db.Item[recipeItem]) == "table" then
					local ri = db.Item[recipeItem]
					local drops, vendors = ids(ri[IK.npcDrops]), ids(ri[IK.vendors])
					if drops then while #drops > 8 do table.remove(drops) end for _, n in ipairs(drops) do npcsUsed[n] = true end end
					if vendors then while #vendors > 4 do table.remove(vendors) end for _, n in ipairs(vendors) do npcsUsed[n] = true end end
					items[recipeItem] = { ri[IK.name], drops, nil, vendors }
				end
				crafted = crafted + 1
				if sod then sodKept = sodKept + 1 end
			end
		end
		log(("crafted gear: %d recipes from data/recipes.lua (Forever build %s), %d of them Season of Discovery"):format(crafted, R.build, sodKept))
	else
		log("no data/recipes.lua: run node tools/data/recipes.js for crafted gear")
	end
end

-- The professions recipe book (data/recipebook.lua, from data/professions/
-- by tools/data/recipebook.js, checked against the Forever client's tables).
-- Joined here with QuestieDB's facts: where each recipe item is sold, drops
-- or is a quest reward; the trainers, book sellers and quest givers the
-- guides name, found by name (an NPC QuestieDB does not know, such as many
-- of Forever's new ones, keeps its name and no id); the quests by name; the
-- mobs to skin.
--   recipebook = { books, spells, all, items, sources = { [recipeItem] = { vendors, drops, quests, worldDrop } }, zones }
local recipebook
do
	local f = io.open("data/recipebook.lua", "rb")
	if f then
		f:close()
		local R = dofile("data/recipebook.lua")
		-- A word of each profession's NPC titles ("Expert Alchemist", "Mining Trainer").
		local TITLE = { alchemy = "alchem", blacksmithing = "smith", enchanting = "enchant", engineering = "engineer",
			leatherworking = "leather", tailoring = "tailor", herbalism = "herbalis", mining = "min", skinning = "skin",
			cooking = "c[oh][oe]", ["first-aid"] = "aid", fishing = "fish" }
		local byName = {}
		for id, n in pairs(db.Npc) do
			local name = type(n) == "table" and n[NK.name]
			if type(name) == "string" then
				byName[name] = byName[name] or {}
				table.insert(byName[name], id)
			end
		end
		local questByName = {}
		for id, q in pairs(db.Quest) do
			local name = type(q) == "table" and q[QK.name]
			if type(name) == "string" then
				questByName[name] = questByName[name] or {}
				table.insert(questByName[name], id)
			end
		end
		-- The NPC of that name: one whose title names the profession, else
		-- one with a spawn, else the lowest id.
		local function npcNamed(name, key)
			local list = byName[name]
			if not list then return nil end
			table.sort(list)
			local best, score = nil, -1
			for _, id in ipairs(list) do
				local n = db.Npc[id]
				local title = type(n[NK.subName]) == "string" and n[NK.subName]:lower() or ""
				local s = (title:find(TITLE[key] or "^$") and 2 or 0) + (type(n[NK.spawns]) == "table" and next(n[NK.spawns]) and 1 or 0)
				if s > score then best, score = id, s end
			end
			return best
		end
		local found, missing = 0, 0
		local books = {}
		for _, b in ipairs(R.books) do
			for _, r in ipairs(b.ranks) do
				local people = {}
				for _, name in ipairs(r.trainers or {}) do
					local id = npcNamed(name, b.key)
					if id then npcsUsed[id] = true found = found + 1 else missing = missing + 1 end
					people[#people + 1] = { name, id or false }
				end
				r.trainers = #people > 0 and people or nil
				if r.quest then
					local q = questByName[r.quest]
					if q then table.sort(q) end
					r.questIds = q
				end
			end
			for _, s in ipairs(b.steps) do
				for _, n in ipairs(s.mobs or {}) do
					if type(db.Npc[n]) ~= "table" then error(("recipebook: %s %d-%d: mob %d is not in QuestieDB"):format(b.key, s.from, s.to, n)) end
					npcsUsed[n] = true
				end
			end
			books[#books + 1] = b
		end
		-- Where each recipe item comes from.
		local sources = {}
		local function sourceOf(it, always)
				local q = db.Item[it]
				if type(q) == "table" and not sources[it] then
					local vendors, drops, quests = ids(q[IK.vendors]), ids(q[IK.npcDrops]), ids(q[IK.questRewards])
					if quests then
						for i = #quests, 1, -1 do if closed[quests[i]] then table.remove(quests, i) end end
						if #quests == 0 then quests = nil end
					end
					if not (always or vendors or drops or quests) then return end
					local world = drops and #drops > MAX_DROPS or nil
					if world then drops = nil end
					if vendors then while #vendors > 6 do table.remove(vendors) end for _, n in ipairs(vendors) do npcsUsed[n] = true end end
					for _, n in ipairs(drops or {}) do npcsUsed[n] = true end
					if quests then while #quests > 3 do table.remove(quests) end end
					sources[it] = { vendors = vendors, drops = drops, quests = quests, worldDrop = world }
				end
		end
		for _, s in pairs(R.spells) do for _, it in ipairs(s[8] or {}) do sourceOf(it, true) end end
		-- Every other recipe. A Season of Discovery one stays only when
		-- something in Forever gives its recipe item.
		local nAll, nLeft = 0, 0
		for id, text in pairs(R.all) do
			local any = false
			for it in text:match("|([^|]*)$"):gmatch("%d+") do
				it = tonumber(it)
				sourceOf(it)
				any = any or sources[it] ~= nil
			end
			if id >= 400000 and id < 1000000 and not any then R.all[id] = nil nLeft = nLeft + 1 else nAll = nAll + 1 end
		end
		log(("recipes for the workshop: %d more than the plans use; %d Season of Discovery ones nothing gives left out"):format(nAll, nLeft))
		-- Recipe vendors a guide names that QuestieDB does not list for the item.
		for _, b in ipairs(books) do
			for _, row in ipairs(b.sellers or {}) do
				local it, names = row[1], row[2]
				local src = sources[it] or {}
				sources[it] = src
				src.vendors = src.vendors or {}
				for _, name in ipairs(names) do
					local id = npcNamed(name, b.key)
					if not id then error(("recipebook: %s: seller %s of item %d is not in QuestieDB"):format(b.key, name, it)) end
					if not contains(src.vendors, id) then table.insert(src.vendors, id) end
					npcsUsed[id] = true
				end
			end
			b.sellers = nil
		end
		-- Item names the client tables left out (no ItemSparse row): QuestieDB's.
		for id, name in pairs(R.items) do
			if name == false and type(db.Item[id]) == "table" then R.items[id] = db.Item[id][IK.name] end
		end
		-- Vendors of the materials: thread, vials, salt and other goods many
		-- vendors keep. One a few vendors have in small numbers is not listed.
		local SHOP_MIN = 15
		local shop, nShop = {}, 0
		local function sold(it)
			if shop[it] ~= nil then return end
			local q = db.Item[it]
			local vendors = type(q) == "table" and ids(q[IK.vendors])
			shop[it] = false
			if vendors and #vendors >= SHOP_MIN then
				table.sort(vendors)
				for _, n in ipairs(vendors) do npcsUsed[n] = true end
				shop[it] = table.concat(vendors, ",")
				nShop = nShop + 1
			end
		end
		for _, s in pairs(R.spells) do for _, r in ipairs(s[7] or {}) do sold(r[1]) end end
		for _, text in pairs(R.all) do
			for it in text:match("|([^|]*)|[^|]*$"):gmatch("(%d+):") do sold(tonumber(it)) end
		end
		for it, v in pairs(shop) do if not v then shop[it] = nil end end
		log(("materials vendors keep: %d"):format(nShop))
		recipebook = { build = R.build, books = books, spells = R.spells, all = R.all, items = R.items,
			price = R.price, rough = R.rough, shop = shop, waits = R.waits, swaps = R.swaps, special = R.special, makes = R.makes, sources = sources, zones = R.zones }
		local n = 0
		for _ in pairs(sources) do n = n + 1 end
		log(("recipe book: %d professions, %d recipe items with a source, %d named NPCs found, %d not in QuestieDB"):format(#books, n, found, missing))
	else
		log("no data/recipebook.lua: run node tools/data/recipebook.js for the recipe book")
	end
end

local npcs = {}
for id in pairs(npcsUsed) do
	local n = db.Npc[id]
	if type(n) == "table" and n[NK.name] then
		npcs[id] = { n[NK.name], n[NK.minLevel] or 0, n[NK.maxLevel] or 0, n[NK.friendlyToFaction], spawnsOf(n[NK.spawns]) }
	end
end

local objects = {}
for id in pairs(objectsUsed) do
	local o = db.Object[id]
	if type(o) == "table" and o[OK.name] then objects[id] = { o[OK.name], spawnsOf(o[OK.spawns]) } end
end

-- Herb and ore nodes, for the gathering guides: every spawn (no cap), by
-- the skill each needs. Positions: QuestieDB's objects by name. Skill: the
-- node's lock in Forever's own client table Lock (wago.tools, build
-- 1.60.1.70790, unchanged for these locks in 1.60.1.71542; Herbalism is
-- skill index 2, Mining 3), each node joined to
-- its lock through cmangos classic-db's gameobject_template.data0 (GPL-3.0).
-- Only these facts are taken, not either source's rows. Forever's new
-- materials (Bauxite, Pyrite, Demonsage...) have no node in any source yet.
local GATHER = {
	herb = {
		["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70,
		["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120,
		["Kingsblood"] = 125, ["Liferoot"] = 150, ["Fadeleaf"] = 160, ["Goldthorn"] = 170,
		["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205, ["Purple Lotus"] = 210,
		["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245,
		["Gromsblood"] = 250, ["Golden Sansam"] = 260, ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280,
		["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300,
	},
	ore = {
		["Copper Vein"] = 1, ["Tin Vein"] = 65, ["Incendicite Mineral Vein"] = 65, ["Silver Vein"] = 75,
		["Lesser Bloodstone Deposit"] = 75, ["Iron Deposit"] = 125, ["Indurium Mineral Vein"] = 150,
		["Gold Vein"] = 155, ["Mithril Deposit"] = 175, ["Truesilver Deposit"] = 230, ["Dark Iron Deposit"] = 230,
		["Small Thorium Vein"] = 245, ["Rich Thorium Vein"] = 275,
		["Ooze Covered Silver Vein"] = 75, ["Ooze Covered Iron Deposit"] = 125, ["Ooze Covered Gold Vein"] = 155,
		["Ooze Covered Mithril Deposit"] = 175, ["Ooze Covered Truesilver Deposit"] = 230,
		["Ooze Covered Thorium Vein"] = 245, ["Ooze Covered Rich Thorium Vein"] = 275,
	},
}
local function round1(v) return math.floor(v * 10 + 0.5) / 10 end
local gather, gatherPoints = {}, 0
for id, o in pairs(db.Object) do
	local name = type(o) == "table" and o[OK.name]
	local kind = name and ((GATHER.herb[name] and "herb") or (GATHER.ore[name] and "ore"))
	if kind and type(o[OK.spawns]) == "table" then
		local spawns, any = {}, false
		for area, list in pairs(o[OK.spawns]) do
			local map = mapOf(area)
			if map and type(list) == "table" then
				local pts = spawns[map] or {}
				for _, c in ipairs(list) do
					if type(c) == "table" and c[1] and c[2] and c[1] >= 0 and c[2] >= 0 then
						pts[#pts + 1] = round1(c[1])
						pts[#pts + 1] = round1(c[2])
					end
				end
				if #pts > 0 then spawns[map] = pts any = true gatherPoints = gatherPoints + #pts / 2 end
			end
		end
		if any then gather[id] = { name, kind, GATHER[kind][name], spawns } end
	end
end

-- Zone levels from the quests the data files under that zone and whose giver
-- stands there, per side: the 10th to 90th percentile of quest levels, so a
-- stray high or low quest does not stretch it. Side from the giver's
-- friendliness ("A", "H", "AH"/nil = both). Repeatable and event quests
-- (any special flag) are left out.
local byZone = {}
for id, q in pairs(quests) do
	local level, map = q[2], q[6]
	if level and level > 0 and map and q[7] and not q[16] and not closed[id] then
		local npc = npcs[q[7][1]]
		local sp = npc and npc[5]
		if sp and sp[map] then
			local z = byZone[map] or { A = {}, H = {} }
			byZone[map] = z
			local f = npc[4]
			if f ~= "H" then z.A[#z.A + 1] = level end
			if f ~= "A" then z.H[#z.H + 1] = level end
		end
	end
end
local zones = {}
-- Quests far above the zone's median are left out first: a starting zone's
-- riding quests (level 40 and 60) and dungeon quests given in town are not
-- its leveling range.
local OUTLIER = 15
local function range(list)
	if #list < 6 then return nil end -- too few quests to call it a leveling zone
	table.sort(list)
	local median = list[math.floor((#list + 1) / 2)]
	local kept = {}
	for _, level in ipairs(list) do if level <= median + OUTLIER then kept[#kept + 1] = level end end
	list = kept
	local lo = list[math.max(1, math.floor(#list * 0.1 + 0.5))]
	local hi = list[math.min(#list, math.floor(#list * 0.9 + 0.5))]
	return { lo, hi, #list }
end
for map, z in pairs(byZone) do
	local a, h = range(z.A), range(z.H)
	if a or h then zones[map] = { a, h } end
end

---------------------------------------------------------------------------
-- Dungeons and raids (support/Forever/Zones/dungeons.lua)
---------------------------------------------------------------------------
-- Kept: entries with hostile monsters in the Forever data (that leaves out
-- later expansions' instances, battlegrounds and city areas). Per instance:
--   levels: the 10th to 90th percentile of its hostile monsters' levels
--   quests: quests the data files under the instance (zoneOrSort)
--   raid:   a monster above level 62 inside (raid bosses are 63)
--   entrances: { { uiMap, x, y }, ... } as QuestieDB places them; its notes
--              mark a few as unverified on Forever, kept in `unverified`.

local dungeons = {}
local dungeonOfArea = {}
do
	local holder = { private = {} }
	local function load(faction)
		modules.ZoneDB.private = {}
		run("support/Forever/Zones/dungeons.lua", env({ QuestieLoader = Loader, UnitFactionGroup = function() return faction end }))
		return modules.ZoneDB.private.dungeons or {}
	end
	local list = load("Horde")
	local source = readFile("support/Forever/Zones/dungeons.lua")
	-- Instances that share a name are one instance (Dire Maul's wings): their
	-- areas, entrances and quests together, under the lowest area id.
	-- The Burning Crusade's Hyjal Summit (3606, by the Caverns of Time) is not
	-- in Forever, whose own raid of that name is 16597.
	assert(list[16597], "QuestieDB no longer lists Forever's Hyjal Summit (16597)")
	list[3606] = nil
	local byName = {}
	for areaId, d in pairs(list) do
		local g = byName[d[1]]
		if not g then
			g = { id = areaId, name = d[1], areas = {}, entrances = {}, unverified = false }
			byName[d[1]] = g
		end
		if areaId < g.id then g.id = areaId end
		g.areas[areaId] = true
		for _, alt in ipairs(d[2] or {}) do g.areas[alt] = true end
		-- QuestieDB's own note on the line: "unverified" placement on Forever,
		-- kept on each entrance it is about (the 4th value).
		local line = source:match("%[" .. areaId .. "%] = %b{}[^\n]*")
		local unverified = (line and line:lower():find("unverified")) and true or nil
		for _, e in ipairs(d[4] or {}) do
			local map = mapOf(e[1])
			if map and e[2] and e[3] then
				local dup = false
				for _, x in ipairs(g.entrances) do if x[1] == map and math.abs(x[2] - e[2]) < 0.5 and math.abs(x[3] - e[3]) < 0.5 then dup = true end end
				if not dup then g.entrances[#g.entrances + 1] = { map, round2(e[2]), round2(e[3]), unverified } end
			end
		end
	end
	local function pct(l, p) return l[math.max(1, math.min(#l, math.floor(#l * p + 0.5)))] end
	-- Instances whose quests the game files under an outdoor area of the same
	-- name. The Ruins of Lordaeron (instance area 16611) gives its quests the
	-- Tirisfal Glades area 153, also named "Ruins of Lordaeron" (AreaTable,
	-- build 1.60.1.71427; QuestieDB's Forever quest traces from 766b8de).
	local QUEST_AREAS = { [16611] = { 153 } }
	for _, g in pairs(byName) do
		g.questAreas = {}
		for area in pairs(g.areas) do g.questAreas[area] = true end
		for area in pairs(g.areas) do
			for _, alt in ipairs(QUEST_AREAS[area] or {}) do g.questAreas[alt] = true end
		end
	end
	-- The levels Blizzard's own Group Finder gives an instance (data/client.lua),
	-- by the area QuestieDB places its map at: used before any estimate.
	run("support/Forever/Zones/instanceIdToAreaId.lua", env({ QuestieLoader = Loader }))
	local official = {}
	for map, lv in pairs(client.levels) do
		local area = (modules.ZoneDB.instanceIdToAreaId or {})[map]
		if area then official[area] = { lv[1], lv[2], client.parts[map] } end
	end
	-- Forever's raids of 9 December 2026 (Hyjal Summit, The Barrow Deeps): the
	-- data has their entrances and monsters, but not the monsters' levels. They
	-- are level-60 raids (Blizzard: "World of Warcraft: Forever Raids Now Live!").
	local NEW_RAIDS = { [16597] = true, [16871] = true }
	for _, g in pairs(byName) do
		local levels, hostile, bosses, friendlyA, friendlyH = {}, 0, 0, 0, 0
		for _, n in pairs(db.Npc) do
			if type(n) == "table" and type(n[NK.spawns]) == "table" then
				local inside = false
				for area in pairs(n[NK.spawns]) do if g.areas[area] then inside = true break end end
				if inside then
					local f = n[NK.friendlyToFaction]
					if f == "A" then friendlyA = friendlyA + 1
					elseif f == "H" then friendlyH = friendlyH + 1
					elseif f == "AH" then friendlyA, friendlyH = friendlyA + 1, friendlyH + 1
					else
						hostile = hostile + 1
						local lo, hi = n[NK.minLevel] or 0, n[NK.maxLevel] or 0
						if hi >= 63 then bosses = bosses + 1 end
						if lo > 0 and hi <= 62 then levels[#levels + 1] = lo levels[#levels + 1] = hi end
					end
				end
			end
		end
		local qs, qlevels = {}, {}
		for qid, q in pairs(db.Quest) do
			if type(q) == "table" and g.questAreas[q[QK.zoneOrSort]] and type(q[QK.name]) == "string" then
				qs[#qs + 1] = qid
				if (q[QK.questLevel] or 0) > 0 then qlevels[#qlevels + 1] = q[QK.questLevel] end
			end
		end
		table.sort(qs)
		-- A dungeon is mostly hostile monsters; a battleground (Alterac Valley)
		-- is mostly each side's own people. The instances Forever added (area
		-- ids from 16000, QuestieDB docs/forever-data.md) have quests in the
		-- data but no monster spawns yet: their levels come from their quests.
		-- Other instances without monsters (the Deeprun Tram, Warsong Gulch)
		-- are left out.
		local friendly = math.max(friendlyA, friendlyH)
		local lo, hi, from
		if NEW_RAIDS[g.id] and hostile > 0 then
			lo, hi, from = 60, 60, "bosses"
		elseif hostile >= 8 and #levels >= 4 and friendly < hostile then
			table.sort(levels)
			lo, hi, from = pct(levels, 0.1), pct(levels, 0.9), "monsters"
		elseif g.id >= 16000 and #qlevels >= 2 then
			table.sort(qlevels)
			lo, hi, from = pct(qlevels, 0.1), pct(qlevels, 0.9), "quests"
		elseif bosses >= 1 and friendly < hostile then
			-- A raid of few monsters, all of them bosses (Onyxia's Lair: Onyxia
			-- and her whelps, every one above level 62): a level-60 raid.
			lo, hi, from = 60, 60, "bosses"
		end
		if lo and #g.entrances > 0 then
			local parts
			for area in pairs(g.areas) do
				if official[area] then lo, hi, from, parts = official[area][1], official[area][2], from == "bosses" and from or "client", official[area][3] end
			end
			for area in pairs(g.areas) do dungeonOfArea[area] = g.id end
			table.sort(g.entrances, function(a, b)
				if (a[4] and 1 or 0) ~= (b[4] and 1 or 0) then return not a[4] end
				if a[1] ~= b[1] then return a[1] < b[1] end
				return a[2] < b[2]
			end)
			local all = true
			for _, e in ipairs(g.entrances) do if not e[4] then all = false end end
			dungeons[g.id] = {
				name = g.name, levels = { lo, hi }, levelsFrom = from, quests = #qs > 0 and qs or nil,
				parts = parts, raid = (bosses >= 3 or from == "bosses") or nil, entrances = g.entrances, monsters = hostile,
				unverified = all or nil,
			}
		end
	end
end

-- A gear drop whose monsters stand inside a dungeon names that dungeon.
for _, g in pairs(gear) do
	for _, n in ipairs(g[6] or {}) do
		local npc = db.Npc[n]
		for area in pairs(type(npc) == "table" and type(npc[NK.spawns]) == "table" and npc[NK.spawns] or {}) do
			if dungeonOfArea[area] and dungeons[dungeonOfArea[area]] then g[9] = dungeonOfArea[area] break end
		end
		if g[9] then break end
	end
end

-- tools/data/loot.lua (Pathwise Loot) reads the corrected data from here:
-- with PATHWISE_DATA_ONLY set, nothing is written.
if PATHWISE_DATA_ONLY then
	-- areaOfInstance: map id -> area id (the client names no area for its newest raids).
	return { db = db, npcKeys = NK, itemKeys = IK, dungeons = dungeons, dungeonOfArea = dungeonOfArea,
		areaOfInstance = modules.ZoneDB.instanceIdToAreaId or {} }
end

---------------------------------------------------------------------------
-- Writing
---------------------------------------------------------------------------

local function ser(v, out)
	local t = type(v)
	if t == "number" then
		-- %.0f, not %d: Lua 5.1's %d goes through a C int, and Forever's race
		-- masks use bits 32 and 33 (Skyborne).
		if v == math.floor(v) and math.abs(v) < 2 ^ 53 then out[#out + 1] = ("%.0f"):format(v)
		else out[#out + 1] = ("%.6g"):format(v) end
	elseif t == "string" then out[#out + 1] = ("%q"):format(v)
	elseif t == "boolean" then out[#out + 1] = tostring(v)
	elseif t == "nil" then out[#out + 1] = "nil"
	elseif t == "table" then
		out[#out + 1] = "{"
		local n = 0
		for i = 1, 30 do if v[i] ~= nil then n = i end end
		for i = 1, n do
			ser(v[i], out)
			out[#out + 1] = ","
		end
		local extra = {}
		for k in pairs(v) do
			if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then extra[#extra + 1] = k end
		end
		table.sort(extra, function(a, b) return tostring(a) < tostring(b) end)
		for _, k in ipairs(extra) do
			out[#out + 1] = "[" .. (type(k) == "number" and ("%d"):format(k) or ("%q"):format(k)) .. "]="
			ser(v[k], out)
			out[#out + 1] = ","
		end
		out[#out + 1] = "}"
	end
end

local function sortedIds(t)
	local list = {}
	for id in pairs(t) do list[#list + 1] = id end
	table.sort(list)
	return list
end

-- The QuestieDB commit: PATHWISE_QUESTIEDB_COMMIT when set (for sources
-- exported with `git archive`), else SRC's own git checkout. A SRC that is
-- only a folder inside another repository (Pathwise's own) gives "unknown",
-- not that repository's commit.
local commit = os.getenv("PATHWISE_QUESTIEDB_COMMIT") or "unknown"
if commit == "unknown" then
	local p = io.popen('git -C "' .. SRC .. '" rev-parse --show-prefix --short HEAD 2>&1')
	if p then
		local prefix, head = p:read("*l"), p:read("*l")
		p:close()
		if prefix == "" and head and head:match("^%x+$") then commit = head end
	end
end

local f = assert(io.open(OUT, "wb"))
f:write("-- GENERATED by tools/data/build.lua from QuestieDB's Forever data (commit ", commit, ").\n")
f:write("-- Do not edit by hand: change the generator or the source and rebuild (npm run data).\n")
f:write("-- Data: the Questie team and contributors, used under GPL-3.0 (THIRD_PARTY.md).\n")
f:write("-- Layouts (by position):\n")
f:write("--   quests[id]  = { name, level, minLevel, races, classes, map, startNpcs, startObjects, startItems,\n")
f:write("--                   endNpcs, endObjects, objectives, preSingle, preGroup, exclusiveTo, special,\n")
f:write("--                   breadcrumbFor, nextInChain, objectiveText }\n")
f:write("--     objectives = { { kind (m npc, o object, i item, k kill credit), id, text, creditNpcs }, ... }\n")
f:write("--   npcs[id]    = { name, minLevel, maxLevel, friendly (\"A\", \"H\", \"AH\" or nil), spawns }\n")
f:write("--   objects[id] = { name, spawns }      spawns = { [uiMap] = { x, y, x, y, ... } }\n")
f:write("--   items[id]   = { name, dropNpcs, dropObjects, vendors }\n")
f:write("--   gather[id]  = { name, \"herb\" | \"ore\", skill, spawns }   herb and ore nodes, every spawn\n")
f:write("--   zones[uiMap] = { alliance = { low, high, quests }, horde = { ... } } (quest levels, 10th-90th percentile)\n\n")
f:write("local _, ns = ...\nlocal D = {}\nns.Data = D\n")
f:write(("D.SOURCE = %q\n"):format("QuestieDB Forever " .. commit))

local function section(name, t)
	f:write("D.", name, " = {\n")
	for _, id in ipairs(sortedIds(t)) do
		local out = {}
		ser(t[id], out)
		f:write("[", ("%d"):format(id), "]=", table.concat(out), ",\n")
	end
	f:write("}\n")
end
section("quests", quests)
section("npcs", npcs)
section("objects", objects)
section("items", items)
f:write("-- gather[objectId] = { name, \"herb\" | \"ore\", skill, spawns } (every spawn, map percent to 0.1)\n")
section("gather", gather)
f:write("-- gear[id] = { requiredLevel, itemLevel, class, subClass, rewardQuests, dropNpcs, vendors, worldDrop, dungeon,\n")
f:write("--   craft = { skillLine, skill, spell, recipeItem, sod, bindsOnPickup } }\n")
section("gear", gear)
f:write("-- closed[id] = true: a quest nobody can take in Forever (tools/data/build.lua says how it is told)\n")
do
	local list = sortedIds(closed)
	f:write("D.closed = {}\nfor _, id in ipairs({\n")
	for i = 1, #list, 20 do f:write(table.concat(list, ",", i, math.min(i + 19, #list)), ",\n") end
	f:write("}) do D.closed[id] = true end\n")
end
f:write("-- dungeons[areaId] = { name, levels = { low, high }, levelsFrom = \"client\" (Blizzard's Group Finder) | \"monsters\" | \"quests\" | \"bosses\",\n")
f:write("--   parts = { { wing, low, high }, ... }, quests = { ids }, raid,\n")
f:write("--   entrances = { { uiMap, x, y, unverified }, ... } (verified first), monsters, unverified (every entrance) }\n")
f:write("D.dungeons = {\n")
for _, id in ipairs(sortedIds(dungeons)) do
	local out = {}
	ser(dungeons[id], out)
	f:write("[", ("%d"):format(id), "]=", table.concat(out), ",\n")
end
f:write("}\n")
f:write("D.zones = {\n")
for _, map in ipairs(sortedIds(zones)) do
	local out = {}
	ser({ alliance = zones[map][1], horde = zones[map][2] }, out)
	f:write("[", ("%d"):format(map), "]=", table.concat(out), ",\n")
end
f:write("}\n")
if recipebook then
	f:write("-- recipebook = { build, books = { per profession: key, line, source, untestedFrom, ranks, steps, ... },\n")
	f:write("--   spells[id] = { name, skillLine, learn, yellow, grey, itemMade, reagents, recipeItems },\n")
	f:write("--   all[id] = \"name|skillLine|learn (empty: a trainer teaches it)|yellow|grey|itemMade[:count]|reagent:count,...|recipe items\" (the rest),\n")
	f:write("--   price[item] = \"sell:buy\" (copper for one, at a vendor), shop[item] = \"npc,npc,...\" (vendors that keep it),\n")
	f:write("--   rough[item] = copper: a stand-in where the client has no price worth using,\n")
	f:write("--   swaps = { spells } (leather from smaller leather: never the way to get it),\n")
	f:write("--   waits, special = { spells } (a cooldown of an hour or more, a holiday, or no skill from it; it asks for a specialisation or a reputation), makes[spell] = count,\n")
	f:write("--   items[id] = name, sources[recipeItem] = { vendors, drops, quests, worldDrop }, zones[uiMap] = name }\n")
	f:write("--   ranks[i].trainers = { { name, npcId or false }, ... }; data/professions/*.json has the facts.\n")
	f:write(("D.recipebook = { build = %q,\nbooks = {\n"):format(recipebook.build))
	for _, b in ipairs(recipebook.books) do
		local out = {}
		ser(b, out)
		f:write(table.concat(out), ",\n")
	end
	for _, part in ipairs({ "spells", "all", "items", "price", "rough", "shop", "sources", "waits", "swaps", "special", "makes", "zones" }) do
		f:write("},\n", part, " = {\n")
		local t = recipebook[part]
		for _, id in ipairs(sortedIds(t)) do
			local out = {}
			ser(t[id], out)
			f:write("[", ("%d"):format(id), "]=", table.concat(out), ",\n")
		end
	end
	f:write("} }\n")
end
f:close()

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
log(("wrote %s: %d quests, %d npcs, %d objects, %d items, %d gear, %d zones, %d dungeons and raids"):format(OUT, count(quests), count(npcs), count(objects), count(items), count(gear), count(zones), count(dungeons)))
log(("gathering: %d herb and ore objects, %d spawns"):format(count(gather), gatherPoints))
