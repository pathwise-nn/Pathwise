-- Pathwise.Report: what a bug report needs beyond the step (Guide/Engine.lua,
-- Engine.ReportText): the suite's versions and the last Lua errors that came
-- from a Pathwise addon. Loaded right after Core/Init.lua, so errors in the
-- files after it are caught too. Nothing leaves the game: the player copies
-- the report themselves.
--
--   Report.Record(addon, where, message)   keep an error (ns.Error calls it,
--       and so do the other Pathwise addons through Pathwise.RecordError)
--   Report.Errors() -> { { addon, where, message, count, time }, ... } newest first
--   Report.ErrorLines() / Report.AddonLine() / Report.GameLine()   report text
--
-- Errors no pcall caught reach the game's error handler. Pathwise listens
-- there without taking it over: with BugGrabber (BugSack) it listens to
-- BugGrabber's callback and leaves the handler alone; otherwise it puts its
-- own handler in front and always passes the error on to the one before.

local ADDON, ns = ...
local Report = {}
ns.Report = Report

local MAX_ERRORS = 5
local MAX_LENGTH = 300

-- Every Pathwise addon but Pathwise itself, by folder name.
Report.ADDONS = { "PathwiseUI", "Pathwise_Bags", "Pathwise_Encounters", "Pathwise_Gear",
	"Pathwise_Heal", "Pathwise_Insights", "Pathwise_Loot" }

local errors = {} -- newest first

-- The Pathwise addon an error came from, by the file it names
-- ("Interface\AddOns\Pathwise_Heal\Healing\Heal.lua:12: ..."). Long paths
-- come shortened from the front ("...ns/Pathwise_Heal/..."), so the folder
-- is matched, not "AddOns".
function Report.AddonOf(text)
	if type(text) ~= "string" then return nil end
	return text:match("(Pathwise[%w_]*)[\\/]")
end

function Report.Record(addon, where, message)
	message = tostring(message or "?")
	if #message > MAX_LENGTH then message = message:sub(1, MAX_LENGTH) .. "..." end
	addon = addon or Report.AddonOf(message) or ADDON
	for i, e in ipairs(errors) do
		if e.addon == addon and e.where == where and e.message == message then
			e.count = e.count + 1
			e.time = date and date("%H:%M:%S") or nil
			table.remove(errors, i)
			table.insert(errors, 1, e)
			return
		end
	end
	table.insert(errors, 1, { addon = addon, where = where, message = message, count = 1,
		time = date and date("%H:%M:%S") or nil })
	errors[MAX_ERRORS + 1] = nil
end

function Report.Errors() return errors end
function Report.Clear() errors = {} end

-- Pathwise's public door for the other Pathwise addons (PathwiseUI/Core.lua).
function ns.API.RecordError(addon, where, message) Report.Record(addon, where, message) end

-- An error from the game's handler: kept only when a Pathwise file is in it,
-- in the message or in the stack.
function Report.FromHandler(message, stack)
	local addon = Report.AddonOf(message) or Report.AddonOf(stack)
	if addon then Report.Record(addon, nil, message) end
end

local function hookHandler()
	local grabber = rawget(_G, "BugGrabber")
	if type(grabber) == "table" and type(grabber.RegisterCallback) == "function" then
		local listener = {}
		local ok = pcall(grabber.RegisterCallback, listener, "BugGrabber_BugGrabbed", function(_, bug)
			if type(bug) == "table" then pcall(Report.FromHandler, bug.message, bug.stack) end
		end)
		if ok then return "BugGrabber" end
	end
	if not (geterrorhandler and seterrorhandler) then return nil end
	local before = geterrorhandler()
	seterrorhandler(function(message, ...)
		pcall(function()
			local stack = not Report.AddonOf(message) and debugstack and debugstack(2, 12, 0) or nil
			Report.FromHandler(message, stack)
		end)
		if before then return before(message, ...) end
	end)
	return "handler"
end
Report.HOOK = hookHandler()

---------------------------------------------------------------------------
-- Report text
---------------------------------------------------------------------------

-- The character's and the realm's name never go in a report: should an
-- error carry them, they are blanked.
local function private(text)
	local name = UnitName and UnitName("player")
	local realm = GetRealmName and GetRealmName()
	for word, blank in pairs({ [name or false] = "<name>", [realm or false] = "<realm>" }) do
		if type(word) == "string" and #word > 2 then
			text = text:gsub((word:gsub("%p", "%%%0")), blank)
		end
	end
	return text
end
Report.Private = private

-- "Game: 1.60.1.71139 (16001), enUS"
function Report.GameLine()
	if not GetBuildInfo then return "Game: ?" end
	local version, build, _, interface = GetBuildInfo()
	local locale = GetLocale and GetLocale()
	return ("Game: %s.%s (%s)%s"):format(tostring(version), tostring(build), tostring(interface),
		locale and (", " .. locale) or "")
end

local function addonVersion(name)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not get then return nil end
	local ok, v = pcall(get, name, "Version")
	return ok and v or nil
end

local function addonLoaded(name)
	local is = C_AddOns and C_AddOns.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
	if not is then return nil end
	local ok, loaded = pcall(is, name)
	if ok then return loaded and true or false end
end

-- "Addons: PathwiseUI 0.3.26, Pathwise_Heal 0.3.26 (not loaded)"
function Report.AddonLine()
	local parts = {}
	for _, name in ipairs(Report.ADDONS) do
		local v = addonVersion(name)
		if v then
			parts[#parts + 1] = name .. " " .. v .. (addonLoaded(name) == false and " (not loaded)" or "")
		end
	end
	return "Addons: " .. (#parts > 0 and table.concat(parts, ", ") or "no other Pathwise addons")
end

-- "Errors: none", or a line per error, newest first.
function Report.ErrorLines()
	if #errors == 0 then return { "Errors: none" } end
	local lines = { ("Errors (last %d from Pathwise addons, newest first):"):format(#errors) }
	for _, e in ipairs(errors) do
		lines[#lines + 1] = ("  %s%s%s%s: %s"):format(
			e.count > 1 and ("x" .. e.count .. " ") or "",
			e.time and (e.time .. " ") or "",
			e.addon or "?",
			e.where and (" in " .. tostring(e.where)) or "",
			(private(e.message):gsub("[\r\n]+", " | ")))
	end
	return lines
end
