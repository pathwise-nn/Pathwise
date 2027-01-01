-- Pathwise Heal: your party or raid as a grid of bars built for
-- healing, off until you turn them on (a healer is asked once). Click a frame
-- to cast on that person (Healing/Clicks.lua); see their health, heals on the
-- way, debuffs you can cleanse, your HoTs, who has aggro and who is out of
-- range.
--
-- Forever's rules, learned from HealForever's notes (nothing of its code or
-- art is used; nor of VuhDo's):
--   * health, incoming heals, range, class, and "is this my target" can be
--     secret values: never compared or used in sums here, only handed to bars,
--     text and alphas, which take them; a yes/no is turned into an alpha by
--     the game (C_CurveUtil.EvaluateColorValueFromBoolean);
--   * auras are secret in a fight: our buff row then shows their icons only,
--     and the game itself draws the debuff row into each frame (a private
--     aura anchor); between fights our own rows (Auras.lua) read them fully;
--   * the frames are a SecureGroupHeaderTemplate of secure unit buttons
--     (Heal.xml), sized and bound out of combat only.

local ADDON, ns = ...
local T = ns.Theme
local A = ns.Anim
local H = {}
ns.Heal = H

ns.Defaults("heal", {
	enabled = false, -- off until you want it (a healer class is asked once)
	solo = true, -- your own frame when you're not in a group
	width = 84, height = 40, spacing = 3,
	grow = "down", -- "down": a column per group; "right": a row per group
	color = "class", -- "class" | "green" | "health" (green to red as it drops)
	text = "deficit", -- "none" | "percent" | "deficit"
	incoming = true, -- heals on the way
	-- The buff row (top right) and debuff row (bottom), Auras.lua: ours,
	-- but the game draws the debuff row in a fight.
	hots = true, -- your HoTs, first in the buff row
	buffs = true, -- the rest of the buff row: big defensives and your buffs
	timers = true, -- the time left on buffs, red and blinking near the end
	buffSize = 14, -- buff icons, in pixels
	debuffs = true, -- the debuff row, the ones you can remove first
	debuffSize = 14,
	cleanseClick = true, -- a left click on a debuff you can remove casts the spell that does
	bindTips = true, -- the tooltip over a frame lists your keybinds for the modifiers you hold
	dispel = true, -- the frame's edge takes the color of a debuff you can remove
	range = true, rangeAlpha = 0.4,
	aggro = true,
	role = true, -- a tank, healer or damage icon, top left
	mana = true,
	hideGame = true, -- the game's own party and raid frames
	hideParty = false, -- Pathwise UI's party unit frames while these are on (when it is installed): both show by default
	point = nil,
})
H.DEFAULT_POINT = { "TOPLEFT", "TOPLEFT", 30, -200 }
-- With Pathwise UI's party frames showing (its column at the top left, 190
-- wide, debuffs to its right), the healing frames start beside it, not on
-- top of it: two sets you can click apart. A place you chose wins.
H.BESIDE_UI_POINT = { "TOPLEFT", "TOPLEFT", 320, -200 }
function H.DefaultPoint()
	if type(_G.PathwiseUI) == "table" and not ns.Get("heal.hideParty") then return H.BESIDE_UI_POINT end
	return H.DEFAULT_POINT
end
H.HEALERS = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true }

