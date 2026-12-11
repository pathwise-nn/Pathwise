-- Compares two builds of Pathwise's quest data (Pathwise/Data/Data.lua) and
-- writes a Markdown summary: what was added, removed or changed, and what it
-- means for the routes. The weekly QuestieDB check (.github/workflows/
-- questiedb.yml) puts it in its pull request; it works by hand too:
--
--   lua5.1 tools/data/diff.lua <old Data.lua> <new Data.lua>
--          [--audit <old audit.txt> <new audit.txt>]
--
-- Route quests are read from every file in Pathwise/Routes. It reports:
--   * quests, NPCs, objects and items added, removed or changed, and for
--     quests which fields changed;
--   * route quests the new data no longer has;
--   * route quests the new data no longer gives to some of the route's
--     races (its side, or the races a step is only for);
--   * route accepts whose prerequisites are now handed in later on the same
--     route chain (the route takes the quest too early), and that were not
--     before;
--   * route quests whose prerequisites changed (these may be fine: the
--     prerequisite may be done elsewhere);
--   * with --audit, lines tools/routes/audit.lua prints now and did not
--     before.

local args, OLD, NEW, AUDIT_OLD, AUDIT_NEW = arg or {}, nil, nil, nil, nil
do
	local i = 1
	while args[i] do
		if args[i] == "--audit" then AUDIT_OLD, AUDIT_NEW = args[i + 1], args[i + 2] i = i + 2
		elseif not OLD then OLD = args[i]
		else NEW = args[i] end
		i = i + 1
	end
end
assert(OLD and NEW, "usage: lua5.1 tools/data/diff.lua <old Data.lua> <new Data.lua> [--audit <old> <new>]")

local function load(file)
	local ns = {}
	assert(loadfile(file))("Pathwise", ns)
	return ns.Data
end
local A, B = load(OLD), load(NEW)

