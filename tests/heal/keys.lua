-- Pathwise Heal: hover keys (Healing/Clicks.lua, Heal.xml, the options page).

local h = ...
local test, eq, ok, fresh = h.test, h.eq, h.ok, h.fresh

local function priest(s)
	s.player.class = "PRIEST"
	s.units.player.class = "PRIEST"
end
local function frame(ns, unit)
	local b = CreateFrame("Button")
	ns.Heal.NewButton(b)
	ns.Heal.SetUnit(b, unit)
	return b
end

-- Heal.xml's secure snippets, as the game would run them: in their own
-- environment (no globals), on a frame handle.
local function snippet(name)
	local f = assert(io.open("Pathwise_Heal/Healing/Heal.xml", "r"))
	local xml = f:read("*a")
	f:close()
	local body = xml:match('name="' .. name .. '" type="string" value="(.-)"/>')
	assert(body, name .. " in Heal.xml")
	local fn = assert(loadstring(body))
	setfenv(fn, {})
	return fn, xml
end
local function handle(b)
	local h = { bound = {}, cleared = 0 }
	function h:GetAttribute(k) return b:GetAttribute(k) end
	function h:ClearBindings() self.cleared = self.cleared + 1 self.bound = {} end
	function h:SetBindingClick(priority, key, target, button)
		assert(priority == true and target == self, "a priority binding on this frame")
		self.bound[key] = button
	end
	return h
end
local function run(fn, self)
	-- A snippet sees `self`; give it as the chunk's first local.
	local env = getfenv(fn)
	env.self = self
	fn()
	env.self = nil
end

test("hover keys: a key and its spell become the frame's attributes; one cast per press", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	eq(b:GetAttribute("pw-key1"), nil, "empty until you set one")
	C.SetKey(1, "Q")
	eq(b:GetAttribute("pw-key1"), nil, "a key with nothing to cast binds nothing")
	C.SetKeySpell(1, "Flash Heal")
	eq(b:GetAttribute("pw-key1"), "Q")
	eq(b:GetAttribute("*type-pwkey1"), "spell")
	eq(b:GetAttribute("*spell-pwkey1"), "Flash Heal")
	eq(b:GetAttribute("*downbutton-pwkey1"), C.KEY_NONE, "the press does nothing, the release casts")
	C.SetKey(2, "SHIFT-E")
	C.SetKeySpell(2, C.Parse("target"))
	eq(b:GetAttribute("*type-pwkey2"), "target")
	eq(b:GetAttribute("type1"), "spell", "mouse clicks untouched")
	-- A key another slot had moves to the new one.
	C.SetKey(2, "Q")
	eq(b:GetAttribute("pw-key2"), "Q")
	eq(b:GetAttribute("pw-key1"), nil, "Q left slot 1")
	-- In a fight: after it.
	stub.combat = true
	C.SetKey(1, "F")
	C.SetKeySpell(3, "Renew")
	eq(b:GetAttribute("pw-key1"), nil, "not changed in combat")
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	eq(b:GetAttribute("pw-key1"), "F", "once combat ends")
	C.SetKeySpell(1, nil)
	eq(b:GetAttribute("pw-key1"), nil, "cleared")
	eq(b:GetAttribute("*type-pwkey1"), nil)
end)

test("hover keys: each spec has its own", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "player")
	C.SetSpec("holy")
	C.SetKey(1, "Q")
	C.SetKeySpell(1, "Renew")
	C.SetSpec("discipline")
	eq(C.Key(1), nil, "Discipline starts empty")
	eq(b:GetAttribute("pw-key1"), nil)
	C.SetKey(1, "Q")
	C.SetKeySpell(1, "Power Word: Shield")
	C.SetSpec("holy")
	local key, spell = C.Key(1)
	eq(key, "Q")
	eq(spell, "Renew", "Holy's key kept")
	eq(b:GetAttribute("*spell-pwkey1"), "Renew")
	C.SetSpec("discipline")
	eq(b:GetAttribute("*spell-pwkey1"), "Power Word: Shield")
end)

test("hover keys: entering a frame binds its keys to it, leaving clears them (secure snippets)", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "party1")
	C.SetKey(1, "Q") C.SetKeySpell(1, "Flash Heal")
	C.SetKey(4, "ALT-2") C.SetKeySpell(4, "Renew")
	C.SetKey(5, "R") -- no spell: not bound
	local enter, xml = snippet("_onenter")
	local leave = snippet("_onleave")
	ok(xml:find('inherits="SecureActionButtonTemplate, SecureHandlerEnterLeaveTemplate"', 1, true), "the frames run them securely")
	ok(xml:find("for i = 1, " .. C.MAX_KEYS .. " do", 1, true), "the snippet looks at every slot")
	local hd = handle(b)
	run(enter, hd)
	eq(hd.bound.Q, "pwkey1")
	eq(hd.bound["ALT-2"], "pwkey4")
	eq(hd.bound.R, nil)
	run(leave, hd)
	eq(next(hd.bound), nil, "leaving clears them")