local function inCombat() return InCombatLockdown and InCombatLockdown() end
local function call(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b, c, d = pcall(fn, ...) if ok then return a, b, c, d end end

---------------------------------------------------------------------------
-- Secret values: look without touching
---------------------------------------------------------------------------

local function isSecret(v)
	if not issecretvalue then return false end
	local ok, s = pcall(issecretvalue, v)
	return (not ok) or s == true
end
H.IsSecret = isSecret

-- A yes/no that may be secret: the plain answer, or `default`.
local function bool(v, default)
	if isSecret(v) then return default end
	if v == nil then return default end
	return v and true or false
end
H.Bool = bool

-- One of two numbers chosen by a yes/no that may be secret; the game does
-- the choosing when it is. The result may be secret: give it to a widget.
local function choose(v, yes, no, unknown)
	if not isSecret(v) then
		if v == nil then return unknown end
		return v and yes or no
	end
	local eval = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
	if eval then
		local ok, r = pcall(eval, v, yes, no)
		if ok and type(r) ~= "nil" then return r end
	end
	return unknown
end
H.Choose = choose

-- Curves the game evaluates for us: percent (0..1 -> 0..100) and a health
-- color (red, yellow, green).
local percentCurve, colorCurve, tried = nil, nil, {}
local function curve(kind)
	if tried[kind] then return kind == "percent" and percentCurve or colorCurve end
	tried[kind] = true
	local C = C_CurveUtil
	if kind == "percent" and C and C.CreateCurve then
		local c = call(C.CreateCurve)
		if c and pcall(function() c:AddPoint(0, 0) c:AddPoint(1, 100) end) then percentCurve = c end
		return percentCurve
	end
	if kind == "color" and C and C.CreateColorCurve and CreateColor then
		local c = call(C.CreateColorCurve)
		local good, warn, bad = T.Color("success"), T.Color("warning"), T.Color("error")
		if c and pcall(function()
			c:AddPoint(0, CreateColor(bad[1], bad[2], bad[3], 1))
			c:AddPoint(0.3, CreateColor(bad[1], bad[2], bad[3], 1))
			c:AddPoint(0.55, CreateColor(warn[1], warn[2], warn[3], 1))
			c:AddPoint(0.85, CreateColor(good[1], good[2], good[3], 1))
			c:AddPoint(1, CreateColor(good[1], good[2], good[3], 1))
		end) then colorCurve = c end
		return colorCurve
	end
end
ns.On("ACCENT_CHANGED", function() tried.color, colorCurve = nil, nil end)

-- Auras: readable only out of a fight on Forever; a refusal pauses reads.
local auraPause, fighting = 0, false
local function aurasAllowed()
	if fighting then return false end -- from PLAYER_REGEN_DISABLED, a moment before the lockdown
	if (GetTime and GetTime() or 0) < auraPause then return false end
	local R, E = C_RestrictedActions, Enum and Enum.AddOnRestrictionType
	if R and R.IsAddOnRestrictionActive and E then
		for _, k in ipairs({ "Combat", "Encounter", "ChallengeMode", "PvPMatch" }) do
			if E[k] and call(R.IsAddOnRestrictionActive, E[k]) then return false end
		end
	end
	return C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and true or false
end
local function aura(unit, i, filter)
	local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
	if not ok then
		auraPause = (GetTime and GetTime() or 0) + 5
		-- Nothing else draws the auras again once the pause is over.
		if C_Timer and C_Timer.After and H.AurasSoon then C_Timer.After(5.1, H.AurasSoon) end
		return nil, true
	end
	return data
end
local function readable(v) if isSecret(v) then return nil end return v end
-- For Auras.lua.
H.AurasAllowed, H.Aura, H.Readable, H.InCombat, H.Call = aurasAllowed, aura, readable, inCombat, call
function H.SetFighting(on) fighting = on and true or false end

---------------------------------------------------------------------------
-- A frame
---------------------------------------------------------------------------

local buttons = {} -- every frame we made
local byUnit = {} -- unit -> { [button] = true }
H.buttons, H.byUnit = buttons, byUnit

-- A 2 px edge just inside (or outside, `out`) a frame, for dispel and aggro.
local function edge(frame, out, layer)
	local e, o = {}, out and -2 or 0
	local function t() local x = frame:CreateTexture(nil, layer or "OVERLAY", nil, 6) T.NoSnap(x) e[#e + 1] = x return x end
	local top, bot, l, r = t(), t(), t(), t()
	top:SetPoint("TOPLEFT", o, -o) top:SetPoint("TOPRIGHT", -o, -o) top:SetHeight(2)
	bot:SetPoint("BOTTOMLEFT", o, o) bot:SetPoint("BOTTOMRIGHT", -o, o) bot:SetHeight(2)
	l:SetPoint("TOPLEFT", o, -o) l:SetPoint("BOTTOMLEFT", o, o) l:SetWidth(2)
	r:SetPoint("TOPRIGHT", -o, -o) r:SetPoint("BOTTOMRIGHT", -o, o) r:SetWidth(2)
	return {
		edges = e,
		SetColor = function(self, c, a) for _, x in ipairs(e) do x:SetColorTexture(c[1], c[2], c[3], a or 1) end end,
		SetShown = function(self, on) for _, x in ipairs(e) do x:SetShown(on) end end,
		SetAlpha = function(self, a) for _, x in ipairs(e) do if not pcall(x.SetAlpha, x, a) then x:SetAlpha(0) end end end,
	}
end

H.Edge = edge
local BAR = "Interface\\Buttons\\WHITE8X8"

-- Dress a secure unit button the header made (Heal.xml's OnLoad), or one a
-- test made. Its size and clicks are set out of combat (H.Size, Clicks).
-- The tooltip over a frame: who it is (the game's unit tooltip), then what
-- your keybinds do with the modifiers you hold now (Clicks.lua), drawn again
-- as you press or let go of Shift, Ctrl or Alt.
local hovered
function H.Tooltip(b)
	hovered = b
	if not (GameTooltip and b and b.pwUnit) then return end
	if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(GameTooltip, b) else GameTooltip:SetOwner(b, "ANCHOR_RIGHT") end
	pcall(GameTooltip.SetUnit, GameTooltip, b.pwUnit)
	if ns.HealClicks and ns.Get("heal.bindTips") then ns.HealClicks.AddTip(GameTooltip) end
	GameTooltip:Show()
end

function H.NewButton(b)
	if b.pwHeal then return b end
	b.pwHeal = true
	T.Panel(b, "bg", "border", 0.92)
	local health = CreateFrame("StatusBar", nil, b)
	health:SetStatusBarTexture(BAR)
	health:SetPoint("TOPLEFT", 1, -1)
	health:SetPoint("BOTTOMRIGHT", -1, 1)
	if health.SetClipsChildren then health:SetClipsChildren(true) end
	local hbg = health:CreateTexture(nil, "BACKGROUND")
	hbg:SetAllPoints()
	hbg:SetColorTexture(0, 0, 0, 0.35)
	b.health = health
	T.Sheen(health)
	-- Heals on the way: a lighter bar starting where health ends.
	local inc = CreateFrame("StatusBar", nil, health)
	inc:SetStatusBarTexture(BAR)
	local fill = health.GetStatusBarTexture and health:GetStatusBarTexture()
	if fill then
		inc:SetPoint("TOPLEFT", fill, "TOPRIGHT")
		inc:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT")
	end
	inc:SetFrameLevel((health:GetFrameLevel() or 1))
	b.incoming = inc
	local power = CreateFrame("StatusBar", nil, b)
	power:SetStatusBarTexture(BAR)
	power:SetPoint("BOTTOMLEFT", 1, 1)
	power:SetPoint("BOTTOMRIGHT", -1, 1)
	power:SetHeight(3)
	b.power = power
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over:SetFrameLevel((health:GetFrameLevel() or 1) + 3)
	-- In range or not: the event's own unit is always secret (UnitDocumentation
	-- .lua), so each frame listens for its unit alone (H.SetUnit).
	over:SetScript("OnEvent", function() if b.pwUnit and b:IsVisible() then H.Range(b, b.pwUnit) end end)
	b.over = over
	b.name = T.Text(over, "meta", "text")
	b.name:SetPoint("CENTER", 0, 5)
	b.name:SetJustifyH("CENTER")
	b.name:SetJustifyV("MIDDLE")
	b.name:SetWordWrap(false)
	T.BarText(b.name, "meta")
	b.role = over:CreateTexture(nil, "OVERLAY")
	b.role:SetSize(12, 12)
	b.role:SetPoint("TOPLEFT", 2, -2)
	b.role:Hide()
	b.value = T.Text(over, "small", "text2")
	b.value:SetPoint("CENTER", 0, -8)
	b.value:SetJustifyH("CENTER")
	b.value:SetJustifyV("MIDDLE")
	T.BarText(b.value, "small")
	b.dispel = edge(over, false)
	b.dispel:SetShown(false)
	b.aggro = edge(b, true, "BACKGROUND")
	b.aggro:SetColor(T.Color("error"))
	b.aggro:SetShown(false)
	b.target = T.Border(over, "OVERLAY", 7)
	T.Paint(b.target, "text")
	b.hover = over:CreateTexture(nil, "ARTWORK")
	b.hover:SetAllPoints()
	b.hover:SetColorTexture(1, 1, 1, 0)
	H.MakeAuras(b) -- the buff and debuff rows (Auras.lua)
	b:HookScript("OnEnter", function(self)
		A.Hover(self, true, function(p) self.hover:SetColorTexture(1, 1, 1, 0.08 * p) end)
		H.Tooltip(self)
	end)
	b:HookScript("OnLeave", function(self)
		A.Hover(self, false, function(p) self.hover:SetColorTexture(1, 1, 1, 0.08 * p) end)
		if hovered == self then hovered = nil end
		if GameTooltip then GameTooltip:Hide() end
	end)
	-- Hidden under the mouse, a frame skips _onleave: drop its hover keys
	-- (Clicks.lua) ourselves, out of combat.
	b:HookScript("OnHide", function(self)
		if not inCombat() and ClearOverrideBindings then pcall(ClearOverrideBindings, self) end
	end)
	if ClickCastFrames then ClickCastFrames[b] = true end -- Clique and friends
	buttons[#buttons + 1] = b
	H.Size(b)
	if ns.HealClicks then ns.HealClicks.Apply(b) end
	return b
end

-- The button's unit changed (the header sets "unit").
function H.SetUnit(b, unit)
	local old = b.pwUnit
	if old and byUnit[old] then byUnit[old][b] = nil end
	b.pwUnit = unit
	if b.over and b.over.UnregisterEvent then b.over:UnregisterEvent("UNIT_IN_RANGE_UPDATE") end
	if unit then
		byUnit[unit] = byUnit[unit] or {}
		byUnit[unit][b] = true
		if b.over and b.over.RegisterUnitEvent then pcall(b.over.RegisterUnitEvent, b.over, "UNIT_IN_RANGE_UPDATE", unit) end
		H.Update(b, true) -- in a fight this attaches the game's auras (H.Auras)
	end
end

-- Heal.xml's scripts.
function H.OnLoad(b) H.NewButton(b) end
function H.OnAttributeChanged(b, name, value)
	if name == "unit" then H.SetUnit(b, value) end
end

function H.Size(b)
	if inCombat() then H.pending = true return end
	b:SetSize(ns.Get("heal.width") or 84, ns.Get("heal.height") or 40)
	b.power:SetShown(ns.Get("heal.mana") and true or false)
	b.health:ClearAllPoints()
	b.health:SetPoint("TOPLEFT", 1, -1)
	b.health:SetPoint("BOTTOMRIGHT", -1, ns.Get("heal.mana") and 5 or 1)
	b.incoming:SetWidth(math.max(1, (ns.Get("heal.width") or 84) - 2))
	if b.RegisterForClicks then b:RegisterForClicks("AnyUp") end
	H.PlaceAuras(b) -- Auras.lua
end

---------------------------------------------------------------------------
-- Drawing a frame
---------------------------------------------------------------------------

-- `now`: at once, for a frame that just took another person; else it eases.
local function setBar(bar, cur, max, now)
	if max ~= nil then pcall(bar.SetMinMaxValues, bar, 0, max) end
	if cur == nil then return end
	local E = Enum and Enum.StatusBarInterpolation
	local how = not now and A.Enabled() and E and E.ExponentialEaseOut
	if how and pcall(bar.SetValue, bar, cur, how) then return end
	pcall(bar.SetValue, bar, cur)
end

function H.Color(b, unit)
	local mode = ns.Get("heal.color")
	if mode == "health" then
		local c = UnitHealthPercent and curve("color")
		if c then
			local ok, col = pcall(UnitHealthPercent, unit, true, c)
			if ok and col and col.GetRGB then b.health:SetStatusBarColor(col:GetRGB()) return end
		end
		mode = "green"
	end
	if mode == "class" then
		local _, class = call(UnitClass, unit)
		class = readable(class)
		local c = class and T.ClassColor(class)
		if c then b.health:SetStatusBarColor(c[1], c[2], c[3]) return end
	end
	local g = T.Color("success")
	b.health:SetStatusBarColor(g[1], g[2], g[3])
end

function H.Text(b, unit)
	local mode = ns.Get("heal.text")
	local fs = b.value
	if mode == "percent" and UnitHealthPercent then
		local c = curve("percent")
		local ok = pcall(function()
			if c then fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, c)) else fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit)) end
		end)
		if ok then return end
	elseif mode == "deficit" and UnitHealthMissing then
		local trunc = C_StringUtil and C_StringUtil.TruncateWhenZero
		local missing = call(UnitHealthMissing, unit)
		if trunc and missing ~= nil then
			local ok, txt = pcall(trunc, missing)
			if ok then fs:SetText(txt) return end
		end
		local n = readable(missing)
		if type(n) == "number" then
			fs:SetText(n > 0 and ("-" .. (n >= 1000 and ("%.1fk"):format(n / 1000) or n)) or "")
			return
		end
	end
	fs:SetText("")
