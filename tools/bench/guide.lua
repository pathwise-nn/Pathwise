-- Rough CPU and memory numbers for Pathwise on the test client stub.
--
--   lua5.1 tools/bench/guide.lua   (from the repository root)
--
-- Not the game: the stub's frames are plain tables and lua5.1 is not the
-- client's Lua. Use it to compare before and after a change, not as a
-- measure of what players see.

local ROOT = "."
local clock = os.clock

local function fresh()
	PathwiseSettings, PathwiseCharSettings, Pathwise, SLASH_PATHWISE1 = nil, nil, nil, nil
	GetLocale = nil
	collectgarbage("collect")
	local stub = dofile(ROOT .. "/tests/stub.lua")
	return stub
end

local function kb() collectgarbage("collect") return collectgarbage("count") end

local function time(label, n, fn)
	collectgarbage("collect")
	local before = collectgarbage("count")
	local t = clock()
	for _ = 1, n do fn() end
	local dt = (clock() - t) / n
	print(("%-34s %8.2f ms   %8.0f KB garbage per run"):format(label, dt * 1000, math.max(0, collectgarbage("count") - before) / n))
end

local base = kb()
local t0 = clock()
local stub = fresh()
local ns = stub.load(ROOT)
local loadTime = clock() - t0
print(("%-34s %8.0f ms   %8.0f KB after load"):format("load every file", loadTime * 1000, kb() - base))

stub.player.level = 2
stub.moveTo(1420, 30.2, 71.6)
t0 = clock()
stub.login()
print(("%-34s %8.0f ms   %8.0f KB after login"):format("login", (clock() - t0) * 1000, kb() - base))

local function onRoute(id, level, map, x, y)
	stub.player.level = level
	stub.moveTo(map, x, y)
	ns.Engine.SetRoute(id)
	ns.Engine.Update()
end

local cases = {
	{ "Tirisfal (start)", "forever/horde/undead/01-tirisfal-glades", 5, 1420, 60, 50 },
	{ "Riverglades", "pathwise/horde/riverglades", 40, 2548, 67, 22 },
	{ "Mount Hyjal", "pathwise/horde/mount-hyjal", 57, 1, 50, 50 },
}
for _, c in ipairs(cases) do
	onRoute(c[2], c[3], c[4], c[5], c[6])
	time("Engine.Update: " .. c[1], 50, ns.Engine.Update)
	time("Engine.Pins: " .. c[1], 50, ns.Engine.Pins)
	time("Engine.View: " .. c[1], 50, ns.Engine.View)
	time("Engine.Zones: " .. c[1], 20, ns.Engine.Zones)
end
print(("%-34s %8.0f KB"):format("memory at the end", kb() - base))
