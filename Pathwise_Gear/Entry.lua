-- How you reach Pathwise Gear: /pwgear opens its options on Upgrades
-- (/pwgear plan: Your gear; /pwgear best: Best in Slot (Level); /pwgear hunts: Hunts), the minimap button opens them
-- (right-click: its pages), and Pathwise's suite list opens them when
-- Pathwise is installed. Loaded last, after the kit's minimap button.

local ADDON, ns = ...
local C = ns.Config

ns.Commands[""] = function() C.Toggle() end
ns.Commands["plan"] = function() C.Show("plan") end
ns.Commands["best"] = function() C.Show("best") end
ns.Commands["bis"] = ns.Commands["best"]
ns.Commands["hunts"] = function() C.Show("hunts") end
ns.Commands["options"] = function() C.Show("gear") end
ns.Commands["help"] = function()
	local s = ns.ID.slash[1]
	ns.Print(s .. ": upgrades, your spec and the options.  " .. s .. " plan: your whole character, slot by slot, and where to go for better.  " .. s .. " best: Best in Slot (Level).  " .. s .. " hunts: the best for each slot, and what you track.")
end

-- In Pathwise's suite list (Settings > Pathwise suite), in Gear's gold. The
-- kit lists it at READY; this replaces that entry.
ns.On("READY", function()
	local S = ns.Suite()
	if S and S.RegisterModule then
		S.RegisterModule({ key = ns.ID.key, name = ns.ID.name, accent = "gear", about = ns.ID.about,
			open = function() C.Show("gear") end })
	end
end)
