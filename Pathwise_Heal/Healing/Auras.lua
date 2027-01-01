-- Pathwise Heal: the buff and debuff rows on each healing frame.
--
--   * The buff row, top right: your HoTs first, with the time left on each
--     (red and blinking for the last seconds), then big defensives and your
--     other buffs, as Blizzard's raid frames choose them.
--   * The debuff row, along the bottom: the debuffs you can remove on the
--     left, in their type's color (a left click on one casts the spell that
--     removes it), the others on the right.
--
-- In a fight Forever makes aura data secret (SecretWhenUnitAuraRestricted):
-- an addon can still list the auras and hand their icons to the game
-- (Texture:SetTexture takes secret values), but can't compare them or read
-- their times. So in a fight Blizzard's aura containers draw the same rows,
-- times, dispel types and all (see "Blizzard's aura containers" below).
-- A client without them falls back to this:
--   * the buff row stays ours: your HoTs (the RAID_IN_COMBAT filter) and big
--     defensives, icons only, unless the game leaves the time readable. The
--     game's own container shows buffs by its raid-frame rules
--     (AuraUtil.ShouldDisplayBuff), which may leave HoTs out on Forever. But
--     when the game refuses our reads in the fight (a player saw an empty row
--     in fights on 0.2.23), the game's container draws the buffs too, until
--     the fight ends: its rules beat nothing. /pwheal auras, in a fight, says
--     what the game gives us;
--   * the game draws the debuff row and the dispel edge into the frame: one
--     private aura container (C_UnitAuras.AddPrivateAuraAnchor,
--     Blizzard_PrivateAurasUI.lua) laid out like ours (BuffsTopDebuffsBottom:
--     the debuffs you can remove bottom left, the rest bottom right), with the
--     game's countdown. It is attached only for the fight: its icons take the
--     mouse for their tooltips, and between fights our clicks are wanted there.
--
-- Which auras: filters from Blizzard's Forever UI (Blizzard_FrameXMLUtil/
-- AuraUtil.lua, AuraUtil.AuraFilters), no spell list of our own:
--   RAID_IN_COMBAT with PLAYER and HELPFUL: "self-cast HoTs";
--   BIG_DEFENSIVE: "auras that are big defensives";
--   RAID: "helpful auras the player can apply and harmful auras the player
--   can dispel".

local ADDON, ns = ...
local T = ns.Theme
for _, size in ipairs({ 8, 9 }) do T.NeedFont(T.TYPE.small[1], size, "OUTLINE") end -- counts and timers on icons
local H = ns.Heal

H.MAX_BUFFS = 3
H.MAX_REMOVABLE = 3 -- Heal.xml has a secure button for each (Debuff1..3)
H.MAX_OTHER_DEBUFFS = 2
H.HOT_FILTER = "HELPFUL|PLAYER|RAID_IN_COMBAT"

local readable = H.Readable

-- The spell that removes each debuff type, by class: the first one you know.
-- The names are the click presets' (Clicks.lua, same caveats: a name the
-- game doesn't know is skipped). What each one removes is what the live
-- client's tables say it dispels (SpellEffect, 1.60.1.71619).
H.CLEANSE = {
	PRIEST = { Magic = { "Dispel Magic" }, Disease = { "Abolish Disease", "Cure Disease" } },
	DRUID = { Curse = { "Remove Curse" }, Poison = { "Abolish Poison", "Cure Poison" } },
	SHAMAN = { Poison = { "Cure Poison" }, Disease = { "Cure Disease" } },
	PALADIN = { Magic = { "Cleanse" }, Poison = { "Cleanse", "Purify" }, Disease = { "Cleanse", "Purify" } },
	MAGE = { Curse = { "Remove Lesser Curse" } },
}
local DISPEL_ORDER = { Magic = 1, Curse = 2, Disease = 3, Poison = 4 }
local DISPEL_COLOR = { Magic = "magic", Curse = "curse", Disease = "disease", Poison = "poison" }

-- The spell you'd cast to remove a debuff of this type, or nil.
function H.CleanseSpell(kind)
	local _, class = H.Call(UnitClass, "player")
	class = readable(class)
	local list = class and H.CLEANSE[class] and H.CLEANSE[class][kind]
	local C = ns.HealClicks
	for _, name in ipairs(list or {}) do
		if not (C and C.Known) or C.Known(name) ~= false then return name end
	end
	return nil
end

local function clamp(v, lo, hi, default) v = tonumber(v) or default return math.max(lo, math.min(hi, v)) end
function H.BuffSize() return clamp(ns.Get("heal.buffSize"), 8, 24, 14) end
function H.DebuffSize() return clamp(ns.Get("heal.debuffSize"), 8, 24, 14) end

local function enumValue(group, key, fallback)
	local e = Enum and Enum[group]
	return (e and e[key]) or fallback
end

---------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------

-- An icon texture (with the time left on it, `timer`) on `parent`.
local function icon(parent, layer, timer)
	local ic = parent:CreateTexture(nil, layer or "ARTWORK")
	ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ic:Hide()
	if timer then
		local t = parent:CreateFontString(nil, "OVERLAY", nil, 7)
		t:SetPoint("CENTER", ic, "CENTER", 1, 0)
		T.BarText(t, "small", 9) -- a font first: text on a font string without one is an error
		t:SetJustifyH("CENTER")
		t:SetText("")
		ic.pwText = t
	end
	return ic
