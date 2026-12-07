-- Pathwise slash commands (/pw, /pathwise). Loaded last: every module exists.

local ADDON, ns = ...
local Nav, Guide = ns.Nav, ns.Guide

ns.Command("help", function()
	ns.Print("commands:")
	for _, c in ipairs(ns.CommandHelp()) do
		ns.Print(("  /pw %s  -  %s"):format(c.name, ns.L(c.help or "")))
	end
end, "this list")

ns.Command("way", function(args)
	local a = (args or ""):lower()
	if a == "" or a == "clear" or a == "off" then
		Nav.Clear()
		ns.Print("waypoint cleared.")
		return
	end
	-- /pw way 45.2 61.8 [title]   (on the map you are on)
	local x, y, title = args:match("^%s*([%d%.]+)[,%s]+([%d%.]+)%s*(.*)$")
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or x < 0 or x > 100 or y < 0 or y > 100 then
		ns.Print("usage: /pw way <x> <y> [title]   e.g. /pw way 45.2 61.8 Inn")
		return
	end
	local map = ns.Compat.PlayerMapPosition()
	if not map then
		ns.Print("no map position here (inside an instance?).")
		return
	end
	if title == "" then title = ("%.1f, %.1f"):format(x, y) end
	Nav.SetTarget(map, x, y, title)
	ns.Print((ns.L("waypoint set: %s on %s.")):format(title, ns.Compat.MapName(map) or (ns.L("map ") .. map)))
end, "set a waypoint on this map: /pw way <x> <y> [title]; /pw way clear")

ns.Command("where", function()
	local C = ns.Compat
	local map, x, y = C.PlayerMapPosition()
	if not map then
		ns.Print("no map position here (inside an instance?).")
		return
	end
	ns.Print((ns.L("you are at %.1f, %.1f on %s (map %d).")):format(x, y, C.MapName(map) or "?", map))
end, "your coordinates on this map")

-- What the arrow sees, to tell a position problem from a display one.
ns.Command("debug", function()
	for line in Nav.DebugText():gmatch("[^\n]+") do ns.Print(line) end
end, "what the arrow sees (also in Settings > Waypoint & tools)")
ns.Command("tools", function() ns.Panels.Open("tools") end, "Waypoint & tools")

ns.Command("hub", function() ns.Fire("TOGGLE_HUB") end, "open or close the Signature Hub")