-- A stable text form of a value, to tell whether two entries differ.
local function ser(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(x, y)
		if type(x) == type(y) then return x < y end
		return type(x) < type(y)
	end)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. ser(v[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end

local function count(a, b)
	local added, removed, changed = {}, {}, {}
	for id, v in pairs(b or {}) do
		if a[id] == nil then added[#added + 1] = id
		elseif ser(a[id]) ~= ser(v) then changed[#changed + 1] = id end
	end
	for id in pairs(a or {}) do if b[id] == nil then removed[#removed + 1] = id end end
	table.sort(added) table.sort(removed) table.sort(changed)
	return added, removed, changed
end

-- Quest fields by position (the layout in Data.lua's header).
local QFIELDS = {
	{ "race or class limits", { 4, 5 } },
	{ "givers or finishers", { 7, 8, 9, 10, 11 } },
	{ "objectives", { 12 } },
	{ "prerequisites", { 13, 14 } },
	{ "level or required level", { 2, 3 } },
	{ "map", { 6 } },
	{ "name", { 1 } },
}
local function differs(a, b, fields)
	for _, f in ipairs(fields) do if ser(a[f]) ~= ser(b[f]) then return true end end
	return false
end

local function name(q) return (B.quests[q] or A.quests[q] or {})[1] or "?" end

-- The routes: every file, each route with its steps and `next`.
local routes, byId, isNext = {}, {}, {}
do
	local saved = rawget(_G, "Pathwise")
	Pathwise = { RegisterRoute = function(r) routes[#routes + 1] = r byId[r.id] = r end }
	local SEP = package.config:sub(1, 1)
	local p = io.popen(SEP == "\\" and 'dir /b "Pathwise\\Routes\\*.lua"' or 'ls Pathwise/Routes/*.lua')
	for line in p:lines() do
		local file = line:match("[^/\\]+%.lua$")
		-- Routes that read the data as they load (DungeonSet2.lua) get the
		-- new data where the addon gives it (ns.Quests.Data).
		if file then assert(loadfile("Pathwise/Routes/" .. file))("Pathwise", { Quests = { Data = B } }) end
	end
	p:close()
	Pathwise = saved
	for _, r in ipairs(routes) do if r.next then isNext[r.next] = true end end
end
local function steps(r) return r.steps or r end

local routeQuests, where = {}, {}
for _, r in ipairs(routes) do
	for _, step in ipairs(steps(r)) do
		if type(step) == "table" then
			for _, g in ipairs(step) do
				if type(g) == "table" and (g[1] == "accept" or g[1] == "complete" or g[1] == "turnin") and tonumber(g[2]) then
					routeQuests[g[2]] = true
					where[g[2]] = where[g[2]] or r.id
				end
			end
		end
	end
end

-- Accepts taken before a prerequisite that the same chain hands in later.
local function early(D)
	local found = {}
	for _, first in ipairs(routes) do
		if not isNext[first.id] then
			-- position of every hand-in on the chain, and every accept
			local turnin, accepts, n, r, seen = {}, {}, 0, first, {}
			while r and not seen[r] do
				seen[r] = true
				for i, step in ipairs(steps(r)) do
					if type(step) == "table" then
						for _, g in ipairs(step) do
							if type(g) == "table" then
								n = n + 1
								local q = tonumber(g[2])
								if g[1] == "turnin" and q and not turnin[q] then turnin[q] = n end
								if g[1] == "accept" and q then accepts[#accepts + 1] = { q = q, at = n, route = r.id, step = i } end
							end
						end
					end
				end
				r = r.next and byId[r.next]
			end
			for _, a in ipairs(accepts) do
				local d = D.quests[a.q]
				if d then
					local late = {}
					for _, p in ipairs(d[14] or {}) do
						if turnin[p] and turnin[p] > a.at then late[#late + 1] = p end
					end
					local single = d[13]
					if single and #single > 0 then
						local before, later = false, nil
						for _, p in ipairs(single) do
							if not turnin[p] then before = true -- may be done elsewhere
							elseif turnin[p] <= a.at then before = true
							else later = later or p end
						end
						if not before and later then late[#late + 1] = later end
					end
					if #late > 0 then
						found[a.route .. "#" .. a.step .. "#" .. a.q] = { route = a.route, step = a.step, q = a.q, late = late }
					end
				end
			end
		end
	end
	return found
end

local out = {}
local function w(s) out[#out + 1] = s or "" end

w("| | added | removed | changed |")
w("|---|---:|---:|---:|")
local changedQuests
for _, t in ipairs({ "quests", "npcs", "objects", "items", "gather", "dungeons", "zones" }) do
	local added, removed, changed = count(A[t] or {}, B[t] or {})
	if t == "quests" then changedQuests = changed end
	w(("| %s | %d | %d | %d |"):format(t, #added, #removed, #changed))
end
w()
if #changedQuests > 0 then
	w("Changed quests, by field (a quest can count in several):")
	w()
	for _, f in ipairs(QFIELDS) do
		local n = 0
		for _, q in ipairs(changedQuests) do if differs(A.quests[q], B.quests[q], f[2]) then n = n + 1 end end
		if n > 0 then w(("- %s: %d"):format(f[1], n)) end
	end
	w()
end

local function list(title, items, none)
	w("### " .. title)
	w()
	if #items == 0 then w(none) else for _, s in ipairs(items) do w("- " .. s) end end
	w()
end

local missing = {}
for q in pairs(routeQuests) do
	if not B.quests[q] then missing[#missing + 1] = q end
end
table.sort(missing)
for i, q in ipairs(missing) do
	missing[i] = ("%d %s (%s)%s"):format(q, name(q), where[q], A.quests[q] and "" or ", missing before too")
end
list("Route quests the new data no longer has", missing, "None.")

-- Route quests the new data takes away from some of the route's races: the
-- route's side, or the races a step is only for.
local RACE = { Human = 0, Orc = 1, Dwarf = 2, NightElf = 3, Scourge = 4, Tauren = 5, Gnome = 6, Troll = 7 }
local SIDE = { Horde = { "Orc", "Scourge", "Tauren", "Troll", "Skyborne" }, Alliance = { "Human", "Dwarf", "NightElf", "Gnome", "Skyborne" } }
local function bitOf(race, side) return race == "Skyborne" and (side == "Horde" and 33 or 32) or RACE[race] end
local function has(mask, b) return not mask or mask == 0 or math.floor(mask / 2 ^ b) % 2 == 1 end
local lost = {}
for _, r in ipairs(routes) do
	local seen = {}
	for _, step in ipairs(steps(r)) do
		if type(step) == "table" then
			local races = step.only and step.only.races or r.races or SIDE[r.faction or ""]
			for _, g in ipairs(races and step or {}) do
				local q = type(g) == "table" and (g[1] == "accept" or g[1] == "turnin") and tonumber(g[2])
				if q and not seen[q] and A.quests[q] and B.quests[q] then
					local gone = {}
					for _, race in ipairs(races) do
						-- Skyborne on a route with no side: either bit
						local bits = bitOf(race, r.faction) and { bitOf(race, r.faction) } or { 32, 33 }
						for _, b in ipairs(bits) do
							if has(A.quests[q][4], b) and not has(B.quests[q][4], b) then gone[#gone + 1] = race break end
						end
					end
					if #gone > 0 then
						seen[q] = true
						lost[#lost + 1] = ("%s: %d %s is no longer for %s"):format(r.id, q, name(q), table.concat(gone, ", "))
					end
				end
			end
		end
	end
end
table.sort(lost)
list("Route quests now for fewer of the route's races", lost, "None.")

local before, after = early(A), early(B)
local breaks = {}
for key, e in pairs(after) do
	if not before[key] then
		local late = {}
		for _, p in ipairs(e.late) do late[#late + 1] = ("%d %s"):format(p, name(p)) end
		breaks[#breaks + 1] = ("%s step %d: %d %s is taken before %s is handed in"):format(e.route, e.step, e.q, name(e.q), table.concat(late, ", "))
	end
end
table.sort(breaks)
list("Route steps that now break a prerequisite", breaks, "None.")

local function prereqs(d)
	local parts = {}
	if d[13] and #d[13] > 0 then parts[#parts + 1] = "one of " .. table.concat(d[13], ", ") end
	if d[14] and #d[14] > 0 then parts[#parts + 1] = "all of " .. table.concat(d[14], ", ") end
	return #parts > 0 and table.concat(parts, " and ") or "none"
end
local pre = {}
for _, q in ipairs(changedQuests) do
	if routeQuests[q] and differs(A.quests[q], B.quests[q], { 13, 14 }) then
		pre[#pre + 1] = ("%d %s (%s): %s, now %s"):format(q, name(q), where[q], prereqs(A.quests[q]), prereqs(B.quests[q]))
	end
end
list("Route quests whose prerequisites changed", pre, "None.")

if AUDIT_OLD and AUDIT_NEW then
	local function lines(file)
		local t, f = {}, io.open(file, "rb")
		if not f then return t end
		local route
		for l in f:lines() do
			l = l:gsub("\r$", "")
			if l:match("^%S") then route = l:match("^(%S+)")
			elseif l:match("%S") then t[#t + 1] = (route or "?") .. ": " .. l:gsub("^%s+", ""):gsub("step%s+%d+%s+", ""):gsub("%s+", " ") end
		end
		f:close()
		return t
	end
	local old = {}
	for _, l in ipairs(lines(AUDIT_OLD)) do old[l] = (old[l] or 0) + 1 end
	local new, times = {}, {}
	for _, l in ipairs(lines(AUDIT_NEW)) do
		if (old[l] or 0) > 0 then old[l] = old[l] - 1
		else
			if not times[l] then new[#new + 1] = l end
			times[l] = (times[l] or 0) + 1
		end
	end
	for i, l in ipairs(new) do new[i] = "`" .. l .. "`" .. (times[l] > 1 and (" (" .. times[l] .. " times)") or "") end
	list("New route audit findings (tools/routes/audit.lua)", new, "None.")
end

io.write(table.concat(out, "\n"), "\n")
