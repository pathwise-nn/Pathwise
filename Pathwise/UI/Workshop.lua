-- The recipe book's other page sets: "Your plan" (the cheapest way from your
-- skill to a goal, with one shopping list) and "All recipes" (every recipe
-- of the profession, and which of your characters knows it). A click on a
-- recipe opens its own page. The facts and the plan are
-- Professions/Workshop.lua; the window is UI/RecipeBook.lua.
--
--   Book.Views.plan, Book.Views.all   { draw, turn, chapter, hide }
--   Book.ShowRecipe(id)               a recipe's own page
--   Book.PlanNow()                    the plan on show (WS.Plan's table)

local ADDON, ns = ...
local T, C = ns.Theme, ns.Compat
local Book = ns.RecipeBookWindow
local W, state, K = Book.frames, Book.state, Book.kit
local paint, textColor, pool, line, DIFF = K.paint, K.textColor, K.pool, K.line, K.DIFF
local PAD, CARD_H, CARD_GAP = K.PAD, K.CARD_H, K.CARD_GAP
local floor, max, min = math.floor, math.max, math.min

local TILE_H, ROW_H = 48, 38
local RUN_H, RUN_TALL = CARD_H, CARD_H + 16
local WORD = { orange = "orange", yellow = "yellow", green = "green", grey = "grey", red = "can't learn yet" }

local function money(copper) return ns.RecipeBook.MoneyText(floor(copper + 0.5)) end
-- A plan's sums are estimates: past a gold no copper, past ten no silver.
local function about(copper)
	copper = floor(copper + 0.5)
	if copper >= 100000 then copper = floor(copper / 10000 + 0.5) * 10000
	elseif copper >= 100 then copper = floor(copper / 100 + 0.5) * 100 end
	return money(copper)
end

-- Your other characters in a list of names.
local function notMe(names)
	local out, mine = {}, (ns.Workshop.Me() or ""):gsub("%-.*$", "")
	for _, name in ipairs(names) do if name ~= mine then out[#out + 1] = name end end
	return out
end

local function recipeIcon(r) return C.ItemIcon(r.made) or C.SpellIcon(r.id) or K.QUESTION end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

-- The game's own tooltip for an item, or for a recipe that makes none.
local function tip(owner, item, spell)
	if not GameTooltip then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if item and GameTooltip.SetItemByID then GameTooltip:SetItemByID(item)
	elseif spell and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(spell)
	else return end
	GameTooltip:Show()
end
local function untip() if GameTooltip then GameTooltip:Hide() end end

local function segment(parent)
	local b = CreateFrame("Button", nil, parent)
	T.Panel(b, "bg2", false)
	b.pwText = T.Text(b, "button", "text2")
	b.pwText:SetPoint("CENTER")
	b:SetHeight(24)
	return b
end

-- The footer's choice: { { text, on, click }, ... } from the left.
local function footer(list)
	W.picks = W.picks or {}
	local prev
	for i, o in ipairs(list) do
		local b = W.picks[i]
		if not b then b = segment(W.frame) W.picks[i] = b end
		b.pwText:SetText(o[1])
		b:SetWidth((b.pwText:GetStringWidth() or 50) + 18)
		b:ClearAllPoints()
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 3, 0) else b:SetPoint("LEFT", W.frame, "BOTTOMLEFT", PAD, K.FOOT_H / 2) end
		paint(b.pwGround, o[2] and "accent" or "bg2")
		textColor(b.pwText, o[2] and "bg" or "text2")
		b:SetScript("OnClick", o[3])
		b:Show()
		prev = b
	end
	for i = #list + 1, #W.picks do W.picks[i]:Hide() end
end
local function hideFooter() for _, b in ipairs(W.picks or {}) do b:Hide() end end

local function tile(x, y, w, label, value, color)
	local f = pool("tile", function()
		local f = CreateFrame("Frame", nil, W.child)
		T.Panel(f, "bg2", false)
		f.label = T.Text(f, "label", "text2")
		f.label:SetPoint("TOPLEFT", 10, -7)
		f.label:SetWordWrap(false)
		f.value = T.Text(f, "body", "text")
		f.value:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -4)
		f.value:SetWordWrap(false)
		return f
	end)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	f:SetSize(w, TILE_H)
	f.label:SetWidth(w - 14)
	f.value:SetWidth(w - 14)
	f.label:SetText(ns.U(ns.L(label)))
	f.value:SetText(value)
	textColor(f.value, color or "text")
