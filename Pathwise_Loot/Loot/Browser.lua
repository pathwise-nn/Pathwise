-- Pathwise Loot's window, laid out like Pathwise's recipe book: a tab per
-- boss along the top (its portrait, else the icon of its best drop), the boss's name, a button
-- per kind of item (all, armor, weapons, jewelry, other), a card per item in
-- as many columns as fit, and a footer with "Show" (everything, only what your
-- class can use, or only what is for your spec: Spec.lua) and the arrows to the
-- boss before or after. After the bosses, a tab for the gear of the instance's
-- rares and other monsters.
--
-- "All instances" opens the contents: a card per dungeon or raid (For you,
-- Dungeons, Raids, Your wishlist along the top). "For you" ranks what is
-- worth running at your level (Worth.lua). The search box looks through every
-- boss's loot.
--
-- An item card: the item's icon and name in its quality color, a dot in that
-- color with its slot and levels, a corner note (an upgrade from Pathwise
-- Gear, or how often you have seen it drop) and a diamond for the wishlist.
-- Upgrades are outlined. Hover: the game's item tooltip. Shift-click /
-- Ctrl-click: the game's own modified click. Right-click or the diamond:
-- wishlist.
--
-- Drag the window's corner to make it any size (the cards fill as many
-- columns as fit); the pin on its header keeps it where it is.
--
--   B.Show() / B.Hide() / B.Toggle() / B.Frame() / B.IsShown()
--   B.SelectInstance(map) / B.SelectBoss(id) / B.Contents(group) / B.Wishlist() / B.Search(text)
--   B.Wing(i | nil)       an instance with wings (Scarlet Monastery): only that wing's bosses; nil: all
--   B.State() -> { mode = "boss" | "contents" | "worth" | "wishlist" | "search", map, boss, wing, group, text }
--   B.Rows() -> the item cards shown: { { item, encounter, entry, where }, ... }

local ADDON, ns = ...
local T = ns.Theme
local A = ns.Anim
local L = ns.Loot
local B = {}
ns.LootBrowser = B

local floor, max, min = math.floor, math.max, math.min
local readable = ns.Readable

local W_, H_ = 680, 600
local PAD, HEADER_H, FOOT_H = 16, 36, 46
local TAB_GAP = 5
local CARD_MIN_W, CARD_H, CARD_GAP = 230, 46, 8
local CHAPTER_H = 40
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local CHOSEN = { 0x13 / 255, 0x23 / 255, 0x32 / 255, 1 } -- the recipe book's chosen-card ground

-- The window's size (its grip) and its pin.
ns.Defaults("loot", { width = W_, height = H_, locked = false })
local MIN_W, MIN_H, MAX_W, MAX_H = 560, 460, 1400, 1100

local state = { mode = "boss" }
local shown = {} -- the item cards' data, for B.Rows()
local W = {} -- the window's frames
local draw

---------------------------------------------------------------------------
-- Small builders
---------------------------------------------------------------------------

-- Through T.Paint: a color by name is painted again when the theme changes.
local function paint(tex, c, a) T.Paint(tex, c, a) end

local function textColor(fs, c)
	c = type(c) == "table" and c or T.Color(c)
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

local function divider(parent)
	local t = parent:CreateTexture(nil, "BORDER")
	t:SetHeight(1)
	T.Paint(t, "divider")
	return t
end

