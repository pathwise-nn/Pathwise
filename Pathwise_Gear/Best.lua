-- Pathwise Gear's Best in Slot (Level): the best gear for my level, slot by slot, and where to get
-- it, so a player can chase what they are missing.
--
--   Best.List() -> { { slot, name, id, link, score, pct, have, source, place, worn, beaten }, ... }, pending
--     (beaten: what you wear there, `worn`, is as good or better already)
--   Best.Chase(entry)   point the arrow at where the item comes from
--
-- Which items: Pathwise's data (tools/data/build.lua, "gear"): every weapon
-- and armour piece QuestieDB's Forever data knows a source for (quest
-- reward, monster drop, vendor), with its required level. Stats, slot and
-- quality come from the game client (C_Item), so they are Forever's own;
-- items the client has not loaded yet are asked for
-- (C_Item.RequestLoadItemDataByID) and the list fills in as they arrive.
-- Scores are the same as everywhere in Pathwise Gear: the spec's weights.
-- Nothing is taken from any BiS site: the list is worked out in game.

local ADDON, ns = ...
local S, Gear, W = ns.S, ns.Gear, ns.Weights
local Client = Gear.Client
local Best = {}
ns.Best = Best
if _G.Pathwise then _G.Pathwise.GearBest = Best end -- for the suite's other addons (Pathwise Bags)
local readable = S.Compat.Readable