end

function H.Range(b, unit)
	if not ns.Get("heal.range") or bool(call(UnitIsUnit, unit, "player"), false) then b:SetAlpha(1) return end
	local inRange, checked = call(UnitInRange, unit)
	if bool(checked, true) == false then b:SetAlpha(1) return end
	local a = choose(inRange, 1, ns.Get("heal.rangeAlpha") or 0.4, 1)
	if not pcall(b.SetAlpha, b, a) then b:SetAlpha(1) end
end

-- Their role: the one the game has for them (the group finder, a role
-- check), a raid's main tank, or the only one their class can take (a mage
-- deals damage). Else nil: a druid with no role set shows none. In a fight
-- the game may hide it (secret): the last one we read is kept, as roles
-- don't change mid-fight.
-- UnitGroupRolesAssigned, GetRaidRosterInfo and UnitGetAvailableRoles as
-- Forever's UnitFrameUtil.lua and UnitRoleDocumentation.lua use them.
local ROLES = { TANK = true, HEALER = true, DAMAGER = true }
local lastRole = {}
function H.Role(unit)
	local assigned = call(UnitGroupRolesAssigned, unit)
	if isSecret(assigned) then return lastRole[unit] end
	local role = ROLES[assigned] and assigned or nil
	if not role and GetRaidRosterInfo then
		local raid = readable(call(UnitInRaid, unit))
		if type(raid) == "number" then
			local ok, _, _, _, _, _, _, _, _, _, raidRole = pcall(GetRaidRosterInfo, raid)
			if ok and readable(raidRole) == "MAINTANK" then role = "TANK" end
		end
	end
	if not role and UnitGetAvailableRoles then
		local tank, healer, dps = call(UnitGetAvailableRoles, unit)
		tank, healer, dps = readable(tank), readable(healer), readable(dps)
		if dps == true and tank == false and healer == false then role = "DAMAGER"
		elseif healer == true and tank == false and dps == false then role = "HEALER"
		elseif tank == true and healer == false and dps == false then role = "TANK" end
	end
	lastRole[unit] = role
	return role
