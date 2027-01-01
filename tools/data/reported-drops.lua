-- Drops players saw in game and sent in, for bosses QuestieDB's Forever data
-- is missing them for. tools/data/loot.lua adds them to Data/Loot.lua.
--
-- How a report gets here: a player opens Pathwise Loot's options (or types
-- /pwloot export), copies the "Send the drops Pathwise lacks" line and posts
-- it. It reads:
--   PWLOOT1 <data build>; <boss id>[=<name>@<map>] k<kills>: <item id>[x<times>], ...; ...
-- Check each item before adding it: it must have dropped from that boss
-- (not a trash mob, a chest or a quest reward), and the generator checks that
-- the boss is in Forever's boss list and the item in Forever's Item table.
--
-- Nothing here may come from Wowhead or AtlasLoot: only what players saw.
--
--   { boss (encounter id), { item ids }, "who saw them, when, how" },

-- Checked against QuestieDB (b43d842): none of these has another source there.
local OWN = "leight_nn (Pathwise's author): own kills, October to December 2026, kept by Pathwise Loot"

return {
	{ 486, { 12464 }, OWN }, -- Dreamscythe
	{ 490, { 12463, 12465, 12466 }, OWN }, -- Morphaz
	{ 491, { 12465 }, OWN }, -- Hazzas
	{ 492, { 10843, 10844 }, OWN }, -- Avatar of Hakkar
	{ 493, { 10829, 10833, 10837 }, OWN }, -- Shade of Eranikus
	{ 2802, { 14631, 23200, 23201 }, OWN }, -- Doctor Theolen Krastinov
	{ 2806, { 14620, 23200 }, OWN }, -- Lady Illucia Barov
	{ 2807, { 14623 }, OWN }, -- Lord Alexei Barov
	{ 2810, { 14487, 14503, 14522, 16689, 18694, 18695 }, OWN }, -- Ras Frostwhisperer
}
