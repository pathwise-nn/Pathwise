-- Tier 0.5 (Dungeon Set 2): the quest chain that upgrades the first dungeon
-- set, for each class and side. Pathwise's own routes, written by hand.
--
-- Every quest is QuestieDB's Forever data (Data/Data.lua), as corrected in
-- QuestieDB 217ea44 "Fix the Tier 0.5 (Dungeon Set 2) quest chain" and named
-- in fd62a02: Forever gives each class its own hand-ins (84147-84210,
-- 97411-97414 for Horde Paladins, 97447-97450 for Alliance Shamans) from a
-- new Deliana (230319, Ironforge) and Mokvar (230317, Orgrimmar); Bodley's
-- Components and amulet quests go by class; Three Kings of Flame asks for the
-- Ash of Asharell. The goals name only the quest: the guide finds who and
-- where from the data. The notes' items, monsters and dungeons are read from
-- the data too, as the routes load.
-- Not yet walked in game from start to end.

local _, ns = ...
local D = ns.Quests.Data

-- The class hand-ins, in order: An Earnest Proposition, Just Compensation,
-- Anthion's Parting Words, Saving the Best for Last.
local HANDINS = {
	DRUID   = { Alliance = { 84147, 84163, 84179, 84195 }, Horde = { 84155, 84171, 84187, 84203 } },
	HUNTER  = { Alliance = { 84148, 84164, 84180, 84196 }, Horde = { 84156, 84172, 84188, 84204 } },
	MAGE    = { Alliance = { 84149, 84165, 84181, 84197 }, Horde = { 84157, 84173, 84189, 84205 } },
	PALADIN = { Alliance = { 84150, 84166, 84182, 84198 }, Horde = { 97411, 97412, 97413, 97414 } },
	PRIEST  = { Alliance = { 84151, 84167, 84183, 84199 }, Horde = { 84158, 84174, 84190, 84206 } },
	ROGUE   = { Alliance = { 84152, 84168, 84184, 84200 }, Horde = { 84159, 84175, 84191, 84207 } },
	SHAMAN  = { Alliance = { 97447, 97448, 97449, 97450 }, Horde = { 84160, 84176, 84192, 84208 } },
	WARLOCK = { Alliance = { 84153, 84169, 84185, 84201 }, Horde = { 84161, 84177, 84193, 84209 } },
	WARRIOR = { Alliance = { 84154, 84170, 84186, 84202 }, Horde = { 84162, 84178, 84194, 84210 } },
}

-- Bodley's quests by class: Components of Importance, The Left Piece of Lord
-- Valthalak's Amulet, More Components of Importance, The Right Piece.
local BODLEY = {
	DRUID   = { 8963, 8967, 8986, 8989 },
	HUNTER  = { 8964, 8968, 8988, 8992 },
	MAGE    = { 8962, 8966, 8987, 8991 },
	PALADIN = { 8965, 8969, 8986, 8989 },
	PRIEST  = { 8965, 8969, 8987, 8991 },
	ROGUE   = { 8964, 8968, 8985, 8990 },
	SHAMAN  = { 8965, 8969, 8986, 8989 },
	WARLOCK = { 8963, 8967, 8988, 8992 },
	WARRIOR = { 8962, 8966, 8985, 8990 },
}

-- The shared quests that differ only by side.
local SIDE = {
	Alliance = { city = "Ironforge", device = 8922, back = 8977, search = 8929, beginning = 8997 },
	Horde    = { city = "Orgrimmar", device = 8923, back = 8978, search = 8930, beginning = 8998 },
}

---------------------------------------------------------------------------
-- Notes from the data
---------------------------------------------------------------------------

