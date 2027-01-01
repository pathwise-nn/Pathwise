-- Click-casting on the healing frames: each mouse button (with or without
-- Shift, Ctrl or Alt) casts a spell you pick on the person you click, or
-- targets them, or opens their menu. Spells are kept by NAME, so the highest
-- rank you know is cast as you level, and whatever Forever's classes have
-- comes from your own spellbook. Bindings belong to the character. Hover keys
-- (keyboard keys that cast on the frame under your mouse) are further down,
-- kept per spec.
--
-- They are the secure unit button's own attributes ("shift-type1" = "spell",
-- "shift-spell1" = "Flash Heal"), set out of combat; they then work in combat.

local ADDON, ns = ...
local C = {}
ns.HealClicks = C

-- Every click a healing frame can tell apart: mouse buttons 1-5, alone or
-- with any of Alt, Ctrl and Shift. A combo is the secure button's own prefix
-- and button ("ctrl-shift-4" -> "ctrl-shift-type4"), its modifiers in the
-- order the game reads them (SecureTemplates.lua,
-- SecureButton_GetModifierPrefix: alt-ctrl-shift-). Grouped by modifier,
-- the way the options page lists the ones you use. The presets fill only
-- some; you add the rest with Create a keybind.
C.BUTTONS = { "Left click", "Right click", "Middle click", "Mouse button 4", "Mouse button 5" }
local MODS = { "", "shift-", "ctrl-", "alt-", "ctrl-shift-", "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-" }
local MOD_WORD = { alt = "Alt", ctrl = "Ctrl", shift = "Shift", meta = "Cmd" }
-- "alt-ctrl-" -> "Alt + Ctrl + "
local function modLabel(prefix)
	local out = ""
	for m in prefix:gmatch("(%a+)%-") do out = out .. (MOD_WORD[m] or m) .. " + " end
	return out
end
C.COMBOS = {}
local comboLabel = {}
for _, mod in ipairs(MODS) do
	for i, name in ipairs(C.BUTTONS) do
		local combo, label = mod .. i, modLabel(mod) .. name
		C.COMBOS[#C.COMBOS + 1] = { combo, label }
		comboLabel[combo] = label
	end
end
function C.ComboLabel(combo) return comboLabel[combo] end
C.TARGET, C.MENU = "@target", "@menu"
-- Your worn trinkets, by slot (13 the top one, 14 the bottom one in the
-- character pane): used on whoever you click, as a secure "item" action
-- with item = "13" (SecureTemplates.lua -> SecureCmdItemParse ->
-- UseInventoryItem(13, unit)). Whatever trinket is in the slot is used, so
-- swapping trinkets needs no change. An empty slot or a trinket with no use
-- does nothing useful (not checked in game).
C.TRINKET1, C.TRINKET2 = "@trinket1", "@trinket2"
C.TRINKET_SLOT = { [C.TRINKET1] = 13, [C.TRINKET2] = 14 }

-- Presets by spec: what each click casts, as lists tried in order (the first
-- spell your spellbook knows is used). One layout for every spec:
--   left quick heal, right HoT or instant, middle shield or protection,
--   shift+left big heal, shift+right first cleanse, ctrl+left target,
--   ctrl+right menu, alt+left group heal, alt+right second cleanse,
--   buttons 4 and 5 the spec's own spells.
-- Classic's spell names, plus what Forever adds (Penance, Prayer of Mending,
-- Divine Grace, Riptide, Wild Growth, Oath of Light, Light's Vigil). Every
-- name is a spell in the live client's own tables (SpellName,
-- 1.60.1.71619), and each new one is given to its class there
-- (SkillLineAbility; Binding Heal is given to none, so it is only a second
-- choice). A name the game doesn't know is simply skipped, so a wrong one never casts anything; a talent you have
-- not learned leaves its click empty until you learn it (C.Refresh).
local T_, M_ = "@target", "@menu"
C.SPECS = {
	PRIEST = {
		{ key = "holy", label = "Holy", tree = 2, binds = {
			["1"] = { "Flash Heal", "Heal", "Lesser Heal" }, ["2"] = { "Renew" }, ["3"] = { "Power Word: Shield" },
			["shift-1"] = { "Greater Heal", "Heal", "Lesser Heal" }, ["shift-2"] = { "Dispel Magic" },
			["ctrl-1"] = { T_ }, ["ctrl-2"] = { M_ },
			["alt-1"] = { "Prayer of Healing" }, ["alt-2"] = { "Abolish Disease", "Cure Disease" },
			["4"] = { "Prayer of Mending" }, ["5"] = { "Divine Grace", "Binding Heal" } } },
		{ key = "discipline", label = "Discipline", tree = 1, binds = {
			["1"] = { "Flash Heal", "Heal", "Lesser Heal" }, ["2"] = { "Power Word: Shield" }, ["3"] = { "Renew" },
			["shift-1"] = { "Greater Heal", "Heal", "Lesser Heal" }, ["shift-2"] = { "Dispel Magic" },
			["ctrl-1"] = { T_ }, ["ctrl-2"] = { M_ },
			["alt-1"] = { "Prayer of Healing" }, ["alt-2"] = { "Abolish Disease", "Cure Disease" },
			["4"] = { "Penance" }, ["5"] = { "Divine Grace", "Binding Heal" } } },
	},
	DRUID = {
		{ key = "restoration", label = "Restoration", tree = 3, binds = {
			["1"] = { "Regrowth", "Healing Touch" }, ["2"] = { "Rejuvenation" }, ["3"] = { "Swiftmend" },
			["shift-1"] = { "Healing Touch" }, ["shift-2"] = { "Remove Curse" },
			["ctrl-1"] = { T_ }, ["ctrl-2"] = { M_ },
			["alt-1"] = { "Wild Growth" }, ["alt-2"] = { "Abolish Poison", "Cure Poison" },
			["4"] = { "Innervate" }, ["5"] = { "Rebirth" } } },
	},
	SHAMAN = {
		{ key = "restoration", label = "Restoration", tree = 3, binds = {
			["1"] = { "Lesser Healing Wave", "Healing Wave" }, ["2"] = { "Riptide" },
			["shift-1"] = { "Healing Wave" }, ["shift-2"] = { "Cure Poison" },
			["ctrl-1"] = { T_ }, ["ctrl-2"] = { M_ },
			["alt-1"] = { "Chain Heal" }, ["alt-2"] = { "Cure Disease" },
			["5"] = { "Ancestral Spirit" } } },
	},
	PALADIN = {
		{ key = "holy", label = "Holy", tree = 1, binds = {
			["1"] = { "Flash of Light", "Holy Light" }, ["2"] = { "Holy Shock" }, ["3"] = { "Blessing of Protection" },
			["shift-1"] = { "Holy Light" }, ["shift-2"] = { "Cleanse", "Purify" }, ["shift-3"] = { "Light's Vigil" },
			["ctrl-1"] = { T_ }, ["ctrl-2"] = { M_ },
			["alt-1"] = { "Oath of Light" }, ["alt-2"] = { "Blessing of Freedom" },
			["4"] = { "Lay on Hands" }, ["5"] = { "Redemption" } } },
	},
	-- The other classes heal no one, but the frames still target and open
	-- menus; a mage can lift curses.
	MAGE = { { key = "support", label = "Support", binds = { ["1"] = { T_ }, ["2"] = { M_ }, ["shift-2"] = { "Remove Lesser Curse" } } } },
}
local SUPPORT = { { key = "support", label = "Support", binds = { ["1"] = { T_ }, ["2"] = { M_ } } } }

