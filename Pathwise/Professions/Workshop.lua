-- Pathwise workshop: every recipe of a profession, who of your characters
-- knows it, and a plan from your skill to a goal with one shopping list.
--
--   WS.Recipe(id)              { id, name, line, learn, yellow, grey, made, count, reagents, teach }
--   WS.List(line, opts)        a profession's recipes; opts = { search, filter = "all"|"known"|"missing"|"skill", skill }
--   WS.Known(id)               true, false, or nil when the profession window was never opened
--   WS.Who(id)                 your characters (all on this account) that know it: { name, ... }
--   WS.SawTrainer(line)        was a trainer of this profession read
--   WS.Confirmed(recipe)       is there a known way to learn it (else it may not be in the game)
--   WS.LearnAt(recipe)         the skill to learn it at, and true when that is an estimate
--   WS.Price(item)             copper for one, and where it is from: "vendor", "auction" or "guess"
--   WS.Plan(prof, opts)        the plan; opts = { from, to, learn = true|false }
--   WS.Vendor(item)            the nearest vendor that keeps it: { npc, map, x, y, name, zone } or nil
--
-- How the plan is made: for each point from your skill to the goal, every
-- recipe that can give it has a price: what its materials cost, less what a
-- vendor pays for the result, times the crafts a point takes. The plan is the
-- cheapest way through all points together; changing to another recipe costs
-- a little too, so it does not hop about. Materials you own count as nearly
-- free, and crafts that a later step needs anyway (bolts, bars, parts) come
-- first. Then the plan is walked once with whole crafts, taking from your
-- bags and bank, for the exact shopping list.
--
-- Facts: Data.recipebook (tools/data/build.lua): the Forever client's own
-- recipes, colours, materials and vendor prices, and QuestieDB's vendors.
-- Estimates, and said so where shown: the chance of a point (orange always,
-- yellow 3 in 4, green 1 in 4), and an auction price nobody has seen yet.
-- Auction prices come from what you looked at in the Auction House, or from
-- Auctionator or TradeSkillMaster when you have one of them.
-- It only advises: it never crafts, buys or sells.

local ADDON, ns = ...
local C = ns.Compat
local WS = {}
ns.Workshop = WS
Pathwise.Workshop = WS

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

WS.CHANCE = { orange = 1, yellow = 0.75, green = 0.25 }
WS.MAX_SKILL = 300
local HUGE = 1e12

-- workshop.trainer[name] = "skill:cost", what your trainers asked;
-- prices.<realm and faction>[item] = "copper:day"; knowers.<character> = { class, [line] = "id,id,..." }
ns.Defaults("workshop", { trainer = nil, learn = true })

local function data() return ns.Data and ns.Data.recipebook end

---------------------------------------------------------------------------
-- Recipes
---------------------------------------------------------------------------

local recipes, byLine, makers, firstStep, flagged

