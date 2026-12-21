-- Pathwise Heal: profiles of clicks, hover keys and spec (Healing/Clicks.lua,
-- the options page, /pwheal profile).
local h = ...
local test, eq, ok, fresh = h.test, h.eq, h.ok, h.fresh

local function priest(s)
	s.player.class = "PRIEST"
	s.units.player.class = "PRIEST"
end

local function frame(ns, unit)
	local b = CreateFrame("Button")
	ns.Heal.NewButton(b)
	ns.Heal.SetUnit(b, unit)
	return b
end

-- The saved variables as the game writes and reads them back: every table
-- written out where it is found (a table in two places comes back as two).
local function reloaded(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = reloaded(x) end
	return out
end

-- Does any table sit in two places? (The game would save it twice.)
local function shared(root)
	local seen, twice = {}, nil
	local function walk(t, path)
		if seen[t] then twice = twice or (seen[t] .. " and " .. path) return end
		seen[t] = path
		for k, x in pairs(t) do if type(x) == "table" then walk(x, path .. "." .. tostring(k)) end end
	end
	walk(root, "saved")
	return twice
end

test("profiles: the clicks you have are Default; a new profile starts empty and is switched to", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	eq(C.Profile(), "Default")
	eq(#C.Profiles(), 1)
	eq(C.Get("1"), "Flash Heal", "Default: the preset")
	ok(C.NewProfile("  PvP  "), "made")
	eq(C.Profile(), "PvP", "switched to it, name trimmed")
	for _, c in ipairs(C.COMBOS) do eq(C.Get(c[1]), nil, "PvP " .. c[1] .. ": empty") end
	eq(b:GetAttribute("type1"), nil, "the frame's left click does nothing yet")
	eq(C.Key(1), nil, "no hover keys")
	-- New spells learned: a clean profile stays clean.
	stub.fire("SPELLS_CHANGED")
	eq(C.Get("1"), nil, "still empty after a refresh")
	-- Assign some.
	C.Set("1", "Power Word: Shield")
	C.SetKey(1, "SHIFT-Q")
	C.SetKeySpell(1, "Dispel Magic")
	eq(b:GetAttribute("spell1"), "Power Word: Shield")
	-- Back to Default: its own clicks and no hover key; then PvP's again.
	ok(C.UseProfile("default"), "any capitals")
	eq(C.Profile(), "Default")
	eq(C.Get("1"), "Flash Heal")
	eq(b:GetAttribute("spell1"), "Flash Heal", "the frame follows")
	eq(C.Key(1), nil, "Default has no hover keys")
	ok(C.UseProfile("PvP"))
	eq(C.Get("1"), "Power Word: Shield")
	eq(select(2, C.Key(1)), "Dispel Magic")
	eq(b:GetAttribute("spell1"), "Power Word: Shield")
	-- Names: none, a taken one (any capitals), too long.
	ok(not C.NewProfile("   "), "no name")
	ok(not C.NewProfile("pvp"), "taken")
	ok(h.lastPrint(stub):find("already a profile named PvP", 1, true), h.lastPrint(stub))
	eq(C.ProfileName(("x"):rep(40)), ("x"):rep(C.MAX_NAME))
	eq(C.ProfileName("Raid |cffff0000red"), "Raid cffff0000red", "no escape codes")
	eq(table.concat(C.Profiles(), ","), "Default,PvP")
end)

test("profiles: each keeps its own spec and preset; the preset fills a clean one when asked", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	C.SetSpec("discipline")
	eq(C.Get("2"), "Power Word: Shield", "Default: Discipline")
	C.NewProfile("Raid")
	eq(C.Spec().key, "holy", "a new profile follows your talents (the first healing spec here)")
	C.Defaults(true)
	eq(C.Get("1"), "Flash Heal", "Use the preset fills it")
	eq(C.Get("2"), "Renew", "Holy's right click")
	C.UseProfile("Default")
	eq(C.Spec().key, "discipline", "Default kept Discipline")
	eq(C.Get("2"), "Power Word: Shield")
end)

test("profiles: kept across a reload, with no table saved twice", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	C.NewProfile("PvE")
	C.Set("1", "Heal")
	C.NewProfile("PvP")
	C.Set("1", "Power Word: Shield")
	C.UseProfile("PvE")
	local saved = _G.PathwiseHealCharSettings
	eq(shared(saved), nil, "no table in two places")
	saved = reloaded(saved)
	-- Next login, with what the game read back.
	local stub2, ns2 = fresh(function(s) priest(s) _G.PathwiseHealCharSettings = saved end)
	local C2 = ns2.HealClicks
	eq(C2.Profile(), "PvE")
	eq(table.concat(C2.Profiles(), ","), "Default,PvE,PvP")
	eq(C2.Get("1"), "Heal")
	C2.Set("1", "Greater Heal") -- an edit after the reload
	C2.UseProfile("PvP")
	eq(C2.Get("1"), "Power Word: Shield")
	C2.UseProfile("PvE")
	eq(C2.Get("1"), "Greater Heal", "the edit stuck to PvE")
	C2.UseProfile("Default")
	eq(C2.Get("1"), "Flash Heal")
end)

test("profiles: switching in a fight changes the frames once it ends", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	C.NewProfile("PvP")
	C.Set("1", "Renew")
	C.UseProfile("Default")
	stub.combat = true
	C.UseProfile("PvP")
	eq(C.Get("1"), "Renew", "the options show PvP's")
	eq(b:GetAttribute("spell1"), "Flash Heal", "the frame keeps Default's until the fight ends")
	ok(h.lastPrint(stub):find("change when this fight ends", 1, true), h.lastPrint(stub))
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	eq(b:GetAttribute("spell1"), "Renew")
end)

test("profiles: delete one (not the last); deleting the active one switches", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	ok(not C.DeleteProfile("Default"), "the last one stays")
	C.NewProfile("PvP")
	C.NewProfile("Raid")
	ok(C.DeleteProfile("pvp"))
	eq(table.concat(C.Profiles(), ","), "Default,Raid")
	ok(C.DeleteProfile("Raid"), "the active one")
	eq(C.Profile(), "Default", "switched to what's left")
	eq(C.Get("1"), "Flash Heal")
	ok(not C.DeleteProfile("Nope"))
end)

test("profiles: /pwheal profile switches (a macro works too) or lists them", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	C.NewProfile("PvP")
	SlashCmdList.PATHWISEHEAL("profile default")
	eq(C.Profile(), "Default")
	ok(h.lastPrint(stub):find("profile: Default", 1, true), h.lastPrint(stub))
	SlashCmdList.PATHWISEHEAL("profile PvP")
	eq(C.Profile(), "PvP")
	SlashCmdList.PATHWISEHEAL("profile Arena")
	eq(C.Profile(), "PvP", "unknown: no change")
	ok(h.lastPrint(stub):find("no profile named Arena", 1, true), h.lastPrint(stub))
	SlashCmdList.PATHWISEHEAL("profile")
	ok(h.lastPrint(stub):find("Yours: Default, PvP", 1, true), h.lastPrint(stub))
end)

test("profiles: the options page names, saves, switches and deletes them, its controls in line", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	ns.Config.Show("heal")
	local function row(label)
		for _, f in ipairs(stub.frames) do
			if f.shown and f.label and f.label.GetText and f.label:GetText() == label then return f end
		end
	end
	local texts = table.concat(stub.texts(), " | ")
	ok(texts:find("Profiles", 1, true) and texts:find("Keybinds", 1, true), texts)
	ok(not row("Delete this profile"), "one profile: nothing to delete")
	-- Default to start; Create a profile opens a box to name it, with Save.
	eq(row("Profile").control.pwText:GetText(), "Default", "Default to start")
	ok(not row("Name your profile"), "no name box until you ask")
	ok(stub.clickLabel("Create a profile"))
	local field = row("Name your profile")
	ok(field and field.box, "a box to name it")
	eq(field.control.pwText:GetText(), "Save")
	-- Lined up: the box and Save take a click box's width; dropdowns too.
	eq(field.box:GetWidth() + 6 + field.control:GetWidth(), 190, "box and button: 190 wide together")
	eq(row("Profile").control:GetWidth(), 190, "the profile dropdown")
	eq(row("Spec").control:GetWidth(), 190, "the spec dropdown")
	eq(row("Left click").box:GetWidth(), 190, "a keybind's box")
	-- Cancel closes it, nothing made.
	ok(stub.clickLabel("Cancel"))
	ok(not row("Name your profile"), "closed")
	eq(#C.Profiles(), 1)
	-- Save with no name: it stays open.
	ok(stub.clickLabel("Create a profile"))
	field = row("Name your profile")
	field.control.scripts.OnClick(field.control)
	eq(#C.Profiles(), 1, "no name, no profile")
	ok(row("Name your profile"), "still open")
	-- Named and saved: in the list, switched to, empty.
	field.box:SetText("Raid healing")
	field.control.scripts.OnClick(field.control)
	eq(C.Profile(), "Raid healing", "saved and switched to")
	eq(table.concat(C.Profiles(), ","), "Default,Raid healing", "in the list")
	ok(not row("Name your profile"), "the box goes")
	eq(row("Profile").control.pwText:GetText(), "Raid healing")
	ok(not row("Left click"), "starts empty: no keybinds")
	ok(row("New keybind"), "Create a keybind, to make its own")
	-- The dropdown switches back.
	local drop = row("Profile")
	ok(drop and drop.control.pwOnPick, "the profile dropdown")
	drop.control.pwOnPick("Default")
	eq(C.Profile(), "Default")
	eq(row("Left click").box:GetText(), "Flash Heal", "Default's own clicks")
	-- Delete asks twice.
	ok(row("Delete this profile"), "two profiles: Delete")
	ok(stub.clickLabel("Delete Default"))
	eq(#C.Profiles(), 2, "not yet")
	ok(row("Delete Default?"), "asks")
	ok(stub.clickLabel("Delete for good"))
	eq(table.concat(C.Profiles(), ","), "Raid healing")
end)