end)

test("hover keys: a frame hidden under the mouse drops its keys, out of combat", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local b = CreateFrame("Button")
	local hooks = {}
	b.HookScript = function(self, k, fn) hooks[k] = hooks[k] or {} table.insert(hooks[k], fn) end
	ns.Heal.NewButton(b)
	ok(hooks.OnHide and #hooks.OnHide > 0, "an OnHide hook")
	local cleared = 0
	local was = _G.ClearOverrideBindings
	_G.ClearOverrideBindings = function(owner) if owner == b then cleared = cleared + 1 end end
	for _, fn in ipairs(hooks.OnHide) do fn(b) end
	eq(cleared, 1, "cleared on hide")
	stub.combat = true
	for _, fn in ipairs(hooks.OnHide) do fn(b) end
	eq(cleared, 1, "never in combat")
	stub.combat = false
	_G.ClearOverrideBindings = was
end)

test("hover keys: keys read and shown the game's way", function()
	local stub, ns = fresh(priest)
	local C = ns.HealClicks
	eq(C.Chord("LSHIFT"), nil, "a modifier alone waits for the key")
	eq(C.Chord("Q"), "Q")
	local was = _G.IsShiftKeyDown
	_G.IsShiftKeyDown = function() return true end
	_G.IsControlKeyDown = function() return true end
	eq(C.Chord("Q"), "CTRL-SHIFT-Q")
	_G.IsShiftKeyDown, _G.IsControlKeyDown = was, nil
	eq(C.KeyLabel("ALT-CTRL-SHIFT-Q"), "Alt + Ctrl + Shift + Q")
	eq(C.KeyLabel(nil), "")
end)

test("keybinds: Create a keybind, press a key, mouse button or the wheel, then give it a spell", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	ns.Config.Show("heal")
	local C = ns.HealClicks
	local mods = { alt = false, ctrl = false, shift = false }
	local was = { _G.IsAltKeyDown, _G.IsControlKeyDown, _G.IsShiftKeyDown }
	_G.IsAltKeyDown = function() return mods.alt end
	_G.IsControlKeyDown = function() return mods.ctrl end
	_G.IsShiftKeyDown = function() return mods.shift end
	local function hold(a, c, s) mods.alt, mods.ctrl, mods.shift = a or false, c or false, s or false end
	local function texts() return table.concat(stub.texts(), " | ") end
	local function capture()
		for _, f in ipairs(stub.frames) do
			local t = rawget(f, "text")
			if f.shown and f.parent and f.parent.shown and type(t) == "table" and t.text == "Press a button or key" and f.scripts.OnKeyDown then return f end
		end
	end
	local function boxOf(label)
		for _, f in ipairs(stub.frames) do
			local row = f.parent
			if f.kind == "EditBox" and f.shown and row and row.shown and rawget(row, "remove") and row.label:GetText() == label then return f, row end
		end
	end
	ok(texts():find("Keybinds", 1, true), texts())
	ok(not texts():find("Hover keys", 1, true), "one list for clicks and keys")
	ok(boxOf("Left click") and boxOf("Alt + Right click"), "the preset's clicks are in it")
	ok(not capture(), "not listening until you ask")

	-- A key, with Shift: a hover key. Nothing is saved until it has a spell.
	ok(stub.clickLabel("Create a keybind"))
	local k = capture()
	ok(k, "listening")
	k.scripts.OnKeyDown(k, "LSHIFT")
	ok(capture(), "Shift alone: still waiting")
	hold(false, false, true)
	k.scripts.OnKeyDown(k, "Q")
	hold()
	ok(not capture(), "done listening")
	local box = boxOf("Shift + Q")
	ok(box, "a row for Shift + Q")
	ok(texts():find("New: type its spell", 1, true), "marked new")
	eq(C.Key(1), nil, "not saved yet")
	box:SetText("Flash Heal")
	box.scripts.OnEnterPressed(box)
	eq(C.Key(1), "SHIFT-Q")
	eq(select(2, C.Key(1)), "Flash Heal")
	ok(boxOf("Shift + Q"), "in the list")
	ok(not texts():find("New: type its spell", 1, true), "no longer new")

	-- A mouse button clicked on the box, with Ctrl and Shift: the frame's own click.
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	hold(false, true, true)
	k.scripts.OnClick(k, "Button4")
	hold()
	box = boxOf("Ctrl + Shift + Mouse button 4")
	ok(box, "a row for Ctrl + Shift + Mouse button 4")
	box:SetText("Renew")
	box.scripts.OnEnterPressed(box)
	eq(C.Get("ctrl-shift-4"), "Renew")

	-- The wheel, with Alt: a hover key (the game binds the wheel like a key).
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	hold(true)
	k.scripts.OnMouseWheel(k, -1)
	hold()
	box = boxOf("Alt + Mouse wheel down")
	ok(box, "a row for Alt + Mouse wheel down")
	box:SetText("Power Word: Shield")
	box.scripts.OnEnterPressed(box)
	eq(C.Key(2), "ALT-MOUSEWHEELDOWN")
	eq(select(2, C.Key(2)), "Power Word: Shield")

	-- One already in your list: said so, and nothing new.
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	k.scripts.OnClick(k, "LeftButton")
	ok(texts():find("Left click is already in your list", 1, true), texts())
	ok(not texts():find("New: type its spell", 1, true))

	-- A new one left without a spell goes when you remove it; Escape and
	-- Cancel stop listening, changing nothing.
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	k.scripts.OnKeyDown(k, "E")
	local _, row = boxOf("E")
	row.remove.scripts.OnClick(row.remove)
	ok(not boxOf("E"), "gone")
	eq(C.Key(3), nil)
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	k.scripts.OnKeyDown(k, "ESCAPE")
	ok(not capture(), "Escape: not listening")
	ok(stub.clickLabel("Create a keybind"))
	ok(stub.clickLabel("Cancel"))
	ok(not capture(), "Cancel: not listening")

	-- A fight: the box stops listening (your keys move and cast again), and a
	-- new one waits for its end.
	ok(stub.clickLabel("Create a keybind"))
	ok(capture(), "listening")
	stub.fire("PLAYER_REGEN_DISABLED")
	stub.combat = true
	ok(not capture(), "a fight started: not listening")
	ok(texts():find("A fight started", 1, true), texts())
	ok(stub.clickLabel("Create a keybind"))
	ok(not capture(), "not in a fight")
	ok(texts():find("You're in a fight", 1, true), texts())
	stub.combat = false
	stub.fire("PLAYER_REGEN_ENABLED")
	ok(stub.clickLabel("Create a keybind"))
	ok(capture(), "after it: listening")
	ok(stub.clickLabel("Cancel"))

	-- Removing one from the list: a key, then a click.
	_, row = boxOf("Shift + Q")
	row.remove.scripts.OnClick(row.remove)
	eq(C.Key(1), nil)
	ok(not boxOf("Shift + Q"))
	_, row = boxOf("Ctrl + Shift + Mouse button 4")
	row.remove.scripts.OnClick(row.remove)
	eq(C.Get("ctrl-shift-4"), nil)
	ok(not boxOf("Ctrl + Shift + Mouse button 4"))

	-- Ten keys at most for a spec.
	for i = 1, C.MAX_KEYS do C.SetKeybind({ key = "F" .. i }, "Renew") end
	ok(stub.clickLabel("Create a keybind"))
	k = capture()
	k.scripts.OnKeyDown(k, "G")
	ok(texts():find("You have 10 keys", 1, true), texts())
	ok(not boxOf("G"))
	_G.IsAltKeyDown, _G.IsControlKeyDown, _G.IsShiftKeyDown = was[1], was[2], was[3]
end)

test("keybinds: the tooltip over a frame lists them for the modifiers you hold", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "party1")
	C.SetKeybind({ key = "SHIFT-Q" }, "Flash Heal")
	C.SetKeybind({ key = "MOUSEWHEELUP" }, "Renew")
	C.Set("ctrl-shift-4", "Power Word: Shield")
	local mods = { alt = false, ctrl = false, shift = false }
	local was = { _G.IsAltKeyDown, _G.IsControlKeyDown, _G.IsShiftKeyDown, GameTooltip.AddLine }
	_G.IsAltKeyDown = function() return mods.alt end
	_G.IsControlKeyDown = function() return mods.ctrl end
	_G.IsShiftKeyDown = function() return mods.shift end
	local lines
	function GameTooltip:AddLine(text) lines[#lines + 1] = { text } end
	local function shown()
		local out = {}
		for _, l in ipairs(lines) do out[#out + 1] = l[2] and (l[1] .. " = " .. l[2]) or l[1] end
		return table.concat(out, " | ")
	end
	local function draw() lines = {} stub.tooltipLines = lines end
	-- Nothing held: the plain clicks and keys, and a word about the rest.
	draw()
	ns.Heal.Tooltip(b)
	local t = shown()
	ok(t:find("Your keybinds", 1, true), t)
	ok(t:find("Left click = Flash Heal", 1, true), t)
	ok(t:find("Right click = Renew", 1, true), t)
	ok(t:find("Ctrl + Left click", 1, true) == nil and t:find("Left click = Target", 1, true) == nil, "not Ctrl's: " .. t)
	ok(t:find("Mouse wheel up = Renew", 1, true), "the wheel: " .. t)
	ok(t:find("Hold Shift, Ctrl or Alt for the rest.", 1, true), t)
	-- Shift pressed: drawn again with Shift's.
	mods.shift = true
	draw()
	stub.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
	t = shown()
	ok(t:find("With Shift", 1, true), t)
	ok(t:find("Left click = Greater Heal", 1, true), "the preset's Shift + left: " .. t)
	ok(t:find("Right click = Dispel Magic", 1, true), t)
	ok(t:find("Q = Flash Heal", 1, true), "Shift + Q, as Q: " .. t)
	ok(not t:find("Mouse wheel up", 1, true), t)
	-- Ctrl and Shift: the two-modifier click.
	mods.ctrl = true
	draw()
	stub.fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
	t = shown()
	ok(t:find("With Ctrl + Shift", 1, true), t)
	ok(t:find("Mouse button 4 = Power Word: Shield", 1, true), t)
	-- Alt: nothing bound there.
	mods.ctrl, mods.shift, mods.alt = false, false, true
	draw()
	stub.fire("MODIFIER_STATE_CHANGED", "LALT", 1)
	t = shown()
	ok(t:find("With Alt", 1, true) and t:find("Left click = Prayer of Healing", 1, true), t)
	-- Off in the options: just the unit.
	mods.alt = false
	ns.Set("heal.bindTips", false)
	draw()
	ns.Heal.Tooltip(b)
	eq(shown(), "", "no keybinds in the tooltip")
	_G.IsAltKeyDown, _G.IsControlKeyDown, _G.IsShiftKeyDown, GameTooltip.AddLine = was[1], was[2], was[3], was[4]
end)

test("trinkets: a click or a hover key uses your top or bottom trinket on them", function()
	local stub, ns = fresh(priest)
	ns.Set("heal.enabled", true)
	local C = ns.HealClicks
	local b = frame(ns, "party1")
	for _, typed in ipairs({ "trinket 1", "Trinket1", " top trinket ", "@trinket1", "TRINKET  1" }) do
		eq(C.Parse(typed), C.TRINKET1, typed)
	end
	eq(C.Parse("trinket 2"), C.TRINKET2)
	eq(C.Parse("bottom trinket"), C.TRINKET2)
	eq(C.Label(C.TRINKET1), "Trinket 1")
	eq(C.Label(C.TRINKET2), "Trinket 2")
	-- A click: the game's item action, by inventory slot (13 top, 14 bottom).
	C.Set("alt-2", C.Parse("trinket 1"))
	eq(b:GetAttribute("alt-type2"), "item")
	eq(b:GetAttribute("alt-item2"), "13")
	eq(b:GetAttribute("alt-spell2"), nil)
	-- Back to a spell: the item goes.
	C.Set("alt-2", "Renew")
	eq(b:GetAttribute("alt-type2"), "spell")
	eq(b:GetAttribute("alt-item2"), nil)
	-- A hover key.
	C.SetKey(1, "T")
	C.SetKeySpell(1, C.TRINKET2)
	eq(b:GetAttribute("pw-key1"), "T")
	eq(b:GetAttribute("*type-pwkey1"), "item")
	eq(b:GetAttribute("*item-pwkey1"), "14")
	eq(b:GetAttribute("*downbutton-pwkey1"), C.KEY_NONE, "one use per press")
	C.SetKeySpell(1, "Flash Heal")
	eq(b:GetAttribute("*item-pwkey1"), nil)
end)

test("trinkets: a worn trinket dropped on a box binds its slot; anything else is ignored", function()
	local stub, ns = fresh(priest)
	local C = ns.HealClicks
	stub.equipped[13], stub.equipped[14] = 111, 222
	local cursor
	_G.GetCursorInfo = function() if cursor then return "item", cursor, "item:" .. cursor end end
	_G.ClearCursor = function() cursor = nil end
	_G.GetInventoryItemID = function(_, slot) return stub.equipped[slot] end
	cursor = 222
	eq(C.FromCursor(), C.TRINKET2)
	eq(cursor, nil, "put back")
	cursor = 111
	eq(C.FromCursor(), C.TRINKET1)
	cursor = 999
	eq(C.FromCursor(), nil, "not a worn trinket")
	eq(cursor, 999, "left on the cursor")
	_G.GetCursorInfo, _G.ClearCursor, _G.GetInventoryItemID = nil, nil, nil
end)
