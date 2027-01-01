-- The preview's scenes: one character at one moment, drawn in each style.
-- An Alliance warrior, level 14, at Sentinel Hill in Westfall on the real
-- converted route, following Tailoring beside it, with Tailoring, Enchanting
-- and Cooking learned and a session's worth of XP.
local stub, render, scene = ...

local function setup()
	local p = stub.player
	p.race, p.raceID, p.class, p.faction, p.level = "Human", 1, "WARRIOR", "Alliance", 14
	-- Westfall, about 3,000 yards across; Stormwind and Elwynn beside it.
	stub.maps[1436] = { inst = 0, name = "Westfall", n0 = 3000, ny = -30, w0 = 4000, wx = -30 }
	stub.maps[1453] = { inst = 0, name = "Stormwind City", n0 = 9000, ny = -10, w0 = 3000, wx = -10 }
	stub.maps[1429] = { inst = 0, name = "Elwynn Forest", n0 = 6500, ny = -30, w0 = 3500, wx = -30 }
	stub.moveTo(1436, 54.8, 49.6)
	stub.skills[197] = { 48, 75 } -- Tailoring
	stub.skills[333] = { 41, 75 } -- Enchanting
	stub.skills[185] = { 22, 75 } -- Cooking
	stub.xp = 2410
	UnitXP = function() return stub.xp end
	UnitXPMax = function() return 9000 end
	GetXPExhaustion = function() return 0 end
	-- A minimap in the top-right corner, for the minimap button to sit on.
	Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -28, -28)
	render.Skip(GameTooltip)
end

local function onRoute(ns, id, home)
	local E = ns.Engine
	id = id or "forever/alliance/02-westfall"
	E.SetRoute(id)
	-- The step where you make the zone's inn your home.
	local r = E.Route()
	local at
	for s, step in ipairs(r.steps) do
		for _, g in ipairs(step) do
			if g[1] == "bind" and tostring(g[2]):find(home or "Sentinel") then at = at or s end
		end
	end
	if at then E.StartAt(id, at) end
	ns.Set("professions.detour", "craft")
	E.SetSide("forever/professions/tailoring")
	-- Twenty minutes in: 3,170 XP since login.
	stub.now = 1200
	stub.xp = 5580
	stub.fire("PLAYER_XP_UPDATE")
	E.Update()
	-- Face a little left of the waypoint, so the compass shows it to the right.
	local t = ns.Nav.Target()
	if t then
		local _, pn, pw = ns.Compat.PlayerWorldPosition()
		if pn and t.north then
			local _, _, bearing = ns.Nav.Direction(pn, pw, 0, t.north, t.west)
			stub.player.facing = bearing + 0.35
		end
	end
	stub.advance(0.4)
end

-- A Horde character instead: an Undead mage at Brill in Tirisfal Glades.
-- Pathwise Loot: the items of the dungeons around level 18, with stats made
-- up from their level (for the picture only), and what this warrior wears.
local EQUIP = { [1] = "INVTYPE_HEAD", [2] = "INVTYPE_NECK", [3] = "INVTYPE_SHOULDER", [5] = "INVTYPE_CHEST", [6] = "INVTYPE_WAIST", [7] = "INVTYPE_LEGS",
	[8] = "INVTYPE_FEET", [9] = "INVTYPE_WRIST", [10] = "INVTYPE_HAND", [11] = "INVTYPE_FINGER", [12] = "INVTYPE_TRINKET", [13] = "INVTYPE_WEAPON",
	[14] = "INVTYPE_SHIELD", [16] = "INVTYPE_CLOAK", [17] = "INVTYPE_2HWEAPON", [20] = "INVTYPE_ROBE", [21] = "INVTYPE_WEAPONMAINHAND" }
