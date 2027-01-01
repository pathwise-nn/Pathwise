-- Tests for Pathwise Heal's healing frames: off by default, a healer asked once, the
-- frames (health, heals on the way, text, range, dispels, HoTs) with secret
-- values, click-casting, and their options page.
local h = ...
local test, eq, near, ok, fresh = h.test, h.eq, h.near, h.ok, h.fresh

local function contains(list, text)
	for _, t in ipairs(list) do if tostring(t):find(text, 1, true) then return true end end
	return false
end

local function priest(s)
	s.player.class = "PRIEST"
	s.units.player.class = "PRIEST"
end

-- A frame as the group header would make it, showing `unit`.
local function frame(ns, unit)
	local b = CreateFrame("Button")
	ns.Heal.NewButton(b)
	ns.Heal.SetUnit(b, unit)
	return b
end

test("healing: off by default; a mage is never asked", function()
	local stub, ns = fresh()
	eq(ns.Get("heal.enabled"), false)
	ok(not _G.PathwiseHeal_Prompt, "no question for a mage")
	ok(not (_G.PathwiseHeal_Frames and _G.PathwiseHeal_Frames.shown), "no frames")
end)

test("healing: a healer is asked once; Turn on sets up their class's clicks", function()
	local stub, ns = fresh(priest)
	local p = _G.PathwiseHeal_Prompt
	ok(p and p.shown, "a priest is asked")
	ok(table.concat(stub.texts(), "|"):find("You're playing a Priest", 1, true), table.concat(stub.texts(), " | "))
	ok(stub.clickLabel("Turn on"))
	eq(ns.Get("heal.enabled"), true)
	ok(not p.shown, "the question goes")
	ok(_G.PathwiseHeal_Frames.shown and _G.PathwiseHeal_Header.shown, "frames on")
	eq(_G.PathwiseHeal_Header:GetAttribute("template"), "PathwiseHeal_ButtonTemplate")
	eq(_G.PathwiseHeal_Header:GetAttribute("showSolo"), true)
	local C = ns.HealClicks
	eq(C.Get("1"), "Flash Heal", "left: the quick heal")
	eq(C.Get("shift-2"), "Dispel Magic", "shift + right: cleanse")
	eq(C.Get("2"), "Renew")
	eq(C.Get("ctrl-1"), C.TARGET)
	-- Next login on this character: not asked again.
	ns.Set("heal.enabled", false)
	ns.Fire("READY")
	ok(not p.shown, "asked once")
end)

test("healing: a frame draws health, heals on the way and what's missing, secret values too", function()
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Brakk", class = "WARRIOR", player = true, health = s.Secret(700), max = s.Secret(1000), ptype = "RAGE" }
		UnitGetIncomingHeals = function(u) return u == "party1" and s.Secret(150) or nil end
		UnitHealthMissing = function(u) return s.Secret(300) end
		C_StringUtil = { TruncateWhenZero = function(v) local n = v.value or v return s.Secret(n == 0 and "" or ("-" .. n)) end }
	end)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "party1")
	eq(stub.shown(b.name), "Brakk")
	ok(issecretvalue(b.health.value), "secret health passed straight to the bar")
	eq(stub.shown(b.value), "-300", "what they need")
	ok(b.incoming.shown and issecretvalue(b.incoming.value), "heals on the way, secret, on their own bar")
	near(b.health.barColor[1], 0.78, 1e-6, "warrior brown")
	eq(b.power:GetAlpha(), 0, "no mana bar for rage")
	stub.units.party1.offline = true
	ns.Heal.Update(b)
	eq(stub.shown(b.value), "Offline")
	ok(not b.incoming.shown)
	ns.Set("heal.color", "green")
	stub.units.party1.offline = false
	ns.Heal.Update(b)
	near(b.health.barColor[1], ns.Theme.Color("success")[1], 1e-6, "green")
	UnitGetIncomingHeals, UnitHealthMissing, C_StringUtil = nil, nil, nil
end)

