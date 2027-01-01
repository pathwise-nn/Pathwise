-- Pathwise Gear's pages in its own options window (Kit/Options.lua draws
-- them; the row kinds are listed there): Upgrades (who scores items, the
-- spec and its stat priority, custom weights, the upgrades in your bags),
-- Your gear (the whole character and where to go for it), Hunts (one slot's best, ranked, and what you track), Best in Slot (Level), then the look and profile pages every Pathwise addon
-- has. /pwgear, the minimap button or Pathwise's suite list opens it.

local ADDON, ns = ...
local C = ns.Config
local S, Gear, W, P = ns.S, ns.Gear, ns.Weights, ns.Panel

local GREEN = { 0x7F / 255, 0xD9 / 255, 0x8F / 255, 1 } -- the loot browser's upgrade green
local TWO = { [11] = " 1", [12] = " 2", [13] = " 1", [14] = " 2" }

-- The character panel's own picture for an empty slot.
local function slotIcon(slot)
	local f = slot and C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfoForInvSlot
	if not f then return nil end
	local ok, _, tex = pcall(f, slot)
	return ok and ns.Readable(tex) or nil
end

local function upgradeRows()
	local rows = { { "heading", "Pathwise Gear" } }
	local weights, name, from = Gear.Weights()
	rows[#rows + 1] = { "text", from == "imported" and ("Scoring with your custom weights \"%s\"."):format(name)
		or ("Scoring with Pathwise's %s weights."):format(name), "text2" }

	-- Spec and stat priority (Pathwise's weights).
	local class = Gear.Client.Class()
	local key, _, how = Gear.Spec()
	rows[#rows + 1] = { "heading", "Spec" }
	local specs = { { "Follow my talents", "auto" } }
	for _, s in ipairs(W.Specs(class)) do specs[#specs + 1] = { (s.label:gsub(" %b()", "")), s.key } end
	rows[#rows + 1] = { "dropdown", "Spec", {
		get = function() return how == "chosen" and key or "auto" end,
		set = function(v)
			if v == "auto" then
				local t = {}
				for k, x in pairs(S.Get("gear.spec") or {}) do t[k] = x end
				t[class] = nil
				S.Set("gear.spec", t)
				Gear.Clear()
			else
				Gear.SetSpec(v)
			end
		end,
	}, specs, how == "auto" and ("Following your talents (or the usual levelling spec): %s."):format(tostring((select(2, Gear.Spec())))) or "Chosen by you." }
	-- Following your talents: each tree you put points in counts for its share.
	local mix = how == "auto" and Gear.Mix() or {}
	if #mix >= 2 then
		local parts = {}
		for _, m in ipairs(mix) do parts[#parts + 1] = ("%s %d (%d%%)"):format((m.spec.label:gsub(" %b()", "")), m.points, math.floor(m.share * 100 + 0.5)) end
		rows[#rows + 1] = { "text", "Your talents mix the weights: " .. table.concat(parts, ", ") .. ".", "text2" }
	end
	local top = Gear.Client.Level() >= W.MAX_LEVEL
	local main, pct = P.Priority(weights)
	rows[#rows + 1] = { "heading", "Stat priority" }
	rows[#rows + 1] = { "text", main ~= "" and main or "No stats", "text" }
	if pct ~= "" then rows[#rows + 1] = { "text", "Per 1%: " .. pct, "text2" } end
	local spec = from ~= "imported" and W.Spec(class, key)
	local note = spec and (top and spec.maxNote or spec.note)
	if note then rows[#rows + 1] = { "text", "The class guides agree: " .. note .. ".", "muted" } end
	if from ~= "imported" then
		rows[#rows + 1] = { "text", top and "Pathwise's weights for raids at level 60: the order of Wowhead's Forever guides, the distances mostly as WoWSims measured them. Above a cap a stat is worth much less than its weight says."
			or "Pathwise's levelling weights, in the order of the Icy Veins and Mobalytics Forever guides. At level 60 its raid weights take over.", "muted" }
	end
	rows[#rows + 1] = { "text", "Items give Hit, Crit and the like in points: 10 Hit, Haste or Expertise, 12 Dodge, 14 Crit, 15 Parry or 5 Block make 1%. Pathwise counts them in percent.", "muted" }

	-- Custom weights, pasted.
	rows[#rows + 1] = { "heading", "Custom weights (optional)" }
	rows[#rows + 1] = { "input", "gear.import", "Paste your own, like Intellect=1.2, Stamina=0.5, Crit=14 (Crit, Hit and the like per 1%; a guide site's scale string works too), then Apply.", function(text)
		local scale, err = Gear.ImportScale(text)
		if not scale then ns.Print(tostring(err)) return false end
		local extra = #scale.ignored > 0 and (" (left out: %s)"):format(table.concat(scale.ignored, ", ")) or ""
		ns.Print(("imported \"%s\"%s."):format(scale.name, extra))
		return true
	end }
	for _, sc in ipairs(Gear.Scales()) do
		local inUse = from == "imported" and name == sc.name
		rows[#rows + 1] = { "button", inUse and ("Stop using \"%s\""):format(sc.name) or ("Use \"%s\""):format(sc.name), function()
			Gear.UseScale(not inUse and sc.name or nil)
		end, inUse and "accent" or "default" }
	end

	-- Upgrades waiting in the bags.
	local ups = P.BagUpgrades(8)
	rows[#rows + 1] = { "heading", ("Upgrades in your bags (%d)"):format(#ups) }
	if #ups == 0 then rows[#rows + 1] = { "text", "None right now.", "muted" } end
	for _, u in ipairs(ups) do
		rows[#rows + 1] = { "item", u.link, { title = u.name, sub = u.slot or "", corner = u.pct and ("+%.1f%%"):format(u.pct) or "EMPTY SLOT", cornerColor = GREEN } }
	end

	rows[#rows + 1] = { "heading", "Options" }
	rows[#rows + 1] = { "toggle", "Line on item tooltips", "gear.tooltip", "Whether an item is an upgrade for your spec, and by how much." }
	rows[#rows + 1] = { "toggle", "Arrow on bag upgrades", "gear.bags", "A gold arrow on items in the game's bags that are upgrades: bigger for a big one (+10% or more), grey for one you can wear from a later level." }
	rows[#rows + 1] = { "toggle", "Say when I pick up an upgrade", "gear.alert", "A chat line with how much better it is and the stats that make it so." }
	rows[#rows + 1] = { "toggle", "Best quest reward", "gear.rewards", ns.Pathwise() and "With a choice of rewards, the best one for you is named in chat and on its tooltip; Pathwise's quest automation can take it."
		or "With a choice of rewards, the best one for you is named in chat and on its tooltip." }
	rows[#rows + 1] = { "slider", "Smallest upgrade shown", "gear.minUpgrade", 0, 0.1, 0.01, "percent" }
	return rows
end

local function bestRows()
	local Best = ns.Best
	local rows = { { "heading", "Best in Slot (Level)" } }
	-- With Pathwise, its arrow; without it, the game's own map pin.
	local arrow = ns.Pathwise() ~= nil
	local list, pending = Best.List()
	local _, name = Gear.Weights()
	local level = Gear.Client.Level()
	local ahead = S.Get("gear.bisAhead") or 0
	rows[#rows + 1] = { "text", ("Level %d%s  ·  %s weights"):format(level, ahead > 0 and (" (and the next %d)"):format(ahead) or "", tostring(name)), "text2" }
	local missing = 0
	for _, e in ipairs(list) do if not (e.have or e.beaten) then missing = missing + 1 end end
	rows[#rows + 1] = { "text", missing == 0 and #list > 0 and "You have the best of everything Pathwise knows for your level."
		or ("%d of %d slots to chase. Click one: %s."):format(missing, #list, arrow and "the arrow leads to it" or "a pin on your map shows where") }
	if pending > 0 then rows[#rows + 1] = { "text", ("Loading %d items from the game..."):format(pending), "muted" } end
	for _, e in ipairs(list) do
		local corner, color
		if e.wearing then corner, color = "WEARING", "muted"
		elseif e.have then corner, color = "IN YOUR BAGS", "success"
		elseif e.pct then corner, color = ("%+.0f%%"):format(e.pct), e.pct > 0 and GREEN or "muted"
		else corner, color = "EMPTY SLOT", GREEN end
		local bits = { e.slotName .. (TWO[e.slot] or "") }
		if e.minLevel and e.minLevel > level then bits[#bits + 1] = ("from level %d"):format(e.minLevel) end
		bits[#bits + 1] = Best.SourceText(e.source)
		-- What you wear beats all that is left to get: that piece, not a worse one.
		if e.beaten then
			rows[#rows + 1] = { "item", e.worn.link, { title = e.worn.name, sub = bits[1] .. "  ·  Nothing better to get at your level", corner = "WEARING", cornerColor = "muted",
				onClick = function() ns.Hunts.Show(e.slot) end } }
		else rows[#rows + 1] = { "item", e.link, { title = e.name, sub = table.concat(bits, "  ·  "), corner = corner, cornerColor = color,
			dim = e.minLevel and e.minLevel > level or nil,
			onClick = function(button)
				if button == "RightButton" then ns.Hunts.Hide(e.id)
				elseif Best.Chase(e) then
					ns.Print(("%s %s for %s."):format(arrow and "the arrow leads to" or "a pin on your map shows", Best.SourceText(e.source), tostring(e.name)))
				else
					ns.Print(("%s comes from %s; there is no place to point at."):format(tostring(e.name), Best.SourceText(e.source)))
				end
			end } }
		end
	end
	if #list > 0 then rows[#rows + 1] = { "text", "Right-click: not for me, out of every list.", "muted" } end
	if #list == 0 and pending == 0 then rows[#rows + 1] = { "text", "No gear found for your level yet." } end

	rows[#rows + 1] = { "heading", "Options" }
	rows[#rows + 1] = { "choice", "Look ahead", "gear.bisAhead", { { "Now", 0 }, { "+3", 3 }, { "+5", 5 } } }
	rows[#rows + 1] = { "toggle", "Alert when I pick one up", "gear.bisAlert", "On screen, with a sound and a chat line, and a gold star in your bags: for your level and for the level an item needs." }
	rows[#rows + 1] = { "choice", "Crafted gear", "gear.bisCrafted", { { "All", "all" }, { "Mine", "mine" }, { "Off", "off" } },
		"All: crafts you could buy from the Auction House or a crafter, and your own. Mine: only what your professions make." }
	rows[#rows + 1] = { "toggle", "Season of Discovery recipes", "gear.bisSod", "They are in Forever's game files and some were found in Forever; not all are confirmed." }
	rows[#rows + 1] = { "toggle", "Raid gear", "gear.bisRaids" }
	rows[#rows + 1] = { "text", "Worked out in game from Pathwise's weights and the item's stats as the game gives them. Where items come from: QuestieDB's Forever data; recipes: Forever's game files.", "muted" }
	if not arrow then rows[#rows + 1] = { "text", "With Pathwise: Leveling & Professions installed too, its arrow leads you there instead of a map pin, and recipes you know are marked.", "muted" } end
	return rows
end

-- Your gear: the whole character, what you wear against the best you can
-- get, and where to go for it (Plan.lua).
local function slotCard(r)
	local Best, Hunts = ns.Best, ns.Hunts
	local name = r.slotName .. (TWO[r.slot] or "")
	if not r.best or r.state == "best" then
		if not r.worn then
			return { "item", nil, { title = r.state == "none" and "Not used" or "Nothing found yet", titleColor = "muted", sub = name, icon = slotIcon(r.slot),
				half = true, dim = true, onClick = r.state ~= "none" and function() Hunts.Show(r.slot) end or nil } }
		end
		return { "item", r.worn.link, { half = true, title = r.worn.name, sub = name .. "  ·  " .. (r.gives and "gives way to the two-hander" or "|cff7FD98Fthe best|r"),
			onClick = function() Hunts.Show(r.slot) end } }
	end
	local e = r.best
	local tracked = Hunts.IsTracked(e.id)
	local gain = r.pct and ("+%.0f%%"):format(r.pct) or "empty slot"
	local bits = { name }
	if r.state == "have" then bits[2] = "|cff7FD98Fyou have it: put it on|r"
	else
		bits[2] = "|cff7FD98F" .. gain .. "|r"
		if r.state == "later" then bits[3] = ("level %d"):format(math.max(e.minLevel or 0, e.from or 0)) end
	end
	local mark -- the diamond: lit when tracked; none for what you have
	if r.state ~= "have" then mark = tracked and true or false end
	return { "item", e.link, { half = true, title = e.name, sub = table.concat(bits, "  ·  "), chosen = tracked,
		dim = r.state == "later", mark = mark,
		markTip = tracked and "Tracking: click to stop" or "Track it",
		onMark = function() if tracked then Hunts.Untrack(e.id) else Hunts.Track({ id = e.id, name = e.name, slot = r.slot, source = e.source }) end end,
		onClick = function(button)
			if button == "RightButton" then Hunts.Hide(e.id) else Hunts.Show(r.slot) end
		end } }
end

local SHOW = 4 -- stops shown before "Show more"
local allStops = false
local function planRows()
	local Plan = ns.Plan
	local plan = Plan.Build()
	local level = Gear.Client.Level()
	local _, weights = Gear.Weights()
	local rows = { { "heading", "Your gear" } }
	local pct = math.floor(plan.share * 100 + 0.5)
	rows[#rows + 1] = { "meter", plan.level == level and ("Of the best you can get at level %d"):format(level) or ("Of the best you can get by level %d"):format(plan.level),
		plan.share, ("%d%%"):format(pct) }
	rows[#rows + 1] = { "choice", "Plan for", "gear.planFor", { { "Now", 0 }, { "+5 levels", 5 }, { "Level 60", 60 } },
		("Scored with your %s weights. Raid gear and crafted gear: as set on Best in Slot."):format(tostring(weights)) }
	if plan.pending > 0 then rows[#rows + 1] = { "text", ("Loading %d items from the game: this fills in."):format(plan.pending), "muted" } end

	-- Where to go.
	rows[#rows + 1] = { "heading", "Where to go next" }
	if #plan.stops == 0 then
		rows[#rows + 1] = { "text", plan.pending > 0 and "Still loading." or "Nowhere: you wear, or have in your bags, the best Pathwise knows of.", "text2" }
	else
		rows[#rows + 1] = { "text", "The stops that add the most to your gear as a whole; quests, vendors and crafts are sure, drops take luck, so they rank lower. Click one to track all of it and be shown the way.", "text2" }
	end
	for i, s in ipairs(plan.stops) do
		if i > SHOW and not allStops then
			rows[#rows + 1] = { "button", ("Show %d more"):format(#plan.stops - SHOW), function() allStops = true end }
			break
		end
		local names = {}
		for _, r in ipairs(s.items) do names[#names + 1] = tostring(r.best.name) end
		rows[#rows + 1] = { "item", s.items[1].best.link, { title = s.name, titleColor = "text", sub = s.what .. ":  " .. table.concat(names, ", "),
			corner = s.share and ("+%.0f%% OVERALL"):format(math.max(1, s.share * 100)) or "", cornerColor = GREEN, dim = s.later,
			onClick = function() Plan.Go(s) end } }
	end

	-- The character: two columns, the weapons at the bottom.
	local by = {}
	for _, r in ipairs(plan.slots) do by[r.slot] = r end
	rows[#rows + 1] = { "heading", "Slot by slot" }
	for i = 1, math.max(#Plan.LEFT, #Plan.RIGHT) do
		for _, side in ipairs({ Plan.LEFT, Plan.RIGHT }) do
			local r = side[i] and by[side[i]]
			if r then rows[#rows + 1] = slotCard(r) end
		end
	end
	rows[#rows + 1] = { "text", "Click a slot for everything you could get there. The diamond tracks the piece. Right-click: not for me.", "muted" }
	return rows
end

-- Hunts: the best you can get for one slot, ranked, and the gear you track,
-- as item cards like Pathwise's recipe book and loot browser.
local UPGRADE = GREEN
local function huntRows()
	local Best, Hunts = ns.Best, ns.Hunts
	local level = Gear.Client.Level()
	local ahead = S.Get("gear.bisAhead") or 0
	local slot = Hunts.slot
	local rows = { { "heading", "Hunts" } }
	rows[#rows + 1] = { "text", "Right-click a slot on your character panel to see the best you can get for it. Track one: "
		.. (ns.Pathwise() and "the arrow leads you there" or "a pin on your map shows where")
		.. ", and you'll know when you have it.", "text2" }

	-- The slot, and its best, ranked.
	local slots = {}
	for _, s in ipairs(Best.ORDER) do slots[#slots + 1] = { Gear.SLOT_NAMES[s] .. (TWO[s] or ""), s } end
	rows[#rows + 1] = { "dropdown", "Slot", { get = function() return Hunts.slot end, set = function(v) Hunts.slot = v S.Refresh() end }, slots }
	local list, pending = Best.Ranked(slot, 10)
	rows[#rows + 1] = { "heading", ("Best for your %s  ·  level %d%s"):format(Gear.SLOT_NAMES[slot]:lower(), level + ahead, ahead > 0 and " (looking ahead)" or "") }
	if pending > 0 then rows[#rows + 1] = { "text", ("Loading %d items from the game..."):format(pending), "muted" } end
	if #list == 0 and pending == 0 then rows[#rows + 1] = { "text", "Nothing Pathwise knows of for this slot at your level.", "muted" } end
	for _, e in ipairs(list) do
		local tracked = Hunts.IsTracked(e.id)
		local corner, color
		if e.wearing then corner, color = "WEARING", "muted"
		elseif e.have then corner, color = "IN YOUR BAGS", "muted"
		elseif tracked then corner, color = "TRACKING", "accent"
		elseif e.pct then corner, color = ("%+.0f%%"):format(e.pct), e.pct > 0 and UPGRADE or "muted"
		else corner, color = "EMPTY SLOT", UPGRADE end
		local bits = { ("#%d"):format(e.rank) }
		if e.slotName ~= Gear.SLOT_NAMES[slot] then bits[#bits + 1] = e.slotName end
		if e.minLevel and e.minLevel > level then bits[#bits + 1] = ("from level %d"):format(e.minLevel)
		elseif e.minLevel and e.minLevel > 0 then bits[#bits + 1] = ("level %d"):format(e.minLevel) end
		bits[#bits + 1] = Best.SourceText(e.source)
		local mark -- the diamond: lit when tracked; none for what you have
		if not e.have then mark = tracked and true or false end
		rows[#rows + 1] = { "item", e.link, {
			title = e.name, sub = table.concat(bits, "  ·  "), corner = corner, cornerColor = color,
			chosen = tracked, mark = mark, dim = e.minLevel and e.minLevel > level,
			markTip = tracked and "Tracking: click to stop" or "Track it",
			onMark = function() if tracked then Hunts.Untrack(e.id) else Hunts.Track(e) end end,
			onClick = function(button)
				if button == "RightButton" then Hunts.Hide(e.id)
				elseif e.have then S.Print(("you have %s already."):format(tostring(e.name)))
				elseif tracked then Hunts.Chase(e.id)
				else Hunts.Track(e) end
			end,
		} }
	end
	if #list > 0 then rows[#rows + 1] = { "text", "Click a card or its diamond to track it; once tracked, a click shows the way. Right-click: not for me, out of every list. Ranked by Pathwise's weights for your spec.", "muted" } end

	-- What you track.
	local tracked = Hunts.Tracked()
	rows[#rows + 1] = { "heading", ("Tracking (%d)"):format(#tracked) }
	if #tracked == 0 then rows[#rows + 1] = { "text", "Nothing yet: pick one above.", "muted" } end
	for _, t in ipairs(tracked) do
		local bits = {}
		if t.slot then bits[#bits + 1] = Gear.SLOT_NAMES[t.slot] end
		bits[#bits + 1] = t.entry and Best.SourceText(t.entry.source) or "no source left that Pathwise knows of"
		rows[#rows + 1] = { "item", "item:" .. t.id, {
			title = t.name, sub = table.concat(bits, "  ·  "), corner = "SHOW THE WAY", chosen = true, mark = true,
			markTip = "Tracking: click to stop",
			onMark = function() Hunts.Untrack(t.id) end,
			onClick = function(button) if button == "RightButton" then Hunts.Hide(t.id) else Hunts.Chase(t.id) end end,
		} }
	end

	local done = Hunts.Done()
	if #done > 0 then
		rows[#rows + 1] = { "heading", ("Done (%d)"):format(#done) }
		for _, d in ipairs(done) do
			rows[#rows + 1] = { "item", "item:" .. d.id, { title = d.name, sub = d.slot and Gear.SLOT_NAMES[d.slot] or "", corner = "DONE", cornerColor = "success" } }
		end
		rows[#rows + 1] = { "button", "Clear the done list", function() Hunts.ClearDone() end }
	end

	local hidden = Hunts.Hidden()
	if #hidden > 0 then
		rows[#rows + 1] = { "heading", ("Hidden (%d)"):format(#hidden) }
		rows[#rows + 1] = { "text", "Left out of every list, Best in Slot too. Click one to show it again.", "muted" }
		for _, h in ipairs(hidden) do
			rows[#rows + 1] = { "item", "item:" .. h.id, { title = h.name, sub = "Hidden", corner = "SHOW AGAIN", cornerColor = "muted", dim = true,
				onClick = function() Hunts.Unhide(h.id) end } }
		end
	end

	rows[#rows + 1] = { "heading", "Options" }
	rows[#rows + 1] = { "toggle", "Right-click a slot opens this", "gear.slotClick", "On the character panel. A right-click on a trinket you can use still uses it too." }
	rows[#rows + 1] = { "toggle", "Alert when a hunt is done", "gear.huntAlert", "On screen, with a sound and a chat line." }
	return rows
end

C.CATEGORIES = {
	{ key = "gear", name = "Upgrades", rows = upgradeRows },
	{ key = "plan", name = "Your gear", rows = planRows },
	{ key = "hunts", name = "Hunts", rows = huntRows },
	{ key = "best", name = "Best in Slot", rows = bestRows },
	{ key = "look", name = "Look and accent", rows = C.AccentRows },
	{ key = "colors", name = "Colors", rows = C.ColorRows },
	{ key = "help", name = "Help and feedback", rows = C.CommunityRows },
	{ key = "profile", name = "Profile", rows = function() return C.ProfileRows() end },
}

-- Redraw as Best in Slot's items arrive, and when Gear's verdicts change.
S.On("GEAR_BEST_UPDATED", function() if S.IsOpen("best") or S.IsOpen("hunts") or S.IsOpen("plan") then S.Refresh() end end)
S.On("GEAR_UPDATED", function() S.Refresh() end)
