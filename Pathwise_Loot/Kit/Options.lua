-- COPIED from PathwiseUI/Options.lua by tools/kit.js: do not edit here.
-- Edit PathwiseUI/Options.lua, then run npm run kit.
-- A Pathwise addon's options window (ns.ID: Pathwise UI, Pathwise Heal):
-- categories on the left, the chosen one's settings on the right as rows
-- (label on the left, its control on the right). Switches slide, choices
-- glide, pages fade in, the list scrolls smoothly, and the window fades in
-- and out. Its slash command, the minimap button, or Pathwise's suite list
-- opens it. The addon's own pages are in its Pages.lua (C.CATEGORIES); the
-- accent, colors and profile pages every Pathwise addon has are here.
-- Shared file (see Core.lua): edit it here, then run npm run kit.

local ADDON, ns = ...
local T = ns.Theme
local A = ns.Anim
local C = {}
ns.Config = C

local W, H, NAV = 700, 540, 172
local PAD = 18
local HEAD = 52
local R = T.RADIUS.window
local frame, nav, body, scroll

-- The window's size (its grip) and its pin.
ns.Defaults("config", { width = W, height = H, locked = false })
local MIN_W, MIN_H, MAX_W, MAX_H = 600, 420, 1200, 1000
local current -- the open category (the first one until you pick)
C.CATEGORIES = {} -- filled by the addon's Pages.lua

---------------------------------------------------------------------------
-- What each category holds
---------------------------------------------------------------------------
-- Rows: { "heading", text }  { "text", text, color }
--       { "toggle", label, path, note }
--       { "choice", label, path, { { label, value }, ... }, note }
--       { "slider", label, path, min, max, step, "percent" | "count" }
--       { "input", key, hint, onApply(text), text }
--       { "button", label, onClick, kind }
--       { "copy", label, text, note }       read-only text to copy (Ctrl+C): a link
--       { "color", label, name }            one of the theme's colors
--       { "accent" }                        your accent, on the wheel
--       { "schemes" }                       the themes (color schemes), to pick one
--       { "keybind", label, { get, set, remove }, note, focus }
--                                           one keybind: its spell box (HealClicks: typed
--                                           or dragged) and a button to remove it
--       { "capture", label, onCapture(chord), note, onCancel }
--                                           a box that takes the next mouse button, wheel
--                                           roll or key (with Alt, Ctrl, Shift), as the
--                                           game writes it: "SHIFT-BUTTON4", "CTRL-Q"
--       { "field", label, onApply(text) -> true to empty it, note, buttonLabel, focus }
--                                           a row with a text box and its button on the right
--       { "action", label, buttonLabel, onClick, note, kind }
--                                           a row with one button on the right
--       { "dropdown", label, path, { { label, value }, ... }, note, width }
--                                           (path may be { get = fn, set = fn } for
--                                           a value kept elsewhere, per character)
--       { "item", link, card }              an item's card, as in Pathwise's recipe book
--                                           and loot browser: its icon, its name in its
--                                           quality color, a dot and a line under it, a
--                                           note in the corner, a diamond on the right.
--                                           card = { title, sub, corner, cornerColor,
--                                           chosen, mark, markTip, dim, onClick(button),
--                                           onMark(), half, titleColor, icon }. icon: for a
--                                           card without an item (an empty slot). half: two in a
--                                           row, side by side. Hover: the game's item tooltip;
--                                           Shift- or Ctrl-click: the game's own.
--       { "meter", label, share, text }     a bar filled to a share (0 to 1), its label over
--                                           it on the left and a text on the right


