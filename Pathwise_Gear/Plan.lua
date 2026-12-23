-- Pathwise Gear's plan for the whole character: what you wear against the
-- best you can get, slot by slot, and which stops add the most.
--
--   Plan.Level() -> level it plans for       now, 5 levels on, or 60 (setting gear.planFor)
--   Plan.Build() -> { level, slots = { row, ... }, stops = { stop, ... }, share, total, pending }
--       row  = { slot, slotName, worn = { link, name, score } | nil, best = entry | nil,
--                state = "best" | "have" | "get" | "later" | "empty", gain = score, pct, stop }
--       stop = { key, name, what, items = { row, ... } best first, gain, worth (gain by how sure
--                it is: the order), share, later }
--       share = how much of the best gear's score you wear (0 to 1)
--   Plan.Go(stop)                            tracks everything a stop has for you and points the way
--
-- The best per slot is Best in Slot's (Best.lua): this lays the whole
-- character out and adds it up by where you would go.

local ADDON, ns = ...
local S, Gear, Best, Hunts = ns.S, ns.Gear, ns.Best, ns.Hunts
local Client = Gear.Client
local readable = S.Compat.Readable
local Plan = {}
ns.Plan = Plan

S.Defaults("gear", { planFor = 0 })

-- Two columns, as on the character panel; the weapons under them.
Plan.LEFT = { 1, 2, 3, 15, 5, 9, 16, 17 }
Plan.RIGHT = { 10, 6, 7, 8, 11, 12, 13, 14, 18 }

function Plan.Level()
	local level = Client.Level()
	local ahead = tonumber(S.Get("gear.planFor")) or 0
	return math.max(level, math.min(60, level + ahead))
end

local function zoneName(map)
	local f = map and C_Map and C_Map.GetMapInfo
	local ok, info = false, nil
	if f then ok, info = pcall(f, map) end
	return ok and type(info) == "table" and readable(info.name) or nil
end

local function plural(n, one, many) return ("%d %s"):format(n, n == 1 and one or many) end

-- Where an item's source sends you: a dungeon, a zone, a profession, or
-- nowhere in particular (world drops). -> key, name, kind
local function stopOf(source, here)
	if not source then return "none", "Unknown", "none" end
	if source.kind == "dungeon" then
		local d = S.Dungeons and S.Dungeons.Get(source.id)
		return "dungeon:" .. source.id, d and d.name or "A dungeon", "dungeon"
	elseif source.kind == "craft" then
		local P = S.Professions
		local p = P and P.BY_LINE and P.BY_LINE[source.line]
		return "craft:" .. source.line .. (source.mine and ":mine" or ""), (p and p.name or "Crafted") .. (source.mine and "" or " (Auction House or a crafter)"), "craft"
	elseif source.kind == "world" then
		return "world", "World drops (or the Auction House)", "world"
	end
	local map
	if source.kind == "quest" then
		local g = S.Quests.Giver(source.id, here)
		map = g and g.map
	else
		local n = S.Data.npcs[source.id]
		map = n and n[5] and (S.Quests.Nearest(n[5], here)) or nil
	end
	local name = zoneName(map)
	if not name then return source.kind, source.kind == "quest" and "Quests" or (source.kind == "vendor" and "Vendors" or "Monsters"), source.kind end
	return "zone:" .. map, name, "zone"
end

local KINDS = { quest = { "quest reward", "quest rewards" }, vendor = { "from a vendor", "from vendors" }, drop = { "monster drop", "monster drops" },
	dungeon = { "boss drop", "boss drops" }, craft = { "crafted piece", "crafted pieces" }, world = { "piece", "pieces" } }

