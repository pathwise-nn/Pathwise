-- Tests for what the December 2026 look through Pathwise Heal found, against
-- the live client's own code (1.60.1.71619).
local h = ...
local test, eq, near, ok, fresh = h.test, h.eq, h.near, h.ok, h.fresh

local function priest(s) s.player.class, s.units.player.class = "PRIEST", "PRIEST" end
local function frame(ns, unit)
	local b = CreateFrame("Button")
	ns.Heal.NewButton(b)
	ns.Heal.SetUnit(b, unit)
	return b
end

-- The game's secure group header, as much of it as the frames depend on
-- (Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua): it lays out
-- on OnShow and on every attribute while it is visible, makes buttons as it
-- needs them, one per unit from `startingIndex` on, and hides the rest.
local function headers(s, group)
	local make = CreateFrame
	local function update(f)
		local a = function(k) return f:GetAttribute(k) end
		local units = {}
		if group.raid and a("showRaid") then
			for i, g in ipairs(group.raid) do if a("groupFilter") == tostring(g) then units[#units + 1] = "raid" .. i end end
		elseif not group.raid and group.party and a("showParty") then
			units = { "player" }
			for i = 1, group.party do units[#units + 1] = "party" .. i end
		elseif not group.raid and not group.party and a("showSolo") then
			units = { "player" }
		end
		local first = a("startingIndex") or 1
		local last = math.min(first - 1 + (a("unitsPerColumn") or 40) * (a("maxColumns") or 1), #units)
		for i = 1, math.max(1, last - first + 1) do
			if not a("child" .. i) then
				local b = make("Button", nil, f)
				group.made = (group.made or 0) + 1
				rawset(b, "madeInFight", s.combat)
				PathwiseHeal.Heal.OnLoad(b)
				local set = b.SetAttribute
				b.SetAttribute = function(self, k, v) set(self, k, v) PathwiseHeal.Heal.OnAttributeChanged(self, k, v) end
				f.attrs["child" .. i] = b
			end
		end
		local n = 0
		for i = first, last do
			n = n + 1
			a("child" .. n):SetAttribute("unit", units[i])
			a("child" .. n):Show()
		end
		while a("child" .. (n + 1)) do n = n + 1 a("child" .. n):Hide() a("child" .. n):SetAttribute("unit", nil) end
	end
	group.update = function() for g = 1, 8 do local f = PathwiseHeal.Heal.Header(g) if f and f:IsShown() then update(f) end end end
	CreateFrame = function(kind, name, parent, template)
		local f = make(kind, name, parent, template)
		if template ~= "SecureGroupHeaderTemplate" then return f end
		local set, show = f.SetAttribute, f.Show
		f.SetAttribute = function(self, k, v) set(self, k, v) if self:IsShown() then update(self) end end
		f.Show = function(self) show(self) update(self) end
		return f
	end
	IsInRaid = function() return group.raid ~= nil end
	GetNumGroupMembers = function() return group.raid and #group.raid or 0 end
	GetRaidRosterInfo = function(i) return "P" .. i, 0, group.raid[i] end
	return function() CreateFrame, IsInRaid, GetNumGroupMembers, GetRaidRosterInfo = make, nil, nil, nil end
end
local function unitsOf(ns, g)
	local out, f = {}, ns.Heal.Header(g)
	for i = 1, 5 do
		local b = f:GetAttribute("child" .. i)
		if b and b:IsShown() and b.pwUnit then out[#out + 1] = b.pwUnit end
	end
	return table.concat(out, ",")
end

test("audit: each raid group is its own column, a group of three too", function()
	local group, done = { raid = { 1, 1, 1, 2, 2, 2, 2, 2, 5 } }, nil
	local stub, ns = fresh(function(s) priest(s) for i = 1, 9 do s.units["raid" .. i] = { name = "P" .. i, class = "MAGE", player = true, health = 1, max = 1 } end done = headers(s, group) end)
	ns.Set("heal.enabled", true)
	eq(unitsOf(ns, 1), "raid1,raid2,raid3")
	eq(unitsOf(ns, 2), "raid4,raid5,raid6,raid7,raid8", "not pulled into group 1's column")
	eq(unitsOf(ns, 5), "raid9")
	done()
end)

test("audit: someone who joins in a fight has a frame made, and given its clicks, before it", function()
	local group, done = { party = 1 }, nil
	local stub, ns = fresh(function(s) priest(s) for i = 1, 4 do s.units["party" .. i] = { name = "P" .. i, class = "MAGE", player = true, health = 1, max = 1 } end done = headers(s, group) end)
	ns.Set("heal.enabled", true)
	eq(unitsOf(ns, 1), "player,party1")
	eq(group.made, 5, "all five, out of the fight")
	ok(not ns.Heal.Header(2):IsShown(), "no raid, no other groups")
	stub.combat = true
	group.party = 2
	group.update()
	stub.fire("GROUP_ROSTER_UPDATE")
	eq(unitsOf(ns, 1), "player,party1,party2")
	local b = ns.Heal.Header(1):GetAttribute("child3")
	eq(b:GetAttribute("type1"), "spell", "a left click heals them")
	eq(group.made, 5, "nothing made in the fight")
	stub.combat = false
	-- The party becomes a raid: its groups' frames, five each.
	group.raid, group.party = { 1, 1, 1, 3 }, nil
	for i = 1, 4 do stub.units["raid" .. i] = stub.units["party" .. i] end
	stub.fire("GROUP_ROSTER_UPDATE")
	eq(unitsOf(ns, 3), "raid4")
	ok(ns.Heal.Header(3):GetAttribute("child5"), "group 3's five")
	done()
end)

test("audit: the range fade follows each frame's own event (its unit is always secret)", function()
	local near = true
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Nimble", class = "ROGUE", player = true, health = 500, max = 1000 }
		UnitInRange = function() return near, true end
	end)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "party1")
	eq(b.alpha, 1)
	eq(b.over.unitEvents.UNIT_IN_RANGE_UPDATE, "party1", "for this unit only")
	near = false
	b.over.scripts.OnEvent(b.over, "UNIT_IN_RANGE_UPDATE", stub.Secret("party1"), stub.Secret(false))
	eq(b.alpha, 0.4)
	UnitInRange = nil
end)

test("audit: an event draws what it changed: health doesn't read auras again, a new target only moves the edge", function()
	local stub, ns = fresh(function(s)
		priest(s)
		s.units.party1 = { name = "Lumen", class = "PRIEST", player = true, health = 900, max = 1000 }
	end)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "party1")
	local auras, health = 0, 0
	local was, wasHealth = ns.Heal.Auras, UnitHealth
	ns.Heal.Auras = function(...) auras = auras + 1 return was(...) end
	UnitHealth = function(...) health = health + 1 return wasHealth(...) end
	stub.units.party1.health = 400
	stub.fire("UNIT_HEALTH", "party1")
	eq(b.health.value, 400)
	eq(auras, 0, "health alone")
	stub.fire("UNIT_AURA", "party1")
	eq(auras, 1)
	health = 0
	stub.fire("PLAYER_TARGET_CHANGED")
	eq(health, 0, "a new target: no health read")
	UnitHealth = wasHealth
end)

test("audit: new spells that change none of your clicks leave the frames alone", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local b = frame(ns, "player")
	local n = 0
	local set = b.SetAttribute
	b.SetAttribute = function(...) n = n + 1 return set(...) end
	stub.fire("SPELLS_CHANGED")
	eq(n, 0)
	ns.HealClicks.Set("4", "Resurrection")
	ok(n > 0, "a click you change is written")
	eq(b:GetAttribute("spell4"), "Resurrection")
end)

test("audit: \"Hide the game's frames\" takes the party frames too; one the game keeps is faded out", function()
	local stub, ns = fresh(function(s)
		priest(s)
		PartyFrame = CreateFrame("Frame", "PartyFrame")
		CompactPartyFrame = CreateFrame("Frame", "CompactPartyFrame")
		CompactPartyFrame.SetParent = function() error("not allowed") end
	end)
	ns.Set("heal.enabled", true)
	ok(ns.Heal.Hidden()[PartyFrame], "the party")
	ok(PartyFrame.parent and not PartyFrame.parent:IsShown(), "under a hidden frame")
	eq(CompactPartyFrame.alpha, 0, "or invisible")
	PartyFrame, CompactPartyFrame = nil, nil
end)

test("audit: clicks go through the game's action button, not its unit button", function()
	local xml = assert(io.open("Pathwise_Heal/Healing/Heal.xml")):read("*a")
	ok(not xml:find('inherits="SecureUnitButtonTemplate', 1, true), "SecureUnitButton_OnClick drops a target or menu click the game's click bindings don't have")
	local _, n = xml:gsub('<Attribute name="useOnKeyDown" type="boolean" value="false"/>', "")
	eq(n, 2, "both templates")
end)
