-- COPIED from PathwiseUI/FontLoad.lua by tools/kit.js: do not edit here.
-- Edit PathwiseUI/FontLoad.lua, then run npm run kit.
-- Text that is never blank. The game reads a font file the first time it
-- draws something in it, and takes its time; text set meanwhile can stay
-- invisible until a /reload (by then the file is in memory). SetFont does not
-- say so: it returns true for any file it can find. So:
--
--   1. Every font and size is drawn from the start (the probes below), faint
--      in a corner, so the game reads them while you are still logging in. A
--      hidden or off-screen text would not do: the game does not draw those.
--   2. A text is given its font again in the moments after it first shows, and
--      until its font has settled: text caught in between draws after all.
--   3. When a font came late, FONTS_READY is sent: what was measured without
--      it (button widths, row heights) is laid out again.
--
-- Every font in the addon is set by T.SetFont, so none is left out (the tests
-- refuse SetFont anywhere else).
--
--   T.SetFont(text, file, size, flags)      a font string or edit box of ours
--   T.SetFont(text, file, size, flags, true)  one of the game's: only its font
--                                            is touched, never its text
--   T.FitText(button, text, pad, least)     its width from its text's
--   T.NeedFont(weight, size, flags)         read this one at login too (a size
--                                            that is not a type role's)
--
-- Shared file: PathwiseUI/ holds the original; tools/kit.js copies it into each
-- addon's Kit/ and into Pathwise/Theme/. Edit it here, then run npm run kit.

local ADDON, ns = ...
local T = ns.Theme
local F = {}
T.FontLoad = F

-- The game's own font for its language, always in memory. An addon may have put
-- a font of its own there (Pathwise UI does): not that one.
local GAME_FONT = STANDARD_TEXT_FONT
if type(GAME_FONT) ~= "string" or GAME_FONT:lower():find("interface", 1, true) then GAME_FONT = "Fonts\\FRIZQT__.TTF" end
local STEPS = { 0, 0.25, 0.75, 1.5, 3, 5 } -- seconds on screen: font set again (0: the next frame)
local SHORT = { 0, 0.5 } -- the same once its font has settled
local SETTLE, GIVE_UP = 5, 60 -- a font has settled after this long drawn; one that never measures, after GIVE_UP
local RETRY = 0.25 -- seconds between tries of a font that does not measure yet
local SWEEP = 80 -- texts gone over per frame when a font settles

local weak = { __mode = "k" }
local fonts = setmetatable({}, weak) -- text -> { file, size, flags, foreign, key }
local queue = setmetatable({}, weak) -- text on screen -> { age, step }
local waiting = setmetatable({}, weak) -- frame not yet seen -> its texts
local hooked = setmetatable({}, weak) -- frames whose OnShow we follow
local probes = {} -- "file|size|flags" -> { text, file, size, flags, set, age, try, late, ready }
local sweep, swept = {}, 0 -- texts to go over once, a few per frame
local worldUp, settledOnce, tell = false, false, false
F.probes, F.queue = probes, queue

---------------------------------------------------------------------------
-- The probes
---------------------------------------------------------------------------

local holder = CreateFrame("Frame", nil, UIParent)
holder:SetFrameStrata("BACKGROUND")
holder:SetSize(1, 1)
holder:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 4, 4)
holder:SetAlpha(0.01) -- drawn, but too faint to see

local driver = CreateFrame("Frame", nil, UIParent)
driver:Hide()
F.driver = driver

-- Until it measures, a probe is given its font again and again (RETRY): the
-- file can fail to open at first, and a text can stay blank after it did.
local function start(p)
	pcall(p.text.SetFont, p.text, GAME_FONT, p.size, p.flags)
	local ok, set = pcall(p.text.SetFont, p.text, p.file, p.size, p.flags)
	p.set = ok and set and true or false
	if not p.set then return end
	p.text:SetTextColor(0, 0, 0, 1)
	p.text:SetText("")
	p.text:SetText("Pathwise 0123456789")
end

local count = 0
local function probe(file, size, flags)
	local key = file .. "|" .. size .. "|" .. flags
	local p = probes[key]
	if p then return p end
	p = { file = file, size = size, flags = flags, age = 0, try = RETRY, late = false, ready = false }
	probes[key] = p
	p.text = holder:CreateFontString(nil, "BACKGROUND")
	p.text:SetPoint("BOTTOMLEFT", 0, (count % 24) * 14)
	count = count + 1
	start(p)
	driver:Show()
	return p
end

---------------------------------------------------------------------------
-- Setting a font, and setting it again
---------------------------------------------------------------------------

local function isBox(text) return text.IsObjectType ~= nil and text:IsObjectType("EditBox") == true end

local function apply(text, f)
	local ok, set = pcall(text.SetFont, text, f.file, f.size, f.flags)
	if (ok and set) or f.foreign then return end
	pcall(text.SetFont, text, GAME_FONT, f.size, f.flags) -- readable, whatever happens
end

