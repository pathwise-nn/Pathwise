-- Is an item for your spec? By the item's own stats, with or without
-- Pathwise Gear.
--
--   L.Spec() -> key, label, how      your spec: chosen in the options, else Pathwise Gear's, else your
--                                    talents', else the class's usual levelling spec ("chosen" | "gear" |
--                                    "talents" | "default")
--   L.Specs() -> { { key, label }, ... }   your class's, in the order of its talent trees (then a Druid's bear)
--   L.Fits(item) -> true | false | nil      nil: no telling (the game has not loaded it, or it has no
--                                    stats, only an effect); true for what is not worn
--   L.Shows(item) -> bool            what the browser's "Show" choice lets through (loot.usable:
--                                    false everything, true your class's, "spec" your spec's)
--   L.ForgetFits()
--
-- How it decides: every stat is one the spec wants, one it does not mind
-- (Stamina, resistances, and the spec's own `soft` list), or a wasted one.
-- An item fits when the wanted stats weigh at least as much as the wasted
-- ones, points counted as an item pays for them (STATS). Then the spec's
-- hands: Arms and Retribution fight with a two-hander, the tanks with a
-- shield, a caster wants no weapon that only hits hard.
-- What each spec wants is what its Forever guides agree on, the same as
-- Pathwise Gear's weights (Pathwise_Gear/Weights.lua names them). This says
-- only "made for you or not"; how good it is stays Pathwise Gear's to say.

local ADDON, ns = ...
local L = ns.Loot
local readable = ns.Readable

-- The client's stat names (Forever's GlobalStrings) -> a key, and what one
-- point costs an item next to a point of Strength.
local STATS = {
	ITEM_MOD_STRENGTH_SHORT = { "str" }, ITEM_MOD_AGILITY_SHORT = { "agi" }, ITEM_MOD_STAMINA_SHORT = { "sta" },
	ITEM_MOD_INTELLECT_SHORT = { "int" }, ITEM_MOD_SPIRIT_SHORT = { "spi" },
	ITEM_MOD_HEALTH_SHORT = { "sta", 0.1 }, ITEM_MOD_MANA_SHORT = { "int", 0.07 },
	ITEM_MOD_ATTACK_POWER_SHORT = { "ap", 0.5 }, ITEM_MOD_MELEE_ATTACK_POWER_SHORT = { "ap", 0.5 },
	ITEM_MOD_RANGED_ATTACK_POWER_SHORT = { "rap", 0.4 }, ITEM_MOD_FERAL_ATTACK_POWER_SHORT = { "feral", 0.3 },
	ITEM_MOD_SPELL_POWER_SHORT = { "sp", 0.85 }, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = { "sp", 0.85 },
	ITEM_MOD_SPELL_HEALING_DONE_SHORT = { "heal", 0.45 },
	ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = { "spHoly", 0.7 }, ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = { "spFire", 0.7 },
	ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = { "spNature", 0.7 }, ITEM_MOD_FROST_DAMAGE_DONE_SHORT = { "spFrost", 0.7 },
	ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = { "spShadow", 0.7 }, ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = { "spArcane", 0.7 },
	ITEM_MOD_MANA_REGENERATION_SHORT = { "mp5", 2.5 }, ITEM_MOD_POWER_REGEN0_SHORT = { "mp5", 2.5 },
	ITEM_MOD_CRIT_RATING_SHORT = { "crit", 14 }, ITEM_MOD_CRIT_MELEE_RATING_SHORT = { "meleeCrit", 14 },
	ITEM_MOD_CRIT_RANGED_RATING_SHORT = { "meleeCrit", 14 }, ITEM_MOD_CRIT_SPELL_RATING_SHORT = { "spellCrit", 14 },
	ITEM_MOD_HIT_RATING_SHORT = { "hit", 10 }, ITEM_MOD_HIT_MELEE_RATING_SHORT = { "meleeHit", 10 },
	ITEM_MOD_HIT_RANGED_RATING_SHORT = { "meleeHit", 10 }, ITEM_MOD_HIT_SPELL_RATING_SHORT = { "spellHit", 10 },
	ITEM_MOD_HASTE_RATING_SHORT = { "haste", 10 }, ITEM_MOD_EXPERTISE_RATING_SHORT = { "expertise", 10 },
	ITEM_MOD_SPELL_PENETRATION_SHORT = { "pen", 0.8 }, ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = { "expertise", 0.2 },
	ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = { "defense", 1.5 }, ITEM_MOD_DODGE_RATING_SHORT = { "dodge", 12 },
	ITEM_MOD_PARRY_RATING_SHORT = { "parry", 15 }, ITEM_MOD_BLOCK_RATING_SHORT = { "block", 5 },
	ITEM_MOD_BLOCK_VALUE_SHORT = { "blockValue", 0.7 }, ITEM_MOD_EXTRA_ARMOR_SHORT = { "extraArmor", 0.1 },
	RESISTANCE1_NAME = { "resist" }, RESISTANCE2_NAME = { "resist" }, RESISTANCE3_NAME = { "resist" },
	RESISTANCE4_NAME = { "resist" }, RESISTANCE5_NAME = { "resist" }, RESISTANCE6_NAME = { "resist" },
}
local NEUTRAL = { sta = true, resist = true, extraArmor = true }
-- Crit, hit and haste are one stat for melee and spells: they say nothing
-- about whom an item was made for once it also wastes something.
local SHARED = { crit = true, hit = true, haste = true }