-- Where a spell comes from, for the options page (the client's own tables).
C.NOTES = {
	["Penance"] = "Discipline talent (21 points), new in Forever",
	["Prayer of Mending"] = "Holy talent, new in Forever",
	["Divine Grace"] = "every Priest from level 10, new in Forever: an instant heal for someone low on health, not yourself",
	["Swiftmend"] = "Restoration talent",
	["Wild Growth"] = "Restoration talent, new in Forever",
	["Riptide"] = "Restoration, new in Forever",
	["Holy Shock"] = "Holy talent",
	["Oath of Light"] = "Holy, new in Forever",
	["Light's Vigil"] = "every Paladin from level 40, new in Forever: your next Holy Shock on them heals their party too",
}

local function inCombat() return InCombatLockdown and InCombatLockdown() end
local function playerClass()
	local _, class = UnitClass("player")
	return ns.Readable(class)
end

function C.Data()
	local d = ns.CharData("heal")
	d.binds = type(d.binds) == "table" and d.binds or {}
	d.auto = type(d.auto) == "table" and d.auto or {} -- combo -> the spell a preset put there
	d.cleared = type(d.cleared) == "table" and d.cleared or {} -- combos you emptied yourself
	return d
end
function C.Store() return C.Data().binds end

-- Do you know this spell? (Its name resolves in your spellbook.) nil: can't tell.
function C.Known(name)
	if C_Spell and C_Spell.GetSpellInfo then
		local ok, info = pcall(C_Spell.GetSpellInfo, name)
		if ok then return info ~= nil end
	end
	if GetSpellInfo then
		local ok, n = pcall(GetSpellInfo, name)
		if ok then return n ~= nil end
	end
	return nil
end

-- Your class's specs (healers: their healing specs; others: Support).
function C.Specs(class)
	return C.SPECS[class or playerClass() or ""] or SUPPORT
end

-- The talent tree with the most points (C_SpecializationInfo), or nil.
local function talentTree()
	local Sp = C_SpecializationInfo
	if not (Sp and Sp.GetSpecializationInfo) then return nil end
	local best, bestPoints
	for i = 1, 3 do
		local ok, _, _, _, _, _, _, points = pcall(Sp.GetSpecializationInfo, i)
		points = ok and ns.Readable(points)
		if type(points) == "number" and points > 0 and (not bestPoints or points > bestPoints) then best, bestPoints = i, points end
	end
	return best
end

-- The spec whose preset you use: the one you chose, else your talents' (a
-- non-healing tree, or no talents yet: the class's first healing spec).
-- -> spec, "chosen" | "auto"
function C.Spec()
	local specs, chosen = C.Specs(), C.Data().spec
	for _, s in ipairs(specs) do if s.key == chosen then return s, "chosen" end end
	local tree = talentTree()
	for _, s in ipairs(specs) do if tree and s.tree == tree then return s, "auto" end end
	return specs[1], "auto"
end
function C.SetSpec(key)
	C.Data().spec = key ~= "auto" and key or nil
	C.Refresh()
	ns.Fire("SETTING_CHANGED", "heal.binds")
end

-- The preset's choice for a combo now: the first spell of its list you know.
local function pick(list)
	for _, name in ipairs(list or {}) do
		if name == T_ or name == M_ then return name end
		if C.Known(name) ~= false then return name end
	end
	return nil
end

-- Brings the preset up to date without touching your own choices: a combo
-- still holding what a preset put there (or empty, and not emptied by you)
-- takes the preset's current pick. So a spell learned later (a talent, a
-- higher heal) fills in by itself, and a new spec swaps its spells in.
function C.Refresh()
	if inCombat() then C.pending = true return end
	local d = C.Data()
	local binds = C.Spec().binds
	for _, c in ipairs(C.COMBOS) do
		local combo = c[1]
		local now = d.binds[combo]
		local mine = now ~= nil and now ~= d.auto[combo]
		if not mine and not (now == nil and d.cleared[combo]) then
			local want = pick(binds[combo])
			d.binds[combo] = want
			d.auto[combo] = want
		end
	end
	C.ApplyAll()