end

-- A recipe's card: icon, name, a dot in its colour, a line, a corner note
-- and, on the plan's taller ones, a second line.
local function recipeCard(x, y, w, h, r, o)
	local b = pool("recipe", function()
		local b = CreateFrame("Button", nil, W.child)
		T.Panel(b, "bg2", false)
		b.ring = K.edges(b)
		b.icon = K.iconFrame(b, 34)
		b.icon:SetPoint("TOPLEFT", 6, -6)
		b.name = T.Text(b, "body", "text")
		b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 10, -2)
		b.name:SetWordWrap(false)
		b.dot = b:CreateTexture(nil, "ARTWORK")
		b.dot:SetTexture(T.MEDIA .. "pin-disc")
		b.dot:SetSize(8, 8)
		b.dot:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -5)
		b.sub = T.Text(b, "small", "text2")
		b.sub:SetPoint("LEFT", b.dot, "RIGHT", 5, 0)
		b.sub:SetWordWrap(false)
		b.more = T.Text(b, "small", "muted")
		b.more:SetPoint("TOPLEFT", b.sub, "BOTTOMLEFT", 0, -3)
		b.more:SetWordWrap(false)
		b.corner = T.Text(b, "label", "accent")
		b.corner:SetPoint("TOPRIGHT", -8, -8)
		b.corner:SetJustifyH("RIGHT")
		b.corner:SetWordWrap(false)
		b:SetScript("OnEnter", function(self)
			if not self.now then paint(self.pwGround, "bg2", 1) K.paintEdges(self.ring, "border") end
			tip(self, self.item, self.spell)
		end)
		b:SetScript("OnLeave", function(self)
			if not self.now then paint(self.pwGround, "bg2", 0) K.paintEdges(self.ring, "border", 0) end
			untip()
		end)
		return b
	end)
	b.item, b.spell, b.now = r.made, r.id, o.now or false
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	b:SetSize(w, h)
	b.icon.tex:SetTexture(recipeIcon(r))
	b.corner:SetText(o.corner or "")
	textColor(b.corner, o.cornerColor or "accent")
	local cw = o.corner and (b.corner:GetStringWidth() or 0) + 10 or 0
	b.name:SetWidth(max(60, w - 60 - cw))
	b.name:SetText(o.name or r.name)
	b.sub:SetWidth(max(60, w - 74))
	b.sub:SetText(o.sub or "")
	b.more:SetWidth(max(60, w - 74))
	b.more:SetText(o.more or "")
	b.more:SetShown(o.more ~= nil)
	local col = o.color and DIFF[o.color]
	if col then b.dot:SetVertexColor(col[1], col[2], col[3], 1) b.dot:Show() else b.dot:SetVertexColor(0, 0, 0, 0) end
	paint(b.pwGround, o.now and "selected" or "bg2", o.now and 1 or 0)
	K.paintEdges(b.ring, o.now and "accent" or "border", o.now and 1 or 0)
	b:SetAlpha(o.dim and 0.6 or 1)
	b:SetScript("OnClick", function() Book.ShowRecipe(r.id) end)
	return b
end