-- Through the game's own font, since setting the one it has may do nothing.
local function redraw(text)
	local f = fonts[text]
	if not f then return end
	pcall(text.SetFont, text, GAME_FONT, f.size, f.flags)
	apply(text, f)
	-- The text again too: ours only, and never in a box you may be typing in.
	if f.foreign or isBox(text) then return end
	-- Pathwise's texts translate what they are given: this is translated already.
	local set = ns.plainSetText and ns.plainSetText[text] or text.SetText
	local s = text:GetText()
	-- One the game keeps secret (a unit's name in a fight) goes back unread.
	if issecretvalue and issecretvalue(s) then pcall(set, text, s) return end
	if type(s) ~= "string" or s == "" then return end
	set(text, "")
	set(text, s)
end
F.Redraw = redraw

local function enqueue(text)
	queue[text] = { age = 0, step = 1 }
	driver:Show()
end

local function firstShown(frame)
	local list = waiting[frame]
	if not list then return end
	waiting[frame] = nil
	for text in pairs(list) do enqueue(text) end
end

-- A text not on screen yet: followed until the frame it is on first shows.
local function wait(text)
	local frame = isBox(text) and text or text:GetParent()
	if not frame then return end
	waiting[frame] = waiting[frame] or setmetatable({}, weak)
	waiting[frame][text] = true
	if hooked[frame] or not frame.HookScript then return end
	if frame.IsProtected and frame:IsProtected() then return end -- secure frames keep their scripts
	hooked[frame] = true
	frame:HookScript("OnShow", firstShown)
end

function T.SetFont(text, file, size, flags, foreign)
	flags = flags or ""
	local was = fonts[text]
	if was and was.file == file and was.size == size and was.flags == flags then
		apply(text, was) -- a repaint: it is followed already
		return
	end
	local f = { file = file, size = size, flags = flags, foreign = foreign or false, key = file .. "|" .. size .. "|" .. flags }
	probe(file, size, flags)
	fonts[text] = f
	apply(text, f)
	if text:IsVisible() then enqueue(text) elseif not foreign then wait(text) end
end

-- A button as wide as its text, plus `pad`, at least `least`. Measured again
-- if the font came late; one given another width since keeps that.
local fits = setmetatable({}, weak) -- button -> { text, pad, least, width }
function T.FitText(button, text, pad, least)
	button:SetWidth(math.max(least or 0, (text:GetStringWidth() or 30) + pad))
	fits[button] = { text = text, pad = pad, least = least, width = button:GetWidth() }
end
ns.On("FONTS_READY", function()
	for button, f in pairs(fits) do
		if button:GetWidth() == f.width then T.FitText(button, f.text, f.pad, f.least) end
	end
end)

---------------------------------------------------------------------------
-- The clock. It runs only while something is left to do, counts only time in
-- the world with the interface shown (not a cinematic, not Alt-Z), and takes
-- a long freeze, such as the loading screen's last frame, as one short frame.
---------------------------------------------------------------------------

driver:SetScript("OnUpdate", function(self, dt)
	if not worldUp or not holder:IsVisible() then return end
	dt = math.min(dt or 0, 0.1)
	local busy = false

	for key, p in pairs(probes) do
		if not p.ready then
			p.age = p.age + dt
			local wide = p.set and (p.text:GetStringWidth() or 0) > 0
			if not wide and p.age >= p.try then
				p.try = p.age + RETRY
				start(p)
				wide = p.set and (p.text:GetStringWidth() or 0) > 0
			end
			local came = wide and p.late
			p.late = not wide
			if (wide and p.age >= SETTLE) or p.age >= GIVE_UP then
				p.ready = true
				p.text:Hide()
			else
				busy = true
			end
			if came then tell = true end
			if came or p.ready then
				for text, f in pairs(fonts) do if f.key == key then sweep[#sweep + 1] = text end end
			end
		end
	end
	if not busy and not settledOnce then settledOnce = true tell = true end

	for text, q in pairs(queue) do
		local f = fonts[text]
		if not f or not text:IsVisible() then
			queue[text] = nil
			if f and not f.foreign then wait(text) end
		else
			local steps = probes[f.key].ready and SHORT or STEPS
			q.age = q.age + dt
			if q.step > #steps then queue[text] = nil
			elseif q.age >= steps[q.step] then
				q.step = q.step + 1
				redraw(text)
			end
		end
	end

	for _ = 1, math.min(SWEEP, #sweep - swept) do
		swept = swept + 1
		redraw(sweep[swept])
	end
	if swept >= #sweep then sweep, swept = {}, 0 end

	-- Told once every text has its font again, so that all of it measures.
	if tell and #sweep == 0 then tell = false ns.Fire("FONTS_READY") end
	if not busy and not tell and next(queue) == nil and #sweep == 0 then self:Hide() end
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	worldUp = true
end)

-- Read while the addon loads: the type roles at their sizes, and whatever else
-- a file says it will use (a size of its own, an outline).
function T.NeedFont(weight, size, flags) probe(T.FONTS[weight], size, flags or "") end
for _, r in pairs(T.TYPE) do T.NeedFont(r[1], r[2]) end