end

-- The spec's preset in every combo (`replace`: your own choices too).
function C.Defaults(replace)
	local d = C.Data()
	if replace then
		for k in pairs(d.binds) do d.binds[k] = nil end
		for k in pairs(d.auto) do d.auto[k] = nil end
		for k in pairs(d.cleared) do d.cleared[k] = nil end
	end
	C.Refresh()
end

function C.Get(combo) return C.Store()[combo] end

-- A spell at one rank, the way the game casts it: "Lesser Heal(Rank 1)"
-- (no space before the bracket). A bare name casts your highest rank.
function C.Ranked(name, rank)
	rank = tonumber(rank)
	if not rank then return name end
	return name .. "(Rank " .. rank .. ")"
end

-- The binding boxes' tooltip: a title, then lines.
C.TIP = {
	"Spell ranks",
	"A spell's name alone casts your highest rank, and moves up as you learn new ones.",
	"For a lower rank, add it: Lesser Heal [Rank 1], Lesser Heal (Rank 1) or Lesser Heal r1.",
	"Or drag that rank from your spellbook onto the box (tick Show all spell ranks in the spellbook to see them).",
	"Trinket 1 or Trinket 2 uses your top or bottom trinket on them; or drag a worn trinket from your character pane.",
}

-- "Heal (Rank 2)", "Heal [rank 2]", "Heal(2)", "Heal rank 2", "Heal r2" ->
-- "Heal(Rank 2)"; anything else is left as typed.
local function rankForm(text)
	local name, n = text:match("^(.-)%s*[%(%[]%s*[Rr][Aa][Nn][Kk]%s*(%d+)%s*[%)%]]$")
	if not name then name, n = text:match("^(.-)%s*[%(%[]%s*[Rr]?%s*(%d+)%s*[%)%]]$") end
	if not name then name, n = text:match("^(.-)%s+[Rr][Aa][Nn][Kk]%s*(%d+)$") end
	if not name then name, n = text:match("^(.-)%s+[Rr](%d+)$") end
	if name and name ~= "" then return C.Ranked(name, n) end
	return text
end