end

local function tooltip(owner, unit, id, filter)
	if not (GameTooltip and unit and id) then return end
	GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMRIGHT")
	pcall(GameTooltip.SetUnitDebuffByAuraInstanceID, GameTooltip, unit, id, filter)
	GameTooltip:Show()
end

-- Called by H.NewButton. The secure debuff buttons come from Heal.xml; a
-- frame made without it (tests) gets its own, out of combat.
function H.MakeAuras(b)
	local level = (b.health and b.health:GetFrameLevel() or 1) + 2 -- over the bars, under the names
	local layer = CreateFrame("Frame", nil, b)
	layer:SetAllPoints()
	layer:SetFrameLevel(level)
	b.auraLayer = layer
	b.buffs = {}
	for i = 1, H.MAX_BUFFS do b.buffs[i] = icon(layer, "ARTWORK", true) end
	b.hots = b.buffs -- the HoTs lead the buff row
	b.otherDebuffs = {}
	for i = 1, H.MAX_OTHER_DEBUFFS do
		local ic = icon(layer, "ARTWORK")
		b.otherDebuffs[i] = ic
	end
	b.removable = {}
	for i = 1, H.MAX_REMOVABLE do
		local d = rawget(b, "Debuff" .. i) -- Heal.xml's parentKey
		if not d and not H.InCombat() then
			d = CreateFrame("Button", nil, b, "PathwiseHeal_DebuffTemplate")
			d:SetAttribute("useparent*", true)
		end
		if d then
			if not H.InCombat() then d:SetFrameLevel(level + 1) end
			d.icon = icon(d, "ARTWORK")
			d.icon:SetAllPoints()
			d.icon:Show()
			d.edge = H.Edge(d, false)
			d.count = d:CreateFontString(nil, "OVERLAY", nil, 7)
			d.count:SetPoint("BOTTOMRIGHT", 1, -1)
			T.BarText(d.count, "small", 8)
			d:HookScript("OnEnter", function(self) tooltip(self, b.pwUnit, self.pwAura, "HARMFUL") end)
			d:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
			b.removable[i] = d
		end
	end
	-- The game draws both rows here in a fight.
	b.gameAuras = CreateFrame("Frame", nil, b.over or b)
	b.gameAuras:SetAllPoints()
end

-- Sizes and places (out of combat: H.Size).
-- A frame whose rows were all made (a frame made half way is left alone).
local function built(b) return b.buffs and b.otherDebuffs and b.removable and true or false end

function H.PlaceAuras(b)
	if not built(b) then return end
	local bs, ds = H.BuffSize(), H.DebuffSize()
	for i, ic in ipairs(b.buffs) do
		ic:SetSize(bs, bs)
		ic:ClearAllPoints()
		ic:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3 - (i - 1) * (bs + 1), -3)
		T.BarText(ic.pwText, "small", math.max(8, math.floor(bs * 0.64 + 0.5)))
	end
	local y = (ns.Get("heal.mana") and 5 or 1) + 2
	for i, d in ipairs(b.removable) do
		d:SetSize(ds, ds)
		d:ClearAllPoints()
		d:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3 + (i - 1) * (ds + 1), y)
		if d.RegisterForClicks then d:RegisterForClicks("AnyUp") end
		d:SetAttribute("useparent*", true)
	end
	for i, ic in ipairs(b.otherDebuffs) do
		ic:SetSize(ds, ds)
		ic:ClearAllPoints()
		ic:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3 - (i - 1) * (ds + 1), y)
	end
	-- The fight's containers, made now, out of combat (H.Boxes).
	if H.CanBox() then pcall(H.Boxes, b) pcall(H.PlaceBoxes, b) end
end

---------------------------------------------------------------------------
-- The game's rows, in a fight
---------------------------------------------------------------------------

function H.DetachGame(b)
	if b.pwAnchor and C_UnitAuras and C_UnitAuras.RemovePrivateAuraAnchor then pcall(C_UnitAuras.RemovePrivateAuraAnchor, b.pwAnchor) end
	b.pwAnchor, b.pwAnchorUnit, b.pwAnchorBuffs = nil, nil, nil
end

-- The game refused our reads this fight: its container draws the buffs too.
local gameBuffs = false
function H.GameBuffs() return gameBuffs end