local function lootItems()
	ITEM_QUALITY_COLORS = { [0] = { r = 0.62, g = 0.62, b = 0.62 }, { r = 1, g = 1, b = 1 }, { r = 0.12, g = 1, b = 0 }, { r = 0, g = 0.44, b = 0.87 }, { r = 0.64, g = 0.21, b = 0.93 } }
	stub.player.level = 18
	local data = {}
	assert(loadfile("Pathwise_Loot/Data/Loot.lua"))("Pathwise_Loot", data)
	local D = data.LootData
	stub.fire("ADDON_LOADED", "Pathwise_Loot")
	for id, it in pairs(D and D.ITEMS or {}) do
		if it[3] and it[3] > 0 and it[3] <= 32 and EQUIP[it[5]] then
			local n = it[3]
			stub.itemInfo[id] = { it[1], it[2] > 0 and it[2] or 2, n, 100, it[6] or 4, it[7] or 1, EQUIP[it[5]], it[4] or 1 }
			local odd = id % 3
			stub.itemStats[id] = { ITEM_MOD_STRENGTH_SHORT = odd == 0 and math.floor(n / 4) or odd, ITEM_MOD_STAMINA_SHORT = math.floor(n / 6), ITEM_MOD_AGILITY_SHORT = odd == 1 and math.floor(n / 5) or nil,
				ITEM_MOD_DAMAGE_PER_SECOND_SHORT = it[6] == 2 and n / 2 or nil }
		end
	end
	local worn = { [1] = "Ridge Helm", [5] = "Militia Tunic", [7] = "Ridge Legguards", [8] = "Scout's Boots", [10] = "Ridge Gauntlets", [16] = "Recruit's Longsword" }
	local loc = { [1] = 1, [5] = 5, [7] = 7, [8] = 8, [10] = 10, [16] = 13 }
	for slot, name in pairs(worn) do
		local id = 400 + slot
		stub.itemInfo[id] = { name, 2, 16, 60, slot == 16 and 2 or 4, slot == 16 and 7 or 3, EQUIP[loc[slot]], 11 }
		stub.itemStats[id] = { ITEM_MOD_STRENGTH_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 2, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = slot == 16 and 7 or nil }
		stub.equipped[slot] = id
	end
end