S.Defaults("gear", {
	bisAhead = 0, bisRaids = false,
	bisCrafted = "all", -- "all" (anyone's crafts: the Auction House), "mine" (my professions), "off"
	bisSod = true, -- Season of Discovery recipes (in the client; some found in Forever)
})

-- Data layout (tools/data/build.lua): gear[id] = { requiredLevel, itemLevel,
-- class, subClass, rewardQuests, dropNpcs, vendors, worldDrop, dungeon,
-- craft = { skillLine, skill, spell, recipeItem, sod, bindsOnPickup } }
local REQ, CLASS, SUB, QUESTS, DROPS, VENDORS, WORLD, DUNGEON, CRAFT = 1, 3, 4, 5, 6, 7, 8, 9, 10
local DUAL_WIELD = 674

-- The slots of the list, in the character frame's order.
local ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
Best.ORDER = ORDER

local function data() return (S.Data and S.Data.gear) or {} end

-- The data: Pathwise's, or Gear's own copy (Data/Gear.lua) without it.
function Best.Available()
	return S.Data ~= nil and S.Data.gear ~= nil and S.Quests ~= nil and S.Quests.Player ~= nil
end

-- Cheap checks from the data alone, before asking the client: level, and
-- armour or weapon type this class can never use.
local function mayUse(g, class, maxLevel)
	if (g[REQ] or 0) > maxLevel then return false end
	local wear = W.WEAR[class]
	if not wear then return true end
	if g[CLASS] == 4 then
		local sub = g[SUB]
		if sub == 6 then return wear.shield and true or false end
		if sub and sub >= 1 and sub <= 4 then return sub <= (wear.at40 or wear.armor) end
		if sub and sub >= 7 and sub <= 9 then return wear.relic == sub end
		return true
	elseif g[CLASS] == 2 then
		return wear.weapons[g[SUB]] and true or false
	end
	return true
end

local SIDE = { Horde = "H", Alliance = "A" }

-- Can this character get it? A quest reward needs a quest this race and
-- class may take, from a giver of its side, not done or closed already.
-- A vendor of the other side does not count.
local function sources(g, p)
	local Q, D = S.Quests, S.Data
	local side = SIDE[p.faction]
	local out = {}
	for _, q in ipairs(g[QUESTS] or {}) do
		if Q and Q.Get(q) and Q.ForPlayer(q, p) and not Q.Closed(q) then
			local giver = Q.Get(q)[7]
			local npc = giver and D.npcs[giver[1]]
			local gs = npc and npc[4]
			if not gs or gs == "AH" or not side or gs == side then
				out[#out + 1] = { kind = "quest", id = q, done = Q.Done(q) }
			end
		end
	end
	if g[DUNGEON] then out[#out + 1] = { kind = "dungeon", id = g[DUNGEON], npc = g[DROPS] and g[DROPS][1] }
	elseif g[DROPS] then out[#out + 1] = { kind = "drop", id = g[DROPS][1] } end
	for _, v in ipairs(g[VENDORS] or {}) do
		local npc = D.npcs[v]
		local vs = npc and npc[4]
		if not vs or vs == "AH" or not side or vs == side then out[#out + 1] = { kind = "vendor", id = v } break end
	end
	if g[WORLD] then out[#out + 1] = { kind = "world" } end
	-- Crafted: by you (your profession), else by anyone (the Auction House,
	-- unless it binds on pickup). Your own craft goes first.
	local c = g[CRAFT]
	local crafted = S.Get("gear.bisCrafted") or "all"
	if c and crafted ~= "off" and (S.Get("gear.bisSod") or not c[5]) then
		local rank = p.professions and p.professions[c[1]]
		local s = { kind = "craft", line = c[1], skill = c[2], spell = c[3], recipeItem = c[4], sod = c[5], bop = c[6], mine = rank ~= nil, rank = rank }
		if s.mine then table.insert(out, 1, s)
		elseif crafted == "all" and not s.bop then out[#out + 1] = s end
	end
	-- A quest done already gave its reward (or another one): only other ways count.
	local open = {}
	for _, s in ipairs(out) do if not s.done then open[#open + 1] = s end end
	return open
end

-- The character's professions: { [skillLine] = rank }.
local function professions()
	local out = {}
	local P = S.Professions
	for _, k in ipairs(P and P.Known and P.Known() or {}) do out[k.prof.line] = k.rank end
	return out
end

local function professionName(line)
	local P = S.Professions
	local p = P and P.BY_LINE and P.BY_LINE[line]
	return p and p.name or ("Profession " .. tostring(line))
end

-- The recipe item's name (the client's, else Pathwise's data).
local function recipeName(id)
	if not id then return nil end
	local I = C_Item
	if I and I.GetItemNameByID then
		local ok, n = pcall(I.GetItemNameByID, id)
		n = ok and readable(n)
		if n then return n end
	end
	local it = S.Data.items and S.Data.items[id]
	return it and it[1] or nil
end

-- Where a recipe item comes from: a vendor first, else a monster that drops it.
-- -> { kind = "vendor" | "drop", npc } or nil
local function recipePlace(id)
	local it = id and S.Data.items and S.Data.items[id]
	if not it then return nil end
	if it[4] and it[4][1] then return { kind = "vendor", npc = it[4][1] } end
	if it[2] and it[2][1] then return { kind = "drop", npc = it[2][1] } end
	return nil
end
Best.RecipePlace = recipePlace

-- Do I know this recipe? From the profession window as last read (Pathwise
-- reads it when it opens), else unknown (nil).
local function knowsRecipe(line, spell)
	local P = S.Professions
	local list = P and P.Recipes and P.Recipes(line)
	local r = list and list[spell]
	if r then return r.learned and true or false end
	return nil
end

local function npcName(id) local n = S.Data.npcs[id] return n and n[1] end

-- "Quest: Name", "Dungeon: Name (Boss)", "Drop: Monster", "Vendor: Name", "World drop".
function Best.SourceText(s)
	if not s then return "Unknown source" end
	if s.kind == "quest" then return "Quest: " .. S.Quests.Name(s.id) end
	if s.kind == "dungeon" then
		local d = S.Dungeons and S.Dungeons.Get(s.id)
		local boss = s.npc and npcName(s.npc)
		return "Dungeon: " .. (d and d.name or "?") .. (boss and (" (" .. boss .. ")") or "")
	end
	if s.kind == "drop" then return "Drop: " .. (npcName(s.id) or "a monster") end
	if s.kind == "vendor" then return "Vendor: " .. (npcName(s.id) or "a vendor") end
	if s.kind == "craft" then
		local prof = ("%s %d"):format(professionName(s.line), s.skill or 1)
		local text
		if s.mine then
			local known = knowsRecipe(s.line, s.spell)
			if known then text = ("Craft it: %s (you know it)"):format(prof)
			elseif (s.rank or 0) >= (s.skill or 1) then text = ("Craft it: %s (your skill is enough)"):format(prof)
			else text = ("Craft it at %s (you have %d)"):format(prof, s.rank or 0) end
		else
			text = ("Crafted: %s (Auction House or a crafter)"):format(prof)
		end
		local place = recipePlace(s.recipeItem)
		if s.mine and s.recipeItem and knowsRecipe(s.line, s.spell) ~= true then
			local rn = recipeName(s.recipeItem) or "its recipe"
			if place then text = text .. ("  ·  %s from %s"):format(rn, npcName(place.npc) or (place.kind == "vendor" and "a vendor" or "a monster"))
			else text = text .. "  ·  needs " .. rn end
		end
		if s.sod then text = text .. "  ·  Season of Discovery recipe: found in Forever, not confirmed" end
		return text
	end
	return "World drop (random monsters)"
end

-- Point the arrow at the source: the quest giver, the dungeon's entrance,
-- the monster or the vendor (nearest spawn). -> true when it could.
function Best.Chase(entry)
	local s = entry and entry.source
	if not (s and Best.Available()) then return false end
	if s.kind == "dungeon" then return S.Dungeons.GuideTo(s.id) end
	local Q = S.Quests
	local here
	do
		if S.Compat.PlayerMapPosition then
			local map, x, y = S.Compat.PlayerMapPosition()
			if map and x and y then here = { map = map, x = x, y = y } end
		end
	end
	if s.kind == "quest" then
		local p = Q.Giver(s.id, here)
		return p and S.SetWaypoint(p.map, p.x, p.y, Q.Name(s.id) .. " (" .. tostring(p.name) .. ")") or false
	end
	-- A craft: to the recipe's vendor or the monster that drops it, when you
	-- do not know the recipe yet.
	if s.kind == "craft" then
		local place = s.mine and knowsRecipe(s.line, s.spell) ~= true and recipePlace(s.recipeItem)
		if not place then return false end
		s = { kind = place.kind, id = place.npc }
	end
	if s.kind == "drop" or s.kind == "vendor" then
		local n = S.Data.npcs[s.id]
		if not n then return false end
		local map, x, y = Q.Nearest(n[5], here)
		return map and S.SetWaypoint(map, x, y, n[1] .. " · " .. (entry.name or "")) or false
	end
	return false
end

---------------------------------------------------------------------------
-- Loading items from the client
---------------------------------------------------------------------------

local requested = {}
local function cached(id)
	local I = C_Item
	if I and I.IsItemDataCachedByID then
		local ok, yes = pcall(I.IsItemDataCachedByID, id)
		if ok then return readable(yes) and true or false end
	end
	return Client.Info("item:" .. id) ~= nil
end

-- Asks once. -> still on its way? (After a while it is not: the server has
-- nothing on some items, and "Loading" would never end.)
local PATIENCE = 60 -- seconds
local function request(id)
	local now = GetTime and GetTime() or 0
	if requested[id] then return now - requested[id] < PATIENCE end
	requested[id] = now
	local I = C_Item
	if I and I.RequestLoadItemDataByID then pcall(I.RequestLoadItemDataByID, id) end
	return true
end

local function have(id)
	local I = C_Item
	local f = I and I.GetItemCount
	if not f then return false end
	local ok, n = pcall(f, id, true)
	return ok and (readable(n) or 0) > 0
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

-- Every item is looked at once and kept, by the level it needs: a list for
-- any level is then a walk over what is kept. Cleared when what it depends
-- on changes; an item arriving from the game only fills its own place.
local kept = {} -- key -> { lists = { [level] = list }, pools = { [level] = { entries, waiting } }, player, dual, raids }
local ids -- the level it needs -> its item ids (the data's)
local lastKey, lastKeyAt

function Best.Clear() kept, ids, lastKey = {}, nil, nil end

-- What the lists depend on: class, level, spec or scale, professions, settings.
local function key()
	local now = GetTime and GetTime() or 0
	if lastKey and now - lastKeyAt < 1 then return lastKey end
	local class = Client.Class()
	local _, name, from = Gear.Weights()
	local profs = {}
	for line, rank in pairs(professions()) do profs[#profs + 1] = line .. "=" .. rank end
	table.sort(profs)
	lastKey = table.concat({ tostring(class), Client.Level(), tostring(name), tostring(from),
		tostring(S.Get("gear.bisRaids")), tostring(S.Get("gear.bisCrafted")), tostring(S.Get("gear.bisSod")),
		table.concat(profs, ","), tostring(Client.Knows(DUAL_WIELD)) }, "|")
	lastKeyAt = now
	return lastKey
end

local function keep()
	local k = key()
	local c = kept[k]
	if not c then
		local p = S.Quests.Player()
		p.professions = professions()
		c = { lists = {}, pools = {}, player = p, class = Client.Class(), dual = Client.Knows(DUAL_WIELD), raids = S.Get("gear.bisRaids"), hidden = Best.HiddenSet() }
		kept[k] = c
	end
	return c
end

local function idsFor(level)
	if not ids then
		ids = {}
		for id, g in pairs(data()) do
			local at = g[REQ] or 0
			ids[at] = ids[at] or {}
			ids[at][#ids[at] + 1] = id
		end
	end
	return ids[level]
end

-- One item for this character, the level aside. -> entry or nil (never)
local function look(id, src)
	local link = "item:" .. id
	local equipLoc, _, _, minLevel, quality, name = Client.Info(link)
	local slots = equipLoc and Gear.SLOTS[equipLoc]
	if not (slots and Gear.Usable(link, 60)) then return nil end
	local from = minLevel or 0
	if from < 40 and not Gear.Usable(link, 39) then from = 40 end -- mail or plate, learned at 40
	return { id = id, link = link, name = name, quality = quality, minLevel = minLevel, from = from,
		source = src[1], sources = src, equipLoc = equipLoc, slots = slots, scores = {} }
end

-- The items that need this level: looked at once, the ones still on their way
-- from the game again each time. -> { entries }, how many are on their way
local function poolAt(c, level)
	local pool = c.pools[level]
	if not pool then
		pool = { entries = {}, waiting = {} }
		c.pools[level] = pool
		for _, id in ipairs(idsFor(level) or {}) do
			local g = data()[id]
			local dungeon = g[DUNGEON] and S.Dungeons and S.Dungeons.Get(g[DUNGEON])
			if not c.hidden[id] and mayUse(g, c.class, 60) and (c.raids or not (dungeon and dungeon.raid)) then
				local src = sources(g, c.player)
				if #src > 0 then
					if cached(id) then pool.entries[#pool.entries + 1] = look(id, src) else pool.waiting[id] = src end
				end
			end
		end
	end
	local pending = 0
	for id, src in pairs(pool.waiting) do
		if cached(id) then
			pool.entries[#pool.entries + 1] = look(id, src)
			pool.waiting[id] = nil
		elseif request(id) then pending = pending + 1 end
	end
	return pool.entries, pending
end

-- Its score with the weights for that level (one set to 59, one at 60).
local function scoreAt(e, level)
	local set = level >= W.MAX_LEVEL and 2 or 1
	if not e.scores[set] then e.scores[set] = Gear.Score(e.link, level) or 0 end
	return e.scores[set]
end

-- The list for the player's level (and the levels ahead they chose to see).
function Best.List()
	local list, pending = Best.ListFor(Client.Level() + (S.Get("gear.bisAhead") or 0))
	-- Bags change all the time: whether you have it is looked at each time.
	for _, e in ipairs(list) do e.have = e.wearing or have(e.id) end
	return list, pending
end

-- Once nothing more will come, a page that says "Loading" is told so.
local recheck = false
local function recheckLater()
	if recheck or not (C_Timer and C_Timer.After) then return end
	recheck = true
	C_Timer.After(PATIENCE + 1, function()
		recheck = false
		for _, c in pairs(kept) do c.lists = {} end
		S.Fire("GEAR_BEST_UPDATED")
	end)
end

-- What fits each slot up to a level. -> { [slot] = { entries } }, { two-handers }, pending
local function gather(c, maxLevel)
	local bySlot, twoHands, pending = {}, {}, 0
	for level = 0, maxLevel do
		local entries, n = poolAt(c, level)
		pending = pending + n
		for _, e in ipairs(entries) do
			if e.from <= maxLevel and scoreAt(e, maxLevel) > 0 then
				if e.equipLoc == "INVTYPE_2HWEAPON" then
					twoHands[#twoHands + 1] = e
				else
					for _, slot in ipairs(e.slots) do
						if not (slot == 17 and e.equipLoc == "INVTYPE_WEAPON" and not c.dual) then
							local t = bySlot[slot]
							if not t then t = {} bySlot[slot] = t end
							t[#t + 1] = e
						end
					end
				end
			end
		end
	end
	return bySlot, twoHands, pending
end

-- Rings, trinkets and one-handers go in either of two slots: the best pair
-- is set against what you wear so that a piece you wear stays where it is,
-- and the better of the rest replaces the weaker piece you wear.
-- best, worn: [slot] = { id, score }; best is changed in place.
function Best.PairUp(best, worn, a, b)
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

-- What you wear in a slot, scored for a level. -> { link, id, name, quality, score } or nil
function Best.Worn(slot, level)
	local link = Client.Equipped(slot)
	if not link then return nil end
	local _, _, _, _, quality, name = Client.Info(link)
	return { link = link, id = tonumber(tostring(link):match("item:(%d+)")), name = name, quality = quality, score = Gear.Score(link, level) or 0 }
end

-- Each of the list's pieces against what you wear: pct (nil: nothing there),
-- wearing, worn, and beaten when what you wear is as good or better.
local function against(list, level)
	local best, worn = {}, {}
	for _, e in ipairs(list) do best[e.slot] = e end
	for _, slot in ipairs(ORDER) do worn[slot] = Best.Worn(slot, level) end
	local mh, oh = best[16], best[17]
	local two = mh and mh.slotName == "Two-hand"
	Best.PairUp(best, worn, 11, 12)
	Best.PairUp(best, worn, 13, 14)
	if not two and oh and oh.equipLoc == "INVTYPE_WEAPON" then Best.PairUp(best, worn, 16, 17) end
	for slot, e in pairs(best) do
		local w = worn[slot]
		e.worn, e.wearing = w, w ~= nil and w.id == e.id
		local mine, theirs = w and w.score or 0, e.score
		if e == mh and two then mine = mine + (worn[17] and worn[17].score or 0) end
		-- Two pieces against the two-hander you hold: together.
		local pair = not two and mh and oh and (slot == 16 or slot == 17) and worn[16] and not worn[17] and Client.Info(worn[16].link) == "INVTYPE_2HWEAPON"
		if pair then
			mine, theirs = worn[16].score, mh.score + oh.score
			e.worn = worn[16]
		end
		e.pct = mine > 0 and (theirs - mine) / mine * 100 or nil
		e.beaten = not e.wearing and mine > 0 and theirs <= mine
	end
end

-- The best per slot among the items this character can get up to maxLevel.
function Best.ListFor(maxLevel)
	if not Best.Available() then return {}, 0 end
	local c = keep()
	if c.lists[maxLevel] then return c.lists[maxLevel][1], c.lists[maxLevel][2] end
	local bySlot, twoHands, pending = gather(c, maxLevel)
	if pending > 0 then recheckLater() end
	local used = {}
	local function top(list)
		local best, score
		for _, e in ipairs(list or {}) do
			local s = scoreAt(e, maxLevel)
			if not used[e.id] and (not best or s > score or (s == score and e.id < best.id)) then best, score = e, s end
		end
		return best
	end
	local function take(slot)
		local e = top(bySlot[slot])
		if e then used[e.id] = true end
		return e
	end
	local function score(e) return e and scoreAt(e, maxLevel) or 0 end
	local twoHand = top(twoHands)
	local out, noOffHand = {}, false
	for _, slot in ipairs(ORDER) do
		local e
		if slot == 16 then
			local mh = take(16)
			-- A two-hander when it beats the best one-hander and off hand together.
			if twoHand and score(twoHand) >= score(mh) + score(top(bySlot[17])) then
				if mh then used[mh.id] = nil end
				e, noOffHand = twoHand, true
			else
				e = mh
			end
		elseif slot ~= 17 or not noOffHand then
			e = take(slot)
		end
		if e then
			local two = slot == 16 and e.equipLoc == "INVTYPE_2HWEAPON"
			out[#out + 1] = {
				slot = slot, slotName = two and "Two-hand" or Gear.SLOT_NAMES[slot],
				id = e.id, link = e.link, name = e.name, quality = e.quality, score = score(e), minLevel = e.minLevel, from = e.from,
				source = e.source, sources = e.sources, equipLoc = e.equipLoc,
			}
		end
	end
	against(out, maxLevel)
	for _, e in ipairs(out) do e.have = e.wearing or have(e.id) end
	c.lists[maxLevel] = { out, pending, bySlot, twoHands }
	return out, pending
end

-- Items you said are not for you (Hunts: "Hide it"): left out of every list.
function Best.HiddenSet()
	local d = ns.CharData and ns.CharData("hunts")
	return d and type(d.hidden) == "table" and d.hidden or {}
end

-- The best you can get for one slot, ranked: up to n (10) at your level
-- (and the levels ahead you chose to see). The main hand lists two-handers
-- too, set against your main and off hand together.
-- -> { { rank, slot, slotName, id, link, name, quality, score, minLevel,
--        source, sources, pct, have, wearing }, ... }, pending
function Best.Ranked(slot, n)
	n = n or 10
	local maxLevel = Client.Level() + (S.Get("gear.bisAhead") or 0)
	local _, pending = Best.ListFor(maxLevel)
	local cache = Best.Available() and keep().lists[maxLevel]
	if not cache then return {}, pending end
	local pool = {}
	for _, e in ipairs(cache[3][slot] or {}) do pool[#pool + 1] = e end
	if slot == 16 then for _, e in ipairs(cache[4]) do pool[#pool + 1] = e end end
	local function score(e) return scoreAt(e, maxLevel) end
	table.sort(pool, function(a, b) if score(a) ~= score(b) then return score(a) > score(b) end return a.id < b.id end)
	local equipped = Client.Equipped(slot)
	local wornId = equipped and tonumber(tostring(equipped):match("item:(%d+)"))
	local worn = equipped and Gear.Score(equipped, maxLevel) or 0
	local off = slot == 16 and Client.Equipped(17)
	local wornBoth = worn + (off and Gear.Score(off, maxLevel) or 0)
	local out = {}
	for _, e in ipairs(pool) do
		if #out >= n then break end
		local two = e.equipLoc == "INVTYPE_2HWEAPON"
		local against = two and wornBoth or worn
		out[#out + 1] = {
			rank = #out + 1, slot = slot, slotName = two and "Two-hand" or Gear.SLOT_NAMES[slot],
			id = e.id, link = e.link, name = e.name, quality = e.quality, score = score(e), minLevel = e.minLevel,
			source = e.source, sources = e.sources, wearing = wornId == e.id,
			have = wornId == e.id or have(e.id),
			pct = against > 0 and ((score(e) - against) / against * 100) or nil,
		}
	end
	return out, pending
end

-- One item as a list entry, wherever it ranks: its name and where it comes
-- from now (for a hunt). -> entry or nil when no source is left.
function Best.Entry(id)
	local g = id and data()[id]
	if not (g and Best.Available()) then return nil end
	local p = S.Quests.Player()
	p.professions = professions()
	local src = sources(g, p)
	local _, _, _, minLevel, quality, name = Client.Info("item:" .. id)
	return { id = id, link = "item:" .. id, name = name, quality = quality, minLevel = minLevel or g[REQ],
		source = src[1], sources = src, have = have(id) }
end
Best.Have = have

-- Is item `id` the best for its slot, at the player's level or at the level
-- it needs when that is higher ("for your level and up")?
-- -> level it is best for, slot name; or nil (also when what you wear beats it).
function Best.IsBest(id)
	local g = id and data()[id]
	if not g or not mayUse(g, Client.Class(), 60) then return nil end
	local level = Client.Level()
	local at = math.max(level, g[REQ] or 0)
	if at > 60 then return nil end
	for _, e in ipairs((Best.ListFor(at))) do
		if e.id == id and not e.beaten then return at, e.slotName end
	end
	return nil
end

---------------------------------------------------------------------------
-- Picking one up
---------------------------------------------------------------------------

S.Defaults("gear", { bisAlert = true })

local seen -- itemID -> count in the bags, from the last look; nil before the first

local function bagCounts()
	local out = {}
	local Cn = C_Container
	if not (Cn and Cn.GetContainerNumSlots and Cn.GetContainerItemInfo) then return out end
	for bag = 0, 4 do
		local ok, n = pcall(Cn.GetContainerNumSlots, bag)
		n = ok and readable(n) or 0
		for slot = 1, n do
			local ok2, info = pcall(Cn.GetContainerItemInfo, bag, slot)
			local id = ok2 and type(info) == "table" and readable(info.itemID)
			if id then out[id] = (out[id] or 0) + (readable(info.stackCount) or 1) end
		end
	end
	return out
end

-- Say it loudly: in the middle of the screen, with a sound, and in chat.
function Best.Announce(id, at, slotName)
	local _, _, _, _, _, name = Client.Info("item:" .. id)
	local I = C_Item
	local link = I and I.GetItemInfo and select(2, pcall(I.GetItemInfo, id))
	link = readable(link) or name or ("item " .. id)
	local level = Client.Level()
	local when = at > level and (" for level %d"):format(at) or " for your level"
	local text = ("Best in slot%s: %s (%s)"):format(when, tostring(name or link), tostring(slotName))
	local c = S.Theme.Color("gear")
	local r, g, b = c[1], c[2], c[3]
	local shown = false
	if RaidWarningUtil and RaidWarningUtil.AddMessage then
		shown = pcall(RaidWarningUtil.AddMessage, text, { r = r, g = g, b = b }, 5)
	end
	if not shown and UIErrorsFrame and UIErrorsFrame.AddMessage then
		pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, text, r, g, b)
	end
	if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING) end
	S.Print(("%s is your best in slot%s (%s)."):format(link, when, tostring(slotName)))
	S.Fire("GEAR_BEST_PICKED", id, at)
end

-- New items in the bags since the last look (the first look only counts).
function Best.CheckBags()
	local now = bagCounts()
	if seen and S.Get("gear.bisAlert") then
		for id, n in pairs(now) do
			-- A hunt you track has its own alert (Hunts.lua).
			if n > (seen[id] or 0) and data()[id] and not (ns.Hunts and ns.Hunts.Claimed(id)) then
				local at, slotName = Best.IsBest(id)
				if at then Best.Announce(id, at, slotName) end
			end
		end
	end
	seen = now
end
S.On("READY", function() seen = nil Best.CheckBags() end)
S.RegisterEvent("BAG_UPDATE_DELAYED", function() Best.CheckBags() end)

-- Fill in as items arrive from the server, or start over when the talents or
-- weights changed (at most twice a second).
local waiting, over = false, false
local function soon(all)
	over = over or all or false
	if waiting then return end
	waiting = true
	local function run()
		waiting = false
		if over then Best.Clear() else for _, c in pairs(kept) do c.lists = {} end end
		over = false
		S.Fire("GEAR_BEST_UPDATED")
	end
	if C_Timer and C_Timer.After then C_Timer.After(0.5, run) else run() end
end
S.RegisterEvent("ITEM_DATA_LOAD_RESULT", function(_, id) if id and requested[id] then soon() end end)
S.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id) if id and requested[id] then soon() end end)
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "QUEST_TURNED_IN" }) do
	S.RegisterEvent(ev, function() Best.Clear() end)
end
S.On("GEAR_UPDATED", function(why) if why ~= "items" then soon(true) end end)
S.On("SETTING_CHANGED", function(path) if type(path) == "string" and (path == "*" or path:find("^gear")) then Best.Clear() end end)
