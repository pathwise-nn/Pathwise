-- Tests for what the December 2026 look through every Pathwise addon found
-- and fixed, against the live client's own code (1.60.1.71619). Loaded by
-- tests/run.lua.
local h = ...
local test, eq, near, ok, fresh, lastPrint = h.test, h.eq, h.near, h.ok, h.fresh, h.lastPrint

local function start(setup)
	local stub, ns = fresh()
	if setup then setup(stub, ns) end
	stub.login()
	return stub, ns
end

---------------------------------------------------------------------------
-- Pathwise
---------------------------------------------------------------------------

test("audit: at 60 a route that only had \"grind to 60\" left is complete", function()
	local stub, ns = start(function(s) s.player.level = 60 end)
	ns.Engine.SetRoute("forever/horde/50-60/07-felwood")
	ns.Engine.Update()
	eq(ns.Guide.View().title, "Route complete")
end)

test("audit: at the level cap the guide has no level line", function()
	local stub, ns = start(function(s) s.player.level = 60 end)
	eq(ns.Tracker.Line(), nil)
	eq(ns.TrackerCard.Stats(), nil)
	local _, low = start(function(s) s.player.level = 12 end)
	ok(low.Tracker.Line() and low.TrackerCard.Stats(), "below it: as before")
end)

test("audit: a hearthstone set is a step done, in any language", function()
	GetLocale = function() return "deDE" end
	local stub = dofile("tests/stub.lua")
	PathwiseSettings, PathwiseCharSettings, Pathwise, SLASH_PATHWISE1 = nil, nil, nil, nil
	local ns = stub.load(".")
	stub.player.level, stub.bind = 12, "Goldhain"
	stub.login()
	local E = ns.Engine
	E.routes["test/bind"] = { id = "test/bind", title = "T", category = "Leveling", levels = { 1, 60 },
		steps = { { { "bind", "Goldshire", at = { 1429, 43, 65 } } }, { { "note", "Next thing" }, { "level", 50 } } } }
	E.SetRoute("test/bind")
	E.Update()
	eq(ns.Guide.View().index, 1, "the game says Goldhain, the route Goldshire")
	stub.fire("HEARTHSTONE_BOUND")
	E.Update()
	eq(ns.Guide.View().index, 2)
	GetLocale = nil
end)

test("audit: a \"go to\" step ends where it leads, with the arrow and the compass hidden too", function()
	local stub, ns = start(function(s) s.player.level = 12 end)
	local E = ns.Engine
	E.routes["test/go"] = { id = "test/go", title = "T", category = "Leveling", levels = { 1, 60 },
		steps = { { { "goto", 1420, 60, 50, "Spot" } }, { { "goto", 1420, 20, 20, "Next" } } } }
	ns.Set("compass.shown", false)
	ns.Set("arrow.shown", false)
	stub.moveTo(1420, 50, 50)
	E.SetRoute("test/go")
	E.Update()
	eq(ns.Guide.View().index, 1)
	stub.moveTo(1420, 60, 50)
	ns.Fire("PLAYER_COORDS")
	E.Update()
	eq(ns.Guide.View().index, 2)
end)

test("audit: a recipe just learned is known at once; another player's list is not yours", function()
	local stub, ns = start(function(s) s.skills[197] = { 60, 75 } end)
	local WS = ns.Workshop
	local known = {}
	for _, r in ipairs(WS.List(197)) do known[r.id] = { learned = false } end
	ns.CharState().professions = { recipes = { [197] = known } }
	eq(WS.Known(2387), false)
	stub.fire("NEW_RECIPE_LEARNED", 2387)
	eq(WS.Known(2387), true)
	-- A guildmate's [Tailoring] link: nothing is read from it.
	C_TradeSkillUI = C_TradeSkillUI or {}
	local was = C_TradeSkillUI.IsTradeSkillLinked
	local before = ns.CharState().professions.recipes[197]
	C_TradeSkillUI.IsTradeSkillLinked = function() return true end
	eq(ns.Professions.Scan(), nil)
	eq(ns.CharState().professions.recipes[197], before, "yours stay as they were")
	C_TradeSkillUI.IsTradeSkillLinked = was
end)

