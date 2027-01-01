-- Tests for Pathwise_Gear: weights, scoring, wearing rules, Pawn scale
-- strings, Pawn's own verdicts when installed, the tooltip line, bag arrows,
-- quest reward picks and the panel. Loaded by tests/run.lua.
local h = ...
local test, eq, near, ok, fresh, lastPrint = h.test, h.eq, h.near, h.ok, h.fresh, h.lastPrint

local INT, SP, STR, AGI, STA, DPS = "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", "ITEM_MOD_STRENGTH_SHORT",
	"ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"

-- Item facts: { name, quality, ilvl, sell, classID, subclassID, equipLoc, minLevel }
local ITEMS = {
	[101] = { { "Worn Cloth Hood", 1, 10, 5, 4, 1, "INVTYPE_HEAD", 5 }, { [INT] = 2 } },
	[102] = { { "Glyphed Hood", 2, 18, 40, 4, 1, "INVTYPE_HEAD", 13 }, { [INT] = 6, [STA] = 2 } },
	[103] = { { "Iron Helm", 2, 18, 40, 4, 4, "INVTYPE_HEAD", 13 }, { [STR] = 8, [STA] = 6 } },
	[104] = { { "Frost Dagger", 2, 20, 60, 2, 15, "INVTYPE_WEAPON", 14 }, { [INT] = 3, [SP] = 4, [DPS] = 8 } },
	[105] = { { "Elder Staff", 2, 22, 70, 2, 10, "INVTYPE_2HWEAPON", 15 }, { [INT] = 8, [SP] = 7, [DPS] = 14 } },
	[106] = { { "Mail Gloves", 2, 18, 30, 4, 3, "INVTYPE_HAND", 13 }, { [INT] = 9 } },
	[107] = { { "Hood of Ages", 2, 25, 90, 4, 1, "INVTYPE_HEAD", 30 }, { [INT] = 12 } },
	[108] = { { "Silk Cowl", 2, 18, 40, 4, 1, "INVTYPE_HEAD", 13 }, { [INT] = 4 } },
}

local function gear(setup)
	local stub, ns = fresh()
	stub.player.level = 20
	for id, d in pairs(ITEMS) do stub.itemInfo[id], stub.itemStats[id] = d[1], d[2] end
	stub.equipped[1] = 101 -- the worn hood on the head
	if setup then setup(stub) end
	local g = stub.loadAddon(".", "Pathwise_Gear")
	stub.moveTo(1420, 60, 52)
	stub.login()
	return stub, ns, g
end

local function contains(list, text)
	for _, t in ipairs(list) do if tostring(t):find(text, 1, true) then return true end end
	return false
end

