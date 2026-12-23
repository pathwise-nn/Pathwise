-- Tests for the professions recipe book (Professions/RecipeBook.lua, the
-- Recipe book panels): the data, the plan by faction and path, colours,
-- materials, recipe sources, ranks and trainers, and the pages.
local h = ...
local test, eq, ok, fresh = h.test, h.eq, h.ok, h.fresh

local function contains(list, text)
	for _, t in ipairs(list) do if tostring(t):find(text, 1, true) then return true end end
	return false
end

-- An Undead Mage (Horde) in Tirisfal with `skills` = { [line] = { rank, cap } }.
local function character(skills, setup)
	local stub, ns = fresh()
	stub.player.level = 20
	for line, s in pairs(skills or {}) do stub.skills[line] = s end
	if setup then setup(stub) end
	stub.moveTo(1420, 60, 52)
	stub.login()
	return stub, ns
end

test("recipe book data: twelve professions, each planned 1-300 for both factions", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	eq(#ns.Data.recipebook.books, 12)
	for _, prof in ipairs(ns.Professions.LIST) do
		local b = RB.Book(prof.key)
		ok(b, "a book for " .. prof.key)
		eq(b.line, prof.line, prof.key .. " skill line")
		for _, side in ipairs({ "A", "H" }) do
			local steps = RB.Steps(b, nil, side)
			eq(steps[1].from, 1, prof.key .. " " .. side .. " starts at 1")
			eq(steps[#steps].to, 300, prof.key .. " " .. side .. " ends at 300")
			for i = 2, #steps do eq(steps[i].from, steps[i - 1].to, prof.key .. " " .. side .. " no gap") end
			for _, s in ipairs(steps) do
				for _, e in ipairs(RB.Entries(s, side)) do
					eq(e.spell.line, prof.line, e.spell.name .. " is a " .. prof.key .. " recipe")
				end
			end
		end
		local caps = {}
		for _, r in ipairs(b.ranks) do caps[#caps + 1] = r.cap end
		eq(table.concat(caps, ","), "75,150,225,300", prof.key .. " ranks")
	end
end)

test("recipe book data: the addon's copy matches data/recipebook.lua (build.lua was rerun)", function()
	local _, ns = fresh()
	local R = dofile("data/recipebook.lua")
	local D = ns.Data.recipebook
	eq(D.build, R.build, "client build")
	for id, s in pairs(R.spells) do
		ok(D.spells[id], "spell " .. id .. " in Data.lua")
		eq(D.spells[id][1], s[1], "name of " .. id)
	end
	for id in pairs(D.spells) do ok(R.spells[id], "spell " .. id .. " in data/recipebook.lua") end
	eq(#D.books, #R.books)
end)

test("recipe book: the client's facts for a recipe and its colour by skill", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local s = RB.Spell(7183)
	eq(s.name, "Elixir of Minor Defense")
	eq(s.yellow, 55)
	eq(s.grey, 95)
	eq(RB.Color(s, 1), "orange")
	eq(RB.Color(s, 60), "yellow")
	eq(RB.Color(s, 80), "green", "halfway from yellow to grey: the estimate")
	eq(RB.Color(s, 95), "grey")
	local belt = RB.Spell(16647)
	eq(belt.learn, 240, "Imperial Plate Belt: learned at 240 in Forever (265 in Classic)")
	eq(RB.Color(belt, 230), "red", "not learnable yet")
	eq(RB.ColorText(belt), "learn 240, yellow " .. belt.yellow .. ", grey " .. belt.grey)
end)

test("recipe book: a step's materials in all", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local steps = RB.Steps(RB.Book("alchemy"), nil, "H")
	local s = steps[RB.At(steps, 30)]
	eq(s.from, 10)
	eq(s.to, 55)
	local mats = RB.Materials(RB.Entries(s, "H"))
	eq(#mats, 3)
	local by = {}
	for _, m in ipairs(mats) do by[m.name] = m.count end
	eq(by["Silverleaf"], 45)
	eq(by["Peacebloom"], 45)
	eq(by["Empty Vial"], 45)
	eq(RB.EntryText(RB.Entries(s, "H")[1]), "45x Elixir of Minor Defense")
end)

test("recipe book: another way through some ranges replaces the main steps there", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local b = RB.Book("enchanting")
	eq(table.concat(RB.Paths(b), ","), "Strange Dust")
	local main = RB.Steps(b, nil, "H")
	local dust = RB.Steps(b, "Strange Dust", "H")
	local function at(steps, skill) return RB.Entries(steps[RB.At(steps, skill)], "H")[1].spell.id end
	eq(at(main, 80), 7426, "main: Minor Absorption")
	eq(at(dust, 80), 7457, "Strange Dust: Minor Stamina bracers")
	eq(at(main, 160), at(dust, 160), "the same again from 150")
	eq(dust[1].from, 1)
	eq(dust[#dust].to, 300)
end)

test("recipe book: steps for one faction (Skinning) and a pick of dishes by faction (Cooking)", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local skin = RB.Book("skinning")
	local h1 = RB.Steps(skin, nil, "H")[1]
	local a1 = RB.Steps(skin, nil, "A")[1]
	eq(ns.Data.npcs[h1.mobs[1]][1], "Mottled Boar")
	eq(ns.Data.npcs[a1.mobs[1]][1], "Young Wolf")
	local cook = RB.Steps(RB.Book("cooking"), nil, "H")[1]
	local horde, alliance = {}, {}
	for _, e in ipairs(RB.Entries(cook, "H")) do horde[e.spell.id] = true end
	for _, e in ipairs(RB.Entries(cook, "A")) do alliance[e.spell.id] = true end
	ok(horde[15935] and not alliance[15935], "Crispy Bat Wing: Horde")
	ok(alliance[6412] and not horde[6412], "Kaldorei Spider Kabob: Alliance")
	ok(horde[7751] and alliance[7751], "Brilliant Smallfish: both")
end)

test("recipe book: where a recipe comes from, this faction's vendors", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local spell = RB.Spell(7259) -- Nature Protection Potion
	local src = RB.Sources(spell, "H")[1]
	eq(src.name, "Recipe: Nature Protection Potion")
	local names = {}
	for _, v in ipairs(src.vendors) do names[v.name] = true end
	ok(names["Bronk"] and names["Glyx Brewright"], "Horde and neutral vendors")
	ok(not names["Logannas"], "not the Alliance one")
	ok(RB.SourceText(src):find("^sold by "), RB.SourceText(src))
	local plans = RB.Sources(RB.Spell(16647), "H")[1]
	ok(#plans.quests > 0, "Imperial Plate Belt: a quest reward")
	ok(RB.SourceText(plans):find("reward of"), RB.SourceText(plans))
end)

test("recipe book: the next rank, its trainers for your faction, books and quests", function()
	local _, ns = fresh()
	local RB = ns.RecipeBook
	local r = RB.NextRank(RB.Book("alchemy"), 150)
	eq(r.rank, "Expert")
	eq(RB.RankText(r), "Expert (to 225): level 20, skill 125, 50s")
	local people = RB.People(r, "H")
	eq(#people, 1)
	eq(people[1].name, "Doctor Herbert Halsey")
	ok(people[1].id, "found in the data")
	eq(RB.People(r, "A")[1].name, "Ainethil")
	local fa = RB.Book("first-aid")
	eq(RB.ItemName(RB.NextRank(fa, 150).book), "Expert First Aid - Under Wraps")
	local triage = RB.NextRank(fa, 225)
	eq(triage.quest, "Triage")
	ok(triage.questIds and #triage.questIds == 2, "a Triage quest per faction")
	eq(RB.MoneyText(12345), "1g 23s 45c")
end)

test("professions: a skill past a rank leaves that rank's steps behind, though their materials are used", function()
	local _, ns = character({ [333] = { 150, 150 }, [197] = { 95, 150 }, [185] = { 8, 75 } })
	local P = ns.Professions
	ns.Engine.Refresh()
	eq(P.Stage(P.BY_KEY.enchanting).rankMax, 150, "Enchanting 150/150: not Apprentice any more")
	eq(P.Stage(P.BY_KEY.tailoring).rankMax, 150, "Tailoring 95/150: the Journeyman stage")
	eq(P.Stage(P.BY_KEY.cooking).rankMax, 75, "Cooking 8/75: still Apprentice")
end)


-- The recipe book window's parts (UI/RecipeBook.lua).
local function bookFrames(ns) return ns.RecipeBookWindow.frames end

-- The shown button (a card, a chapter) whose name reads `name`.
local function named(stub, name)
	for _, f in ipairs(stub.frames) do
		local n = rawget(f, "name")
		if f.kind == "Button" and f.shown and type(n) == "table" and n.text == name and f.parent and f.parent.shown then return f end
	end
end

local function click(stub, name)
	local b = named(stub, name)
	if not b then return false end
	b.scripts.OnClick(b)
	return true
end

local function tabFor(ns, key)
	for _, b in ipairs(bookFrames(ns).tabs) do if b.prof.key == key then return b end end
end

test("recipe book: opens from the profession page on your rank's chapter, your step outlined", function()
	local stub, ns = character({ [171] = { 60, 150 } })
	ns.Professions.Scan = function() end
	ns.Panels.Open("professions")
	ok(stub.clickLabelText("Alchemy"), "the profession in the list")
	ok(stub.clickLabelText("Recipe book"), "the page offers the recipe book")
	ok(_G.PathwiseRecipeBook and _G.PathwiseRecipeBook.shown, "the book opens in a window of its own")
	ok(_G.PathwisePanel.shown, "the profession page stays open beside the guide")
	local W = bookFrames(ns)
	eq(#W.tabs, 12, "a tab for every profession")
	ok(tabFor(ns, "alchemy").under.shown, "the Alchemy tab is the open one")
	ok(not tabFor(ns, "mining").under.shown)
	eq(tabFor(ns, "alchemy").icon.tex.texture, "Interface\\Icons\\Trade_Alchemy", "the game's own icon")
	local texts = stub.texts()
	ok(contains(texts, "RECIPE BOOK"), table.concat(texts, " | "))
	ok(contains(texts, "60 / 150"), "your skill")
	ok(contains(texts, "1-75  ·  you"), "the chapter you are in")
	ok(contains(texts, "Page 1 / 4"), "a page per rank")
	ok(contains(texts, "10-55  ·  45x  ·  done"), "a step behind you, marked done")
	local mana = named(stub, "Minor Mana Potion")
	ok(mana and mana.now, "your step (55-65) is the outlined card")
	ok(mana.here.shown, "YOU ARE HERE on it")
	ok(not named(stub, "Elixir of Minor Defense").now, "only one card is yours")
end)

test("recipe book: a card opens its step, the arrows turn steps and chapters", function()
	local stub, ns = character({ [171] = { 60, 150 } })
	ns.Panels.OpenRecipeBook("alchemy")
	ok(click(stub, "Minor Mana Potion"), "the card")
	local texts = stub.texts()
	ok(contains(texts, "55-65"), table.concat(texts, " | "))
	ok(contains(texts, "MAKE"), "what to do")
	ok(contains(texts, "10x Minor Mana Potion"), "the craft and how many")
	ok(contains(texts, "now orange"), "its colour at your skill")
	ok(contains(texts, "You are here"))
	ok(contains(texts, "In all:"), "the materials")
	ok(contains(texts, "Step 3 / "), "which step of the plan")
	ok(stub.clickLabel(">"), "the next arrow")
	ok(contains(stub.texts(), "27x Elixir of Minor Fortitude"), "the next step")
	ok(stub.clickLabelText("< Apprentice"), "back to the chapter: 65-90 starts in Apprentice")
	ok(named(stub, "Minor Mana Potion"), "its cards again")
end)

test("recipe book: the chapter for a rank you have not trained says what it takes and where", function()
	local stub, ns = character({ [171] = { 60, 150 } })
	ns.Panels.OpenRecipeBook("alchemy")
	ok(click(stub, "Expert"), "the Expert chapter")
	local texts = stub.texts()
	ok(contains(texts, "Train Expert (to 225): level 20, skill 125, 50s"), table.concat(texts, " | "))
	ok(contains(texts, "Doctor Herbert Halsey"), "the Horde trainer")
	ok(not contains(texts, "Ainethil"), "not the Alliance one")
	local W = bookFrames(ns)
	W.train.scripts.OnClick(W.train)
	local t = ns.Nav.Target()
	ok(t and t.title == "Doctor Herbert Halsey", "the arrow leads to him")
	ok(click(stub, "Journeyman"), "a rank already trained")
	ok(not W.train.shown, "no strip")
	ok(click(stub, "Artisan"), "the last chapter")
	texts = stub.texts()
	ok(contains(texts, "OTHER RECIPES"), "the late recipes")
	ok(contains(texts, "not tested there from 225"), "says what the guide could not test")
end)

test("recipe book: a profession you don't have, its trainer, gathering steps and another way", function()
	local stub, ns = character()
	ns.Panels.Open("professions")
	ok(stub.clickLabelText("Recipe books"), "from the professions list")
	ok(_G.PathwiseRecipeBook.shown)
	local mining = tabFor(ns, "mining")
	mining.scripts.OnClick(mining)
	ok(mining.under.shown, "Mining is open")
	ok(tabFor(ns, "alchemy").icon.tex.desaturated, "a profession you don't have is greyed")
	local texts = stub.texts()
	ok(contains(texts, "You don't have Mining. Learn it from a trainer."), table.concat(texts, " | "))
	ok(contains(texts, "Not learned"))
	ok(click(stub, "Copper Ore"), "the first step's card")
	texts = stub.texts()
	ok(contains(texts, "GATHER"), table.concat(texts, " | "))
	ok(contains(texts, "Where: Durotar"), "this faction's zones")
	ok(stub.clickLabel("Smelting"), "Smelting as another way")
	ok(click(stub, "Smelt Copper"), "its card")
	ok(contains(stub.texts(), "140x Smelt Copper"), "smelt bought ore instead")
end)

test("recipe book window: moved where you drag it and kept there; Escape closes it", function()
	local stub, ns = character({ [171] = { 60, 150 } })
	ns.Panels.OpenRecipeBook("alchemy")
	local f = _G.PathwiseRecipeBook
	ok(f.shown, "open")
	local _, rel = f:GetPoint(1)
	ok(rel ~= _G.PathwiseGuide, "not anchored to the guide window")
	f.scripts.OnDragStart(f)
	f.scripts.OnDragStop(f)
	ok(type(ns.Get("recipebook.point")) == "table", "where it was left is kept")
	local esc
	for _, n in ipairs(UISpecialFrames) do if n == "PathwiseRecipeBook" then esc = true end end
	ok(esc, "Escape closes it")
	ns.Panels.CloseRecipeBook()
	ok(not f.shown, "closes")
	ok(not ns.Panels.RecipeBookShown())
	ns.Panels.OpenRecipeBook(nil)
	ok(tabFor(ns, "alchemy").under.shown, "nil opens the profession last open")
end)

test("recipe book window: resized from every edge and corner, within bounds, and kept", function()
	local stub, ns = character({ [171] = { 60, 150 } })
	ns.Panels.OpenRecipeBook("alchemy")
	local Book, f = ns.RecipeBookWindow, _G.PathwiseRecipeBook
	local H = bookFrames(ns).handles
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
		ok(H[side], "a handle on " .. side)
	end
	ok(f.resizable, "resizable")
	eq(f.resizeBounds[1], Book.MIN_W)
	eq(f.w, Book.W)
	eq(f.h, Book.H)

	local function dragSide(side, dx, dy)
		f.left, f.top = 200, 700
		stub.cursor = { 500, 500 }
		H[side].scripts.OnMouseDown(H[side], "LeftButton")
		stub.cursor = { 500 + dx, 500 + dy }
		stub.advance(1 / 60)
		H[side].scripts.OnMouseUp(H[side], "LeftButton")
		local p = f.points[1]
		return f.w, f.h, p[4], p[5]
	end

	local w, h, x, y = dragSide("LEFT", -60, 0)
	eq(w, 680, "the left edge out: wider")
	eq(h, 560, "and no taller")
	eq(x, 140, "the left edge moved")
	eq(y, 700, "the top stayed")
	eq(ns.Get("recipebook.size")[1], 680, "the size is kept")

	f:SetSize(620, 560)
	w, h, x, y = dragSide("TOP", 0, 100)
	eq(h, 660, "the top edge up: taller")
	eq(y, 800, "the top moved up")
	eq(w, 620)

	f:SetSize(620, 560)
	w, h, x, y = dragSide("TOPLEFT", 50, -50)
	eq(w, 570, "the top-left corner in: narrower")
	eq(h, 510, "and shorter")
	eq(x, 250)
	eq(y, 650, "the bottom stayed where it was")

	f:SetSize(620, 560)
	w, h = dragSide("BOTTOMRIGHT", -1000, 1000)
	eq(w, Book.MIN_W, "no narrower than the minimum")
	eq(h, Book.MIN_H, "no shorter than the minimum")
	w, h = dragSide("BOTTOMRIGHT", 2000, -2000)
	eq(w, Book.MAX_W, "no wider than the maximum")
	eq(h, Book.MAX_H)

	local grip = H.BOTTOMRIGHT
	grip.scripts.OnMouseUp(grip, "RightButton")
	eq(ns.Get("recipebook.size"), nil, "right-click on the grip forgets the size")
	eq(f.w, Book.W, "and goes back to the size it opens at")
end)

test("recipe book window: the size comes back at login; tabs stay one row and cards fill the width", function()
	local stub, ns = character({ [171] = { 60, 150 } }, function()
		PathwiseSettings = { schema = 1, recipebook = { size = { 700, 600 } } }
	end)
	ns.Panels.OpenRecipeBook("alchemy")
	local f = _G.PathwiseRecipeBook
	eq(f.w, 700, "the width kept")
	eq(f.h, 600, "the height kept")

	local W = bookFrames(ns)
	local function rowEnd()
		local last = W.tabs[#W.tabs]
		local p = last.points[1]
		return p[4] + last.w, p[5]
	end
	local function check(width)
		f:SetSize(width, 600)
		f.scripts.OnSizeChanged(f)
		local right, y = rowEnd()
		ok(right <= width - 16, ("at %d wide the tabs end at %d"):format(width, right))
		eq(y, W.tabs[1].points[1][5], "one row")
	end
	check(ns.RecipeBookWindow.MIN_W)
	ok(W.tabSize < 34, "smaller tabs at the minimum width")
	check(620)
	check(ns.RecipeBookWindow.MAX_W)
	eq(W.tabSize, 34, "full size when there is room")

	-- Two cards side by side at 620, three at 900, one at the minimum.
	local function columns(width)
		f:SetSize(width, 600)
		f.scripts.OnSizeChanged(f)
		ns.RecipeBookWindow.Draw()
		local ys = {}
		for _, name in ipairs({ "Minor Arcane Elixir", "Elixir of Minor Defense", "Minor Mana Potion" }) do
			ys[#ys + 1] = named(stub, name).points[1][5]
		end
		local n = 1
		for i = 2, 3 do if ys[i] == ys[1] then n = n + 1 end end
		return n
	end
	eq(columns(620), 2)
	eq(columns(900), 3)
	eq(columns(ns.RecipeBookWindow.MIN_W), 1)
end)

---------------------------------------------------------------------------
-- The workshop (Professions/Workshop.lua, UI/Workshop.lua)
---------------------------------------------------------------------------

local TAILORING = 197
local function tailor(rank, cap, opts)
	return character({ [TAILORING] = { rank, cap } }, opts)
end
local function knows(ns, line, ids)
	local known = {}
	for _, r in ipairs(ns.Workshop.List(line)) do known[r.id] = { learned = false } end
	for _, id in ipairs(ids) do known[id] = { learned = true } end
	local c = ns.CharState()
	c.professions = { recipes = { [line] = known } }
	ns.Fire("PROFESSIONS_CHANGED")
end

test("workshop: every craft's recipes, with materials, colours and what they make", function()
	local _, ns = fresh()
	local WS = ns.Workshop
	for _, prof in ipairs(ns.Professions.LIST) do
		if prof.kind == "craft" then ok(#WS.List(prof.line) >= 15, prof.key .. " has its recipes") end
	end
	ok(#WS.List(TAILORING) > 300, "tailoring: all of them, not the guide's only")
	local bolt = WS.Recipe(2963)
	eq(bolt.name, "Bolt of Linen Cloth")
	eq(bolt.reagents[1][1], 2589)
	eq(bolt.made, 2996)
	for id, r in pairs({ [2963] = WS.Recipe(2963), [3275] = WS.Recipe(3275) }) do
		ok(r.yellow and r.grey and r.yellow <= r.grey, "colours of " .. id)
	end
	eq(#WS.List(TAILORING, { search = "  silk CLOTH " }) > 0, true, "the search looks at materials too")
	eq(#WS.List(TAILORING, { search = "no such thing" }), 0)
end)

test("workshop: known, missing, and which of your characters knows a recipe", function()
	local stub, ns = tailor(48, 75)
	local WS = ns.Workshop
	eq(WS.Known(2963), nil, "nothing read yet")
	knows(ns, TAILORING, { 2963, 3914 })
	eq(WS.Known(2963), true)
	eq(WS.Known(2387), false)
	eq(#WS.List(TAILORING, { filter = "known" }), 2)
	ns.Set("knowers.Berrin-Realm", { class = "MAGE", [TAILORING] = "2387,2963" })
	eq(table.concat(WS.Who(2387), ","), "Berrin")
	eq(#WS.Who(296), 0, "not part of another number")
end)

test("workshop: the plan covers every point, uses the bags first and shops for the rest", function()
	local stub, ns = tailor(1, 75)
	local WS = ns.Workshop
	local prof = ns.Professions.BY_KEY.tailoring
	local p = WS.Plan(prof, { from = 1, to = 75 })
	local at = 1
	for _, run in ipairs(p.runs) do
		eq(run.from, at, "no hole in the plan")
		ok(not run.gap, "a craft for " .. run.from)
		ok(run.crafts >= run.to - run.from, "at least one craft a point")
		ok(run.recipe.grey > run.to - 1, run.recipe.name .. " still gives skill at the end")
		ok(WS.LearnAt(run.recipe) <= run.from, run.recipe.name .. " can be learned by then")
		at = run.to
	end
	eq(at, 75)
	local function row(plan, item) for _, r in ipairs(plan.shopping) do if r.item == item then return r end end end
	local linen = row(p, 2589)
	ok(linen and linen.missing > 0 and linen.have == 0, "linen to get")
	eq(row(p, 2996), nil, "bolts are made, not bought")
	eq(row(p, 2320).from, "vendor", "thread is a vendor's")
	ok(p.total > 0 and p.guessed, "linen's price is a guess until the Auction House was seen")
	-- With all of it in the bags there is nothing to buy.
	stub.items[2589], stub.items[2320] = 5000, 500
	local q = WS.Plan(prof, { from = 1, to = 75 })
	local r = row(q, 2589)
	ok(r and r.missing == 0 and r.have == r.need, "linen is ready")
end)

test("workshop: only what you know, a gap said so, and nothing with a cooldown", function()
	local stub, ns = tailor(48, 300)
	knows(ns, TAILORING, { 2963, 18560 })
	local p = ns.Workshop.Plan(ns.Professions.BY_KEY.tailoring, { from = 48, to = 300, learn = false })
	eq(p.runs[1].recipe.id, 2963)
	eq(p.runs[1].to, 50, "linen bolts are grey at 50")
	eq(p.runs[2].gap, true)
	eq(p.runs[2].to, 300, "Mooncloth waits days: never planned")
	eq(p.scanned, true)
end)

test("workshop: every craft from 1 to 300, for both factions", function()
	for _, side in ipairs({ "Alliance", "Horde" }) do
		local _, ns = character({}, function(s) s.player.faction = side end)
		for _, prof in ipairs(ns.Professions.LIST) do
			if prof.kind == "craft" then
				local p = ns.Workshop.Plan(prof, { from = 1, to = 300, learn = true })
				for _, run in ipairs(p.runs) do
					ok(not run.gap, ("%s %s: no craft for %d-%d"):format(side, prof.key, run.from, run.to))
					ok(not ns.Workshop.Waits(run.recipe.id) and not ns.Workshop.Specialist(run.recipe.id), run.recipe.name)
				end
			end
		end
	end
end)

test("workshop: Auction House prices are remembered and used; a cheaper vendor wins", function()
	local stub, ns = tailor(48, 75)
	local WS = ns.Workshop
	local price, from = WS.Price(2589)
	eq(from, "guess")
	_G.C_AuctionHouse = {
		GetBrowseResults = function() return { { itemKey = { itemID = 2589 }, minPrice = 321 }, { itemKey = { itemID = 2320 }, minPrice = 900 }, { itemKey = { itemID = 1 }, minPrice = 5 } } end,
		GetCommoditySearchResultInfo = function(item) return { unitPrice = 77 } end,
	}
	stub.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
	price, from = WS.Price(2589)
	eq(price, 321) eq(from, "auction")
	price, from = WS.Price(2320)
	eq(price, 10) eq(from, "vendor", "thread at a vendor is cheaper")
	stub.fire("COMMODITY_SEARCH_RESULTS_UPDATED", 2592)
	eq((WS.Price(2592)), 77)
	_G.C_AuctionHouse = nil
end)

test("workshop: a trainer's window tells what it teaches and asks", function()
	local stub, ns = tailor(48, 75)
	local WS = ns.Workshop
	local r = WS.Recipe(3755) -- Linen Bag: a trainer's recipe the guide does not use
	local list = { { r.name, 60, 200 }, { "Something else", 5, 10 } }
	eq(WS.Taught(r, "A"), nil, "not known to be taught yet")
	eq(WS.SawTrainer(TAILORING), false)
	GetNumTrainerServices = function() return #list end
	GetTrainerServiceInfo = function(i) return list[i][1] end
	GetTrainerServiceSkillReq = function(i) return "Tailoring", list[i][2], true end
	GetTrainerServiceCost = function(i) return list[i][3], true end
	stub.fire("TRAINER_SHOW")
	eq(WS.SawTrainer(TAILORING), true)
	eq((WS.LearnAt(r)), 60)
	eq(WS.Taught(r, "A"), "trainer")
	eq(select(2, WS.Taught(r, "A")), 200)
	-- Classic's trainer recipes are taken as known; a newer one nobody has
	-- found is said to be unconfirmed, until a trainer shows it.
	local banner = WS.Recipe(1229504)
	eq(WS.Confirmed(r), true)
	eq(WS.Confirmed(banner), false, "Faction Banner: in the client, taught nowhere we know")
	list[1] = { banner.name, 1, 10 }
	stub.fire("TRAINER_SHOW")
	eq(WS.Confirmed(banner), true)
	GetNumTrainerServices, GetTrainerServiceInfo, GetTrainerServiceSkillReq, GetTrainerServiceCost = nil, nil, nil, nil
end)

-- Presses one of the footer's choices.
local function press(ns, text)
	for _, b in ipairs(bookFrames(ns).picks) do
		if b.shown and b.pwText.text == text then b.scripts.OnClick(b) return true end
	end
	return false
end

test("workshop pages: the plan, the recipes and a recipe's own page; gathering keeps the guide", function()
	local stub, ns = tailor(48, 75)
	knows(ns, TAILORING, { 2963, 3914, 8776 })
	stub.items[2589] = 20
	ns.Panels.OpenRecipeBook("tailoring", "plan")
	local Book = ns.RecipeBookWindow
	local texts = stub.texts()
	ok(contains(texts, "MAKE, IN THIS ORDER"), table.concat(texts, " | "))
	ok(contains(texts, "SHOPPING LIST"))
	ok(contains(texts, "Bolt of Linen Cloth"))
	eq(Book.PlanNow().to, 75)
	Book.Turn(1)
	eq(Book.PlanNow().to, 150, "the next goal")
	ok(press(ns, "What I know"), "only known recipes")
	eq(ns.Get("workshop.learn"), false)
	Book.View("all")
	texts = stub.texts()
	ok(contains(texts, "Search recipes and materials"))
	ok(contains(texts, "KNOWN"))
	ok(press(ns, "Known"))
	ok(contains(stub.texts(), "3 recipes"))
	Book.ShowRecipe(2963)
	texts = stub.texts()
	ok(contains(texts, "MATERIALS FOR ONE") and contains(texts, "You know this recipe."), table.concat(texts, " | "))
	ok(contains(texts, "you can make 10 now"))
	-- Herbalism has no plan of crafts: its guide shows.
	Book.Open("herbalism")
	eq(Book.state.view, "guide")
	ok(not contains(stub.texts(), "SHOPPING LIST"))
end)

test("workshop: the nearest vendor that keeps a material", function()
	local stub, ns = tailor(48, 75)
	local v = ns.Workshop.Vendor(2320)
	ok(v and v.map and v.name, "a vendor for thread")
	ok((ns.RecipeBook.Npc(v.npc).friendly or ""):find("H"), "friendly to the Horde")
	eq(ns.Workshop.Vendor(2589), nil, "nobody sells linen")
end)