function H.AttachGame(b)
	local unit, U = b.pwUnit, C_UnitAuras
	local buffs = gameBuffs and (ns.Get("heal.hots") or ns.Get("heal.buffs")) and true or false
	local debuffs, dispel = ns.Get("heal.debuffs"), ns.Get("heal.dispel")
	if not (unit and b.gameAuras and (buffs or debuffs or dispel) and U and U.AddPrivateAuraAnchor) then H.DetachGame(b) return false end
	if b.pwAnchor and b.pwAnchorUnit == unit and b.pwAnchorBuffs == buffs then return true end
	H.DetachGame(b)
	local g, bs, ds = b.gameAuras, H.BuffSize(), H.DebuffSize()
	local timers = ns.Get("heal.timers") and true or false
	local ok, id = pcall(function()
		-- The settings the game's raid-aura drawing reads off the holder.
		g:SetAttribute("max-buffs", buffs and H.MAX_BUFFS or 0)
		g:SetAttribute("max-debuffs", debuffs and H.MAX_OTHER_DEBUFFS or 0)
		g:SetAttribute("max-dispel-debuffs", debuffs and H.MAX_REMOVABLE or 0)
		g:SetAttribute("aura-organization-type", enumValue("RaidAuraOrganizationType", "BuffsTopDebuffsBottom", 1))
		g:SetAttribute("display-only-dispellable-debuffs", false)
		g:SetAttribute("ignore-buffs", not buffs)
		g:SetAttribute("ignore-debuffs", not debuffs)
		g:SetAttribute("ignore-dispel-debuffs", not debuffs)
		g:SetAttribute("dispel-indicator-option", dispel and enumValue("RaidDispelDisplayType", "DispellableByMe", 1) or enumValue("RaidDispelDisplayType", "Disabled", 0))
		g:SetAttribute("display-larger-role-specific-debuffs", false)
		g:SetAttribute("dispel-indicator-overlay-type", dispel and enumValue("RaidDispelOverlayType", "UseDebuffColor", 1) or enumValue("RaidDispelOverlayType", "Disabled", 0))
		g:SetAttribute("dispel-indicator-overlay-animation", false)
		g:SetAttribute("dispel-indicator-animated-border", false)
		g:SetAttribute("show-big-defensive", false)
		g:SetAttribute("big-defensive-size", bs)
		g:SetAttribute("debuff-size", ds)
		g:SetAttribute("buff-size", bs)
		g:SetAttribute("debuff-border-scale", 1)
		g:SetAttribute("buff-border-scale", 1)
		g:SetAttribute("always-hide-duration", true) -- the countdown numbers say it, inside the icon
		g:SetAttribute("set-aura-size-to-icon-size", true)
		g:SetAttribute("power-bar-used-height", ns.Get("heal.mana") and 4 or 0)
		g:SetAttribute("group-type", enumValue("EditModeUnitFrameSystemIndices", "Party", 0))
		return U.AddPrivateAuraAnchor({
			unitToken = unit, auraIndex = 1, parent = g, isContainer = true,
			showCooldownFrame = timers, showCooldownEdge = false, showCountdownNumbers = timers, showDispelIcon = true,
			iconInfo = { iconAnchor = { point = "BOTTOMRIGHT", relativeTo = g, relativePoint = "BOTTOMRIGHT", offsetX = -3, offsetY = 3 },
				iconWidth = ds, iconHeight = ds, borderScale = 1 },
		})
	end)
	if ok and id then b.pwAnchor, b.pwAnchorUnit, b.pwAnchorBuffs = id, unit, buffs return true end
	return false
end

---------------------------------------------------------------------------
-- Blizzard's aura containers, in a fight
--
-- Forever 1.60 has Blizzard's custom aura containers (Blizzard_AuraContainer,
-- CustomAuraContainerTemplate: the "Aura Container API" for addons). We say
-- which auras (a filter, a sort, how many) and dress each button once, when
-- the game makes it; the game fills them in, secret data and all. So in a
-- fight every row stays as between fights:
--   * buffs top right: yours (HoTs first: they end soonest), with the time
--     left in their last minute, red for the last 3 seconds; then a big
--     defensive someone else put on them;
--   * the debuffs you can remove bottom left, with the game's border and
--     corner icon for their type (Magic, Curse, Disease, Poison), and the
--     frame's edge in that type's color;
--   * the other debuffs bottom right, their type's border too.
-- Nothing of these takes the mouse: your clicks and hover keys still reach
-- the frame. A client without the containers (or one that refuses them)
-- gets the rows below and the private aura anchor instead.
---------------------------------------------------------------------------

local SORT_DEFAULT, SORT_EXPIRATION = 0, 4 -- AuraContainerSortMethod (Blizzard_AuraContainerShared.lua)
local function sortMethod(key, fallback)
	local s = AuraContainerSortMethod
	return (type(s) == "table" and s[key]) or fallback
end

function H.CanBox() return type(AuraContainerInbound) == "table" and type(CreateFrame) == "function" end

-- What a frame's containers were made for: other settings mean new ones.
local function boxSettings()
	return table.concat({ tostring(ns.Get("heal.hots") and true), tostring(ns.Get("heal.buffs") and true),
		tostring(ns.Get("heal.debuffs") and true), tostring(ns.Get("heal.dispel") and true),
		tostring(ns.Get("heal.timers") and true), H.BuffSize(), H.DebuffSize() }, ",")
end

-- Each step of dressing a button on its own: one the game refuses doesn't
-- cost the rest (the game reports errors in these callbacks to the player).
local function try(fn, ...) return pcall(fn, ...) end

