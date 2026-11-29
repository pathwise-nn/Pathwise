-- Procs: the spells the game says just became special for you, for every
-- class, as icons in your accent over your unit frame.
--
-- The list is the game's, not ours (no spell list here): Forever fires
-- SPELL_ACTIVATION_OVERLAY_GLOW_SHOW / _HIDE for a spell whose action button
-- it lights up, and SPELL_ACTIVATION_OVERLAY_SHOW / _HIDE for the art it
-- draws around the middle of the screen (Blizzard_FrameXML/
-- SpellActivationOverlay.lua, Blizzard_ActionBar/Shared/ActionButton.lua;
-- payload in SpellActivationOverlayDocumentation.lua). Pathwise UI's action
-- buttons are the game's own and light up by its code; this row shows the
-- same procs where your eyes are, even for a spell not on a bar, and when
-- the game's screen art is switched off (displaySpellActivationOverlays).
-- A proc the game doesn't announce this way (a buff on you, a debuff on
-- your target) shows in those frames' aura rows instead.

local ADDON, ns = ...
local T = ns.Theme
local U = ns.Units
local readable = ns.Readable

ns.Defaults("units", { procs = true })

local function call(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b, c = pcall(fn, ...) if ok then return a, b, c end end

local P = { active = {}, order = {}, seen = {}, secret = 0 }
U.Procs = P
local MAX, SIZE = 4, 30

local function spellIcon(id)
	local S = C_Spell
	return (S and call(S.GetSpellTexture, id)) or call(GetSpellTexture, id)
end
local function spellName(id)
	local S = C_Spell
	return (S and call(S.GetSpellName, id)) or call(GetSpellInfo, id)
end

local row
local function make()
	if row then return row end
	row = CreateFrame("Frame", "PathwiseUI_Procs", UIParent)
	row:SetSize(MAX * (SIZE + 4), SIZE)
	row.icons = {}
	for i = 1, MAX do
		local b = CreateFrame("Frame", nil, row)
		b:SetSize(SIZE, SIZE)
		b:SetPoint("LEFT", row, "LEFT", (i - 1) * (SIZE + 4), 0)
		T.Panel(b, "bg", "accent", 1)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 1, -1)
		b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			if not (GameTooltip and self.spellID) then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if GameTooltip.SetSpellByID then pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellID) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		b:Hide()
		row.icons[i] = b
	end
	return row
end

-- Over your unit frame's top line ("LEVEL 40 · RESTING"), or where the
-- frame would be when it is off.
function P.Place()
	local r = make()
	r:ClearAllPoints()
	local f = U.frames and U.frames.player
	if f and f:IsShown() then
		r:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 22)
	else
		r:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 260)
	end
end

function P.Update()
	local r = make()
	local on = ns.Get("units.enabled") ~= false and ns.Get("units.procs")
	local n = 0
	for _, id in ipairs(P.order) do
		local a = P.active[id]
		if on and a and (a.glow or a.overlay) and n < MAX then
			n = n + 1
			local b = r.icons[n]
			b.spellID = id
			b.icon:SetTexture(spellIcon(id) or 134400) -- 134400: the game's question mark icon
			if b:IsShown() == false then ns.Anim.Set(b, "alpha", 0) b:SetAlpha(0) end
			b:Show()
			ns.Anim.Fade(b, 1, ns.Anim.NORMAL)
		end
	end
	for i = n + 1, MAX do r.icons[i].spellID = nil r.icons[i]:Hide() end
	P.Place()
	r:SetShown(n > 0)
end

-- kind: "glow" (an action button lights up) or "overlay" (the screen art).
function P.Set(id, kind, on)
	if id == nil and not on then
		-- SPELL_ACTIVATION_OVERLAY_HIDE without a spell: all the screen art goes.
		for _, a in pairs(P.active) do a[kind] = false end
	else
		id = readable(id)
		if type(id) ~= "number" then -- a secret spell can't be kept apart from the others
			if on then P.secret = P.secret + 1 end
			return
		end
		local a = P.active[id]
		if on then
			if not a then
				a = {}
				P.active[id] = a
				P.order[#P.order + 1] = id
			end
			a[kind] = true
			P.seen[id] = true
		elseif a then
			a[kind] = false
		end
	end
	-- Forget the ones that are over, keeping the order they came in.
	for i = #P.order, 1, -1 do
		local a = P.active[P.order[i]]
		if not (a and (a.glow or a.overlay)) then
			P.active[P.order[i]] = nil
			table.remove(P.order, i)
		end
	end
	P.Update()
end

ns.RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", function(_, id) P.Set(id, "glow", true) end)
ns.RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", function(_, id) P.Set(id, "glow", false) end)
ns.RegisterEvent("SPELL_ACTIVATION_OVERLAY_SHOW", function(_, id) P.Set(id, "overlay", true) end)
ns.RegisterEvent("SPELL_ACTIVATION_OVERLAY_HIDE", function(_, id) P.Set(id, "overlay", false) end)
ns.On("READY", function() P.Update() end)
ns.On("SETTING_CHANGED", function(path)
	if path == "*" or (type(path) == "string" and path:find("^units%.")) then P.Update() end
end)

-- /pwui procs: what the game told Pathwise UI about procs, for a bug report.
function P.Report()
	local names = {}
	for id in pairs(P.seen) do names[#names + 1] = tostring(spellName(id) or id) end
	table.sort(names)
	local glowing, buttons = 0, 0
	local M = ActionButtonSpellAlertManager
	for _, bar in pairs(ns.Bars and ns.Bars.bars or {}) do
		for _, b in ipairs(bar.buttons or {}) do
			buttons = buttons + 1
			if M and M.HasAlert and call(M.HasAlert, M, b) then glowing = glowing + 1 end
		end
	end
	local art = call(GetCVarBool, "displaySpellActivationOverlays")
	local fight = (InCombatLockdown and InCombatLockdown()) and "in a fight" or "out of a fight"
	ns.Print(("procs, %s: %d now; seen this session: %s; secret (not shown): %d."):format(fight, #P.order, #names > 0 and table.concat(names, ", ") or "none", P.secret))
	ns.Print(("  the game's screen art: %s; Pathwise UI's buttons lit: %d of %d; the proc row: %s."):format(
		art == nil and "unknown" or (art and "on" or "off"), glowing, buttons, ns.Get("units.procs") and "on" or "off"))
end
ns.Commands.procs = function() P.Report() end