-- What a stop has: "2 quest rewards, 1 from a vendor".
local function whatOf(items)
	local n, order = {}, {}
	for _, r in ipairs(items) do
		local k = r.best.source and r.best.source.kind or "world"
		if not n[k] then n[k] = 0 order[#order + 1] = k end
		n[k] = n[k] + 1
	end
	local out = {}
	for _, k in ipairs(order) do out[#out + 1] = plural(n[k], KINDS[k][1], KINDS[k][2]) end
	return table.concat(out, ", ")
end

-- Sure things first: a quest reward, a vendor or a craft is yours when you
-- go; a boss may drop something else, and a monster nearly always does.
-- Nobody has drop chances for Forever, so these are only for the order.
local LUCK = { quest = 1, vendor = 1, craft = 1, dungeon = 0.25, drop = 0.1, world = 0.05 }

local function wornIn(slot)
	local link = Client.Equipped(slot)
	if not link then return nil end
	local _, _, _, _, quality, name = Client.Info(link)
	return { link = link, id = tonumber(tostring(link):match("item:(%d+)")), name = name, quality = quality, score = Gear.Score(link) or 0 }
end

-- Rings, trinkets and one-handers go in either of two slots: the best pair
-- is set against what you wear so that a piece you wear stays where it is,
-- and the better of the rest replaces the weaker piece you wear.
local function pairUp(best, worn, a, b)
	local x, y = best[a], best[b]
	if not (x and y) then
		-- One known: it goes against the slot that has it, else the weaker one.
		local one = x or y
		if not one then return end
		local wa, wb = worn[a], worn[b]
		local to = a
		if wb and wb.id == one.id then to = b
		elseif wa and wa.id == one.id then to = a
		elseif (wb and wb.score or 0) < (wa and wa.score or 0) then to = b end
		best[a], best[b] = nil, nil
		best[to] = one
		return
	end
	local wa, wb = worn[a] or { score = 0 }, worn[b] or { score = 0 }
	if x.id == wa.id or y.id == wb.id then return end
	if x.id == wb.id or y.id == wa.id or wa.score > wb.score then best[a], best[b] = y, x end
end

function Plan.Build()
	local level = Client.Level()
	local at = Plan.Level()
	local list, pending = Best.ListFor(at)
	local best, worn = {}, {}
	for _, e in ipairs(list) do best[e.slot] = e end
	for _, slot in ipairs(Best.ORDER) do worn[slot] = wornIn(slot) end
	pairUp(best, worn, 11, 12)
	pairUp(best, worn, 13, 14)
	local two = best[16] and best[16].slotName == "Two-hand"
	if not two and best[16] and best[17] and best[17].equipLoc == "INVTYPE_WEAPON" then pairUp(best, worn, 16, 17) end

	-- The hands count together: a two-hander against both, or two pieces
	-- against the two-hander you hold.
	local wornHands = (worn[16] and worn[16].score or 0) + (worn[17] and worn[17].score or 0)
	local bestHands = (best[16] and best[16].score or 0) + (best[17] and best[17].score or 0)
	local handsGain = math.max(0, bestHands - wornHands)

	local out = { level = at, slots = {}, stops = {}, pending = pending or 0 }
	local have, top = 0, 0
	local bySlot = {}
	for _, slot in ipairs(Best.ORDER) do
		local w, e = worn[slot], best[slot]
		local against = w and w.score or 0
		local row = { slot = slot, slotName = Gear.SLOT_NAMES[slot], worn = w, best = e }
		if e then
			local gain = e.score - against
			if slot == 16 and two then
				gain, against = handsGain, wornHands
				row.slotName = "Two-hand"
			elseif (slot == 16 or slot == 17) and handsGain == 0 then
				gain = 0 -- what you hold now is worth more together
			end
			row.gain = math.max(0, gain)
			row.pct = against > 0 and row.gain / against * 100 or nil
			if w and w.id == e.id or row.gain <= 0 then row.state, row.gain = "best", 0
			elseif Best.Have(e.id) then row.state = "have"
			elseif (e.minLevel or 0) > level then row.state = "later"
			else row.state = "get" end
			if slot ~= 16 and slot ~= 17 then top = top + math.max(against, e.score) end
		elseif w then
			-- Nothing better known. An off hand gives way to a two-hander.
			row.state = "best"
			if slot == 17 and two and handsGain > 0 then row.state, row.gives = "gives", true end
			if slot ~= 16 and slot ~= 17 then top = top + against end
		else
			row.state = "empty"
			if slot == 17 and (two or (worn[16] and handsGain == 0)) then row.state = "none" end
		end
		if slot ~= 16 and slot ~= 17 then have = have + (w and w.score or 0) end
		out.slots[#out.slots + 1] = row
		bySlot[slot] = row
	end
	have, top = have + wornHands, top + math.max(wornHands, bestHands)
	-- Two pieces instead of a two-hander: neither is worth it alone.
	if not two and worn[16] and not worn[17] and handsGain > 0 and best[17] and best[16] and best[16].score < worn[16].score then
		bySlot[16].state, bySlot[16].gain, bySlot[16].together = Best.Have(best[16].id) and "have" or ((best[16].minLevel or 0) > level and "later" or "get"), handsGain / 2, true
		bySlot[17].gain, bySlot[17].together = handsGain / 2, true
		bySlot[16].pct = handsGain / wornHands * 100
		bySlot[17].pct = bySlot[16].pct
	end
	out.total, out.share = top, top > 0 and have / top or 0

	-- Where to go: everything to get, by stop.
	local here
	if S.Compat.PlayerMapPosition then
		local map, x, y = S.Compat.PlayerMapPosition()
		if map and x and y then here = { map = map, x = x, y = y } end
	end
	local stops = {}
	for _, r in ipairs(out.slots) do
		if (r.state == "get" or r.state == "later") and r.gain > 0 then
			local k, name, kind = stopOf(r.best.source, here)
			local s = stops[k]
			if not s then
				s = { key = k, name = name, kind = kind, items = {}, gain = 0, worth = 0, later = true }
				stops[k] = s
				out.stops[#out.stops + 1] = s
			end
			s.items[#s.items + 1] = r
			s.gain = s.gain + r.gain
			s.worth = s.worth + r.gain * (LUCK[r.best.source and r.best.source.kind or "world"] or 0.05)
			if r.state == "get" then s.later = false end
			r.stop = s
		end
	end
	for _, s in ipairs(out.stops) do
		table.sort(s.items, function(a, b) if a.gain ~= b.gain then return a.gain > b.gain end return a.slot < b.slot end)
		s.share = have > 0 and s.gain / have or nil
		s.what = whatOf(s.items)
	end
	table.sort(out.stops, function(a, b)
		if a.later ~= b.later then return b.later end
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.key < b.key
	end)
	return out
end

-- Track everything a stop has for you, and point the way to the first of it
-- that has a place. -> true when it points somewhere
function Plan.Go(stop)
	local first
	for _, r in ipairs(stop.items) do
		Hunts.Track({ id = r.best.id, name = r.best.name, slot = r.slot, source = r.best.source }, true)
	end
	for _, r in ipairs(stop.items) do
		if Best.Chase(r.best) then first = r break end
	end
	local n = #stop.items
	local where = first and (ns.Pathwise() and ": the arrow leads there" or ": a pin on your map shows where") or ""
	S.Print(("tracking %s from %s%s."):format(plural(n, "piece", "pieces"), stop.name, where))
	return first ~= nil
end