-- The time left on a buff: shown in its last minute, red for its last 3
-- seconds (a color curve the game evaluates on the secret time).
local timerOptions
local function buffTimer()
	if timerOptions ~= nil then return timerOptions or nil end
	timerOptions = false
	local ok, opts = pcall(function()
		local curve = C_CurveUtil.CreateColorCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		local warn, text = T.Color("error"), T.Color("text")
		curve:AddPoint(0, CreateColor(warn[1], warn[2], warn[3], 1))
		curve:AddPoint(3, CreateColor(text[1], text[2], text[3], 1))
		curve:AddPoint(H.TIMER_FROM + 1, CreateColor(text[1], text[2], text[3], 0))
		local o = { textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration } }
		-- "12s", "1m": one unit, no space, to fit an icon.
		local f = C_StringUtil and C_StringUtil.CreateSecondsFormatter and C_StringUtil.CreateSecondsFormatter()
		if f then
			try(f.SetDefaultAbbreviation, f, Enum.SecondsFormatterAbbreviation.OneLetter)
			try(f.SetStripIntervalWhitespace, f, true)
			try(f.SetDesiredUnitCount, f, 1)
			try(f.SetMinInterval, f, Enum.SecondsFormatterInterval.Seconds)
			try(f.SetCanRoundUpLastUnit, f, true)
			o.textFormatter = f
		end
		return o
	end)
	if ok and opts then timerOptions = opts end
	return timerOptions or nil
end

-- Dressing runs inside the game's call (errors there reach the player as
-- Lua errors): all of it under pcall, each step on its own so one the game
-- refuses doesn't cost the rest.
local function dressing(fn)
	return function(btn) pcall(fn, btn) end
end

-- A button the game made: an icon, its stack count, and (`timer`) the time
-- left; `dispel`, the game's border for its dispel type.
local function dress(size, timer, dispel)
	return dressing(function(btn)
		try(btn.EnableMouse, btn, false) -- clicks and hover keys go to the frame
		try(btn.SetSize, btn, size, size)
		local ic = btn:CreateTexture(nil, "ARTWORK")
		ic:SetAllPoints()
		try(ic.SetTexCoord, ic, 0.08, 0.92, 0.08, 0.92)
		try(btn.SetIcon, btn, ic)
		local count = btn:CreateFontString(nil, "OVERLAY", nil, 7)
		count:SetPoint("BOTTOMRIGHT", 1, -1)
		T.BarText(count, "small", 8)
		try(btn.SetApplicationCount, btn, count)
		if dispel then
			local border = btn:CreateTexture(nil, "OVERLAY", nil, 5)
			border:SetAllPoints()
			try(btn.AddDispelTypeTexture, btn, border, { style = dispel })
		end
		if timer == "text" and buffTimer() then
			local t = btn:CreateFontString(nil, "OVERLAY", nil, 7)
			t:SetPoint("CENTER", btn, "CENTER", 1, 0)
			T.BarText(t, "small", math.max(8, math.floor(size * 0.64 + 0.5)))
			try(btn.SetDurationText, btn, t, buffTimer())
		elseif timer == "swipe" then
			local ok, cd = pcall(CreateFrame, "Cooldown", nil, btn, "CooldownFrameTemplate")
			if ok and cd then
				cd:SetAllPoints()
				try(cd.SetReverse, cd, true)
				try(cd.SetDrawEdge, cd, false)
				try(cd.SetHideCountdownNumbers, cd, false)
				try(btn.SetDurationCooldown, btn, cd)
			end
		end
		try(btn.SetHideTooltipInCombat, btn, true)
	end)
end

