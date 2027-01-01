-- Pathwise Gear: is this item an upgrade for me?
--
--   Gear.Score(link, level) -> score | nil   the item's value under the weights in use (at that level; yours)
--   Gear.Stats(link) -> { [key] = amount } | nil   its stats, the percent ones in percent (Weights.lua's units)
--   Gear.Compare(link) -> { score, old, delta, pct, slot, empty, usable, reason, minLevel } | nil
--   Gear.IsUpgrade(link) -> bool, pct, slot  wearable now and at least gear.minUpgrade % better
--   Gear.Verdict(link) -> { grade, pct, slot, minLevel, changes } | nil   how much better or worse:
--       grade "big" (Gear.BIG % or more), "up", "empty" (fills an empty slot),
--       "same" (within gear.minUpgrade either way), "worse", "later" (an
--       upgrade once you reach its level), "cant", "equipped"
--   Gear.Changes(link, slot) -> { { key, diff, value }, ... }   the stats that make the difference
--   Gear.Spec() -> key, label, how ("auto" | "chosen")
--   Gear.Mix() -> { { spec, points, share }, ... }   your talent trees, most points first
--   Gear.Weights(level) -> weights, name, source ("pathwise" | "imported")
--       Pathwise's are for levelling below 60 and for raids at 60.
--       Following your talents, the weights are your trees' mixed by their
--       points (21 Frost / 9 Fire: 70% Frost's, 30% Fire's).
--   Gear.ImportScale(text) -> scale | nil, err   custom weights, pasted
--
-- Stats: the client's own (C_Item.GetItemStats), so Forever's numbers.
-- Pathwise Gear scores everything itself; it needs no other addon.

local ADDON, ns = ...
local S = ns.S
local W = ns.Weights
local Gear = {}
ns.Gear = Gear
-- For the other Pathwise addons: Pathwise Loot finds it here, and Pathwise
-- Bags (and Pathwise) under Pathwise.Gear when Pathwise is installed.
if _G.Pathwise then _G.Pathwise.Gear = Gear end

S.Defaults("gear", {
	minUpgrade = 0.01, -- the smallest gain that counts as an upgrade (0.01 = 1%)
	tooltip = true, bags = true, rewards = true,
	spec = nil, -- per class: { MAGE = "frost", ... } when chosen
	scales = nil, -- imported scales: { { name, class, weights }, ... }
	scale = nil, -- per class: the imported scale's name in use
})

local readable = S.Compat.Readable

---------------------------------------------------------------------------
-- The client (Forever 1.60; every call through pcall)
---------------------------------------------------------------------------

local Client = {}
Gear.Client = Client

function Client.Class()
	local _, class, id = UnitClass("player")
	return readable(class), readable(id)
end

function Client.Level() return readable(UnitLevel("player")) or 1 end

function Client.Equipped(slot)
	return GetInventoryItemLink and readable(GetInventoryItemLink("player", slot)) or nil
end

function Client.Stats(link)
	local f = C_Item and C_Item.GetItemStats
	if not (f and link) then return nil end
	local ok, t = pcall(f, link)
	return ok and type(t) == "table" and t or nil
end

-- equipLoc, classID, subclassID, minLevel, quality, name
function Client.Info(link)
	local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if not (f and link) then return nil end
	local ok, name, _, quality, _, minLevel, _, _, _, equipLoc, _, _, classID, subclassID = pcall(f, link)
	if not (ok and name) then return nil end
	return equipLoc, classID, subclassID, minLevel, quality, name
end

function Client.Knows(spell)
	return S.Compat.SpellKnown and S.Compat.SpellKnown(spell) or false
end

-- The talent tree with the most points (C_SpecializationInfo, as Forever's
-- character frame reads it), or nil.
function Client.TalentTree()
	local best, bestPoints
	for i, points in pairs(Client.TalentPoints()) do
		if points > 0 and (not bestPoints or points > bestPoints or (points == bestPoints and i < best)) then best, bestPoints = i, points end
	end
	return best
end

-- Points spent in each tree: { [1] = 21, [3] = 9 } (trees with none left out).
function Client.TalentPoints()
	local out = {}
	local Sp = C_SpecializationInfo
	if not (Sp and Sp.GetSpecializationInfo) then return out end
	for i = 1, 3 do
		local ok, _, _, _, _, _, _, points = pcall(Sp.GetSpecializationInfo, i)
		points = ok and readable(points)
		if type(points) == "number" and points > 0 then out[i] = points end
	end
	return out
end

---------------------------------------------------------------------------
-- Stats
---------------------------------------------------------------------------

-- The client's stat names (its global strings) -> Pathwise's stat keys.
local STATS = {
	ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
	ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi", RESISTANCE0_NAME = "armor",
	ITEM_MOD_HEALTH_SHORT = "health", ITEM_MOD_MANA_SHORT = "mana",
	ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps", ITEM_MOD_EXTRA_ARMOR_SHORT = "armor",
	ITEM_MOD_ATTACK_POWER_SHORT = "ap", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
	ITEM_MOD_MELEE_ATTACK_POWER_SHORT = "ap", ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "feral",
	-- "Spell Power" is damage and healing; the other two are one of them.
	ITEM_MOD_SPELL_POWER_SHORT = "power", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "sp",
	ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal",
	ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = "spHoly", ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = "spFire",
	ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = "spNature", ITEM_MOD_FROST_DAMAGE_DONE_SHORT = "spFrost",
	ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = "spShadow", ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = "spArcane",
	ITEM_MOD_SPELL_PENETRATION_SHORT = "pierce",
	ITEM_MOD_MANA_REGENERATION_SHORT = "mp5", ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
	ITEM_MOD_HEALTH_REGEN_SHORT = "hp5", ITEM_MOD_HEALTH_REGENERATION_SHORT = "hp5",
	ITEM_MOD_CRIT_RATING_SHORT = "crit", ITEM_MOD_CRIT_MELEE_RATING_SHORT = "crit",
	ITEM_MOD_HIT_RATING_SHORT = "hit", ITEM_MOD_HIT_MELEE_RATING_SHORT = "hit",
	ITEM_MOD_CRIT_SPELL_RATING_SHORT = "spellCrit", ITEM_MOD_HIT_SPELL_RATING_SHORT = "spellHit",
	ITEM_MOD_CRIT_RANGED_RATING_SHORT = "rangedCrit", ITEM_MOD_HIT_RANGED_RATING_SHORT = "rangedHit",
	ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "defense", ITEM_MOD_DODGE_RATING_SHORT = "dodge",
	ITEM_MOD_PARRY_RATING_SHORT = "parry", ITEM_MOD_BLOCK_RATING_SHORT = "block",
	ITEM_MOD_BLOCK_VALUE_SHORT = "blockValue",
	ITEM_MOD_HASTE_RATING_SHORT = "haste", ITEM_MOD_EXPERTISE_RATING_SHORT = "expertise",
}
Gear.STATS = STATS

local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

-- An item gives points of Hit, Crit and the like (10 Hit is 1%, 14 Crit is
-- 1%), though its tooltip shows percent. -> how many points make 1%, or nil
-- for a stat that is not a percent: the client's own answer, else its table
-- (Weights.lua).
local perPercent = {}
function Gear.Rating(key)
	local points = W.RATING[key]
	if not points then return nil end
	if not perPercent[key] then
		local f, i = GetCombatRatingBonusForCombatRatingValue, W.RATING_INDEX[key]
		if f and i then
			local ok, pct = pcall(f, i, points)
			pct = ok and readable(pct)
			if type(pct) == "number" and pct > 0 then points = points / pct end
		end
		perPercent[key] = points
	end
	return perPercent[key]
end

local statsOf, kept = {}, 0 -- link -> stats: an item's never change once the game has loaded it
function Gear.Stats(link)
	if statsOf[link or 0] then return statsOf[link] end
	local raw = Client.Stats(link)
	if not raw then return nil end
	local out = {}
	for k, v in pairs(raw) do
		local key = STATS[k]
		v = key and readable(v)
		if type(v) == "number" then
			local points = Gear.Rating(key)
			out[key] = (out[key] or 0) + (points and v / points or v)
		end
	end
	-- A ranged weapon's DPS is ranged DPS.
	local equipLoc = Client.Info(link)
	if out.dps and RANGED[equipLoc] then out.rdps, out.dps = out.dps, nil end
	if equipLoc then
		if kept >= 6000 then statsOf, kept = {}, 0 end
		statsOf[link], kept = out, kept + 1
	end
	return out
end

---------------------------------------------------------------------------
-- Spec, weights, imported scales
---------------------------------------------------------------------------

function Gear.Spec()
	local class = Client.Class()
	local chosen = S.Get("gear.spec")
	if type(chosen) == "table" and chosen[class] and W.Spec(class, chosen[class]) then
		local s = W.Spec(class, chosen[class])
		return s.key, s.label, "chosen"
	end
	local tree = Client.TalentTree()
	local specs = W.Specs(class)
	local s = tree and specs[tree]
	if not s or s.tree == false then s = W.Spec(class, W.DEFAULT[class]) end
	if not s then return nil end
	return s.key, s.label, "auto"
end

function Gear.SetSpec(key)
	local class = Client.Class()
	local t = {}
	for k, v in pairs(S.Get("gear.spec") or {}) do t[k] = v end
	t[class] = key
	S.Set("gear.spec", t)
	Gear.Clear()
end

function Gear.Scales()
	local out, class = {}, Client.Class()
	for _, s in ipairs(S.Get("gear.scales") or {}) do
		if not s.class or s.class == class then out[#out + 1] = s end
	end
	return out
end

local function chosenScale()
	local class = Client.Class()
	local names = S.Get("gear.scale")
	local name = type(names) == "table" and names[class]
	if not name then return nil end
	for _, s in ipairs(Gear.Scales()) do if s.name == name then return s end end
end

function Gear.UseScale(name)
	local class = Client.Class()
	local t = {}
	for k, v in pairs(S.Get("gear.scale") or {}) do t[k] = v end
	t[class] = name
	S.Set("gear.scale", t)
	Gear.Clear()
end

-- Your talent trees, most points first: { { spec, points, share }, ... }
-- (empty before your first talent point).
function Gear.Mix()
	local specs, out, total = W.Specs(Client.Class()), {}, 0
	for i, points in pairs(Client.TalentPoints()) do
		if specs[i] then out[#out + 1] = { spec = specs[i], points = points, tree = i } total = total + points end
	end
	table.sort(out, function(a, b) if a.points ~= b.points then return a.points > b.points end return a.tree < b.tree end)
	for _, m in ipairs(out) do m.share = m.points / total end
	return out
end

-- A pasted scale in Weights.lua's units. Guide sites give Hit, Crit and the
-- like either per point (Forever's: about as much as a point of Strength) or
-- per 1% (Classic's: many times that); the scale itself tells which.
local BASE = { "str", "agi", "sta", "int", "spi", "ap", "rap", "sp", "heal", "power" }
local function perPoint(weights)
	local top, most = 0, 0
	for _, k in ipairs(BASE) do top = math.max(top, weights[k] or 0) end
	for k in pairs(W.RATING) do most = math.max(most, weights[k] or 0) end
	return top > 0 and most > 0 and most < 5 * top
end
local function scaleWeights(scale)
	local out = {}
	local points = scale.perPoint
	if points == nil then points = perPoint(scale.weights) end
	for k, v in pairs(scale.weights) do out[k] = v * (points and Gear.Rating(k) or 1) end
	out.power = W.Power(out)
	if not (out.sp or out.heal) then out.sp = out.power end -- only "SpellPower" was given
	out.hit, out.crit = out.hit or out.spellHit, out.crit or out.spellCrit
	out.rangedHit, out.rangedCrit = out.rangedHit or out.hit, out.rangedCrit or out.crit
	local spec = W.Spec(Client.Class(), (Gear.Spec()))
	for _, school in ipairs(spec and spec.schools or {}) do out[school] = out[school] or out.sp end
	return out
end

-- The weights in use, until the talents, level or settings change. One set
-- for levelling, one for level 60.
local inUse = {}
function Gear.Weights(level)
	level = level or Client.Level()
	local at = level >= W.MAX_LEVEL and "max" or "level"
	local u = inUse[at]
	if u then return u[1], u[2], u[3] end
	local imported = chosenScale()
	if imported then
		u = { scaleWeights(imported), imported.name, "imported" }
	else
		local class = Client.Class()
		local key, label, how = Gear.Spec()
		local mix = how == "auto" and Gear.Mix() or {}
		local w
		if #mix < 2 then w = W.For(class, key, level) or {}
		else
			w = {}
			for _, m in ipairs(mix) do
				for k, v in pairs(W.For(class, m.spec.key, level) or {}) do w[k] = (w[k] or 0) + v * m.share end
			end
		end
		u = { w, label or "?", "pathwise" }
	end
	inUse[at] = u
	return u[1], u[2], u[3]
end

-- Stat names a player may paste (plain names, and the names the common
-- "( Pawn: v1: ... )" strings use) -> Pathwise's keys. Names not listed are
-- ignored and reported.
local STAT_NAMES = {
	strength = { "str" }, agility = { "agi" }, stamina = { "sta" }, intellect = { "int" }, spirit = { "spi" },
	armor = { "armor" }, ap = { "ap" }, rap = { "rap" }, spelldamage = { "sp" }, spellpower = { "power" },
	healing = { "heal" }, mp5 = { "mp5" }, hp5 = { "hp5" }, critrating = { "crit" }, hitrating = { "hit" },
	spellcritrating = { "spellCrit" }, spellhitrating = { "spellHit" }, defenserating = { "defense" },
	dodgerating = { "dodge" }, parryrating = { "parry" }, blockrating = { "block" }, blockvalue = { "blockValue" },
	hasterating = { "haste" }, expertiserating = { "expertise" }, spellpenetration = { "pierce" }, spellpiercing = { "pierce" },
	feralap = { "feral" }, feralattackpower = { "feral" },
	-- Plain names for typing weights by hand.
	str = { "str" }, agi = { "agi" }, sta = { "sta" }, int = { "int" }, spi = { "spi" },
	attackpower = { "ap" }, rangedattackpower = { "rap" }, crit = { "crit" }, hit = { "hit" },
	spellcrit = { "spellCrit" }, spellhit = { "spellHit" }, haste = { "haste" }, expertise = { "expertise" },
	defense = { "defense" }, dodge = { "dodge" }, parry = { "parry" }, block = { "block" }, weapondps = { "dps" },
	dps = { "dps", "rdps" }, meleedps = { "dps" }, rangeddps = { "rdps" },
	firespelldamage = { "spFire" }, frostspelldamage = { "spFrost" }, shadowspelldamage = { "spShadow" },
	arcanespelldamage = { "spArcane" }, naturespelldamage = { "spNature" }, holyspelldamage = { "spHoly" },
}

-- Reads custom weights: a plain list ("Intellect=1.2, Stamina=0.5"),
-- optionally named ("My frost": Intellect=1.2, ...), or the common
-- "( Pawn: v1: "Name": Class=Mage, Strength=1.5, ... )" string many guide
-- sites share. Only the text is read; no other addon is used.
-- -> { name, class, weights, ignored = { names }, perPoint } or nil, reason.
-- perPoint: its Hit, Crit and the like are per point, not per 1%.
function Gear.ParseScale(text)
	if type(text) ~= "string" or text:match("^%s*$") then return nil, "Paste some weights first." end
	local body = text:match("[Pp]awn%s*:%s*v1%s*:(.*)") or text
	body = body:gsub("^%s*%(", ""):gsub("%)%s*$", "")
	local name = body:match('^%s*"([^"]*)"%s*:') or "Custom weights"
	body = body:gsub('^%s*"[^"]*"%s*:', "")
	local weights, ignored, class = {}, {}, nil
	local rated, plain = false, false
	for key, value in body:gmatch("([%w_]+)%s*=%s*([^,%)]+)") do
		local lower = key:lower()
		if lower == "class" then
			class = value:gsub("%s", ""):upper()
		elseif lower ~= "spec" then
			local n = tonumber((value:gsub("%s", "")))
			local to = STAT_NAMES[lower]
			if n and to then
				for _, k in ipairs(to) do weights[k] = n end
				-- "Crit" typed by hand is per 1%, as the page asks for it.
				if W.RATING[to[1]] then if lower:find("rating", 1, true) then rated = true else plain = true end end
			elseif n then
				ignored[#ignored + 1] = key
			end
		end
	end
	if not next(weights) then return nil, "No stats Pathwise knows were found in it (write them like Intellect=1.2, Stamina=0.5)." end
	if class == "DEATHKNIGHT" or class == "DEMONHUNTER" or class == "MONK" or class == "EVOKER" then class = nil end
	return { name = name, class = class, weights = weights, ignored = ignored, perPoint = rated and not plain and perPoint(weights) or false }
end

function Gear.ImportScale(text)
	local scale, err = Gear.ParseScale(text)
	if not scale then return nil, err end
	scale.class = scale.class or Client.Class()
	local list = {}
	for _, s in ipairs(S.Get("gear.scales") or {}) do
		if not (s.name == scale.name and s.class == scale.class) then list[#list + 1] = s end
	end
	list[#list + 1] = { name = scale.name, class = scale.class, weights = scale.weights, perPoint = scale.perPoint }
	S.Set("gear.scales", list)
	if scale.class == Client.Class() then Gear.UseScale(scale.name) end
	return scale
end

---------------------------------------------------------------------------
-- Can I wear it?
---------------------------------------------------------------------------

local ANY_ARMOR = { INVTYPE_NECK = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true, INVTYPE_CLOAK = true, INVTYPE_HOLDABLE = true }
local DUAL_WIELD = 674

-- At a level: yours when left out.
-- -> usable, reason ("armor" | "weapon" | "shield" | "relic" | "level"), minLevel
function Gear.Usable(link, level)
	local equipLoc, classID, subclassID, minLevel = Client.Info(link)
	if not equipLoc or equipLoc == "" then return false, "slot" end
	local class = Client.Class()
	level = level or Client.Level()
	local wear = W.WEAR[class]
	if not wear then return true end
	if classID == 4 and not ANY_ARMOR[equipLoc] then
		if subclassID == 6 then
			if not wear.shield then return false, "shield" end
		elseif subclassID and subclassID >= 1 and subclassID <= 4 then
			local best = (wear.at40 and level >= 40) and wear.at40 or wear.armor
			if subclassID > best then return false, "armor" end
		elseif subclassID and subclassID >= 7 and subclassID <= 9 then
			if wear.relic ~= subclassID then return false, "relic" end
		end
	elseif classID == 2 then
		if not wear.weapons[subclassID] then return false, "weapon" end
	end
	if minLevel and minLevel > level then return true, "level", minLevel end
	return true, nil, minLevel
end

---------------------------------------------------------------------------
-- Scoring and comparing
---------------------------------------------------------------------------

function Gear.Score(link, level)
	local stats = Gear.Stats(link)
	if not stats then return nil end
	local w = Gear.Weights(level)
	local s = 0
	for k, v in pairs(stats) do s = s + v * (w[k] or 0) end
	return s
end

local SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
Gear.SLOTS = SLOTS
Gear.SLOT_NAMES = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands",
	"Finger", "Finger", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged" }

local cache = {}
-- why: "items" when only an item's details arrived from the game.
function Gear.Clear(why)
	cache = {}
	if why ~= "items" then inUse = {} end
	S.Fire("GEAR_UPDATED", why)
end

local function equippedScore(slot)
	local link = Client.Equipped(slot)
	if not link then return 0, nil end
	return Gear.Score(link) or 0, link
end

function Gear.Compare(link)
	if not link then return nil end
	if cache[link] then return cache[link] end
	local equipLoc = Client.Info(link)
	local slots = equipLoc and SLOTS[equipLoc]
	local score = slots and Gear.Score(link)
	if not score then return nil end
	local usable, reason, minLevel = Gear.Usable(link)
	local best
	for _, slot in ipairs(slots) do
		-- A one-hander only goes in the off hand for those who can dual wield.
		if not (slot == 17 and equipLoc == "INVTYPE_WEAPON" and not Client.Knows(DUAL_WIELD)) then
			local old, oldLink = equippedScore(slot)
			if oldLink == link then old = score end
			-- A two-hander replaces both hands.
			if equipLoc == "INVTYPE_2HWEAPON" then old = old + (equippedScore(17)) end
			local r = { score = score, old = old, delta = score - old, slot = slot, empty = oldLink == nil, equipped = oldLink == link }
			-- Rings and trinkets: compare with the weaker one.
			r.oldLink = oldLink
		if not best or r.old < best.old then best = r end
		end
	end
	if not best then return nil end
	best.pct = best.old > 0 and (best.delta / best.old * 100) or nil
	best.usable, best.reason, best.minLevel = usable, reason, minLevel
	cache[link] = best
	return best
end

---------------------------------------------------------------------------
-- The verdict
---------------------------------------------------------------------------

-- -> isUpgrade, pct (nil when it fills an empty slot), slot name, "pathwise"
function Gear.IsUpgrade(link)
	if not link then return false end
	local r = Gear.Compare(link)
	if not r or not r.usable or r.reason == "level" or r.equipped then return false, nil, nil, "pathwise" end
	local slotName = Gear.SLOT_NAMES[r.slot]
	if r.empty then return r.score > 0, nil, slotName, "pathwise" end
	if r.pct and r.pct >= (S.Get("gear.minUpgrade") or 0) * 100 and r.delta > 0 then return true, r.pct, slotName, "pathwise" end
	return false, r.pct, slotName, "pathwise"
end

-- How much better or worse, in steps rather than yes or no.
Gear.BIG = 10 -- % or more: a big upgrade
function Gear.Verdict(link)
	local r = link and Gear.Compare(link)
	if not r then return nil end
	local v = { pct = r.pct, slot = Gear.SLOT_NAMES[r.slot], minLevel = r.minLevel, score = r.score }
	if not r.usable then v.grade, v.reason = "cant", r.reason return v end
	if r.equipped then v.grade = "equipped" return v end
	local min = (S.Get("gear.minUpgrade") or 0) * 100
	local better
	if r.empty then better = r.score > 0
	else better = r.delta > 0 and r.pct ~= nil and r.pct >= min end
	if r.reason == "level" then
		v.grade = better and "later" or (r.pct and r.delta < 0 and -r.pct >= min and "worse") or "same"
	elseif r.empty then
		v.grade = better and "empty" or "same"
	elseif better then
		v.grade = r.pct >= Gear.BIG and "big" or "up"
	elseif r.pct and r.delta < 0 and -r.pct >= min then
		v.grade = "worse"
	else
		v.grade = "same"
	end
	v.changes = Gear.Changes(link, r.slot, r.oldLink)
	return v
end

-- The stats that make the difference against what you wear in that slot,
-- the ones worth most to you first: { { key, diff, value }, ... } (value =
-- diff x its weight; stats your weights give nothing are left out).
function Gear.Changes(link, slot, oldLink)
	local new = Gear.Stats(link) or {}
	oldLink = oldLink or (slot and Client.Equipped(slot))
	local old = (oldLink and oldLink ~= link and Gear.Stats(oldLink)) or {}
	local w = Gear.Weights()
	local out, keys = {}, {}
	for k in pairs(new) do keys[k] = true end
	for k in pairs(old) do keys[k] = true end
	for k in pairs(keys) do
		local diff = (new[k] or 0) - (old[k] or 0)
		local value = diff * (w[k] or 0)
		if diff ~= 0 and value ~= 0 then out[#out + 1] = { key = k, diff = diff, value = value } end
	end
	table.sort(out, function(a, b)
		if math.abs(a.value) ~= math.abs(b.value) then return math.abs(a.value) > math.abs(b.value) end
		return a.key < b.key
	end)
	return out
end

-- Clear the verdicts when what they depend on changes.
for _, ev in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED" }) do
	S.RegisterEvent(ev, function() Gear.Clear() end)
end
-- Items arrive in bursts (a full bag, the Auction House): once for a burst.
local arriving = false
S.RegisterEvent("GET_ITEM_INFO_RECEIVED", function()
	if arriving then return end
	arriving = true
	local function run() arriving = false Gear.Clear("items") end
	if C_Timer and C_Timer.After then C_Timer.After(0.2, run) else run() end
end)
S.On("SETTING_CHANGED", function(path)
	if type(path) == "string" and (path == "*" or path:find("^gear")) then cache, inUse = {}, {} end
end)
