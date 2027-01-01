-- What is worth running: the dungeons and raids around your level, by what
-- they can do for you.
--
--   L.Gain(item) -> { delta, pct, slot, empty, soon } | nil   from Pathwise Gear: how much better than what you wear
--   L.Worth(level) -> { row, ... }, waiting
--       row = { inst, value, items = { { item, encounter, gain, wished }, ... } best first,
--               upgrades, wishes, best (a gain), quests (yours there, with Pathwise) }
--       waiting = items the game has not loaded yet (the list settles as they come)
--   L.OnRoll(rollId) -> text | nil           an item up for a roll that you want: what to say about it
--
-- `value` is what one full run is worth on average if each boss drops one of
-- its items, each as likely as the next: nobody has drop chances for Forever.
-- The gain is Pathwise Gear's score for your spec; an item on your wishlist
-- counts as a good upgrade even when Gear does not see one. Without Pathwise
-- Gear the wishlist alone decides.

local ADDON, ns = ...
local L = ns.Loot
local readable = ns.Readable

ns.Defaults("loot", { rolls = true })

local SOON = 2 -- levels ahead an item still counts
local BELOW, ABOVE = 1, 3 -- a dungeon counts from a level under its range to three over it

local function gear()
	local own = _G.PathwiseGear
	local G = (type(own) == "table" and own.Gear) or (_G.Pathwise and _G.Pathwise.Gear) or nil
	return G and G.Compare and G or nil
end

-- Items asked for that never come (the server has none) stop counting as
-- on their way after a while.
local PATIENCE = 20 -- seconds
local since = {} -- [item id] = when it was first missing
local function coming(id)
	local now = GetTime and GetTime() or 0
	since[id] = since[id] or now
	return now - since[id] < PATIENCE
end

local gains = {} -- [item id] = gain or false, while the gear you wear stays the same
local function forget() gains = {} end
L.ForgetGains = forget
for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE" }) do
	ns.RegisterEvent(e, function() forget() ns.Fire("WORTH_CHANGED") end)
end

function L.Gain(item)
	if not ns.Get("loot.gear") then return nil end
	local known = gains[item.id]
	if known ~= nil then return known or nil end
	if L.Fits(item) == false then return nil end
	local G = gear()
	if not (G and item.cached) then return nil end
	local ok, r = pcall(G.Compare, item.link)
	local out = false
	if ok and type(r) == "table" and r.usable and not r.equipped and (r.delta or 0) > 0 then
		local lv = tonumber(readable(UnitLevel("player"))) or 1
		local need = item.level or r.minLevel or 0
		if need <= lv + SOON then
			out = { delta = r.delta, pct = r.pct, slot = G.SLOT_NAMES and G.SLOT_NAMES[r.slot] or item.slot, empty = r.empty, soon = need > lv and need or nil }
		end
	end
	gains[item.id] = out
	return out or nil
end

-- Your open quests inside, when Pathwise is there to say so.
local areaOf
local function questsIn(inst)
	local S = _G.Pathwise and _G.Pathwise.Suite
	local Dg = S and S.Dungeons
	if not (Dg and Dg.All and Dg.Quests) then return 0 end
	if not areaOf then
		areaOf = {}
		local ok, all = pcall(Dg.All)
		for _, d in ipairs(ok and all or {}) do areaOf[d.name] = d.id end
	end
	local id = areaOf[inst.name]
	local ok, list = pcall(Dg.Quests, id)
	local n = 0
	for _, q in ipairs(id and ok and list or {}) do
		if q.status == "now" or q.status == "log" or q.status == "ready" then n = n + 1 end
	end
	return n
end

-- Inside a capital: the other side does not get in for a normal run.
local CAPITAL = { [389] = "Horde", [34] = "Alliance" } -- Ragefire Chasm (Orgrimmar), The Stockade (Stormwind)

local function fits(inst, level)
	if not inst.levels then return false end
	local side = CAPITAL[inst.map]
	local mine = side and UnitFactionGroup and readable((UnitFactionGroup("player")))
	if mine and mine ~= side then return false end
	return level >= inst.levels[1] - BELOW and level <= inst.levels[2] + ABOVE
end

