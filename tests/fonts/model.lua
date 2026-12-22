-- A client that reads fonts as the game does, for every suite's font tests:
-- a font (file, size and outline) is blank until it has been drawn for a
-- while, and text given it before that stays blank, 0 wide, until it is given
-- its font again; the font it already has does not count. Only text that is
-- really drawn makes the game read a file: shown, and not fully transparent.
-- SetFont says true throughout, like the game's.
--
--   local model = dofile("tests/fonts.lua")(stub, seconds)   before loading
--   model.enter()                  into the world, past the loading screen
--   model.blank() -> list          our texts on screen that draw nothing

local GAME = "Fonts\\FRIZQT__.TTF"

return function(stub, seconds)
	local Widget = getmetatable(UIParent)
	local model = { drawn = {}, texts = setmetatable({}, { __mode = "k" }) }
	local width, setText, show, hide, setShown = Widget.GetStringWidth, Widget.SetText, Widget.Show, Widget.Hide, Widget.SetShown
	local height = Widget.GetStringHeight

	local function here(key) return key == nil or key:find(GAME, 1, true) == 1 or (model.drawn[key] or 0) >= seconds end
	local function onScreen(f)
		if not f:IsVisible() then return false end
		while f do
			if (rawget(f, "alpha") or 1) <= 0 then return false end
			f = rawget(f, "parent")
		end
		return true
	end

	function Widget:SetFont(file, size, flags)
		rawset(self, "hasFont", true)
		local key = file .. "|" .. size .. "|" .. (flags or "")
		if rawget(self, "fontKey") ~= key then
			rawset(self, "fontKey", key)
			rawset(self, "draws", here(key))
		end
		if self.kind == "FontString" or self.kind == "EditBox" then model.texts[self] = true end
		return true
	end
	function Widget:GetStringWidth()
		if rawget(self, "draws") == false then return 0 end
		return width(self)
	end
	if height then
		function Widget:GetStringHeight()
			if rawget(self, "draws") == false then return 0 end
			return height(self)
		end
	end

	-- OnShow, for a frame and everything on it that comes on screen with it.
	local function reveal(self, fn)
		local before = {}
		for _, f in ipairs(stub.frames) do
			if f.scripts.OnShow and not f:IsVisible() then before[#before + 1] = f end
		end
		fn()
		for _, f in ipairs(before) do if f:IsVisible() then f.scripts.OnShow(f) end end
	end
	function Widget:Show() if self.shown then return end reveal(self, function() show(self) end) end
	function Widget:SetShown(on) if on then self:Show() else self:Hide() end end

	-- The game drawing: whatever is on screen makes it read its font.
	local clock = CreateFrame("Frame")
	clock:SetScript("OnUpdate", function(_, dt)
		if not model.world then return end
		local seen = {}
		for t in pairs(model.texts) do
			local key = rawget(t, "fontKey")
			if key and not seen[key] and not here(key) and (t:GetText() or "") ~= "" and onScreen(t) then
				seen[key] = true
				model.drawn[key] = (model.drawn[key] or 0) + dt
			end
		end
	end)

	function model.enter()
		stub.fire("PLAYER_ENTERING_WORLD", true, false)
		model.world = true
	end
	function model.blank()
		local out = {}
		for t in pairs(model.texts) do
			local s = t:GetText()
			if rawget(t, "draws") == false and type(s) == "string" and s ~= "" and onScreen(t) and t:GetParent():GetAlpha() > 0.02 then
				out[#out + 1] = s:gsub("\n", " ") .. " (" .. rawget(t, "fontKey"):match("([^\\]+)$") .. ")"
			end
		end
		table.sort(out)
		return out
	end
	-- Opens every window in turn, right after login and again for the ones
	-- first opened later, and says what stayed blank.
	-- windows: { { name, open, close }, ... }
	function model.tour(windows)
		local problems, shown = {}, 0
		for _, w in ipairs(windows) do
			w[2]()
			stub.advance(0.1)
			local n = 0
			for t in pairs(model.texts) do if onScreen(t) and (t:GetText() or "") ~= "" then n = n + 1 end end
			shown = math.max(shown, n)
			stub.advance(seconds + 5.5)
			for _, s in ipairs(model.blank()) do problems[#problems + 1] = w[1] .. ": " .. s end
			if w[3] then w[3]() end
		end
		return problems, shown
	end
	return model
end