local function pairsOf(text)
	local out = {}
	for a, b in (text or ""):gmatch("(%d+):(%d+)") do out[#out + 1] = { tonumber(a), tonumber(b) } end
	return out
end

local function load()
	if recipes then return end
	recipes, byLine, makers, firstStep, flagged = {}, {}, {}, {}, { waits = {}, special = {}, swaps = {} }
	local d = data()
	if not d then return end
	for id in pairs(d.spells) do
		local r = ns.RecipeBook.Spell(id)
		r.count = d.makes and d.makes[id] or 1
		r.inPlan = true
		recipes[id] = r
	end
	for id, text in pairs(d.all or {}) do
		local f = {}
		for part in (text .. "|"):gmatch("([^|]*)|") do f[#f + 1] = part end
		local made, count = f[6]:match("^(%d+):?(%d*)$")
		local teach = {}
		for it in f[8]:gmatch("%d+") do teach[#teach + 1] = tonumber(it) end
		recipes[id] = {
			id = id, name = f[1], line = tonumber(f[2]), learn = tonumber(f[3]), yellow = tonumber(f[4]), grey = tonumber(f[5]),
			made = tonumber(made), count = tonumber(count) or 1, reagents = pairsOf(f[7]), teach = teach,
		}
	end
	for _, r in pairs(recipes) do
		byLine[r.line] = byLine[r.line] or {}
		table.insert(byLine[r.line], r)
		if r.made then
			makers[r.made] = makers[r.made] or {}
			table.insert(makers[r.made], r)
		end
	end
	for _, list in pairs(byLine) do
		table.sort(list, function(a, b)
			local x, y = a.yellow or 0, b.yellow or 0
			if x ~= y then return x < y end
			if a.name ~= b.name then return a.name < b.name end
			return a.id < b.id
		end)
	end
	for _, list in pairs(makers) do table.sort(list, function(a, b) return a.id < b.id end) end
	for _, id in ipairs(d.waits or {}) do flagged.waits[id] = true end
	for _, id in ipairs(d.swaps or {}) do flagged.swaps[id] = true end
	for _, id in ipairs(d.special or {}) do flagged.special[id] = true end
	-- The guides' first step with a recipe: it can be learned by then.
	for _, b in ipairs(d.books) do
		for _, s in ipairs(b.steps) do
			for _, k in ipairs({ "make", "any", "alt" }) do
				for _, e in ipairs(s[k] or {}) do
					if not firstStep[e[1]] or s.from < firstStep[e[1]] then firstStep[e[1]] = s.from end
				end
			end
		end
	end
end

function WS.Recipe(id) load() return recipes[id] end
function WS.Waits(id) load() return flagged.waits[id] or false end
function WS.Specialist(id) load() return flagged.special[id] or false end

---------------------------------------------------------------------------
-- Who knows what
---------------------------------------------------------------------------

local function me()
	local name = C.Readable(UnitName and UnitName("player"))
	local realm = GetRealmName and C.Readable(GetRealmName())
	return name and (name .. "-" .. (realm or "")) or nil
end
WS.Me = me

-- The profession window was read (P.Scan): this character's recipes go to
-- the account, for the others to see.
local function remember()
	local who = me()
	if not who then return end
	local _, class = UnitClass("player")
	local row = { class = C.Readable(class) }
	for _, prof in ipairs(ns.Professions.LIST) do
		local scanned = ns.Professions.Recipes(prof.line)
		if scanned then
			local ids = {}
			for id, r in pairs(scanned) do if r.learned then ids[#ids + 1] = id end end
			table.sort(ids)
			row[prof.line] = table.concat(ids, ",")
		end
	end
	ns.Set("knowers." .. who, row)
end
ns.On("RECIPES_READ", remember)

function WS.Known(id)
	load()
	local r = recipes[id]
	if not r then return nil end
	local scanned = ns.Professions.Recipes(r.line)
	if scanned and scanned[id] and scanned[id].learned then return true end
	if C.SpellKnown(id) then return true end
	if scanned then return false end
	return nil
end

function WS.Scanned(line) return ns.Professions.Recipes(line) ~= nil end

function WS.Who(id)
	load()
	local r, out = recipes[id], {}
	local all = type(PathwiseSettings) == "table" and PathwiseSettings.knowers
	if not (r and type(all) == "table") then return out end
	local want = "," .. id .. ","
	for who, row in pairs(all) do
		local known = type(row) == "table" and row[r.line]
		if known and ("," .. known .. ","):find(want, 1, true) then out[#out + 1] = (who:gsub("%-.*$", "")) end
	end
	table.sort(out)
	return out
end

-- What a trainer asks, read from the open trainer window.
function WS.ReadTrainer()
	if not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceSkillReq) then return 0 end
	if IsTradeskillTrainer and not IsTradeskillTrainer() then return 0 end
	local seen, n = {}, 0
	for k, v in pairs(ns.Get("workshop.trainer") or {}) do seen[k] = v end
	for i = 1, C.Readable(GetNumTrainerServices()) or 0 do
		local name = C.Readable((GetTrainerServiceInfo(i)))
		local _, skill = GetTrainerServiceSkillReq(i)
		skill = C.Readable(skill)
		local cost = GetTrainerServiceCost and C.Readable((GetTrainerServiceCost(i)))
		if type(name) == "string" and type(skill) == "number" and skill > 0 then
			seen[name] = ("%d:%d"):format(skill, type(cost) == "number" and cost or 0)
			n = n + 1
		end
	end
	if n > 0 then ns.Set("workshop.trainer", seen) end
	return n
end
local function trainer() pcall(WS.ReadTrainer) end
ns.RegisterEvent("TRAINER_SHOW", trainer)
ns.RegisterEvent("TRAINER_UPDATE", trainer)

local function atTrainer(r)
	local t = ns.Get("workshop.trainer")
	local s = t and t[r.name]
	if not s then return nil end
	local skill, cost = s:match("^(%d+):(%d+)$")
	return tonumber(skill), tonumber(cost)
end

-- Was a trainer of this profession read? (Any of its recipes was seen there.)
function WS.SawTrainer(line)
	load()
	local t = ns.Get("workshop.trainer")
	if not t then return false end
	for _, r in ipairs(byLine[line] or {}) do if #r.teach == 0 and t[r.name] then return true end end
	return false
end

-- The skill to learn a recipe at. A recipe item says it; for a trainer's
-- recipe: what the trainer asked, else the step the guide uses it from, else
-- 20 below yellow (the usual distance), an estimate.
function WS.LearnAt(r)
	load()
	if r.learn and r.learn > 0 then return r.learn, false end
	local skill = #r.teach == 0 and atTrainer(r)
	if skill then return skill, false end
	local usual = max(1, (r.yellow or 1) - 20)
	if firstStep[r.id] then return max(1, firstStep[r.id]), firstStep[r.id] > 1 end
	return usual, true
end

function WS.Color(r, skill)
	local at = WS.LearnAt(r)
	if skill < at and WS.Known(r.id) ~= true then return "red" end
	if skill < r.yellow then return "orange" end
	if skill < floor((r.yellow + r.grey) / 2) then return "yellow" end
	if skill < r.grey then return "green" end
	return "grey"
end

-- How a recipe you don't know is learned, for a plan: "trainer", "vendor"
-- (its recipe item is sold to your faction; also the item's price), else nil.
function WS.Taught(r, side)
	load()
	local d = data()
	if #r.teach == 0 then
		if flagged.special[r.id] then return nil end
		-- The client does not say what trainers really teach: only a recipe the
		-- guides use, or one seen in a trainer's window.
		local _, cost = atTrainer(r)
		if not cost and not r.inPlan then return nil end
		return "trainer", cost or 0
	end
	-- Season of Discovery's recipes only once you know them.
	if flagged.special[r.id] or (r.id >= 400000 and r.id < 1000000) then return nil end
	for _, src in ipairs(ns.RecipeBook.Sources(r, side)) do
		if #src.vendors > 0 then
			local _, buy = (d.price[src.item] or ""):match("^(%d+):(%d+)$")
			return "vendor", tonumber(buy) or 0, src
		end
	end
	return nil
end

function WS.List(line, opts)
	load()
	opts = opts or {}
	local out = {}
	local want = opts.search and opts.search:lower():match("^%s*(.-)%s*$")
	if want == "" then want = nil end
	local filter, skill = opts.filter or "all", opts.skill
	for _, r in ipairs(byLine[line] or {}) do
		local keep = true
		if want then
			keep = r.name:lower():find(want, 1, true) ~= nil
			if not keep then
				for _, x in ipairs(r.reagents) do
					if ns.RecipeBook.ItemName(x[1]):lower():find(want, 1, true) then keep = true break end
				end
			end
		end
		if keep and filter ~= "all" then
			local known = WS.Known(r.id) == true
			if filter == "known" then keep = known
			elseif filter == "missing" then keep = not known
			elseif filter == "skill" then
				local c = skill and WS.Color(r, skill)
				keep = c == "orange" or c == "yellow" or c == "green"
			end
		end
		if keep then out[#out + 1] = r end
	end
	return out
end

-- How many the bags (and bank) can make now.
-- Is there a known way to learn it? Classic's own recipes count (a world
-- drop has no source in the data); Forever's newer ones only when the guides use them, a trainer you opened
-- teaches them, or the data has where the recipe item comes from. The
-- client's tables also hold recipes no player has found.
function WS.Confirmed(r)
	if WS.Known(r.id) == true or #WS.Who(r.id) > 0 or WS.Taught(r) then return true end
	if r.id < 400000 then return not flagged.special[r.id] end
	return #ns.RecipeBook.Sources(r) > 0
end

function WS.CanMake(r)
	local n
	for _, x in ipairs(r.reagents) do
		local k = floor(ns.Professions.Count(x[1]) / x[2])
		n = n and min(n, k) or k
	end
	return n or 0
end

---------------------------------------------------------------------------
-- Prices
---------------------------------------------------------------------------

local function market()
	local realm = GetRealmName and C.Readable(GetRealmName()) or ""
	local side = UnitFactionGroup and C.Readable((UnitFactionGroup("player"))) or ""
	return "prices." .. realm .. " " .. side
end

local function today() return floor((time and time() or 0) / 86400) end

-- The prices the Auction House shows while you look at it.
local pending
local function seen(item, copper)
	local d = data()
	if type(item) ~= "number" or type(copper) ~= "number" or copper <= 0 then return end
	if not (d and d.items[item] ~= nil) then return end -- only what a recipe uses or makes
	pending = pending or {}
	pending[item] = ("%d:%d"):format(copper, today())
end
local function keep()
	if not pending then return end
	local all = {}
	for k, v in pairs(ns.Get(market()) or {}) do all[k] = v end
	for k, v in pairs(pending) do all[k] = v end
	pending = nil
	ns.Set(market(), all)
end
function WS.ReadAuctions()
	local A = C_AuctionHouse
	local list = A and A.GetBrowseResults and A.GetBrowseResults()
	for _, r in ipairs(type(list) == "table" and list or {}) do
		local key = C.Readable(r.itemKey)
		seen(type(key) == "table" and C.Readable(key.itemID), C.Readable(r.minPrice))
	end
	keep()
end
function WS.ReadCommodity(item)
	local A = C_AuctionHouse
	local r = A and A.GetCommoditySearchResultInfo and A.GetCommoditySearchResultInfo(item, 1)
	if type(r) == "table" then seen(item, C.Readable(r.unitPrice)) keep() end
end
ns.RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() pcall(WS.ReadAuctions) end)
ns.RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function() pcall(WS.ReadAuctions) end)
ns.RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, item) pcall(WS.ReadCommodity, item) end)

local function auction(item)
	local mine = ns.Get(market())
	local copper, day = (mine and mine[item] or ""):match("^(%d+):(%d+)$")
	if copper and today() - tonumber(day) <= 14 then return tonumber(copper) end
	local A = Auctionator and Auctionator.API and Auctionator.API.v1
	if A and A.GetAuctionPriceByItemID then
		local good, v = pcall(A.GetAuctionPriceByItemID, "Pathwise", item)
		if good and type(v) == "number" and v > 0 then return v end
	end
	if TSM_API and TSM_API.GetCustomPriceValue then
		local good, v = pcall(TSM_API.GetCustomPriceValue, "dbmarket", "i:" .. item)
		if good and type(v) == "number" and v > 0 then return v end
	end
	return copper and tonumber(copper) or nil
end

function WS.SellsFor(item)
	local d = data()
	return tonumber(((d and d.price[item] or ""):match("^(%d+):"))) or 0
end

function WS.Price(item)
	local d = data()
	local sell, buy = (d and d.price[item] or ""):match("^(%d+):(%d+)$")
	sell, buy = tonumber(sell) or 0, tonumber(buy) or 0
	local ah = auction(item)
	if d and d.shop[item] and buy > 0 and not (ah and ah < buy) then return buy, "vendor" end
	if ah then return ah, "auction" end
	local guess = max(buy, sell * 4, d and d.rough[item] or 0)
	if guess > 0 then return guess, "guess" end
	return nil
end

function WS.Vendor(item)
	local d = data()
	local list = d and d.shop[item]
	if not list then return nil end
	local side = ns.RecipeBook.Side()
	local here = { C.PlayerMapPosition() }
	local from = here[1] and { map = here[1], x = here[2], y = here[3] } or nil
	local spawns, owner = {}, {}
	for id in list:gmatch("%d+") do
		local n = ns.RecipeBook.Npc(tonumber(id))
		if n and n.friendly and (not side or n.friendly:find(side, 1, true)) then
			for map, pts in pairs(n.spawns or {}) do
				spawns[map] = spawns[map] or {}
				for i = 1, #pts - 1, 2 do
					local x, y = pts[i], pts[i + 1]
					table.insert(spawns[map], x)
					table.insert(spawns[map], y)
					owner[map .. ":" .. x .. ":" .. y] = n
				end
			end
		end
	end
	local map, x, y = ns.Quests.Nearest(spawns, from)
	local n = map and owner[map .. ":" .. x .. ":" .. y]
	return n and { npc = n.id, map = map, x = x, y = y, name = n.name, zone = C.MapName(map) } or nil
end

---------------------------------------------------------------------------
-- The plan
---------------------------------------------------------------------------

-- Everything one plan works with, so nothing is asked twice.
local function newJob(prof, opts)
	local P = ns.Professions
	local job = {
		line = prof.line, side = ns.RecipeBook.Side(), from = opts.from, to = opts.to, learn = opts.learn,
		have = {}, price = {}, unit = {}, usable = {}, demand = {}, guessed = false,
	}
	function job.Have(item)
		local n = job.have[item]
		if not n then n = P.Count(item) or 0 job.have[item] = n end
		return n
	end
	return job
end

-- Can the plan use this recipe, and from which skill? -> { r, at, how, fee, src } or false
local function usable(job, r)
	local u = job.usable[r.id]
	if u ~= nil then return u end
	u = false
	if not flagged.waits[r.id] and r.yellow and r.grey then
		local known = WS.Known(r.id)
		if known then
			u = { r = r, at = 1, known = true, fee = 0 }
		elseif job.learn or known == nil then
			local how, fee, src = WS.Taught(r, job.side)
			if how and (job.learn or how == "trainer") then
				local at, about = WS.LearnAt(r)
				u = { r = r, at = at, about = about, how = how, fee = fee or 0, src = src }
			end
		end
	end
	job.usable[r.id] = u
	return u
end

-- What one of an item costs the plan at `skill`: bought, or made from its
-- own materials when a recipe of this profession you can use is cheaper (or
-- its price is only a guess). -> copper or nil, the recipe to make it with
local function unit(job, item, skill, depth)
	local slot = job.unit[item]
	if slot == nil then
		local price, from = WS.Price(item)
		slot = { price = price, from = from }
		if depth < 4 and from ~= "vendor" then
			for _, m in ipairs(makers[item] or {}) do
				local u = m.line == job.line and not flagged.swaps[m.id] and usable(job, m)
				if u then
					local sum = 0
					for _, x in ipairs(m.reagents) do
						local c = x[1] ~= item and unit(job, x[1], skill, depth + 1)
						if not c then sum = nil break end
						sum = sum + c * x[2]
					end
					sum = sum and sum / m.count
					if sum and (not slot.craft or sum < slot.craft) then slot.craft, slot.maker, slot.at = sum, m, u.at end
				end
			end
		end
		job.unit[item] = slot
	end
	if slot.craft and skill >= slot.at and (not slot.price or slot.from == "guess" or slot.craft < slot.price) then
		return slot.craft, slot.maker
	end
	return slot.price, nil, slot.from
end

-- One craft's price to the plan: materials (owned ones nearly free) less
-- what a vendor pays for the result. nil when a material has no price.
local function craftCost(job, r, skill)
	local mats = 0
	for _, x in ipairs(r.reagents) do
		local c = unit(job, x[1], skill, 0)
		if not c then return nil end
		-- Enough for ten crafts in the bags: worth only what a vendor pays.
		local own = min(1, job.Have(x[1]) / (x[2] * 10))
		mats = mats + x[2] * (c * (1 - own) + min(c, WS.SellsFor(x[1])) * own)
	end
	local back = r.made and WS.SellsFor(r.made) * r.count or 0
	local net = max(mats * 0.1, mats - back)
	-- A later step needs these anyway.
	local need = r.made and job.demand[r.made]
	if need then net = net * max(0.05, 1 - need / 20) end
	return net
end

-- The cheapest way through every point: job.runs = { { u, from, to }, ... };
-- a run without `u` is a stretch no usable recipe covers.
local function choose(job)
	local list = {}
	for _, r in ipairs(byLine[job.line] or {}) do
		local u = r.grey > job.from and usable(job, r)
		if u and u.at < job.to then list[#list + 1] = u end
	end
	local n = #list
	local gap = n + 1
	local best, back = {}, {}
	local low, lowAt = 0, nil
	for s = job.from, job.to - 1 do
		local now, came = {}, {}
		local nextLow, nextAt
		for i = 1, gap do
			local cost
			if i == gap then
				cost = HUGE
			else
				local u = list[i]
				if s >= u.at and s < u.r.grey then
					local net = craftCost(job, u.r, s)
					if net then cost = net / WS.CHANCE[s < u.r.yellow and "orange" or (s < floor((u.r.yellow + u.r.grey) / 2) and "yellow" or "green")] + 1 end
				end
			end
			if cost then
				local enter = low + (i == gap and 0 or 2 * min(cost, HUGE) + list[i].fee)
				local stay = best[i]
				if stay and stay <= enter then now[i], came[i] = stay + cost, i else now[i], came[i] = enter + cost, lowAt or 0 end
				if not nextLow or now[i] < nextLow then nextLow, nextAt = now[i], i end
			end
		end
		best, back[s], low, lowAt = now, came, nextLow, nextAt
	end
	-- Walk back from the cheapest end.
	local runs, i = {}, lowAt
	for s = job.to - 1, job.from, -1 do
		local top = runs[1]
		if top and top.i == i then top.from = s else table.insert(runs, 1, { i = i, u = list[i], from = s, to = s + 1 }) end
		i = back[s][i]
	end
	return runs
end

-- Walks the runs with whole crafts, taking from bags, bank and what the plan
-- itself makes: fills each run's crafts and preparations, and the shopping.
local function account(job, runs)
	local stock, used, buy, made = {}, {}, {}, {}
	local function have(item)
		if stock[item] == nil then stock[item] = job.Have(item) end
		return stock[item]
	end
	local take
	local function craft(r, n, run, skill, depth)
		for _, x in ipairs(r.reagents) do take(x[1], x[2] * n, run, skill, depth + 1) end
		if r.made then
			have(r.made)
			stock[r.made] = stock[r.made] + r.count * n
			made[r.made] = (made[r.made] or 0) + r.count * n
		end
	end
	function take(item, n, run, skill, depth)
		local got = min(have(item), n)
		stock[item] = stock[item] - got
		used[item] = (used[item] or 0) + got
		n = n - got
		if n <= 0 then return end
		local _, maker = unit(job, item, skill, 0)
		if maker and depth < 5 then
			local crafts = ceil(n / maker.count)
			job.demand[item] = (job.demand[item] or 0) + n
			local row
			for _, p in ipairs(run.prep) do if p.r == maker then row = p end end
			if not row then row = { r = maker, n = 0 } table.insert(run.prep, row) end
			row.n = row.n + crafts
			craft(maker, crafts, run, skill, depth)
			stock[item] = stock[item] - n
			used[item] = (used[item] or 0) + n -- made and used up here: nothing left of it to sell
		else
			buy[item] = (buy[item] or 0) + n
		end
	end
	job.demand = {}
	for _, run in ipairs(runs) do
		run.prep = {}
		if run.u then
			local r, sum = run.u.r, 0
			for s = run.from, run.to - 1 do sum = sum + 1 / WS.CHANCE[s < r.yellow and "orange" or (s < floor((r.yellow + r.grey) / 2) and "yellow" or "green")] end
			run.crafts = ceil(sum - 0.001)
			craft(r, run.crafts, run, run.from, 0)
		end
	end
	return used, buy, made
end

-- The plan from opts.from (your skill) to opts.to: {
--   from, to,
--   runs = { { recipe, from, to, crafts, learn = { how, at, about, fee, src } or nil, prep = { { r, n } } } or { from, to, gap = true }, ... },
--   shopping = { { item, name, need, have, missing, each, cost, from = "vendor"|"auction"|"guess" }, ... } what to get first,
--   total (copper to spend, with recipes to learn), back (what vendors pay for the results), guessed (a price is a guess),
--   scanned (this character's recipes were read) }
function WS.Plan(prof, opts)
	load()
	opts = opts or {}
	local from = max(1, min(WS.MAX_SKILL, opts.from or C.SkillRank(prof.line) or 1))
	local to = min(WS.MAX_SKILL, opts.to or WS.MAX_SKILL)
	local learn = opts.learn
	if learn == nil then learn = ns.Get("workshop.learn") end
	local plan = { from = from, to = to, runs = {}, shopping = {}, total = 0, back = 0, guessed = false, scanned = WS.Scanned(prof.line) }
	if to <= from or not byLine[prof.line] then return plan end

	local job = newJob(prof, { from = from, to = to, learn = learn })
	local runs = choose(job)
	account(job, runs)
	if next(job.demand) then
		-- Again, now that it is known which parts a later step needs.
		local demand = job.demand
		runs = choose(job)
		job.demand = demand
	end
	local used, buy, made = account(job, runs)

	for _, run in ipairs(runs) do
		local u = run.u
		if u then
			local row = { recipe = u.r, from = run.from, to = run.to, crafts = run.crafts, prep = run.prep }
			if not u.known then
				row.learn = { how = u.how, at = u.at, about = u.about, fee = u.fee, src = u.src }
				if not job.usable[u.r.id].paid then job.usable[u.r.id].paid = true plan.total = plan.total + u.fee end
			end
			plan.runs[#plan.runs + 1] = row
		else
			plan.runs[#plan.runs + 1] = { from = run.from, to = run.to, gap = true }
		end
	end
	local rows = {}
	local function row(item)
		if not rows[item] then
			local each, where = WS.Price(item)
			rows[item] = { item = item, name = ns.RecipeBook.ItemName(item), need = 0, have = 0, missing = 0, each = each, from = where, cost = 0 }
			plan.shopping[#plan.shopping + 1] = rows[item]
		end
		return rows[item]
	end
	for item, n in pairs(buy) do
		local r = row(item)
		r.missing = n
		r.need = r.need + n
		r.cost = (r.each or 0) * n
		plan.total = plan.total + r.cost
		if r.from == "guess" then plan.guessed = true end
	end
	for item, n in pairs(used) do
		-- Only what comes out of your bags: not the plan's own products.
		local own = min(n, job.Have(item))
		if own > 0 and (buy[item] or not made[item]) then
			local r = row(item)
			r.have = own
			r.need = r.need + own
		end
	end
	for item, n in pairs(made) do
		local left = n - max(0, (used[item] or 0) - job.Have(item))
		if left > 0 then plan.back = plan.back + WS.SellsFor(item) * left end
	end
	table.sort(plan.shopping, function(a, b)
		if (a.missing > 0) ~= (b.missing > 0) then return a.missing > 0 end
		if a.cost ~= b.cost then return a.cost > b.cost end
		return a.name < b.name
	end)
	return plan
end

-- "12 Linen Cloth, 3 Coarse Thread": what is still missing, to copy or print.
function WS.ShoppingText(plan)
	local bits = {}
	for _, r in ipairs(plan.shopping) do if r.missing > 0 then bits[#bits + 1] = ("%d %s"):format(r.missing, r.name) end end
	return table.concat(bits, ", ")
end
