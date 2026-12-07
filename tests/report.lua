-- Tests for the bug report (Core/Report.lua, Engine.ReportText, the report
-- panel): versions, game build, errors from Pathwise addons, nothing
-- personal. Loaded by tests/run.lua.
local h = ...
local test, eq, ok, fresh = h.test, h.eq, h.ok, h.fresh

-- Globals a test sets for the client, put back after it (they outlive fresh()).
local function with(globals, fn)
	local before = {}
	for k in pairs(globals) do before[k] = rawget(_G, k) end
	for k, v in pairs(globals) do rawset(_G, k, v) end
	local okRun, err = pcall(fn)
	for k in pairs(globals) do rawset(_G, k, before[k]) end
	if not okRun then error(err, 0) end
end

local function has(text, part) return text:find(part, 1, true) ~= nil end

local function lines(text)
	local out = {}
	for l in (text .. "\n"):gmatch("(.-)\n") do out[#out + 1] = l end
	return out
end

test("report: errors are kept newest first, repeats counted, five at most, long ones cut", function()
	local stub, ns = fresh()
	stub.login()
	local R = ns.Report
	R.Clear()
	R.Record("Pathwise", "READY", "Interface\\AddOns\\Pathwise\\Guide\\Engine.lua:10: boom")
	R.Record("Pathwise_Heal", nil, "Interface\\AddOns\\Pathwise_Heal\\Healing\\Heal.lua:5: nil")
	R.Record("Pathwise", "READY", "Interface\\AddOns\\Pathwise\\Guide\\Engine.lua:10: boom")
	local e = R.Errors()
	eq(#e, 2, "two different errors")
	eq(e[1].addon, "Pathwise", "the repeat comes first again")
	eq(e[1].count, 2, "counted")
	for i = 1, 8 do R.Record("Pathwise", nil, "error " .. i) end
	eq(#R.Errors(), 5, "five at most")
	eq(R.Errors()[1].message, "error 8", "the newest first")
	R.Record("Pathwise", nil, string.rep("x", 1000))
	ok(#R.Errors()[1].message < 320, "a long one is cut")
end)

test("report: an error's addon is read from the file it names, shortened paths too", function()
	local _, ns = fresh()
	local R = ns.Report
	eq(R.AddonOf("Interface\\AddOns\\Pathwise_Heal\\Healing\\Heal.lua:12: x"), "Pathwise_Heal")
	eq(R.AddonOf("Interface/AddOns/PathwiseUI/Bars.lua:3: x"), "PathwiseUI")
	eq(R.AddonOf("...ns/Pathwise_Encounters/Encounters/Boss.lua:40: x"), "Pathwise_Encounters")
	eq(R.AddonOf("Interface\\AddOns\\Pathwise\\Core\\Init.lua:1: x"), "Pathwise")
	eq(R.AddonOf("Interface\\AddOns\\Questie\\Questie.lua:1: x"), nil, "another addon")
	eq(R.AddonOf(nil), nil)
end)

test("report: the game's error handler is chained, not replaced; only Pathwise errors are kept", function()
	local handler
	local passedOn = {}
	local function previous(msg, ...) passedOn[#passedOn + 1] = { msg, select("#", ...) } return "previous result" end
	with({
		geterrorhandler = function() return handler or previous end,
		seterrorhandler = function(fn) handler = fn end,
		debugstack = function() return "Interface\\AddOns\\Questie\\Questie.lua:1: in function" end,
	}, function()
		local stub, ns = fresh()
		stub.login()
		eq(ns.Report.HOOK, "handler")
		ok(handler and handler ~= previous, "Pathwise's handler in front")
		ns.Report.Clear()
		eq(handler("Interface\\AddOns\\Pathwise_Loot\\Loot.lua:9: bad", "extra"), "previous result", "the previous handler's answer")
		handler("Interface\\AddOns\\Questie\\Questie.lua:1: not ours")
		eq(#passedOn, 2, "every error passed on, ours and others'")
		eq(passedOn[1][1], "Interface\\AddOns\\Pathwise_Loot\\Loot.lua:9: bad")
		eq(passedOn[1][2], 1, "with its other arguments")
		eq(#ns.Report.Errors(), 1, "only the Pathwise one kept")
		eq(ns.Report.Errors()[1].addon, "Pathwise_Loot")
	end)
end)

test("report: an error from Blizzard code called by Pathwise is kept by its stack", function()
	local handler
	with({
		geterrorhandler = function() return function() end end,
		seterrorhandler = function(fn) handler = fn end,
		debugstack = function() return "Interface\\FrameXML\\Foo.lua:1\nInterface\\AddOns\\Pathwise_Bags\\Bags.lua:22: in function" end,
	}, function()
		local _, ns = fresh()
		ns.Report.Clear()
		handler("Interface\\FrameXML\\Foo.lua:1: bad argument")
		eq(ns.Report.Errors()[1].addon, "Pathwise_Bags")
	end)
end)

test("report: with BugGrabber, Pathwise listens to its callback and leaves the handler alone", function()
	local set, callback = false, nil
	with({
		geterrorhandler = function() return function() end end,
		seterrorhandler = function() set = true end,
		BugGrabber = { RegisterCallback = function(_, event, fn) if event == "BugGrabber_BugGrabbed" then callback = fn end end },
	}, function()
		local _, ns = fresh()
		eq(ns.Report.HOOK, "BugGrabber")
		ok(not set, "the error handler untouched")
		ok(callback, "listening")
		ns.Report.Clear()
		callback("BugGrabber_BugGrabbed", { message = "Interface\\AddOns\\Pathwise_Gear\\Gear.lua:3: oops", stack = "" })
		callback("BugGrabber_BugGrabbed", { message = "Interface\\AddOns\\Other\\Other.lua:3: not ours", stack = "" })
		eq(#ns.Report.Errors(), 1)
		eq(ns.Report.Errors()[1].addon, "Pathwise_Gear")
	end)
end)

test("report: errors Pathwise and the suite catch themselves are kept", function()
	local stub, ns = fresh()
	stub.login()
	ns.Report.Clear()
	ns.On("TEST_BREAK", function() error("broken listener") end)
	ns.Fire("TEST_BREAK")
	ns.Fire("TEST_BREAK")
	local e = ns.Report.Errors()
	eq(#e, 1)
	eq(e[1].where, "TEST_BREAK")
	eq(e[1].count, 2, "counted though printed once")
	Pathwise.RecordError("Pathwise_Heal", "READY", "heal broke")
	eq(ns.Report.Errors()[1].addon, "Pathwise_Heal", "the suite's door (Pathwise.RecordError)")
end)

test("report text: game build, the suite's versions, character, zone, errors and a what-happened line", function()
	local installed = { PathwiseUI = "0.3.26", Pathwise_Heal = "0.3.26", Pathwise_Loot = "0.3.25" }
	with({
		GetRealZoneText = function() return "Tirisfal Glades" end,
		GetSubZoneText = function() return "Deathknell" end,
		UnitName = function() return "Secretname" end,
		GetRealmName = function() return "Secretrealm" end,
	}, function()
		local stub, ns = fresh()
		stub.login()
		-- The stub's C_AddOns comes with every fresh client: the suite installed here.
		C_AddOns.GetAddOnMetadata = function(name, field)
			if field ~= "Version" then return nil end
			if not installed[name] then error("Couldn't find AddOn " .. name) end
			return installed[name]
		end
		C_AddOns.IsAddOnLoaded = function(name) return name ~= "Pathwise_Loot" end
		GetLocale = function() return "enUS" end -- the next fresh() clears it
		ns.Report.Clear()
		ns.Report.Record("Pathwise", "READY", "Interface\\AddOns\\Pathwise\\x.lua:1: Secretname on Secretrealm\nsecond line")
		local text = ns.Engine.ReportText("the arrow points into a wall")
		local l = lines(text)
		ok(l[1]:find("^Pathwise 0%.1%.0%-test report  ·  data "), l[1])
		eq(l[2], "Game: 1.60.1.70532 (16001), enUS", "the build")
		eq(l[3], "Addons: PathwiseUI 0.3.26, Pathwise_Heal 0.3.26, Pathwise_Loot 0.3.25 (not loaded)", "the suite")
		ok(has(text, "Character: Scourge MAGE, level"), "race, class, level")
		ok(has(text, ", Horde"), "faction")
		ok(has(text, "Zone: Tirisfal Glades  ·  Deathknell"), "zone")
		ok(has(text, "Position: map 1420"), "coordinates")
		ok(has(text, "Errors (last 1 from Pathwise addons, newest first):"), "the errors")
		ok(has(text, "Pathwise in READY: Interface\\AddOns\\Pathwise\\x.lua:1: <name> on <realm> | second line"), "on one line, blanked: " .. text)
		eq(l[#l], "What happened: the arrow points into a wall", "the player's line last")
		ok(not has(text, "Secretname") and not has(text, "Secretrealm"), "no character or realm name")
	end)
end)

test("report text: no other addons, no errors, nothing typed yet", function()
	do
		local stub, ns = fresh()
		stub.login()
		C_AddOns.GetAddOnMetadata = function() return nil end
		ns.Report.Clear()
		local text = ns.Engine.ReportText()
		ok(has(text, "Addons: no other Pathwise addons"), text)
		ok(has(text, "Errors: none"), "no errors")
		local l = lines(text)
		eq(l[#l], "What happened: ", "an empty line to fill in")
		ok(has(ns.Engine.ReportText("two\nlines"), "What happened: two lines"), "kept on one line")
	end
end)

-- The shown EditBoxes of the open panel.
local function boxes(stub)
	local out = {}
	for _, f in ipairs(stub.frames) do
		if f.kind == "EditBox" and f.shown and (not f.parent or f.parent.shown) then out[#out + 1] = f end
	end
	return out
end

test("report panel: /pathwise report opens it selected; typing what happened fills the report", function()
	local stub, ns = fresh()
	stub.login()
	local focused
	local EditBoxFocus = function(self) focused = self end
	SlashCmdList.PATHWISE("report")
	ok(ns.Panels.IsOpen("report"), "/pathwise report opens it")
	local input, report
	for _, b in ipairs(boxes(stub)) do
		local t = rawget(b, "text") or ""
		if t:find("^Pathwise .- report") then report = b elseif b.scripts.OnTextChanged and not t:find("://") then input = input or b end
	end
	ok(report, "the report box")
	ok(input, "the what-happened box")
	-- The stub records no focus: check the panel asks for it by opening again with a spy.
	ns.Panels.Close()
	rawset(report, "SetFocus", EditBoxFocus)
	SlashCmdList.PATHWISE("report")
	eq(focused, report, "the report is selected as it opens")
	input.text = "stuck on step 4"
	input.scripts.OnTextChanged(input, true)
	ok(report.text:find("What happened: stuck on step 4$"), report.text)
	eq(ns.Panels.InputText("report.what"), "stuck on step 4")
	ns.Panels.Close()
	ns.Fire("REPORT_STEP")
	eq(ns.Panels.InputText("report.what"), nil, "a new report starts empty")
end)

test("report panel: Settings lists Report a problem", function()
	local stub, ns = fresh()
	stub.login()
	ns.Panels.Open("settings")
	local found
	for _, t in ipairs(stub.texts()) do if t == "Report a problem" then found = true end end
	ok(found, "the choice in Settings")
end)
