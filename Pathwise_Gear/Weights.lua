-- Pathwise Gear's default stat weights, per class and spec, for World of
-- Warcraft: Forever. Two sets: `w` while levelling, and `max` at level 60.
--
-- Level 60 (`max`, December 2026, client 1.60.1.71619):
--   * The stat ORDER of each spec follows Wowhead's Forever stat guides
--     (wowhead.com/forever/guide/classes/<class>/<spec>/stat-priority-pve-*,
--     21 November to 31 December 2026).
--   * How far apart the stats sit follows what the WoWSims project measured
--     for Forever (github.com/wowsims/forever, MIT licence, 31 December 2026),
--     rounded, with room for where the guides and the simulator disagree.
--     It has no figures for Mages, Warlocks, Holy Paladins and Restoration
--     Shamans and Druids: theirs are Pathwise's own, in the guides' order.
--     Restoration Druid rests on one guide alone.
--   * Weights are for a raid boss, below the caps (W.CAPS). Hit and
--     Expertise are worth much less above them.
-- Levelling (`w`, October 2026, Forever's beta):
--   * The order follows the Forever class guides of Icy Veins ("Level 30
--     Gear, Stat Priority") and Mobalytics; the numbers are Pathwise's own.
--     Where the guides disagree (solo or dungeons), they favour solo.
-- Nothing of those guides' text is reproduced; only the order of stats, which
-- is a fact about the game. Forever's own rules that are in here: Hit and
-- Crit are one stat for melee, ranged and spells; Spell Power is damage and
-- healing; plain attack power counts for ranged; Survival Hunters fight in
-- melee; Paladins' Champion of the Light, Enhancement's Mental Dexterity and
-- Hunters' Careful Aim make Intellect worth more; a Druid's forms use the
-- weapon's DPS; a point of Stamina is 15 health.
--
-- Units: base stats per point; crit, hit, spellCrit, spellHit, expertise,
-- haste, dodge, parry, block per 1% (items give points: W.RATING turns them
-- into percent); defense per point; dps and rdps per 1 weapon DPS (dps =
-- melee weapons, rdps = bows, guns, crossbows, thrown and wands); sp = spell
-- damage of every school, spFire etc. one school (the spec's own schools
-- count as sp unless said otherwise), heal = healing, power = Spell Power
-- (sp and heal together), pierce = Spell Piercing.

local _, ns = ...
local W = {}
ns.Weights = W

-- Points of a stat on an item that make 1%: the client's own table
-- (gametables/combatratings.txt, build 1.60.1.71619; the same at every level
-- from 1 to 60), and the client's name for it (CR_*, PaperDollFrame.lua).
W.RATING = { hit = 10, spellHit = 10, rangedHit = 10, crit = 14, spellCrit = 14, rangedCrit = 14, haste = 10, expertise = 10,
	dodge = 12, parry = 15, block = 5 }
W.RATING_INDEX = { dodge = 3, parry = 4, block = 5, hit = 6, rangedHit = 7, spellHit = 8, crit = 9, rangedCrit = 10, spellCrit = 11,
	haste = 18, expertise = 24 }

-- Against a raid boss (level 63): where a stat stops being worth its weight.
W.CAPS = { meleeHit = 8, dualHit = 27, spellHit = 17, expertise = 6.5, defense = 440 }

-- From this level the `max` weights count.
W.MAX_LEVEL = 60

W.SOURCES = {
	{ name = "Wowhead: WoW Forever stat guides", url = "https://www.wowhead.com/forever/guides/classes" },
	{ name = "WoWSims: WoW Forever simulator (MIT)", url = "https://github.com/wowsims/forever" },
	{ name = "Icy Veins: WoW Forever class guides", url = "https://www.icy-veins.com/wow-forever/all-class-guides" },
	{ name = "Mobalytics: WoW Forever class guides", url = "https://mobalytics.gg/wow-forever/classes" },
	{ name = "Warcraft Tavern: WoW Forever stats guide", url = "https://www.warcrafttavern.com/forever/guides/stats/" },
}

-- Each spec: key, label, schools (its spell damage schools), and its
-- weights. `note` says what the guides agree on, shown in the Gear panel
-- (`maxNote` at level 60). `tree = false`: a role, not a talent tree, so it
-- is only used when chosen.
local SPEC = {
	WARRIOR = {
		{ key = "arms", label = "Arms", maxNote = "Hit to 8%, then Expertise and Crit, Strength, Agility, Haste",
			note = "Weapon damage, then Hit, Crit, Strength, Agility",
			w = { dps = 8.5, hit = 16, expertise = 12, crit = 14, str = 1, ap = 0.5, agi = 0.7, sta = 0.45, armor = 0.01, dodge = 2, parry = 2 },
			max = { dps = 7.6, hit = 20, expertise = 12, crit = 14, haste = 6, str = 1, ap = 0.45, agi = 0.78, sta = 0.15, armor = 0.005 } },
		{ key = "fury", label = "Fury", maxNote = "Hit to 8%, then Expertise and Crit, Strength, Agility",
			note = "Weapon damage, then Hit, Crit, Strength, Agility",
			w = { dps = 8, hit = 18, expertise = 13, crit = 15, str = 1, ap = 0.5, agi = 0.75, sta = 0.4, armor = 0.01, dodge = 2, parry = 2 },
			max = { dps = 5.5, hit = 16, expertise = 12, crit = 13.5, haste = 9, str = 1, ap = 0.45, agi = 0.77, sta = 0.15, armor = 0.005 } },
		{ key = "protection", label = "Protection", maxNote = "Stamina, Defense to 440, Hit to 8% and Expertise to 6.5%, Armour, Agility",
			note = "Weapon damage and Hit for threat, Strength, then Armour and Stamina",
			w = { dps = 5, hit = 10, expertise = 8, crit = 6, str = 1, ap = 0.5, agi = 0.8, armor = 0.06, sta = 0.75, defense = 1, dodge = 5, parry = 5, block = 3, blockValue = 0.3 },
			max = { sta = 1, defense = 0.9, expertise = 11, hit = 8, crit = 5.5, haste = 3, armor = 0.08, agi = 0.55, str = 0.5, ap = 0.25, blockValue = 0.7, block = 1, dodge = 3, parry = 3.5, dps = 1.5 } },
	},
	PALADIN = {
		{ key = "holy", label = "Holy", schools = { "spHoly" }, maxNote = "Healing, Intellect, Crit, then Spirit and MP5",
			note = "Healing, Intellect, MP5, Crit, Haste, Spirit",
			w = { heal = 1, int = 0.9, mp5 = 1.8, spellCrit = 7, haste = 5, spi = 0.6, sta = 0.3, sp = 0.15 },
			max = { heal = 1, int = 0.7, spellCrit = 17, haste = 14, spi = 0.25, mp5 = 0.6, sp = 0.05, sta = 0.1 } },
		{ key = "protection", label = "Protection", schools = { "spHoly" }, maxNote = "Stamina, Spell power, Hit to 8%, Defense to 440, Armour, Expertise",
			note = "Strength, Stamina, Spell power, Intellect, Block, Hit",
			w = { str = 1, ap = 0.5, sta = 0.9, sp = 0.8, int = 0.6, block = 3, blockValue = 0.4, hit = 8, defense = 0.8, armor = 0.04, agi = 0.5, spi = 0.2, dps = 3 },
			max = { sta = 1, defense = 0.95, sp = 0.35, hit = 7, expertise = 5, armor = 0.07, agi = 0.45, dodge = 5, parry = 5, block = 1.6, blockValue = 0.4, crit = 3, haste = 2, str = 0.2, ap = 0.1, int = 0.1, dps = 1 } },
		{ key = "retribution", label = "Retribution", schools = { "spHoly" }, maxNote = "Hit to 8%, Expertise, Crit, Haste, weapon damage, Strength, Spell power",
			note = "Weapon damage, Hit, Crit, Strength; Intellect over Agility with Champion of the Light",
			w = { dps = 8, hit = 14, expertise = 10, crit = 12, str = 1, ap = 0.5, sp = 0.6, int = 0.6, agi = 0.55, sta = 0.4, spi = 0.25, mp5 = 1 },
			max = { dps = 6, hit = 25, expertise = 19, crit = 14.3, haste = 8, str = 1, agi = 0.7, sp = 0.65, ap = 0.42, int = 0.43, sta = 0.15 } },
	},
	HUNTER = {
		{ key = "beastmastery", label = "Beast Mastery", maxNote = "Hit to 8%, Crit, Haste, Agility, Intellect, Attack power",
			note = "Ranged weapon damage, Hit, Agility, Crit, Intellect",
			w = { rdps = 9, hit = 14, agi = 1, crit = 12, rap = 0.45, ap = 0.45, str = 0.3, int = 0.45, spi = 0.2, sta = 0.3, mp5 = 1 },
			max = { rdps = 5, hit = 13.2, crit = 12.2, haste = 8.4, agi = 1, int = 0.7, rap = 0.35, ap = 0.35, spi = 0.2, mp5 = 0.6, sta = 0.15 } },
		{ key = "marksmanship", label = "Marksmanship", maxNote = "Hit to 8%, Crit, Haste, Agility, Intellect (Careful Aim), Attack power",
			note = "Ranged weapon damage, Hit, Agility, Crit; Intellect adds damage (Careful Aim)",
			w = { rdps = 9, hit = 14, agi = 1, crit = 13, rap = 0.45, ap = 0.45, int = 0.7, spi = 0.2, sta = 0.3, mp5 = 1 },
			max = { rdps = 5, hit = 13.2, crit = 12.2, haste = 8.4, agi = 1, int = 0.8, rap = 0.35, ap = 0.35, spi = 0.2, mp5 = 0.6, sta = 0.15 } },
		{ key = "survival", label = "Survival (melee)", maxNote = "Hit to 8%, Crit, Haste, Agility, Intellect, Strength",
			note = "Melee weapon damage, Hit, Agility, Crit, Strength",
			w = { dps = 8.5, rdps = 2, hit = 14, expertise = 10, agi = 1, crit = 12, str = 0.6, ap = 0.45, int = 0.3, spi = 0.15, sta = 0.3 },
			max = { dps = 5.5, rdps = 2.5, hit = 19, expertise = 13, crit = 14, haste = 9, agi = 1, int = 0.6, str = 0.35, ap = 0.34, spi = 0.15, sta = 0.15 } },
	},
	ROGUE = {
		{ key = "assassination", label = "Assassination", maxNote = "Hit to 8%, Expertise to 6.5%, Agility, Crit, Haste, Strength",
			note = "Weapon damage, Hit and Expertise, Agility, Crit, Strength",
			w = { dps = 9, hit = 18, expertise = 14, agi = 1, ap = 0.5, crit = 14, str = 0.55, sta = 0.35, dodge = 2 },
			max = { dps = 5, hit = 14, expertise = 13.5, crit = 13.2, haste = 9.4, agi = 1, str = 0.53, ap = 0.49, sta = 0.15 } },
		{ key = "combat", label = "Combat", maxNote = "Hit to 8%, Expertise to 6.5%, Agility, Crit, Haste, Strength",
			note = "Weapon damage, Hit and Expertise, Agility, Crit, Strength",
			w = { dps = 9.5, hit = 19, expertise = 15, agi = 1, ap = 0.5, crit = 12, str = 0.55, sta = 0.35, dodge = 2 },
			max = { dps = 5.5, hit = 13.8, expertise = 13, crit = 12.1, haste = 8.8, agi = 1, str = 0.56, ap = 0.51, sta = 0.15 } },
		{ key = "subtlety", label = "Subtlety", maxNote = "Hit to 8%, Expertise to 6.5%, Agility, Crit, Haste, Strength",
			note = "Weapon damage, Hit and Expertise, Agility, attack power, Crit",
			w = { dps = 9, hit = 17, expertise = 13, agi = 1, ap = 0.55, crit = 11, str = 0.55, sta = 0.4, dodge = 2 },
			max = { dps = 5.4, hit = 13, expertise = 12.5, crit = 11.8, haste = 7.4, agi = 1, str = 0.57, ap = 0.52, sta = 0.15 } },
	},
	PRIEST = {
		{ key = "discipline", label = "Discipline", schools = { "spHoly" }, maxNote = "Healing, Intellect, Spirit, Crit",
			note = "Healing, MP5, Spirit, Intellect, Crit",
			w = { heal = 1, mp5 = 1.8, spi = 0.9, int = 0.8, spellCrit = 5, sp = 0.3, sta = 0.3, rdps = 2 },
			max = { heal = 1, int = 0.3, spi = 0.22, spellCrit = 8, haste = 1.5, mp5 = 0.45, sp = 0.05, sta = 0.1 } },
		{ key = "holy", label = "Holy", schools = { "spHoly" }, maxNote = "Healing, Intellect, Spirit, MP5, Crit",
			note = "Healing, MP5, Spirit, Intellect, Crit",
			w = { heal = 1, mp5 = 1.8, spi = 0.85, int = 0.8, spellCrit = 4, sp = 0.2, sta = 0.3, rdps = 1.5 },
			max = { heal = 1, int = 0.34, spi = 0.3, spellCrit = 4, haste = 4.8, mp5 = 0.6, sp = 0.05, sta = 0.1 } },
		{ key = "shadow", label = "Shadow", schools = { "spShadow" }, maxNote = "Hit to 17%, Crit, Spell power, Spell Piercing, Intellect",
			note = "Spell power, Crit, Hit, Intellect, Spirit",
			w = { sp = 1, spellCrit = 9, spellHit = 9, int = 0.6, spi = 0.55, sta = 0.4, mp5 = 1.2, rdps = 2.5 },
			max = { sp = 1, pierce = 2.4, spellHit = 14, spellCrit = 13.5, haste = 1, int = 0.26, spi = 0.05, sta = 0.1, mp5 = 0.1, rdps = 0.3 } },
	},
	SHAMAN = {
		{ key = "elemental", label = "Elemental", schools = { "spNature", "spFire", "spFrost" }, maxNote = "Haste, Hit to 17%, Crit, Spell Piercing, Spell power, Intellect",
			note = "Spell power, Crit, Hit, Intellect, MP5",
			w = { sp = 1, spellCrit = 11, spellHit = 10, int = 0.65, mp5 = 1.4, spi = 0.35, sta = 0.45 },
			max = { sp = 1, spNature = 0.7, spFire = 0.3, spFrost = 0.05, pierce = 1.8, haste = 12.3, spellHit = 11.8, spellCrit = 8.5, int = 0.2, spi = 0.02, mp5 = 0.05, sta = 0.1 } },
		{ key = "enhancement", label = "Enhancement", schools = { "spNature" }, maxNote = "Hit to 8%, Expertise to 6.5%, Crit, Haste, Intellect (Mental Dexterity), Strength",
			note = "Weapon damage, Hit, Crit, Strength, Intellect (Mental Dexterity), Agility",
			w = { dps = 8, hit = 14, expertise = 10, crit = 12, str = 1, ap = 0.5, int = 0.7, agi = 0.6, spi = 0.2, sp = 0.2, sta = 0.35, mp5 = 1 },
			max = { dps = 6.5, hit = 30, expertise = 21, crit = 17.5, haste = 11.4, str = 1, int = 0.98, agi = 0.7, sp = 0.6, ap = 0.45, spi = 0.05, sta = 0.15 } },
		{ key = "restoration", label = "Restoration", maxNote = "Healing, Crit, Haste, Intellect, Spirit, MP5",
			note = "Healing, Crit, Intellect, Spirit, MP5",
			w = { heal = 1, spellCrit = 9, int = 0.85, spi = 0.6, mp5 = 1.8, sta = 0.45 },
			max = { heal = 1, spellCrit = 14, haste = 13, int = 0.8, spi = 0.35, mp5 = 0.6, sp = 0.05, sta = 0.1 } },
	},
	MAGE = {
		{ key = "arcane", label = "Arcane", schools = { "spArcane" }, maxNote = "Hit to 17%, Spell power, Crit, Haste, Spell Piercing, Intellect",
			note = "Hit, then Spirit, Intellect, Spell power, Crit",
			w = { sp = 1, spellHit = 14, spi = 0.75, int = 0.7, spellCrit = 8, sta = 0.35, rdps = 2 },
			max = { sp = 1, spArcane = 0.7, spFire = 0.3, pierce = 2.3, spellHit = 12, spellCrit = 11, haste = 10.8, int = 0.6, spi = 0.03, sta = 0.1, rdps = 0.3 } },
		{ key = "fire", label = "Fire", schools = { "spFire" }, maxNote = "Hit to 17%, Spell power (Fire), Crit, Haste, Spell Piercing, Intellect",
			note = "Hit, Spell power, Crit, Spirit, Intellect",
			w = { sp = 1, spellHit = 14, spellCrit = 11, spi = 0.6, int = 0.55, sta = 0.35, mp5 = 1, rdps = 2 },
			max = { sp = 1, spFire = 0.95, pierce = 2.1, spellHit = 12, spellCrit = 10.8, haste = 9.2, int = 0.3, spi = 0.02, sta = 0.1, rdps = 0.3 } },
		{ key = "frost", label = "Frost", schools = { "spFrost" }, maxNote = "Hit to 17% (talents give 5-6%), Crit, Spell power (Frost), Intellect",
			note = "Hit, Spell power (Frost), Crit, Spirit, Intellect",
			w = { sp = 1, spellHit = 14, spellCrit = 9, spi = 0.6, int = 0.55, sta = 0.4, rdps = 2 },
			max = { sp = 1, spFrost = 0.88, spArcane = 0.1, pierce = 2.1, spellHit = 11.4, spellCrit = 10, haste = 9.8, int = 0.2, spi = 0.01, sta = 0.1, rdps = 0.3 } },
	},
	WARLOCK = {
		{ key = "affliction", label = "Affliction", schools = { "spShadow" }, maxNote = "Spell power (Shadow), Crit, Hit (12% from gear), Haste, Intellect",
			note = "Spell power, Hit, Crit, Intellect, Spirit (Life Tap), Haste",
			w = { sp = 1, spellHit = 12, spellCrit = 6, int = 0.5, spi = 0.55, haste = 5, sta = 0.45, rdps = 2 },
			max = { sp = 1, spShadow = 0.97, spFire = 0.03, pierce = 1.3, spellCrit = 10.2, spellHit = 10, haste = 9.6, int = 0.26, spi = 0.05, sta = 0.12, rdps = 0.3 } },
		{ key = "demonology", label = "Demonology", schools = { "spShadow", "spFire" }, maxNote = "Spell power, Hit to 17% (less with Suppression), Crit, Haste, Intellect",
			note = "Spell power, Hit, Intellect, Crit, Spirit (Life Tap), Haste",
			w = { sp = 0.95, spellHit = 11, int = 0.55, spellCrit = 5, spi = 0.5, haste = 4, sta = 0.6, rdps = 2 },
			max = { sp = 1, spShadow = 0.9, spFire = 0.6, pierce = 1.3, spellHit = 13, spellCrit = 10, haste = 9.8, int = 0.2, spi = 0.05, sta = 0.12, rdps = 0.3 } },
		{ key = "destruction", label = "Destruction", schools = { "spFire", "spShadow" }, maxNote = "Spell power (Fire), Hit (12% from gear), Crit, Haste, Intellect",
			note = "Spell power, Hit, Haste, Crit, Spirit (Life Tap)",
			w = { sp = 1, spellHit = 12, haste = 9, spellCrit = 9, spi = 0.5, int = 0.45, sta = 0.4, rdps = 2 },
			max = { sp = 1, spFire = 0.9, spShadow = 0.6, pierce = 1.5, spellHit = 9.6, spellCrit = 9, haste = 7.5, int = 0.18, spi = 0.05, sta = 0.12, rdps = 0.3 } },
	},
	DRUID = {
		{ key = "balance", label = "Balance", schools = { "spNature", "spArcane" }, maxNote = "Spell Piercing, Hit to 17%, Crit, Haste, Spell power (Arcane, Nature), Intellect",
			note = "Intellect, Spell power, Spirit, MP5, Crit",
			w = { int = 1, sp = 0.95, spi = 0.7, mp5 = 1.4, spellCrit = 7, haste = 5, spellHit = 8, sta = 0.35 },
			max = { sp = 1, spArcane = 0.62, spNature = 0.38, pierce = 2, spellHit = 11.5, spellCrit = 10.3, haste = 10, int = 0.24, spi = 0.03, mp5 = 0.1, sta = 0.1 } },
		{ key = "feral", label = "Feral", maxNote = "Crit, Hit to 8%, Expertise to 6.5%, Haste, weapon damage, Agility and Strength",
			note = "Hit, Crit, Strength, Agility, Stamina",
			w = { dps = 5, hit = 14, expertise = 10, crit = 12, str = 1, ap = 0.5, agi = 0.8, sta = 0.6, armor = 0.02, feral = 0.5, int = 0.25, spi = 0.2, dodge = 4, defense = 0.4 },
			max = { dps = 3.2, hit = 9.5, crit = 11, expertise = 8.2, haste = 3.6, agi = 1, str = 0.9, ap = 0.38, feral = 0.38, sta = 0.15, armor = 0.003, int = 0.08 } },
		{ key = "restoration", label = "Restoration", maxNote = "Spirit, Healing, Crit, Haste, MP5, Intellect",
			note = "Intellect, Healing, Spirit, MP5, Crit",
			w = { heal = 1, int = 0.95, spi = 0.7, mp5 = 1.6, spellCrit = 5, haste = 4, sta = 0.3 },
			max = { heal = 1, spi = 1, spellCrit = 9, haste = 8, mp5 = 0.9, int = 0.4, sp = 0.05, sta = 0.1 } },
		-- Bears: chosen by hand (the Feral tree is a cat's until you say so).
		{ key = "bear", label = "Feral, bear", tree = false, maxNote = "Stamina, Defense to 440, Armour, Agility; Expertise, Hit and Crit for threat",
			note = "Stamina and Armour, Strength, Agility, Dodge, Hit",
			w = { sta = 1, armor = 0.06, str = 0.75, agi = 0.7, ap = 0.35, feral = 0.35, dps = 4, hit = 9, expertise = 8, crit = 7, dodge = 5, defense = 0.6, haste = 3 },
			max = { sta = 1, armor = 0.15, defense = 0.88, agi = 0.45, str = 0.49, ap = 0.22, feral = 0.22, dps = 3, hit = 7, expertise = 13, crit = 5.1, haste = 3.6, dodge = 2.5 } },
	},
}

-- The usual levelling spec, used before talents say otherwise.
W.DEFAULT = { WARRIOR = "arms", PALADIN = "retribution", HUNTER = "beastmastery", ROGUE = "combat", PRIEST = "shadow",
	SHAMAN = "enhancement", MAGE = "frost", WARLOCK = "affliction", DRUID = "feral" }

function W.Specs(class) return SPEC[class] or {} end

function W.Spec(class, key)
	for _, s in ipairs(SPEC[class] or {}) do if s.key == key then return s end end
end

-- The weights of one spec at a level (yours when left out: levelling), scaled
-- so its best stat point is 1.0, with what follows from them filled in: a
-- spec's schools as spell damage, one crit and one hit for melee, ranged and
-- spells, Spell Power as damage and healing together, and health and mana
-- from Stamina and Intellect (15 health, 15 mana a point).
function W.For(class, key, level)
	local s = W.Spec(class, key or W.DEFAULT[class])
	if not s then return nil end
	local w = {}
	for k, v in pairs((level or 0) >= W.MAX_LEVEL and s.max or s.w) do w[k] = v end
	if w.sp then for _, school in ipairs(s.schools or {}) do w[school] = w[school] or w.sp end end
	if w.spellCrit then w.crit = w.crit or w.spellCrit end
	if w.spellHit then w.hit = w.hit or w.spellHit end
	if w.rdps and w.rap then w.rangedHit, w.rangedCrit = w.hit, w.crit end
	local top = 0
	for _, k in ipairs({ "str", "agi", "int", "sta", "spi", "sp", "heal", "ap", "rap" }) do
		if (w[k] or 0) > top then top = w[k] end
	end
	if top > 0 and top ~= 1 then for k, v in pairs(w) do w[k] = math.floor(v / top * 1000 + 0.5) / 1000 end end
	w.power = W.Power(w)
	if w.sta then w.health = w.health or w.sta / 15 end
	if w.int then w.mana = w.mana or w.int / 15 end
	return w
end

-- What a point of Spell Power is worth: it adds to damage and to healing.
function W.Power(w)
	return w.power or ((w.sp or 0) + (w.heal or 0))
end

-- What each class can wear and wield (the client's SkillRaceClassInfo table,
-- build 1.60.1.71619: Rogues use one-handed axes, Druids polearms).
-- Armour subclass: 1 cloth, 2 leather, 3 mail, 4 plate; mail and plate from
-- level 40 for the classes that learn them. Weapon subclasses: 0/1 axe,
-- 2 bow, 3 gun, 4/5 mace, 6 polearm, 7/8 sword, 10 staff, 13 fist, 15 dagger,
-- 16 thrown, 18 crossbow, 19 wand. Relics: 7 libram, 8 idol, 9 totem.
local function set(...)
	local t = {}
	for i = 1, select("#", ...) do t[select(i, ...)] = true end
	return t
end
W.WEAR = {
	WARRIOR = { armor = 3, at40 = 4, shield = true, weapons = set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18) },
	PALADIN = { armor = 3, at40 = 4, shield = true, relic = 7, weapons = set(0, 1, 4, 5, 6, 7, 8) },
	HUNTER = { armor = 2, at40 = 3, weapons = set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18) },
	ROGUE = { armor = 2, weapons = set(0, 2, 3, 4, 7, 13, 15, 16, 18) },
	PRIEST = { armor = 1, weapons = set(4, 10, 15, 19) },
	SHAMAN = { armor = 2, at40 = 3, shield = true, relic = 9, weapons = set(0, 1, 4, 5, 10, 13, 15) },
	MAGE = { armor = 1, weapons = set(7, 10, 15, 19) },
	WARLOCK = { armor = 1, weapons = set(7, 10, 15, 19) },
	DRUID = { armor = 2, relic = 8, weapons = set(4, 5, 6, 10, 13, 15) },
}