function C.AccentRows()
	local rows = {
		{ "heading", "Accent" },
		{ "choice", "Accent", "look.accentMode", { key = "accent", { "Theme", "pathwise" }, { "Class", "class" }, { "Custom", "custom" } },
			"Theme: the theme's own (Pathwise blue on Pathwise Blue). Your class color follows each character: a mage blue, a rogue yellow." },
		{ "accent" },
		{ "heading", "Trim" },
		{ "dropdown", "Trim color", "look.trim", T.TRIMS,
			"The window title, section headings, the lines beside them and the window's top line. Class: your class color; Default: gold; Custom: any color." },
	}
	if ns.Get("look.trim") == "custom" then rows[#rows + 1] = { "color", "Your trim color", "flair" } end
	if ns.Suite() or #ns.Peers() > 0 then
		rows[#rows + 1] = { "toggle", "Same colors as Pathwise", "look.sharePathwise", "One theme and one accent for the Pathwise addons you have installed." }
	end
	rows[#rows + 1] = { "heading", "Look" }
	rows[#rows + 1] = { "slider", "Background opacity", "look.opacity", 0.4, 1, 0.02, "percent" }
	rows[#rows + 1] = { "toggle", "Motion", "look.motion", "Hovers, switches, fades and scrolling ease into place. Off: everything changes at once." }
	rows[#rows + 1] = { "text", "Every other color is yours to change too: see Colors.", "muted" }
	return rows
end

function C.ColorRows()
	local rows = {
		{ "heading", "Themes" },
		{ "text", "Pathwise's themes, dark and light: a whole set at once. Pick one, then change any color below to make it yours.", "muted" },
		{ "schemes" },
		{ "heading", "Accent" },
		{ "accent" },
	}
	for _, g in ipairs(T.COLOR_GROUPS) do
		rows[#rows + 1] = { "heading", g.name }
		for _, k in ipairs(g.keys) do rows[#rows + 1] = { "color", k[2], k[1] } end
	end
	rows[#rows + 1] = { "heading", "Share" }
	rows[#rows + 1] = { "input", "colors.code", "A scheme code: paste one from a friend and Apply, or show yours to copy.", function(text)
		if T.ImportColors(text) then ns.Print("colors applied.") C.exportText = nil return true end
		ns.Print("that is not a Pathwise scheme code.")
		return false
	end, C.exportText }
	rows[#rows + 1] = { "button", "Show my code", function() C.exportText = T.ExportColors() end }
	rows[#rows + 1] = { "button", "Back to the theme's colors", function() ns.Set("look.colors", nil) end }
	rows[#rows + 1] = { "text", "Click a color to open the color wheel; right-click puts the theme's back.", "muted" }
	return rows
end

-- Help and feedback: the website and the Discord as links to copy, since the
-- game opens none. The same addresses as Pathwise's About page.
C.WEBSITE = "https://pathwise.quest"
C.DISCORD = "https://discord.gg/hSDjBrG8EK"
function C.CommunityRows()
	return {
		{ "heading", "Help and feedback" },
		{ "text", "The game can't open links: click a box, press Ctrl+C (Cmd+C on a Mac), then paste it into your browser.", "muted" },
		{ "copy", "Report a bug", C.WEBSITE .. "/report", "Log in with Discord and tell the team what went wrong. You get a tracking number." },
		{ "copy", "Suggest a feature", C.WEBSITE .. "/suggest", "Or vote for other players' ideas." },
		{ "copy", "Known issues", C.WEBSITE .. "/known-issues", "Bugs the team already knows about, and where each fix stands." },
		{ "copy", "Pathwise on Discord", C.DISCORD, "Help, news and the community." },
	}
end

-- Profile: shared or per character, the minimap button, back to defaults.
function C.ProfileRows()
	return {
		{ "heading", "Profile" },
		{ "toggle", "Same settings on every character", "profile.shared", "Off: this character keeps its own (it starts from the shared ones)." },
		{ "toggle", "Minimap button", "minimap.shown", "Without it, type " .. ns.ID.slash[1] .. "." },
		{ "toggle", "With the other Pathwise buttons", "minimap.grouped", "With two or more Pathwise addons, their buttons share one Pathwise button: click it for the rest." },
		{ "button", "Back to the defaults", function() ns.Reset() ns.Print("settings back to the defaults.") end },
	}
end

---------------------------------------------------------------------------
-- Drawing the rows (pooled: a page reuses the widgets the last one left)
---------------------------------------------------------------------------

local pool, used = {}, {}
local function take(kind, make)
	pool[kind] = pool[kind] or {}
	used[kind] = (used[kind] or 0) + 1
	local w = pool[kind][used[kind]]
	if not w then w = make() pool[kind][used[kind]] = w end
	w:Show()
	return w
end

-- A row: a label on the left, a note under it, its control on the right,
-- a faint ground on hover and a divider under it.
local function makeRow(withControl)
	local f = CreateFrame("Frame", nil, body)
	f:EnableMouse(true)
	local hover = f:CreateTexture(nil, "BACKGROUND")
	hover:SetPoint("TOPLEFT", -8, 0)
	hover:SetPoint("BOTTOMRIGHT", 8, 0)
	T.Paint(hover, "hover", 0)
	local function look(p) local c = T.Color("hover") hover:SetColorTexture(c[1], c[2], c[3], 0.45 * p) end
	f:SetScript("OnEnter", function(self) A.Hover(self, true, look) end)
	f:SetScript("OnLeave", function(self) if not (self.IsMouseOver and self:IsMouseOver()) then A.Hover(self, false, look) end end)
	local line = f:CreateTexture(nil, "BORDER")
	line:SetPoint("BOTTOMLEFT")
	line:SetPoint("BOTTOMRIGHT")
	line:SetHeight(1)
	T.NoSnap(line)
	T.Paint(line, "divider")
	f.label = T.Text(f, "body", "text")
	f.label:SetPoint("TOPLEFT", 0, -10)
	f.note = T.Text(f, "small", "muted")
	f.note:SetWordWrap(true)
	f.note:SetPoint("TOPLEFT", 0, -28)
	if withControl then f.control = withControl(f) end
	return f
end

local makers = {}
-- A heading: serif, in the trim color, with a rule beside it fading out.
function makers.heading()
	local f = CreateFrame("Frame", nil, body)
	f.text = T.Text(f, "heading", "flair")
	f.text:SetPoint("BOTTOMLEFT", 0, 6)
	f.rule = f:CreateTexture(nil, "ARTWORK")
	f.rule:SetPoint("LEFT", f.text, "RIGHT", 10, 0)
	f.rule:SetPoint("RIGHT", f, "RIGHT")
	f.rule:SetHeight(1)
	T.NoSnap(f.rule)
	T.FadeRule(f.rule)
	return f
end
function makers.text() local f = T.Text(body, "body", "text") f:SetWordWrap(true) return f end
function makers.meter()
	local f = CreateFrame("Frame", nil, body)
	f.label = T.Text(f, "body", "text")
	f.label:SetPoint("TOPLEFT", 0, 0)
	f.label:SetWordWrap(false)
	f.value = T.Text(f, "body", "accent")
	f.value:SetPoint("TOPRIGHT", 0, 0)
	f.value:SetJustifyH("RIGHT")
	local track = f:CreateTexture(nil, "BACKGROUND")
	track:SetHeight(6)
	track:SetPoint("TOPLEFT", 0, -22)
	track:SetPoint("TOPRIGHT", 0, -22)
	T.Paint(track, "border")
	f.fill = f:CreateTexture(nil, "ARTWORK")
	f.fill:SetHeight(6)
	f.fill:SetPoint("TOPLEFT", 0, -22)
	T.Paint(f.fill, "accent")
	return f
end
function makers.toggle()
	return makeRow(function(f)
		local s = T.Switch(f)
		s:SetPoint("TOPRIGHT", 0, -10)
		return s
	end)
end
function makers.choice()
	return makeRow(function(f)
		local g = T.Segmented(f)
		g:SetPoint("TOPRIGHT", 0, -6)
		return g
	end)
end
-- The right-hand controls of a row line up: a box and its button take the
-- same width as a click-casting box (FIELD_W), right edges together.
local FIELD_W = 190
function makers.field()
	return makeRow(function(f)
		local e = CreateFrame("EditBox", nil, f)
		e:SetAutoFocus(false)
		e:SetHeight(26)
		T.Panel(e, "bg2", nil, nil, T.RADIUS.card)
		T.Font(e, "body")
		e:SetTextInsets(8, 8, 0, 0)
		e:SetScript("OnEditFocusGained", function(self) T.SetBorder(self, "accent") end)
		e:SetScript("OnEditFocusLost", function(self) T.SetBorder(self, "border") end)
		e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		local b = T.Button(f, "Apply", "accent")
		b:SetPoint("TOPRIGHT", 0, -6)
		e:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, 0)
		e:SetScript("OnEnterPressed", function() b:Click() end)
		f.box = e
		return b
	end)
end
function makers.action()
	return makeRow(function(f)
		local b = T.Button(f, "", "default")
		b:SetPoint("TOPRIGHT", 0, -6)
		return b
	end)
end
function makers.dropdown()
	return makeRow(function(f)
		local d = T.Dropdown(f, 150)
		d:SetPoint("TOPRIGHT", 0, -6)
		return d
	end)
end
function makers.color()
	local f = makeRow()
	f.hex = T.Text(f, "meta", "text2")
	f.hex:SetJustifyH("RIGHT")
	f.own = T.Text(f, "small", "accent")
	f.own:SetJustifyH("RIGHT")
	return f
end
function makers.slider()
	local f = makeRow()
	f.value = T.Text(f, "meta", "text2")
	f.value:SetPoint("TOPRIGHT", 0, -10)
	f.value:SetJustifyH("RIGHT")
	f.sliders = {}
	return f
end
function makers.input()
	local f = CreateFrame("Frame", nil, body)
	f.hint = T.Text(f, "meta", "text2")
	f.hint:SetPoint("TOPLEFT")
	f.hint:SetWordWrap(true)
	local e = CreateFrame("EditBox", nil, f)
	e:SetAutoFocus(false)
	e:SetSize(220, 26)
	T.Panel(e, "bg2", nil, nil, T.RADIUS.card)
	T.Font(e, "body")
	e:SetTextInsets(8, 8, 0, 0)
	e:SetScript("OnEditFocusGained", function(self) T.SetBorder(self, "accent") if self.HighlightText then self:HighlightText() end end)
	e:SetScript("OnEditFocusLost", function(self) T.SetBorder(self, "border") end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	f.box = e
	f.apply = T.Button(f, "Apply", "accent")
	f.apply:SetPoint("LEFT", e, "RIGHT", 8, 0)
	e:SetScript("OnEnterPressed", function() f.apply:Click() end)
	return f
end
function makers.button() return T.Button(body, "", "default") end

-- An item's card (the loot browser's): ground, ring, icon, name, dot, line,
-- corner note and the diamond.
local CHOSEN = { 0x13 / 255, 0x23 / 255, 0x32 / 255, 1 } -- the recipe book's chosen-card ground
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local function cardLook(b, hover)
	local chosen = b.pwChosen
	T.PaintRound(b, chosen and CHOSEN or "bg2", chosen and "accent" or "border", (chosen or hover) and 1 or 0, (chosen or hover) and 1 or 0)
end
function makers.item()
	local b = CreateFrame("Button", nil, body)
	T.Round(b, "bg2", "border", T.RADIUS.card)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local holder = CreateFrame("Frame", nil, b)
	holder:SetSize(34, 34)
	holder:SetPoint("LEFT", 6, 0)
	b.rim = holder:CreateTexture(nil, "BACKGROUND") -- the item's quality, as on the game's own slots
	b.rim:SetAllPoints()
	b.icon = holder:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.name = T.Text(b, "body", "text")
	b.name:SetPoint("TOPLEFT", holder, "TOPRIGHT", 10, -2)
	b.name:SetWordWrap(false)
	b.dot = b:CreateTexture(nil, "ARTWORK")
	b.dot:SetTexture(T.MEDIA .. "disc")
	b.dot:SetSize(8, 8)
	b.dot:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -5)
	b.sub = T.Text(b, "small", "text2")
	b.sub:SetPoint("LEFT", b.dot, "RIGHT", 5, 0)
	b.sub:SetWordWrap(false)
	b.corner = T.Text(b, "label", "accent")
	b.corner:SetPoint("TOPRIGHT", -30, -5)
	b.corner:SetJustifyH("RIGHT")
	b.corner:SetWordWrap(false)
	-- The diamond: its own button, so hovering it never repaints the card.
	b.mark = CreateFrame("Button", nil, b)
	b.mark:SetSize(22, 22)
	b.mark:SetPoint("RIGHT", -6, 0)
	b.mark.pwIcon = b.mark:CreateTexture(nil, "ARTWORK")
	b.mark.pwIcon:SetTexture(T.MEDIA .. "glyph-diamond")
	b.mark.pwIcon:SetSize(14, 14)
	b.mark.pwIcon:SetPoint("CENTER")
	b.mark:SetScript("OnEnter", function(self)
		local tip = self:GetParent().pwCard and self:GetParent().pwCard.markTip
		if GameTooltip and tip then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(tip, 1, 1, 1)
			GameTooltip:Show()
		end
	end)
	b.mark:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	b:SetScript("OnEnter", function(self)
		cardLook(self, true)
		if GameTooltip and self.pwLink then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetHyperlink, GameTooltip, self.pwLink)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		cardLook(self, false)
		if GameTooltip then GameTooltip:Hide() end
	end)
	return b
end

local function texture(t) t = ns.Readable(t) return t ~= 0 and t ~= "" and t or nil end
local function itemFacts(link)
	local id = tonumber(tostring(link):match("item:(%d+)"))
	local I = C_Item
	local name, full, quality, icon
	if I and I.GetItemInfo then
		local ok, n, l, q, _, _, _, _, _, _, tex = pcall(I.GetItemInfo, id or link)
		if ok then name, full, quality, icon = ns.Readable(n), ns.Readable(l), ns.Readable(q), texture(tex) end
	end
	if not icon and id and I and I.GetItemIconByID then
		local ok, tex = pcall(I.GetItemIconByID, id)
		icon = ok and texture(tex) or nil -- known before the item itself has loaded
	end
	return name, full or link, quality, icon
end
local function qualityColor(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c and c.r then return { c.r, c.g, c.b, 1 } end
	return T.Color("text")
end
-- A link to copy: its label and note, the box under them. A click selects it
-- all; typing puts the link back, so it can't be changed by accident.
function makers.copy()
	local f = makeRow()
	local e = CreateFrame("EditBox", nil, f)
	e:SetAutoFocus(false)
	e:SetHeight(26)
	T.Panel(e, "bg2", nil, nil, T.RADIUS.card)
	T.Font(e, "body")
	e:SetTextInsets(8, 8, 0, 0)
	e:SetScript("OnEditFocusGained", function(self) T.SetBorder(self, "accent") if self.HighlightText then self:HighlightText() end end)
	e:SetScript("OnEditFocusLost", function(self) T.SetBorder(self, "border") if self.HighlightText then self:HighlightText(0, 0) end end)
	e:SetScript("OnMouseUp", function(self) self:SetFocus() if self.HighlightText then self:HighlightText() end end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, user)
		if user and f.pwText and self:GetText() ~= f.pwText then
			self:SetText(f.pwText)
			if self.HighlightText then self:HighlightText() end
		end
	end)
	f.box = e
	return f
end
-- The spell a keybind row holds, through the row's own get and set.
local function bindGet(f) return f.pwGet and f.pwGet() end
local function bindSet(f, v) if f.pwSet then f.pwSet(v) end end
local function makeBind()
	local f = makeRow()
	local e = CreateFrame("EditBox", nil, f)
	e:SetAutoFocus(false)
	e:SetSize(190, 24)
	e:SetPoint("TOPRIGHT", 0, -7)
	T.Panel(e, "bg2", nil, nil, T.RADIUS.card)
	T.Font(e, "body")
	e:SetTextInsets(8, 8, 0, 0)
	local function commit(self)
		bindSet(f, ns.HealClicks.Parse(self:GetText()))
		self:ClearFocus()
	end
	e:SetScript("OnEnterPressed", commit)
	e:SetScript("OnEscapePressed", function(self) self:SetText(ns.HealClicks.Label(bindGet(f))) self:ClearFocus() end)
	e:SetScript("OnEditFocusGained", function(self) T.SetBorder(self, "accent") if self.HighlightText then self:HighlightText() end end)
	e:SetScript("OnEditFocusLost", function(self) T.SetBorder(self, "border") end)
	-- A spell dragged from the spellbook (or a worn trinket from your character pane) and dropped on the box.
	local function drop(self)
		local name = ns.HealClicks.FromCursor()
		if name then bindSet(f, name) end
	end
	e:SetScript("OnReceiveDrag", drop)
	e:SetScript("OnMouseUp", function(self) if GetCursorInfo and (GetCursorInfo() == "spell" or GetCursorInfo() == "item") then drop(self) end end)
	-- How to bind a lower rank, on hover (HealClicks.TIP: a title, then lines).
	e:SetScript("OnEnter", function(self)
		local tip = ns.HealClicks.TIP
		if not (GameTooltip and tip) then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(tip[1], 1, 1, 1)
		for i = 2, #tip do GameTooltip:AddLine(tip[i], 0.8, 0.8, 0.8, true) end
		GameTooltip:Show()
	end)
	e:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	f.box = e
	return f
end
-- A keybind: its spell box, and left of it a button to remove it.
function makers.keybind()
	local f = makeBind()
	f.remove = T.IconButton(f, "close", "Remove this keybind", function() if f.pwRemove then f.pwRemove() end C.Render() end)
	f.remove:SetPoint("RIGHT", f.box, "LEFT", -6, 0)
	return f
end

-- What you press, the way the game writes a binding: modifiers first
-- ("ALT-CTRL-SHIFT-"), then the key, a mouse button (BUTTON1-BUTTON31) or
-- the wheel (MOUSEWHEELUP, MOUSEWHEELDOWN).
local MOUSE_KEY = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3" }
local MOD_ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }
local function chordOf(key)
	if CreateKeyChordStringUsingMetaKeyState then
		local ok, chord = pcall(CreateKeyChordStringUsingMetaKeyState, key)
		if ok and type(chord) == "string" then return chord end
	end
	local p = ""
	if IsAltKeyDown and IsAltKeyDown() then p = p .. "ALT-" end
	if IsControlKeyDown and IsControlKeyDown() then p = p .. "CTRL-" end
	if IsShiftKeyDown and IsShiftKeyDown() then p = p .. "SHIFT-" end
	return p .. key
end
-- The box listens from the moment it shows: a click on it with any mouse
-- button, a roll of the wheel over it, or a key anywhere. A modifier alone
-- waits for the rest; Escape cancels.
function makers.capture()
	return makeRow(function(f)
		local k = CreateFrame("Button", nil, f)
		k:SetSize(190, 26)
		k:SetPoint("TOPRIGHT", 0, -6)
		T.Panel(k, "bg2", nil, nil, T.RADIUS.card)
		T.SetBorder(k, "accent")
		k.text = T.Text(k, "body", "accent")
		k.text:SetPoint("CENTER")
		k.text:SetText("Press a button or key")
		k:RegisterForClicks("AnyUp")
		local function stop(self)
			self:EnableKeyboard(false)
			if self.EnableMouseWheel then self:EnableMouseWheel(false) end
		end
		local function got(self, chord)
			stop(self)
			if self.pwOn then self.pwOn(chord) end
			C.Render()
		end
		k:SetScript("OnClick", function(self, button)
			got(self, chordOf(MOUSE_KEY[button] or tostring(button):upper()))
		end)
		k:SetScript("OnMouseWheel", function(self, delta)
			got(self, chordOf(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
		end)
		k:SetScript("OnKeyDown", function(self, key)
			if key == "ESCAPE" then
				stop(self)
				if self.pwCancel then self.pwCancel() end
				C.Render()
				return
			end
			if MOD_ONLY[key] then return end
			got(self, chordOf(key))
		end)
		k:SetScript("OnHide", stop)
		function k:Listen()
			-- Keys it hears go no further by default (UI.xsd, propagateKeyboardInput);
			-- SetPropagateKeyboardInput is blocked for addons in a fight.
			self:EnableKeyboard(true)
			if self.EnableMouseWheel then self:EnableMouseWheel(true) end
		end
		return k
	end)
end
function makers.schemes()
	local f = CreateFrame("Frame", nil, body)
	f.cards = {}
	return f
end

-- A theme card: rounded, in its own ground, a strip of its main colors,
-- its name. Painted with color tables (not names), so a change of theme
-- leaves each card in its own colors.
local function schemeCard(f, i, s, picked)
	local b = f.cards[i]
	if not b then
		b = CreateFrame("Button", nil, f)
		b:SetSize(96, 58)
		b.ground = T.Round(b, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, T.RADIUS.card)
		b.border = b.pwBorder
		b.strip = {}
		for j = 1, 4 do
			local t = b:CreateTexture(nil, "ARTWORK")
			t:SetSize(18, 6)
			t:SetPoint("TOPLEFT", 8 + (j - 1) * 20, -10)
			b.strip[j] = t
		end
		b.pwText = T.Text(b, "button", "text")
		b.pwText:SetPoint("BOTTOMLEFT", 8, 9)
		b:SetScript("OnEnter", function(self) if not self.pwPicked then T.Paint(self.border, self.pwHover) end end)
		b:SetScript("OnLeave", function(self) self:Paint() end)
		function b:Paint()
			if self.pwPicked then T.Paint(self.border, "accent") else T.Paint(self.border, self.pwColors.border) end
		end
		f.cards[i] = b
	end
	local hex = T.Hex
	b.pwColors = { border = hex(s.colors.border) }
	b.pwHover = hex(s.colors.text2)
	b.pwPicked = picked
	T.Paint(b.ground, hex(s.colors.bg))
	for j, k in ipairs({ "accent", "text", "bg2", "success" }) do
		local c = hex(s.colors[k])
		b.strip[j]:SetColorTexture(c[1], c[2], c[3], 1)
	end
	b.pwText:SetText(s.name)
	local tc = hex(s.colors.text)
	b.pwText:SetTextColor(tc[1], tc[2], tc[3], 1)
	b:SetScript("OnClick", function() T.UseScheme(s.key) end)
	b:Paint()
	b:Show()
	return b
end

local lastPaths = {} -- a pooled control -> the setting it showed last time (to animate only real changes)

function C.Render()
	if not body then return end
	for _, list in pairs(pool) do for _, w in ipairs(list) do w:Hide() end end
	used = {}
	local cat
	for _, c in ipairs(C.CATEGORIES) do if c.key == current then cat = c end end
	cat = cat or C.CATEGORIES[1]
	local inner = (frame and frame:GetWidth() or W) - NAV - PAD * 2 - 14
	body:SetWidth(inner)
	local y = 0
	local function place(w, h, gap)
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -(y + (gap or 0)))
		w:SetWidth(inner)
		y = y + (gap or 0) + h
	end
	local function noteHeight(f, note, right)
		f.note:SetText(note or "")
		f.note:SetWidth(inner - (right or 0))
		f.label:SetWidth(inner - (right or 0) - 8)
		return note and note ~= "" and ((f.note:GetStringHeight() or 12) + 6) or 0
	end
	local half -- where a half-width card's neighbour goes
	for i, r in ipairs(cat.rows()) do
		local kind = r[1]
		if half and not (kind == "item" and r[3] and r[3].half) then half = nil end
		if kind == "heading" then
			local f = take("heading", makers.heading)
			f.text:SetText(r[2])
			f:SetHeight(32)
			place(f, 32, i == 1 and 0 or 12)
		elseif kind == "text" then
			local fs = take("text", makers.text)
			fs:SetWidth(inner)
			fs:SetText(r[2])
			T.TextColor(fs, r[3] or "text")
			place(fs, (fs:GetStringHeight() or 14), 8)
		elseif kind == "toggle" then
			local f = take("toggle", makers.toggle)
			local path = r[3]
			f.label:SetText(r[2])
			local sw = f.control
			sw:SetOn(ns.Get(path) and true or false, lastPaths[sw] == path)
			lastPaths[sw] = path
			sw.pwOnToggle = function(on) if path == "profile.shared" then ns.SetShared(on) else ns.Set(path, on) end end
			local h = 38 + noteHeight(f, r[4], 50)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "choice" then
			local f = take("choice", makers.choice)
			local path = r[3]
			f.label:SetText(r[2])
			local g = f.control
			g:SetOptions(r[4], ns.Get(path))
			lastPaths[g] = path
			g.pwOnPick = function(v) ns.Set(path, v) end
			local wide = (g:GetWidth() or 0) > inner * 0.55
			local h
			if wide then
				-- Too wide beside its label: under it.
				g:ClearAllPoints()
				g:SetPoint("TOPLEFT", 0, -32)
				h = 66 + noteHeight(f, r[5], 0)
				f.note:ClearAllPoints()
				f.note:SetPoint("TOPLEFT", 0, -64)
			else
				g:ClearAllPoints()
				g:SetPoint("TOPRIGHT", 0, -6)
				f.note:ClearAllPoints()
				f.note:SetPoint("TOPLEFT", 0, -28)
				h = 38 + noteHeight(f, r[5], (g:GetWidth() or 0) + 12)
			end
			f:SetHeight(h)
			place(f, h)
		elseif kind == "field" then
			local f = take("field", makers.field)
			f.label:SetText(r[2])
			local b = f.control
			b.pwText:SetText(r[5] or "Apply")
			b:Fit()
			f.box:SetWidth(FIELD_W - (b:GetWidth() or 64) - 6)
			-- focus: the box takes the keyboard as it appears (type the name straight away).
			if r[6] and f.box.SetFocus and not (f.box.HasFocus and f.box:HasFocus()) then f.box:SetFocus() end
			b:SetScript("OnClick", function()
				if r[3](f.box:GetText()) then f.box:SetText("") f.box:ClearFocus() C.Render() end
			end)
			local h = 38 + noteHeight(f, r[4], FIELD_W + 12)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "action" then
			local f = take("action", makers.action)
			f.label:SetText(r[2])
			local b = f.control
			b.pwText:SetText(r[3])
			b:SetKind(r[6] or "default")
			b:Fit()
			b:SetScript("OnClick", function() r[4]() C.Render() end)
			local h = 38 + noteHeight(f, r[5], (b:GetWidth() or 64) + 12)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "dropdown" then
			local f = take("dropdown", makers.dropdown)
			local path = r[3]
			local get = type(path) == "table" and path.get or function() return ns.Get(path) end
			local set = type(path) == "table" and path.set or function(v) ns.Set(path, v) end
			f.label:SetText(r[2])
			local now = get()
			local known = false
			for _, o in ipairs(r[4]) do if o[2] == now then known = true end end
			-- A value no longer offered (an older setting) shows as the second choice: Default.
			f.control:SetOptions(r[4], known and now or (r[4][2] or r[4][1])[2])
			f.control.pwOnPick = function(v) set(v) end
			f.control:SetWidth(r[6] or 150)
			f.note:ClearAllPoints()
			f.note:SetPoint("TOPLEFT", 0, -28)
			local h = 38 + noteHeight(f, r[5], (r[6] or 150) + 12)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "slider" then
			local f = take("slider", makers.slider)
			local path, lo, hi, step, unit = r[3], r[4], r[5], r[6], r[7]
			f.label:SetText(r[2])
			f.note:SetText("")
			for _, s in pairs(f.sliders) do s:Hide() end
			local function show(v) f.value:SetText(unit == "percent" and ("%d%%"):format(v * 100 + 0.5) or tostring(v)) end
			local s = f.sliders[path]
			if not s then
				s = T.Slider(f, inner, lo, hi, step, function(v) ns.Set(path, v) show(v) end)
				s:SetPoint("TOPLEFT", 0, -32)
				f.sliders[path] = s
			end
			s:Show()
			s:SetQuietly(ns.Get(path) or lo)
			show(ns.Get(path) or lo)
			f:SetHeight(60)
			place(f, 60)
		elseif kind == "color" or kind == "accent" then
			local f = take("color", makers.color)
			local name = r[3]
			local isAccent = kind == "accent"
			f.label:SetText(isAccent and "Your accent" or r[2])
			local sw = f.swatch
			if not sw then
				sw = T.Swatch(f, function() return T.Color(f.pwName) end, function(h) f.pwSet(h) end, function() f.pwReset() end)
				sw:SetPoint("TOPRIGHT", 0, -9)
				f.swatch = sw
			end
			f.pwName = isAccent and "accent" or name
			if isAccent then
				f.pwSet = function(h) ns.Set("look.accentColor", h) ns.Set("look.accentMode", "custom") end
				f.pwReset = function() ns.Set("look.accentMode", "pathwise") end
				sw.pwSnapshot = function()
					local mode, color = ns.Get("look.accentMode"), ns.Get("look.accentColor")
					return function() ns.Set("look.accentColor", color) ns.Set("look.accentMode", mode) end
				end
			elseif name == "flair" then
				-- The trim: picking a color makes it Custom; right-click: back to gold.
				sw.pwSnapshot = function()
					local trim, own = ns.Get("look.trim"), ns.Get("look.colors")
					own = type(own) == "table" and own.flair or nil
					return function() T.SetColor("flair", own) ns.Set("look.trim", trim) end
				end
				f.pwSet = function(h) T.SetColor("flair", h) ns.Set("look.trim", "custom") end
				f.pwReset = function() T.SetColor("flair", nil) ns.Set("look.trim", "default") end
			else
				sw.pwSnapshot = nil
				f.pwSet = function(h) T.SetColor(name, h) end
				f.pwReset = function() T.SetColor(name, nil) end
			end
			sw:Refresh()
			f.hex:ClearAllPoints()
			f.hex:SetPoint("RIGHT", sw, "LEFT", -10, 0)
			f.hex:SetText(T.ToHex(T.Color(f.pwName)))
			f.own:ClearAllPoints()
			f.own:SetPoint("RIGHT", f.hex, "LEFT", -10, 0)
			local own = isAccent and ns.Get("look.accentMode") ~= "pathwise" or (not isAccent and T.IsOwnColor(name))
			f.own:SetText(own and (isAccent and (ns.Get("look.accentMode") == "class" and "CLASS" or "YOURS") or "YOURS") or "")
			local h = 38 + noteHeight(f, isAccent and "Click to pick any color on the wheel; right-click for the theme's own." or nil, 120)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "schemes" then
			local f = take("schemes", makers.schemes)
			for _, b in ipairs(f.cards) do b:Hide() end
			local per = math.max(1, math.floor((inner + 8) / 104))
			local now = ns.Get("look.scheme")
			for j, s in ipairs(T.SCHEMES) do
				local b = schemeCard(f, j, s, s.key == now and not ns.Get("look.colors"))
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", f, "TOPLEFT", ((j - 1) % per) * 104, -math.floor((j - 1) / per) * 66)
			end
			local h = math.ceil(#T.SCHEMES / per) * 66
			f:SetHeight(h)
			place(f, h, 6)
		elseif kind == "input" then
			local f = take("input", makers.input)
			f.hint:SetWidth(inner)
			f.hint:SetText(r[3] or "")
			local hintH = f.hint:GetStringHeight() or 14
			f.box:ClearAllPoints()
			f.box:SetPoint("TOPLEFT", 0, -(hintH + 8))
			f.box:SetText(r[5] or "")
			f.apply:SetScript("OnClick", function()
				if r[4](f.box:GetText()) then f.box:SetText("") f.box:ClearFocus() C.Render() end
			end)
			local h = hintH + 8 + 26
			f:SetHeight(h)
			place(f, h, 10)
		elseif kind == "keybind" then
			local f = take("keybind", makers.keybind)
			local o = r[3]
			f.label:SetText(r[2])
			f.pwGet, f.pwSet, f.pwRemove = o.get, o.set, o.remove
			local v = o.get()
			if not (f.box.HasFocus and f.box:HasFocus()) then f.box:SetText(ns.HealClicks.Label(v)) end
			T.Paint(f.box, (v == nil) and "muted" or "text")
			if r[5] and f.box.SetFocus then f.box:SetFocus() end
			local h = 38 + noteHeight(f, r[4], 190 + 6 + 24 + 12)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "capture" then
			local f = take("capture", makers.capture)
			f.label:SetText(r[2])
			local k = f.control
			k.pwOn, k.pwCancel = r[3], r[5]
			k:Listen()
			local h = 38 + noteHeight(f, r[4], 190 + 12)
			f:SetHeight(h)
			place(f, h)
		elseif kind == "copy" then
			local f = take("copy", makers.copy)
			f.label:SetText(r[2])
			f.pwText = r[3]
			f.box:SetText(r[3])
			local nh = noteHeight(f, r[4])
			f.box:ClearAllPoints()
			f.box:SetPoint("TOPLEFT", 0, -(28 + nh + 4))
			f.box:SetWidth(math.min(inner, 320))
			local h = 28 + nh + 4 + 26 + 12
			f:SetHeight(h)
			place(f, h)
		elseif kind == "item" then
			local b = take("item", makers.item)
			local card = r[3] or {}
			local name, link, quality, icon = itemFacts(r[2])
			b.pwCard, b.pwLink, b.pwChosen = card, link, card.chosen and true or false
			b.icon:SetTexture(icon or card.icon or QUESTION)
			b.corner:SetText(card.corner or "")
			T.TextColor(b.corner, card.cornerColor or "accent")
			local cw = (card.corner and card.corner ~= "") and ((b.corner:GetStringWidth() or 0) + 8) or 0
			local w = card.half and math.floor((inner - 6) / 2) or inner
			local room = w - (card.mark ~= nil and 80 or 58)
			b.name:SetWidth(math.max(40, room - cw))
			b.name:SetText(card.title or name or tostring(r[2]))
			local qc = card.titleColor and T.Color(card.titleColor) or qualityColor(quality)
			T.TextColor(b.name, qc)
			b.dot:SetVertexColor(qc[1], qc[2], qc[3], 1)
			local rc = (quality or 0) >= 2 and qualityColor(quality) or nil
			b.rim:SetColorTexture(rc and rc[1] or 0, rc and rc[2] or 0, rc and rc[3] or 0, 1)
			b.sub:SetWidth(math.max(40, room - 13))
			b.sub:SetText(card.sub or "")
			b.mark:SetShown(card.mark ~= nil)
			local mc = card.mark and T.Color("accent") or T.Color("muted")
			b.mark.pwIcon:SetVertexColor(mc[1], mc[2], mc[3], card.mark and 1 or 0.6)
			b.mark:SetScript("OnClick", function() if card.onMark then card.onMark() C.Render() end end)
			b:SetScript("OnClick", function(_, button)
				local modified = IsModifiedClick and ns.Readable(IsModifiedClick())
				if modified and button == "LeftButton" and HandleModifiedItemClick and link then pcall(HandleModifiedItemClick, link) return end
				if card.onClick then card.onClick(button) C.Render() end
			end)
			cardLook(b, false)
			b:SetAlpha(card.dim and 0.55 or 1)
			b:SetHeight(46)
			if card.half and half then
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", body, "TOPLEFT", w + 6, -half)
				half = nil
			else
				half = card.half and y + 6 or nil
				place(b, 46, 6)
			end
			b:SetWidth(w)
		elseif kind == "meter" then
			local f = take("meter", makers.meter)
			f.label:SetText(r[2])
			f.value:SetText(r[4] or "")
			f:SetHeight(28)
			place(f, 28, 10)
			local share = math.max(0, math.min(1, r[3] or 0))
			f.fill:SetWidth(math.max(1, inner * share))
			f.fill:SetShown(share > 0)
		elseif kind == "button" then
			local b = take("button", makers.button)
			b.pwText:SetText(r[2])
			b:SetKind(r[4] or "default")
			b:Fit()
			b:SetScript("OnClick", function() r[3]() C.Render() end)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -(y + 12))
			y = y + 12 + 26
		end
	end
	-- Taller than the window: it scrolls.
	body:SetHeight(math.max(1, y + 16))
	if scroll then
		local max = scroll:Range()
		if (scroll:GetVerticalScroll() or 0) > max then scroll:ScrollTo(max, true) end
		scroll.PlaceThumb()
	end
	C.PaintNav(false)
end

---------------------------------------------------------------------------
-- The nav: the chosen category is a tab joined to the page: it takes the
-- page's ground, the line between nav and page opens there, and its label
-- is brighter and bolder
---------------------------------------------------------------------------

function C.PaintNav(animate)
	if not nav then return end
	local at
	for i, b in ipairs(nav.items) do
		local on = b.key == current
		b.pwOn = on
		b.look(A.Get(b, "hover") or 0)
		if on then at = i end
	end
	if not at then return end
	local top = 10 + (at - 1) * 32
	nav.pick:ClearAllPoints()
	nav.pick:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, -top)
	nav.pick:SetPoint("TOPRIGHT", nav, "TOPRIGHT", 0, -top)
	-- Above the tab and below it: the nav's ground and its edge.
	local above, below = nav.parts[1], nav.parts[2]
	for _, part in ipairs(nav.parts) do part.ground:ClearAllPoints() part.edge:ClearAllPoints() end
	above.ground:SetPoint("TOPLEFT", nav, "TOPLEFT")
	above.ground:SetPoint("BOTTOMRIGHT", nav.pick, "TOPRIGHT")
	above.edge:SetPoint("TOPRIGHT", nav, "TOPRIGHT")
	above.edge:SetPoint("BOTTOMRIGHT", nav.pick, "TOPRIGHT")
	below.ground:SetPoint("TOPLEFT", nav.pick, "BOTTOMLEFT")
	below.ground:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, R - 1)
	below.edge:SetPoint("TOPRIGHT", nav.pick, "BOTTOMRIGHT")
	below.edge:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT")
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function build()
	if frame then return frame end
	frame = CreateFrame("Frame", ns.ID.global .. "Config", nil)
	frame:SetParent(UIParent)
	frame:SetSize(C.Size())
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	-- Pinned: it stays where it is.
	frame:SetScript("OnDragStart", function(self) if T.Movable("config.locked") then self:StartMoving() end end)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	T.Panel(frame)
	T.TrimLine(frame)
	if UISpecialFrames then table.insert(UISpecialFrames, ns.ID.global .. "Config") end

	local icon = T.Logo(frame, 22)
	icon:SetPoint("TOPLEFT", PAD, -15)
	ns.On("ACCENT_CHANGED", function() icon:Paint() end)
	local title = T.Text(frame, "wtitle", "flair")
	title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	title:SetJustifyV("MIDDLE")
	title:SetText(ns.ID.name)
	local version = T.Text(frame, "small", "muted")
	version:SetPoint("LEFT", title, "RIGHT", 10, -1)
	version:SetJustifyV("MIDDLE")
	version:SetText(ns.VERSION .. "  ·  leight_nn & florp   _nn")
	local close = T.IconButton(frame, "close", "Close", function() C.Hide() end)
	close:SetPoint("TOPRIGHT", -10, -12)
	local pin = T.PinButton(frame, "config.locked")
	pin:SetPoint("RIGHT", close, "LEFT", -2, 0)
	frame.pwPin = pin
	local move = T.Button(frame, "Move everything", "default", function()
		local on = not (ns.Movers and ns.Movers.IsActive())
		if ns.Movers then ns.Movers.All(on) end
		if on then C.Hide() end
	end)
	move:SetPoint("RIGHT", pin, "LEFT", -8, 0)
	frame.pwMove = move
	local headLine = frame:CreateTexture(nil, "BORDER")
	headLine:SetPoint("TOPLEFT", 1, -HEAD)
	headLine:SetPoint("TOPRIGHT", -1, -HEAD)
	headLine:SetHeight(1)
	T.NoSnap(headLine)
	T.Paint(headLine, "divider")

	-- The nav.
	nav = CreateFrame("Frame", nil, frame)
	nav:SetPoint("TOPLEFT", 1, -HEAD - 1)
	nav:SetPoint("BOTTOMLEFT", 1, 1)
	nav:SetWidth(NAV)
	-- The nav's ground and its edge against the page are drawn in two
	-- parts, above and below the selected tab, leaving a gap there: the
	-- window's own ground shows through, so the tab is the page itself.
	nav.parts = {}
	for i = 1, 2 do
		local g = nav:CreateTexture(nil, "BACKGROUND")
		T.Paint(g, "bg2")
		local e = nav:CreateTexture(nil, "BORDER")
		e:SetWidth(1)
		T.NoSnap(e)
		T.Paint(e, "border")
		nav.parts[i] = { ground = g, edge = e }
	end
	-- The nav's foot follows the window's round corner: a strip and a corner.
	nav.foot = nav:CreateTexture(nil, "BACKGROUND")
	nav.foot:SetPoint("BOTTOMLEFT", R - 1, 0)
	nav.foot:SetPoint("BOTTOMRIGHT", 0, 0)
	nav.foot:SetHeight(R - 1)
	T.Paint(nav.foot, "bg2")
	nav.corner = nav:CreateTexture(nil, "BACKGROUND")
	nav.corner:SetTexture(T.MEDIA .. "corner")
	nav.corner:SetTexCoord(0, 1, 1, 0)
	nav.corner:SetSize(R - 1, R - 1)
	nav.corner:SetPoint("BOTTOMLEFT")
	local function tintCorner() local c = T.Color("bg2") nav.corner:SetVertexColor(c[1], c[2], c[3], 1) end
	tintCorner()
	ns.On("ACCENT_CHANGED", tintCorner)
	nav.pick = CreateFrame("Frame", nil, nav) -- the gap (nothing drawn)
	nav.pick:SetHeight(32)
	nav.items = {}
	for i, c in ipairs(C.CATEGORIES) do
		local b = CreateFrame("Button", nil, nav)
		b:SetHeight(32)
		b:SetPoint("TOPLEFT", 0, -10 - (i - 1) * 32)
		b:SetPoint("TOPRIGHT", 0, -10 - (i - 1) * 32)
		b.key = c.key
		b.text = T.Text(b, "body", "text2")
		b.text:SetPoint("LEFT", PAD, 0)
		b.text:SetJustifyV("MIDDLE")
		b.text:SetText(c.name)
		b:SetFrameLevel((nav:GetFrameLevel() or 1) + 2)
		b.look = function(p)
			T.Font(b.text, b.pwOn and "window" or "body")
			if b.pwOn then T.Paint(b.text, "flair") else T.Blend(b.text, "text2", "text", p) end
		end
		b:SetScript("OnEnter", function(self) A.Hover(self, true, self.look) end)
		b:SetScript("OnLeave", function(self) A.Hover(self, false, self.look) end)
		b:SetScript("OnClick", function() C.Show(c.key) end)
		nav.items[i] = b
	end

	scroll, body = T.Scroll(frame, 64)
	scroll:SetPoint("TOPLEFT", NAV + PAD + 1, -HEAD - 14)
	scroll:SetPoint("BOTTOMRIGHT", -PAD - 8, PAD)
	body:SetSize(frame:GetWidth() - NAV - PAD * 2 - 14, 1)

	-- The grip: any size; the page lays itself out again as you drag.
	frame.pwGrip = T.Grip(frame, { minW = MIN_W, minH = MIN_H, maxW = MAX_W, maxH = MAX_H, lockPath = "config.locked",
		onSize = function() C.Render() end,
		onDone = function(w, h) ns.Set("config.width", w) ns.Set("config.height", h) end,
		onReset = function()
			ns.Set("config.width", W) ns.Set("config.height", H)
			frame:SetSize(W, H)
			C.Render()
		end })
	frame:SetScript("OnHide", function(self) A.Set(self, "alpha", 0) end)
	frame:Hide()
	return frame
end

function C.Show(key)
	build()
	local changed = key and key ~= current
	if changed then
		current = key
		scroll:ScrollTo(0, true)
	end
	if not frame:IsShown() then
		A.Set(frame, "alpha", 0)
		frame:SetAlpha(0)
		frame:Show()
		A.Fade(frame, 1, A.NORMAL)
	end
	C.Render()
	if changed then
		-- The new page fades in.
		A.Set(body, "alpha", 0)
		body:SetAlpha(0)
		A.Fade(body, 1, A.NORMAL)
		C.PaintNav(true)
	end
end
function C.Hide()
	if not (frame and frame:IsShown()) then return end
	A.Fade(frame, 0, A.FAST, function() if A.Get(frame, "alpha") == 0 then frame:Hide() end end)
end
function C.Toggle() if frame and frame:IsShown() then C.Hide() else C.Show() end end
function C.Frame() return frame end
-- The window's size as saved (within the grip's limits).
function C.Size()
	local function clamp(v, lo, hi, d) v = tonumber(v) or d return math.max(lo, math.min(hi, v)) end
	return clamp(ns.Get("config.width"), MIN_W, MAX_W, W), clamp(ns.Get("config.height"), MIN_H, MAX_H, H)
end
function C.Current() return current end

ns.On("SHOW_CONFIG", function() C.Toggle() end)
ns.On("SETTING_CHANGED", function(path)
	if not frame then return end
	-- Back to the defaults, or another profile: its size too.
	if path == "*" or path == "config.*" then frame:SetSize(C.Size()) end
	if not frame:IsShown() then return end
	if T.sliderHeld then C.waiting = true else C.Render() end
end)
function T.OnSliderDone()
	if C.waiting and frame and frame:IsShown() then C.waiting = nil C.Render() end
end
-- A font came late: the page is laid out again with its real sizes.
ns.On("FONTS_READY", function() if frame and frame:IsShown() then C.Render() end end)
ns.On("MOVE_MODE", function(on)
	if frame and frame.pwMove then
		frame.pwMove.pwText:SetText(on and "Done moving" or "Move everything")
		frame.pwMove:SetKind(on and "accent" or "default")
		frame.pwMove:Fit()
	end
end)

-- Listed in Pathwise's suite when Pathwise is installed.
ns.On("READY", function()
	local S = ns.Suite()
	if S and S.RegisterModule then
		S.RegisterModule({ key = ns.ID.key, name = ns.ID.name, accent = "accent",
			about = ns.ID.about, open = function() C.Show() end })
	end
end)