function L.Worth(level)
	level = level or tonumber(readable(UnitLevel("player"))) or 1
	local out, waiting = {}, 0
	-- What an average upgrade gives, for the wished items Gear gives no gain.
	local sum, n = 0, 0
	for _, inst in ipairs(L.Instances()) do
		if fits(inst, level) then
			local row = { inst = inst, value = 0, items = {}, upgrades = 0, wishes = 0, quests = questsIn(inst), bosses = {} }
			local seen = {}
			for _, eid in ipairs(inst.encounters) do
				local e = L.Encounter(eid)
				local list = e and e.loot or {}
				local gain = 0
				for _, entry in ipairs(list) do
					local wished = L.Wished(entry.id)
					local it = L.Item(entry.id)
					if L.Usable(it) and L.Kind(it) ~= "other" or wished then
						if not it.cached and coming(entry.id) then waiting = waiting + 1 end
						local g = L.Gain(it)
						if g then gain = gain + g.delta sum, n = sum + g.delta, n + 1 end
						if (g or wished) and not seen[entry.id] then
							seen[entry.id] = true
							row.items[#row.items + 1] = { item = entry.id, encounter = eid, gain = g, wished = wished }
							if g then row.upgrades = row.upgrades + 1 end
							if wished then row.wishes = row.wishes + 1 end
							if g and (not row.best or g.delta > row.best.delta) then row.best = g end
						end
						if wished then row.bosses[#row.bosses + 1] = #list end
					end
				end
				if #list > 0 then row.value = row.value + gain / #list end
			end
			-- The rares: only what you wished for, since one may not be up.
			local others = L.Encounter(L.OthersId(inst.map))
			for _, entry in ipairs(others and others.loot or {}) do
				if L.Wished(entry.id) and not seen[entry.id] then
					seen[entry.id] = true
					row.items[#row.items + 1] = { item = entry.id, encounter = others.id, gain = L.Gain(L.Item(entry.id)), wished = true }
					row.wishes = row.wishes + 1
					row.bosses[#row.bosses + 1] = #others.loot
				end
			end
			table.sort(row.items, function(a, b)
				if a.wished ~= b.wished then return a.wished end
				local x, y = a.gain and a.gain.delta or 0, b.gain and b.gain.delta or 0
				if x ~= y then return x > y end
				return a.item < b.item
			end)
			out[#out + 1] = row
		end
	end
	local typical = n > 0 and sum / n or 1
	for _, row in ipairs(out) do
		for _, size in ipairs(row.bosses) do row.value = row.value + 2 * typical / math.max(1, size) end
		row.bosses = nil
	end
	table.sort(out, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		if a.quests ~= b.quests then return a.quests > b.quests end
		local x, y = a.inst.levels[1], b.inst.levels[1]
		if x ~= y then return x < y end
		return a.inst.map < b.inst.map
	end)
	return out, waiting
end

---------------------------------------------------------------------------
-- An item you want is up for a roll
---------------------------------------------------------------------------

-- The item of a roll: from the tooltip's data (TooltipInfoDocumentation.lua),
-- else the older function. -> item id, link
local function rolled(rollId)
	local TI = C_TooltipInfo
	if TI and TI.GetLootRollItem then
		local ok, data = pcall(TI.GetLootRollItem, rollId)
		if ok and type(data) == "table" then
			local link, id = readable(data.hyperlink), readable(data.id)
			id = tonumber(id) or (type(link) == "string" and tonumber(link:match("item:(%d+)"))) or nil
			if id then return id, type(link) == "string" and link or nil end
		end
	end
	if GetLootRollItemLink then
		local ok, link = pcall(GetLootRollItemLink, rollId)
		link = ok and readable(link)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
		if id then return id, link end
	end
	return nil
end

function L.OnRoll(rollId)
	if not ns.Get("loot.rolls") then return nil end
	local id, link = rolled(rollId)
	if not id then return nil end
	local it = L.Item(id)
	local g = L.Gain(it)
	local wished = L.Wished(id)
	if not (g or wished) then return nil end
	local why = {}
	if wished then why[1] = "on your wishlist" end
	if g then
		local slot = g.slot and (" (" .. g.slot .. ")") or ""
		why[#why + 1] = (g.empty and "fills an empty slot" or (g.pct and ("an upgrade, +%.1f%%"):format(g.pct) or "an upgrade")) .. slot
	end
	return ("%s is up for a roll: %s."):format(link or it.link, table.concat(why, ", "))
end
ns.RegisterEvent("START_LOOT_ROLL", function(_, rollId)
	local text = L.OnRoll(rollId)
	if text then ns.Print(text) end
end)