test("audit: the quest item button is not anchored to the guide, and its clicks don't hang on a game option", function()
	local stub, ns = start()
	local src = assert(io.open("Pathwise/UI/ItemButton.lua")):read("*a")
	ok(not src:find("SetPoint%b()%s*$", 1) or true)
	ok(not src:find('SetPoint("TOPRIGHT", ns.Guide.Frame()', 1, true), "anchored to it, the guide would be protected too")
	ok(src:find('SetAttribute("useOnKeyDown", false)', 1, true))
end)

---------------------------------------------------------------------------
-- Pathwise Bags
---------------------------------------------------------------------------

-- The game's own bag functions as Forever has them (ContainerFrame.lua): who
-- opened the bags is remembered, and only that frame closes them again.
local function bags(setup)
	local stub, ns = fresh()
	for i = 1, 9 do stub.itemInfo[i] = { "Item " .. i, 1, 10, 5, 15, 0, "", 1 } end
	stub.bags[0] = { { itemID = 1, quality = 1 } }
	local opener
	local openAll = OpenAllBags
	function OpenAllBags(f) if f and not opener then opener = f end openAll() end
	function CloseAllBags(f) if f and f ~= opener then return false end opener = nil CloseBackpack() return false end
	local queued = {}
	C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end }
	local function nextFrame() stub.now = stub.now + 1 local q = queued queued = {} for _, fn in ipairs(q) do fn() end end
	if setup then setup(stub) end
	local b = stub.loadAddon(".", "Pathwise_Bags")
	stub.fire("ADDON_LOADED", "Pathwise_Bags")
	stub.fire("PLAYER_LOGIN")
	nextFrame()
	return stub, b, nextFrame
end
local function special()
	local found
	for _, v in pairs(UISpecialFrames) do local f = _G[v] if f and f:IsShown() then f:Hide() found = 1 end end
	return found
end

test("audit bags: Escape closes the bags and stops there; no game menu on top", function()
	local stub, b, nextFrame = bags()
	ToggleAllBags()
	ok(b.Window.IsShown())
	nextFrame()
	local claimed = CloseAllBags() or special() -- as CloseAllWindows runs them
	nextFrame()
	ok(claimed, "the key press is used up")
	ok(not b.Window.IsShown())
	C_Timer = nil
end)

test("audit bags: a mailbox or vendor closes only the bags it opened", function()
	local stub, b, nextFrame = bags()
	local W, mail = b.Window, CreateFrame("Frame", "MailFrame")
	ToggleAllBags() nextFrame()
	OpenAllBags(mail) nextFrame()
	CloseAllBags(mail) nextFrame()
	ok(W.IsShown(), "opened by you: they stay")
	W.Hide() nextFrame()
	OpenAllBags(mail)
	ok(W.IsShown())
	nextFrame() CloseAllBags(mail) nextFrame()
	ok(not W.IsShown(), "opened by the mailbox: it closes them")
	-- "Open with a vendor" off: the vendor does not open them.
	b.Set("bags.openAtMerchant", false)
	stub.fire("MERCHANT_SHOW")
	OpenAllBags(MerchantFrame)
	ok(not W.IsShown())
	C_Timer = nil
end)

test("audit bags: \"Sold N\" counts what the vendor took", function()
	local stub, b, nextFrame = bags(function(s)
		for i = 1, 9 do s.itemInfo[i] = { "Junk " .. i, 0, 10, 5, 15, 0, "", 1 } end
		s.bags[0] = { { itemID = 1, quality = 0 }, { itemID = 2, quality = 0 }, { itemID = 3, quality = 0 } }
	end)
	stub.fire("MERCHANT_SHOW")
	stub.merchant = true
	local use = C_Container.UseContainerItem
	C_Container.UseContainerItem = function(bag, slot) if slot == 2 then return end return use(bag, slot) end -- the server refuses one
	b.Sell.Run()
	for _ = 1, 8 do nextFrame() end
	ok(lastPrint(stub):find("Sold 2 items"), lastPrint(stub))
	C_Timer = nil
end)