-- One thing to get: icon, name, what you have, how many are missing and
-- where they come from.
local function shopRow(x, y, w, row)
	local b = pool("shop", function()
		local b = CreateFrame("Button", nil, W.child)
		T.Panel(b, "bg2", false)
		b.icon = K.iconFrame(b, 24)
		b.icon:SetPoint("LEFT", 5, 0)
		b.name = T.Text(b, "meta", "text")
		b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 8, 1)
		b.name:SetWordWrap(false)
		b.sub = T.Text(b, "small", "muted")
		b.sub:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -2)
		b.sub:SetWordWrap(false)
		b.count = T.Text(b, "body", "accent")
		b.count:SetPoint("RIGHT", -10, 0)
		b.count:SetJustifyH("RIGHT")
		b:SetScript("OnEnter", function(self) paint(self.pwGround, "hover") tip(self, self.item) end)
		b:SetScript("OnLeave", function(self) paint(self.pwGround, "bg2") untip() end)
		return b
	end)
	b.item = row.item
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", W.child, "TOPLEFT", x, -y)
	b:SetSize(w, ROW_H)
	b.icon.tex:SetTexture(C.ItemIcon(row.item) or K.QUESTION)
	local done = row.missing <= 0
	b.count:SetText(done and ns.L("ready") or ("%d"):format(row.missing))
	textColor(b.count, done and "success" or "accent")
	local tw = w - 48 - (b.count:GetStringWidth() or 20) - 10
	b.name:SetWidth(tw)
	b.name:SetText(row.name)
	local bits = {}
	if row.have > 0 then bits[#bits + 1] = (ns.L("have %d of %d")):format(row.have, row.need) end
	if not done then
		if row.from == "vendor" then bits[#bits + 1] = (ns.L("vendor, %s")):format(money(row.cost))
		elseif row.from == "auction" then bits[#bits + 1] = (ns.L("auction, about %s")):format(about(row.cost))
		else bits[#bits + 1] = ns.L("gather or auction") end
	end
	b.sub:SetWidth(tw)
	b.sub:SetText(table.concat(bits, "  ·  "))
	b:SetAlpha(done and 0.6 or 1)
	b:SetScript("OnClick", function()
		if row.from ~= "vendor" then return end
		local v = ns.Workshop.Vendor(row.item)
		if v then Book.ArrowTo(v.npc) else ns.Print((ns.L("no vendor for %s in the data.")):format(row.name)) end
	end)
end

local function heading(y, text, right)
	local top = y
	y = line(y, 0, W.pageW, ns.U(ns.L(text)), "label", "text2")
	if right then
		local fs = pool("right", function()
			local fs = T.Text(W.child, "small", "muted")
			fs:SetJustifyH("RIGHT")
			fs:SetWordWrap(false)
			return fs
		end)
		fs:ClearAllPoints()
		fs:SetPoint("TOPRIGHT", W.child, "TOPLEFT", W.pageW, -top)
		fs:SetText(right)
	end
	return y + 6
end

local function columns(least)
	local n = max(1, floor((W.pageW + CARD_GAP) / (least + CARD_GAP)))
	return n, (W.pageW - (n - 1) * CARD_GAP) / n
end

---------------------------------------------------------------------------
-- Your plan
---------------------------------------------------------------------------

local cache = {}
local function stale() cache.plan = nil end

function Book.PlanNow() return cache.plan end

-- The goal: the rank's top the player picked, else the present rank's.
local function goalChapter(chapters, rank)
	local i = state.goal
	if not i then i = Book.ChapterAt(chapters, rank) end
	i = max(1, min(#chapters, i))
	return i
end

local function plan(prof, rank, to)
	local learn = ns.Get("workshop.learn")
	local key = ("%s:%d:%d:%s"):format(prof.key, rank or 1, to, tostring(learn))
	if not cache.plan or cache.key ~= key then
		cache.key = key
		cache.plan = ns.Workshop.Plan(prof, { from = rank or 1, to = to, learn = learn })
	end
	return cache.plan
end

local function runText(run)
	local WS = ns.Workshop
	local a, b = WS.Color(run.recipe, run.from), WS.Color(run.recipe, run.to - 1)
	local text = ("%d-%d  ·  "):format(run.from, run.to) .. (ns.L("about %d")):format(run.crafts)
	return text .. "  ·  " .. (a == b and WORD[a] or (ns.L("%s to %s")):format(WORD[a], WORD[b])), a
end

local function drawPlan(prof, rank, cap, chapters)
	local WS = ns.Workshop
	K.placeScroll(W.trainY)
	K.releaseAll()
	if state.recipe then return Book.Fit(Book.DrawRecipe(prof, rank)) end
	local gi = goalChapter(chapters, rank)
	local goal = chapters[gi].hi
	-- The chapters are goals here.
	for i, b in ipairs(W.chapters) do
		local ch = chapters[i]
		if ch then
			local done = rank and rank >= ch.hi
			b.name:SetText((ns.L("To %d")):format(ch.hi))
			b.range:SetText(done and "done" or ch.rank)
			textColor(b.name, i == gi and "text" or (done and "success" or "text2"))
			textColor(b.range, "muted")
			paint(b.pwGround, i == gi and "selected" or "bg2")
			K.paintEdges(b.ring, "accent", i == gi and 1 or 0)
		end
	end
	local learn = ns.Get("workshop.learn")
	footer({
		{ "What I know", not learn, function() ns.Set("workshop.learn", false) stale() Book.Draw() end },
		{ "What I can learn too", learn, function() ns.Set("workshop.learn", true) stale() Book.Draw() end },
	})
	Book.Arrows((ns.L("Goal %d")):format(goal), gi > 1, gi < #chapters)

	local pw, y = W.pageW, 0
	if rank and rank >= goal then
		y = line(y, 0, pw, (gi == #chapters and ns.L("You have %d: nothing left to level here.") or ns.L("You have %d already. Pick a higher goal above.")):format(goal), "body", "text2")
		return Book.Fit(y)
	end
	local p = plan(prof, rank, goal)

	if not p.scanned then
		y = line(y, 0, pw, rank and (ns.L("Open your %s window once, so the plan knows which recipes you have.")):format(prof.name)
			or (ns.L("You don't have %s: this is the plan from the start.")):format(prof.name), "meta", "warning") + 8
	end

	local crafts = 0
	for _, r in ipairs(p.runs) do crafts = crafts + (r.crafts or 0) end
	local tw = (pw - 2 * CARD_GAP) / 3
	tile(0, y, tw, "Skill", (ns.L("%d to %d")):format(p.from, p.to))
	tile(tw + CARD_GAP, y, tw, "Crafts", (ns.L("about %d")):format(crafts))
	tile(2 * (tw + CARD_GAP), y, tw, "To spend", (ns.L("about %s")):format(about(p.total)), "accent")
	y = y + TILE_H + 14

	-- What to make.
	y = heading(y, "Make, in this order")
	for i, run in ipairs(p.runs) do
		if run.gap then
			y = line(y, 0, pw, (ns.L("%d-%d: nothing you know gives skill here. Visit a trainer, or allow recipes you can learn.")):format(run.from, run.to), "meta", "warning") + CARD_GAP
		else
			local sub, col = runText(run)
			local prep = {}
			for _, x in ipairs(run.prep) do prep[#prep + 1] = ("%d %s"):format(x.n, x.r.name) end
			local corner, cc
			if run.learn then
				corner = run.learn.how == "vendor" and "BUY THE RECIPE" or (run.from <= run.learn.at and run.learn.at > 1 and "LEARN AT " .. run.learn.at or "FROM A TRAINER")
				cc = "warning"
			elseif i == 1 then corner = "NOW" end
			local tall = #prep > 0
			recipeCard(0, y, pw, tall and RUN_TALL or RUN_H, run.recipe, {
				sub = sub, color = col, corner = corner, cornerColor = cc, now = i == 1,
				more = tall and ns.L("make first: ") .. table.concat(prep, ", ") or nil,
			})
			y = y + (tall and RUN_TALL or RUN_H) + CARD_GAP
		end
	end

	-- What to get.
	if #p.shopping > 0 then
		local left = 0
		for _, r in ipairs(p.shopping) do if r.missing > 0 then left = left + 1 end end
		y = heading(y + 8, "Shopping list", left > 0 and (ns.L("%d to get")):format(left) or ns.L("you have everything"))
		local n, cw = columns(200)
		for i, r in ipairs(p.shopping) do
			local c = (i - 1) % n
			shopRow(c * (cw + CARD_GAP), y, cw, r)
			if c == n - 1 or i == #p.shopping then y = y + ROW_H + 6 end
		end
	end

	y = y + 8
	if p.back > 0 then y = line(y, 0, pw, (ns.L("Vendors pay about %s for what you make and don't need.")):format(about(p.back)), "small", "muted") + 2 end
	y = line(y, 0, pw, ns.L("Counts are averages: a yellow craft gives a point about 3 times in 4, a green one 1 in 4. A click on a vendor's goods points the arrow at the nearest one."), "small", "muted") + 2
	if learn and not WS.SawTrainer(prof.line) then
		y = line(y, 0, pw, (ns.L("Open a %s trainer's window once and the plan knows everything they teach, and what it costs.")):format(prof.name), "small", "muted") + 2
	end
	if p.guessed then
		y = line(y, 0, pw, ns.L("Some prices are rough guesses. Look the materials up in the Auction House once and the plan uses what it saw there."), "small", "muted")
	end
	Book.Fit(y)
end

Book.Views.plan = {
	draw = drawPlan,
	chapter = function(i)
		state.goal, state.recipe = i, nil
		W.scroll:SetVerticalScroll(0)
		Book.Draw()
	end,
	turn = function(delta)
		local b = ns.RecipeBook.Book(state.key)
		local chapters = Book.Chapters(b)
		state.goal = max(1, min(#chapters, goalChapter(chapters, C.SkillRank(b.line)) + delta))
		state.recipe = nil
		W.scroll:SetVerticalScroll(0)
		Book.Draw()
	end,
	hide = hideFooter,
}

---------------------------------------------------------------------------
-- All recipes
---------------------------------------------------------------------------

local FILTERS = { { "all", "All" }, { "known", "Known" }, { "missing", "Missing" }, { "skill", "Gives skill" } }

local function searchBox()
	if W.find then return W.find end
	local box = CreateFrame("EditBox", nil, W.frame)
	T.Panel(box, "bg2", "border")
	box:SetHeight(26)
	box:SetAutoFocus(false)
	T.SetFont(box, T.FONTS.regular, 12)
	local c = T.Color("text")
	box:SetTextColor(c[1], c[2], c[3])
	box:SetTextInsets(10, 10, 0, 0)
	box.hint = T.Text(box, "meta", "muted")
	box.hint:SetPoint("LEFT", 10, 0)
	box.hint:SetText("Search recipes and materials")
	box:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		self.hint:SetShown(text == "")
		if text ~= (state.find or "") then
			state.find, state.page = text, 1
			Book.Draw()
		end
	end)
	box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	W.find = box
	return box
end

local function drawAll(prof, rank)
	local WS = ns.Workshop
	-- One list for every skill: the chapters make room for the search.
	for _, b in ipairs(W.chapters) do b:Hide() end
	local box = searchBox()
	local top = W.trainY - 50
	box:ClearAllPoints()
	box:SetPoint("TOPLEFT", W.frame, "TOPLEFT", PAD, -top)
	box:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -PAD, -top)
	box:SetShown(not state.recipe)
	K.placeScroll(state.recipe and top or top + 36)
	K.releaseAll()
	if state.recipe then return Book.Fit(Book.DrawRecipe(prof, rank)) end

	local filter = state.filter or "all"
	local picks = {}
	for i, f in ipairs(FILTERS) do
		picks[i] = { f[2], f[1] == filter, function() state.filter, state.page = f[1], 1 Book.Draw() end }
	end
	footer(picks)

	local list = WS.List(prof.line, { search = state.find, filter = filter, skill = rank or 1 })
	local n, cw = columns(K.CARD_MIN_W)
	local rows = max(1, floor((W.viewH - 18) / (CARD_H + CARD_GAP)))
	local per = n * rows
	local pages = max(1, math.ceil(#list / per))
	state.page = max(1, min(pages, state.page or 1))
	state.pages = pages
	Book.Arrows((ns.L("Page %d / %d")):format(state.page, pages), state.page > 1, state.page < pages)

	local y = 0
	local note = (ns.L("%d recipes")):format(#list)
	if not WS.Scanned(prof.line) then note = note .. "  ·  " .. (ns.L("open your %s window once to see which you know")):format(prof.name) end
	y = line(y, 0, W.pageW, note, "small", "muted") + 6
	for i = 1, per do
		local r = list[(state.page - 1) * per + i]
		if not r then break end
		local at, guess = WS.LearnAt(r)
		local known = WS.Known(r.id) == true
		local col = WS.Color(r, rank or 1)
		local corner, cc
		if known then corner, cc = "KNOWN", "success"
		elseif not WS.Confirmed(r) then corner, cc = "UNCONFIRMED", "muted"
		elseif rank and rank >= at then corner = "CAN LEARN" end
		-- One short line: who else has it, then what matters for you.
		local others = notMe(WS.Who(r.id))
		local bits = {}
		if #others > 0 then bits[1] = others[1] .. (#others > 1 and (" +%d"):format(#others - 1) or "") .. ns.L(" knows it") end
		if not known then bits[#bits + 1] = (guess and ns.L("learn at about %d") or ns.L("learn at %d")):format(at) end
		if known or #others == 0 then bits[#bits + 1] = (ns.L("grey %d")):format(r.grey) end
		local c = (i - 1) % n
		recipeCard(c * (cw + CARD_GAP), y + floor((i - 1) / n) * (CARD_H + CARD_GAP), cw, CARD_H, r, {
			sub = table.concat(bits, "  ·  "), color = col, corner = corner, cornerColor = cc, dim = col == "grey" and not known,
		})
	end
	if #list == 0 then line(y, 0, W.pageW, ns.L("No recipe matches."), "meta", "text2") end
	Book.Fit(W.viewH)
	W.scroll:EnableMouseWheel(pages > 1)
end

Book.Views.all = {
	draw = drawAll,
	turn = function(delta)
		state.page = max(1, min(state.pages or 1, (state.page or 1) + delta))
		Book.Draw()
	end,
	hide = function()
		hideFooter()
		if W.find then W.find:Hide() end
	end,
}

-- The wheel turns the pages of the recipe list (it has no scroll).
function Book.WheelTurns(delta)
	if state.view ~= "all" or state.recipe then return false end
	Book.Turn(delta > 0 and -1 or 1)
	return true
end

---------------------------------------------------------------------------
-- A recipe's own page
---------------------------------------------------------------------------

function Book.ShowRecipe(id)
	state.recipe = id
	W.scroll:SetVerticalScroll(0)
	untip()
	Book.Draw()
end

function Book.DrawRecipe(prof, rank)
	local RB, WS = ns.RecipeBook, ns.Workshop
	local r = WS.Recipe(state.recipe)
	local pw = W.pageW
	hideFooter()
	Book.Arrows("", false, false)
	if W.find then W.find:Hide() end
	local back = pool("crumb2", function()
		local b = CreateFrame("Button", nil, W.child)
		b.text = T.Text(b, "meta", "accent")
		b.text:SetPoint("LEFT")
		return b
	end)
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", W.child, "TOPLEFT", 0, 0)
	back.text:SetText("< " .. ns.L(state.view == "plan" and "Your plan" or "All recipes"))
	back:SetSize((back.text:GetStringWidth() or 60) + 8, 18)
	back:SetScript("OnClick", function() Book.ShowRecipe(nil) end)

	local y = 26
	local ic = pool("icon2", function() return K.iconFrame(W.child, 40) end)
	ic:ClearAllPoints()
	ic:SetPoint("TOPLEFT", W.child, "TOPLEFT", 0, -(y + 2))
	ic.tex:SetTexture(recipeIcon(r))
	local x, w = 52, pw - 52
	y = line(y, x, w, r.count > 1 and ("%s (%d)"):format(r.name, r.count) or r.name, "quest", "text") + 2
	local at, guess = WS.LearnAt(r)
	local col = WS.Color(r, rank or 1)
	local bits = {}
	if rank then bits[1] = ns.L("now ") .. WORD[col] end
	bits[#bits + 1] = (guess and ns.L("learn at about %d") or ns.L("learn at %d")):format(at)
	bits[#bits + 1] = (ns.L("yellow %d")):format(r.yellow)
	bits[#bits + 1] = (ns.L("grey %d")):format(r.grey)
	y = line(y, x, w, table.concat(bits, "  ·  "), "small", rank and DIFF[col] or "muted")
	y = K.diffBar(y + 6, x, min(w, 360), { learn = at, yellow = r.yellow, grey = r.grey }, rank) + 10

	-- Who has it.
	local known, who = WS.Known(r.id), WS.Who(r.id)
	local text = known and ns.L("You know this recipe.") or (known == false and ns.L("You don't know this recipe.") or nil)
	local others = notMe(who)
	if #others > 0 then text = (text and text .. " " or "") .. (ns.L("On this account: %s.")):format(table.concat(others, ", ")) end
	if text then y = line(y, 0, pw, text, "meta", known and "success" or "text2") + 10 end

	-- Its materials.
	local can = WS.CanMake(r)
	y = heading(y, "Materials for one", can > 0 and (ns.L("you can make %d now")):format(can) or nil)
	local n, cw = columns(200)
	local sum, all = 0, true
	for i, m in ipairs(r.reagents) do
		local have = ns.Professions.Count(m[1])
		local each, from = WS.Price(m[1])
		if each then sum = sum + each * m[2] else all = false end
		local c = (i - 1) % n
		shopRow(c * (cw + CARD_GAP), y, cw, { item = m[1], name = RB.ItemName(m[1]), need = m[2], have = min(have, m[2]),
			missing = max(0, m[2] - have), cost = (each or 0) * max(0, m[2] - have), from = from })
		if c == n - 1 or i == #r.reagents then y = y + ROW_H + 6 end
	end
	bits = {}
	if all then bits[1] = (ns.L("Materials: about %s")):format(about(sum)) end
	local sells = r.made and WS.SellsFor(r.made) * r.count or 0
	if sells > 0 then bits[#bits + 1] = (ns.L("a vendor pays %s")):format(money(sells)) end
	if #bits > 0 then y = line(y + 2, 0, pw, table.concat(bits, "  ·  "), "small", "muted") end
	y = y + 12

	-- Where it is learned.
	y = heading(y, "Where to learn it")
	local side = RB.Side()
	if #r.teach == 0 then
		y = line(y, 0, pw, WS.Confirmed(r) and ns.L("From a trainer, or a quest.")
			or ns.L("Not known: the game's files have this recipe, but nobody has said where it is taught. It may not be in the game yet."), "meta", "text2") + 4
	else
		local srcs = RB.Sources(r, side)
		for _, src in ipairs(srcs) do
			local first = src.vendors[1] or src.drops[1]
			if first then y = K.linkRow(y, 0, pw, src.name .. ": " .. RB.SourceText(src), "arrow", function() Book.ArrowTo(first.id, first.name) end)
			else y = line(y, 0, pw, ("%s: %s"):format(src.name, RB.SourceText(src)), "meta", "text2") + 4 end
		end
		if #srcs == 0 then y = line(y, 0, pw, ns.L("From a recipe item. Where it is found is not known yet."), "meta", "text2") + 4 end
	end
	if WS.Specialist(r.id) then y = line(y, 0, pw, ns.L("Asks for a specialisation or a reputation."), "small", "muted") end
	if WS.Waits(r.id) then y = line(y, 0, pw, ns.L("Has a cooldown, or materials only a holiday brings: plans leave it out."), "small", "muted") end
	return y
end

---------------------------------------------------------------------------
-- Keeping it current
---------------------------------------------------------------------------

local queued
local function changed()
	stale()
	if queued or not Book.Shown() or state.view == "guide" then return end
	queued = true
	local function now()
		queued = false
		if Book.Shown() then Book.Draw() end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0.3, now) else now() end
end
ns.RegisterEvent("BAG_UPDATE_DELAYED", changed)
ns.RegisterEvent("SKILL_LINES_CHANGED", changed)
ns.On("PROFESSIONS_CHANGED", changed)
ns.On("SETTING_CHANGED", function(path)
	if path:find("^workshop%.") or path:find("^prices%.") or path == "professions.includeBank" then changed() end
end)