-- Typed text -> a binding: "" / "nothing" clears, "target" / "menu",
-- "trinket 1" / "trinket 2" (or "top trinket", "bottom trinket"), else a
-- spell (with a rank if you give one).
local TRINKET_WORDS = {
	["trinket1"] = C.TRINKET1, ["trinket 1"] = C.TRINKET1, ["@trinket1"] = C.TRINKET1, ["top trinket"] = C.TRINKET1, ["trinket top"] = C.TRINKET1,
	["trinket2"] = C.TRINKET2, ["trinket 2"] = C.TRINKET2, ["@trinket2"] = C.TRINKET2, ["bottom trinket"] = C.TRINKET2, ["trinket bottom"] = C.TRINKET2,
}
function C.Parse(text)
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local low = text:lower()
	if low == "" or low == "nothing" or low == "none" then return nil end
	if low == "target" or low == "@target" then return C.TARGET end
	if low == "menu" or low == "@menu" then return C.MENU end
	local trinket = TRINKET_WORDS[low:gsub("%s+", " ")]
	if trinket then return trinket end
	return rankForm(text)
end
function C.Label(v)
	if v == nil then return "" end
	if v == C.TARGET then return "Target" end
	if v == C.MENU then return "Menu" end
	if v == C.TRINKET1 then return "Trinket 1" end
	if v == C.TRINKET2 then return "Trinket 2" end
	return v
end

-- One binding as a secure button's attributes: type, spell and item for
-- one button ("shift-" .. "1", or "*" .. "pwkey3").
local function setAction(b, prefix, button, v)
	local typeKey, spellKey, itemKey = prefix .. "type" .. button, prefix .. "spell" .. button, prefix .. "item" .. button
	local tType, tSpell, tItem
	if v == C.TARGET then tType = "target"
	elseif v == C.MENU then tType = "togglemenu"
	elseif C.TRINKET_SLOT[v] then tType, tItem = "item", tostring(C.TRINKET_SLOT[v])
	elseif type(v) == "string" then tType, tSpell = "spell", v end
	b:SetAttribute(typeKey, tType)
	b:SetAttribute(spellKey, tSpell)
	b:SetAttribute(itemKey, tItem)
end

function C.Set(combo, value)
	local d = C.Data()
	d.binds[combo] = value
	d.auto[combo] = nil
	d.cleared[combo] = value == nil or nil
	C.ApplyAll()
	ns.Fire("SETTING_CHANGED", "heal.binds")
end

---------------------------------------------------------------------------
-- Profiles: named sets of clicks, hover keys and spec (PvE, PvP, Raid...),
-- per character, swapped from the options page or /pwheal profile <name>
-- (a macro works too). A new profile starts empty: every click cleared, no
-- hover keys, so the preset fills nothing in until you ask for it (Use the
-- preset). The character's first set is "Default".
--
-- The active profile's set stays where the rest of this file reads it
-- (C.Data().binds, .auto, .cleared, .keys, .spec); the others wait in
-- C.Data().profiles[name]. A switch moves the active set into profiles and
-- the chosen one out, so no table is ever in both places (saved variables
-- would write it twice, and the two copies would part on the next login).
-- In a fight the frames keep the old clicks until it ends (attributes can't
-- change in combat); the options page shows the new ones at once.
---------------------------------------------------------------------------

C.DEFAULT_PROFILE = "Default"
C.MAX_NAME = 24
local FIELDS = { "binds", "auto", "cleared", "keys", "spec" }

local function stored()
	local d = C.Data()
	d.profiles = type(d.profiles) == "table" and d.profiles or {}
	return d.profiles, d
end

-- The active profile's name.
function C.Profile()
	local d = C.Data()
	return type(d.profile) == "string" and d.profile or C.DEFAULT_PROFILE
end