-- Gear's planner: only the items the picture has facts for, a few of them
-- from quests, vendors and monsters instead of bosses.
local function planData(ns)
	local G, Q = ns.Data.gear, ns.Quests
	for id in pairs(G) do if not stub.itemInfo[id] then G[id] = nil end end
	local quests, vendors, monsters = {}, {}, {}
	for id in pairs(ns.Data.quests) do
		if #quests < 40 and Q.ForPlayer(id, Q.Player()) and not Q.Closed(id) and (Q.Giver(id) or {}).map == 1436 then quests[#quests + 1] = id end
	end
	for id, n in pairs(ns.Data.npcs) do
		if n[5] and n[5][1436] and n[4] == "A" and #vendors < 10 then vendors[#vendors + 1] = id end
		if n[5] and n[5][1433] and not n[4] and #monsters < 10 then monsters[#monsters + 1] = id end
	end
	local ids = {}
	for id in pairs(G) do ids[#ids + 1] = id end
	table.sort(ids)
	for i, id in ipairs(ids) do
		local g, k = G[id], i % 6
		if k == 0 and quests[1] then g[5], g[6], g[9] = { quests[i % #quests + 1] }, nil, nil
		elseif k == 1 and vendors[1] then g[6], g[7], g[9] = nil, { vendors[i % #vendors + 1] }, nil
		elseif k == 2 and monsters[1] then g[6], g[9] = { monsters[i % #monsters + 1] }, nil end
	end
	PathwiseGear.Best.Clear()
end

-- A tailor at 48 with some cloth, whose recipes the addon has read; an alt
-- further on.
local function tailor(ns)
	stub.items[2589], stub.items[2996], stub.items[2320] = 26, 4, 3
	local known = {}
	for _, id in ipairs({ 2963, 2387, 2393, 3914, 3915, 8776, 12044, 12045, 3840, 2385, 2386 }) do known[id] = { learned = true } end
	for _, r in ipairs(ns.Workshop.List(197)) do known[r.id] = known[r.id] or { learned = false } end
	local c = ns.CharState()
	c.professions = c.professions or {}
	c.professions.recipes = { [197] = known }
	ns.Fire("PROFESSIONS_CHANGED")
	ns.Set("knowers.Berrin-Forever", { class = "MAGE", [197] = "2963,2387,2393,2397,2399,3755,3757,3813,3839,3842,3847,6521,7623,7624,7629,7630,8465" })
end

local function horde()
	local p = stub.player
	p.race, p.raceID, p.class, p.faction, p.level = "Scourge", 5, "MAGE", "Horde", 9
	stub.moveTo(1420, 59.8, 51.6)
end

-- Settings, scrolled down to its theme tiles.
local function settingsAtThemes(ns)
	ns.Fire("SHOW_SETTINGS")
	for _, f in ipairs(stub.frames) do
		if rawget(f, "tiles") and f.shown then
			local host = f.parent
			local scroll = rawget(host, "scrollParent")
			local top, ftop = host:GetTop(), f:GetTop()
			if scroll and top and ftop then scroll:SetVerticalScroll(math.max(0, top - ftop - 60)) end
		end
	end
end

-- Bags and Gear: a few items to show (as the Bags tests have them).
-- Pathwise Insights: a sample of what a few weeks' play leaves in its data
-- (made-up numbers, for the picture only): this warrior and two alts.
local function insightsLog()
	local E, W = "forever/alliance/human/01-elwynn-forest", "forever/alliance/02-westfall"
	local function step(r, s, t, xp, how) return { r = r, s = s, t = t, xp = xp, d = 0, lvl = 10, how = how or "done" } end
	local function at(d, h) return os.time({ year = 2026, month = 10, day = d, hour = h }) end
	-- A wandering path through Elwynn and Westfall on the continent (0-1),
	-- with a flight back to Stormwind, and the heat where it lingers.
	local trail, heat = {}, {}
	local seed = 7
	local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
	local legs = {
		{ 0.47, 0.73, 0.52, 0.72, 0 }, { 0.52, 0.72, 0.55, 0.75, 0 }, { 0.55, 0.75, 0.50, 0.78, 0 },
		{ 0.50, 0.78, 0.44, 0.80, 0 }, { 0.44, 0.80, 0.42, 0.86, 0 }, { 0.42, 0.86, 0.40, 0.90, 0 },
		{ 0.40, 0.90, 0.43, 0.84, 0 }, { 0.43, 0.84, 0.39, 0.82, 0 }, { 0.39, 0.82, 0.46, 0.71, 1 },
	}
	for _, l in ipairs(legs) do
		for k = 0, 30 do
			local f = k / 30
			local x = l[1] + (l[3] - l[1]) * f + (l[5] == 0 and (rnd() - 0.5) * 0.008 or 0)
			local y = l[2] + (l[4] - l[2]) * f + (l[5] == 0 and (rnd() - 0.5) * 0.008 or 0)
			trail[#trail + 1], trail[#trail + 2], trail[#trail + 3] = math.floor(x * 10000), math.floor(y * 10000), l[5]
			if l[5] == 0 then
				local cell = math.floor(y * 100) * 100 + math.floor(x * 100)
				local b = heat[cell] or { t = 0, xp = 0, d = 0 }
				local stay = 60 + rnd() * 600
				b.t, b.xp = b.t + stay, b.xp + stay * (1 + rnd() * 5)
				heat[cell] = b
			end
		end
	end
	-- Westfall on its own map: the same walk, seen closer (0-1 of the zone).
	local zoneTrail, zoneHeat = {}, {}
	for i = 1, #trail, 3 do
		local x, y = (trail[i] / 10000 - 0.36) / 0.22, (trail[i + 1] / 10000 - 0.68) / 0.24
		if x > 0 and x < 1 and y > 0 and y < 1 then
			zoneTrail[#zoneTrail + 1], zoneTrail[#zoneTrail + 2], zoneTrail[#zoneTrail + 3] = math.floor(x * 10000), math.floor(y * 10000), trail[i + 2]
			if trail[i + 2] == 0 then
				local cell = math.floor(y * 100) * 100 + math.floor(x * 100)
				local b = zoneHeat[cell] or { t = 0, xp = 0, d = 0 }
				local stay = 60 + rnd() * 600
				b.t, b.xp = b.t + stay, b.xp + stay * (1 + rnd() * 5)
				zoneHeat[cell] = b
			end
		end
	end
	local questLog = {}
	for i = 1, 94 do questLog[i] = { q = 100 + i, t = 120 + i * 7, xp = 300 + i * 10, lvl = 5 + math.floor(i / 10) } end
	local hours, week = {}, {}
	for hr = 0, 23 do hours[hr] = (hr >= 9 and hr <= 23) and math.floor(600 + 3000 * math.abs(math.sin(hr))) or (hr == 0 and 900 or 0) end
	week = { 5200, 1400, 3700, 0, 4300, 3100, 3600 }
	local me = {
		name = "Aldric", race = "Human", class = "Warrior", classKey = "WARRIOR", faction = "Alliance", level = 14, last = at(19, 21),
		since = at(9, 18), played = 20520, xp = 41800, deaths = 3, quests = 94, kills = 203, dist = 51500,
		steps = { step(E, 12, 720, 1400), step(E, 27, 840, 2100), step(E, 31, 610, 1600), step(E, 33, 90, 0, "skip"),
			step(W, 9, 1260, 3100), step(W, 14, 980, 2700), step(W, 16, 60, 0, "skip") },
		routes = { [E] = { t = 10920, xp = 21600, d = 1, steps = 38, skips = 2, done = true },
			[W] = { t = 9600, xp = 20200, d = 2, steps = 21, skips = 1 } },
		zones = { [1429] = { t = 10200, xp = 20900, d = 1, lvl = 1 }, [1436] = { t = 9100, xp = 19800, d = 2, lvl = 11 },
			[1453] = { t = 1220, xp = 1100, d = 0, lvl = 10 } },
		levels = { [14] = { t = 1500, xp = 2410, d = 0 }, [13] = { t = 2400, xp = 8000, d = 1, full = true },
			[12] = { t = 2100, xp = 7200, d = 1, full = true }, [11] = { t = 1900, xp = 6500, d = 0, full = true },
			[10] = { t = 1700, xp = 5800, d = 1, full = true }, [9] = { t = 1300, xp = 4400, d = 0, full = true } },
		skills = { [197] = { from = 1, to = 48, ups = 47 }, [333] = { from = 1, to = 41, ups = 40 } },
		sessions = { { start = at(9, 18), t = 9120, xp = 9800, q = 29 }, { start = at(10, 19), t = 3000, xp = 7100, q = 12 },
			{ start = at(14, 20), t = 2040, xp = 11030, q = 15 }, { start = at(19, 21), t = 6360, xp = 13870, q = 21 } },
		days = { ["2026-10-09"] = 9120, ["2026-10-10"] = 3000, ["2026-10-11"] = 1800, ["2026-10-14"] = 2040, ["2026-10-19"] = 6360 },
		hours = hours, weekdays = week, open = {},
		records = { fastQuest = { q = 109, name = "Report to Gryan Stoutmantle", t = 42 },
			slowQuest = { q = 155, name = "The Defias Brotherhood", t = 22000 },
			bestQuest = { q = 166, name = "The Defias Brotherhood", xp = 3900 } },
		questLog = questLog, deathLog = { { m = 1436, x = 450, y = 700, lvl = 12 }, { m = 1436, x = 380, y = 520, lvl = 13 },
			{ m = 1429, x = 700, y = 800, lvl = 9 } },
		heat = { [1415] = heat, [1436] = zoneHeat }, trail = { [1415] = trail, [1436] = zoneTrail },
		conts = { [1415] = "Eastern Kingdoms" }, zonemaps = { [1436] = "Westfall", [1429] = "Elwynn Forest", [1453] = "Stormwind City" },
	}
	PathwiseInsightsData = { schema = 2, chars = {
		["Aldric-Forever"] = me,
		["Fizzwick-Forever"] = { name = "Fizzwick", race = "Gnome", class = "Warlock", faction = "Alliance", level = 18, last = at(18, 20), played = 48700 },
		["Thalanor-Forever"] = { name = "Thalanor", race = "Night Elf", class = "Hunter", faction = "Alliance", level = 30, last = at(17, 22), played = 112000 },
	} }
	UnitName = function() return "Aldric" end
	-- The scene's character is a Human Warrior (the stub's own answers are an Undead Mage's).
	UnitRace = function() return "Human", "Human", 1 end
	UnitClass = function() return "Warrior", "WARRIOR", 1 end
	GetRealmName = function() return "Forever" end
	time = function() return at(19, 22) end
end

local function bagItems()
	local items = {
		[201] = { "Broken Fang", 0, 5, 3, 12 }, [202] = { "Cracked Bone", 0, 5, 7, 15 }, [203] = { "Ghoul Rib", 1, 5, 0, 12 },
		[204] = { "Linen Cloth", 1, 5, 1, 7 }, [205] = { "Dull Pebble", 0, 1, 0, 15 }, [206] = { "Lucky Charm", 0, 5, 30, 15 },
	}
	for id, d in pairs(items) do stub.itemInfo[id] = d end
	stub.bags[0] = {
		{ itemID = 201, quality = 0, stackCount = 3 }, { itemID = 202, quality = 0 }, { itemID = 203, quality = 1 },
		{ itemID = 204, quality = 1, stackCount = 20 }, { itemID = 205, quality = 0 }, { itemID = 206, quality = 0 },
	}
end

-- Pathwise Gear's Hunts: a warrior's head pieces, from Pathwise's places
-- (a quest, a vendor, a monster; the items are stand-ins), one tracked, one
-- hidden, a done hunt.
local function huntItems()
	local STR, AGI, STA, DPS = "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"
	local items = {
		[301] = { { "Worn Leather Cap", 1, 8, 5, 4, 2, "INVTYPE_HEAD", 5 }, { [STR] = 1 } },
		[302] = { { "Ridge Helm", 2, 18, 60, 4, 3, "INVTYPE_HEAD", 12 }, { [STR] = 5, [STA] = 3 } },
		[303] = { { "Scouting Hood", 2, 16, 40, 4, 2, "INVTYPE_HEAD", 11 }, { [AGI] = 4, [STA] = 2 } },
		[304] = { { "Militia Coif", 1, 12, 20, 4, 3, "INVTYPE_HEAD", 10 }, { [STR] = 2, [STA] = 2 } },
		[305] = { { "Raider's Cap", 2, 17, 50, 4, 2, "INVTYPE_HEAD", 13 }, { [STR] = 3, [AGI] = 2, [STA] = 2 } },
		[306] = { { "Sentry's Helm", 2, 20, 70, 4, 3, "INVTYPE_HEAD", 16 }, { [STR] = 6, [STA] = 5 } },
		[310] = { { "Militia Shortsword", 2, 14, 30, 2, 7, "INVTYPE_WEAPON", 10 }, { [STR] = 2, [DPS] = 7 } },
	}
	for id, d in pairs(items) do stub.itemInfo[id], stub.itemStats[id] = d[1], d[2] end
	stub.equipped[1] = 301
end
local function huntData(ns)
	local G = ns.Data.gear
	for k in pairs(G) do G[k] = nil end
	local Q = ns.Quests
	local quest, vendor, monster
	for id in pairs(ns.Data.quests) do if Q.ForPlayer(id, Q.Player()) and not Q.Closed(id) then quest = id break end end
	for id, n in pairs(ns.Data.npcs) do
		if n[5] and (n[4] == "A" or not n[4]) then if not vendor then vendor = id elseif not monster then monster = id break end end
	end
	G[302] = { 12, 18, 4, 3, quest and { quest } or nil }
	G[303] = { 11, 16, 4, 2, nil, nil, { vendor } }
	G[304] = { 10, 12, 4, 3, nil, nil, { vendor } }
	G[305] = { 13, 17, 4, 2, nil, { monster } }
	G[306] = { 16, 20, 4, 3, nil, nil, nil, true }
	G[310] = { 10, 14, 2, 7, nil, { monster } }
	local Gear = PathwiseGear
	Gear.Best.Clear()
	Gear.Hunts.Track({ id = 310, slot = 16, name = "Militia Shortsword" })
	stub.items[310] = 1 -- picked up: done
	Gear.Hunts.Check()
	Gear.Hunts.Track(Gear.Best.Ranked(1)[1])
	Gear.Hunts.Hide(303)
	Gear.Hunts.slot = 1
end

return {
	setup = setup,
	-- Other Pathwise addons a scene loads with Pathwise.
	addons = { bags = { "Pathwise_Gear", "Pathwise_Bags" }, gear = { "Pathwise_Gear" }, ["gear-hunts"] = { "Pathwise_Gear" }, ["gear-plan"] = { "Pathwise_Gear" }, ["loot-worth"] = { "Pathwise_Gear", "Pathwise_Loot" }, insights = { "Pathwise_Insights" }, ["insights-map"] = { "Pathwise_Insights" }, ["insights-zone"] = { "Pathwise_Insights" }, ["insights-share"] = { "Pathwise_Insights" }, ["insights-full"] = { "Pathwise_Insights" } },
	before = { ["hub-horde"] = horde, ["tracker-horde"] = horde, bags = bagItems, ["gear-hunts"] = huntItems, ["gear-plan"] = lootItems, gear = lootItems, ["loot-worth"] = lootItems, insights = insightsLog, ["insights-map"] = insightsLog, ["insights-zone"] = insightsLog, ["insights-share"] = insightsLog, ["insights-full"] = insightsLog },
	scenes = {
		hub = function(ns)
			onRoute(ns)
			ns.Fire("TOGGLE_HUB", true)
		end,
		["hub-wide"] = function(ns)
			onRoute(ns)
			ns.Set("hub.width", 1520) ns.Set("hub.height", 640)
			ns.Fire("TOGGLE_HUB", true)
		end,
		["hub-narrow"] = function(ns)
			onRoute(ns)
			ns.Set("hub.width", 760) ns.Set("hub.height", 820)
			ns.Fire("TOGGLE_HUB", true)
		end,
		["hub-horde"] = function(ns)
			onRoute(ns, "forever/horde/undead/01-tirisfal-glades", "Brill")
			ns.Fire("TOGGLE_HUB", true)
		end,
		["tracker-horde"] = function(ns)
			onRoute(ns, "forever/horde/undead/01-tirisfal-glades", "Brill")
		end,
		["hub-class"] = function(ns)
			onRoute(ns)
			ns.Set("hub.tab", "Class")
			ns.Fire("TOGGLE_HUB", true)
		end,
		["hub-prof"] = function(ns)
			onRoute(ns)
			ns.Set("hub.tab", "Professions")
			ns.Fire("TOGGLE_HUB", true)
		end,
		tracker = function(ns)
			onRoute(ns)
		end,
		window = function(ns)
			onRoute(ns)
			ns.Set("guide.style", "window")
		end,
		minimal = function(ns)
			onRoute(ns)
			ns.Set("guide.style", "minimal")
		end,
		settings = function(ns)
			onRoute(ns)
			ns.Fire("SHOW_SETTINGS")
		end,
		["settings-themes"] = function(ns)
			onRoute(ns)
			settingsAtThemes(ns)
		end,
		routebook = function(ns)
			onRoute(ns)
			ns.Fire("SHOW_ZONES")
		end,
		["routebook-page"] = function(ns)
			onRoute(ns)
			ns.RouteBookWindow.OpenRoute(ns.Engine.Route())
		end,
		recipebook = function(ns)
			onRoute(ns)
			ns.Panels.OpenRecipeBook(nil)
		end,
		["recipe-plan"] = function(ns)
			onRoute(ns)
			tailor(ns)
			ns.Set("recipebook.size", { 640, 760 })
			ns.Panels.OpenRecipeBook("tailoring", "plan")
		end,
		["recipe-all"] = function(ns)
			onRoute(ns)
			tailor(ns)
			ns.Set("recipebook.size", { 640, 760 })
			ns.Panels.OpenRecipeBook("tailoring", "all")
			stub.advance(1)
		end,
		["recipe-page"] = function(ns)
			onRoute(ns)
			tailor(ns)
			ns.Panels.OpenRecipeBook("tailoring", "all")
			ns.RecipeBookWindow.ShowRecipe(7629)
		end,
		professions = function(ns)
			onRoute(ns)
			ns.Fire("SHOW_PROFESSIONS")
		end,
		profession = function(ns)
			onRoute(ns)
			ns.Panels.OpenProfession("tailoring")
		end,
		dungeons = function(ns)
			onRoute(ns)
			ns.Fire("SHOW_DUNGEONS")
		end,
		skip = function(ns)
			onRoute(ns)
			ns.Fire("GUIDE_SKIP")
		end,
		bags = function(ns)
			onRoute(ns)
			ToggleBackpack()
		end,
		gear = function(ns)
			onRoute(ns)
			planData(ns)
			SlashCmdList.PATHWISEGEAR("best")
			stub.advance(1)
		end,
		["gear-hunts"] = function(ns)
			onRoute(ns)
			huntData(ns)
			SlashCmdList.PATHWISEGEAR("hunts")
			stub.advance(1)
		end,
		["gear-plan"] = function(ns)
			onRoute(ns)
			planData(ns)
			PathwiseGearSettings = PathwiseGearSettings or {}
			PathwiseGear.Set("config.height", 860)
			SlashCmdList.PATHWISEGEAR("plan")
			stub.advance(1)
		end,
		["loot-worth"] = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISELOOT("worth")
			stub.advance(1)
		end,
		insights = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISEINSIGHTS("")
		end,
		["insights-map"] = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISEINSIGHTS("map")
		end,
		-- The whole Overview at once: run with PREVIEW_H=2400.
		["insights-full"] = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISEINSIGHTS("")
			PathwiseInsightsWindow:ClearAllPoints()
			PathwiseInsightsWindow:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 410, -40)
			PathwiseInsightsWindow:SetSize(780, (UIParent:GetHeight() or 900) - 80)
			SlashCmdList.PATHWISEINSIGHTS("") -- closed,
			SlashCmdList.PATHWISEINSIGHTS("") -- and drawn again at that size
		end,
		["insights-share"] = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISEINSIGHTS("")
			-- Taller than the usual 640 (drag the corner grip), to show the whole page.
			PathwiseInsightsWindow:ClearAllPoints()
			PathwiseInsightsWindow:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 410, -40)
			PathwiseInsightsWindow:SetSize(780, 900)
			stub.clickLabelText("Make a share code")
		end,
		["insights-zone"] = function(ns)
			onRoute(ns)
			SlashCmdList.PATHWISEINSIGHTS("map")
			stub.clickLabelText("Westfall")
		end,
	},
	order = { "hub", "hub-horde", "hub-class", "hub-prof", "hub-wide", "hub-narrow", "tracker", "tracker-horde", "window", "minimal",
		"settings", "settings-themes", "routebook", "routebook-page", "recipebook", "recipe-plan", "recipe-all", "recipe-page", "professions", "profession", "dungeons", "skip", "bags", "gear", "gear-hunts", "gear-plan", "loot-worth", "insights", "insights-map", "insights-zone", "insights-share", "insights-full" },
}