end
-- The game's small role icons (Forever's TextureUtil.lua, MicroLFGRoleIcons).
H.ROLE_ATLAS = {
	TANK = "UI-LFG-RoleIcon-Tank-Micro-GroupFinder",
	HEALER = "UI-LFG-RoleIcon-Healer-Micro-GroupFinder",
	DAMAGER = "UI-LFG-RoleIcon-DPS-Micro-GroupFinder",
}

-- The parts of a frame, each on its own: an event draws only what it changed
-- (a raid's health ticks many times a second).
function H.DrawHealth(b, unit, now)
	local max, cur = call(UnitHealthMax, unit), call(UnitHealth, unit)
	setBar(b.health, cur, max, now)
	if ns.Get("heal.color") == "health" then H.Color(b, unit) end
	local offline = bool(call(UnitIsConnected, unit), true) == false
	local dead = bool(call(UnitIsDeadOrGhost, unit), false)
	if offline then b.value:SetText("Offline") T.Paint(b.value, "muted")
	elseif dead then b.value:SetText("Dead") T.Paint(b.value, "error")
	else T.Paint(b.value, "text2") H.Text(b, unit) end
	-- Heals on the way.
	if ns.Get("heal.incoming") and not offline and not dead then
		local inc = call(UnitGetIncomingHeals, unit)
		b.incoming:Show()
		setBar(b.incoming, inc or 0, max, true)
		local g = T.Color("success")
		b.incoming:SetStatusBarColor(g[1], g[2], g[3], 0.45)
	else
		b.incoming:Hide()
	end
end

function H.DrawPower(b, unit, now)
	if ns.Get("heal.mana") then
		local ptype, token = call(UnitPowerType, unit)
		token = readable(token)
		local mana
		if token then mana = token == "MANA" else mana = readable(ptype) == 0 end
		if mana then
			setBar(b.power, call(UnitPower, unit), call(UnitPowerMax, unit), now)
			local m = T.Color("mana")
			b.power:SetStatusBarColor(m[1], m[2], m[3])
			b.power:SetAlpha(1)
		else
			b.power:SetAlpha(0)
		end
	end
end

-- Aggro: only when the game says it plainly.
function H.DrawThreat(b, unit)
	local threat = readable(call(UnitThreatSituation, unit))
	b.aggro:SetShown(ns.Get("heal.aggro") and type(threat) == "number" and threat >= 2 or false)
end

-- Your target: a light edge, its alpha chosen by the game when secret.
function H.DrawTarget(b, unit)
	b.target:SetShown(true)
	local ta = choose(call(UnitIsUnit, unit, "target"), 1, 0, 0)
	for _, e in ipairs(b.target.edges) do if not pcall(e.SetAlpha, e, ta) then e:SetAlpha(0) end end
end

-- All of it (`now`: the frame just took this unit, so its bars don't ease
-- from the last one's).
function H.Update(b, now)
	local unit = b.pwUnit
	if not unit or not b.health then return end
	if call(UnitExists, unit) == false then return end
	b.name:SetText(call(UnitName, unit) or "")
	H.DrawHealth(b, unit, now)
	if ns.Get("heal.color") ~= "health" then H.Color(b, unit) end
	H.DrawPower(b, unit, now)
	H.DrawThreat(b, unit)
	H.DrawTarget(b, unit)
	-- Role, top left.
	local role = ns.Get("heal.role") and H.Role(unit)
	if role then b.role:SetAtlas(H.ROLE_ATLAS[role]) end
	b.role:SetShown(role and true or false)
	H.Range(b, unit)
	H.Auras(b, unit)
end

-- `draw`: one part (H.DrawHealth...); none: all of it.
function H.UpdateUnit(unit, draw)
	local set = byUnit[unit]
	if not set then return end
	for b in pairs(set) do
		if b.pwUnit == unit and b:IsVisible() then
			if draw then draw(b, unit) else H.Update(b) end
		end
	end
end
function H.UpdateAll() for _, b in ipairs(buttons) do if b.pwUnit then H.Update(b) end end end

---------------------------------------------------------------------------
-- The grid: a secure group header for each raid group. Group 1's is also
-- your party's, and your own when you're alone; the other seven show in a
-- raid only. (One header for everyone filled its columns five by five: a
-- group of three pulled the next group's people into its column.)
---------------------------------------------------------------------------

local GROUPS, SIZE = 8, 5
local anchor
local headers = {} -- group number -> its header
local made = {} -- group number -> its five frames are there
local raidShown = false -- the last layout was a raid's

local function build()
	if anchor then return anchor end
	anchor = CreateFrame("Frame", "PathwiseHeal_Frames", nil)
	anchor:SetParent(UIParent)
	anchor:SetMovable(true)
	anchor:SetClampedToScreen(true)
	anchor:SetSize(84, 40)
	for g = 1, GROUPS do
		local f = CreateFrame("Frame", "PathwiseHeal_Header" .. (g > 1 and g or ""), anchor, "SecureGroupHeaderTemplate")
		f:Hide()
		f:SetAttribute("template", "PathwiseHeal_ButtonTemplate")
		headers[g] = f
	end
	return anchor
end
function H.Anchor() return anchor end
function H.Header(g) return headers[g or 1] end

-- The raid groups with someone in them (group 1 always).
local function groupsInUse()
	local used = { true }
	local raid = bool(call(IsInRaid), false)
	if raid and GetRaidRosterInfo then
		for i = 1, readable(call(GetNumGroupMembers)) or 0 do
			local ok, _, _, g = pcall(GetRaidRosterInfo, i)
			g = ok and readable(g)
			if type(g) == "number" then used[g] = true end
		end
	end
	return used, raid
end

-- Everything the header needs, from the settings (out of combat).
function H.Layout()
	if inCombat() then H.pending = true return end
	build()
	local w, hgt, gap = ns.Get("heal.width") or 84, ns.Get("heal.height") or 40, ns.Get("heal.spacing") or 3
	local down = ns.Get("heal.grow") ~= "right"
	for _, b in ipairs(buttons) do H.Size(b) end
	local on = ns.Get("heal.enabled") and true or false
	local used, raid = groupsInUse()
	raidShown = raid
	anchor:SetShown(on)
	for g, f in ipairs(headers) do
		-- Hidden while it changes: a shown header lays its frames out again on
		-- every attribute, with the others still the old ones.
		f:Hide()
		for i = 1, SIZE do
			local b = f:GetAttribute("child" .. i)
			if type(b) == "table" and b.ClearAllPoints then b:ClearAllPoints() end
		end
		local a = {
			showRaid = true, showPlayer = true, showParty = g == 1, showSolo = g == 1 and ns.Get("heal.solo") and true or false,
			groupFilter = tostring(g), sortMethod = "INDEX",
			maxColumns = 1, unitsPerColumn = SIZE,
			point = down and "TOP" or "LEFT",
			xOffset = down and 0 or gap, yOffset = down and -gap or 0,
			minWidth = w, minHeight = hgt,
		}
		for k, v in pairs(a) do f:SetAttribute(k, v) end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", anchor, "TOPLEFT", down and (g - 1) * (w + gap) or 0, down and 0 or -(g - 1) * (hgt + gap))
		if on and (g == 1 or raid) then
			-- All five frames now: one the header makes in a fight, for
			-- someone who joins, can't be given its clicks until it ends.
			if used[g] and not made[g] then
				made[g] = true
				f:SetAttribute("startingIndex", 1 - SIZE)
				f:Show()
			end
			f:SetAttribute("startingIndex", 1)
			f:Show()
		end
	end
	anchor:SetSize(down and w or 5 * (w + gap) - gap, down and 5 * (hgt + gap) - gap or hgt)
	local p = ns.Get("heal.point") or H.DefaultPoint()
	anchor:ClearAllPoints()
	anchor:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	if on and ns.Get("heal.hideGame") then H.HideGame() end
	H.UpdateAll()
end

-- The game's party and raid frames, out of sight (back after a reload when off).
local hider, hidden, faded = nil, {}, {}
local function underHider(f)
	local ok, p = pcall(f.GetParent, f)
	return ok and p == hider
end
-- One the game won't let us move: invisible, its clicks off, and faded out
-- again when the game shows it (as Pathwise UI does with the unit frames).
local function fade(f)
	pcall(f.SetAlpha, f, 0)
	pcall(f.EnableMouse, f, false)
	pcall(f.Hide, f)
	if faded[f] or not hooksecurefunc then return end
	faded[f] = true
	pcall(hooksecurefunc, f, "Show", function(self)
		if underHider(self) then return end
		pcall(self.SetAlpha, self, 0)
		if not inCombat() then pcall(self.Hide, self) end
	end)
end
function H.HideGame()
	if inCombat() then H.pending = true return end
	hider = hider or CreateFrame("Frame")
	hider:Hide()
	for _, name in ipairs({ "CompactRaidFrameContainer", "CompactRaidFrameManager", "CompactPartyFrame", "PartyFrame" }) do
		local f = _G[name]
		if type(f) == "table" and not hidden[f] and f.SetParent then
			pcall(f.UnregisterAllEvents, f)
			pcall(f.SetParent, f, hider)
			if not underHider(f) then fade(f) end
			hidden[f] = true
		end
	end
end
function H.Hidden() return hidden end

---------------------------------------------------------------------------
-- Moving it with everything else
---------------------------------------------------------------------------

local unlocked, handle = false, nil
function H.Unlock(on)
	if inCombat() then return false end
	if on and not ns.Get("heal.enabled") then return false end -- nothing to move while off
	unlocked = on and true or false
	build()
	if not handle then
		handle = ns.Movers.Handle(anchor, "Healing frames", function(p, rp, x, y) ns.Set("heal.point", { p, rp, x, y }) end)
	end
	handle:Reveal(unlocked and anchor:IsShown())
	ns.Movers.Active("heal", unlocked)
	return true
end
function H.Unlocked() return unlocked end
function H.ResetPosition() ns.Set("heal.point", nil) end
ns.Movers.Group("heal", function(on) if on or unlocked then H.Unlock(on) end end)
ns.On("MOVE_MODE", function(any) if not any and unlocked then H.Unlock(false) end end)

---------------------------------------------------------------------------
-- Asking a healer once
---------------------------------------------------------------------------

local prompt
function H.IsHealerClass()
	local _, class = call(UnitClass, "player")
	class = readable(class)
	return class and H.HEALERS[class] or false
end

function H.Ask()
	if prompt then prompt:Show() return prompt end
	local _, class = call(UnitClass, "player")
	local name = (readable(class) or "healer"):lower():gsub("^%l", string.upper)
	prompt = CreateFrame("Frame", "PathwiseHeal_Prompt", nil)
	prompt:SetParent(UIParent)
	prompt:SetFrameStrata("DIALOG")
	prompt:SetSize(380, 132)
	prompt:SetPoint("TOP", UIParent, "TOP", 0, -140)
	T.Panel(prompt)
	T.AccentLine(prompt)
	local title = T.Text(prompt, "title", "text")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Healing frames")
	local body = T.Text(prompt, "body", "text2")
	body:SetPoint("TOPLEFT", 16, -42)
	body:SetWidth(348)
	body:SetWordWrap(true)
	body:SetText(("You're playing a %s. Turn on Pathwise healing frames? Click a party or raid member to heal them, and see heals on the way and debuffs you can cleanse. You can change this any time: type /pwheal."):format(name))
	local yes = T.Button(prompt, "Turn on", "accent", function()
		ns.CharData("heal").asked = true
		ns.Set("heal.enabled", true)
		prompt:Hide()
	end)
	yes:SetPoint("BOTTOMRIGHT", -12, 12)
	local no = T.Button(prompt, "Not now", "default", function()
		ns.CharData("heal").asked = true
		prompt:Hide()
	end)
	no:SetPoint("RIGHT", yes, "LEFT", -8, 0)
	A.Set(prompt, "alpha", 0)
	prompt:SetAlpha(0)
	A.Fade(prompt, 1, A.NORMAL)
	return prompt
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

-- What each event changes on its unit's frames (false: all of it). Range is
-- each frame's own event (H.SetUnit).
local UNIT_EVENTS = { UNIT_HEALTH = H.DrawHealth, UNIT_MAXHEALTH = H.DrawHealth, UNIT_HEAL_PREDICTION = H.DrawHealth,
	UNIT_CONNECTION = false, UNIT_FLAGS = false, UNIT_NAME_UPDATE = false,
	UNIT_POWER_UPDATE = H.DrawPower, UNIT_DISPLAYPOWER = H.DrawPower, UNIT_THREAT_SITUATION_UPDATE = H.DrawThreat,
	UNIT_AURA = function(b, unit) H.Auras(b, unit) end }
for ev, draw in pairs(UNIT_EVENTS) do
	ns.RegisterEvent(ev, function(_, unit)
		if not ns.Get("heal.enabled") then return end
		-- In a fight UNIT_AURA's unit may be secret: redraw every frame's auras, soon.
		if isSecret(unit) then if ev == "UNIT_AURA" and H.AurasSoon then H.AurasSoon() end return end
		if unit then H.UpdateUnit(unit, draw) end
	end)
end
ns.RegisterEvent("MODIFIER_STATE_CHANGED", function()
	if hovered and hovered:IsShown() and ns.Get("heal.bindTips") then H.Tooltip(hovered) end
end)
ns.RegisterEvent("PLAYER_TARGET_CHANGED", function()
	if not ns.Get("heal.enabled") then return end
	for _, b in ipairs(buttons) do if b.pwUnit then H.DrawTarget(b, b.pwUnit) end end
end)
ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
	if not ns.Get("heal.enabled") then return end
	-- A party became a raid (or the other way), or a raid has a new group:
	-- its frames are made here, out of a fight (else once it ends).
	local used, raid = groupsInUse()
	local new = raid ~= raidShown
	for g in pairs(used) do if not made[g] then new = true end end
	if new and anchor then H.Layout() end
	if H.BoxesLookAgain then H.BoxesLookAgain() end -- "party2" may be someone else now
	H.UpdateAll()
end)
ns.RegisterEvent("ROLE_CHANGED_INFORM", function() if ns.Get("heal.enabled") then H.UpdateAll() end end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	fighting = false -- (set by Auras.lua at PLAYER_REGEN_DISABLED)
	if H.pending then H.pending = false if anchor or ns.Get("heal.enabled") then H.Layout() end end
	if ns.Get("heal.enabled") then H.UpdateAll() end -- auras readable again
end)
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
	if handle then handle:Hide() end
	unlocked = false
end)

ns.On("READY", function()
	if ns.Get("heal.enabled") then H.Layout() end
	if not ns.Get("heal.enabled") and H.IsHealerClass() and not ns.CharData("heal").asked then H.Ask() end
end)
-- Pathwise UI, when installed, hides its own party frames while these show
-- them (heal.hideParty): it asks H.HidesUIParty, and hears when it changes.
function H.HidesUIParty() return ns.Get("heal.enabled") and ns.Get("heal.hideParty") and true or false end
local function tellUI()
	local UI = _G.PathwiseUI
	if type(UI) == "table" and UI.Fire then UI.Fire("HEAL_CHANGED") end
end

ns.On("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	if path == "heal.enabled" or path == "heal.hideParty" or path == "*" then tellUI() end
	if path:find("^heal%.") or path == "*" then
		if H.AuraSettingChanged then H.AuraSettingChanged(path) end -- Auras.lua
		if anchor or ns.Get("heal.enabled") then H.Layout() end
	end
end)
ns.On("ACCENT_CHANGED", function() if anchor and anchor:IsShown() then H.UpdateAll() end end)
