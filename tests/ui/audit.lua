-- Tests for what the December 2026 look through Pathwise UI found, against
-- the live client's own code (1.60.1.71619).
local h = ...
local test, eq, near, ok, fresh = h.test, h.eq, h.near, h.ok, h.fresh

local function withTarget(s)
	s.units.target = { name = "Gnoll Brute", level = 20, reaction = 2, health = 100, max = 100 }
end

-- The game's custom aura containers, as far as the frames use them.
local function containers(s)
	s.boxes = {}
	AuraContainerInbound = {}
	local make = CreateFrame
	CreateFrame = function(kind, name, parent, template)
		if kind ~= "AuraContainer" then return make(kind, name, parent, template) end
		if s.refuse then error("not allowed") end
		local c = make("Frame", nil, parent)
		rawset(c, "groups", {})
		rawset(c, "updates", 0)
		function c:AddAuraGroup(key, filter, opts)
			self.groups[key] = { filter = filter, opts = opts }
			local btn = make("Button", nil, c)
			btn.SetIcon = function(_, t) btn.pwIconSet = t end
			btn.SetDurationCooldown = function(_, t) btn.pwCdSet = t end
			opts.initializeFrame(btn)
			self.groups[key].button = btn
		end
		function c:SetAuraGroupFilterString(key, filter) self.groups[key].filter = filter end
		function c:SetFlowLayoutAnchorPoint() end
		function c:SetFlowLayoutGrowthDirection() end
		function c:SetUnit(u) rawset(self, "unit", u) end
		function c:SetEnabled(on) rawset(self, "enabled", on) end
		function c:UpdateAllAuras() self.updates = self.updates + 1 end
		s.boxes[#s.boxes + 1] = c
		return c
	end
	return function() CreateFrame, AuraContainerInbound = make, nil end
end

test("audit: in a fight the game's own containers draw your auras and your target's, and hand back after", function()
	local done
	local stub, ns = fresh(function(s)
		withTarget(s)
		s.auras.target = { ["HARMFUL|INCLUDE_NAME_PLATE_ONLY"] = { { auraInstanceID = 1, icon = 11, duration = 10, expirationTime = 5 } } }
		done = containers(s)
	end)
	local f = ns.Units.frames.target
	ok(f.pwBox and not f.pwBox:IsShown(), "made before the fight, out of sight")
	eq(f.pwBox.groups.debuffs.filter, "HARMFUL|INCLUDE_NAME_PLATE_ONLY")
	eq(f.pwBox.groups.buffs.filter, "HELPFUL")
	eq(f.pwBox.groups.debuffs.opts.layout.forceNewLine, true, "debuffs under the buffs")
	local btn = f.pwBox.groups.debuffs.button
	ok(btn.pwIconSet and btn.pwCdSet, "an icon and its time")
	ok(f.auras.icons[1]:IsShown(), "between fights: our row")
	stub.fire("PLAYER_REGEN_DISABLED")
	stub.combat = true
	ok(f.pwBox:IsShown() and f.pwBox.enabled, "the game's in the fight")
	eq(f.pwBox.unit, "target")
	ok(not f.auras.icons[1]:IsShown(), "not both")
	local n = f.pwBox.updates
	stub.fire("PLAYER_TARGET_CHANGED")
	eq(f.pwBox.updates, n + 1, "a new target: looked at again")
	ns.Set("units.onlyMyDebuffs", true)
	eq(f.pwBox.groups.debuffs.filter, "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY")
	ok(f.pwBox:IsShown())
	ns.Set("units.onlyMyDebuffs", false)
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	ok(not f.pwBox:IsShown() and f.auras.icons[1]:IsShown(), "ours again")
	done()
end)

test("audit: a client that refuses the containers keeps our rows in the fight", function()
	local done
	local stub, ns = fresh(function(s)
		withTarget(s)
		s.refuse = true
		s.auras.target = { ["HARMFUL|INCLUDE_NAME_PLATE_ONLY"] = { { auraInstanceID = 1, icon = 11, duration = 10, expirationTime = 5 } } }
		done = containers(s)
	end)
	stub.fire("PLAYER_REGEN_DISABLED")
	stub.combat = true
	ok(ns.Units.frames.target.auras.icons[1]:IsShown())
	stub.combat = false
	done()
end)

test("audit: a cooldown with secret times goes to the button as the game's duration", function()
	local stub, ns = fresh()
	local given, plain
	local b = { action = 12, cooldown = { SetCooldown = function(_, s, d) plain = { s, d } end,
		SetCooldownFromDurationObject = function(_, d) given = d end } }
	local was = C_ActionBar
	C_ActionBar = { GetActionCooldownDuration = function(a) return "duration of " .. a end }
	ns.Bars.SecretCooldowns(b)
	b.cooldown:SetCooldown(100, 8, 1)
	eq(plain[2], 8, "plain numbers as ever")
	eq(given, nil)
	b.cooldown:SetCooldown(stub.Secret(100), stub.Secret(8), 1)
	eq(given, "duration of 12")
	C_ActionBar = was
end)

test("audit: the leave button and a shaman's totems outlive the game's frames; Quick Keybind knows our buttons", function()
	local stub, ns = fresh(function(s)
		MainActionBar = CreateFrame("Frame", "MainActionBar")
		MainMenuBarVehicleLeaveButton = CreateFrame("Button", "MainMenuBarVehicleLeaveButton", MainActionBar)
		PlayerFrame = CreateFrame("Frame", "PlayerFrame")
		TotemFrame = CreateFrame("Frame", "TotemFrame", PlayerFrame)
		for _, f in ipairs({ MainActionBar, MainMenuBarVehicleLeaveButton, PlayerFrame, TotemFrame }) do
			f.GetParent = function(self) return self.parent end
		end
	end)
	ok(MainActionBar.parent ~= UIParent, "the bar is put away")
	eq(MainMenuBarVehicleLeaveButton.parent, UIParent)
	eq(TotemFrame.parent, UIParent)
	eq(TotemFrame.ignoreFramePositionManager, true)
	eq(TotemFrame.points[1][2], ns.Units.frames.player, "beside yours")
	local b = ns.Bars.bars[1].buttons[3]
	eq(b.commandName, b.pwBinding)
	MainActionBar, MainMenuBarVehicleLeaveButton, PlayerFrame, TotemFrame = nil, nil, nil, nil
end)

test("audit: a slider keeps hold of the mouse: the page draws again when you let go", function()
	local stub, ns = fresh()
	SlashCmdList.PATHWISEUI("")
	ns.Config.Show("bars")
	local s
	for _, f in ipairs(stub.frames) do if rawget(f, "ValueAt") and f:IsShown() and not s then s = f end end
	ok(s, "a slider")
	local renders, was = 0, ns.Config.Render
	ns.Config.Render = function() renders = renders + 1 return was() end
	GetCursorPosition = function() return 10, 10 end
	s.ValueAt = function() return nil end
	s.scripts.OnMouseDown(s)
	ns.Set("bars.size", 40)
	ns.Set("bars.size", 42)
	eq(renders, 0, "not while it is held")
	ok(s:IsShown(), "still there")
	s.scripts.OnMouseUp(s)
	eq(renders, 1, "once, after")
	ns.Set("bars.size", 36)
	eq(renders, 2, "and as ever without one")
	GetCursorPosition = nil
end)

test("audit: a nameplate's interrupted cast turns red, whichever event comes first", function()
	for _, order in ipairs({ { "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_STOP" }, { "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED" } }) do
		local stub, ns = fresh()
		stub.addPlate("nameplate1", { name = "Gnoll Mystic", level = 20, reaction = 2, health = 10, max = 10 })
		stub.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		local f = ns.Plates.plates.nameplate1
		stub.casts.nameplate1 = { name = "Lightning Bolt", texture = 136048, start = stub.now * 1000, finish = stub.now * 1000 + 3000 }
		stub.fire("UNIT_SPELLCAST_START", "nameplate1")
		ok(f.castbar:IsShown())
		stub.casts.nameplate1 = nil
		for _, ev in ipairs(order) do stub.fire(ev, "nameplate1") end
		eq(stub.shown(f.castbar.text), "Interrupted", order[1] .. " first")
	end
end)

test("audit: a plate is dressed once, not by the event and the game's handler both", function()
	local stub, ns = fresh()
	local n, was = 0, ns.Plates.Update
	ns.Plates.Update = function(f) n = n + 1 return was(f) end
	stub.addPlate("nameplate1", { name = "Gnoll", level = 20, reaction = 2, health = 10, max = 10 })
	ns.Plates.Added("nameplate1")
	ns.Plates.Added("nameplate1")
	eq(n, 1)
	ns.Plates.Removed("nameplate1")
	ns.Plates.Added("nameplate1")
	eq(n, 2, "gone and back: again")
end)

test("audit: whether a cast can be interrupted, when secret: the game picks the color", function()
	local stub, ns = fresh(withTarget)
	local f = ns.Units.frames.target
	local picked
	local tex = { SetVertexColorFromBoolean = function(_, v, yes, no) picked = { v, yes, no } end }
	f.castbar.GetStatusBarTexture = function() return tex end
	CreateColor = CreateColor or function(r, g, b, a) return { r, g, b, a } end
	local was = UnitCastingInfo
	UnitCastingInfo = function() return "Fireball", nil, 1, stub.Secret(0), stub.Secret(3000), nil, nil, stub.Secret(true) end
	ns.Units.UpdateCast(f)
	ok(picked and issecretvalue(picked[1]), "asked with the secret itself")
	UnitCastingInfo = was
end)

test("audit: exalted is a full bar with the name, not \"999 / 1\"", function()
	local stub, ns = fresh(function(s)
		s.player.level, s.units.player.level = 60, 60
		s.watchedFaction = { name = "Stormwind", reaction = 8, currentReactionThreshold = 42000, nextReactionThreshold = 42000, currentStanding = 42999 }
	end)
	local X = ns.XPBar
	local d = X.Data()
	eq(d.kind, "rep")
	eq(d.cur / d.max, 1)
	eq(X.Text(d), "Stormwind")
end)

test("audit: a fight that starts in move mode puts the frames back to following their units", function()
	local stub, ns = fresh(withTarget)
	local U = ns.Units
	U.Unlock(true)
	ok(not stub.watched[U.frames.party1], "shown to be moved")
	stub.fire("PLAYER_REGEN_DISABLED") -- comes before the lockdown
	ok(stub.watched[U.frames.party1] and stub.watched[U.frames.target])
end)

test("audit: Korean and Chinese keep the game's font: ours have none of their letters", function()
	GetLocale = function() return "koKR" end
	local stub, ns = fresh(function() STANDARD_TEXT_FONT = "Fonts\\2002.TTF" end)
	for cut, file in pairs(ns.Theme.FONTS) do eq(file, "Fonts\\2002.TTF", cut) end
	eq(STANDARD_TEXT_FONT, "Fonts\\2002.TTF", "the game's own left alone")
	GetLocale = function() return "deDE" end
	local _, de = fresh()
	ok(de.Theme.FONTS.regular:find("Inter", 1, true), "German: Inter")
	GetLocale = nil
end)

test("audit: shared settings on or off is another set of settings: everything looks again", function()
	local stub, ns = fresh()
	local heard
	ns.On("SETTING_CHANGED", function(path) heard = path end)
	ns.SetShared(false)
	eq(heard, "*")
end)