-- The frame's edge, in the color of the first debuff you can remove: an
-- aura slot (one aura, the game's pick) with a 1x1 button in the corner and
-- four edges of its own drawn around the frame.
local function dispelEdge(b)
	local style = enumValue("CustomAuraButtonDispelTypeTextureStyle", "PreserveAsset", 3) -- the game only colors it
	return dressing(function(btn)
		try(btn.EnableMouse, btn, false)
		try(btn.SetSize, btn, 1, 1)
		btn:ClearAllPoints()
		btn:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		local function side(p1, p2, w, h)
			local t = btn:CreateTexture(nil, "OVERLAY", nil, 6)
			t:SetColorTexture(1, 1, 1, 1)
			t:SetPoint(p1, b, p1, 0, 0)
			t:SetPoint(p2, b, p2, 0, 0)
			if w then t:SetWidth(w) else t:SetHeight(h) end
			try(btn.AddDispelTypeTexture, btn, t, { style = style })
		end
		side("TOPLEFT", "TOPRIGHT", nil, 2)
		side("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
		side("TOPLEFT", "BOTTOMLEFT", 2, nil)
		side("TOPRIGHT", "BOTTOMRIGHT", 2, nil)
	end)
end

-- Where each container grows from (they size themselves to their icons).
local BOXES = { "buffs", "removable", "other" }
local BOX_POINT = { buffs = "TOPRIGHT", removable = "BOTTOMLEFT", other = "BOTTOMRIGHT" }

-- One container. Its state is kept on b.pwBoxes, not on the game's object.
local function newBox(b, key, h, v)
	local c = CreateFrame("AuraContainer", nil, b.auraLayer or b, "CustomAuraContainerTemplate")
	assert(c and c.AddAuraGroup, "no aura container")
	c:Hide()
	c:SetFlowLayoutAnchorPoint(BOX_POINT[key])
	c:SetFlowLayoutGrowthDirection(h, v)
	return c
end

local function eachBox(b, fn)
	local x = b.pwBoxes
	if not x then return end
	for _, key in ipairs(BOXES) do if x[key] then fn(x[key], key, x) end end
end

function H.PlaceBoxes(b)
	local y = (ns.Get("heal.mana") and 5 or 1) + 2
	local at = { buffs = { -3, -3 }, removable = { 3, y }, other = { -3, y } }
	eachBox(b, function(c, key)
		local p = BOX_POINT[key]
		c:ClearAllPoints()
		c:SetPoint(p, b, p, at[key][1], at[key][2])
	end)
end

function H.HideBoxes(b)
	b.pwFollow = nil
	eachBox(b, function(c) pcall(c.SetEnabled, c, false) c:Hide() end)
	if b.pwBoxes then b.pwBoxes.unit = nil end
end

-- This frame's containers, made (again) for the current settings; nil when
-- the client has none or refused them (the rows below and the private aura
-- anchor take over). Made out of combat when it can (H.PlaceAuras): the
-- game makes ten buttons per group up front.
local held = nil -- an icon size is being dragged: the containers wait for the last one
function H.Boxes(b)
	if not (H.CanBox() and b.auraLayer) then return nil end
	if held and b.pwBoxes then return b.pwBoxes end
	local want = boxSettings()
	if b.pwBoxes and b.pwBoxes.settings == want then return b.pwBoxes end
	if b.pwBoxFailed == want then return nil end
	H.HideBoxes(b)
	b.pwBoxes = nil
	local hots, buffs = ns.Get("heal.hots"), ns.Get("heal.buffs")
	local debuffs, dispel, timers = ns.Get("heal.debuffs"), ns.Get("heal.dispel"), ns.Get("heal.timers")
	if not (hots or buffs or debuffs or dispel) then return nil end
	local bs, ds = H.BuffSize(), H.DebuffSize()
	local F = AnchorUtil and AnchorUtil.FlowDirection or { Left = -1, Right = 1, Up = 1, Down = -1 }
	local made = {}
	local ok, err = pcall(function()
		if hots or buffs then
			local c = newBox(b, "buffs", F.Left, F.Down)
			made.buffs = c
			local layout = { elementSpacing = 1, groupSpacing = 1, elementWidth = bs, elementHeight = bs }
			-- Yours, soonest to end first: HoTs lead. Only HoTs with buffs off.
			local mine = (hots and not buffs) and H.HOT_FILTER or "HELPFUL|PLAYER|RAID"
			c:AddAuraGroup("mine", mine, { maxFrameCount = H.MAX_BUFFS, sortMethod = sortMethod("Expiration", SORT_EXPIRATION),
				layout = layout, initializeFrame = dress(bs, timers and "text") })
			if buffs then -- someone else's big defensive (yours are in the group above)
				c:AddAuraGroup("defensive", "HELPFUL|BIG_DEFENSIVE|!PLAYER", { maxFrameCount = 1,
					sortMethod = sortMethod("Expiration", SORT_EXPIRATION), layout = layout, initializeFrame = dress(bs, timers and "text") })
			end
		end
		if debuffs or dispel then
			local c = newBox(b, "removable", F.Right, F.Up)
			made.removable = c
			if debuffs then
				c:AddAuraGroup("removable", "HARMFUL|RAID", { maxFrameCount = H.MAX_REMOVABLE, sortMethod = sortMethod("Default", SORT_DEFAULT),
					layout = { elementSpacing = 1, elementWidth = ds, elementHeight = ds },
					initializeFrame = dress(ds, timers and "swipe", enumValue("CustomAuraButtonDispelTypeTextureStyle", "BorderWithIcon", 1)) })
			end
			if dispel then
				c:AddAuraSlot("dispel", "HARMFUL|RAID", { sortMethod = sortMethod("Default", SORT_DEFAULT), initializeFrame = dispelEdge(b) })
			end
		end
		if debuffs then
			local c = newBox(b, "other", F.Left, F.Up)
			made.other = c
			c:AddAuraGroup("other", "HARMFUL|!RAID", { maxFrameCount = H.MAX_OTHER_DEBUFFS, sortMethod = sortMethod("Default", SORT_DEFAULT),
				layout = { elementSpacing = 1, elementWidth = ds, elementHeight = ds },
				initializeFrame = dress(ds, timers and "swipe", enumValue("CustomAuraButtonDispelTypeTextureStyle", "Border", 0)) })
		end
	end)
	if not ok then
		for _, c in pairs(made) do pcall(c.Hide, c) end
		b.pwBoxFailed, H.boxError = want, tostring(err)
		return nil
	end
	made.settings = want
	b.pwBoxes = made
	H.PlaceBoxes(b)
	return made
end

-- The fight's rows: the containers follow the frame's unit.
local function showBoxes(b, unit)
	local x = b.pwBoxes
	if type(unit) ~= "string" or x.unit == unit then return end
	x.unit = unit
	eachBox(b, function(c)
		c:SetUnit(unit)
		c:Show()
		c:SetEnabled(true)
	end)
end
-- The group changed in a fight: the same unit may be another person.
function H.BoxesLookAgain()
	for _, b in ipairs(H.buttons) do
		if b.pwFollow then eachBox(b, function(c) if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end end) end
	end
end

---------------------------------------------------------------------------
-- Our rows, between fights
---------------------------------------------------------------------------

local live = {} -- frames with a countdown running
H.live = live

-- The secure buttons: shown, hidden and given spells only out of combat.
local function setRemovable(d, data, kind, spell)
	if H.InCombat() then return end
	if not data then
		d:Hide()
		d:SetAttribute("type1", nil)
		d:SetAttribute("spell1", nil)
		d.pwAura, d.pwSpell = nil, nil
		return
	end
	d.icon:SetTexture(data.icon)
	local c = kind and DISPEL_COLOR[kind]
	d.edge:SetColor(T.Color(c or "border"))
	local n = readable(data.applications)
	d.count:SetText((type(n) == "number" and n > 1) and n or "")
	d.pwAura, d.pwSpell = readable(data.auraInstanceID), spell
	d:SetAttribute("type1", spell and "spell" or nil) -- nil: the frame's own left click
	d:SetAttribute("spell1", spell)
	d:Show()
end

-- One buff: `need` = "timed" (has a duration) or "any".
local function addBuff(b, d, seen, need, maxDuration)
	if b.pwBuffs >= H.MAX_BUFFS or type(d) ~= "table" then return end
	local id = readable(d.auraInstanceID)
	if id ~= nil and seen[id] then return end
	local dur, exp = readable(d.duration), readable(d.expirationTime)
	if need == "timed" and (type(dur) ~= "number" or dur <= 0) then return end
	if maxDuration and not (type(dur) == "number" and dur > 0 and dur <= maxDuration) then return end
	if id ~= nil then seen[id] = true end
	b.pwBuffs = b.pwBuffs + 1
	local ic = b.buffs[b.pwBuffs]
	ic:SetTexture(d.icon)
	ic.pwDuration = type(dur) == "number" and dur or nil
	ic.pwExpires = (type(exp) == "number" and exp > 0) and exp or nil
	ic:SetAlpha(1)
	ic:Show()
end

-- Each aura of `filter` in turn (stops at the end or a refusal).
local function each(unit, filter, fn)
	for i = 1, 40 do
		local d, refused = H.Aura(unit, i, filter)
		if refused or type(d) ~= "table" then return end
		if fn(d) == false then return end
	end
end

-- The buff row in a fight, from secret aura data: no two filters that could
-- list the same aura (their ids can't be compared), no duration check (the
-- in-combat HoT filter is the game's own choice). A refusal ends a filter
-- without pausing the reads that resume after the fight. Returns true when
-- the game refused a read (or the data couldn't be used at all).
function H.FightBuffs(b, unit)
	local refused = false
	local filters = {}
	if ns.Get("heal.hots") then filters[#filters + 1] = H.HOT_FILTER end
	if ns.Get("heal.buffs") then
		filters[#filters + 1] = "HELPFUL|BIG_DEFENSIVE"
		if not ns.Get("heal.hots") then filters[#filters + 1] = "HELPFUL|PLAYER|RAID" end
	end
	local seen = {}
	for _, filter in ipairs(filters) do
		for i = 1, 40 do
			if b.pwBuffs >= H.MAX_BUFFS then return refused end
			local okCall, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
			if not okCall then refused = true break end
			if d == nil then break end
			if not pcall(addBuff, b, d, seen, "any") then refused = true break end
		end
	end
	return refused
end

local handedOver = false -- the fight's rows are up (H.Fighting)

-- A frame counts down while one of its buffs has a time we can read.
local function counting(b)
	if not ns.Get("heal.timers") then return false end
	for i = 1, b.pwBuffs or 0 do if b.buffs[i].pwExpires then return true end end
	return false
end

function H.Auras(b, unit)
	if not built(b) then return end
	-- In a fight, with the game's containers up, the game keeps the rows
	-- itself: nothing of ours to draw again.
	if b.pwFollow == unit and b.pwBoxes and not H.AurasAllowed() and (held or b.pwBoxes.settings == boxSettings()) then return end
	for _, ic in ipairs(b.buffs) do ic:Hide() ic.pwText:SetText("") ic.pwShown, ic.pwExpires, ic.pwWarn = nil, nil, nil end
	for _, ic in ipairs(b.otherDebuffs) do ic:Hide() end
	for _, d in ipairs(b.removable) do setRemovable(d, nil) end
	b.pwBuffs = 0
	live[b] = nil
	if not H.AurasAllowed() then
		b.dispel:SetShown(false)
		-- Blizzard's containers draw every row.
		local ok, boxes = pcall(H.Boxes, b)
		if ok and boxes and pcall(showBoxes, b, unit) then
			H.DetachGame(b)
			b.pwFollow = unit
			H.Ticking()
			return
		end
		-- Without them: our buff row from secret data; the game draws the
		-- debuffs (and the dispel edge).
		if H.FightBuffs(b, unit) and not gameBuffs then
			gameBuffs = true -- every frame's container takes the buffs (H.AttachGame)
			for _, other in ipairs(H.buttons) do if other ~= b and other.pwUnit then H.AttachGame(other) end end
		end
		H.AttachGame(b)
		if counting(b) then live[b] = true end
		H.Timers(b)
		H.Ticking()
		return
	end
	handedOver, gameBuffs = false, false
	H.HideBoxes(b)
	H.DetachGame(b)
	-- The debuffs you can remove: the left of the row, and the frame's edge.
	local seen, best, n = {}, nil, 0
	each(unit, "HARMFUL|RAID", function(d)
		local kind = readable(d.dispelName)
		if kind and DISPEL_ORDER[kind] and (not best or DISPEL_ORDER[kind] < DISPEL_ORDER[best]) then best = kind end
		local id = readable(d.auraInstanceID)
		if id ~= nil then seen[id] = true end
		if ns.Get("heal.debuffs") and n < #b.removable then
			n = n + 1
			local spell = ns.Get("heal.cleanseClick") and kind and H.CleanseSpell(kind) or nil
			setRemovable(b.removable[n], d, kind, spell)
		end
	end)
	best = ns.Get("heal.dispel") and best or nil
	if best then b.dispel:SetColor(T.Color(DISPEL_COLOR[best])) end
	b.dispel:SetShown(best and true or false)
	-- The other debuffs: the right of the row.
	if ns.Get("heal.debuffs") then
		local m = 0
		each(unit, "HARMFUL", function(d)
			local id = readable(d.auraInstanceID)
			if id ~= nil and seen[id] then return end
			m = m + 1
			local ic = b.otherDebuffs[m]
			ic:SetTexture(d.icon)
			ic:Show()
			if m >= #b.otherDebuffs then return false end
		end)
	end
	-- The buff row: your HoTs, big defensives, your short buffs, your other buffs.
	local had = {}
	local full = function() if b.pwBuffs >= H.MAX_BUFFS then return false end end
	if ns.Get("heal.hots") then
		for i = 1, 40 do -- a client that refuses the HoT filter: skipped
			if b.pwBuffs >= H.MAX_BUFFS then break end
			local okCall, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, H.HOT_FILTER)
			if not okCall or type(d) ~= "table" then break end
			addBuff(b, d, had, "timed")
		end
		each(unit, "HELPFUL|PLAYER", function(d) addBuff(b, d, had, "timed", 60) return full() end)
	end
	if ns.Get("heal.buffs") then
		each(unit, "HELPFUL|BIG_DEFENSIVE", function(d) addBuff(b, d, had, "any") return full() end)
		each(unit, "HELPFUL|PLAYER|RAID", function(d) addBuff(b, d, had, "any") return full() end)
	end
	if counting(b) then live[b] = true end
	H.Timers(b)
	H.Ticking()
end

---------------------------------------------------------------------------
-- The time left on buffs (between fights): a light timer that runs only
-- while a countdown shows; UNIT_AURA redraws the icons themselves.
---------------------------------------------------------------------------

H.TICK = 0.1
-- Red and blinking for its last 3 seconds (the last third of a short one).
function H.WarnAt(duration) return math.min(3, (duration or 9) / 3) end

-- 75 -> "2m", 12.2 -> "13", 0.4 -> "1", an hour -> "1h": whole units,
-- rounded up, to fit an icon.
function H.FormatLeft(sec)
	if type(sec) ~= "number" or sec <= 0 then return "" end
	if sec >= 3600 then return ("%dh"):format(math.ceil(sec / 3600)) end
	if sec >= 60 then return ("%dm"):format(math.ceil(sec / 60)) end
	return ("%d"):format(math.ceil(sec))
end

-- A countdown shows only in its last minute: "57m" is wider than an icon
-- and ran over the icons beside it (a long buff shows just its icon).
H.TIMER_FROM = 60

function H.Timers(b, now)
	now = now or (GetTime and GetTime() or 0)
	local timers = ns.Get("heal.timers")
	for i = 1, b.pwBuffs or 0 do
		local ic = b.buffs[i]
		local left = ic.pwExpires and (ic.pwExpires - now)
		if not (timers and left and left <= H.TIMER_FROM) then
			if ic.pwShown ~= "" then ic.pwText:SetText("") ic.pwShown = "" end
			if ic.pwWarn then T.Paint(ic.pwText, "text") end
			ic.pwWarn = nil
			ic:SetAlpha(1)
		else
			local text = H.FormatLeft(left)
			if text ~= ic.pwShown then ic.pwText:SetText(text) ic.pwShown = text end
			local warn = left <= H.WarnAt(ic.pwDuration)
			if warn ~= ic.pwWarn then T.Paint(ic.pwText, warn and "error" or "text") ic.pwWarn = warn end
			-- Near the end it blinks, twice a second.
			ic:SetAlpha(warn and (0.4 + 0.6 * (0.5 + 0.5 * math.cos(now * 4 * math.pi))) or 1)
		end
	end
end
H.HotTimers = H.Timers

local ticker, since = nil, 0
-- The timer runs while any frame has a countdown (and the frames are on).
function H.Ticking()
	local on = ns.Get("heal.enabled") and next(live) ~= nil or false
	if on and not ticker then
		ticker = CreateFrame("Frame")
		ticker:SetScript("OnUpdate", function(_, dt)
			since = since + (dt or 0)
			if since < H.TICK then return end
			since = 0
			if not H.AurasAllowed() and not handedOver then H.Fighting() return end -- a fight began without the combat event
			local now = GetTime and GetTime() or 0
			for b in pairs(live) do H.Timers(b, now) end
		end)
	end
	if ticker then ticker:SetShown(on) end
	return on
end
function H.Ticker() return ticker end

-- Auras just turned secret: every frame switches to its fight rows.
function H.Fighting()
	handedOver = true
	for _, b in ipairs(H.buttons) do
		if b.pwUnit then H.Auras(b, b.pwUnit) else live[b] = nil end
	end
	H.Ticking()
end

-- Every frame's auras, at most five times a second (a UNIT_AURA that doesn't
-- say whose).
local soon = false
function H.AurasSoon()
	if soon then return end
	local function run()
		soon = false
		if not ns.Get("heal.enabled") then return end
		for _, b in ipairs(H.buttons) do if b.pwUnit then H.Auras(b, b.pwUnit) end end
	end
	if C_Timer and C_Timer.After then soon = true C_Timer.After(0.2, run) else run() end
end

---------------------------------------------------------------------------
-- Events and settings
---------------------------------------------------------------------------

-- The fight starts a moment after this: hand over now, while our secure
-- debuff buttons can still be hidden.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
	H.SetFighting(true)
	if ns.Get("heal.enabled") then H.Fighting() end
end)
-- Fired just before a restriction starts, or after it ends: look again soon.
ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
	if ns.Get("heal.enabled") and C_Timer and C_Timer.After then C_Timer.After(0.05, H.UpdateAll) end
end)

local AURA_SETTINGS = { ["heal.hots"] = true, ["heal.buffs"] = true, ["heal.timers"] = true, ["heal.buffSize"] = true,
	["heal.debuffs"] = true, ["heal.debuffSize"] = true, ["heal.cleanseClick"] = true, ["heal.dispel"] = true, ["heal.mana"] = true, ["*"] = true }
-- The rows (and the game's, in a fight too) take a new setting at once.
-- A size dragged with its slider is a new size every moment, and containers
-- can't be thrown away: they are made once, when it stops.
function H.AuraSettingChanged(path)
	if not AURA_SETTINGS[path] then return end
	if (path == "heal.buffSize" or path == "heal.debuffSize") and C_Timer and C_Timer.After then
		local mine = {}
		held = mine
		C_Timer.After(0.3, function()
			if held ~= mine then return end
			held = nil
			H.AuraSettingChanged("*")
		end)
	end
	for _, b in ipairs(H.buttons) do
		H.DetachGame(b)
		-- New containers for the new settings, out of combat when it can.
		if H.CanBox() and not H.InCombat() then pcall(H.Boxes, b) pcall(H.PlaceBoxes, b) end
		if b.pwUnit and ns.Get("heal.enabled") then H.Auras(b, b.pwUnit) end
	end
	H.Ticking()
end

---------------------------------------------------------------------------
-- /pwheal auras: what the game gives us for each frame's unit, for a bug
-- report. Typed in a fight it shows whether our reads are refused, empty,
-- or secret.
---------------------------------------------------------------------------

local function describe(unit, filter)
	local okCall, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, filter)
	if not okCall then return "refused (" .. tostring(d):sub(1, 60) .. ")" end
	if d == nil then return "none" end
	local secret = H.IsSecret(d) and "secret table" or type(d)
	local okIcon, ic = pcall(function() return d.icon end)
	if not okIcon then return secret .. ", fields unreadable" end
	return ("%s, icon %s"):format(secret, H.IsSecret(ic) and "secret" or tostring(ic))
end

function H.AuraReport()
	local lines = {}
	local fight = (InCombatLockdown and InCombatLockdown()) and "in a fight" or "out of a fight"
	lines[#lines + 1] = ("auras %s: readable %s, game draws buffs %s"):format(fight,
		H.AurasAllowed() and "yes" or "no", gameBuffs and "yes" or "no")
	local boxes = 0
	for _, b in ipairs(H.buttons) do if b.pwBoxes then boxes = boxes + 1 end end
	lines[#lines + 1] = ("fight rows: %s"):format(not H.CanBox() and "the private aura anchor (no aura containers on this client)"
		or boxes > 0 and ("Blizzard's aura containers, on %d frame(s)"):format(boxes)
		or ("the private aura anchor (containers refused: %s)"):format(tostring(H.boxError or "none made yet"):sub(1, 80)))
	local seen = {}
	for _, b in ipairs(H.buttons) do
		local unit = b.pwUnit
		if type(unit) == "string" and not seen[unit] then
			seen[unit] = true
			lines[#lines + 1] = ("%s: HoTs %s; buffs %s; game row %s"):format(unit, describe(unit, H.HOT_FILTER),
				describe(unit, "HELPFUL"), b.pwAnchor and "on" or "off")
		end
	end
	return lines
end
ns.Commands = ns.Commands or {}
ns.Commands.auras = function() for _, line in ipairs(H.AuraReport()) do ns.Print(line) end end
