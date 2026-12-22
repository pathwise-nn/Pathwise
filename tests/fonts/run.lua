-- Text that is never blank: lua5.1 tests/fonts/run.lua
-- Every addon of the suite, alone, on a client where a font takes a while to
-- load and text drawn meanwhile stays blank (tests/fonts/model.lua). Every
-- window is opened for the first time and gone over: nothing may be blank.

local ROOT = "."
local results = { pass = 0, fail = 0 }
local tests = {}

local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end
local function eq(a, b, msg)
	if a ~= b then error(("%s: expected %s, got %s"):format(msg or "value", tostring(b), tostring(a)), 2) end
end
local function ok(v, msg) if not v then error(msg or "expected true", 2) end end
local model = assert(loadfile(ROOT .. "/tests/fonts/model.lua"))()

local SLOW = 2 -- seconds a font takes to load

-- One addon alone in a new client with slow fonts, logged in and in the world.
local function login(addon, opts)
	opts = opts or {}
	local drop = {}
	for k in pairs(_G) do if type(k) == "string" and k:find("^Pathwise") then drop[#drop + 1] = k end end
	for _, k in ipairs(drop) do _G[k] = nil end
	GetLocale, STANDARD_TEXT_FONT = nil, nil
	local stub = dofile(ROOT .. (opts.core and "/tests/stub.lua" or "/tests/ui/stub.lua"))
	local m = model(stub, opts.seconds or SLOW)
	if opts.setup then opts.setup(stub) end
	local ns = stub.loadAddon(ROOT, addon)
	stub.fire("ADDON_LOADED", addon)
	stub.fire("PLAYER_LOGIN")
	if not opts.outside then m.enter() end
	return stub, ns, m
end

local function tour(ns, m, windows, least)
	local known = {}
	for key in pairs(ns.Theme.FontLoad.probes) do known[key] = true end
	local problems, shown = m.tour(windows)
	-- One read only when its window opens is blank for a moment there.
	for key in pairs(ns.Theme.FontLoad.probes) do ok(known[key], "not read at login (T.NeedFont): " .. key:match("([^\\]+)$")) end
	ok(shown >= least, "the windows opened: " .. shown .. " texts at most")
	eq(#problems, 0, "blank texts (" .. table.concat(problems, " / "):sub(1, 400) .. ")")
end

-- Every page of an addon's settings window.
local function settings(ns)
	local list = {}
	for _, c in ipairs(ns.Config.CATEGORIES) do
		list[#list + 1] = { "settings, " .. c.key, function() ns.Config.Show(c.key) end, function() ns.Config.Hide() end }
	end
	ok(#list > 0, "settings pages")
	return list
end

---------------------------------------------------------------------------
-- Every addon, every window
---------------------------------------------------------------------------

-- Straight after login (the font still loading), and long after.
local function both(name, fn)
	test(name .. ": opened right after login, nothing is blank", function() fn(0) end)
	test(name .. ": first opened later, nothing is blank", function() fn(20) end)
end

both("Pathwise", function(wait)
	local stub, ns, m = login("Pathwise", { core = true })
	stub.advance(wait)
	local list = { { "XP bar", function() ns.Set("xpbar.enabled", true) end } }
	for _, style in ipairs(ns.Guide.STYLES) do
		list[#list + 1] = { "guide, " .. style, function() ns.Set("guide.shown", true) ns.Set("guide.style", style) end }
	end
	for _, w in ipairs({
		{ "hub", function() ns.Hub.Show(true) end, function() ns.Hub.Show(false) end },
		{ "zones for your level", function() ns.Panels.OpenRouteBook() end },
		{ "recipe book", function() ns.Panels.OpenRecipeBook("alchemy") end, function() ns.Panels.CloseRecipeBook() end },
	}) do list[#list + 1] = w end
	for _, kind in ipairs({ "settings", "leveling", "skip", "routes", "professions", "dungeons", "tools", "report", "language", "about" }) do
		list[#list + 1] = { kind, function() ns.Panels.Open(kind) end, function() ns.Panels.Close() end }
	end
	tour(ns, m, list, 60)
end)

both("Pathwise UI", function(wait)
	local stub, ns, m = login("PathwiseUI")
	stub.advance(wait)
	tour(ns, m, settings(ns), 30)
end)

both("Pathwise Heal", function(wait)
	local stub, ns, m = login("Pathwise_Heal")
	stub.advance(wait)
	tour(ns, m, settings(ns), 30)
end)

both("Pathwise Encounters", function(wait)
	local stub, ns, m = login("Pathwise_Encounters")
	stub.advance(wait)
	local list = settings(ns)
	list[#list + 1] = { "a warning", function() SlashCmdList.PATHWISEENCOUNTERS("test") end }
	tour(ns, m, list, 20)
end)

both("Pathwise Loot", function(wait)
	local stub, ns, m = login("Pathwise_Loot")
	stub.advance(wait)
	local list = settings(ns)
	list[#list + 1] = { "loot browser", function() ns.LootBrowser.Show() end, function() ns.LootBrowser.Hide() end }
	tour(ns, m, list, 30)
end)

both("Pathwise Gear", function(wait)
	local stub, ns, m = login("Pathwise_Gear")
	stub.advance(wait)
	tour(ns, m, settings(ns), 20)
end)

both("Pathwise Bags", function(wait)
	local stub, ns, m = login("Pathwise_Bags")
	stub.advance(wait)
	local list = settings(ns)
	list[#list + 1] = { "bags", function() ns.Window.Show() end }
	tour(ns, m, list, 20)
end)

both("Pathwise Insights", function(wait)
	local stub, ns, m = login("Pathwise_Insights")
	stub.advance(wait)
	local list = settings(ns)
	for _, page in ipairs({ "overview", "share" }) do
		list[#list + 1] = { page, function() ns.Window.Open(page) end, function() ns.Window.Close() end }
	end
	tour(ns, m, list, 15)
end)

-- Built at login, before any font is there, and on screen from then on.
test("the money panel and the guide's tabs are as wide as their text once it is there", function()
	local stub, ns, m = login("PathwiseUI", { setup = function() function GetMoney() return 1234567 end end })
	stub.advance(9)
	local f = _G.PathwiseUI_Money
	eq(f.w, f.text:GetStringWidth() + 20, "money")
	ok(f.w > 60, "more than the least: " .. f.w)

	stub, ns, m = login("Pathwise", { core = true })
	ns.Set("guide.shown", true)
	ns.Set("guide.style", "window")
	stub.advance(9)
	local n = 0
	for _, t in ipairs(stub.frames) do
		if t.kind == "Button" and rawget(t, "line") and rawget(t, "text") and type(t.text) == "table" and t.text.text == "Professions" then
			n = n + 1
			eq(t.w, #"Professions" * 6 + 16, "the tab")
		end
	end
	ok(n > 0, "the guide's tabs were found")
end)

---------------------------------------------------------------------------
-- The loader itself (PathwiseUI/FontLoad.lua)
---------------------------------------------------------------------------

test("a font slower than any window: a button gets its label and its width", function()
	local stub, ns, m = login("PathwiseUI", { seconds = 9 })
	local b = ns.Theme.Button(UIParent, "A rather long label")
	-- More of them than are gone over in one frame.
	local many = {}
	for i = 1, 200 do many[i] = ns.Theme.Button(UIParent, "Another long label, " .. i) end
	eq(b.w, 64, "measured blank")
	stub.advance(15)
	eq(#m.blank(), 0, "nothing blank")
	eq(b.w, #"A rather long label" * 6 + 28, "as wide as its label")
	for i, o in ipairs(many) do eq(o.w, #("Another long label, " .. i) * 6 + 28, "number " .. i .. " too") end
	b:SetWidth(200)
	ns.Fire("FONTS_READY")
	eq(b.w, 200, "one given its own width keeps it")
end)

test("the loading screen does not use up the wait, and a hidden interface stops the clock", function()
	local stub, ns, m = login("PathwiseUI", { outside = true })
	local F = ns.Theme.FontLoad
	stub.advance(20)
	for _, p in pairs(F.probes) do eq(p.age, 0, "nothing counted before the world") end
	m.enter()
	F.driver.scripts.OnUpdate(F.driver, 30) -- the loading screen, as one long frame
	for _, p in pairs(F.probes) do ok(p.age <= 0.1, "one short frame") end
	UIParent.shown = false
	F.driver.scripts.OnUpdate(F.driver, 0.1)
	for _, p in pairs(F.probes) do ok(p.age <= 0.1, "Alt-Z: not counted") end
	UIParent.shown = true
end)

test("the first texts are drawn faintly on screen, then put away; nothing runs once all is loaded", function()
	local stub, ns = login("PathwiseUI")
	local F, n = ns.Theme.FontLoad, 0
	for _, p in pairs(F.probes) do
		n = n + 1
		ok(p.text:IsVisible(), "shown")
		local a = p.text:GetParent():GetAlpha()
		ok(a > 0 and a <= 0.02, "drawn, but too faint to see")
	end
	ok(n >= 8, "every role's font and size: " .. n)
	stub.advance(12)
	for _, p in pairs(F.probes) do ok(p.ready and not p.text.shown, "loaded and put away") end
	ok(not F.driver.shown, "nothing runs")
end)

test("windows are laid out again once at login, not each time one opens", function()
	local stub, ns = login("PathwiseUI")
	local said = 0
	ns.On("FONTS_READY", function() said = said + 1 end)
	stub.advance(12)
	ok(said >= 1 and said <= 3, "told when the fonts came: " .. said)
	said = 0
	for _, c in ipairs(ns.Config.CATEGORIES) do ns.Config.Show(c.key) stub.advance(1) end
	stub.advance(10)
	ok(said <= 1, "not again for fonts already in: " .. said)
end)

test("a text you type in keeps what you typed, a game text is never written to, a secret one never read", function()
	local stub, ns = login("PathwiseUI")
	local T = ns.Theme
	local function follow(kind, text, foreign)
		local f = kind == "EditBox" and CreateFrame("EditBox", nil, UIParent) or CreateFrame("Frame", nil, UIParent):CreateFontString()
		T.SetFont(f, T.FONTS.regular, 12, "", foreign)
		local writes, fonts, setText, setFont = {}, 0, f.SetText, f.SetFont
		setText(f, text)
		f.SetText = function(self, s) writes[#writes + 1] = s return setText(self, s) end
		f.SetFont = function(...) fonts = fonts + 1 return setFont(...) end
		return f, writes, function() return fonts end
	end
	local secret = stub.Secret("Thrall")
	local box, boxWrites, boxFonts = follow("EditBox", "half a wo")
	local game, gameWrites, gameFonts = follow("FontString", "12", true)
	local name, nameWrites, nameFonts = follow("FontString", secret)
	stub.advance(12)
	ok(boxFonts() > 1 and gameFonts() > 1 and nameFonts() > 1, "each got its font again")
	eq(#boxWrites, 0, "the box was not written to")
	eq(#gameWrites, 0, "nor the game's text")
	for _, s in ipairs(nameWrites) do ok(rawequal(s, secret), "the secret goes back as it is") end
	ok(rawequal(name:GetText(), secret) and box:GetText() == "half a wo" and game:GetText() == "12", "all three as they were")
end)

test("a font file that will not open at first is tried again; the game's own font meanwhile", function()
	local fail = true
	local stub, ns = login("PathwiseUI", { setup = function()
		local Widget = getmetatable(UIParent)
		local set = Widget.SetFont
		function Widget:SetFont(file, ...)
			if fail and file:find("Inter") then return false end
			self.lastFont = file
			return set(self, file, ...)
		end
	end })
	local T = ns.Theme
	local fs = T.Text(CreateFrame("Frame", nil, UIParent), "body")
	fs:SetText("Hello")
	eq(fs.lastFont, "Fonts\\FRIZQT__.TTF", "readable meanwhile")
	stub.advance(3)
	fail = false
	stub.advance(12)
	eq(fs.lastFont, T.FONTS.regular, "its own font once the file opens")
end)

test("Pathwise: a translated text is not translated twice", function()
	local stub, ns = login("Pathwise", { core = true })
	local real = ns.L
	ns.L = function(s) if s == "Route" then return "Skip" elseif s == "Skip" then return "Wrong" end return real(s) end
	local fs = ns.Theme.Text(CreateFrame("Frame", nil, UIParent), "body")
	fs:SetText("Route")
	eq(fs:GetText(), "Skip", "translated")
	stub.advance(9)
	ns.L = real
	eq(fs:GetText(), "Skip", "and kept")
	ok(rawget(fs, "draws"), "and drawn")
end)

test("the game's own font is never one an addon put in its place", function()
	for given, want in pairs({ ["Interface\\AddOns\\Other\\Fancy.ttf"] = "Fonts\\FRIZQT__.TTF", ["Fonts\\2002.TTF"] = "Fonts\\2002.TTF" }) do
		local seen = {}
		login("PathwiseUI", { setup = function()
			STANDARD_TEXT_FONT = given
			local Widget = getmetatable(UIParent)
			local set = Widget.SetFont
			function Widget:SetFont(file, ...) seen[file] = true return set(self, file, ...) end
		end })
		ok(seen[want], "uses " .. want)
		ok(want == given or not seen[given], "not " .. given)
	end
end)

-- One way in: a font set anywhere else is one nothing looks after.
test("every addon sets its fonts through FontLoad.lua", function()
	local ALLOWED = {
		["PathwiseUI/Skins/Fonts.lua"] = "the game's shared font objects, set again on FONTS_READY",
	}
	local p, files = io.popen('git ls-files "Pathwise*/*.lua"'), 0
	for path in p:lines() do
		if not path:match("/Data/") and not path:match("/Routes/") and not path:match("FontLoad%.lua$") then
			files = files + 1
			local src = assert(io.open(path)):read("*a"):gsub("%-%-[^\n]*", ""):gsub("T%.SetFont%(", "")
			ok(ALLOWED[path] or not src:find("[.:]SetFont%s*[,(]"), path .. " sets a font itself: use T.SetFont")
		end
	end
	p:close()
	ok(files > 100, "looked at every addon: " .. files .. " files")
end)

for _, t in ipairs(tests) do
	local okRun, err = pcall(t.fn)
	if okRun and BLOCKED_EVENTS then
		okRun, err = false, "registers an event Forever blocks for addons: " .. table.concat(BLOCKED_EVENTS, ", ")
	end
	BLOCKED_EVENTS = nil
	-- Anything the addon reported as an error fails the test too.
	if okRun and _G.stub then
		for _, line in ipairs(_G.stub.printed) do
			if tostring(line):find("error|r in", 1, true) then okRun, err = false, "reported: " .. tostring(line) break end
		end
	end
	if okRun then
		results.pass = results.pass + 1
		print("ok    " .. t.name)
	else
		results.fail = results.fail + 1
		print("FAIL  " .. t.name)
		print("      " .. tostring(err))
	end
end
print(("\n%d passed, %d failed"):format(results.pass, results.fail))
if results.fail > 0 then os.exit(1) end