test("healing: out of range fades, chosen by the game when the answer is secret", function()
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Nimble", class = "ROGUE", player = true, health = 500, max = 1000 }
		UnitInRange = function() return s.Secret(false), true end
		C_CurveUtil = { EvaluateColorValueFromBoolean = function(v, yes, no) return s.Secret(v.value and yes or no) end }
	end)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "party1")
	ok(issecretvalue(b.alpha) and b.alpha.value == 0.4, "faded, by the game")
	ns.Set("heal.range", false)
	ns.Heal.Update(b)
	eq(b.alpha, 1)
	UnitInRange, C_CurveUtil = nil, nil
end)

test("healing: debuffs you can cleanse color the edge; HoTs show; nothing read in combat", function()
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Lumen", class = "PRIEST", player = true, health = 900, max = 1000 }
		s.auras.party1 = {
			["HARMFUL|RAID"] = { { dispelName = "Poison", icon = 1 }, { dispelName = "Magic", icon = 2 } },
			["HELPFUL|PLAYER"] = { { icon = 135953, duration = 15 }, { icon = 1, duration = 3600 } },
		}
		C_RestrictedActions = { IsAddOnRestrictionActive = function(id) return s.combat end }
		Enum.AddOnRestrictionType = { Combat = 1 }
	end)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "party1")
	ok(b.dispel.edges[1].shown, "an edge")
	near(b.dispel.edges[1].color[1], ns.Theme.Color("magic")[1], 1e-6, "magic before poison")
	ok(b.hots[1].shown and b.hots[1].texture == 135953, "your Renew")
	ok(not b.hots[2].shown, "an hour-long buff is not a HoT")
	stub.combat = true
	ns.Heal.Update(b)
	ok(not b.hots[1].shown, "in combat auras aren't read")
	C_RestrictedActions = nil
end)

test("healing: clicks are the frame's own attributes, and wait for the end of combat", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	eq(b:GetAttribute("type1"), "spell")
	eq(b:GetAttribute("spell1"), "Flash Heal")
	eq(b:GetAttribute("type2"), "spell")
	eq(b:GetAttribute("ctrl-type1"), "target")
	eq(b:GetAttribute("type3"), "spell")
	eq(b:GetAttribute("spell3"), "Power Word: Shield")
	eq(C.Parse("  menu "), C.MENU)
	eq(C.Parse(""), nil)
	eq(b:GetAttribute("alt-spell1"), "Prayer of Healing", "the Holy preset's group heal")
	stub.combat = true
	C.Set("alt-1", "Lesser Heal")
	eq(b:GetAttribute("alt-spell1"), "Prayer of Healing", "not changed in combat")
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	eq(b:GetAttribute("alt-spell1"), "Lesser Heal", "once combat ends")
	C.Set("1", nil)
	eq(b:GetAttribute("type1"), nil, "cleared")
end)