-- Four 1 px edges around a frame; returns them to recolour.
local function edges(f, layer)
	local out = {}
	for _, spec in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
		{ "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
		local t = f:CreateTexture(nil, layer or "BORDER")
		t:SetPoint(spec[1])
		t:SetPoint(spec[2])
		if spec[3] then t:SetWidth(spec[3]) else t:SetHeight(spec[4]) end
		out[#out + 1] = t
	end
	return out
end

-- A rounded border (T.Round) or a list of edges.
local function paintEdges(list, c, a)
	if list.SetColor then paint(list, c, a) return end
	for _, t in ipairs(list) do paint(t, c, a) end
end

-- The window's size as saved (within the grip's limits), and as it is now.
local function saved()
	local function clamp(v, lo, hi, d) v = tonumber(v) or d return max(lo, min(hi, v)) end
	return clamp(ns.Get("loot.width"), MIN_W, MAX_W, W_), clamp(ns.Get("loot.height"), MIN_H, MAX_H, H_)
end
local function size()
	if W.frame then return W.frame:GetWidth() or W_, W.frame:GetHeight() or H_ end
	return saved()
end
local function width() return (size()) end
local function height() local _, h = size() return h end

-- An icon square with a thin dark rim, like the game's own icons.
local function iconFrame(parent, size)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(size, size)
	local rim = holder:CreateTexture(nil, "BACKGROUND")
	rim:SetAllPoints()
	rim:SetColorTexture(0, 0, 0, 1)
	local tex = holder:CreateTexture(nil, "ARTWORK")
	tex:SetPoint("TOPLEFT", 1, -1)
	tex:SetPoint("BOTTOMRIGHT", -1, 1)
	tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	holder.tex = tex
	return holder
end

-- A flat toggle, like the recipe book's "Way" choices: accent when chosen.
local function segment(parent, label, onClick)
	local b = CreateFrame("Button", nil, parent)
	T.Round(b, "bg2", false, T.RADIUS.card)
	b.pwText = T.Text(b, "button", "text2")
	b.pwText:SetPoint("CENTER")
	b.pwText:SetJustifyH("CENTER")
	b.pwText:SetJustifyV("MIDDLE")
	b.pwText:SetText(label)
	b:SetHeight(24)
	T.FitText(b, b.pwText, 18)
	b:SetScript("OnClick", onClick)
	function b:SetOn(on)
		self.pwOn = on
		paint(self.pwGround, on and "accent" or "bg2")
		textColor(self.pwText, on and "bg" or "text2")
	end
	b:SetScript("OnEnter", function(self) if not self.pwOn then textColor(self.pwText, "text") end end)
	b:SetScript("OnLeave", function(self) if not self.pwOn then textColor(self.pwText, "text2") end end)
	return b
end

local function qualityColor(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c and c.r then return { c.r, c.g, c.b, 1 } end
	return T.Color("text")
end

local function levelsText(inst)
	if not inst.levels then return nil end
	if inst.levels[1] == inst.levels[2] then return ("%d"):format(inst.levels[1]) end
	return ("%d-%d"):format(inst.levels[1], inst.levels[2])
end

local function myLevel()
	local ok, lv = pcall(UnitLevel, "player")
	lv = ok and readable(lv) or nil
	return type(lv) == "number" and lv or nil
end

local function hereMap()
	if not GetInstanceInfo then return nil end
	local ok, _, _, _, _, _, _, _, map = pcall(GetInstanceInfo)
	return ok and readable(map) or nil
end

-- Two bosses of one instance with different sizes: name the size.
local function bossLabel(inst, eid, e)
	local players = L.Players(eid)
	if players and players > 0 and inst then
		for _, other in ipairs(inst.encounters) do
			if other ~= eid and L.Players(other) ~= players then return ("%s (%d)"):format(e.name, players) end
		end
	end
	return e.name
end

-- A boss's face: the icon of its best drop, gear before anything else
-- (a recipe or a quest item looks alike from boss to boss), then quality,
-- then item level.
local function bossIcon(e)
	local best, bk
	for _, entry in ipairs(e and e.loot or {}) do
		local it = L.Item(entry.id, true)
		local key = { L.Kind(it) ~= "other" and 1 or 0, it.quality or 0, it.itemLevel or 0 }
		local better = not best
		if best then
			for i = 1, 3 do
				if key[i] ~= bk[i] then better = key[i] > bk[i] break end
			end
		end
		if better then best, bk = it, key end
	end
	return best and best.icon or nil
end

---------------------------------------------------------------------------
-- What is shown
---------------------------------------------------------------------------

-- The kinds of item, as the buttons under the boss's name.
B.KINDS = L.SLOT_FILTERS
local GROUPS = { { "For you", "worth" }, { "Dungeons", "dungeon" }, { "Raids", "raid" }, { "Your wishlist", "wishlist" } }


-- The item cards for the current view, before the kind filter: { d, ... }
local function allItems()
	local out = {}
	if state.mode == "boss" and state.boss then
		local e = L.Encounter(state.boss)
		for _, entry in ipairs(e and e.loot or {}) do
			out[#out + 1] = { item = entry.id, encounter = state.boss, entry = entry, where = entry.from }
		end
	elseif state.mode == "wishlist" then
		for _, w in ipairs(L.Wishlist()) do out[#out + 1] = { item = w.item, encounter = w.encounter, where = L.Where(w.encounter, w.item) } end
	elseif state.mode == "search" then
		for _, s in ipairs(L.Search(state.text)) do out[#out + 1] = { item = s.item, encounter = s.encounter, where = L.Where(s.encounter, s.item) } end
	end
	return out
end

local function itemRows()
	local out, before = {}, allItems()
	local kind = ns.Get("loot.slot")
	for _, d in ipairs(before) do
		local it = L.Item(d.item)
		if L.Shows(it) and L.SlotMatches(it, kind) then out[#out + 1] = d end
	end
	return out, #before
end

local function instancesOf(group)
	local out = {}
	for _, inst in ipairs(L.Instances()) do
		if (group == "raid") == (inst.raid and true or false) then out[#out + 1] = inst end
	end
	return out
end

---------------------------------------------------------------------------
-- Pools: the page's widgets are made once and reused on every draw
---------------------------------------------------------------------------

local pools = {}
local function pool(kind, make)
	local p = pools[kind]
	if not p then p = { list = {}, used = 0, make = make } pools[kind] = p end
	p.used = p.used + 1
	local w = p.list[p.used]
	if not w then w = make() p.list[p.used] = w end
	w:Show()
	return w
end

local function releaseAll()
	for _, p in pairs(pools) do
		for i = 1, #p.list do p.list[i]:Hide() end
		p.used = 0
	end
end

-- A line of text in the page at y; returns the y below it.
local function line(y, x, width, text, role, color)
	local fs = pool("text:" .. (role or "body"), function() return T.Text(W.child, role or "body") end)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	fs:SetWidth(width)
	textColor(fs, color or (T.TYPE[role or "body"] or T.TYPE.body)[3])
	fs:SetText(text)
	return y + max(12, fs:GetStringHeight() or 14)
end

-- A card's frame: ground, ring, icon, name, dot, line and a corner note.
local function newCard()
	local b = CreateFrame("Button", nil, W.child)
	T.Round(b, "bg2", "border", T.RADIUS.card)
	b.ring = b.pwBorder
	b.icon = iconFrame(b, 34)
	b.icon:SetPoint("LEFT", 6, 0)
	b.name = T.Text(b, "body", "text")
	b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 10, -2)
	b.name:SetWordWrap(false)
	b.dot = b:CreateTexture(nil, "ARTWORK")
	b.dot:SetTexture(T.MEDIA .. "disc")
	b.dot:SetSize(8, 8)
	b.dot:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -5)
	b.sub = T.Text(b, "small", "text2")
	b.sub:SetPoint("LEFT", b.dot, "RIGHT", 5, 0)
	b.sub:SetWordWrap(false)
	b.corner = T.Text(b, "label", "accent")
	b.corner:SetPoint("TOPRIGHT", -8, -5)
	b.corner:SetJustifyH("RIGHT")
	b.corner:SetWordWrap(false)
	return b
end

local function cardLook(b, chosen)
	b.pwChosen = chosen
	paint(b.pwGround, chosen and CHOSEN or "bg2", chosen and 1 or 0)
	paintEdges(b.ring, chosen and "accent" or "border", chosen and 1 or 0)
end
local function cardHover(b, on)
	if b.pwChosen then return end
	paint(b.pwGround, "bg2", on and 1 or 0)
	paintEdges(b.ring, "border", on and 1 or 0)
end

-- An item's card.
local function itemCard(x, y, w, d)
	local b = pool("item", function()
		local b = newCard()
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.corner:SetPoint("TOPRIGHT", -30, -5)
		-- The wishlist mark: its own button, so hovering it never repaints it.
		b.star = CreateFrame("Button", nil, b)
		b.star:SetSize(22, 22)
		b.star:SetPoint("RIGHT", -6, 0)
		b.star.pwIcon = b.star:CreateTexture(nil, "ARTWORK")
		b.star.pwIcon:SetTexture(T.MEDIA .. "glyph-diamond")
		b.star.pwIcon:SetSize(14, 14)
		b.star.pwIcon:SetPoint("CENTER")
		b.star:SetScript("OnEnter", function(self)
			if GameTooltip then
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:SetText(self:GetParent().pwWished and "On your wishlist: click to take it off" or "Add to your wishlist", 1, 1, 1)
				GameTooltip:Show()
			end
		end)
		b.star:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		b:SetScript("OnEnter", function(self)
			cardHover(self, true)
			if GameTooltip and self.pwLink then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				pcall(GameTooltip.SetHyperlink, GameTooltip, self.pwLink)
				GameTooltip:Show()
			end
		end)
		b:SetScript("OnLeave", function(self)
			cardHover(self, false)
			if GameTooltip then GameTooltip:Hide() end
		end)
		b:SetScript("OnClick", function(self, button)
			if button == "RightButton" then
				L.Wish(self.pwItem, nil, self.pwEncounter)
				return
			end
			local modified = IsModifiedClick and readable(IsModifiedClick())
			if modified and HandleModifiedItemClick and self.pwLink then pcall(HandleModifiedItemClick, self.pwLink) end
		end)
		return b
	end)
	local it = L.Item(d.item)
	b.pwItem, b.pwEncounter, b.pwLink = d.item, d.encounter, it.link
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	b:SetSize(w, CARD_H)
	b.icon.tex:SetTexture(it.icon or QUESTION)

	local up, pct = L.Upgrade(it)
	local corner = ""
	if up then corner = pct and ("|cff7FD98FUPGRADE +%.1f%%|r"):format(pct) or "|cff7FD98FUPGRADE|r"
	elseif d.entry and d.entry.seen then corner = ("SEEN %d"):format(d.entry.seen) end
	b.corner:SetText(corner)
	local cw = corner ~= "" and ((b.corner:GetStringWidth() or 0) + 8) or 0

	b.name:SetWidth(max(40, w - 80 - cw))
	b.name:SetText(it.name)
	textColor(b.name, qualityColor(it.quality))
	local c = qualityColor(it.quality)
	b.dot:SetVertexColor(c[1], c[2], c[3], 1)

	local bits = {}
	if it.slot then bits[#bits + 1] = it.slot end
	if it.itemLevel and it.itemLevel > 0 then bits[#bits + 1] = ("item level %d"):format(it.itemLevel) end
	if it.level and it.level > 0 then bits[#bits + 1] = ("level %d"):format(it.level) end
	if d.where then bits[#bits + 1] = d.where end
	local usable = L.Usable(it)
	local fits = not usable and "class" or L.Fits(it)
	if fits == "class" then bits[#bits + 1] = "not for your class"
	elseif fits == false then bits[#bits + 1] = "not for your spec" end
	b.sub:SetWidth(max(40, w - 80))
	b.sub:SetText(table.concat(bits, "  ·  "))

	local wished = L.Wished(d.item)
	local sc = wished and T.Color("accent") or T.Color("muted")
	b.star.pwIcon:SetVertexColor(sc[1], sc[2], sc[3], wished and 1 or 0.6)
	b.star:SetScript("OnClick", function() L.Wish(d.item, nil, d.encounter) end)
	b.pwWished = wished

	cardLook(b, up and true or false)
	b:SetAlpha(not usable and 0.55 or fits == false and 0.75 or 1)
	return b
end

-- An instance's card in the contents.
local function instanceCard(x, y, w, inst, here, level)
	local b = pool("instance", function()
		local b = newCard()
		b:SetScript("OnEnter", function(self) cardHover(self, true) end)
		b:SetScript("OnLeave", function(self) cardHover(self, false) end)
		return b
	end)
	b.pwMap = inst.map
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	b:SetSize(w, CARD_H)
	local icon
	for _, eid in ipairs(inst.encounters) do
		icon = bossIcon(L.Encounter(eid))
		if icon then break end
	end
	b.icon.tex:SetTexture(icon or QUESTION)
	local isHere = here ~= nil and here == inst.map
	b.corner:SetText(isHere and "YOU ARE HERE" or "")
	b.name:SetWidth(max(40, w - 60 - (isHere and 84 or 0)))
	b.name:SetText(inst.name)
	textColor(b.name, "text")

	local bits = {}
	local lv = levelsText(inst)
	local mine = level and inst.levels and level >= inst.levels[1] and level <= inst.levels[2]
	if lv then bits[#bits + 1] = "level " .. lv end
	if inst.raid and inst.size and inst.size > 0 then bits[#bits + 1] = ("%d players"):format(inst.size) end
	bits[#bits + 1] = ("%d boss%s"):format(#inst.encounters, #inst.encounters == 1 and "" or "es")
	if mine then bits[#bits + 1] = "you" end
	b.sub:SetWidth(max(40, w - 60))
	b.sub:SetText(table.concat(bits, "  ·  "))
	local dc = mine and T.Color("accent") or T.Color("muted")
	b.dot:SetVertexColor(dc[1], dc[2], dc[3], 1)
	b:SetScript("OnClick", function() B.SelectInstance(inst.map) end)
	cardLook(b, isHere)
	b:SetAlpha(level and inst.levels and level < inst.levels[1] - 5 and 0.7 or 1)
	return b
end

-- A card in "For you": the instance, why it is worth a run, and the items
-- there for you as icons (hover: the item; click: its boss).
local WORTH_H, PICK, PICK_GAP = 92, 30, 5
local function pickIcon(parent, i)
	local b = parent.picks[i]
	if b then return b end
	b = CreateFrame("Button", nil, parent)
	b:SetSize(PICK, PICK)
	local rim = b:CreateTexture(nil, "BACKGROUND")
	rim:SetAllPoints()
	rim:SetColorTexture(0, 0, 0, 1)
	-- Its quality: a line under the icon.
	b.edge = b:CreateTexture(nil, "OVERLAY")
	b.edge:SetHeight(2)
	b.edge:SetPoint("BOTTOMLEFT", 1, 1)
	b.edge:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.mark = b:CreateTexture(nil, "OVERLAY")
	b.mark:SetTexture(T.MEDIA .. "glyph-diamond")
	b.mark:SetSize(10, 10)
	b.mark:SetPoint("TOPRIGHT", 3, 3)
	b:SetScript("OnEnter", function(self)
		cardHover(parent, true)
		if GameTooltip and self.pwLink then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetHyperlink, GameTooltip, self.pwLink)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function()
		cardHover(parent, false)
		if GameTooltip then GameTooltip:Hide() end
	end)
	parent.picks[i] = b
	return b
end

local function worthCard(x, y, w, row, first)
	local b = pool("worth", function()
		local b = newCard()
		b.picks = {}
		b.icon:ClearAllPoints()
		b.icon:SetPoint("TOPLEFT", 6, -6)
		b.more = T.Text(b, "small", "muted")
		b.more:SetWordWrap(false)
		b:SetScript("OnEnter", function(self) cardHover(self, true) end)
		b:SetScript("OnLeave", function(self) cardHover(self, false) end)
		return b
	end)
	local inst = row.inst
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	b:SetSize(w, WORTH_H)
	local icon
	for _, eid in ipairs(inst.encounters) do
		icon = bossIcon(L.Encounter(eid))
		if icon then break end
	end
	b.icon.tex:SetTexture(icon or QUESTION)
	b.corner:SetText(first and "BEST FOR YOU" or (inst.raid and "RAID" or ""))
	textColor(b.corner, first and "accent" or "muted")
	b.name:SetWidth(max(40, w - 70 - (b.corner:GetStringWidth() or 0)))
	b.name:SetText(inst.name)
	textColor(b.name, "text")
	local bits = {}
	local lv = levelsText(inst)
	if lv then bits[1] = "level " .. lv end
	if row.upgrades > 0 then bits[#bits + 1] = ("%d upgrade%s"):format(row.upgrades, row.upgrades == 1 and "" or "s") end
	if row.best then
		bits[#bits + 1] = row.best.empty and ("empty slot: %s"):format((row.best.slot or "gear"):lower())
			or (row.best.pct and ("best +%.0f%%"):format(row.best.pct)) or nil
	end
	if row.wishes > 0 then bits[#bits + 1] = ("%d on your wishlist"):format(row.wishes) end
	b.sub:SetWidth(max(40, w - 64))
	b.sub:SetText(table.concat(bits, "  ·  "))
	local dc = T.Color(row.upgrades > 0 and "success" or "accent")
	b.dot:SetVertexColor(dc[1], dc[2], dc[3], 1)
	-- The items, as many as fit.
	local quests = row.quests > 0 and ("%d quest%s"):format(row.quests, row.quests == 1 and "" or "s") or nil
	local room = max(1, floor((w - 16 - (quests and 92 or 34)) / (PICK + PICK_GAP)))
	local n = min(#row.items, room)
	for i = 1, n do
		local d = row.items[i]
		local p, it = pickIcon(b, i), L.Item(d.item)
		p:ClearAllPoints()
		p:SetPoint("BOTTOMLEFT", 8 + (i - 1) * (PICK + PICK_GAP), 9)
		p.icon:SetTexture(it.icon or QUESTION)
		local c = qualityColor(it.quality)
		p.edge:SetColorTexture(c[1], c[2], c[3], 1)
		local ac = T.Color("accent")
		p.mark:SetVertexColor(ac[1], ac[2], ac[3], 1)
		p.mark:SetShown(d.wished and true or false)
		p.pwLink = it.link
		p:SetScript("OnClick", function() B.SelectBoss(d.encounter) end)
		p:Show()
	end
	for i = n + 1, #b.picks do b.picks[i]:Hide() end
	b.more:ClearAllPoints()
	b.more:SetPoint("BOTTOMLEFT", 8 + n * (PICK + PICK_GAP) + 4, 18)
	local more = {}
	if #row.items > n then more[1] = ("+%d"):format(#row.items - n) end
	more[#more + 1] = quests
	b.more:SetText(table.concat(more, "  ·  "))
	b:SetScript("OnClick", function() B.SelectInstance(inst.map) end)
	cardLook(b, first and true or false)
	return b
end

---------------------------------------------------------------------------
-- Building the window
---------------------------------------------------------------------------

-- A boss tab: the icon of its best drop; the chosen one outlined.
local function tab(i)
	local b = W.tabs[i]
	if b then return b end
	b = CreateFrame("Button", nil, W.frame)
	b.icon = iconFrame(b, 34)
	b.icon:SetAllPoints()
	-- The boss's portrait (its Encounter Journal art, 128x64 with the bust
	-- left of centre): a square around the face, over the window's ground.
	b.face = b.icon:CreateTexture(nil, "ARTWORK", nil, 1)
	b.face:SetPoint("TOPLEFT", 1, -1)
	b.face:SetPoint("BOTTOMRIGHT", -1, 1)
	b.face:SetTexCoord(0.22, 0.72, 0, 1)
	b.ring = edges(b, "OVERLAY")
	b.under = b:CreateTexture(nil, "OVERLAY")
	b.under:SetHeight(2)
	b.under:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -6)
	b.under:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -6)
	T.Paint(b.under, "accent")
	b:SetScript("OnClick", function(self) B.SelectBoss(self.pwBoss) end)
	b:SetScript("OnEnter", function(self)
		self.pwHover = true
		B.PaintTabs()
		local e = L.Encounter(self.pwBoss)
		if GameTooltip and e then
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:SetText(e.name, 1, 1, 1)
			local n = #e.loot
			if e.others then GameTooltip:AddLine("Gear of its rare and named monsters that no boss drops", 0.6, 0.69, 0.75) end
			GameTooltip:AddLine(n > 0 and ("%d item%s"):format(n, n == 1 and "" or "s") or "No drops known yet", 0.6, 0.69, 0.75)
			if e.kills > 0 then GameTooltip:AddLine(("You have seen %d kill%s"):format(e.kills, e.kills == 1 and "" or "s"), 0.6, 0.69, 0.75) end
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.pwHover = false
		B.PaintTabs()
		if GameTooltip then GameTooltip:Hide() end
	end)
	W.tabs[i] = b
	return b
end

function B.PaintTabs()
	for _, b in ipairs(W.tabs or {}) do
		if b:IsShown() then
			local on = b.pwBoss == state.boss
			local lit = on or b.pwHover or b.pwHasLoot
			b.icon.tex:SetDesaturated(not lit)
			b.face:SetDesaturated(not lit)
			b.icon:SetAlpha(lit and 1 or 0.55)
			if on then paintEdges(b.ring, "accent") else paintEdges(b.ring, b.pwHover and "text2" or "border", b.pwHover and 1 or 0) end
			b.under:SetShown(on)
		end
	end
end

-- A chapter button: a kind of item (or a group in the contents) and its count.
local function chapter(i)
	local b = W.chapters[i]
	if b then return b end
	b = CreateFrame("Button", nil, W.frame)
	T.Round(b, "bg2", "border", T.RADIUS.card)
	b.ring = b.pwBorder
	b.name = T.Text(b, "meta", "text2")
	b.name:SetPoint("TOPLEFT", 8, -5)
	b.name:SetPoint("TOPRIGHT", -6, -5)
	b.name:SetWordWrap(false)
	b.range = T.Text(b, "small", "muted")
	b.range:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -2)
	b.range:SetPoint("TOPRIGHT", b.name, "BOTTOMRIGHT", 0, -2)
	b.range:SetWordWrap(false)
	b:SetScript("OnEnter", function(self) if not self.pwOn then paint(self.pwGround, "hover") end end)
	b:SetScript("OnLeave", function(self) if not self.pwOn then paint(self.pwGround, "bg2") end end)
	W.chapters[i] = b
	return b
end

local function build()
	if W.frame then return W.frame end
	local f = CreateFrame("Frame", ns.ID.global .. "Browser", nil)
	f:SetParent(UIParent)
	W.frame = f
	f:SetSize(saved())
	f:SetPoint("CENTER")
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	-- Pinned: it stays where it is.
	f:SetScript("OnDragStart", function(self) if T.Movable("loot.locked") then self:StartMoving() end end)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	T.Panel(f)
	if UISpecialFrames then table.insert(UISpecialFrames, ns.ID.global .. "Browser") end

	-- Header: the name, the search box, settings and close.
	W.label = T.Text(f, "label", "text2")
	W.label:SetPoint("LEFT", f, "TOPLEFT", PAD, -HEADER_H / 2)
	W.label:SetJustifyV("MIDDLE")
	W.label:SetText(ns.ID.name:upper())
	W.close = T.IconButton(f, "close", "Close", function() B.Hide() end)
	W.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -6)
	W.settings = T.IconButton(f, "settings", "Settings", function() ns.Fire("SHOW_CONFIG") end)
	W.settings:SetPoint("RIGHT", W.close, "LEFT", -2, 0)
	W.pin = T.PinButton(f, "loot.locked")
	f.pwPin = W.pin
	W.pin:SetPoint("RIGHT", W.settings, "LEFT", -2, 0)

	local box = CreateFrame("EditBox", ns.ID.global .. "Search", f)
	box:SetSize(220, 22)
	box:SetPoint("RIGHT", W.pin, "LEFT", -8, 0)
	box:SetAutoFocus(false)
	box:SetTextInsets(8, 8, 0, 0)
	T.Panel(box, "bg2", "border", nil, T.RADIUS.card)
	T.Font(box, "meta")
	T.Paint(box, "text")
	local hint = T.Text(box, "small", "muted")
	hint:SetPoint("LEFT", 8, 0)
	hint:SetJustifyV("MIDDLE")
	hint:SetText("Search every boss's loot")
	box:SetScript("OnTextChanged", function(self, user)
		local text = self:GetText() or ""
		hint:SetShown(text == "")
		if user ~= false then B.Search(text) end
	end)
	box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box.pwHint = hint
	W.search = box

	W.headerLine = divider(f)
	W.headerLine:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -HEADER_H)
	W.headerLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -HEADER_H)

	W.tabs, W.chapters = {}, {}
	W.tabLine = divider(f)

	-- The boss's (or the page's) name, a note on the right, a line under it.
	W.title = T.Text(f, "title", "text")
	W.title:SetWordWrap(false)
	W.info = T.Text(f, "meta", "text2")
	W.info:SetJustifyH("RIGHT")
	W.back = CreateFrame("Button", nil, f)
	W.back.pwText = T.Text(W.back, "meta", "accent")
	W.back.pwText:SetPoint("RIGHT")
	W.back.pwText:SetJustifyH("RIGHT")
	W.back:SetHeight(18)
	W.back:SetScript("OnEnter", function(self) textColor(self.pwText, "text") end)
	W.back:SetScript("OnLeave", function(self) textColor(self.pwText, "accent") end)
	W.sub = T.Text(f, "small", "muted")
	W.sub:SetWordWrap(false)

	-- The page: a scroll area with a thin thumb.
	local scroll = CreateFrame("ScrollFrame", nil, f)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(1, 1)
	scroll:SetScrollChild(child)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(max(0, min(W.range or 0, (self:GetVerticalScroll() or 0) - delta * 40)))
		B.PaintThumb()
	end)
	W.scroll, W.child = scroll, child
	W.thumb = f:CreateTexture(nil, "OVERLAY")
	W.thumb:SetWidth(2)
	T.Paint(W.thumb, "border")

	-- Footer: what to show, the page and the arrows.
	W.footLine = divider(f)
	W.footLine:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, FOOT_H)
	W.footLine:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, FOOT_H)
	W.showLabel = T.Text(f, "meta", "text2")
	W.showLabel:SetText("Show")
	W.showLabel:SetPoint("LEFT", f, "BOTTOMLEFT", PAD, FOOT_H / 2)
	W.showAll = segment(f, "Everything", function() ns.Set("loot.usable", false) end)
	W.showAll:SetPoint("LEFT", W.showLabel, "RIGHT", 8, 0)
	W.showMine = segment(f, "For my class", function() ns.Set("loot.usable", true) end)
	W.showMine:SetPoint("LEFT", W.showAll, "RIGHT", 3, 0)
	W.showSpec = segment(f, "For my spec", function() ns.Set("loot.usable", "spec") end)
	W.showSpec:SetPoint("LEFT", W.showMine, "RIGHT", 3, 0)
	W.next = T.Button(f, ">", "default", function() B.Turn(1) end)
	W.next:SetWidth(28)
	W.next:SetPoint("RIGHT", f, "BOTTOMRIGHT", -PAD - 6, FOOT_H / 2)
	W.prev = T.Button(f, "<", "default", function() B.Turn(-1) end)
	W.prev:SetWidth(28)
	W.prev:SetPoint("RIGHT", W.next, "LEFT", -6, 0)
	W.page = T.Text(f, "meta", "text2")
	W.page:SetJustifyH("RIGHT")
	W.page:SetPoint("RIGHT", W.prev, "LEFT", -10, 0)

	-- The grip: any size; the cards fill as many columns as fit.
	f.pwGrip = T.Grip(f, { minW = MIN_W, minH = MIN_H, maxW = MAX_W, maxH = MAX_H, lockPath = "loot.locked",
		onSize = function() draw() end,
		onDone = function(w, h) ns.Set("loot.width", w) ns.Set("loot.height", h) end,
		onReset = function()
			ns.Set("loot.width", W_) ns.Set("loot.height", H_)
			f:SetSize(W_, H_)
			draw()
		end })

	f:SetScript("OnHide", function(self) A.Set(self, "alpha", 0) end)
	f:Hide()
	return f
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

function B.PaintThumb()
	local range, viewH = W.range or 0, W.viewH or 0
	if range <= 0 or viewH <= 0 then W.thumb:Hide() return end
	local h = max(20, viewH * viewH / (viewH + range))
	local at = (W.scroll:GetVerticalScroll() or 0) / range
	W.thumb:ClearAllPoints()
	W.thumb:SetHeight(h)
	W.thumb:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -5, -(W.pageTop + (viewH - h) * at))
	W.thumb:Show()
end

-- The boss tabs; returns the y below them (y when there are none).
-- The bosses the tabs show: the chosen wing's, else the instance's.
local function bossesOf(inst)
	if not inst then return {} end
	local w = state.wing and inst.wings and inst.wings[state.wing]
	return w and w.encounters or L.Pages(inst)
end

-- The wing of a boss, by its index in inst.wings.
local function wingOf(inst, eid)
	for i, w in ipairs(inst and inst.wings or {}) do
		for _, id in ipairs(w.encounters) do if id == eid then return i end end
	end
	return nil
end

-- A row of wing buttons (All, then each wing) for an instance with wings.
local function drawWings(y, inst)
	W.wings = W.wings or {}
	for _, b in ipairs(W.wings) do b:Hide() end
	if not (inst and inst.wings) then return y end
	local list = { { "All", nil } }
	for i, w in ipairs(inst.wings) do list[#list + 1] = { w.name, i } end
	local x = PAD
	for i, c in ipairs(list) do
		local b = W.wings[i]
		if not b then
			b = segment(W.frame, "", nil)
			W.wings[i] = b
		end
		b.pwText:SetText(c[1])
		b:SetWidth((b.pwText:GetStringWidth() or 40) + 18)
		b.pwWing = c[2]
		b:SetScript("OnClick", function() B.Wing(c[2]) end)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", W.frame, "TOPLEFT", x, -y)
		b:SetOn(state.wing == c[2])
		b:Show()
		x = x + b:GetWidth() + 4
	end
	return y + 24 + 10
end

local function drawTabs(y, bosses)
	for _, b in ipairs(W.tabs) do b:Hide() end
	W.tabLine:Hide()
	if #bosses == 0 then return y end
	local n = #bosses
	local s = max(18, min(34, floor((width() - 2 * PAD - (n - 1) * TAB_GAP) / n)))
	local x = PAD
	for i, eid in ipairs(bosses) do
		local b = tab(i)
		local e = L.Encounter(eid)
		b.pwBoss, b.pwHasLoot = eid, e and #e.loot > 0
		b:ClearAllPoints()
		b:SetSize(s, s)
		b:SetPoint("TOPLEFT", W.frame, "TOPLEFT", x, -y)
		-- The portrait when the game has its file (SetTexture says so),
		-- else the icon of the boss's best drop.
		local portrait = L.Portrait(eid)
		local face = portrait and b.face:SetTexture(portrait) ~= false
		if not face then b.face:SetTexture(nil) end
		b.face:SetShown(face and true or false)
		b.icon.tex:SetShown(not face)
		b.icon.tex:SetTexture(bossIcon(e) or QUESTION)
		b.pwFace = face and portrait or nil
		b:Show()
		x = x + s + TAB_GAP
	end
	B.PaintTabs()
	y = y + s + 8
	W.tabLine:ClearAllPoints()
	W.tabLine:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, -y)
	W.tabLine:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", 0, -y)
	W.tabLine:Show()
	return y + 14
end

-- The title row and the line under it; returns the y below.
local function drawTitle(y, title, info, back, onBack, sub)
	W.title:ClearAllPoints()
	W.title:SetPoint("TOPLEFT", W.frame, "TOPLEFT", PAD, -y)
	W.title:SetText(title)
	W.back.pwText:SetText(back or "")
	W.back:SetShown(back ~= nil)
	W.back:SetWidth((W.back.pwText:GetStringWidth() or 60) + 4)
	W.back:ClearAllPoints()
	W.back:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -PAD, -(y + 1))
	W.back:SetScript("OnClick", onBack)
	W.info:SetText(info or "")
	W.info:ClearAllPoints()
	if back then W.info:SetPoint("TOPRIGHT", W.back, "TOPLEFT", -12, -1)
	else W.info:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -PAD, -(y + 3)) end
	local used = (back and (W.back:GetWidth() + 12) or 0) + (W.info:GetStringWidth() or 0) + 16
	W.title:SetWidth(max(80, width() - 2 * PAD - used))
	y = y + 22
	W.sub:ClearAllPoints()
	W.sub:SetPoint("TOPLEFT", W.frame, "TOPLEFT", PAD, -y)
	W.sub:SetWidth(width() - 2 * PAD)
	W.sub:SetText(sub or "")
	return y + 18
end

-- The chapter buttons: { { name, line, value, empty } }, the chosen value.
local function drawChapters(y, list, chosen, onPick)
	for _, b in ipairs(W.chapters) do b:Hide() end
	if #list == 0 then return y end
	local bw = width() - 2 * PAD
	local cw = (bw - (#list - 1) * 4) / #list
	for i, c in ipairs(list) do
		local b = chapter(i)
		local on = c[3] == chosen
		b.pwOn = on
		b:ClearAllPoints()
		b:SetSize(cw, CHAPTER_H)
		b:SetPoint("TOPLEFT", W.frame, "TOPLEFT", PAD + (i - 1) * (cw + 4), -y)
		b.name:SetText(c[1])
		b.range:SetText(c[2])
		textColor(b.name, on and "text" or "text2")
		textColor(b.range, on and "accent" or "muted")
		paint(b.pwGround, on and CHOSEN or "bg2")
		paintEdges(b.ring, "accent", on and 1 or 0)
		b:SetAlpha(c[4] and not on and 0.5 or 1)
		b:SetScript("OnClick", function() onPick(c[3]) end)
		b:Show()
	end
	return y + CHAPTER_H + 10
end

local function placeScroll(top)
	local f = W.frame
	W.scroll:ClearAllPoints()
	W.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -top)
	W.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD + 6, FOOT_H + 6)
	W.viewH = max(0, height() - top - FOOT_H - 6)
	W.pageW = width() - 2 * PAD - 6
	W.pageTop = top
end

local function columns()
	local pw = W.pageW
	local cols = max(1, floor((pw + CARD_GAP) / (CARD_MIN_W + CARD_GAP)))
	return cols, (pw - (cols - 1) * CARD_GAP) / cols
end

-- The item cards; returns the page's height.
local function drawItems(rows, empty, note)
	local pw = W.pageW
	local cols, cw = columns()
	local y = 0
	for n, d in ipairs(rows) do
		local col, row = (n - 1) % cols, floor((n - 1) / cols)
		itemCard(col * (cw + CARD_GAP), row * (CARD_H + CARD_GAP), cw, d)
		y = (row + 1) * (CARD_H + CARD_GAP)
	end
	if #rows == 0 then y = line(y, 0, pw, empty, "meta", "text2") + 6 end
	y = y + 8
	if note then y = line(y, 0, pw, note, "small", "muted") end
	return y
end

local RARES = "Gear that only one or two monsters have, none of them a boss. A rare one is not always there."
local SOURCE = "Drops: QuestieDB's Forever data, drops players sent in, and what you see drop as you play. No drop chances: neither QuestieDB nor the game has them for Forever."

-- The kind buttons for these items, with their counts.
local function kindChapters(items)
	local list = {}
	for _, k in ipairs(B.KINDS) do
		local n, seen = 0, 0
		for _, d in ipairs(items) do
			local it = L.Item(d.item, true)
			if L.Shows(it) and L.SlotMatches(it, k[2]) then
				n = n + 1
				if d.entry and d.entry.seen then seen = seen + 1 end
			end
		end
		local text = ("%d item%s"):format(n, n == 1 and "" or "s")
		if seen > 0 then text = text .. ("  ·  %d seen"):format(seen) end
		list[#list + 1] = { k[1], text, k[2], n == 0 }
	end
	return list
end

local function groupChapters()
	local list = {}
	for _, g in ipairs(GROUPS) do
		if g[2] == "worth" then
			list[#list + 1] = { g[1], "worth a run", "worth", false }
		else
		local n = g[2] == "wishlist" and #L.Wishlist() or #instancesOf(g[2])
		local what = g[2] == "wishlist" and "item" or (g[2] == "raid" and "raid" or "dungeon")
		list[#list + 1] = { g[1], ("%d %s%s"):format(n, what, n == 1 and "" or "s"), g[2], n == 0 }
		end
	end
	return list
end

local function pickKind(v) ns.Set("loot.slot", v) end
local function pickGroup(v) if v == "wishlist" then B.Wishlist() elseif v == "worth" then B.Worth() else B.Contents(v) end end
-- The page of the contents on show: its place in GROUPS.
local function groupIndex()
	local v = (state.mode == "wishlist" or state.mode == "worth") and state.mode or (state.group == "raid" and "raid" or "dungeon")
	for i, g in ipairs(GROUPS) do if g[2] == v then return i end end
	return 1
end

local function drawFooter(label, canBack, canOn, filters)
	local show = ns.Get("loot.usable")
	W.showAll:SetOn(not show)
	W.showMine:SetOn(show and show ~= "spec" or false)
	W.showSpec:SetOn(show == "spec")
	local _, spec = L.Spec()
	W.showSpec.pwText:SetText(spec and ("For " .. spec) or "For my spec")
	T.FitText(W.showSpec, W.showSpec.pwText, 18)
	W.showSpec:SetShown(filters)
	W.showLabel:SetShown(filters)
	W.showAll:SetShown(filters)
	W.showMine:SetShown(filters)
	W.page:SetText(label or "")
	W.prev:SetShown(label ~= nil)
	W.next:SetShown(label ~= nil)
	W.prev:SetEnabled(canBack)
	W.prev:SetAlpha(canBack and 1 or 0.35)
	W.next:SetEnabled(canOn)
	W.next:SetAlpha(canOn and 1 or 0.35)
end

-- "For you": what is worth running at your level.
function B.DrawWorth(y)
	local level = myLevel() or 1
	local rows, waiting = L.Worth(level)
	local good, rest = {}, {}
	for _, r in ipairs(rows) do
		if r.value > 0 then good[#good + 1] = r else rest[#rest + 1] = r.inst.name end
	end
	local sub = L.HasGear() and "Ranked by what a full run gives you on average: upgrades for your spec, and your wishlist."
		or "Ranked by your wishlist. With Pathwise Gear installed, upgrades for your spec count too."
	y = drawTitle(y, "Worth running", ("level %d"):format(level), state.map and "Back to the bosses" or nil,
		function() B.SelectInstance(state.map) end, sub)
	y = drawChapters(y, groupChapters(), "worth", pickGroup)
	placeScroll(y)
	local pw = W.pageW
	local cols = max(1, min(2, floor((pw + CARD_GAP) / (300 + CARD_GAP))))
	local cw = (pw - (cols - 1) * CARD_GAP) / cols
	local h = 0
	for n, r in ipairs(good) do
		local col, row = (n - 1) % cols, floor((n - 1) / cols)
		worthCard(col * (cw + CARD_GAP), row * (WORTH_H + CARD_GAP), cw, r, n == 1)
		h = (row + 1) * (WORTH_H + CARD_GAP)
	end
	if #good == 0 then
		h = line(h, 0, pw, #rows == 0 and "No dungeon is made for your level yet: the first ones start around 13."
			or (waiting > 0 and "Reading the items from the game..." or "Nothing at your level beats what you wear. Put items on your wishlist to see where they drop."), "body", "text2") + 6
	end
	h = h + 8
	if waiting > 0 and #good > 0 then h = line(h, 0, pw, ("The game is still sending %d items: the order can change."):format(waiting), "small", "muted") + 2 end
	if #rest > 0 then h = line(h, 0, pw, "Nothing for you in: " .. table.concat(rest, ", ") .. ".", "small", "muted") + 2 end
	h = line(h, 0, pw, "Counted as if each boss dropped one of its items, each as likely as the next: nobody has drop chances for Forever.", "small", "muted")
	local gi = groupIndex()
	drawFooter(("Page %d / %d"):format(gi, #GROUPS), gi > 1, gi < #GROUPS, false)
	return y, h
end

local function indexOf(list, v)
	for i, x in ipairs(list) do if x == v then return i end end
	return nil
end

function draw()
	if not (W.frame and W.frame:IsShown()) then return end
	releaseAll()
	local y = HEADER_H + 12
	local h
	shown = {}

	if state.mode == "boss" then
		local inst = L.Instance(state.map)
		local bosses = bossesOf(inst)
		y = drawWings(y, inst)
		y = drawTabs(y, bosses)
		local e = state.boss and L.Encounter(state.boss)
		local bits = {}
		if inst then bits[#bits + 1] = inst.name .. (levelsText(inst) and ("  ·  level " .. levelsText(inst)) or "") end
		local wi = wingOf(inst, state.boss)
		if wi then bits[#bits + 1] = inst.wings[wi].name end
		if e and e.chest then bits[#bits + 1] = "loot in: " .. e.chest end
		if e and e.kills > 0 then bits[#bits + 1] = ("you have seen %d kill%s"):format(e.kills, e.kills == 1 and "" or "s") end
		local items = allItems()
		local rows, before = itemRows()
		if before > #rows then bits[#bits + 1] = ("%d hidden by the filters"):format(before - #rows) end
		y = drawTitle(y, e and bossLabel(inst, state.boss, e) or "", ("%d item%s"):format(#items, #items == 1 and "" or "s"),
			"All instances", function() B.Contents(inst and inst.raid and "raid" or "dungeon") end, table.concat(bits, "  ·  "))
		y = drawChapters(y, kindChapters(items), ns.Get("loot.slot"), pickKind)
		placeScroll(y)
		shown = rows
		local empty = #items == 0 and "No drops known for this boss yet: they fill in as you see them drop." or "Nothing of this kind. Pick All, or Show: Everything."
		h = drawItems(rows, empty, e and e.others and (RARES .. " " .. SOURCE) or SOURCE)
		local i = indexOf(bosses, state.boss) or 1
		drawFooter(("%s %d / %d"):format(e and e.others and "Page" or "Boss", i, #bosses), i > 1, i < #bosses, true)
	elseif state.mode == "contents" or state.mode == "wishlist" then
		y = drawWings(y, nil)
		y = drawTabs(y, {})
		if state.mode == "contents" then
			local list = instancesOf(state.group)
			local raid = state.group == "raid"
			y = drawTitle(y, raid and "Raids" or "Dungeons", ("%d"):format(#list), state.map and "Back to the bosses" or nil,
				function() B.SelectInstance(state.map) end, raid and "Forever's raids. Pick one for its bosses and their loot." or "Forever's dungeons, by level. Pick one for its bosses and their loot.")
			y = drawChapters(y, groupChapters(), state.group, pickGroup)
			placeScroll(y)
			local cols, cw = columns()
			local here, level = hereMap(), myLevel()
			h = 0
			for n, inst in ipairs(list) do
				local col, row = (n - 1) % cols, floor((n - 1) / cols)
				instanceCard(col * (cw + CARD_GAP), row * (CARD_H + CARD_GAP), cw, inst, here, level)
				h = (row + 1) * (CARD_H + CARD_GAP)
			end
			h = line(h + 8, 0, W.pageW, "Instances, bosses and levels: Forever's own client data.", "small", "muted")
			local gi = groupIndex()
			drawFooter(("Page %d / %d"):format(gi, #GROUPS), gi > 1, gi < #GROUPS, false)
		else
			local rows, before = itemRows()
			local sub = "This character's own list. Right-click any item, or click its diamond, to add or take it off."
			if before > #rows then sub = sub .. ("  ·  %d hidden by the filters"):format(before - #rows) end
			y = drawTitle(y, "Your wishlist", ("%d"):format(before), state.map and "Back to the bosses" or nil,
				function() B.SelectInstance(state.map) end, sub)
			y = drawChapters(y, groupChapters(), "wishlist", pickGroup)
			placeScroll(y)
			shown = rows
			h = drawItems(rows, before == 0 and "Nothing on your wishlist yet." or "Nothing here for these filters.", nil)
			drawFooter(("Page %d / %d"):format(#GROUPS, #GROUPS), true, false, true)
		end
	elseif state.mode == "worth" then
		y = drawWings(y, nil)
		y = drawTabs(y, {})
		y, h = B.DrawWorth(y)
	else -- search
		y = drawWings(y, nil)
		y = drawTabs(y, {})
		local rows, before = itemRows()
		local sub = #rows > 0 and ("%d found"):format(#rows) or "Nothing found. Items the game has not loaded yet are searched by the data's names."
		if before > #rows then sub = sub .. ("  ·  %d hidden by the filters"):format(before - #rows) end
		y = drawTitle(y, ("Search: %s"):format(state.text or ""), nil, state.map and "Back to the bosses" or nil, function()
			W.search:SetText("")
			W.search:ClearFocus()
			B.SelectInstance(state.map)
		end, sub)
		y = drawChapters(y, {}, nil, pickKind)
		placeScroll(y)
		shown = rows
		h = drawItems(rows, "", nil)
		drawFooter(nil, false, false, true)
	end

	W.child:SetSize(W.pageW, max(1, h))
	W.range = max(0, h - W.viewH)
	W.scroll:SetVerticalScroll(min(W.scroll:GetVerticalScroll() or 0, W.range))
	W.scroll:EnableMouseWheel(W.range > 0)
	B.PaintThumb()
end
B.Render = function() draw() end

---------------------------------------------------------------------------
-- Choosing
---------------------------------------------------------------------------

-- The instance you are standing in, else the first one.
local function startingMap()
	local map = hereMap()
	if map and L.Instance(map) then return map end
	local first = L.Instances()[1]
	return first and first.map
end

local function top() if W.scroll then W.scroll:SetVerticalScroll(0) end end

-- Opens an instance on its first boss with loot (no drawing).
local function choose(map)
	local inst = L.Instance(map)
	if not inst then return false end
	state.mode, state.map, state.text, state.wing = "boss", map, nil, nil
	state.boss = nil
	-- The first boss with loot, else the first.
	for _, eid in ipairs(inst.encounters) do
		local e = L.Encounter(eid)
		if e and #e.loot > 0 then state.boss = eid break end
	end
	state.boss = state.boss or inst.encounters[1]
	return true
end

function B.SelectInstance(map)
	if not choose(map) then return false end
	if W.search and (W.search:GetText() or "") ~= "" then W.search:SetText("") end
	top()
	draw()
	return true
end

function B.SelectBoss(eid)
	local e = L.Encounter(eid)
	if not e then return false end
	local map = e.map or state.map
	if map ~= state.map then state.wing = nil end
	state.mode, state.boss, state.map, state.text = "boss", eid, map, nil
	-- A boss outside the chosen wing: its own wing.
	local inst = L.Instance(map)
	if state.wing and not indexOf(bossesOf(inst), eid) then state.wing = wingOf(inst, eid) end
	top()
	draw()
	return true
end

function B.Wing(i)
	local inst = L.Instance(state.map)
	if i ~= nil and not (inst and inst.wings and inst.wings[i]) then return false end
	state.mode, state.wing, state.text = "boss", i, nil
	local list = bossesOf(inst)
	if not indexOf(list, state.boss) then
		state.boss = nil
		for _, eid in ipairs(list) do
			local e = L.Encounter(eid)
			if e and #e.loot > 0 then state.boss = eid break end
		end
		state.boss = state.boss or list[1]
	end
	top()
	draw()
	return true
end

function B.Contents(group)
	state.mode, state.group, state.text = "contents", group == "raid" and "raid" or "dungeon", nil
	top()
	draw()
end

function B.Wishlist()
	state.mode, state.text = "wishlist", nil
	top()
	draw()
end

function B.Worth()
	state.mode, state.text = "worth", nil
	L.ForgetGains() -- your spec or weights may have changed in Pathwise Gear
	top()
	draw()
end

function B.Search(text)
	text = tostring(text or "")
	if text:gsub("%s", "") == "" then
		if state.mode == "search" then B.SelectInstance(state.map or startingMap()) end
		return
	end
	state.mode, state.text = "search", text
	top()
	draw()
end

-- The arrows: the boss before or after, or the contents' page.
function B.Turn(delta)
	if state.mode == "boss" then
		local list = bossesOf(L.Instance(state.map))
		local i = (indexOf(list, state.boss) or 1) + delta
		if list[i] then B.SelectBoss(list[i]) end
	elseif state.mode ~= "search" then
		local i = groupIndex() + delta
		if GROUPS[i] then pickGroup(GROUPS[i][2]) end
	end
end

function B.State() return state end
function B.Rows() return shown end
function B.Frame() return W.frame end

function B.Show()
	local f = build()
	if not state.map then choose(startingMap()) end
	if not f:IsShown() then
		A.Set(f, "alpha", 0)
		f:SetAlpha(0)
		f:Show()
		A.Fade(f, 1, A.NORMAL)
	end
	draw()
end
function B.Hide()
	local f = W.frame
	if not (f and f:IsShown()) then return end
	A.Fade(f, 0, A.FAST, function() if A.Get(f, "alpha") == 0 then f:Hide() end end)
end
function B.Toggle() if W.frame and W.frame:IsShown() then B.Hide() else B.Show() end end
function B.IsShown() return W.frame ~= nil and W.frame:IsShown() end

local function refresh() if W.frame and W.frame:IsShown() then draw() end end
ns.On("LOOT_SEEN", refresh)
ns.On("ITEMS_CHANGED", refresh)
ns.On("WORTH_CHANGED", function() if state.mode ~= "worth" then refresh() end end) -- your talents or gear changed
ns.On("WISHLIST_CHANGED", refresh)
ns.On("WORTH_CHANGED", function() if state.mode == "worth" then refresh() end end)
ns.On("FONTS_READY", refresh)
ns.On("SETTING_CHANGED", function(path)
	-- Back to the defaults, or another profile: its size too.
	if W.frame and (path == "*" or path == "loot.*" or path == "profile.shared") then W.frame:SetSize(saved()) end
	if type(path) == "string" and (path:find("^loot%.") or path == "*") then refresh() end
end)
