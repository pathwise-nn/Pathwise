-- Buffs and debuffs in a fight: the game's own aura containers.
--
-- In a fight Forever keeps aura data secret, so the rows in Elements.lua
-- could show icons only: no time left, no tooltip, no dispel color. The
-- client has containers for this (Blizzard_AuraContainer's
-- CustomAuraContainerTemplate): we say which auras and dress each button
-- once; the game fills them, secret data and all. They take over the moment
-- a fight starts and hand back when it ends. A client without them, or one
-- that refuses, keeps the rows of Elements.lua in the fight too.
--
-- One container per frame: its buffs in the first line, its debuffs in the
-- next (the first when there are no buffs), as the rows lie between fights.

local ADDON, ns = ...
local T = ns.Theme
local U = ns.Units

local fighting = false
local function inFight() return fighting or (InCombatLockdown and InCombatLockdown()) or false end
function U.CanBox() return type(AuraContainerInbound) == "table" and type(CreateFrame) == "function" end

-- The game reports an error in these callbacks to the player: each step on
-- its own, so one it refuses costs only itself.
local function try(fn, ...) return pcall(fn, ...) end
local function dress(size)
	return function(btn)
		pcall(function()
			try(btn.SetSize, btn, size, size)
			local edge = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
			edge:SetAllPoints()
			T.Paint(edge, "border")
			-- The same edge in the color of a curse, a poison, a disease or
			-- magic: the game colors it.
			local kind = btn:CreateTexture(nil, "BACKGROUND", nil, 2)
			kind:SetAllPoints()
			kind:SetColorTexture(1, 1, 1, 1)
			local styles = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
			try(btn.AddDispelTypeTexture, btn, kind, { style = styles and styles.PreserveAsset or 3 })
			local icon = btn:CreateTexture(nil, "ARTWORK")
			icon:SetPoint("TOPLEFT", 1, -1)
			icon:SetPoint("BOTTOMRIGHT", -1, 1)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			try(btn.SetIcon, btn, icon)
			local ok, cd = pcall(CreateFrame, "Cooldown", nil, btn, "CooldownFrameTemplate")
			if ok and cd then
				cd:SetAllPoints(icon)
				try(cd.SetDrawEdge, cd, false)
				try(cd.SetHideCountdownNumbers, cd, true)
				try(btn.SetDurationCooldown, btn, cd)
			end
			local over = CreateFrame("Frame", nil, btn) -- over the cooldown's shade
			over:SetAllPoints()
			try(over.SetFrameLevel, over, (btn:GetFrameLevel() or 1) + 3)
			local count = over:CreateFontString(nil, "OVERLAY", nil, 7)
			count:SetPoint("BOTTOMRIGHT", -1, 1)
			T.BarText(count, "small")
			try(btn.SetApplicationCount, btn, count)
			try(btn.SetTooltipAnchorPoint, btn, "ANCHOR_BOTTOMRIGHT", 0, 0)
		end)
	end
end

local function debuffFilter(f)
	return (ns.Get("units.onlyMyDebuffs") and f.unit ~= "player" and "HARMFUL|PLAYER" or "HARMFUL") .. "|INCLUDE_NAME_PLATE_ONLY"
end

-- This frame's container, made the first time it is asked for (before a
-- fight, by U.Build: the game makes ten buttons a group up front).
function U.AuraBox(f)
	if f.pwBox then return f.pwBox end
	if f.pwNoBox or not (f.auras and U.CanBox()) then return nil end
	local c
	local ok = pcall(function()
		local F = AnchorUtil and AnchorUtil.FlowDirection or { Right = 1, Down = -1 }
		c = CreateFrame("AuraContainer", nil, f, "CustomAuraContainerTemplate")
		assert(c and c.AddAuraGroup, "no aura container")
		c:Hide()
		c:SetFlowLayoutAnchorPoint("TOPLEFT")
		c:SetFlowLayoutGrowthDirection(F.Right, F.Down)
		local function group(key, filter, opts, line)
			local size = opts.size or 22
			c:AddAuraGroup(key, filter, { maxFrameCount = opts.count or 8, initializeFrame = dress(size),
				layout = { elementSpacing = 3, lineSpacing = 3, groupLineSpacing = 3, forceNewLine = line, elementWidth = size, elementHeight = size } })
		end
		if f.buffs then group("buffs", f.buffs.opts.filter, f.buffs.opts, false) end
		f.pwBoxFilter = debuffFilter(f)
		group("debuffs", f.pwBoxFilter, f.auras.opts, f.buffs ~= nil)
	end)
	if not ok then
		if c then pcall(c.Hide, c) end
		f.pwNoBox = true
		return nil
	end
	f.pwBox = c
	return c
end

function U.HideAuraBox(f)
	local c = f.pwBox
	if not (c and f.pwBoxed) then return end
	f.pwBoxed = nil
	pcall(c.SetEnabled, c, false)
	c:Hide()
end

-- In a fight: true when the game draws this frame's auras (U.UpdateAuras
-- then leaves the rows alone).
function U.FightAuras(f)
	if not (f.def and ns.Get("units.auras") and inFight()) then U.HideAuraBox(f) return false end
	local c = U.AuraBox(f)
	if not c then return false end
	if f.pwBoxed then return true end
	local ok = pcall(function()
		local filter = debuffFilter(f)
		if filter ~= f.pwBoxFilter then c:SetAuraGroupFilterString("debuffs", filter) f.pwBoxFilter = filter end
		c:ClearAllPoints()
		if f.auras.opts.at == "RIGHT" then
			c:SetPoint("TOPLEFT", f, "RIGHT", 4, (f.auras.opts.size or 22) / 2)
		else
			c:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, (f.castbar and not f.castbar.pwAway) and -24 or -4)
		end
		c:SetUnit(f.unit)
		c:Show()
		c:SetEnabled(true)
	end)
	f.pwBoxed = true
	if not ok then U.HideAuraBox(f) f.pwNoBox, f.pwBox = true, nil return false end
	for _, row in ipairs({ f.auras, f.buffs }) do
		for _, b in ipairs(row.icons) do b:Hide() end
	end
	return true
end

-- The same unit may be someone else now (a new target, a changed party).
local function again()
	for _, f in pairs(U.frames) do
		if f.pwBoxed and f.pwBox.UpdateAllAuras then pcall(f.pwBox.UpdateAllAuras, f.pwBox) end
	end
end
ns.RegisterEvent("PLAYER_TARGET_CHANGED", again)
ns.RegisterEvent("GROUP_ROSTER_UPDATE", again)

local function all() for _, f in pairs(U.frames) do if f.auras then pcall(U.UpdateAuras, f) end end end
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() fighting = true all() end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() fighting = false all() end)
-- "Only your own debuffs", or the rows off, changed in a fight.
ns.On("SETTING_CHANGED", function(path)
	if path ~= "units.onlyMyDebuffs" and path ~= "units.auras" and path ~= "*" then return end
	for _, f in pairs(U.frames) do U.HideAuraBox(f) end
	all()
end)
