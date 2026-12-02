-- Mount Hyjal for the Horde, levels 56-59: Pathwise's own route, written by
-- hand (Polestar has no quest route for the zone). Every quest, giver and
-- objective is QuestieDB's Forever data (Data/Data.lua): goals name only the
-- quest, and the guide finds who and where from the data. The few `at`
-- places are data positions too, given where the data's own answer would be
-- wrong: Nami has a second spawn at Kaylaena's workshop, but Premiere Parts
-- sends you to her in Everlook, and Ketharas has a second spawn in Felwood.
-- The order follows one player's Pathwise Insights log (issue #123, an
-- Undead Mage who did the zone from 56 to 59), tidied so the Moonglade,
-- Everlook and Dae'gun trips are made once each. Not yet walked in game
-- from start to end.

local R = "pathwise/horde/mount-hyjal"
local KETHARAS = {2482, 73.34, 81.88}
local NAMI = {1452, 61.33, 36.92}

Pathwise.RegisterRoute({category = "Leveling", faction = "Horde", id = R, levels = {56, 59}, map = 2482, title = "Mount Hyjal", steps = {
	-- The Tainted Foothills, the lower south-east slopes
	{{"turnin", 97319, optional = true}, {"accept", 96830},
		note = "Mount Hyjal is reached from Winterspring through Darkwhisper Gorge in the south. Thark Gorax waits at the eastern edge of the Tainted Foothills; A Cousin Abroad, if you carry it, ends with him.", title = "Thark Gorax"},
	{{"accept", 94479}, {"turnin", 94479}, {"turnin", 91952, optional = true}, {"accept", 96796}, {"accept", 95568}, {"accept", 95569},
		note = "Pick up the Loose Cog on the way: the hermit Ketharas, in his cave to the south-west, wants to know about it. The Source of the Corruption, from Felwood, ends with him too.", title = "Ketharas"},
	{{"accept", 91923}, {"accept", 91754}, {"accept", 91755},
		note = "West along the lower slopes to the outpost of ancients and dryads: Thylaen and Hyacinth.", title = "The ancients' outpost"},
	{{"turnin", 96796}, {"accept", 92008}, {"accept", 92594},
		note = "North to Kaylaena Springwhisper's workshop in the Tainted Foothills. Premiere Parts is for Everlook, later.", title = "Kaylaena's workshop"},
	{{"complete", 92594}, {"complete", 91755}, {"complete", 91923},
		note = "The Tainted Shrubbery on the slopes south of the workshop gives the kindling and the Verdant Leaves both. Celastrus the Bitter roams the same slopes.", title = "The Tainted Foothills"},
	{{"turnin", 92594}, title = "Kaylaena's workshop"},
	{{"complete", 95568}, {"complete", 95569}, note = "Untainted Flowers and Hyjal Owl Eggs lie about the foothills on the way back east.", title = "Flowers and eggs"},
	{{"turnin", 95568}, {"turnin", 95569}, {"accept", 93747}, {"accept", 93759}, title = "Ketharas"},
	{{"complete", 93747}, {"complete", 93759},
		note = "Plant the Enchanted Seeds by the Ruined Ballista, the Ruined Catapult and the Ruined Flying Machine. Hyjal Stags give the venison; Scarlet Dart Tubers grow in the foothills.", title = "Seeds and stew"},
	{{"turnin", 93747}, {"turnin", 93759}, {"accept", 95611}, {"complete", 95611}, {"turnin", 95611}, {"accept", 90487}, note = "Bury the remains at Ketharas' shrine.", title = "Ketharas"},
	{{"complete", 91754}, note = "The Untainted Soil lies about the foothills west of the cave, on the way back to the outpost.", title = "Untainted Soil"},
	{{"turnin", 91923}, {"turnin", 91754}, {"turnin", 91755}, {"accept", 91770}, {"turnin", 90487}, {"complete", 91770}, {"turnin", 91770}, {"accept", 95766}, {"accept", 92959},
		{"complete", 92959}, {"turnin", 92959}, note = "Apply Hyacinth's poultice to Fraxinus. Sunderbark is the corrupted ancient Fraxinus sends you after.", title = "The ancients' outpost"},

	-- The Felblood Scar, south-west of the outpost
	{{"turnin", 95766}, {"accept", 95317}, {"accept", 95320}, note = "The Curious Crow, the strange bird in the corrupted lands on the south-west slope.", title = "The Curious Crow"},
	{{"turnin", 95320}, {"accept", 95318}, note = "North to the imprisoned demon, Felflick, at the Felblood Scar.", title = "Felflick"},
	{{"complete", 95318}, {"complete", 95317}, note = "The Ashen Acolytes around Felflick carry the experimentation notes.", title = "The Felblood Scar"},
	{{"turnin", 95318}, {"accept", 95319}, title = "Felflick"},
	{{"complete", 95319}, note = "Crystallized Fel-Slime lies in the slime pools south-west of Felflick; the one pristine crystal lies south of Felflick.", title = "Fel-slime crystals"},
	{{"turnin", 95319}, {"accept", 95378}, {"accept", 95379}, title = "Felflick"},
	{{"turnin", 95317}, {"accept", 95380}, {"accept", 96262}, {"complete", 96262}, {"turnin", 96262}, {"complete", 95380}, {"turnin", 95380}, {"accept", 95316},
		note = "The Prickly Pinecones lie under the healthy trees around the Curious Crow.", title = "The Curious Crow"},
	{{"complete", 95378}, {"complete", 95379}, {"complete", 95316},
		note = "Back to the Felblood Scar: Tyaeha Darkoath, Dazka Shadowsleep, Frezzlie Popwhiz and Brashann Grimdark, and the Ashen Reign workstations for the pinecones.", title = "The Felblood Scar"},
	{{"turnin", 95379}, {"turnin", 95378}, {"accept", 96435}, title = "Felflick"},
	{{"turnin", 96435}, {"accept", 96255}, {"complete", 96255}, note = "Throw the bones on the Bone Pile by the slime pools; the Awakened Fel Ash Slime rises there.", title = "The Bone Pile"},
	{{"turnin", 96255}, {"accept", 96322}, title = "Felflick"},
	{{"turnin", 96322}, {"turnin", 95316}, {"accept", 94782}, title = "The Curious Crow"},
	{{"accept", 96321}, note = "Velician, west of the Curious Crow.", title = "Velician"},
	{{"turnin", 96321}, {"accept", 96131}, title = "The Curious Crow"},
	{{"turnin", 96131}, {"accept", 92612}, note = "Aid from Moonglade is for later, with the trip to Everlook.", title = "Ketharas"},

	-- Elderwild and Barkskin Burrow, the west
	{{"accept", 93952}, note = "West across the mountain to Brerufa, near Barkskin Burrow.", title = "Brerufa"},
	{{"turnin", 94782}, {"accept", 92609}, {"accept", 95026}, {"accept", 92592}, {"accept", 91794}, {"accept", 95769, optional = true}, {"turnin", 96830}, {"accept", 96616},
		note = "Elderwild, the Horde camp in the north-west: Zet'gan, Kal'tinzan and Ortak Lomgok. Threading a Solution wants Bolts of Runecloth, a tailor's make.", title = "Elderwild"},
	{{"accept", 90865}, {"accept", 92100}, note = "Eluneth, and a Veteran of the Third War, south-east of Elderwild.", title = "Eluneth"},
	{{"complete", 95026}, {"complete", 92592}, {"complete", 90865},
		note = "The ruins of Mourning's Rest: Fleshflay Raveners, Forgotten Soldiers and Scourge Reanimators. Use the Survivor's Torch on the Bone Pile. The Eternal Sentries stand at the ruins' northern end.", title = "Mourning's Rest"},
	{{"turnin", 90865}, title = "Eluneth"},
	{{"turnin", 92592}, {"turnin", 95026}, {"accept", 95248}, title = "Elderwild"},
	{{"turnin", 92100}, {"accept", 96550}, {"complete", 96550}, {"turnin", 96550},
		note = "The Embroidered Scabbard lies at the overlook north-west of Elderwild; use it to hear the veteran's story.", title = "The overlook"},
	{{"complete", 93952}, {"complete", 92609}, note = "The Deadwood Den Guardians stand east of Brerufa. Hyjal Owl Nests in the woods around give the feathers.", title = "Deadwood Den"},
	{{"turnin", 93952}, {"accept", 92111}, title = "Brerufa"},
	{{"turnin", 92111}, {"accept", 93831}, {"complete", 93831}, {"turnin", 93831}, {"accept", 91697}, {"turnin", 91697}, {"accept", 93826}, {"accept", 93825}, {"accept", 93827},
		note = "Osi Mistpaw is inside Barkskin Burrow, south of Brerufa. Bear Berries grow all over western Hyjal. Elder Mistpaw, Suma Mossmane and Thobon Sapclaw are in the burrow; the harpy amulets are for later, at the Shrine of Aviana.", title = "Barkskin Burrow"},
	{{"complete", 93826}, {"complete", 93825}, note = "Deadwood Totemics and Fel-Tenders at the den; Moonveil Moss grows across the west.", title = "Deadwood Den"},
	{{"turnin", 93825}, {"turnin", 93826}, title = "Barkskin Burrow"},
	{{"accept", 93925, optional = true}, {"turnin", 93925, optional = true}, title = "Brerufa"},
	{{"turnin", 92609}, {"accept", 92446}, {"turnin", 95769, optional = true}, title = "Elderwild"},
	{{"complete", 92446}, note = "Take the rabbit carcass into the woods to the south to lure out Head Scratcher.", title = "Head Scratcher"},
	{{"turnin", 92446}, title = "Elderwild"},

	-- The middle of the mountain and the Shrine of Aviana
	{{"accept", 93615}, {"accept", 96979}, {"complete", 96979}, {"turnin", 96979}, {"accept", 96991},
		note = "East to Shalla'kal, and Galvinquam Leafsyre just south of her; the waterfall is ahead of him.", title = "Shalla'kal"},
	{{"complete", 96616}, {"complete", 93615}, note = "Hyjal Silphium grows around the Cradle of Tranquility, north of Shalla'kal. Her kittens are out in the wilds.", title = "Silphium and kittens"},
	{{"accept", 96145}, {"accept", 96296}, {"complete", 96296}, note = "Lisbael Highfeather, then the Corrupted Growth on the way to the Shrine of Aviana.", title = "Lisbael Highfeather"},
	{{"turnin", 96145}, {"turnin", 96296}, {"accept", 92147}, {"accept", 96252}, {"accept", 91883}, note = "Phoebe Highfeather and Skylord Omnuron at the Shrine of Aviana.", title = "The Shrine of Aviana"},
	{{"complete", 92147}, {"complete", 96252}, {"complete", 91883}, {"complete", 93827},
		note = "The Wormwing harpies nest north-west of the shrine: their pinfeathers and amulets, the bangles in the nests, and Zarrat Wormwing with Omnuron's Spear.", title = "The Wormwing nests"},
	{{"turnin", 92147}, {"turnin", 96252}, {"turnin", 91883}, title = "The Shrine of Aviana"},
	{{"turnin", 96616}, {"accept", 96622}, {"complete", 96622}, {"turnin", 96622}, note = "Back west: deliver the poultice to Enho and Maruke.", title = "Elderwild"},
	{{"turnin", 93827}, title = "Barkskin Burrow"},
	{{"turnin", 93615}, title = "Shalla'kal"},

	-- Dae'gun, the old Horde base in the north
	{{"accept", 92960}, {"accept", 95793}, {"accept", 96959}, note = "North to Dae'gun: Elaena Moonwhisper and Witherbeard on its western edge, Yashiro further in.", title = "Dae'gun"},
	{{"accept", 96998}, {"turnin", 91877, optional = true}, {"accept", 97009}, note = "The Troll Remains, then Maerion Thaelemaches on the north-east side. Demon Hunter's Hunter, from Azshara, ends with him.", title = "Maerion Thaelemaches"},
	{{"complete", 96959}, {"complete", 92960}, {"complete", 97009}, {"complete", 95793}, {"complete", 91794},
		note = "Light the two bonfires. Defiling Hounds give the essences and spikes; Felguard Sentinels and the Doomguard carry the Horde heraldry, and the Horde Flag stands in the ruins.", title = "Dae'gun"},
	{{"turnin", 96959}, {"accept", 96983}, {"complete", 96983}, {"turnin", 96983}, note = "Fight through Dae'gun with Yashiro.", title = "Yashiro"},
	{{"turnin", 97009}, {"accept", 97010}, {"complete", 97010}, {"turnin", 97010}, note = "Climb the Horde Mage Tower and throw an Explosive Runeshard to signal Maerion.", title = "Maerion Thaelemaches"},
	{{"turnin", 92960}, {"accept", 96003}, {"complete", 96003}, {"turnin", 96003}, {"accept", 96025}, {"turnin", 95793},
		note = "Use the Eye of Endless Influence on Bethra'zel the Feeble and Mazzogore, then kill them.", title = "Elaena Moonwhisper"},

	-- The Summit of Eternity
	{{"accept", 92533}, {"turnin", 95248}, {"turnin", 96025}, {"accept", 93584}, {"turnin", 92020, optional = true}, {"accept", 93407}, {"turnin", 96991}, {"accept", 92017}, {"accept", 93422}, {"accept", 93197},
		note = "South-east to the druids' camp on the Summit of Eternity: Toron Rockhoof, Thisalee Crow, Tiala Whitemane, Marn Euhorn, Rhylin Stonethorn and Sebelia. Hol'anyee's Big Book of Big Lizards, from Un'Goro, ends with Tiala.", title = "The Summit of Eternity"},
	{{"complete", 92533}, {"complete", 93584}, {"complete", 93407}, {"complete", 93422}, {"complete", 92017},
		note = "The Blackthorne cultists hold the summit north of the camp: their adepts, priests, outrunners and the courier. Thorn Bushes grow among them. Wildbreath Chimaeroks roam the mountain; Mountain Squallclimbers give the hippogryph feathers.", title = "The Blackthorne camp"},
	{{"turnin", 93407}, {"accept", 93547}, {"accept", 93127}, {"turnin", 92533}, {"turnin", 93422}, title = "The Summit of Eternity"},
	{{"complete", 93547}, {"complete", 93127}, note = "Plant thorn seeds by the inn, the storage tower and the trees at the camp, then wake the sentinel stones north, west and south of the cultists.", title = "Seeds and sentinels"},
	{{"turnin", 93547}, {"turnin", 93127}, {"turnin", 93584}, {"accept", 96303}, {"turnin", 92017}, {"accept", 96302}, {"accept", 92016}, {"accept", 96301}, title = "The Summit of Eternity"},
	{{"complete", 96303}, {"complete", 96302}, {"complete", 92016}, {"complete", 96301},
		note = "Release the wisps around Nordrassil, ward the air around Archimonde's remains, then go into the Well of Eternity for the roots and the Venom-dripping Heart.", title = "Nordrassil"},
	{{"turnin", 96303}, {"turnin", 96302}, {"turnin", 92016}, {"turnin", 96301}, title = "The Summit of Eternity"},

	-- Everlook and Moonglade
	{{"turnin", 92008, at = NAMI}, {"accept", 92009, at = NAMI}, {"turnin", 93197}, note = "Nami and Innkeeper Vizzie in Everlook, Winterspring.", title = "Everlook"},
	{{"turnin", 92612}, {"accept", 96209}, {"turnin", 96209}, {"accept", 95006}, {"turnin", 95006}, {"accept", 93773},
		note = "Dendrite Starblaze in Nighthaven, Moonglade, and the ancient Orokai, also in Moonglade.", title = "Moonglade"},
	{{"turnin", 93773, at = KETHARAS}, {"accept", 96930, at = KETHARAS}, {"accept", 92171, at = KETHARAS}, note = "Back to Ketharas' cave on Mount Hyjal.", title = "Ketharas"},

	-- The Wild Gods
	{{"turnin", 96930}, {"accept", 96931}, title = "The Curious Crow"},
	{{"turnin", 92171}, {"accept", 92500}, {"complete", 92500}, note = "Skylord Omnuron at the Shrine of Aviana; the Jewel of the Horizon is in the Wormwing nests north-west of it.", title = "The Shrine of Aviana"},
	{{"complete", 96931}, {"turnin", 96931}, {"accept", 96939}, {"accept", 96964}, {"accept", 96978},
		note = "Touch the Crow Effigy on the bridge overlooking the Cradle of Tranquility to call Jereman.", title = "Jereman"},
	{{"turnin", 96978}, {"accept", 93617}, {"complete", 93617}, {"turnin", 93617}, note = "Kala'th, west of the Cradle. The Predatory Hyjal Stags roam around him.", title = "Kala'th"},
	{{"turnin", 96939}, {"accept", 92317}, {"accept", 96957}, title = "Marrosis"},
	{{"complete", 92317}, {"complete", 96957}, note = "The Scourge in the ruins of Mourning's Rest carry the Drop of Stolen Life; Sun-Bleached Bonepiles lie among them.", title = "Mourning's Rest"},
	{{"turnin", 96957}, title = "Marrosis"},
	{{"accept", 91698}, {"complete", 91698}, {"turnin", 91698}, {"accept", 91696}, {"complete", 91696},
		note = "The Barkskin Matriarch is caged in Deadwood Den: a Deadwood Warden carries the key. Then lead her out.", title = "Barkskin Breakout"},
	{{"turnin", 91696}, {"accept", 93925, optional = true}, {"turnin", 93925, optional = true}, title = "Brerufa"},
	{{"turnin", 96998}, {"accept", 96999, optional = true}, {"turnin", 91794}, title = "Elderwild"},

	-- Back east: Dae'gun once more, Kaylaena, the summit
	{{"turnin", 92009}, {"accept", 92011}, note = "East across the mountain to Kaylaena's workshop.", title = "Kaylaena's workshop"},
	{{"turnin", 96964}, {"accept", 92335}, {"accept", 96971}, note = "Renalard, north of the workshop.", title = "Renalard"},
	{{"complete", 92335}, {"complete", 96971}, {"complete", 92011},
		note = "Dae'gun again: a pinch of Azgalor's Ashes from his remains, the Abandoned Supplies, and wire, scrap metal and calcified excrement from the ruined Horde base.", title = "Dae'gun"},
	{{"turnin", 96971}, title = "Renalard"},
	{{"turnin", 92011}, {"accept", 92328}, {"complete", 92328}, {"turnin", 92328}, {"accept", 92329}, {"complete", 92329}, {"turnin", 92329},
		note = "Turn the gears and connect the terminals on the Glaive Thrower, then make a commotion on the ridge south of the workshop to draw Ghansurok in.", title = "Kaylaena's workshop"},
	{{"turnin", 92317}, {"turnin", 92500}, {"turnin", 92335}, {"accept", 90647}, title = "Ketharas"},
	{{"turnin", 90647}, {"accept", 92169}, {"complete", 92169}, {"turnin", 92169}, {"accept", 92833}, {"accept", 93444},
		note = "Tiala Whitemane at the summit: use the Staff of the Mountain on the Blackthorne Pact. Fayran Elthas has Bait the Beast.", title = "The Summit of Eternity"},
	{{"complete", 92833}, {"accept", 93521}, {"complete", 93444},
		note = "Strip Ve'han Talongrasp of his power with the staff, then kill him; his research notes are on the bookshelf nearby. Kill a Nightsaber Guardian and use its haunch on the northern ridge to bait Ghansurok.", title = "Ve'han Talongrasp"},
	{{"turnin", 92833}, {"turnin", 93521}, {"turnin", 93444}, {"accept", 93848}, {"accept", 99670}, title = "The Summit of Eternity"},
	{{"turnin", 99670}, title = "Jereman"},
	{{"turnin", 93848}, title = "Ketharas"},
	{{"turnin", 96999, optional = true}, note = "Wrap Return goes to Tai'tasi in Sen'jin Village, Durotar, the next time you are there.", title = "Sen'jin Village"},
}})