-- Every profile's name, the active one too, in alphabetical order.
function C.Profiles()
	local active = C.Profile()
	local list = { active }
	for name, p in pairs(stored()) do
		if type(name) == "string" and type(p) == "table" and name ~= active then list[#list + 1] = name end
	end
	table.sort(list, function(a, b) return a:lower() < b:lower() end)
	return list
end

-- A profile's name as stored, found whatever its capitals; or nil.
function C.FindProfile(name)
	if type(name) ~= "string" then return nil end
	local low = name:lower()
	for _, n in ipairs(C.Profiles()) do if n:lower() == low then return n end end
	return nil
end

-- Typed text -> a profile name: trimmed, one space between words, no
-- escape codes, at most C.MAX_NAME letters. nil when nothing is left.
function C.ProfileName(text)
	local name = tostring(text or ""):gsub("|", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if #name > C.MAX_NAME then name = name:sub(1, C.MAX_NAME):gsub(" $", "") end
	return name ~= "" and name or nil
end

-- The active set out to profiles, under its name.
local function stash(d)
	local p = {}
	for _, f in ipairs(FIELDS) do p[f] = d[f] d[f] = nil end
	stored()[C.Profile()] = p
end

-- A stored set in as the active one.
local function unstash(d, name)
	local list = stored()
	local p = type(list[name]) == "table" and list[name] or {}
	list[name] = nil
	for _, f in ipairs(FIELDS) do d[f] = p[f] end
	d.profile = name
end

local function switched(name)
	-- A keybind half made (or a note about one) belongs to the old profile.
	C.capturing, C.newBind, C.bindNote, C.focusBind = nil, nil, nil, nil
	C.Refresh() -- the preset's spells learned since, in what it filled; then the attributes
	ns.Fire("SETTING_CHANGED", "heal.binds")
	ns.Fire("HEAL_PROFILE", name)
	if inCombat() then ns.Print(("profile %s: your clicks change when this fight ends."):format(name)) end
end

-- Switch to a profile (any capitals). -> true when it is the active one now.
function C.UseProfile(name)
	name = C.FindProfile(name)
	if not name then return false end
	if name == C.Profile() then return true end
	local d = C.Data()
	stash(d)
	unstash(d, name)
	switched(name)
	return true
end

-- A new, empty profile, switched to. -> true when made (false, with a line
-- in chat, for no name or one already taken).
function C.NewProfile(text)
	local name = C.ProfileName(text)
	if not name then ns.Print("give the profile a name first.") return false end
	local taken = C.FindProfile(name)
	if taken then ns.Print(("there's already a profile named %s."):format(taken)) return false end
	local d = C.Data()
	stash(d)
	local cleared = {}
	for _, c in ipairs(C.COMBOS) do cleared[c[1]] = true end
	stored()[name] = { binds = {}, auto = {}, cleared = cleared, keys = {} }
	unstash(d, name)
	switched(name)
	return true
end

-- Delete a profile; the last one can't go. Deleting the active one switches
-- to the first of the others. -> true when deleted.
function C.DeleteProfile(name)
	name = C.FindProfile(name)
	local all = C.Profiles()
	if not name or #all < 2 then return false end
	if name == C.Profile() then
		for _, other in ipairs(all) do
			if other ~= name then C.UseProfile(other) break end
		end
	end
	stored()[name] = nil
	ns.Fire("SETTING_CHANGED", "heal.binds")
	return true
end

-- /pwheal profile <name>: switch (a macro works too); alone: the list.
ns.Commands = ns.Commands or {}
ns.Commands.profile = function(rest)
	local want = C.ProfileName(rest)
	if want then
		if C.UseProfile(want) then ns.Print(("profile: %s."):format(C.Profile()))
		else ns.Print(("no profile named %s. Yours: %s."):format(want, table.concat(C.Profiles(), ", "))) end
		return
	end
	ns.Print(("profile: %s. Yours: %s. Switch with /pwheal profile <name>."):format(C.Profile(), table.concat(C.Profiles(), ", ")))
end

---------------------------------------------------------------------------
-- Hover keys: a keyboard key (with Shift, Ctrl or Alt if you like) that
-- casts a spell on whoever your mouse is over, like Clique or HealBot. Your
-- own, empty until you set them, and kept per spec (Holy and Discipline each
-- have their own). While your mouse is over a healing frame they take the
-- place of what the key does elsewhere (an action bar key, say).
--
-- How: each frame carries "pw-key1".."pw-key10" (the keys) and
-- "*type-pwkey1" / "*spell-pwkey1" (what they cast; "*" whatever modifiers
-- are down, the key itself names them). Heal.xml's secure _onenter snippet
-- binds each key to a click of "pwkeyN" on that frame (SetBindingClick,
-- Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua) and _onleave
-- clears them, so it works in a fight too. A secure unit button acts on both
-- the press and the release (SecureUnitButton_OnClick), so the press is sent
-- to a button that does nothing ("*downbutton-pwkeyN"): one cast per key.
---------------------------------------------------------------------------

C.MAX_KEYS = 10
C.KEY_NONE = "pwnone"

-- This spec's keys: slot -> { key = "SHIFT-Q", spell = "Flash Heal" }.
function C.KeyStore(specKey)
	local d = C.Data()
	d.keys = type(d.keys) == "table" and d.keys or {}
	specKey = specKey or C.Spec().key
	d.keys[specKey] = type(d.keys[specKey]) == "table" and d.keys[specKey] or {}
	return d.keys[specKey]
end
-- -> key, spell (either may be nil)
function C.Key(slot)
	local k = C.KeyStore()[slot]
	if type(k) ~= "table" then return nil, nil end
	return k.key, k.spell
end
local function slotOf(slot)
	local store = C.KeyStore()
	store[slot] = type(store[slot]) == "table" and store[slot] or {}
	return store[slot], store
end
local function keysChanged() C.ApplyAll() ns.Fire("SETTING_CHANGED", "heal.keys") end
-- A key for a slot (nil clears it); a key another slot had moves here.
function C.SetKey(slot, key)
	local s, store = slotOf(slot)
	if key then
		for i, other in pairs(store) do if i ~= slot and type(other) == "table" and other.key == key then other.key = nil end end
	end
	s.key = key
	keysChanged()
end
-- What a slot's key casts: a spell, C.TARGET, C.MENU, C.TRINKET1/2 or nil.
function C.SetKeySpell(slot, value)
	slotOf(slot).spell = value
	keysChanged()
end

-- "ALT-CTRL-Q" -> { alt = true, ctrl = true }, "Q"
local CHORD_MOD = { ALT = "alt", CTRL = "ctrl", SHIFT = "shift", META = "meta" }
local function splitChord(chord)
	local mods, base = {}, chord
	while true do
		local m, rest = base:match("^(%u+)%-(.+)$")
		if not (m and CHORD_MOD[m]) then break end
		mods[CHORD_MOD[m]] = true
		base = rest
	end
	return mods, base
end
local BASE_WORD = { MOUSEWHEELUP = "Mouse wheel up", MOUSEWHEELDOWN = "Mouse wheel down" }

-- "SHIFT-Q" -> "Shift + Q", "CTRL-MOUSEWHEELUP" -> "Ctrl + Mouse wheel up";
-- a key's own name in the game's words when it has them (Num Pad 1).
function C.KeyLabel(key)
	if type(key) ~= "string" or key == "" then return "" end
	local mods, base = splitChord(key)
	local prefix = ""
	for _, m in ipairs({ "alt", "ctrl", "shift", "meta" }) do if mods[m] then prefix = prefix .. MOD_WORD[m] .. " + " end end
	local n = tonumber(base:match("^BUTTON(%d+)$"))
	local word = BASE_WORD[base] or (n and (C.BUTTONS[n] or ("Mouse button " .. n)))
	if not word and GetBindingText then
		local ok, t = pcall(GetBindingText, base)
		if ok and type(t) == "string" and t ~= "" then word = t end
	end
	return prefix .. (word or base)
end

-- A key pressed while a key box listens -> the binding the game wants
-- ("ALT-CTRL-SHIFT-Q"), or nil for a modifier on its own (wait for the rest).
local MODIFIER = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }
function C.Chord(key)
	if type(key) ~= "string" or key == "" or MODIFIER[key] then return nil end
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

---------------------------------------------------------------------------
-- Keybinds: the options page's one list of both, the way the game's own
-- Key Bindings work. Create a keybind, press what you want (a mouse button
-- on the box, the mouse wheel, or a key; with Alt, Ctrl or Shift if you
-- like), then give it a spell. Mouse buttons 1-5 become the frame's own
-- clicks (C.Set); anything else (keys, the wheel, buttons 6 and up) a
-- hover key (C.MAX_KEYS of them, kept per spec). Nothing is saved until it
-- has a spell.
---------------------------------------------------------------------------

-- A chord ("SHIFT-BUTTON4", "CTRL-Q", "MOUSEWHEELUP") -> "click", combo
-- for mouse buttons 1-5, else "key", chord.
function C.FromChord(chord)
	if type(chord) ~= "string" or chord == "" then return nil end
	local mods, base = splitChord(chord)
	local n = tonumber(base:match("^BUTTON(%d+)$"))
	if n and C.BUTTONS[n] and not mods.meta then
		return "click", (mods.alt and "alt-" or "") .. (mods.ctrl and "ctrl-" or "") .. (mods.shift and "shift-" or "") .. n
	end
	return "key", chord
end

local function freeSlot()
	for i = 1, C.MAX_KEYS do
		if not C.Key(i) then return i end
	end
end

-- Your keybinds, for the options page: clicks (grouped by modifier), then
-- keys. Each { id, label, combo = } or { id, label, slot = , key = }.
function C.Keybinds()
	local out, store = {}, C.Store()
	for _, c in ipairs(C.COMBOS) do
		if store[c[1]] ~= nil then out[#out + 1] = { id = "c:" .. c[1], label = c[2], combo = c[1] } end
	end
	for i = 1, C.MAX_KEYS do
		local key = C.Key(i)
		if key then out[#out + 1] = { id = "k:" .. key, label = C.KeyLabel(key), slot = i, key = key } end
	end
	return out
end

-- What a keybind casts now.
function C.KeybindGet(kb)
	if kb.combo then return C.Get(kb.combo) end
	if kb.slot then return select(2, C.Key(kb.slot)) end
end

-- A chord pressed in Create a keybind ->
--   "new", kb: not in your list yet (saved once it has a spell: C.AddKeybind)
--   "exists", kb: already in your list
--   "full": every hover key is in use
function C.Capture(chord)
	local kind, v = C.FromChord(chord)
	if kind == "click" then
		local kb = { id = "c:" .. v, label = C.ComboLabel(v), combo = v }
		return C.Store()[v] ~= nil and "exists" or "new", kb
	elseif kind == "key" then
		for i = 1, C.MAX_KEYS do
			if C.Key(i) == v then return "exists", { id = "k:" .. v, label = C.KeyLabel(v), slot = i, key = v } end
		end
		if not freeSlot() then return "full" end
		return "new", { id = "k:" .. v, label = C.KeyLabel(v), key = v }
	end
end

-- Sets a keybind's spell; a new one is saved with it. nil value: a new one
-- stays unsaved; one in your list is removed. -> true when saved.
function C.SetKeybind(kb, value)
	if kb.combo then
		C.Set(kb.combo, value)
		return value ~= nil
	end
	if not kb.slot then
		if value == nil then return false end
		kb.slot = freeSlot()
		if not kb.slot then return false end
		local s = slotOf(kb.slot)
		s.key, s.spell = kb.key, value
		keysChanged()
		return true
	end
	if value == nil then return C.RemoveKeybind(kb) and false end
	C.SetKeySpell(kb.slot, value)
	return true
end

-- Takes a keybind out of your list.
function C.RemoveKeybind(kb)
	if kb.combo then
		C.Set(kb.combo, nil)
	elseif kb.slot then
		C.KeyStore()[kb.slot] = nil
		keysChanged()
	end
	return true
end

---------------------------------------------------------------------------
-- The tooltip over a healing frame (Heal.lua): what each keybind does with
-- the modifiers you hold now, so you can check which button is which. Hold
-- nothing for the plain ones, Shift for Shift's, and so on.
---------------------------------------------------------------------------

-- The modifiers held now, as a combo's prefix ("alt-ctrl-shift-" order).
function C.HeldPrefix()
	return ((IsAltKeyDown and IsAltKeyDown()) and "alt-" or "")
		.. ((IsControlKeyDown and IsControlKeyDown()) and "ctrl-" or "")
		.. ((IsShiftKeyDown and IsShiftKeyDown()) and "shift-" or "")
end

-- -> title, { { "Left click", "Flash Heal" }, ... }, others (true when
-- other modifiers have keybinds too). Clicks first, then keys and the wheel.
function C.TipLines(prefix)
	prefix = prefix or C.HeldPrefix()
	local lines, others, store = {}, false, C.Store()
	for _, c in ipairs(C.COMBOS) do
		local v = store[c[1]]
		if v ~= nil then
			local p, n = c[1]:match("^(.-)(%d)$")
			if p == prefix then lines[#lines + 1] = { C.BUTTONS[tonumber(n)], C.Label(v) } else others = true end
		end
	end
	for i = 1, C.MAX_KEYS do
		local key, v = C.Key(i)
		if key and v ~= nil then
			local mods, base = splitChord(key)
			local p = (mods.alt and "alt-" or "") .. (mods.ctrl and "ctrl-" or "") .. (mods.shift and "shift-" or "")
			if p == prefix and not mods.meta then lines[#lines + 1] = { C.KeyLabel(base), C.Label(v) } else others = true end
		end
	end
	local title = prefix == "" and "Your keybinds" or ("With " .. (modLabel(prefix):gsub(" %+ $", "")))
	return title, lines, others
end

-- Adds them under the unit's tooltip.
function C.AddTip(tip)
	local prefix = C.HeldPrefix()
	local title, lines, others = C.TipLines(prefix)
	if #lines == 0 and not others then return end
	tip:AddLine(" ")
	tip:AddLine(title, 1, 0.82, 0)
	if #lines == 0 then tip:AddLine("Nothing set", 0.6, 0.6, 0.6) end
	for _, l in ipairs(lines) do tip:AddDoubleLine(l[1], l[2], 0.75, 0.75, 0.75, 1, 1, 1) end
	if prefix == "" and others then tip:AddLine("Hold Shift, Ctrl or Alt for the rest.", 0.6, 0.6, 0.6, true) end
end

-- One frame's hover-key attributes.
local function applyKeys(b)
	for i = 1, C.MAX_KEYS do
		local key, v = C.Key(i)
		local btn = "pwkey" .. i
		b:SetAttribute("*downbutton-" .. btn, C.KEY_NONE)
		setAction(b, "*", "-" .. btn, v)
		b:SetAttribute("pw-key" .. i, (key and v ~= nil) and key or nil)
	end
end

-- Keys left from a frame the mouse is no longer over (one hidden under it
-- skips _onleave): out of combat we may clear them ourselves.
local function dropKeys(b)
	if ClearOverrideBindings and not (b.IsMouseOver and b:IsMouseOver()) then pcall(ClearOverrideBindings, b) end
end

-- Everything you set, as one text: a frame that already has it is left alone
-- (spells change often while you level; a raid's frames hold thousands of
-- attributes).
local function signature()
	local out, store = {}, C.Store()
	for _, c in ipairs(C.COMBOS) do out[#out + 1] = tostring(store[c[1]]) end
	for i = 1, C.MAX_KEYS do
		local key, v = C.Key(i)
		out[#out + 1] = tostring(key) .. "=" .. tostring(v)
	end
	return table.concat(out, "|")
end

-- The attributes on one frame (out of combat; else once combat ends).
function C.Apply(b, sig)
	if inCombat() then C.pending = true return end
	if not b.SetAttribute then return end
	dropKeys(b)
	sig = sig or signature()
	if b.pwClicks == sig then return end
	b.pwClicks = sig
	applyKeys(b)
	local store = C.Store()
	for _, c in ipairs(C.COMBOS) do
		local combo = c[1]
		local prefix, button = combo:match("^(.-)(%d)$")
		setAction(b, prefix, button, store[combo])
	end
end
function C.ApplyAll()
	if inCombat() then C.pending = true return end
	local sig = signature()
	for _, b in ipairs(ns.Heal.buttons) do C.Apply(b, sig) end
end

local function rankOf(sub)
	return type(sub) == "string" and tonumber(sub:match("(%d+)")) or nil
end

-- The id the game casts for a bare name: your highest rank. nil: can't tell.
local function highestId(name)
	if C_Spell and C_Spell.GetSpellInfo then
		local ok, info = pcall(C_Spell.GetSpellInfo, name)
		if ok and type(info) == "table" then return info.spellID end
	end
	if GetSpellInfo then
		local ok, _, _, _, _, _, _, id = pcall(GetSpellInfo, name)
		if ok then return id end
	end
end

-- A spell dropped on a binding box from your spellbook: its name, with its
-- rank when it isn't your highest (dragging Rank 1 binds Rank 1; dragging
-- the top rank binds the bare name, so it keeps up as you learn higher ones).
-- A trinket you wear, dropped there from your character pane (or the same
-- one from your bags): that trinket slot. Any other item: nothing.
function C.FromCursor()
	if not GetCursorInfo then return nil end
	local kind, slot, book, id = GetCursorInfo()
	if kind == "item" then
		local itemID = tonumber(slot)
		local found
		if itemID and GetInventoryItemID then
			for v, inv in pairs(C.TRINKET_SLOT) do
				local ok, worn = pcall(GetInventoryItemID, "player", inv)
				if ok and worn == itemID then found = v end
			end
		end
		if found and ClearCursor then ClearCursor() end
		return found
	end
	if kind ~= "spell" then return nil end
	if ClearCursor then ClearCursor() end
	local name, sub
	if type(id) == "number" then
		if C_Spell and C_Spell.GetSpellName then
			local ok, n = pcall(C_Spell.GetSpellName, id)
			if ok then name = n end
		end
		if not name and GetSpellInfo then name = GetSpellInfo(id) end
		if C_Spell and C_Spell.GetSpellSubtext then
			local ok, s = pcall(C_Spell.GetSpellSubtext, id)
			if ok then sub = s end
		end
		if not sub and GetSpellSubtext then
			local ok, s = pcall(GetSpellSubtext, id)
			if ok then sub = s end
		end
	end
	if not name and type(slot) == "number" and GetSpellBookItemName then
		local ok, n, s = pcall(GetSpellBookItemName, slot, book)
		if ok then name, sub = n, sub or s end
	end
	if type(name) ~= "string" then return nil end
	local rank = rankOf(sub)
	if not rank or (type(id) == "number" and highestId(name) == id) then return name end
	return C.Ranked(name, rank)
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() if C.pending then C.pending = false C.Refresh() end end)
-- A fight starts while the options wait for a new keybind: stop waiting, so
-- the key pressed to move or cast does that and is not taken as the keybind.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
	if not C.capturing then return end
	C.capturing = nil
	C.bindNote = "A fight started: make it once the fight ends."
	ns.Fire("SETTING_CHANGED", "heal.binds")
end)
-- New spells, a level or talents: fill in what the preset can now cast.
for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
	"CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	ns.RegisterEvent(ev, function() if ns.Get("heal.enabled") and C.Data().defaulted then C.Refresh() end end)
end
-- The first time healing frames are on for this character: the class's defaults.
ns.On("SETTING_CHANGED", function(path)
	if path == "heal.enabled" and ns.Get("heal.enabled") and not ns.CharData("heal").defaulted then
		ns.CharData("heal").defaulted = true
		C.Defaults(false)
	end
end)
ns.On("READY", function()
	if ns.Get("heal.enabled") and not ns.CharData("heal").defaulted then
		ns.CharData("heal").defaulted = true
		C.Defaults(false)
	end
end)