local function words(...)
	local t = {}
	for i = 1, select("#", ...) do for w in (select(i, ...)):gmatch("%S+") do t[w] = true end end
	return t
end
local FIGHT = "str agi ap crit meleeCrit hit meleeHit expertise haste"
local SHOOT = "agi ap rap crit meleeCrit hit meleeHit haste"
local TANK = "str agi ap defense dodge parry block blockValue hit meleeHit expertise"
local CAST = "sp int spi crit spellCrit hit spellHit haste pen"
local HEAL = "heal sp int spi mp5 crit spellCrit haste"

-- key, label (in the order of the talent trees), what it wants, what it does
-- not mind; hands: 2 only two-handers, 1 none of them; hits: a plain weapon
-- is for it; shield: it carries one.
local SPECS = {
	WARRIOR = {
		{ key = "arms", label = "Arms", want = words(FIGHT), soft = words("dodge parry"), hands = 2, hits = true },
		{ key = "fury", label = "Fury", want = words(FIGHT), soft = words("dodge parry"), hits = true },
		{ key = "protection", label = "Protection", want = words(TANK), soft = words("crit meleeCrit haste"), hands = 1, hits = true, shield = true },
	},
	PALADIN = {
		{ key = "holy", label = "Holy", want = words(HEAL), soft = words("spHoly"), shield = true },
		{ key = "protection", label = "Protection", want = words(TANK, "sp spHoly int"), soft = words("spi mp5 crit meleeCrit spellCrit spellHit haste"), hands = 1, hits = true, shield = true },
		{ key = "retribution", label = "Retribution", want = words(FIGHT), soft = words("int sp spHoly mp5 dodge parry"), hands = 2, hits = true },
	},
	HUNTER = {
		{ key = "beastmastery", label = "Beast Mastery", want = words(SHOOT), soft = words("str int spi mp5 dodge"), shoots = true },
		{ key = "marksmanship", label = "Marksmanship", want = words(SHOOT), soft = words("str int spi mp5 dodge"), shoots = true },
		{ key = "survival", label = "Survival", want = words(FIGHT), soft = words("rap int spi mp5 dodge parry"), hits = true, shoots = true },
	},
	ROGUE = {
		{ key = "assassination", label = "Assassination", want = words(FIGHT), soft = words("dodge parry"), hits = true },
		{ key = "combat", label = "Combat", want = words(FIGHT), soft = words("dodge parry"), hits = true },
		{ key = "subtlety", label = "Subtlety", want = words(FIGHT), soft = words("dodge parry"), hits = true },
	},
	PRIEST = {
		{ key = "discipline", label = "Discipline", want = words(HEAL), soft = words("spHoly") },
		{ key = "holy", label = "Holy", want = words(HEAL), soft = words("spHoly") },
		{ key = "shadow", label = "Shadow", want = words(CAST, "spShadow"), soft = words("mp5") },
	},
	SHAMAN = {
		{ key = "elemental", label = "Elemental", want = words(CAST, "spNature spFire spFrost mp5"), shield = true },
		{ key = "enhancement", label = "Enhancement", want = words(FIGHT), soft = words("int sp spNature mp5 dodge parry"), hits = true },
		{ key = "restoration", label = "Restoration", want = words(HEAL), soft = words("spNature"), shield = true },
	},
	MAGE = {
		{ key = "arcane", label = "Arcane", want = words(CAST, "spArcane"), soft = words("mp5") },
		{ key = "fire", label = "Fire", want = words(CAST, "spFire"), soft = words("mp5") },
		{ key = "frost", label = "Frost", want = words(CAST, "spFrost"), soft = words("mp5") },
	},
	WARLOCK = {
		{ key = "affliction", label = "Affliction", want = words(CAST, "spShadow"), soft = words("mp5") },
		{ key = "demonology", label = "Demonology", want = words(CAST, "spShadow spFire"), soft = words("mp5") },
		{ key = "destruction", label = "Destruction", want = words(CAST, "spFire spShadow"), soft = words("mp5") },
	},
	DRUID = {
		{ key = "balance", label = "Balance", want = words(CAST, "spNature spArcane mp5") },
		{ key = "feral", label = "Feral", want = words(FIGHT, "feral dodge"), soft = words("int spi defense"), hits = true },
		{ key = "restoration", label = "Restoration", want = words(HEAL), soft = words("spNature") },
		{ key = "bear", label = "Feral, bear", want = words(TANK, "feral crit meleeCrit haste"), soft = words("int spi"), hits = true }, -- a role, as Pathwise Gear's
	},
}
-- The usual levelling spec, before a talent says otherwise (as Pathwise Gear's).
local DEFAULT = { WARRIOR = "arms", PALADIN = "retribution", HUNTER = "beastmastery", ROGUE = "combat", PRIEST = "shadow",
	SHAMAN = "enhancement", MAGE = "frost", WARLOCK = "affliction", DRUID = "feral" }

local function class()
	local _, token = UnitClass("player")
	return readable(token)
end

function L.Specs() return SPECS[class() or ""] or {} end

local function find(key)
	for _, s in ipairs(L.Specs()) do if s.key == key then return s end end
	return nil
end

-- The tree with the most points (C_SpecializationInfo, as Forever's own
-- character frame reads it).
local function talentTree()
	local Sp = C_SpecializationInfo
	if not (Sp and Sp.GetSpecializationInfo) then return nil end
	local best, most
	for i = 1, 3 do
		local ok, _, _, _, _, _, _, points = pcall(Sp.GetSpecializationInfo, i)
		points = ok and readable(points)
		if type(points) == "number" and points > 0 and (not most or points > most) then best, most = i, points end
	end
	return best
end

local function current()
	local chosen = ns.Get("loot.spec")
	local s = type(chosen) == "table" and find(chosen[class() or ""])
	if s then return s, "chosen" end
	local own = _G.PathwiseGear
	local G = (type(own) == "table" and own.Gear) or (_G.Pathwise and _G.Pathwise.Gear) or nil
	if G and G.Spec then
		local ok, key = pcall(G.Spec)
		s = ok and find(key)
		if s then return s, "gear" end
	end
	s = L.Specs()[talentTree() or 0]
	if s then return s, "talents" end
	return find(DEFAULT[class() or ""]), "default"
end

function L.Spec()
	local s, how = current()
	if not s then return nil end
	return s.key, s.label, how
end

-- key nil: follow your talents again.
function L.SetSpec(key)
	local t = {}
	local old = ns.Get("loot.spec")
	for k, v in pairs(type(old) == "table" and old or {}) do t[k] = v end
	t[class() or ""] = key
	ns.Set("loot.spec", t)
	L.ForgetFits()
end

---------------------------------------------------------------------------
-- The verdict
---------------------------------------------------------------------------

-- What the spec makes of the item's stats: wanted, wasted, whether it has any
-- stats at all, and whether a wanted one is the spec's own (SHARED); nil when
-- the game cannot say yet.
local function weigh(item, spec)
	local f = C_Item and C_Item.GetItemStats
	if not (f and item.cached) then return nil end
	local ok, raw = pcall(f, item.link)
	if not (ok and type(raw) == "table") then return nil end
	local want, waste, any, own = 0, 0, false, false
	for name, v in pairs(raw) do
		local s = STATS[name]
		v = s and readable(v)
		if type(v) == "number" and v > 0 then
			any = true
			local points = v * (s[2] or 1)
			if spec.want[s[1]] then want, own = want + points, own or not SHARED[s[1]]
			elseif not (NEUTRAL[s[1]] or spec.soft and spec.soft[s[1]]) then waste = waste + points end
		end
	end
	return want, waste, any, own
end

local GUNS = { [2] = true, [3] = true, [16] = true, [18] = true } -- bow, gun, thrown, crossbow
local WAND = 19

local function judge(item, spec)
	if L.Kind(item) == "other" then return true end
	local weapon, shield = item.class == 2, item.class == 4 and item.subClass == 6
	local gun = weapon and GUNS[item.subClass]
	local wand = weapon and item.subClass == WAND
	local melee = weapon and not gun and not wand
	-- Its hands first: no stats needed for that.
	if shield and not spec.shield then return false end
	if melee and spec.hands == 2 and item.slot ~= "Two-hand" then return false end
	if melee and spec.hands == 1 and item.slot == "Two-hand" then return false end
	if gun and spec.shoots then return true end
	local want, waste, any, own = weigh(item, spec)
	if want == nil then return nil end
	if waste > 0 then return own and want >= waste end
	if want > 0 then return true end
	-- Nothing but Stamina, a resistance or damage.
	if melee then return spec.hits == true end
	if any or gun or wand then return true end
	return nil
end

local fits, fitsFor = {}, nil
function L.ForgetFits() fits = {} end

function L.Fits(item)
	local spec = current()
	if not spec then return nil end
	if fitsFor ~= spec then fits, fitsFor = {}, spec end
	local known = fits[item.id]
	if known ~= nil then return known end
	local v = judge(item, spec)
	-- "No telling" is asked again: the item may only not be loaded yet.
	if v ~= nil then fits[item.id] = v end
	return v
end

function L.Shows(item)
	local show = ns.Get("loot.usable")
	if not show then return true end
	if not L.Usable(item) then return false end
	return show ~= "spec" or L.Fits(item) ~= false
end