test("gear: Pathwise's weights for every class and spec, scaled so the best stat is 1", function()
	local _, _, g = gear()
	local W = g.Weights
	for class, list in pairs({ WARRIOR = 3, PALADIN = 3, HUNTER = 3, ROGUE = 3, PRIEST = 3, SHAMAN = 3, MAGE = 3, WARLOCK = 3, DRUID = 4 }) do
		eq(#W.Specs(class), list, class)
		for _, s in ipairs(W.Specs(class)) do
			local w = W.For(class, s.key)
			local top = 0
			for _, k in ipairs({ "str", "agi", "int", "sta", "spi", "sp", "heal", "ap", "rap" }) do top = math.max(top, w[k] or 0) end
			near(top, 1, 1e-9, class .. " " .. s.key)
			local top60, w60 = 0, W.For(class, s.key, 60)
			for _, k in ipairs({ "str", "agi", "int", "sta", "spi", "sp", "heal", "ap", "rap" }) do top60 = math.max(top60, w60[k] or 0) end
			near(top60, 1, 1e-9, class .. " " .. s.key .. " at 60")
			ok(w60 ~= w and s.max and s.maxNote, s.key .. " has its own weights at 60")
			-- Every stat a spec is given is one the game sends, or one made from those.
			local known = { health = true, mana = true, rdps = true }
			for _, k in pairs(g.Gear.STATS) do known[k] = true end
			for k in pairs(s.w) do ok(known[k], s.key .. ": " .. k) end
			for k in pairs(s.max) do ok(known[k], s.key .. " at 60: " .. k) end
		end
	end
	local arms = W.For("WARRIOR", "arms")
	ok(arms.str > arms.agi and arms.agi > 0, "Strength over Agility for a Warrior")
	ok(not arms.int, "no Intellect for a Warrior")
	ok(arms.dps > 5, "weapon DPS counts a lot")
	local frost = W.For("MAGE", "frost")
	ok(frost.sp > 0 and frost.int > 0 and not frost.str, "a Frost Mage: spell damage and Intellect, no Strength")
	ok(frost.spFrost == frost.sp, "frost damage counts like spell damage")
end)

test("gear: each spec's weights keep the order the Forever class guides give", function()
	local _, _, g = gear()
	local F = g.Weights.For
	local function above(class, spec, a, b) local w = F(class, spec); ok((w[a] or 0) > (w[b] or 0), ("%s %s: %s over %s"):format(class, spec, a, b)) end
	-- Melee: weapon damage first, then Hit, then Crit.
	for _, cs in ipairs({ { "WARRIOR", "arms" }, { "WARRIOR", "fury" }, { "ROGUE", "combat" }, { "PALADIN", "retribution" }, { "SHAMAN", "enhancement" } }) do
		above(cs[1], cs[2], "hit", "crit")
		ok(F(cs[1], cs[2]).expertise, cs[2] .. " values Expertise")
	end
	above("ROGUE", "assassination", "agi", "str")
	above("WARRIOR", "arms", "str", "agi")
	-- Forever's changes the guides point out.
	above("DRUID", "feral", "str", "agi")
	above("HUNTER", "survival", "dps", "rdps")
	above("HUNTER", "marksmanship", "int", "spi")
	ok(F("HUNTER", "marksmanship").int > F("HUNTER", "beastmastery").int, "Careful Aim: Marksmanship values Intellect most")
	above("SHAMAN", "enhancement", "int", "agi")
	above("PALADIN", "retribution", "int", "agi")
	above("PALADIN", "protection", "sp", "int")
	above("WARLOCK", "affliction", "spi", "int")
	above("WARLOCK", "destruction", "haste", "spi")
	above("MAGE", "arcane", "spi", "int")
	above("PRIEST", "holy", "spi", "int")
	above("PRIEST", "shadow", "sp", "int")
	above("DRUID", "balance", "int", "spi")
	-- Forever's stat rules: one crit for spells and melee; gear's attack power counts for ranged.
	for _, cs in ipairs({ { "MAGE", "frost" }, { "PRIEST", "shadow" }, { "WARLOCK", "affliction" }, { "SHAMAN", "restoration" } }) do
		local w = F(cs[1], cs[2])
		ok(w.crit and w.crit == w.spellCrit, cs[2] .. ": plain crit counts like spell crit")
	end
	local bm = F("HUNTER", "beastmastery")
	eq(bm.ap, bm.rap, "a Hunter values attack power like ranged attack power")
end)

-- Best in Slot (Level): test items given a source in Pathwise's gear data
-- (a world drop), as tools/data/build.lua writes them.
local function withGear(stub)
	local G = Pathwise.Suite.Data.gear
	G[102] = { 13, 18, 4, 1, nil, nil, nil, true }
	G[108] = { 13, 18, 4, 1, nil, nil, nil, true }
	G[107] = { 30, 25, 4, 1, nil, nil, nil, true }
	G[103] = { 13, 18, 4, 4, nil, nil, nil, true }
	G[104] = { 14, 20, 2, 15, nil, nil, nil, true }
end

test("gear: Hit, Crit and the like come as points on an item and count in percent", function()
	local _, _, g = gear(function(s)
		s.itemInfo[109] = { "Swift Band", 2, 20, 30, 4, 0, "INVTYPE_FINGER", 15 }
		s.itemStats[109] = { ITEM_MOD_HASTE_RATING_SHORT = 10, ITEM_MOD_EXPERTISE_RATING_SHORT = 5, ITEM_MOD_HIT_RATING_SHORT = 7,
			ITEM_MOD_CRIT_RATING_SHORT = 14, ITEM_MOD_DODGE_RATING_SHORT = 12, ITEM_MOD_PARRY_RATING_SHORT = 15, ITEM_MOD_BLOCK_RATING_SHORT = 5,
			ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 6 }
	end)
	local G = g.Gear
	local st = G.Stats("item:109")
	near(st.haste, 1, 1e-9)
	near(st.expertise, 0.5, 1e-9)
	near(st.hit, 0.7, 1e-9, "the tooltip says 0.7%")
	near(st.crit, 1, 1e-9, "14 points: the tooltip says 1.0%")
	near(st.dodge, 1, 1e-9) near(st.parry, 1, 1e-9) near(st.block, 1, 1e-9)
	eq(st.defense, 6, "Defense is a point each")
	-- A caster's plain Hit and Crit count like spell hit and crit.
	local w = G.Weights()
	near(G.Score("item:109"), 0.7 * w.spellHit + 1 * w.spellCrit, 1e-9)
	-- The client's own answer wins over the table.
	GetCombatRatingBonusForCombatRatingValue = function(_, v) return v / 20 end
	local _, _, g2 = gear(function(s)
		s.itemInfo[109] = { "Swift Band", 2, 20, 30, 4, 0, "INVTYPE_FINGER", 15 }
		s.itemStats[109] = { ITEM_MOD_HIT_RATING_SHORT = 10 }
	end)
	near(g2.Gear.Stats("item:109").hit, 0.5, 1e-9)
	GetCombatRatingBonusForCombatRatingValue = nil
end)

test("gear: Spell Power is damage and healing, one school only counts for who casts it", function()
	local stub, _, g = gear(function(s)
		s.itemInfo[109] = { "Power Band", 2, 20, 30, 4, 0, "INVTYPE_FINGER", 15 }
		s.itemStats[109] = { ITEM_MOD_SPELL_POWER_SHORT = 10 }
		s.itemInfo[111] = { "Frost Band", 2, 20, 30, 4, 0, "INVTYPE_FINGER", 15 }
		s.itemStats[111] = { ITEM_MOD_FROST_DAMAGE_DONE_SHORT = 10 }
		s.itemInfo[112] = { "Holy Band", 2, 20, 30, 4, 0, "INVTYPE_FINGER", 15 }
		s.itemStats[112] = { ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = 10 }
	end)
	local G, W = g.Gear, g.Weights
	near(G.Score("item:109"), 10, 1e-9, "a Frost Mage's Spell Power")
	near(G.Score("item:111"), 10, 1e-9, "frost damage is as good while levelling")
	near(G.Score("item:112"), 0, 1e-9, "holy damage is nothing to a mage")
	local holy = W.For("PRIEST", "holy", 60)
	near(holy.power, holy.heal + holy.sp, 1e-9, "a healer's Spell Power heals")
	ok(holy.power >= 1)
end)

test("gear: level 60 has its own weights, and its own order", function()
	local stub, _, g = gear()
	local G, W = g.Gear, g.Weights
	local function above(class, spec, a, b) local w = W.For(class, spec, 60); ok((w[a] or 0) > (w[b] or 0), ("%s %s at 60: %s over %s"):format(class, spec, a, b)) end
	for _, cs in ipairs({ { "WARRIOR", "arms" }, { "WARRIOR", "fury" }, { "PALADIN", "retribution" }, { "SHAMAN", "enhancement" }, { "HUNTER", "beastmastery" }, { "ROGUE", "combat" }, { "MAGE", "fire" }, { "WARLOCK", "destruction" } }) do above(cs[1], cs[2], "hit", "crit") end
	-- A point of Intellect or Spirit does little for a damage caster at 60.
	for _, cs in ipairs({ { "MAGE", "frost" }, { "MAGE", "fire" }, { "PRIEST", "shadow" }, { "WARLOCK", "affliction" }, { "DRUID", "balance" } }) do
		above(cs[1], cs[2], "sp", "int") above(cs[1], cs[2], "int", "spi")
		ok(W.For(cs[1], cs[2], 60).int < 0.4, cs[2] .. ": Intellect")
	end
	above("DRUID", "feral", "agi", "str")
	above("DRUID", "restoration", "spi", "int")
	above("DRUID", "bear", "sta", "agi")
	above("WARRIOR", "protection", "sta", "str")
	-- The level picks the set: yours, or the one a list is for.
	local now = G.Weights().int
	near(now, W.For("MAGE", "frost").int, 1e-9)
	near(G.Weights(60).int, W.For("MAGE", "frost", 60).int, 1e-9)
	ok(G.Score("item:102") > G.Score("item:102", 60), "6 Intellect is worth more while levelling")
	stub.player.level = 60
	stub.fire("PLAYER_LEVEL_UP", 60)
	near(G.Weights().int, W.For("MAGE", "frost", 60).int, 1e-9)
end)

test("gear: a pasted scale's Hit and Crit per point or per 1%, whichever it is", function()
	local _, _, g = gear()
	local G = g.Gear
	-- Forever's sites: a point of Hit is worth about as much as a point of a base stat.
	G.ImportScale('( Pawn: v1: "Points": Class=Mage, SpellPower=1, Intellect=0.2, HitRating=1.2, CritRating=0.8 )')
	local w = G.Weights()
	near(w.hit, 12, 1e-9, "10 points make 1%")
	near(w.crit, 11.2, 1e-9, "14 points make 1%")
	near(w.power, 1, 1e-9) near(w.sp, 1, 1e-9, "spell damage counts as Spell Power does")
	near(w.spFrost, 1, 1e-9, "and the spec's own school")
	-- Classic's strings, and what you type yourself: per 1%.
	G.ImportScale('( Pawn: v1: "Percent": Class=Mage, SpellPower=1, HitRating=14, CritRating=10 )')
	near(G.Weights().hit, 14, 1e-9)
	G.ImportScale('"Mine": Intellect=1, Crit=3')
	near(G.Weights().crit, 3, 1e-9)
end)

test("gear: relics are for the class that carries them", function()
	local stub, _, g = gear(function(s)
		s.itemInfo[109] = { "Some Idol", 2, 20, 30, 4, 8, "INVTYPE_RELIC", 15 }
		s.itemInfo[111] = { "Some Totem", 2, 20, 30, 4, 9, "INVTYPE_RELIC", 15 }
	end)
	eq(select(2, g.Gear.Usable("item:109")), "relic", "a mage carries none")
	stub.player.class = "DRUID"
	eq((g.Gear.Usable("item:109")), true)
	eq((g.Gear.Usable("item:111")), false)
	stub.player.class = "MAGE"
end)

test("gear: mail and plate count for a plan past 40 before you can wear them", function()
	local stub, _, g = gear()
	stub.player.class = "WARRIOR"
	eq(select(2, g.Gear.Usable("item:103")), "armor", "no plate at 20")
	eq((g.Gear.Usable("item:103", 40)), true)
	withGear(stub)
	g.Best.Clear()
	local function head(level) for _, e in ipairs(g.Best.ListFor(level)) do if e.slot == 1 then return e end end end
	ok(not head(39) or head(39).id ~= 103)
	eq(head(45).id, 103)
	stub.player.class = "MAGE"
end)

test("gear best: the best per slot for my level, and where it comes from", function()
	local stub, ns, g = gear()
	withGear(stub)
	local B = g.Best
	B.Clear()
	local list = B.List()
	local head
	for _, e in ipairs(list) do if e.slot == 1 then head = e end end
	ok(head, "a head piece")
	eq(head.id, 102, "Glyphed Hood beats Silk Cowl, plate is left out, Hood of Ages needs 30")
	eq(B.SourceText(head.source), "World drop (random monsters)")
	ok(head.pct and head.pct > 0, "better than the worn hood")
	for _, e in ipairs(list) do ok(e.id ~= 103, "no plate for a mage") end
	-- Looking 10 levels ahead (the panel offers up to +5; ListFor takes any).
	local ahead = B.ListFor(30)
	for _, e in ipairs(ahead) do if e.slot == 1 then eq(e.id, 107, "at 30 the Hood of Ages") end end
	-- Is it the best? For my level, for the level it needs, or not at all.
	eq(B.IsBest(102), 20)
	eq(select(2, B.IsBest(102)), "Head")
	eq(B.IsBest(108), nil, "Silk Cowl is not")
	eq(B.IsBest(107), 30, "the best at the level it needs")
	eq(B.IsBest(103), nil, "plate: never for a mage")
end)

test("gear best: beside Pathwise, Gear's own copy of the data is not built; Pathwise's is read", function()
	local stub, ns, g = gear()
	withGear(stub)
	eq(g.GearData, nil, "no copy beside Pathwise")
	eq(g.S.Data, ns.Data, "Pathwise's data")
	ok(g.Best.Available(), "Best in Slot works")
	ok(#g.Best.List() > 0, "and lists gear")
end)

test("gear best: items the game has not loaded are asked for", function()
	local stub, ns, g = gear()
	withGear(stub)
	stub.uncached[108] = true
	g.Best.Clear()
	local _, pending = g.Best.List()
	ok(pending >= 1, "one still loading")
	ok(stub.requested[108], "asked the game for it")
end)

test("gear best: picking one up is announced on screen, with a sound and in chat", function()
	local stub, ns, g = gear(function(s) s.bags[0] = { { itemID = 101 } } end)
	withGear(stub)
	g.Best.Clear()
	g.Best.CheckBags() -- the first look only counts
	eq(#stub.notices, 0)
	stub.bags[0][2] = { itemID = 108 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(#stub.notices, 0, "Silk Cowl is not the best: no alert")
	stub.bags[0][3] = { itemID = 102 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(stub.notices[1], "Best in slot for your level: Glyphed Hood (Head)")
	eq(stub.sounds[1], 8959)
	ok(lastPrint(stub):find("best in slot for your level"), lastPrint(stub))
	stub.bags[0][4] = { itemID = 107 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(stub.notices[2], "Best in slot for level 30: Hood of Ages (Head)", "and up: the level it needs")
	g.Set("gear.bisAlert", false)
	stub.bags[0][5] = { itemID = 104 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(#stub.notices, 2, "switched off")
end)

test("gear best: a star in the bags and a line on the tooltip", function()
	local stub, ns, g = gear(function(s) s.bags[0] = { { itemID = 102 }, { itemID = 108 } } end)
	withGear(stub)
	g.Best.Clear()
	local b1, b2 = stub.bagButton(1), stub.bagButton(2)
	ContainerFrameCombinedBags:UpdateItems()
	local function star(b)
		for _, f in ipairs(stub.frames) do
			if f.parent == b and rawget(f, "texture") and f.texture:find("glyph%-best") then return f end
		end
	end
	ok(star(b1) and star(b1).shown, "a star on the Glyphed Hood")
	ok(not star(b2) or not star(b2).shown, "none on the Silk Cowl")
	local lines = stub.showTooltip("item:102")
	ok(lines[1][2]:find("^Best in slot · %+"), lines[1][2])
	lines = stub.showTooltip("item:107")
	eq(lines[1][2], "Best in slot for level 30")
end)

-- Crafted: a cloth helm Tailoring makes at 110 (spell 990001, taught by
-- recipe item 990002, sold by a vendor of the data), better than any other.
local function withCraft(stub, opts)
	opts = opts or {}
	local D = Pathwise.Suite.Data
	stub.itemInfo[990000] = { "Tailored Cap", 2, 20, 50, 4, 1, "INVTYPE_HEAD", opts.req or 15 }
	stub.itemStats[990000] = { ITEM_MOD_INTELLECT_SHORT = 10 }
	local vendor
	for id, n in pairs(D.npcs) do if n[5] and not n[4] then vendor = id break end end
	D.items[990002] = { "Pattern: Tailored Cap", nil, nil, { vendor } }
	D.gear[990000] = { opts.req or 15, 20, 4, 1, nil, nil, nil, nil, nil, { 197, 110, 990001, 990002, opts.sod, opts.bop } }
	return vendor
end

test("gear best: crafted gear, by anyone or by me, with its recipe", function()
	local stub, ns, g = gear()
	withGear(stub)
	local vendor = withCraft(stub)
	local B = g.Best
	B.Clear()
	local function head() for _, e in ipairs(B.List()) do if e.slot == 1 then return e end end end
	eq(head().id, 990000, "the crafted cap is the best head")
	eq(head().source.kind, "craft")
	ok(B.SourceText(head().source):find("^Crafted: Tailoring 110 %(Auction House"), B.SourceText(head().source))
	eq(B.Chase(head()), false, "nowhere to point when you are not the crafter")
	-- With Tailoring: my craft, its recipe from the vendor, and the arrow there.
	stub.skills[197] = { 90, 150 }
	B.Clear()
	local text = B.SourceText(head().source)
	ok(text:find("^Craft it at Tailoring 110 %(you have 90%)"), text)
	ok(text:find("Pattern: Tailored Cap from "), text)
	ok(B.Chase(head()), "the arrow goes to the pattern's vendor")
	-- Mine only, without the profession: gone.
	stub.skills[197] = nil
	g.Set("gear.bisCrafted", "mine")
	B.Clear()
	ok(head().id ~= 990000, "not mine: left out")
	g.Set("gear.bisCrafted", "off")
	stub.skills[197] = { 120, 150 }
	B.Clear()
	ok(head().id ~= 990000, "crafted gear off")
end)

test("gear best: bind on pickup crafts are only yours; Season of Discovery recipes can be hidden", function()
	local stub, ns, g = gear()
	withGear(stub)
	withCraft(stub, { bop = true, sod = true })
	local B = g.Best
	local function head() B.Clear() for _, e in ipairs(B.List()) do if e.slot == 1 then return e end end end
	ok(head().id ~= 990000, "binds on pickup: no one can sell it to you")
	stub.skills[197] = { 120, 150 }
	eq(head().id, 990000, "but you can make it")
	ok(B.SourceText(head().source):find("Season of Discovery recipe: found in Forever, not confirmed"), B.SourceText(head().source))
	g.Set("gear.bisSod", false)
	ok(head().id ~= 990000, "Season of Discovery recipes hidden")
end)

-- A page of Gear's own options window: its rows, and their texts.
local function page(g, key)
	for _, c in ipairs(g.Config.CATEGORIES) do
		if c.key == key then
			local rows = c.rows()
			local texts = {}
			for _, r in ipairs(rows) do
				if type(r[2]) == "string" then texts[#texts + 1] = r[2] end
				if r[1] == "toggle" or r[1] == "dropdown" or r[1] == "choice" then texts[#texts + 1] = r[r[1] == "toggle" and 4 or 5] end
			end
			return rows, texts
		end
	end
end
local function row(rows, kind, label)
	for _, r in ipairs(rows) do if r[1] == kind and tostring(r[2]):find(label, 1, true) then return r end end
end

-- An item card on a page: by its name, and (when given) its corner note.
local function card(rows, title, corner)
	for _, r in ipairs(rows) do
		if r[1] == "item" and r[3].title == title and (not corner or r[3].corner == corner) then return r end
	end
end

test("gear best page: slot by slot, and the options", function()
	local stub, ns, g = gear()
	withGear(stub)
	g.Best.Clear()
	SlashCmdList.PATHWISEGEAR("best")
	ok(_G.PathwiseGearConfig and _G.PathwiseGearConfig.shown, "/pwgear best opens Gear's own window")
	eq(g.Config.Current(), "best", "on Best in Slot")
	local rows, texts = page(g, "best")
	ok(contains(texts, "Best in Slot (Level)"), "its heading")
	local hood = card(rows, "Glyphed Hood")
	ok(hood, table.concat(texts, " | "))
	eq(hood[2], "item:102", "its card shows the item's own icon and tooltip")
	ok(hood[3].sub:find("Head", 1, true) and hood[3].sub:find("World drop", 1, true), "the slot, and where it comes from")
	ok(hood[3].corner:find("^%+%d+%%$"), hood[3].corner)
	ok(row(rows, "toggle", "Alert when I pick one up"))
	ok(row(rows, "choice", "Crafted gear") and row(rows, "toggle", "Season of Discovery recipes"))
	eq(row(rows, "choice", "Look ahead")[3], "gear.bisAhead")
	hood[3].onClick("LeftButton")
	ok(lastPrint(stub):find("World drop"), lastPrint(stub))
end)

-- The planner: only these pieces exist, so the sums can be checked by hand.
local function onlyThese(stub, gearRows, info)
	local G = Pathwise.Suite.Data.gear
	for id in pairs(G) do G[id] = nil end
	for id, r in pairs(gearRows) do G[id] = r end
	for id, d in pairs(info or {}) do stub.itemInfo[id], stub.itemStats[id] = d[1], d[2] end
end
local function slotRow(plan, slot) for _, r in ipairs(plan.slots) do if r.slot == slot then return r end end end

test("gear plan: the whole character against the best, and how close it is", function()
	local stub, ns, g = gear()
	onlyThese(stub, { [102] = { 13, 18, 4, 1, nil, nil, nil, true }, [107] = { 30, 25, 4, 1, nil, nil, nil, true } })
	g.Best.Clear()
	local plan = g.Plan.Build()
	eq(plan.level, 20)
	eq(#plan.slots, #g.Best.ORDER, "every slot of the character")
	local head = slotRow(plan, 1)
	eq(head.state, "get")
	eq(head.best.id, 102)
	local worn, best = g.Gear.Score("item:101"), g.Gear.Score("item:102")
	near(head.gain, best - worn, 1e-9)
	near(plan.share, worn / best, 1e-9, "what you wear against the best")
	eq(slotRow(plan, 5).state, "empty", "nothing known for the chest")
	-- By 60: the hood for level 30, which you cannot wear yet.
	g.Set("gear.planFor", 60)
	plan = g.Plan.Build()
	eq(plan.level, 60)
	eq(slotRow(plan, 1).best.id, 107)
	eq(slotRow(plan, 1).state, "later")
	-- Wearing the best: nothing to get.
	g.Set("gear.planFor", 0)
	stub.equipped[1] = 102
	g.Gear.Clear() g.Best.Clear()
	plan = g.Plan.Build()
	eq(slotRow(plan, 1).state, "best")
	near(plan.share, 1, 1e-9)
	eq(#plan.stops, 0)
	-- In the bags: put it on, no trip needed.
	stub.equipped[1], stub.items[102] = 101, 1
	g.Gear.Clear() g.Best.Clear()
	plan = g.Plan.Build()
	eq(slotRow(plan, 1).state, "have")
	eq(#plan.stops, 0)
end)

test("gear plan: rings keep their place, and the best replaces the weaker one", function()
	local stub, ns, g = gear(function(stub)
		local function ring(int) return { { "Ring " .. int, 2, 18, 40, 4, 0, "INVTYPE_FINGER", 13 }, { [INT] = int } } end
		for id, int in pairs({ [120] = 9, [121] = 6, [122] = 3, [123] = 1 }) do local r = ring(int) stub.itemInfo[id], stub.itemStats[id] = r[1], r[2] end
	end)
	local W = { 13, 18, 4, 0, nil, nil, nil, true }
	onlyThese(stub, { [120] = W, [121] = W, [122] = W })
	-- The second best is worn in the second slot: it stays there.
	stub.equipped[11], stub.equipped[12] = 123, 121
	g.Gear.Clear() g.Best.Clear()
	local plan = g.Plan.Build()
	eq(slotRow(plan, 12).state, "best")
	eq(slotRow(plan, 11).best.id, 120)
	-- The best worn in the second slot: the next one goes to the first.
	stub.equipped[12] = 120
	g.Gear.Clear() g.Best.Clear()
	plan = g.Plan.Build()
	eq(slotRow(plan, 12).state, "best")
	eq(slotRow(plan, 11).best.id, 121)
	-- Neither worn: the best against the weaker ring.
	stub.equipped[11], stub.equipped[12] = 122, 123
	g.Gear.Clear() g.Best.Clear()
	plan = g.Plan.Build()
	eq(slotRow(plan, 12).best.id, 120)
	eq(slotRow(plan, 11).best.id, 121)
end)

test("gear best: a slot where what you wear beats all that is left is not one to chase", function()
	-- Hood of Ages is worn: nothing at level 20 comes near it.
	local stub, ns, g = gear(function(stub) stub.player.level = 30 stub.equipped[1] = 107 end)
	onlyThese(stub, { [102] = { 13, 18, 4, 1, nil, nil, nil, true } })
	g.Best.Clear()
	local head = g.Best.List()[1]
	eq(head.id, 102)
	eq(head.beaten, true)
	eq(head.worn.id, 107)
	eq(g.Best.IsBest(102), nil, "no star, no alert, when it lands in your bags")
	local rows = page(g, "best")
	ok(not card(rows, "Glyphed Hood"), "not offered")
	local c = card(rows, "Hood of Ages")
	eq(c[3].corner, "WEARING")
	ok(c[3].sub:find("Nothing better", 1, true))
	ok(contains(select(2, page(g, "best")), "You have the best of everything"))
end)

test("gear best: rings against the weaker one; two pieces against a two-hander together", function()
	local function ring(name, int) return { { name, 2, 18, 40, 4, 0, "INVTYPE_FINGER", 13 }, { [INT] = int } } end
	local from = { 13, 18, 4, 0, nil, nil, nil, true }
	local stub, ns, g = gear(function(stub) stub.itemInfo[120], stub.itemStats[120] = ring("Raid Band", 9)[1], ring("", 9)[2]
		stub.itemInfo[121], stub.itemStats[121] = ring("Old Band", 2)[1], ring("", 2)[2]
		stub.equipped[1], stub.equipped[11], stub.equipped[12] = nil, 120, 121 end)
	onlyThese(stub, { [122] = from, [123] = from }, { [122] = ring("Good Band", 6), [123] = ring("Fair Band", 4) })
	g.Gear.Clear() g.Best.Clear()
	local by = {}
	for _, e in ipairs(g.Best.List()) do by[e.id] = e end
	eq(by[122].worn.id, 121, "the better new ring for the weaker worn one")
	ok(by[122].pct > 0 and not by[122].beaten)
	ok(by[123].beaten, "the other keeps its place")
	-- A dagger and a tome: less than the staff in hand, or more.
	local tome = function(int) return { { "Tome", 2, 18, 40, 4, 0, "INVTYPE_HOLDABLE", 13 }, { [INT] = int } } end
	for _, case in ipairs({ { 1, true }, { 40, false } }) do
		stub, ns, g = gear(function(stub) stub.equipped[1] = nil stub.equipped[16] = 105 end)
		onlyThese(stub, { [104] = { 14, 20, 2, 15, nil, nil, nil, true }, [124] = { 13, 18, 4, 0, nil, nil, nil, true } }, { [124] = tome(case[1]) })
		g.Gear.Clear() g.Best.Clear()
		local n = 0
		for _, e in ipairs(g.Best.List()) do n = n + 1 eq(e.beaten, case[2], e.name) end
		eq(n, 2)
	end
end)

test("gear plan: a two-hander counts against both hands", function()
	local stub, ns, g = gear(function(stub) stub.equipped[16] = 104 end)
	onlyThese(stub, { [105] = { 15, 22, 2, 10, nil, nil, nil, true } })
	g.Best.Clear()
	local plan = g.Plan.Build()
	local main = slotRow(plan, 16)
	eq(main.best.id, 105)
	eq(main.slotName, "Two-hand")
	near(main.gain, g.Gear.Score("item:105") - g.Gear.Score("item:104"), 1e-9)
	eq(slotRow(plan, 17).state, "none", "no off hand with it")
	-- Holding the two-hander, a weaker dagger is no upgrade.
	stub.equipped[16] = 105
	onlyThese(stub, { [104] = { 14, 20, 2, 15, nil, nil, nil, true } })
	g.Gear.Clear() g.Best.Clear()
	plan = g.Plan.Build()
	eq(slotRow(plan, 16).state, "best")
	near(plan.share, 1, 1e-9)
end)

test("gear plan: where to go, sure things first, and one click tracks it all", function()
	local stub, ns, g = gear(function(stub)
		stub.itemInfo[130], stub.itemStats[130] = { "Traveler's Sash", 2, 18, 30, 4, 1, "INVTYPE_WAIST", 13 }, { [INT] = 4 }
		stub.itemInfo[131], stub.itemStats[131] = { "Traveler's Cloak", 2, 18, 30, 4, 1, "INVTYPE_CLOAK", 13 }, { [INT] = 3 }
	end)
	local D = Pathwise.Suite.Data
	-- A vendor with a place on a map, for both sides.
	local vendor, map
	local ids = {}
	for id, n in pairs(D.npcs) do if n[4] == "AH" and n[5] and next(n[5]) then ids[#ids + 1] = id end end
	table.sort(ids)
	vendor = ids[1]
	map = next(D.npcs[vendor][5])
	onlyThese(stub, { [102] = { 13, 18, 4, 1, nil, nil, nil, true }, [130] = { 13, 18, 4, 1, nil, nil, { vendor } }, [131] = { 13, 18, 4, 1, nil, nil, { vendor } } })
	g.Best.Clear()
	local plan = g.Plan.Build()
	eq(#plan.stops, 2, "the vendor, and world drops")
	local first = plan.stops[1]
	eq(#first.items, 2, "both pieces at one stop")
	eq(first.items[1].best.id, 130, "the bigger gain first")
	eq(first.what, "2 from vendors")
	eq(plan.stops[2].key, "world", "luck comes after")
	ok(g.Plan.Go(first), "the way is shown")
	ok(g.Hunts.IsTracked(130) and g.Hunts.IsTracked(131), "and both are tracked")
	ok(lastPrint(stub):find("tracking 2 pieces from", 1, true), lastPrint(stub))
end)

test("gear plan page: the meter, the stops and a card per slot", function()
	local stub, ns, g = gear()
	onlyThese(stub, { [102] = { 13, 18, 4, 1, nil, nil, nil, true } })
	g.Best.Clear()
	SlashCmdList.PATHWISEGEAR("plan")
	eq(g.Config.Current(), "plan")
	local rows = page(g, "plan")
	local meter = row(rows, "meter", "level 20")
	ok(meter and meter[3] > 0 and meter[3] < 1, "part of the way")
	local hood
	local halves = 0
	for _, r in ipairs(rows) do
		if r[1] == "item" and r[3].half then
			halves = halves + 1
			if r[3].title == "Glyphed Hood" then hood = r end
		end
	end
	eq(halves, #g.Best.ORDER, "a card per slot")
	ok(hood and hood[3].mark == false, "the diamond is there, unlit")
	hood[3].onMark()
	ok(g.Hunts.IsTracked(102), "the diamond tracks it")
	hood[3].onClick("LeftButton")
	eq(g.Config.Current(), "hunts", "a click opens the slot's own list")
	eq(g.Hunts.slot, 1)
	-- Two cards share a row: the same height, side by side.
	g.Config.Show("plan")
	local cards = {}
	for _, f in ipairs(stub.frames) do
		local c = rawget(f, "pwCard")
		if c and c.half and f.shown and f.points[1] then cards[#cards + 1] = f end
	end
	ok(#cards >= 2)
	local a, b = cards[1].points[1], cards[2].points[1]
	eq(a[5], b[5], "on one line")
	ok(b[4] > a[4], "the second to the right")
end)

test("gear: an item the game never sends stops counting as loading", function()
	local stub, ns, g = gear()
	onlyThese(stub, { [990100] = { 13, 18, 4, 1, nil, nil, nil, true } })
	g.Best.Clear()
	eq(select(2, g.Best.List()), 1)
	stub.now = stub.now + 120
	g.Best.Clear()
	eq(select(2, g.Best.List()), 0)
end)

test("gear hunts: one slot's best, ranked, with two-handers in the main hand", function()
	local stub, ns, g = gear()
	withGear(stub)
	Pathwise.Suite.Data.gear[105] = { 15, 22, 2, 10, nil, nil, nil, true }
	local B = g.Best
	B.Clear()
	local head = B.Ranked(1)
	eq(#head, 2, "Glyphed Hood and Silk Cowl: plate left out, Hood of Ages needs 30")
	eq(head[1].id, 102)
	eq(head[1].rank, 1)
	eq(head[2].id, 108)
	ok(head[1].pct > head[2].pct, "the best gains most on the worn hood")
	local main = B.Ranked(16)
	local two
	for _, e in ipairs(main) do if e.id == 105 then two = e end end
	ok(two and two.slotName == "Two-hand", "the staff, in the main hand's list")
	-- Looking ahead.
	g.Set("gear.bisAhead", 10)
	B.Clear()
	eq(B.Ranked(1)[1].id, 107, "at 30 the Hood of Ages first")
end)

test("gear hunts: right-click a slot, track the best, and hear when you have it", function()
	local stub, ns, g = gear(function(s)
		CharacterHeadSlot = CreateFrame("Button", "CharacterHeadSlot")
		CharacterHeadSlot:SetScript("OnClick", function() end)
		s.bags[0] = { { itemID = 101 } }
	end)
	withGear(stub)
	g.Best.Clear()
	local H = g.Hunts
	CharacterHeadSlot.scripts.OnClick(CharacterHeadSlot, "LeftButton")
	ok(not (_G.PathwiseGearConfig and _G.PathwiseGearConfig.shown), "a left-click is the game's")
	CharacterHeadSlot.scripts.OnClick(CharacterHeadSlot, "RightButton")
	ok(_G.PathwiseGearConfig and _G.PathwiseGearConfig.shown, "a right-click opens Gear's window")
	eq(g.Config.Current(), "hunts")
	eq(H.slot, 1)
	local drawn
	for _, f in ipairs(stub.frames) do if rawget(f, "text") == "Glyphed Hood" then drawn = f end end
	ok(drawn and drawn.shown, "its card is drawn in the window")
	local rows, texts = page(g, "hunts")
	ok(contains(texts, "Best for your head"), table.concat(texts, " | "))
	local first = card(rows, "Glyphed Hood")
	ok(first and card(rows, "Silk Cowl"), "a card each")
	eq(first[2], "item:102", "the item, for its icon and tooltip")
	ok(first[3].sub:find("^#1  ·  level 13  ·  World drop"), first[3].sub)
	ok(card(rows, "Silk Cowl")[3].sub:find("^#2"))
	ok(first[3].corner:find("^%+%d+%%$"), first[3].corner)
	eq(first[3].mark, false, "an unlit diamond")
	first[3].onClick("LeftButton")
	ok(H.IsTracked(102), "tracked")
	ok(lastPrint(stub):find("tracking Glyphed Hood"), lastPrint(stub))
	rows, texts = page(g, "hunts")
	ok(card(rows, "Glyphed Hood", "SHOW THE WAY"), "in Tracking")
	local ranked = card(rows, "Glyphed Hood", "TRACKING")
	ok(ranked and ranked[3].chosen and ranked[3].mark == true, "chosen, its diamond lit")
	-- Picked up: done, on screen and in chat, and no other alert for it.
	local notices = #stub.notices
	stub.bags[0][2] = { itemID = 102 }
	stub.items[102] = 1
	stub.fire("BAG_UPDATE_DELAYED")
	eq(stub.notices[notices + 1], "Hunt done: Glyphed Hood (Head)")
	eq(#stub.notices, notices + 1, "not best in slot too")
	ok(lastPrint(stub):find("hunt done"), lastPrint(stub))
	ok(not H.IsTracked(102))
	eq(#H.Done(), 1)
	rows, texts = page(g, "hunts")
	ok(contains(texts, "Done (1)"))
	-- Already yours: nothing to track.
	eq(H.Track(g.Best.Ranked(1)[1]), false)
	-- Switched off: the right-click is the game's alone.
	g.Set("gear.slotClick", false)
	g.Config.Show("gear")
	CharacterHeadSlot.scripts.OnClick(CharacterHeadSlot, "RightButton")
	eq(g.Config.Current(), "gear")
	CharacterHeadSlot = nil
end)

test("gear hunts: hide one that is not for you, and show it again", function()
	local stub, ns, g = gear()
	withGear(stub)
	local B, H = g.Best, g.Hunts
	B.Clear()
	H.Track(B.Ranked(1)[1])
	card(page(g, "hunts"), "Glyphed Hood", "SHOW THE WAY")[3].onClick("RightButton")
	ok(not H.IsTracked(102), "hidden: no longer tracked")
	eq(B.Ranked(1)[1].id, 108, "out of the slot's list")
	for _, e in ipairs(B.List()) do if e.slot == 1 then eq(e.id, 108, "and out of Best in Slot") end end
	local rows = page(g, "hunts")
	card(rows, "Glyphed Hood", "SHOW AGAIN")[3].onClick("LeftButton")
	eq(B.Ranked(1)[1].id, 102, "back")
end)

test("gear: an item better than what is worn is an upgrade, by how much and where", function()
	local stub, ns, g = gear()
	local G = g.Gear
	local up, pct, slot, by = G.IsUpgrade("item:102")
	eq(by, "pathwise")
	ok(up, "Glyphed Hood beats the worn hood")
	ok(pct > 100, ("+%.1f%%"):format(pct))
	eq(slot, "Head")
	eq((G.IsUpgrade("item:101")), false, "the hood worn is not an upgrade over itself")
	eq((G.IsUpgrade("item:108")), true, "Silk Cowl too")
	ok(select(2, G.IsUpgrade("item:102")) > select(2, G.IsUpgrade("item:108")), "the bigger gain is bigger")
end)

test("gear: what a class can wear and when", function()
	local stub, ns, g = gear()
	local G = g.Gear
	local usable, reason = G.Usable("item:103")
	eq(usable, false, "plate on a mage")
	eq(reason, "armor")
	eq((G.Usable("item:104")), true, "a dagger is fine")
	eq((G.IsUpgrade("item:103")), false)
	local _, why, level = G.Usable("item:107")
	eq(why, "level")
	eq(level, 30)
	eq((G.IsUpgrade("item:107")), false, "not wearable yet: not an upgrade")
end)

test("gear: an empty slot is filled; a two-hander is weighed against both hands", function()
	local stub, ns, g = gear(function(s) s.equipped[16] = 104 end)
	local G = g.Gear
	local up, pct, slot = G.IsUpgrade("item:106")
	eq(up, false, "mail gloves: a mage can't")
	local r = G.Compare("item:105")
	near(r.old, G.Score("item:104"), 1e-9, "the staff against the dagger (no off hand)")
	stub.equipped[17] = 104
	G.Clear()
	r = G.Compare("item:105")
	near(r.old, 2 * G.Score("item:104"), 1e-9, "and against both hands when both are full")
end)

test("gear: custom weights are read, imported and used", function()
	local stub, ns, g = gear()
	local G = g.Gear
	local p = G.ParseScale("Intellect=1.5, Stamina=0.5, Haste=4")
	ok(p, "a plain list")
	near(p.weights.int, 1.5, 1e-9)
	near(p.weights.haste, 4, 1e-9)
	eq(p.name, "Custom weights")
	eq(G.ParseScale('"Tank": Stamina=1, Defense=2').name, "Tank")
	local s, err = G.ParseScale('( Pawn: v1: "Frost levelling": Class=Mage, Spec=3, Intellect=1.25, SpellDamage=1, CritRating=10, HasteRating=3, FireResistance=1 )')
	ok(s, err)
	eq(s.name, "Frost levelling")
	eq(s.class, "MAGE")
	near(s.weights.int, 1.25, 1e-9)
	near(s.weights.sp, 1, 1e-9)
	near(s.weights.crit, 10, 1e-9)
	near(s.weights.haste, 3, 1e-9, "Haste, a Forever stat, is read")
	eq(s.ignored[1], "FireResistance", "a stat Pathwise does not score is left out and named")
	local _, bad = G.ParseScale("hello")
	ok(bad:find("No stats Pathwise knows"), bad)
	ok(G.ImportScale('( Pawn: v1: "Int only": Class=Mage, Intellect=2 )'))
	local w, name, from = G.Weights()
	eq(from, "imported")
	eq(name, "Int only")
	near(G.Score("item:102"), 12, 1e-9, "6 Intellect x 2")
	G.UseScale(nil)
	eq(select(3, G.Weights()), "pathwise", "back to Pathwise's weights")
end)

test("gear: scores on its own, even with another gear addon loaded", function()
	local called = false
	local stub, ns, g = gear(function()
		function PawnGetItemData() called = true end
		function PawnIsItemAnUpgrade() called = true end
	end)
	local G = g.Gear
	local up, pct, slot, by = G.IsUpgrade("item:102")
	ok(up)
	eq(by, "pathwise")
	ok(not called, "no other addon is asked")
	ok(not G.Source and not G.PawnUpgrade, "no bridge left")
	PawnGetItemData, PawnIsItemAnUpgrade = nil, nil
end)

test("gear: the tooltip line", function()
	local stub, ns, g = gear()
	local lines = stub.showTooltip("item:102")
	eq(#lines, 2)
	ok(lines[1][1]:find("Pathwise Gear · Frost"), lines[1][1])
	ok(lines[1][2]:find("big upgrade · Head"), lines[1][2])
	eq(lines[2][2], "Intellect +4, Stamina +2", "the stats that make it so, the one worth most first")
	lines = stub.showTooltip("item:103")
	eq(lines[1][2], "You can't wear this armour")
	g.Set("gear.tooltip", false)
	eq(#stub.showTooltip("item:102"), 0, "switched off")
end)

-- Two more hoods, beside the Glyphed Hood (6 Intellect, 2 Stamina): the same,
-- and a little better.
local function hoods(stub)
	stub.itemInfo[109], stub.itemStats[109] = { "Twin Hood", 2, 18, 40, 4, 1, "INVTYPE_HEAD", 13 }, { [INT] = 6, [STA] = 2 }
	stub.itemInfo[111], stub.itemStats[111] = { "Sturdy Hood", 2, 18, 40, 4, 1, "INVTYPE_HEAD", 13 }, { [INT] = 6, [STA] = 3 }
end

test("gear: verdicts in steps: big, up, about the same, worse, later, can't", function()
	local stub, ns, g = gear(hoods)
	local G = g.Gear
	eq(G.Verdict("item:102").grade, "big", "6 Intellect over 2: a big upgrade")
	stub.equipped[1] = 102
	G.Clear()
	local up = G.Verdict("item:111")
	eq(up.grade, "up", "one more Stamina")
	ok(up.pct > 1 and up.pct < G.BIG, tostring(up.pct))
	eq(up.changes[1].key, "sta")
	eq(G.Verdict("item:109").grade, "same", "the same stats")
	eq(G.Verdict("item:108").grade, "worse")
	eq(G.Verdict("item:107").grade, "later", "better, from level 30")
	eq(G.Verdict("item:107").minLevel, 30)
	eq(G.Verdict("item:103").grade, "cant")
	eq(G.Verdict("item:102").grade, "equipped")
	ok(not G.IsUpgrade("item:107"), "not an upgrade until you can wear it")
	-- On the tooltip.
	eq(stub.showTooltip("item:109")[1][2], "About the same (+0.0%)")
	ok(stub.showTooltip("item:107")[1][2]:find("^Upgrade at level 30 %(%+"), stub.showTooltip("item:107")[1][2])
	ok(stub.showTooltip("item:108")[1][2]:find("worse"))
	ok(stub.showTooltip("item:111")[1][2]:find("^%+%d+%.%d%% upgrade · Head$"), stub.showTooltip("item:111")[1][2])
	-- A smaller step counts as the same when the smallest upgrade is raised.
	g.Set("gear.minUpgrade", 0.1)
	eq(G.Verdict("item:111").grade, "same")
end)

test("gear: following the talents, the weights mix the trees by their points", function()
	local points = {}
	local stub, ns, g = gear(function()
		C_SpecializationInfo = { GetSpecializationInfo = function(i) return i, "Tree " .. i, "", 0, "", false, points[i] or 0 end }
	end)
	local G, W = g.Gear, g.Weights
	near(G.Weights().sta, W.For("MAGE", "frost").sta, 1e-9, "no talents yet: the levelling spec")
	points = { 0, 5, 15 }
	G.Clear()
	eq(select(2, G.Weights()), "Frost", "named after the tree with most points")
	local w = G.Weights()
	near(w.sta, 0.75 * W.For("MAGE", "frost").sta + 0.25 * W.For("MAGE", "fire").sta, 1e-9, "75% Frost, 25% Fire")
	near(w.mp5, 0.25 * W.For("MAGE", "fire").mp5, 1e-9, "a stat only Fire values counts for its share")
	local mix = G.Mix()
	eq(#mix, 2)
	eq(mix[1].spec.key, "frost")
	near(mix[2].share, 0.25, 1e-9)
	local _, rows = nil, g.Config.CATEGORIES[1].rows()
	local found = false
	for _, r in ipairs(rows) do if r[1] == "text" and tostring(r[2]):find("Your talents mix the weights: Frost 15 %(75%%%), Fire 5 %(25%%%)") then found = true end end
	ok(found, "the page says so")
	-- A spec chosen by hand is used alone.
	G.SetSpec("fire")
	near(G.Weights().sta, W.For("MAGE", "fire").sta, 1e-9, "chosen: Fire's alone")
	C_SpecializationInfo = nil
end)

test("gear: picking up an upgrade says so in chat, with the stats", function()
	local stub, ns, g = gear(function(s) s.bags[0] = { { itemID = 108 } } end)
	local before = #stub.printed
	stub.bags[0][2] = { itemID = 102 }
	stub.fire("BAG_UPDATE_DELAYED")
	ok(#stub.printed > before, "a chat line")
	ok(lastPrint(stub):find("item:102 is a big upgrade %(%+%d+%.%d%%%) for your head: Intellect %+4, Stamina %+2%."), lastPrint(stub))
	-- Not for what was there already, nor what you can't wear.
	before = #stub.printed
	stub.bags[0][3] = { itemID = 103 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(#stub.printed, before, "the plate helm: nothing")
	-- Taking off what you wear is not a new item.
	stub.equipped[1] = nil
	stub.bags[0][4] = { itemID = 101 }
	stub.fire("BAG_UPDATE_DELAYED")
	eq(#stub.printed, before, "the hood taken off: nothing")
	-- Switched off.
	g.Set("gear.alert", false)
	stub.bags[0][5] = { itemID = 111 }
	hoods(stub)
	stub.fire("BAG_UPDATE_DELAYED")
	eq(#stub.printed, before, "off: nothing")
end)

test("gear: a gold arrow on bag items that are upgrades", function()
	local stub, ns, g = gear(function(s)
		s.bags[0] = { { itemID = 102 }, { itemID = 103 } }
	end)
	local b1, b2 = stub.bagButton(1), stub.bagButton(2)
	ContainerFrameCombinedBags:UpdateItems()
	local function arrow(b)
		for _, f in ipairs(stub.frames) do
			if f.parent == b and rawget(f, "texture") and f.texture:find("glyph%-upgrade") then return f end
		end
	end
	ok(arrow(b1) and arrow(b1).shown, "the hood is an upgrade")
	ok(not arrow(b2) or not arrow(b2).shown, "the plate helm is not")
	g.Set("gear.bags", false)
	ContainerFrameCombinedBags:UpdateItems()
	eq(arrow(b1).shown, false, "switched off")
end)

test("gear: the best quest reward, in chat and on its tooltip", function()
	local stub, ns, g = gear()
	stub.choices = { 103, 108, 102 }
	stub.fire("QUEST_COMPLETE")
	ok(lastPrint(stub):find("take item:102"), lastPrint(stub))
	local lines = stub.showTooltip("item:102")
	eq(lines[1][2], "Best reward for you")
	stub.fire("QUEST_FINISHED")
	lines = stub.showTooltip("item:102")
	ok(lines[1][2]:find("upgrade"), "the panel closed: back to the comparison")
end)

test("gear page: Upgrades, with spec, stat priority, custom weights and bag upgrades", function()
	local stub, ns, g = gear(function(s) s.bags[0] = { { itemID = 102 } } end)
	ns.Fire("SHOW_SETTINGS")
	ok(contains(stub.texts(), "PATHWISE SUITE"), "a Pathwise suite section")
	ok(stub.clickLabelText("Pathwise Gear"), "listed there")
	ok(_G.PathwiseGearConfig and _G.PathwiseGearConfig.shown, "it opens Gear's own window")
	eq(g.Config.Current(), "gear", "on Upgrades")
	local rows, texts = page(g, "gear")
	ok(contains(texts, "Scoring with Pathwise's Frost weights"), table.concat(texts, " | "))
	ok(contains(texts, "Stat priority"))
	ok(contains(texts, "Intellect") and contains(texts, "Spell power"))
	ok(not contains(texts, "Not yet checked"), "no note from the beta left")
	ok(contains(texts, "The class guides agree: Hit, Spell power (Frost)"), "the spec's guide order")
	ok(card(rows, "Glyphed Hood"), "an upgrade in the bags, as a card with its icon")
	ok(card(rows, "Glyphed Hood")[2]:find("item:102"), "its link")
	ok(not contains(texts, "Pawn"), "the page never mentions another addon")
	-- Paste a scale and apply it.
	local input = row(rows, "input", "gear.import")
	ok(input, "the paste box")
	eq(input[4]("hello"), false, "nothing it knows: kept in the box")
	eq(input[4]('"Pasted": Intellect=1'), true)
	ok(lastPrint(stub):find('imported "Pasted"'), lastPrint(stub))
	eq(select(2, g.Gear.Weights()), "Pasted")
	rows = page(g, "gear")
	row(rows, "button", 'Stop using "Pasted"')[3]()
	eq(select(3, g.Gear.Weights()), "pathwise", "back to Pathwise's weights")
	-- Choose a spec by hand, then follow the talents again.
	local spec = row(page(g, "gear"), "dropdown", "Spec")
	eq(spec[3].get(), "auto")
	spec[3].set("fire")
	eq(g.Get("gear.spec").MAGE, "fire")
	eq(row(page(g, "gear"), "dropdown", "Spec")[3].get(), "fire")
	row(page(g, "gear"), "dropdown", "Spec")[3].set("auto")
	eq(g.Get("gear.spec").MAGE, nil)
end)

test("gear: settings kept in Pathwise's before are moved over once", function()
	local stub, ns, g = gear(function()
		PathwiseSettings = nil
	end)
	-- As 0.3.3 left them: in Pathwise's settings.
	PathwiseGearSettings, PathwiseGearCharSettings = nil, nil
	ns.Set("gear.tooltip", false)
	ns.Set("gear.spec", { MAGE = "fire" })
	ns.Set("gear.minimap", false)
	ok(g.MoveSettings(), "moved")
	eq(g.Get("gear.tooltip"), false)
	eq(g.Get("gear.spec").MAGE, "fire")
	eq(g.Get("minimap.shown"), false, "the minimap button stays hidden")
	g.Set("gear.tooltip", true)
	ok(not g.MoveSettings(), "only once")
	eq(g.Get("gear.tooltip"), true, "what you set since stays")
end)

---------------------------------------------------------------------------
-- Pathwise's settings panel
---------------------------------------------------------------------------

test("panels: a setting's label never runs under its value or buttons", function()
	local stub, ns = gear()
	ns.Fire("SHOW_SETTINGS")
	stub.clickLabelText("Pathwise Gear")
	local checked = 0
	for _, f in ipairs(stub.frames) do
		local label, buttons = rawget(f, "label"), rawget(f, "buttons")
		if label and type(buttons) == "table" and f.shown and type(rawget(f, "value")) == "table" then
			local used = 0
			for _, bt in ipairs(buttons) do if bt.shown then used = used + bt.w + 4 end end
			local value = f.value.text ~= "" and (#f.value.text * 6 + 8) or 0
			ok(label.w + used + value <= f.w + 1, ("%q fits: %d + %d + %d <= %d"):format(label.text, label.w, used, value, f.w))
			checked = checked + 1
		end
	end
	ok(checked >= 5, "checked the setting rows: " .. checked)
end)