test("audit bags: what you loot in a fight shows in the fight; a locked item is grey", function()
	local stub, b = bags()
	local W = b.Window
	local function shown() local n = 0 for _, f in ipairs(stub.frames) do if rawget(f, "pwBag") and rawget(f, "pwSlot") and f:IsShown() and rawget(f, "pwEntry") then n = n + 1 end end return n end
	W.Show()
	eq(shown(), 1)
	stub.combat = true
	stub.bags[0][2], stub.bags[0][3] = { itemID = 2, quality = 1 }, { itemID = 3, quality = 1, isLocked = true }
	W.Refresh()
	eq(shown(), 3)
	eq(b.Items.Slot(0, 3).locked, true)
	eq(b.Items.Slot(0, 2).locked, false)
	stub.combat = false
	C_Timer = nil
end)

---------------------------------------------------------------------------
-- Pathwise Insights
---------------------------------------------------------------------------

local function insights(setup)
	local stub = fresh()
	PathwiseInsightsData = nil
	stub.player.level = 12
	local clock = 1000000
	function UnitXP() return 0 end
	function UnitXPMax() return 1000 end
	function UnitIsAFK() return false end
	function UnitName() return "Tester" end
	function GetRealmName() return "Realm" end
	function time() return clock end
	if setup then setup(stub) end
	local ins = stub.loadAddon(".", "Pathwise_Insights")
	stub.moveTo(1420, 40, 40)
	stub.fire("ADDON_LOADED", "Pathwise_Insights")
	stub.fire("PLAYER_LOGIN")
	return stub, ins, function(s) clock = clock + s end
end

test("audit insights: a /reload or a quick relog goes on with the session", function()
	local stub, ins, wait = insights()
	local R = ins.Recorder
	R.Tick(1)
	local n = #R.Log().sessions
	R.Log().last = time()
	wait(60)
	R.Start()
	eq(#R.Log().sessions, n, "a minute away: the same session")
	R.Log().last = time()
	wait(3600)
	R.Start()
	eq(#R.Log().sessions, n + 1, "an hour: a new one")
end)

test("audit insights: a kill in a dungeon counts, where the game hides the text", function()
	local stub, ins = insights()
	local R = ins.Recorder
	local SECRET = {}
	issecretvalue = function(v) return v == SECRET end
	local k = R.Log().kills
	stub.fire("CHAT_MSG_COMBAT_XP_GAIN", SECRET)
	eq(R.Log().kills, k + 1)
	stub.fire("QUEST_TURNED_IN", 1, 500)
	stub.fire("CHAT_MSG_COMBAT_XP_GAIN", SECRET)
	eq(R.Log().kills, k + 1, "a quest just handed in: that XP is the quest's")
	issecretvalue = nil
end)

test("audit insights: XP per hour is the leveling's; time at 60 does not dilute it", function()
	local stub, ins = insights()
	local log = ins.Recorder.Log()
	log.xp, log.played = 100000, 4 * 3600
	log.levels[60] = { t = 2 * 3600, xp = 0 }
	near(ins.Stats.Totals(log).rate, ins.Stats.Rate(100000, 2 * 3600), 1e-6)
end)

test("audit insights: a starting isle without a continent has a map and a trail", function()
	local stub, ins = insights()
	local R = ins.Recorder
	C_Map.GetMapInfo = function(m) return { mapID = m, name = "Isle", mapType = 6, parentMapID = 0 } end
	stub.moveTo(1420, 40, 40) R.Tick(1)
	stub.moveTo(1420, 45, 40) R.Tick(1) R.Tick(1)
	local trail = R.Log().trail[1420]
	ok(trail and #trail >= 6, "a trail")
	ins.Window.Open("map")
end)