-- The dungeon a monster is in, from the gear it drops (gear[id][6] drops,
-- gear[id][9] the dungeon's area id).
local npcDungeon
local function dungeonOfNpc(npc)
	if not npcDungeon then
		npcDungeon = {}
		for _, g in pairs(D.gear or {}) do
			local dungeon = g[9] and D.dungeons and D.dungeons[g[9]]
			if dungeon then
				for _, n in ipairs(g[6] or {}) do npcDungeon[n] = npcDungeon[n] or dungeon.name end
			end
		end
	end
	return npcDungeon[npc]
end

-- The dungeon the data files a quest under.
local function dungeonOfQuest(q)
	for _, d in pairs(D.dungeons or {}) do
		for _, id in ipairs(d.quests or {}) do if id == q then return d.name end end
	end
end

local function npcName(id) local n = D.npcs[id] return n and n[1] end

-- "Wildheart Boots (Mother Smolderweb, Blackrock Spire)": an item and where it
-- comes from, when the data says.
local function itemSource(id)
	local item = D.items[id]
	if not item then return nil end
	local drops, gear = item[2] or {}, D.gear and D.gear[id]
	local where
	if #drops >= 1 and #drops <= 2 then
		local names, seen = {}, {}
		for _, n in ipairs(drops) do
			local name = npcName(n)
			if name and not seen[name] then seen[name] = true names[#names + 1] = name end
		end
		where = table.concat(names, " or ")
		local dungeon = dungeonOfNpc(drops[1])
		if dungeon then where = where .. ", " .. dungeon end
	elseif gear and gear[9] and D.dungeons[gear[9]] then
		where = D.dungeons[gear[9]].name
	end
	return where and ("%s (%s)"):format(item[1], where)
end

-- The items a quest asks for that the data knows a source for.
local function pieces(q)
	local out = {}
	for _, o in ipairs((D.quests[q] or {})[12] or {}) do
		if o[1] == "i" then out[#out + 1] = itemSource(o[2]) end
	end
	return table.concat(out, "; ")
end

-- A hand-in's note: the quest's own text, then where its pieces drop.
local function needs(q)
	local text, where = (D.quests[q] or {})[19] or "", pieces(q)
	return text .. (where ~= "" and (" Where they drop: " .. where .. ".") or "")
end

-- The monsters a quest asks you to summon and kill, and where.
local function summon(q)
	local names = {}
	for _, o in ipairs((D.quests[q] or {})[12] or {}) do
		if o[1] == "m" then names[#names + 1] = npcName(o[2]) end
	end
	local dungeon = dungeonOfQuest(q)
	return table.concat(names, " and ") .. (dungeon and (" in " .. dungeon) or "")
end

---------------------------------------------------------------------------
-- The routes
---------------------------------------------------------------------------

local function steps(class, faction)
	local h, b, s = HANDINS[class][faction], BODLEY[class], SIDE[faction]
	local giver = faction == "Alliance" and "Deliana" or "Mokvar"
	return {
		-- The proposition, and Mux in Gadgetzan
		{{"accept", h[1]}, note = ("%s, in %s, starts the chain at level 58. Bring 20 gold."):format(giver, s.city), title = giver},
		{{"complete", h[1]}, note = needs(h[1]), title = "An Earnest Proposition"},
		{{"turnin", h[1]}, {"accept", s.device}, title = giver},
		{{"turnin", s.device}, {"accept", 8921}, note = "Mux Manascrambler is in Gadgetzan, Tanaris.", title = "Mux Manascrambler"},
		{{"complete", 8921}, note = "1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, 25 Volcanic Ash and 40 gold (the quest's own list). Volcanic Ash is gathered from Volcanic Ash objects.", title = "The Ectoplasmic Distiller"},
		{{"turnin", 8921}, {"accept", 8924}, title = "Mux Manascrambler"},
		{{"complete", 8924}, note = "Use the Ectoplasmic Distiller near incorporeal undead: 12 each in Silithus, Winterspring and the Eastern Plaguelands. Where they drop: " .. pieces(8924) .. ".", title = "Hunting for Ectoplasm"},
		{{"turnin", 8924}, {"accept", 8925}, title = "Mux Manascrambler"},
		{{"complete", 8925}, note = "Magma Lord Bokk, in the Burning Steppes, drops the Magma Core.", title = "A Portable Power Source"},
		{{"turnin", 8925}, {"accept", 8928}, title = "Mux Manascrambler"},
		{{"complete", 8928}, note = "Buy the Fel Elemental Rod from the imp in the cave at the entrance of Darkwhisper Gorge, southern Winterspring.", title = "A Shifty Merchant"},
		{{"turnin", 8928}, {"accept", s.back}, note = ("Take the Extra-Dimensional Ghost Revealer to %s. You use it later to see Anthion Harmon and Bodley."):format(giver), title = "Mux Manascrambler"},

		-- Just Compensation, and Anthion at Stratholme
		{{"turnin", s.back}, {"accept", h[2]}, title = giver},
		{{"complete", h[2]}, note = needs(h[2]), title = "Just Compensation"},
		{{"turnin", h[2]}, {"accept", s.search}, title = giver},
		{{"turnin", s.search}, {"accept", 8945}, note = "Use the Extra-Dimensional Ghost Revealer at the entrance to Stratholme to see the ghost of Anthion Harmon.", title = "Anthion Harmon"},
		{{"complete", 8945}, {"turnin", 8945}, {"accept", 8946}, note = "Go into Stratholme and rescue Ysida Harmon from Baron Rivendare. Then bring Ysida's Locket to Anthion.", title = "Dead Man's Plea"},
		{{"turnin", 8946}, {"accept", 8947}, title = "Anthion Harmon"},
		{{"complete", 8947}, note = "3 Dark Iron Bars, 20 Enchanted Leather, 3 Mooncloth and 4 Cured Rugged Hides.", title = "Anthion's Strange Request"},
		{{"turnin", 8947}, {"accept", 8948}, title = "Anthion Harmon"},

		-- Falrin in Dire Maul, and the Ring of the Law
		{{"turnin", 8948}, {"accept", 8949}, note = "Falrin Treeshaper is at the library (the Athenaeum) in Dire Maul.", title = "Falrin Treeshaper"},
		{{"complete", 8949}, note = "25 Ogre Warbeads from ogres in Dire Maul or Blackrock Spire.", title = "Falrin's Vendetta"},
		{{"turnin", 8949}, {"accept", 8950}, title = "Falrin Treeshaper"},
		{{"complete", 8950}, note = "1 Jeering Spectre's Essence, 4 Dark Runes and 8 Large Brilliant Shards.", title = "The Instigator's Enchantment"},
		{{"turnin", 8950}, {"accept", 9015}, title = "Falrin Treeshaper"},
		{{"complete", 9015}, note = "In Blackrock Depths, place the Banner of Provocation in the centre of the Ring of the Law as High Justice Grimstone sentences you. Slay Theldren and his gladiators for the Top Piece of Lord Valthalak's Amulet.", title = "The Challenge"},
		{{"turnin", 9015}, {"accept", h[3]}, title = "Anthion Harmon"},
		{{"complete", h[3]}, note = needs(h[3]), title = "Anthion's Parting Words"},
		{{"turnin", h[3]}, {"accept", 8960}, title = giver},

		-- Bodley at Blackrock Mountain
		{{"turnin", 8960}, {"accept", 8961}, note = "Use the Extra-Dimensional Ghost Revealer near Blackrock Spire, inside Blackrock Mountain, to find Bodley.", title = "Bodley"},
		{{"complete", 8961}, note = needs(8961) .. " The data has no source for the Hallowed Brazier.", title = "Three Kings of Flame"},
		{{"turnin", 8961}, {"accept", b[1]}, title = "Bodley"},
		{{"complete", b[1]}, note = needs(b[1]), title = "Components of Importance"},
		{{"turnin", b[1]}, {"accept", b[2]}, title = "Bodley"},
		{{"complete", b[2]}, note = "Use the Brazier of Beckoning to summon " .. summon(b[2]) .. ".", title = "The Left Piece of Lord Valthalak's Amulet"},
		{{"turnin", b[2]}, {"accept", 8970}, title = "Bodley"},
		{{"complete", 8970}, note = "20 Bloodkelp from the Strashaz naga on Alcaz Island, Dustwallow Marsh.", title = "I See Alcaz Island In Your Future..."},
		{{"turnin", 8970}, {"accept", b[3]}, title = "Bodley"},
		{{"complete", b[3]}, note = needs(b[3]), title = "More Components of Importance"},
		{{"turnin", b[3]}, {"accept", b[4]}, title = "Bodley"},
		{{"complete", b[4]}, note = "Use the Brazier of Beckoning to summon " .. summon(b[4]) .. ".", title = "The Right Piece of Lord Valthalak's Amulet"},
		{{"turnin", b[4]}, {"accept", 8994}, title = "Bodley"},
		{{"complete", 8994}, note = "40 Blackrock Bracers, which the Scarshield and Firebrand monsters drop, and a Flask of Supreme Power.", title = "Final Preparations"},
		{{"turnin", 8994}, {"accept", 8995}, title = "Bodley"},
		{{"complete", 8995}, {"turnin", 8995}, {"accept", 8996}, note = "Use the Brazier of Beckoning to summon " .. summon(8995) .. ". Use Lord Valthalak's Amulet on his corpse, then give it to the Spirit of Lord Valthalak.", title = "Mea Culpa, Lord Valthalak"},
		{{"turnin", 8996}, {"accept", s.beginning}, title = "Bodley"},

		-- The last hand-in
		{{"turnin", s.beginning}, {"accept", h[4]}, title = giver},
		{{"complete", h[4]}, note = needs(h[4]), title = "Saving the Best for Last"},
		{{"turnin", h[4]}, title = giver},
	}
end

local ORDER = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
for _, faction in ipairs({ "Alliance", "Horde" }) do
	for _, class in ipairs(ORDER) do
		Pathwise.RegisterRoute({category = "Class", classes = {class}, faction = faction,
			id = ("pathwise/dungeon-set-2/%s/%s"):format(faction:lower(), class:lower()),
			levels = {58, 60}, map = faction == "Alliance" and 1455 or 1454,
			title = "Tier 0.5: Dungeon Set 2", steps = steps(class, faction)})
	end
end

Pathwise.DungeonSet2 = { HANDINS = HANDINS, BODLEY = BODLEY, SIDE = SIDE }