ns.Command("theme", function(args)
	local T = ns.Theme
	local want = (args or ""):lower():gsub("%s+", "")
	if want ~= "" then
		for _, th in ipairs(T.THEMES) do
			if th.key == want or th.name:lower():gsub("%s+", "") == want then
				ns.Set("ui.theme", th.key)
				ns.Print((ns.L("theme: %s. /reload to see it on every window.")):format(th.name))
				return
			end
		end
		ns.Print(ns.L("no theme called '") .. args .. "'.")
	end
	local names = {}
	for _, th in ipairs(T.THEMES) do names[#names + 1] = th.key end
	ns.Print((ns.L("theme now: %s. Themes: %s.")):format(T.Theme().name, table.concat(names, ", ")))
end, "the colour theme: /pw theme <name> (none: list them)")

ns.Command("style", function(args)
	local want = (args or ""):lower()
	if Guide.STYLE_NAMES[want] then
		ns.Set("guide.style", want)
		ns.Set("guide.shown", true)
	elseif want == "" then
		Guide.CycleStyle()
	else
		ns.Print(ns.L("usage: /pw style tracker | window | minimal   (now ") .. Guide.Style() .. ")")
		return
	end
	ns.Print(ns.L("guide style: ") .. Guide.STYLE_NAMES[Guide.Style()] .. ".")
end, "the guide on screen: /pw style tracker | window | minimal (none: the next one)")

ns.Command("compass", function(args)
	if args == "lock" or args == "pin" then
		ns.Set("compass.locked", not ns.Get("compass.locked"))
		ns.Print(ns.Get("compass.locked") and "compass pinned in place." or "compass unpinned: drag to move it.")
		return
	end
	if args == "coords" then
		ns.Set("compass.coords", not ns.Get("compass.coords"))
		ns.Print(ns.Get("compass.coords") and "your coordinates on." or "your coordinates off.")
		return
	end
	ns.Fire("TOGGLE_COMPASS")
	ns.Print(ns.Get("compass.shown") and "compass on (drag to move)." or "compass off: the arrow shows instead.")
end, "compass on or off; /pw compass coords: your coordinates; /pw compass pin: pin it in place")

ns.Command("compact", function()
	Guide.SetCompact(not ns.Get("guide.compact"))
end, "switch the guide between full and compact")

ns.Command("opacity", function(args)
	local v = tonumber(args)
	if not v or v < 40 or v > 100 then
		ns.Print(ns.L("usage: /pw opacity <40-100>   (now ") .. math.floor(ns.Get("ui.opacity") * 100 + 0.5) .. ")")
		return
	end
	ns.Set("ui.opacity", v / 100)
end, "window background opacity, 40-100")

ns.Command("scale", function(args)
	local v = tonumber(((args or ""):gsub("%%", "")))
	if not v or v < 50 or v > 150 then
		ns.Print((ns.L("usage: /pw scale <50-150>   (now %d%%)")):format(math.floor((ns.Get("ui.scale") or 1) * 100 + 0.5)))
		return
	end
	ns.Set("ui.scale", v / 100)
	ns.Print((ns.L("window size %d%%.")):format(v))
end, "guide window size, 50-150 (also in Settings)")

ns.Command("arrow", function(args)
	local sub, rest = (args or ""):lower():match("^(%S*)%s*(.-)%s*$")
	if sub == "scale" then
		local v = tonumber((rest:gsub("%%", "")))
		if not v or v < 50 or v > 200 then
			ns.Print((ns.L("usage: /pw arrow scale <50-200>   (now %d%%)")):format(math.floor((ns.Get("arrow.scale") or 1) * 100 + 0.5)))
			return
		end
		ns.Set("arrow.scale", v / 100)
		ns.Print((ns.L("arrow size %d%%.")):format(v))
		return
	end
	ns.Set("arrow.shown", not ns.Get("arrow.shown"))
	ns.Print(ns.Get("arrow.shown") and "arrow on (drag to move)." or "arrow off.")
end, "show or hide the arrow; /pw arrow scale <50-200> sets its size")

ns.Command("reset", function()
	for _, path in ipairs({ "guide.point", "arrow.point", "compass.point", "card.point", "hud.point", "hub.point", "settings.point" }) do ns.Set(path, nil) end
	ns.Print("window positions reset; /reload to apply.")
end, "reset window positions")

-- A labelled sample so the layout can be checked in game before the guide
-- engine exists. Quest names are from the Undead start in Tirisfal Glades.
ns.Command("demo", function()
	if Guide.View() then
		Guide.SetView(nil)
		ns.Print("sample cleared.")
		return
	end
	Guide.SetView({
		route = "Sample · Tirisfal Glades", index = 6, count = 48, progress = 0.12,
		title = "The Mindless Ones",
		text = "Kill Mindless and Wretched Zombies in the fields just north of Deathknell.",
		coords = "30.7, 64.2",
		objectives = {
			{ text = "Mindless Zombie", have = 5, need = 8 },
			{ text = "Wretched Zombie", have = 8, need = 8, done = true },
		},
		detour = { label = "Optional · Tailoring", text = "Train Apprentice Tailoring", sub = "On your way · about 1 min" },
		next = "Turn in The Mindless Ones at Shadow Priest Sarvis",
	})
	ns.Set("guide.shown", true)
	ns.Print("showing a sample step (/pw demo again to clear).")
end, "preview the guide window with a sample step")

ns.Command("about", function()
	ns.Print((ns.L("Pathwise %s  ·  Every quest. Every craft. Every level.  ·  created by leight_nn & florp  _nn")):format(ns.VERSION))
	ns.Fire("SHOW_ABOUT")
end, "version and credits")
ns.Command("report", function() ns.Fire("REPORT_STEP") end, "a bug report to copy: versions, step, place and recent errors")

ns.Command("settings", function() ns.Fire("SHOW_SETTINGS") end, "open the settings panel")
ns.Command("zones", function() ns.Fire("SHOW_ZONES") end, "the route book: every leveling route by level, its steps, and switching")
ns.Command("routes", function() ns.Fire("SHOW_ROUTES") end, "every route for you: leveling, class quests, professions")
ns.Command("prof", function() ns.Fire("SHOW_PROFESSIONS") end, "your professions: skill, best craft, materials")
ns.Command("dungeons", function() ns.Fire("SHOW_DUNGEONS") end, "dungeons and raids for your level, their quests and entrances")
ns.Command("professions", function() ns.Fire("SHOW_PROFESSIONS") end, "same as /pw prof")
ns.Command("skip", function() ns.Fire("GUIDE_SKIP") end, "skip the current quest, or pick one nearby instead")
ns.Command("sync", function() ns.Fire("GUIDE_SYNC") end, "bring the guide in line with your quest log (and the right route)")

ns.Command("route", function(args)
	local E = ns.Engine
	if args and args ~= "" then
		for _, r in ipairs(E.Routes()) do
			if r.id == args or r.title:lower() == args:lower() then
				E.SetRoute(r.id)
				ns.Print(ns.L("route: ") .. r.title)
				return
			end
		end
		ns.Print(ns.L("no route called '") .. args .. "'.")
		return
	end
	local r = E.Route()
	ns.Print(ns.L("route: ") .. (r and (r.title .. " (" .. r.id .. ")") or "none"))
	for _, x in ipairs(E.Routes()) do ns.Print("  " .. x.id .. "  " .. x.title) end
end, "show or choose the route: /pw route <id or title>")

ns.On("GUIDE_BACK", function() ns.Engine.Back() end)
ns.On("GUIDE_NEXT", function() ns.Engine.Next() end)
ns.On("GUIDE_SYNC", function() ns.Engine.Sync() end)
