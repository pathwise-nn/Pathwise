-- Pathwise Heal's pages in its options window (Kit/Options.lua draws them;
-- the row kinds are listed there): Healing first, then the look and profile
-- pages every Pathwise addon has.

local ADDON, ns = ...
local T = ns.Theme
local C = ns.Config

C.CATEGORIES = {
	{ key = "heal", name = "Healing", rows = function()
		local H = ns.Heal
		local rows = {
			{ "heading", "Healing frames" },
			{ "toggle", "Healing frames", "heal.enabled", "Your party or raid as bars built for healing: click someone to heal them, see heals on the way, debuffs you can cleanse, your HoTs, aggro and range. Off by default; healers are asked once." },
		}
		if not ns.Get("heal.enabled") then
			rows[#rows + 1] = { "text", "Turn them on to set them up: how they look, and what each click casts.", "muted" }
			return rows
		end
		for _, r in ipairs({
			{ "toggle", "Show when you're on your own", "heal.solo", "Your own frame when you're not in a group." },
			{ "heading", "What they show" },
			{ "choice", "Health color", "heal.color", { key = "hcol", { "Class", "class" }, { "Green", "green" }, { "By health", "health" } },
				"By health: green, turning yellow then red as it drops." },
			{ "choice", "Health text", "heal.text", { key = "htxt", { "Missing", "deficit" }, { "Percent", "percent" }, { "None", "none" } },
				"Missing: how much they need (-1.2k), blank when full." },
			{ "toggle", "Role", "heal.role", "A small tank, healer or damage icon in the top left: the role the game has for them (the group finder or a role check), a raid's main tank, or the one role their class can take. Someone whose class can take more than one, with no role set, shows none." },
			{ "toggle", "Heals on the way", "heal.incoming", "A lighter bar past their health: heals being cast on them." },
			{ "heading", "Buffs and debuffs" },
			{ "text", "Forever hides auras from addons in a fight, so in a fight the game draws both rows in the same places itself: the time left, and each debuff's type (Magic, Curse, Disease, Poison) as a colored border and corner icon.", "muted" },
			{ "toggle", "Your HoTs", "heal.hots", "Your heals over time and shields, first in the buff row (top right)." },
			{ "toggle", "Other buffs", "heal.buffs", "Then big defensives and the buffs you put on them, as the game's raid frames choose them." },
			{ "toggle", "Time left on buffs", "heal.timers", "A countdown on each; it turns red and blinks for the last seconds." },
			{ "slider", "Buff icon size", "heal.buffSize", 10, 20, 1, "count" },
			{ "toggle", "Debuffs", "heal.debuffs", "Along the bottom: the ones you can remove on the left, in their type's color; the others on the right." },
			{ "toggle", "Click a debuff to remove it", "heal.cleanseClick", "Left click on a debuff you can remove casts the spell that does (Remove Curse on a curse). Between fights; in a fight use your cleanse clicks (Shift or Alt + right)." },
			{ "toggle", "Color the edge", "heal.dispel", "The frame's edge takes the color of a debuff you can remove." },
			{ "slider", "Debuff icon size", "heal.debuffSize", 10, 20, 1, "count" },
			{ "toggle", "Aggro", "heal.aggro", "A red edge around whoever the enemy is hitting, when the game says so." },
			{ "toggle", "Mana bars", "heal.mana" },
			{ "toggle", "Fade when out of range", "heal.range" },
			{ "slider", "How faded", "heal.rangeAlpha", 0.1, 0.9, 0.05, "percent" },
			{ "heading", "Size and place" },
			{ "slider", "Width", "heal.width", 50, 160, 2, "count" },
			{ "slider", "Height", "heal.height", 24, 80, 1, "count" },
			{ "slider", "Space between", "heal.spacing", 0, 10, 1, "count" },
			{ "choice", "Groups", "heal.grow", { key = "hgrow", { "In columns", "down" }, { "In rows", "right" } } },
			{ "button", H.Unlocked() and "Lock it" or "Move the healing frames", function() H.Unlock(not H.Unlocked()) end, H.Unlocked() and "accent" or "default" },
			{ "button", "Put them back where they were", function() H.ResetPosition() end },
			{ "toggle", "Hide the game's party and raid frames", "heal.hideGame", "Off brings them back after a reload." },
			_G.PathwiseUI and { "toggle", "Hide Pathwise UI's party frames", "heal.hideParty", "Off: Pathwise UI's party frames show alongside these. On: only these." } or false, -- false, not nil: ipairs stops at nil
		}) do if r then rows[#rows + 1] = r end end
		local C = ns.HealClicks
		-- Profiles: PvE, PvP, Raid... each its own keybinds and spec. The
		-- right-hand controls line up with the keybind boxes below (190 wide).
		local WIDE = 190
		rows[#rows + 1] = { "heading", "Profiles" }
		local profiles = {}
		for _, name in ipairs(C.Profiles()) do profiles[#profiles + 1] = { name, name } end
		rows[#rows + 1] = { "dropdown", "Profile", { get = C.Profile, set = function(v) C.UseProfile(v) end }, profiles,
			"Each profile keeps its own keybinds and spec. Switch here, or with /pwheal profile and its name (a macro works too).", WIDE }
		-- Create a profile: a button, then a box to name it and Save. The new
		-- one joins the list and is switched to, empty, for you to fill.
		if C.creating then
			rows[#rows + 1] = { "field", "Name your profile", function(text)
				if C.NewProfile(text) then C.creating = nil return true end
				return false
			end, "Any name you like. Save adds it to the list and switches to it: it starts empty, for you to make its keybinds below.", "Save", true }
			rows[#rows + 1] = { "action", "Don't make one", "Cancel", function() C.creating = nil end }
		else
			rows[#rows + 1] = { "action", "New profile", "Create a profile", function() C.creating = true C.deleting = nil end,
				"Starts empty: you name it, then make its keybinds.", "accent" }
		end
		if #profiles > 1 then
			local name = C.Profile()
			if C.deleting == name then
				rows[#rows + 1] = { "action", ("Delete %s?"):format(name), "Delete for good", function() C.deleting = nil C.DeleteProfile(name) end,
					"Its keybinds go with it. Click again to delete.", "accent" }
			else
				rows[#rows + 1] = { "action", "Delete this profile", ("Delete %s"):format(name), function() C.deleting = name end,
					"Your other profiles stay. The last one can't be deleted." }
			end
		end
		-- Keybinds, the way the game's own Key Bindings work: the ones you have,
		-- then Create a keybind, press what you want, and give it a spell.
		rows[#rows + 1] = { "heading", "Keybinds" }
		local spec, how = C.Spec()
		local options = { { "Follow my talents", "auto" } }
		for _, s in ipairs(C.Specs()) do options[#options + 1] = { s.label, s.key } end
		rows[#rows + 1] = { "dropdown", "Spec", { get = function() return how == "chosen" and spec.key or "auto" end, set = C.SetSpec }, options,
			("Your clicks follow the %s preset%s. Its spells fill in as you learn them; one you set yourself is never changed. Keys are kept for each spec."):format(spec.label,
				how == "auto" and " (from your talents)" or ""), WIDE }
		local talents = {}
		for _, list in pairs(spec.binds) do
			for _, name in ipairs(list) do
				if C.NOTES[name] then talents[#talents + 1] = ("%s: %s"):format(name, C.NOTES[name]) end
			end
		end
		table.sort(talents)
		if #talents > 0 then
			rows[#rows + 1] = { "text", table.concat(talents, ". ") .. ". Forever's new spells are named from its previews and not yet checked in game: a name the game doesn't know is skipped.", "muted" }
		end
		rows[#rows + 1] = { "text", "What each mouse button or key does over a healing frame: it's cast on that person, in a fight too. In a box, type a spell's name (your highest rank is cast; add a rank for a lower one, as in Lesser Heal(Rank 1)), target, menu, trinket 1 or trinket 2, then Enter; or drag a spell from your spellbook or a trinket from your character pane onto it. Over a healing frame, a key or the mouse wheel takes the place of what it does elsewhere.", "muted" }
		local function row(kb, note, focus)
			return { "keybind", kb.label, {
				get = function() return C.KeybindGet(kb) end,
				set = function(v)
					-- A new one with a spell joins the list: no longer new
					-- when the page draws again, as saving it does.
					if v ~= nil and C.newBind == kb then C.newBind = nil end
					C.SetKeybind(kb, v)
				end,
				remove = function()
					if C.newBind == kb then C.newBind = nil else C.RemoveKeybind(kb) end
				end,
			}, note, focus }
		end
		for _, kb in ipairs(C.Keybinds()) do
			rows[#rows + 1] = row(kb, nil, C.focusBind == kb.id)
		end
		C.focusBind = nil
		if C.newBind then
			rows[#rows + 1] = row(C.newBind, "New: type its spell and press Enter, or drag one here.", true)
		end
		if C.capturing then
			rows[#rows + 1] = { "capture", "Press a mouse button or key", function(chord)
				local state, kb = C.Capture(chord)
				C.capturing = nil
				if state == "new" then
					C.newBind = kb
				elseif state == "exists" then
					C.focusBind = kb.id
					C.bindNote = ("%s is already in your list: change its spell there."):format(kb.label)
				elseif state == "full" then
					C.bindNote = ("You have %d keys, the most there can be for one spec: remove one first."):format(C.MAX_KEYS)
				end
			end, "Click the box with the mouse button you want, roll the mouse wheel, or press a key, with Shift, Ctrl or Alt if you like.",
				function() C.capturing = nil end }
			rows[#rows + 1] = { "action", "Don't make one", "Cancel", function() C.capturing = nil end }
		else
			rows[#rows + 1] = { "action", "New keybind", "Create a keybind", function()
				if InCombatLockdown and InCombatLockdown() then
					C.bindNote = "You're in a fight: make it once the fight ends."
					return
				end
				C.capturing, C.newBind, C.bindNote = true, nil, nil
			end, C.bindNote or "Press the mouse button or key you want, then give it a spell.", "accent" }
		end
		rows[#rows + 1] = { "toggle", "Show them in the tooltip", "heal.bindTips",
			"Hover a healing frame to see what each button and key does. Hold Shift, Ctrl or Alt to see theirs." }
		rows[#rows + 1] = { "button", ("Use the %s preset (replaces your own clicks)"):format(spec.label), function() C.Defaults(true) end }
		return rows
	end },

	{ key = "look", name = "Look and accent", rows = C.AccentRows },
	{ key = "colors", name = "Colors", rows = C.ColorRows },
	{ key = "help", name = "Help and feedback", rows = C.CommunityRows },
	{ key = "profile", name = "Profile", rows = function() return C.ProfileRows() end },
}