test("healing: every mouse button, alone or with any of Alt, Ctrl and Shift, can be a click", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	eq(#C.COMBOS, 40, "5 buttons, alone and with each mix of 3 modifiers")
	local seen, labels = {}, {}
	for _, c in ipairs(C.COMBOS) do
		ok(not seen[c[1]], "listed once: " .. c[1])
		ok(not labels[c[2]], "its own label: " .. c[2])
		seen[c[1]], labels[c[2]] = true, true
	end
	for _, mod in ipairs({ "", "shift-", "ctrl-", "alt-", "ctrl-shift-", "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-" }) do
		for button = 1, 5 do ok(seen[mod .. button], "listed: " .. mod .. button) end
	end
	-- Grouped by modifier, labelled the way the game names the modifiers.
	eq(C.ComboLabel("4"), "Mouse button 4")
	eq(C.ComboLabel("shift-1"), "Shift + Left click")
	eq(C.ComboLabel("ctrl-shift-4"), "Ctrl + Shift + Mouse button 4")
	eq(C.ComboLabel("alt-ctrl-shift-5"), "Alt + Ctrl + Shift + Mouse button 5")
	eq(C.COMBOS[6][1], "shift-1", "the plain five, then Shift's")
	-- What you press -> a click (mouse buttons 1-5) or a hover key (the rest).
	eq(select(2, C.FromChord("BUTTON1")), "1")
	eq(select(2, C.FromChord("SHIFT-BUTTON3")), "shift-3")
	eq(select(2, C.FromChord("ALT-CTRL-SHIFT-BUTTON4")), "alt-ctrl-shift-4")
	eq(C.FromChord("CTRL-BUTTON5"), "click")
	eq(C.FromChord("BUTTON6"), "key", "button 6 and up: a key binding")
	eq(C.FromChord("SHIFT-MOUSEWHEELUP"), "key", "the wheel: a key binding")
	eq(C.FromChord("Q"), "key")
	eq(C.KeyLabel("SHIFT-MOUSEWHEELUP"), "Shift + Mouse wheel up")
	eq(C.KeyLabel("CTRL-BUTTON6"), "Ctrl + Mouse button 6")
	-- Unbound ones are nothing on the frame; bound, they work like the rest,
	-- two modifiers at once too (the game's prefix order: alt-ctrl-shift-).
	eq(C.Get("shift-3"), nil)
	eq(b:GetAttribute("shift-type3"), nil)
	C.Set("shift-3", "Renew")
	C.Set("ctrl-4", C.TARGET)
	C.Set("ctrl-shift-5", "Flash Heal(Rank 1)")
	eq(b:GetAttribute("shift-type3"), "spell")
	eq(b:GetAttribute("shift-spell3"), "Renew")
	eq(b:GetAttribute("ctrl-type4"), "target")
	eq(b:GetAttribute("ctrl-shift-type5"), "spell")
	eq(b:GetAttribute("ctrl-shift-spell5"), "Flash Heal(Rank 1)")
	eq(b:GetAttribute("spell1"), "Flash Heal", "the others unchanged")
	C.Set("ctrl-shift-5", nil)
	eq(b:GetAttribute("ctrl-shift-type5"), nil, "removed: nothing on the frame")
end)

test("healing: a lower spell rank, typed or dragged from the spellbook, stays that rank", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	for _, typed in ipairs({ "Lesser Heal(Rank 1)", "Lesser Heal (Rank 1)", "lesser heal [rank 1]", "Lesser Heal rank 1",
		"Lesser Heal r1", "Lesser Heal (1)" }) do
		eq(C.Parse(typed), (typed:sub(1, 1) == "l" and "lesser heal" or "Lesser Heal") .. "(Rank 1)", typed)
	end
	eq(C.Parse("Power Word: Shield"), "Power Word: Shield", "no rank: as typed")
	-- Lesser Heal: Rank 1 is 2050, Rank 3 (your highest) is 2053.
	local names, ranks = { [2050] = "Lesser Heal", [2053] = "Lesser Heal" }, { [2050] = "Rank 1", [2053] = "Rank 3" }
	local cursor
	_G.GetCursorInfo = function() if cursor then return "spell", 12, "spell", cursor end end
	_G.ClearCursor = function() cursor = nil end
	_G.C_Spell = {
		GetSpellName = function(id) return names[id] end,
		GetSpellSubtext = function(id) return ranks[id] end,
		GetSpellInfo = function(n) if n == "Lesser Heal" then return { name = n, spellID = 2053 } end end,
	}
	cursor = 2050
	eq(C.FromCursor(), "Lesser Heal(Rank 1)", "Rank 1 dragged")
	eq(cursor, nil, "the cursor is cleared")
	cursor = 2053
	eq(C.FromCursor(), "Lesser Heal", "the top rank: the bare name, so it keeps up")
	C.Set("alt-1", "Lesser Heal(Rank 1)")
	eq(frame(ns, "player"):GetAttribute("alt-spell1"), "Lesser Heal(Rank 1)", "cast at that rank")
	_G.C_Spell, _G.GetCursorInfo, _G.ClearCursor = nil, nil, nil
end)

test("healing: its options page, typing a spell, and move mode", function()
	local stub, ns = fresh(priest)
	ns.Config.Show("heal")
	ok(contains(stub.texts(), "Turn them on to set them up"), "short while off")
	ns.Set("heal.enabled", true)
	local texts = stub.texts()
	ok(contains(texts, "Keybinds") and contains(texts, "Shift + Left click") and contains(texts, "Heals on the way"), table.concat(texts, " | "))
	ok(stub.clickLabel("By health"))
	eq(ns.Get("heal.color"), "health")
	-- Typing a spell in a box.
	local box
	for _, f in ipairs(stub.frames) do
		if f.kind == "EditBox" and f.shown and f.parent and f.parent.label and f.parent.label:GetText() == "Alt + Right click" then box = f end
	end
	ok(box, "a box for Alt + right")
	box:SetText("Abolish Disease")
	box.scripts.OnEnterPressed(box)
	eq(ns.HealClicks.Get("alt-2"), "Abolish Disease")
	box.scripts.OnEnter(box)
	eq(GameTooltip.text, "Spell ranks", "hovering a box explains ranks")
	SlashCmdList.PATHWISEHEAL("move")
	ok(ns.Heal.Unlocked(), "/pwheal move: the frames move")
	ok(stub.clickLabel("Done"))
end)

-- Spec presets ------------------------------------------------------------

local function as(class)
	return function(s)
		s.player.class = class
		s.units.player.class = class
	end
end

test("healing presets: every healing spec, one layout, target and menu always reachable", function()
	local _, ns = fresh()
	local C = ns.HealClicks
	local want = { PRIEST = { "holy", "discipline" }, DRUID = { "restoration" }, SHAMAN = { "restoration" }, PALADIN = { "holy" } }
	for class, keys in pairs(want) do
		ok(ns.Heal.HEALERS[class], class .. " is asked")
		local specs = C.Specs(class)
		eq(#specs, #keys, class .. " specs")
		for i, key in ipairs(keys) do
			local s = specs[i]
			eq(s.key, key)
			eq(s.binds["ctrl-1"][1], C.TARGET, class .. " " .. key .. ": ctrl + left targets")
			eq(s.binds["ctrl-2"][1], C.MENU, class .. " " .. key .. ": ctrl + right opens the menu")
			for _, combo in ipairs({ "1", "shift-1", "shift-2", "alt-1" }) do
				ok(s.binds[combo] and #s.binds[combo] > 0, class .. " " .. key .. ": " .. combo)
			end
			for combo in pairs(s.binds) do
				local known = false
				for _, c in ipairs(C.COMBOS) do if c[1] == combo then known = true end end
				ok(known, class .. " " .. key .. ": " .. combo .. " is a combo")
			end
		end
	end
	eq(C.Specs("WARRIOR")[1].key, "support", "non-healers: target and menu")
	eq(C.Specs("MAGE")[1].binds["shift-2"][1], "Remove Lesser Curse")
end)

test("healing presets: each healing class gets its spec's spells", function()
	local cases = {
		{ "DRUID", { ["1"] = "Regrowth", ["2"] = "Rejuvenation", ["shift-2"] = "Remove Curse", ["alt-1"] = "Wild Growth", ["alt-2"] = "Abolish Poison" } },
		{ "SHAMAN", { ["1"] = "Lesser Healing Wave", ["2"] = "Riptide", ["alt-1"] = "Chain Heal", ["shift-2"] = "Cure Poison" } },
		{ "PALADIN", { ["1"] = "Flash of Light", ["2"] = "Holy Shock", ["shift-2"] = "Cleanse", ["shift-3"] = "Light's Vigil", ["alt-1"] = "Oath of Light", ["4"] = "Lay on Hands" } },
		{ "PRIEST", { ["1"] = "Flash Heal", ["2"] = "Renew", ["alt-1"] = "Prayer of Healing", ["4"] = "Prayer of Mending", ["5"] = "Divine Grace" } },
	}
	for _, case in ipairs(cases) do
		local _, ns = fresh(as(case[1]))
		ns.Set("heal.enabled", true)
		for combo, spell in pairs(case[2]) do eq(ns.HealClicks.Get(combo), spell, case[1] .. " " .. combo) end
	end
end)

test("healing presets: Discipline from your talents; choosing a spec swaps its spells, not yours", function()
	local stub, ns = fresh(function(s) as("PRIEST")(s) s.talents = { 21, 0, 0 } end)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local spec, how = C.Spec()
	eq(spec.key, "discipline")
	eq(how, "auto")
	eq(C.Get("2"), "Power Word: Shield", "Discipline: shield on right click")
	eq(C.Get("4"), "Penance")
	C.Set("5", "Resurrection") -- your own
	C.SetSpec("holy")
	eq(C.Get("2"), "Renew", "Holy's right click")
	eq(C.Get("4"), "Prayer of Mending")
	eq(C.Get("5"), "Resurrection", "your own click stays")
	C.SetSpec("auto")
	eq(C.Spec().key, "discipline", "back to your talents")
	-- Shadow points: the first healing spec.
	stub.talents = { 0, 0, 31 }
	C.Data().spec = nil
	eq(C.Spec().key, "holy")
end)

test("healing presets: spells you learn later fill in by themselves; cleared clicks stay empty", function()
	local stub, ns = fresh(function(s)
		as("PRIEST")(s)
		s.spellNames = { ["Lesser Heal"] = true, ["Renew"] = true, ["Power Word: Shield"] = true, ["Dispel Magic"] = true }
	end)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	eq(C.Get("1"), "Lesser Heal", "the heal you know at this level")
	eq(C.Get("4"), nil, "Prayer of Mending not learned yet")
	eq(C.Get("alt-1"), nil, "nor Prayer of Healing")
	C.Set("alt-2", nil) -- you empty this one
	stub.spellNames["Flash Heal"] = true
	stub.spellNames["Prayer of Mending"] = true
	stub.spellNames["Cure Disease"] = true
	stub.fire("LEARNED_SPELL_IN_SKILL_LINE")
	eq(C.Get("1"), "Flash Heal", "upgraded to the quick heal")
	eq(C.Get("4"), "Prayer of Mending", "the talent, once learned")
	eq(b:GetAttribute("spell4"), "Prayer of Mending", "on the frame too")
	eq(C.Get("alt-2"), nil, "a click you emptied stays empty")
	-- Learned in combat: waits for the end of the fight.
	stub.spellNames["Divine Grace"] = true
	stub.combat = true
	stub.fire("SPELLS_CHANGED")
	eq(b:GetAttribute("spell5"), nil, "not in combat")
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	eq(b:GetAttribute("spell5"), "Divine Grace")
end)

test("healing presets: the options page has a spec dropdown and names the talents", function()
	local stub, ns = fresh(as("PALADIN"))
	ns.Set("heal.enabled", true)
	ns.Config.Show("heal")
	local texts = stub.texts()
	ok(contains(texts, "Spec") and contains(texts, "Holy preset"), table.concat(texts, " | "))
	ok(contains(texts, "Holy Shock: Holy talent"), "talent notes")
	ok(contains(texts, "Use the Holy preset"), "the reset button names the spec")
end)

test("help and feedback: the website and Discord, in Pathwise Heal's own options", function()
	local stub, ns = fresh()
	ns.Config.Show("help")
	local found = {}
	for _, f in ipairs(stub.frames) do
		if f.kind == "EditBox" and f.shown and (not f.parent or f.parent.shown) and rawget(f, "text") then found[f.text] = true end
	end
	ok(found["https://pathwise.quest/report"], "the report link")
	ok(found["https://discord.gg/hSDjBrG8EK"], "the Discord invite")
end)

test("healing: left click heals; a character 0.2.22 moved to left click targets moves back by itself", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local d = C.Data()
	-- As 0.2.22 left it: the preset's heal on Ctrl + left, Target on left.
	d.binds["1"], d.auto["1"] = C.TARGET, C.TARGET
	d.binds["ctrl-1"], d.auto["ctrl-1"] = "Flash Heal", "Flash Heal"
	d.binds["2"] = "Greater Heal" -- one you set yourself
	C.Refresh() -- next login
	eq(C.Get("1"), "Flash Heal", "left click heals again")
	eq(C.Get("ctrl-1"), C.TARGET)
	eq(C.Get("2"), "Greater Heal", "your own click stays")
	ns.Config.Show("heal")
	ok(not table.concat(stub.texts(), "|"):find("Left click targets", 1, true), "no Left click targets option")
end)

test("healing: left click heals; a character 0.2.22 moved to left click targets moves back by itself", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local d = C.Data()
	-- As 0.2.22 left it: the preset's heal on Ctrl + left, Target on left.
	d.binds["1"], d.auto["1"] = C.TARGET, C.TARGET
	d.binds["ctrl-1"], d.auto["ctrl-1"] = "Flash Heal", "Flash Heal"
	d.binds["2"] = "Greater Heal" -- one you set yourself
	C.Refresh() -- next login
	eq(C.Get("1"), "Flash Heal", "left click heals again")
	eq(C.Get("ctrl-1"), C.TARGET)
	eq(C.Get("2"), "Greater Heal", "your own click stays")
	ns.Config.Show("heal")
	ok(not table.concat(stub.texts(), "|"):find("Left click targets", 1, true), "no Left click targets option")
end)

test("look: the question and the options window are rounded; the healing frames stay square", function()
	local stub, ns = fresh(priest)
	local p = _G.PathwiseHeal_Prompt
	eq(p.pwRadius, 10, "the question: a rounded window")
	ok(p.pwGround.pieces, "its ground pieced")
	eq(p.pwBorder.pieces[1].texture, "Interface\\AddOns\\Pathwise_Heal\\Media\\corner-line", "from this addon's own media")
	ok(stub.clickLabel("Turn on"))
	local f = frame(ns, "player")
	ok(not f.pwRadius and not f.pwGround.pieces, "a healing frame: square")
	ns.Config.Show()
	local c = _G.PathwiseHealConfig
	ok(c.pwRadius == 10 and c.pwGrip and c.pwPin, "its options: rounded, a grip and a pin")
	c.pwPin.scripts.OnClick(c.pwPin)
	eq(ns.Get("config.locked"), true, "pinned in its own settings")
end)

test("healing: a role icon top left: the game's role, a main tank, or a class's only role", function()
	local roles, avail, raidRole = {}, {}, {}
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Brakk", class = "WARRIOR", player = true, health = 900, max = 1000 }
		s.units.party2 = { name = "Ilyra", class = "MAGE", player = true, health = 900, max = 1000 }
		s.units.party3 = { name = "Fern", class = "DRUID", player = true, health = 900, max = 1000 }
	end)
	_G.UnitGroupRolesAssigned = function(u) return roles[u] or "NONE" end
	_G.UnitGetAvailableRoles = function(u) local a = avail[u] or { true, true, true } return a[1], a[2], a[3] end
	_G.UnitInRaid = function(u) return raidRole[u] and 1 or nil end
	_G.GetRaidRosterInfo = function() return "x", 0, 1, 60, "Warrior", "WARRIOR", "", true, false, "MAINTANK" end
	ns.Set("heal.enabled", true)
	local function shown(unit)
		local b = CreateFrame("Button")
		ns.Heal.NewButton(b)
		b.role.SetAtlas = function(self, a) self.atlas = a end
		ns.Heal.SetUnit(b, unit)
		return b.role.shown and b.role.atlas or nil, b
	end
	roles.party1 = "TANK"
	local atlas, b = shown("party1")
	eq(atlas, "UI-LFG-RoleIcon-Tank-Micro-GroupFinder", "the role the game has")
	eq(b.role.points[1] and b.role.points[1][1], "TOPLEFT")
	avail.party2 = { false, false, true }
	eq(shown("party2"), "UI-LFG-RoleIcon-DPS-Micro-GroupFinder", "a mage only deals damage")
	eq(shown("party3"), nil, "a druid with no role set: none")
	raidRole.party3 = true
	eq(shown("party3"), "UI-LFG-RoleIcon-Tank-Micro-GroupFinder", "a raid's main tank")
	raidRole.party3 = nil
	roles.party3 = "HEALER"
	local _, druid = shown("party3")
	eq(druid.role.atlas, "UI-LFG-RoleIcon-Healer-Micro-GroupFinder")
	-- In a fight the game hides it: the last one read stays.
	_G.UnitGroupRolesAssigned = function() return stub.Secret("HEALER") end
	ns.Heal.Update(druid)
	ok(druid.role.shown, "kept in a fight")
	eq(druid.role.atlas, "UI-LFG-RoleIcon-Healer-Micro-GroupFinder")
	-- Off.
	ns.Set("heal.role", false)
	ns.Heal.Update(druid)
	ok(not druid.role.shown, "turned off")
	_G.UnitGroupRolesAssigned, _G.UnitGetAvailableRoles, _G.UnitInRaid, _G.GetRaidRosterInfo = nil, nil, nil, nil
end)
