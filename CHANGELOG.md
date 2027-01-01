# Changelog

All notable changes to Pathwise. Versions follow `major.minor.patch`; set a
new one with `npm run set-version -- <x.y.z>`, which turns "Unreleased" into
that version's section.

## Unreleased

## 0.3.36 (2027-01-01)

Every Pathwise addon gone through against Forever's live client
(1.60.1.71619), with QuestieDB's newest data (31 December). Not checked in
game.

### Pathwise Loot: loot for your spec, and fewer empty bosses
- Show > For my spec: only gear made for your spec, going by each item's own
  stats, weapon and shield. Pick your spec in the options, or let it follow
  your talents. Under Everything, gear for another spec says so.
- 333 of the 368 bosses have loot now (302 before), with 2,410 drops (2,051
  before). Loot that lies in a boss's chest is listed under the boss.
- Rares and others: a page after each instance's bosses with what its rare
  spawns and named monsters drop.
- The 35 bosses still empty have no drops in any source we can use. They fill
  in as you play; /pwloot export sends us what you saw.

### Pathwise Gear: icons, and advice that fits level 60
- Every item card shows the item's icon at once, with its quality as a rim;
  empty slots show the slot's own picture.
- Stat weights for level 60 beside the leveling ones, and Hit, Crit, Haste and
  the other ratings counted in percent, as Forever's items give them.
- Spell damage of one school only counts for a spec that casts it. Relics only
  count for the class that carries them.
- Best in Slot no longer tells you to chase something worse than what you
  wear, and no longer calls it best in slot when it lands in your bags. Rings
  go against the weaker one, and a one-hander and off hand against your
  two-hander together.

### Pathwise Heal
- Each raid group is its own column, and someone who joins in the middle of a
  fight has a frame.
- Fading out of range works again in a fight.
- "Hide the game's frames" hides the party frames too.
- Clicks use the game's own action button, and learning a spell no longer
  resets clicks it doesn't change.
- Much less work per health change in a raid.
- Button 5 for Priests is Divine Grace (no class has Binding Heal in Forever);
  Holy Paladins get Light's Vigil on Shift + middle.

### Pathwise UI
- Your buffs, your target's and your party's keep showing and counting down
  in a fight, drawn by the game's own aura display.
- Cooldowns on the action bars keep running in a fight.
- The button to leave a vehicle or flight and a shaman's totems no longer
  vanish with the game's frames. Quick Keybind works on Pathwise's bars.
- Nameplates: an interrupted cast turns red, and casts that can't be
  interrupted keep their color in a fight.
- Korean and Chinese use the game's font, as ours has none of their letters.
- Dragging a slider in the options no longer lets go by itself, and a fight
  that starts while you move frames puts them back to work.
- Exalted shows the faction's name on a full bar.

### Pathwise Encounters
- Hyjal Summit and The Barrow Deeps are recognised, boss by boss.
- Every timer bar has its own picture.
- A break the game won't send to the group says so, and groups made by the
  Group Finder get it too.
- The options for the game's own timeline and warnings show only when the
  game has them.

### Pathwise: Leveling & Professions
- Quests, monsters and items brought up to date. The Mount Hyjal routes take
  two quests only once they are open.
- At 60 a route no longer waits at "Grind to 60", and the guide no longer
  counts XP.
- Setting your hearthstone finishes its step in every language, and a "go to"
  step ends where it leads with the arrow and compass hidden too.
- A recipe you just learned is known at once, and looking at another player's
  profession no longer changes your own list.
- The quest item button can no longer get the guide blocked in a fight.

### Pathwise Bags
- Escape closes the bags without opening the game menu. A mailbox or vendor
  closes only the bags it opened.
- "Sold N items" counts what the vendor really took.
- Loot shows up during a fight, new items keep their glow until you've looked,
  and locked items are grey.

### Pathwise Insights
- A /reload or quick relog goes on with the same session.
- Kills in dungeons count, and time at 60 no longer lowers your XP per hour.
- Old trails are thinned, so the saved file stays small.

## 0.3.35 (2026-12-23)

Brought up to date with Forever's live client (1.60.1.71619). Not checked in
game.

### Pathwise: professions
- Recipe book > Your plan: pick a goal, and it works out the cheapest way
  there from your skill, craft by craft, with a shopping list. It counts what
  you already carry, what you can make on the way, and Auction House prices
  you have seen (or Auctionator's and TSM's).
- Recipe book > All recipes: every recipe your professions have, with a
  search, and Known, Missing and Gives skill filters. Click one for its
  materials, what they cost, where to learn it and who of your characters
  knows it.

### Pathwise Gear: your whole character
- Your gear (/pwgear plan): every slot side by side, what you wear against
  the best you can get now, in 5 levels or at 60, and how close you are.
- Where to go next: the zones, dungeons, vendors and crafts that add the most
  to your gear, sure things first. One click tracks everything there and
  shows the way.
- "Loading items" no longer waits forever for items the game doesn't have.

### Pathwise Loot: what to run
- For you (/pwloot worth): the dungeons and raids at your level, ranked by
  the upgrades and wishlist items in them for you.
- A line in chat when an upgrade or a wishlist item is up for a roll. It
  never rolls for you, and can be turned off.
- Dungeon levels are now the game's own.

### Quests and dungeons
- Dungeon levels, wings too, are the game's own, from its Group Finder.
- 104 quests that aren't in Forever are no longer suggested, and six quests
  have the level players saw.

## 0.3.34 (2026-12-22)

Not checked in game.

### All addons: no more invisible text
- Text could be missing the first time you opened a window, until a /reload.
  The game loads a font the first time it draws it, and text written before
  that stayed blank. The fonts the windows use are now loaded while you log
  in, and any text still drawn too early is drawn again by itself.
- Pathwise itself is covered too; before, only its buttons were.
- Buttons and rows measured before their font was there are sized again.

## 0.3.33 (2026-12-22)

Brought up to date with Forever's live client (1.60.1.71542) and QuestieDB's
newest data (22 December). Not checked in game.

### Pathwise Loot: Hyjal Summit and The Barrow Deeps
- 17 of the two raids' 22 bosses now list what they drop (none did before).
  The other five fill in from the drops you and your group see.

### Pathwise
- Hyjal Summit and The Barrow Deeps are in the dungeon and raid list, with
  their entrances.
- 20 more quests, and corrections to 72 others: who gives them and takes them
  in, where to go, which classes can do them.
- Alchemy: seven recipes from skill 250 take fewer herbs, as in the game now
  (Major Mana Potion: 2 Dreamfoil and 1 Icecap). Major Spellblasting and
  Major Frenzy Potion take a Crystal Vial, not an Imbued Vial.
- Blacksmithing 1-300: Sentinel's Sabatons take 12 Thorium Bars, not 20, so
  the route asks for 2,352 bars instead of 2,560.

### Pathwise Heal
- Create a keybind no longer makes a call the game can block in a fight.
- If a fight starts while it waits for a key, it stops waiting, so the key
  you press to move or cast isn't taken as the new keybind.

## 0.3.32 (2026-12-21)

### Pathwise Heal: keybinds, like the game's own
- Clicks and hover keys are now one list, Keybinds, under /pwheal >
  Healing. Click Create a keybind, press what you want, then type or drag
  its spell. Press a mouse button on the box (left, right, middle, 4 or 5),
  roll the mouse wheel, or press a key, alone or with any of Shift, Ctrl and
  Alt (two or three at once work too: Ctrl + Shift + Mouse button 4).
- A mouse button is that click on a frame. A key or the mouse wheel casts on
  whoever your mouse is over, in a fight too; over a healing frame it takes
  the place of what it does elsewhere (the wheel casts there instead of
  zooming). Keys are kept per spec, up to 10, as hover keys were.
- The × beside a keybind removes it. One you press that's already in the
  list says so.
- Everything you had set is kept and shows in the list.
- The tooltip over a healing frame lists what your keybinds do: hover for
  the plain ones, hold Shift, Ctrl or Alt and it changes to theirs. Turn it
  off with Show them in the tooltip.
- Not checked in game.

### Pathwise Heal: profiles
- Keep different spells for different purposes, in profiles you name
  yourself. Each profile has its own keybinds and spec.
- Under /pwheal > Healing > Profiles, click Create a profile, name it and
  Save. It joins the list and starts empty: make its keybinds, or Use the
  preset to fill it. The clicks you had become the Default profile, unchanged.
- Switch with the Profile dropdown, or /pwheal profile and its name (a
  macro works too; /pwheal profile alone lists them). Switched in a fight,
  the frames keep the old clicks until it ends.
- Delete a profile from the same place (it asks twice); the last one stays.
- Profiles belong to the character, like the clicks always have.
- Not yet checked in game.

### Forever's new raids
- Pathwise Loot: Hyjal Summit is listed as a 20-player raid and The Barrow
  Deeps as a 10-player one (the client says 0 players; the sizes are from
  Blizzard's raid announcement). Their bosses are listed, but not their
  drops: Forever keeps those on its servers. Kill a boss there with Pathwise
  Loot on and every drop you see is listed under it.
- Pathwise: **Onyxia's Lair** is in the guide's dungeons and raids for your
  level (level 60, its entrance in Dustwallow Marsh, its attunement quest).
  It was left out before: QuestieDB has only Onyxia and her whelps in it,
  too few monsters for the old rule.
- Pathwise Encounters: a boss it doesn't know, fought in a raid-sized group
  (10 or more), is a raid fight: its header, time, kill or wipe line and
  pull history, even with the header for other bosses off. The game's own
  encounter timeline shows as before. No timers of Pathwise's own for the
  new raids yet: there is no source for their abilities.
- Pathwise Gear on its own (without Pathwise): quest rewards from 692
  quests for one faction's races show in Best in Slot (Level) again. Gear's
  copy of the data had their race lists broken (a number too big for the
  tool that built it), which hid them from every race but Forever's new ones.
- Not checked in game.

## 0.3.31 (2026-12-17)

### Pathwise Heal: buffs and debuffs stay on in a fight
- In a fight the healing frames now use Blizzard's aura containers (new in
  Forever 1.60), which can show auras the game hides from addons. The rows
  look the same in and out of a fight:
  - Buffs (top right): your buffs, HoTs first, with the time left in their
    last minute (red for the last 3 seconds), plus a big defensive someone
    else put on them. Raid buffs like Fortitude no longer drop off when a
    fight starts.
  - Debuffs you can remove (bottom left): Blizzard's border and corner icon
    for their type (Magic, Curse, Disease, Poison), with a countdown swipe.
    The frame's edge turns that type's color.
  - Other debuffs (bottom right): their type's border, with a countdown.
  - The icons don't take the mouse, so click-casting and hover keys still
    work over them.
- A client without these containers keeps the old fight rows. `/pwheal auras`
  says which one is in use.

### Checked against Blizzard's Forever UI code
- Pathwise UI: item tooltips get their quality border again (it read the
  wrong value).
- Pathwise UI: the "Empty slots" switch works. When it's off, empty buttons
  fade out, and they come back while you drag a spell.
- Pathwise UI: the level over your frame updates when you level up.
- Pathwise UI: nameplate cast bars end in a fight. Each plate now listens
  for its own unit, as the game's plates do. Cast bars also update when a
  cast becomes interruptible or not.
- Pathwise UI: cast bars, combo points and aura tooltips no longer test
  values the game keeps secret in a fight.
- Pathwise UI and the addons that share its kit: a frame you were dragging
  when a fight starts is dropped where it is.
- Pathwise Bags: pressing the bag key in a fight before the bag window was
  ever opened left you with no bags at all. The game's bags now stay open
  then. Pathwise Bags no longer closes the keyring, and it refreshes when the
  game finishes loading an item's details.
- Pathwise Insights: on its own (without Pathwise), it now knows your race
  and class, so steps for other races and classes are skipped.
- Pathwise Insights: a level-up while the game still reports the old level
  no longer counts a whole level's XP twice.

## 0.3.30 (2026-12-17)

### Every addon checked against the 1.60.1.71427 patch
- Pathwise: quest, NPC, object and item data rebuilt from QuestieDB `766b8de`
  (was `736bca3`): 19 new quests, 33 new NPCs, 17 new items; 330 quests
  changed (22 renamed, 25 with a new giver or finisher, 21 with new
  objectives). No route quest was lost, and no route step now comes before
  its prerequisite.
- Pathwise: the Ruins of Lordaeron stays in the dungeon list. The game now
  files its quests under the Tirisfal Glades area of the same name (153), and
  the build looks there too.
- Pathwise Gear: rebuilt from the new data, and its crafted gear from the new
  client's recipes (7 new recipes, some recipe skills corrected).
- Pathwise Loot: rebuilt from the new client. It now lists Hyjal Summit, The
  Barrow Deeps and Archimonde's Fall with their bosses (no drops known yet),
  and has more drops for Quartermaster Zigris, Overlord Wyrmthalak and Onyxia.
- Professions recipe book: checked against the new client (Coarse Grinding
  Stone turns grey at 90, not 75).
- Pathwise Encounters: every raid boss id, boss name and spell still matches
  the new client; nothing to change.
- Game API: nothing Blizzard changed in this patch touches any Pathwise addon
  (Blizzard's Forever UI source, 2026-10-22 to 2026-12-14). The tests know
  the patch's two new events.
- Interface stays 16001.
- Not checked in game.

## 0.3.29 (2026-12-11)

### Data for the 1.60.1.71346 patch
- Quest, NPC, object and item data rebuilt from QuestieDB `736bca3` (was
  `3544060`): 5 new quests, 10 new NPCs, 7 new objects and 2 new items;
  157 quests changed level, and 12 changed giver or finisher. No route quest
  was lost or moved behind a prerequisite.
- Pathwise Loot rebuilt from the new client (1.60.1.71346): the Dungeon Set 2
  summoned bosses (Theldren in Blackrock Depths, Isalien in Dire Maul, Jarien
  and Sothos in Stratholme, Mor Grayhoof in Blackrock Spire) and their drops,
  and The Shaper's Terrace's Ravasaur Hunters loot and level range.
- Interface stays 16001: the patch is still 1.60.1.
- The weekly QuestieDB check now labels Pathwise Loot with the QuestieDB
  commit, and its summary reads the Tier 0.5 routes without failing.
- Not checked in game.

## 0.3.28 (2026-12-07)

### Pathwise Heal: role icons
- Each healing frame shows the person's role in its top left: a small tank,
  healer or damage icon. It's the role the game has for them (the group
  finder or a role check), a raid's main tank, or the only role their class
  can take (a mage deals damage). A druid, paladin, shaman or warrior with
  no role set shows none. On by default; /pwheal > Healing > Role turns it
  off. Not yet checked in game.

## 0.3.27 (2026-12-07)

### Tier 0.5 (Dungeon Set 2) guide
- A step-by-step Tier 0.5 guide in the Class tab, one route per class and
  side (18 routes, levels 58-60): Deliana or Mokvar, Mux in Gadgetzan,
  Anthion at Stratholme, Falrin in Dire Maul and Bodley in Blackrock
  Mountain, with your class's own quests, set pieces and summons. Built
  from QuestieDB's Forever chain (commits 217ea44 and fd62a02).
- Not yet walked in game.

### A Mount Hyjal route for the Alliance
- New leveling route, Mount Hyjal (Alliance, levels 56-59), in the Routes
  list. It shares the Horde route's hubs and order, with the Alliance's own
  quests in their place: Sefira Everbright's post in Elderwild, Fenwick
  Togglespring by Barkskin Burrow, and Johun "Punchy" Dillas at Dae'gun.
  About 120 quests.
- One trip each to Everlook and to Moonglade. Letters from Felwood,
  Un'Goro, Azshara, the Blasted Lands and the Western Plaguelands are handed
  in on the way if you carry them. Belle's Ring and A Shaw Deal end in
  Goldshire and Stormwind, the next time you are there.
- Pathwise's own route: every quest, giver and place is from the quest
  data. It isn't in the 1-60 chain yet: pick it from Routes.
- Pathwise Insights times it too, for players without Pathwise.
- Not yet walked in game from start to end.

### Bug reports with what's needed to fix them
- `/pathwise report`, the flag on the guide, and the new **Report a problem**
  in Settings open the report. It now also has the game build and language,
  the other Pathwise addons and their versions, the zone, and the last few
  Lua errors from Pathwise addons, newest first, with how often each came.
- A "What happened?" box: what you type goes into the report's last line.
  The report is selected as it opens, so Ctrl+C copies it at once.
- No account, realm or character name goes in; one in an error message is
  blanked.
- Errors are read without taking over the game's error handler: Pathwise
  passes every error on to the handler before it, and with BugSack it
  listens to BugGrabber instead.

### Newer quest data
- Quest data from QuestieDB's latest Forever data (commit 3544060,
  2026-12-06): 27 more quests, 93 more NPCs and 39 more objects; 95 quests
  with changed prerequisites, 82 with changed givers or finishers, 109 with
  new objectives and 251 with changed race or class limits.
  Pathwise Gear's Best in Slot rebuilt from it.
- Pathwise Loot rebuilt from it and from Forever's live client build
  (1.60.1.71139): The Drowned City, Krol'dok Stronghold, Alcaz Prison and
  Blackmaw Hold now show their levels, and Var'Taka, Captain Dreadrise,
  Nanaya, the Highland Horror and the Avatar of Hakkar (Essence of Hakkar)
  have drops.
- Four more instances in Dungeons: The Drowned City, Krol'dok Stronghold,
  Alcaz Prison and Blackmaw Hold.
- Riverglades (Horde): Step One: Rock is now taken after Clugfist's two
  quests are handed in, as the data now says it must be.
- Zone level ranges leave out quests far above the rest of the zone, so
  Mulgore reads 3-10 (it read 3-60) and Westfall 10-18 (it read 10-44).
- Not checked in game.

### Less memory with every Pathwise addon installed
- With Pathwise installed, Pathwise Gear and Pathwise Insights no longer
  build their own copies of its data (Gear's Best in Slot data, Insights'
  copy of the routes): they read Pathwise's, as they already did. About
  5.8 MB less memory after login. Without Pathwise they work as before.

## 0.3.26 (2026-12-02)

### A Mount Hyjal route for the Horde
- New leveling route, Mount Hyjal (Horde, levels 56-59), in the Routes
  list: Ketharas and the Tainted Foothills, the Felblood Scar, Elderwild and
  Barkskin Burrow, the Shrine of Aviana, Dae'gun, the Summit of Eternity,
  and the Wild Gods to the end. About 110 quests the routes had none of.
- One trip each to Everlook and to Moonglade, and two to Dae'gun. Letters
  from Felwood, Un'Goro, Azshara and Tirisfal are handed in on the
  way if you carry them.
- Pathwise's own route, not Polestar's: every quest, giver and place is
  from the quest data. The order follows a player's Pathwise Insights log
  that went from 56 to 59 on Hyjal (thank you for sharing it). It isn't in
  the 1-60 chain yet: pick it from Routes.
- Pathwise Insights times it too, for players without Pathwise.
- Not yet walked in game from start to end.

## 0.3.25 (2026-12-01)

### Pathwise: tidier leveling routes
- Less walking back and forth, about 4,000 yards less in all:
  - **Swamp of Sorrows (Alliance):** the Caravan Chest is done beside
    Galen's cage, not on its own trip.
  - **Tanaris (Alliance):** the Waterspring Field Wastewanders are done
    together with Caliph Scorpidsting.
  - **Felwood (Horde, 58-60):** Winna and Trull are seen at Bloodvenom Post
    on the trip to the braziers.
  - **The Barrens (Horde):** Stolen Booty goes to Gazlowe on the later
    Ratchet visit.
- Letters and errands the routes already walk past, all optional:
  - They Call Him Smiling Jim and Raven Hill.
  - Feathermoon Stronghold.
  - Beneath Nordrassil (both factions).
  - The Visiting Mage.
  - An Acquaintance in Southshore.
- **Ashenvale (Horde):** a Befouled Water Globe found on the second trip to
  Mystral Lake is now handed in at Splintertree.
- **Hinterlands (Alliance):** Agmond's Fate is optional; it is a level 38
  quest on a 46-48 route.
- Not yet checked in game.

## 0.3.24 (2026-11-29)

### Pathwise UI: your buffs when you're hit
- Your buff row went blank the moment you took damage, and stayed blank
  after the fight. Now, when the game gives nothing in a fight, your own
  frame keeps the buffs it showed until the fight ends (one that runs out
  mid-fight stays until then), and every aura row is redrawn the moment a
  fight ends. Other frames aren't kept, since their unit can change.
  `/pwui auras` says when your row is kept. Not checked in game.

## 0.3.23 (2026-11-29)

### Pathwise UI: buffs and debuffs in a fight
- Your buffs (and procs that come as buffs) showed until a fight began, then
  all went. In a fight the game limits how addons read auras; the rows now
  try the way the game's own buff frame reads them (by slot), then the whole
  list, before giving up. One aura that can't be read is skipped instead of
  emptying the row. Not checked in game.
- `/pwui auras` now reports your buffs as well as your target's debuffs, and
  which way of reading worked. `/pwui procs` counts procs the game sent with
  a secret spell (those can't show yet). Typed in a fight, both say what to
  fix next.

## 0.3.22 (2026-11-29)

### Pathwise UI: procs over your frame
- A Frost Mage saw nothing for their procs. New: the spells the game lights
  up for you (procs, reactions, finishers), for every class, show as icons
  in your accent over your unit frame, and go when the game says they're
  over. The list is the game's own, not ours: whatever lights up an action
  button or puts art around the middle of the screen in the game's own
  interface. Pathwise UI's action buttons still light up as the game's do.
  Unit frames: Procs over your frame (on by default). Not checked in game.
- A proc the game doesn't announce that way shows in the aura rows: a buff
  on you over your frame, a debuff you put on your target over its frame.
- New: `/pwui procs` prints which procs the game announced this session,
  whether its screen art is on, and how many of your buttons are lit, for
  a bug report.

## 0.3.21 (2026-11-29)

### Pathwise: Forever's new quests on the Horde 40-60 routes
- Twelve quests that Forever added now sit on the Horde routes, each where
  the route already passes, all optional. Taken from a player's Pathwise
  Insights log (issue 114); every giver, drop and place comes from the quest
  data.
  - **Azshara 40-50:** Home on the Range and Gettin' Buzzed (Kurll) by the
    hippogryphs, and Long Walks on the Beach (Izvi) at the Ruins of Eldarath.
  - **Azshara 50-60:** Forever's Betrayed chain, now on the route: Seals of
    the Sin'dorei, An Explosive Gambit and Revenge Exacted. Also Blue Gold
    and Remote Contact.
  - **Tanaris:** Gritty Business and Dunemaul Dues.
  - **The Hinterlands:** Witch Doctor Ti'ik.
  - **Stranglethorn Vale:** Anything of Value, at Zul'Kunda.
  - **Riverglades:** The Goblin Trader, Kreza's blade carried to Friz in
    Powderfuse Port.
- The Russian text for Rimtori's camp in Azshara shows in English until it
  is translated again. Not yet checked in game.

## 0.3.20 (2026-11-27)

### Pathwise Heal: trinkets on clicks and hover keys
- A click or a hover key can now use a trinket on the person: type
  trinket 1 (your top trinket) or trinket 2 (your bottom one) in the box, or
  drag a trinket you wear from your character pane onto it. Whatever trinket
  is in that slot is used, so swapping trinkets needs no change. Not yet
  checked in game.

## 0.3.19 (2026-11-26)

### Pathwise Heal: hover keys
- Set your own keyboard keys to heal: hover over a healing frame and press
  the key to cast on that person, in a fight too, like Clique or HealBot.
  /pwheal > Healing > Hover keys: click a key box, press a key (with Shift,
  Ctrl or Alt if you like), then type or drag the spell. Up to 10, and
  every class and spec keeps its own (Holy and Discipline each have theirs).
  Over a healing frame these keys replace what they do elsewhere, such as an
  action bar key. Not yet checked in game.

## 0.3.18 (2026-11-25)

### A Riverglades route for the Horde
- New leveling route, Riverglades (Horde, levels 38-46), in the Routes
  list: Rog'mar's loops through the plains, Turner's Logging Camp,
  Meadowsbrook, Farholde and Sunnyglade; Bolder'ok and the Bloodmaster's
  Ring; Powderfuse Port and the Eastsea pirates; then Da'grosh and the
  Twilight's Shroud. About 60 quests the routes had none of.
- Pathwise's own route, not Polestar's: every quest, giver and place is
  from the quest data, and the order was checked against a player's Pathwise
  Insights log (thank you for sharing it). It isn't in the 1-60 chain yet:
  pick it from Routes.
- Pathwise Insights times it too, for players without Pathwise.
- Not yet walked in game from start to end.

## 0.3.17 (2026-11-24)

### XP bar
- A new XP bar, off by default: Options > Guide > XP bar. Your XP in a
  blue-to-purple sweep, the XP waiting in quests ready to hand in in orange
  ahead of it, rested in light blue, and a tick every 5%.
- Bold, outlined text to read over the world: "Level 57" on the left, your
  XP in the middle, and "65.8% (70.6%)" on the right (the second: with the
  quests ready handed in). Under it: "Completed Quests: 4.8% - Rested
  Experience: 6.4%".
- On hover (or always, if set): XP to level, what's left after hand-ins,
  XP per hour, time to level, kills to level (from your last 10 kills) and
  quests ready.
- Drag it to move; it can be locked, and its width set. Hidden at the
  level cap.
- The quest XP comes from GetQuestLogRewardXP, which Forever's own UI uses
  but its API docs don't list; without it the orange part is left out.
- Not yet checked in game.

### Quest progress on tooltips
- Hover a monster you need to kill, or one that drops what a quest needs,
  and its tooltip names the quest and your count ("Mindless Zombie: 5/8").
  Items a quest asks for show it too; finished objectives go grey.
- Every quest in your log that isn't ready to hand in counts. World drops
  (items more than 30 monsters drop) are left out.
- On by default; Map pins in the options turns it off.
- Not yet checked in game.

## 0.3.16 (2026-11-24)

### Pathwise Heal: lower spell ranks on a click
- Dragging a lower rank from your spellbook (Rank 1 of Lesser Heal, say)
  now binds that rank; before, every drag cast your highest rank. Dragging
  your top rank still binds the bare name, so it moves up as you learn more.
- Typing a rank works in any usual form: "Lesser Heal (Rank 1)",
  "Lesser Heal [Rank 1]", "Lesser Heal rank 1" or "Lesser Heal r1" are all
  kept as the game's own "Lesser Heal(Rank 1)". A space before the bracket
  stopped the game finding the spell before.
- Hover a click box for a tooltip that explains spell ranks.
- Not yet checked in game.

## 0.3.15 (2026-11-24)

### Pathwise Gear: hunts, the best for each slot
- Right-click a slot on your character panel: Pathwise Gear opens on its
  new Hunts page with the best you can get for that slot at your level,
  ranked (up to 10), each with where it comes from and how much better it
  is than what you wear. The main hand lists two-handers too. /pwgear hunts
  opens it as well.
- Each item is a card, as in Pathwise Loot and the recipe book: its icon,
  its name in its quality color, a diamond to track it, and the game's
  tooltip on hover (Shift-click links it in chat). Pathwise's options
  windows can now show item cards.
- Click a card or its diamond to track it: the arrow (or the game's map pin, without
  Pathwise) leads to where it comes from. Once it is in your bags or on
  you, the hunt is done: on screen, with a sound and in chat. Done hunts are
  listed until you clear them.
- Right-click an item that is not for you to hide it: it leaves every list, Best in
  Slot too, until you show it again.
- A right-click on a trinket you can use still uses it too. Both the
  right-click and the alert can be turned off on the Hunts page.
- Not yet checked in game.

## 0.3.14 (2026-11-24)

### Quest monsters sparkle
- Gold motes rise under the nameplate of a monster you still need: one to
  kill for a quest you're on, or one that drops an item you need. Like the
  game's own sparkle on quest objects, which it gives objects only. It
  works over the game's nameplates and Pathwise UI's; enemy nameplates must
  be on. Turn it off in Settings, under Map pins. Not yet checked in game.

### Pathwise Gear: upgrades in steps, from your talents and stats
- Following your talents, the stat weights are your talent trees' mixed by
  the points you spent (15 Frost and 5 Fire: three quarters Frost's, a
  quarter Fire's), not only the tree with the most. The Upgrades page shows
  the mix. A spec you choose by hand is used alone, as before.
- Upgrades are no longer just yes or no. The tooltip says "big upgrade"
  (+10% or more), "upgrade", "about the same", "worse", or "upgrade at
  level N" for one you can't wear yet, and a second line names the stats
  that make the difference, the ones worth most to you first (Intellect +4,
  Stamina +2).
- Bag arrows follow the same steps: bigger for a big upgrade, grey for one
  you can wear from a later level.
- Picking up an upgrade says so in chat, with how much better it is and the
  stats (Upgrades > Say when I pick up an upgrade). Best in slot items keep
  their own alert.
- Not yet checked in game.

## 0.3.13 (2026-11-23)

### Pathwise Loot: send in the drops it's missing
- Loot's options have a "Send the drops Pathwise lacks" box (or type
  `/pwloot export`). It holds one line with the boss drops you've seen that
  Pathwise's data doesn't list yet. Copy it and post it in a bug report or
  on Discord; once checked, those drops go into the loot tables for
  everyone. It holds boss and item numbers only.
- Not checked in game.

## 0.3.12 (2026-11-23)

### Newer quest, gear and loot data
- Quest data from QuestieDB's latest Forever data (commit e3c3bc4,
  2026-11-22): 397 more quests, 586 more NPCs and 146 more objects, and
  342 quests with corrected prerequisites, many from players' traces.
- Pathwise Gear's Best in Slot and Pathwise Loot rebuilt from it. Loot
  also reads Forever's newest client build (1.60.1.71037): five new
  dungeons (Alcaz Prison, Blackmaw Hold, Krol'dok Stronghold, The Drowned
  City, The Shaper's Terrace) and more boss drops.
- Routes, from the new data: Swelling Forces is taken once Return to Onu is
  handed in; Rocks to Rests once Favorite Food is; This Land Was Their Land
  (Menethil) no longer holds its step, since it needs Defeat Nek'rosh,
  which the route skips. Crimson Crate Delivery, added last time, is gone:
  it opens only after Crocs of the Sky, too late for the road. Not yet
  checked in game.

## 0.3.11 (2026-11-20)

### Text missing until a /reload
- Pathwise UI, Insights, Gear, Bags, Heal, Loot and Encounters: some text
  (labels and small print, in Inter Regular) could stay blank after
  logging in until a /reload. Every font is now read while the addon loads,
  and any text set before you are in the world gets its font again.

## 0.3.10 (2026-11-20)

### Leveling routes: fewer stuck steps, more quests on the way
- Steps no longer wait on things that may never come: quests players
  report their giver never offers (Betrayed in Azshara, Vimes's Report,
  Hearts of the Lost, Talk of the Town, My Little Friends), roaming or rare
  drops (Noboru, the Shadowy Assassin, Gazz'uz's eye), short timers (A Meal
  Served Cold), reputation (Defiler's Basic Care Package), crafted items
  (Bartolo's cloak), Morrowgrain, and group fights (Jintha'Alor, Mok'Morokk,
  Zamael, Uldaman's chest, Gerenzo's Orders). They are still offered, as
  optional.
- Order fixes: Old Habits before Nek'rosh's Gambit is handed in; Whuut's the
  Rush after Yelmak's Medley; Eagan Peltskinner before Wolves Across the
  Border; Tideress's globe on the Mystral Lake trip, once Stonetalon
  Standstill is taken.
- Humans now get Alba Fairmoon's Westfall chain (the quest data opens it
  to every Alliance race).
- Quests on the way, optional, with nothing to do but carry a word between
  stops the route already makes: Wharfmaster Dizzywig and Goblin
  Sponsorship (Mirage Raceway, Ratchet, Booty Bay), Letter to Jin'Zil, Speak
  with Sevren, Grove of the Ancients, Crimson Crate Delivery.
- Krazek's ore: the Arathi note now says it is mined, not dropped.
- Prompt Potion Runner (a level 16 timed run) is optional at 55-60.
- Leads from a player's Insights numbers, players' reports collected by
  Polestar, and a new check of every route against the quest data
  (tools/routes/audit.lua). Not yet checked in game.

## 0.3.9 (2026-11-18)

### Pathwise UI: your target's level shows how hard it is
- "LEVEL 40" over a monster you can attack is now in the game's own
  difficulty color, as on the game's target frame: grey (trivial), green
  (easy), yellow (about your level), orange (a few levels above) and red
  (far above). Your own level, and anyone you can't attack, stay as they
  were. Not checked in game.

## 0.3.8 (2026-11-18)

### All Pathwise addons: one minimap button, one logo
- With two or more Pathwise addons, their minimap buttons share one Pathwise
  button on the rim: click it for a tray with the others, each working as
  before (click, right-click). Drag the Pathwise button to move it. Each
  addon can keep its own button apart ("With the other Pathwise buttons" in
  its options; Pathwise: Settings, next to Minimap button). On by default.
- Pathwise UI, Heal, Encounters, Loot, Insights, Bags and Gear wear
  Pathwise's emblem, as the guide does: on their minimap buttons, their
  options windows and in the addon list. Not yet checked in game.

### Pathwise Insights
- The share code scrolls inside its box on the Share tab instead of
  spilling over the page; the mouse wheel scrolls the box, then the page.

## 0.3.7 (2026-11-13)

### Pathwise Loot: Scarlet Commander Mograine, and Scarlet Monastery's wings
- Scarlet Monastery's last boss is now "Mograine and Whitemane", with
  Mograine's loot (Aegis of the Scarlet Commander, Mograine's Might,
  Gauntlets of Divinity, Scarlet Leggings) beside Whitemane's. The game has
  one boss row for that fight, and only Whitemane's loot was listed. Not
  checked in game.
- Scarlet Monastery has wing buttons above its boss tabs: All, Graveyard,
  Library, Armory and Cathedral. A wing shows only its bosses, and the
  arrows stay inside it. Players report Forever still has the four wings;
  which boss is in which follows Classic and isn't checked in game yet.

## 0.3.6 (2026-11-13)

### No more error floods in boss fights
- In a boss fight the game keeps some values secret from addons (AFK,
  level, XP, map position), and testing one is an error. Pathwise:
  Insights tested AFK every frame, which flooded errors ("Your AddOns are
  experiencing a large number of errors") until the fight ended. Insights,
  the leveling tracker (XP per hour), the hub and the map pins now read
  every such value safely: a secret counts as unknown, and XP gained in the
  fight is counted at the next readable update.
- Checked against a simulated boss fight in the tests; not yet checked in
  game.

### Settings > Language
- Pathwise speaks the game's language by default; Settings > Language now
  lets you pick another: English, Deutsch, Français, Español, Português
  (Brasil), Italiano or Русский on any client, and 한국어, 简体中文 or 繁體中文
  on a client in that language (other clients have no fonts for them). It
  takes effect after a reload. Quest, NPC, item and zone names still come
  from the game in its own language.
- Not yet checked in game.

### Settings easier to read and scroll
- Settings > Text size: Normal, Large or Largest, for Settings and the
  other panels (on top of the window size). Large is the new usual: the
  panels draw 15% bigger than before.
- Scrolling past a slider scrolls the list instead of moving the slider;
  hold Shift to move a slider with the wheel. Thanks to a player for both.
- Not yet checked in game.

### Pathwise in ten languages
- Pathwise speaks Russian on Russian clients (ruRU): the hub, the guide,
  the tracker, Settings, tooltips, chat messages and /pw help, route titles
  with the Russian zone names, and the Horde routes' texts for levels 32-60.
- And German, French, Spanish (Spain and Latin America), Brazilian
  Portuguese, Italian, Korean, and Simplified and Traditional Chinese: the
  same interface. These are machine translations, not yet checked by native
  speakers; corrections are welcome. Route texts and route titles stay in
  English in these for now. Quest, NPC, item and zone names come from the
  game in its language.
- On Korean and Chinese clients Pathwise writes in the game's own font
  (its typeface has no Korean or Chinese letters).
- English clients see no change.
- Distances in yards or metres: Settings > Compass > Distances (metres by
  default in every language but English).
- For translators: Pathwise can now be translated. Everything it shows
  goes through one lookup (Core/Locale.lua); a language is a table of
  English text and its translation in Locales/ (CONTRIBUTING.md).

## 0.3.5 (2026-11-13)

### Pathwise Gear: works on its own
- No longer needs Pathwise: Leveling & Professions. Upgrade marks, the
  tooltip line, the gold arrow on bag upgrades, the best quest reward, your
  spec's stat priority and custom weights all work without it.
- Its own options window, like Pathwise Loot and Pathwise Insights:
  Upgrades, Best in Slot, Look and accent, Colors, Help, Profile. `/pwgear`
  opens it (`/pwgear best` opens Best in Slot), as do its minimap button and
  Pathwise's suite list. It keeps one theme and accent with the other
  Pathwise addons.
- Best in Slot (Level) works without Pathwise too: Pathwise Gear carries its
  own copy of the quest, monster, vendor, recipe and dungeon facts it needs
  (from the same QuestieDB Forever data). Click a slot and the game's own
  map pin marks the quest giver, monster, vendor or dungeon entrance. With
  Pathwise installed, its data and arrow are used, and recipes you know are
  marked as before.
- Your Gear settings (spec, custom weights, options, the minimap button) are
  copied over from Pathwise's settings the first time.
- Pathwise Loot's upgrade marks work with Pathwise Gear alone.
- Not yet checked in game.

### Pathwise Bags: works on its own
- No longer needs Pathwise: Leveling & Professions. It stands alone like
  Pathwise Loot and Pathwise Insights, with its own options window (Bags,
  Selling junk, Bag space, Your marks, Look and accent, Colors, Help,
  Profile), `/pwbags` (`/pwbags options`, `/pwbags sell`), and keeps one
  theme and accent with the other Pathwise addons and with Pathwise when
  they are installed. Its minimap button keeps Pathwise Bags' green mark.
- Without Pathwise, quest items are the ones the game marks (a quest in your
  log, or the Quest item class); with Pathwise, items a quest later on your
  path asks for and your profession routes' materials are marked too, as
  before. Upgrades and best in slot still need Pathwise Gear (which works on
  its own now too); without it, gear is never sold as "can't use" or "worse".
- Your settings and your keep and junk marks are copied over from Pathwise
  once, on the first login with this version.
- Not yet checked in game.

## 0.3.4 (2026-11-13)

### Pathwise Insights
- No more "Pathwise_Insights has been blocked from an action only available
  to the Blizzard UI" at login: it no longer listens to the combat log,
  which Forever keeps from addons. Kills are counted from the game's "...dies,
  you gain N experience" message instead, so monsters that give no XP (grey
  ones) are not counted.

### For the addons (in the repository)
- The tests fail any addon that registers an event Forever blocks for addons
  (`tests/fixtures/forever-restricted-events.txt`, from Blizzard's API docs).

## 0.3.3 (2026-11-12)

### Pathwise Insights: works on its own
- No longer needs Pathwise: Leveling & Professions. It now stands alone like
  Pathwise Loot and Pathwise Heal, with its own options window (Insights,
  Look and accent, Colors, Help, Profile), and keeps one theme and accent
  with the other Pathwise addons and with Pathwise when they are installed.
- Without Pathwise it still times the leveling guide's steps: it carries the
  routes' quest steps (with Pathwise's step numbers) and follows your quest
  log against them. Travel-only steps have no time of their own then: it
  goes to the next step with a quest. With Pathwise, Pathwise's guide says
  where you are, as before. Share codes say which it was, and
  `npm run insights` keeps them apart.
- Quest records also keep when each quest was handed in (in play time), so
  quests can be put in order.
- The minimap button's right-click opens the options; `/pwinsights share`
  opens the Share tab.
- Not yet checked in game.

### Pathwise UI, Heal, Encounters and Loot
- Keep the same theme and accent as Pathwise Insights.

## 0.3.2 (2026-11-12)

### Pathwise Insights (new, needs Pathwise)
- A window of its own with a tab for each character on your account (hide
  or delete one). Overview: time played, XP an hour, quests turned in,
  monsters killed, deaths, distance travelled, sessions and days played;
  records (fastest and longest level, best and longest session, biggest
  day, days in a row, fastest, longest and best-paying quest); the hours
  and days you play; time and XP an hour per route, zone and level; your
  slowest steps; profession skill-ups.
- Map: a heat map of each continent you levelled on, and of the zones you
  spent the most time in (time spent, or XP an hour), with the path you
  walked and your flights, over the game's own map; zoomed to where you
  went, or the whole map.
- In the suite's look: the Pathwise logo, the hub's tabs and cards, your
  faction's crest, a pin, and a corner grip to make any tab any size. Its
  colours are your theme's (all 17, light and dark) with your class or own
  accent on top, as in the hub.
- Open it from its minimap button (right-click: the map), Settings >
  Pathwise suite, or `/pwinsights` (`/pwinsights map`).
- Time counts only while you play: AFK and loading screens are left out.
  Recording can be turned off.
- Share with Pathwise (the window's Share tab, laid out like the hub): a
  share code for a character, to paste in a GitHub
  form or the Pathwise Discord, so we can tune the routes. It holds each
  guide step's time, XP, kills, deaths, yards walked, time flying and in a
  group, and where it ended (with the Pathwise version), each quest's time
  from taking to handing in, its XP and where it was taken and handed in
  (or that it was abandoned), and where you died. The page shows what is in
  it first; never your name, realm, guild or path on the map.
- Saved on your computer (`PathwiseInsightsData`); nothing is sent from
  the game. Comparing with other players comes once enough characters are
  shared. Not yet checked in game.

### For the guides (in the repository)
- `npm run insights` reads players' share codes (kept in `data/insights/`,
  never committed) and reports slow, long-walk, often-skipped and deadly
  steps per route and version; quests slow for their XP or often
  abandoned; hand-in and pick-up spots away from where Pathwise's data puts
  the people; where players die; and the time per level
  ([docs/INSIGHTS.md](docs/INSIGHTS.md)).

### Pathwise
- Suite addons can now hear when the guide's live step moves, and why
  (`GUIDE_STEP`), and read the route followed (`Pathwise.Suite.Guide`).

## 0.3.1 (2026-11-11)

The start of the 0.3 line: the whole Pathwise suite in the new look.

### Pathwise UI, Heal, Encounters and Loot: the new look
- Rounded windows, cards, menus and buttons (the options window, the move
  bar, the minimap menu, Heal's prompt, Encounters' range window, the Loot
  browser); unit frames, bars, nameplates and action buttons stay square.
- The same 17 themes as Pathwise, kept in step with it both ways (and
  between these addons). Light themes darken a class or custom accent until
  it reads. The kit's old Blossom and Lavender are now Pathwise's light
  ones; Forest, Ember and Mono become Emerald, Sunset and Midnight.
- The options window and the Loot browser resize from their corner grip
  and have a pin; the Loot browser's cards reflow into more columns.

### Pathwise v2: the Signature Hub, three guide styles and a compass
- The Signature Hub: one window with Pathwise's menu, your routes (Leveling,
  Class, Professions tabs: the route you follow and the ones after it),
  your professions with their skill bars and the recipe book, and the
  whole step: the route's crest and levels, its progress, the next steps
  down the side, the place, the note, the objectives as checkboxes, the
  optional profession task, your level, XP per hour and coordinates, and
  Back, Skip, Report and Next. The minimap button opens it (right-click is
  still Settings); also /pw hub and a key. Escape closes it.
- The guide on screen comes in three styles, picked in the hub (On screen),
  in Settings, with /pw style or a key that steps through them:
  Tracker (new default): a compact card with the step, its objectives as
  checkboxes, the profession task and your level.
  Window: the guide window, now with the route's crest and tabs (Guide,
  Routes, Professions, Dungeons).
  Minimal: no window; the step and its objectives as text over the game.
- The compass: a heading strip across the top of the screen that turns as
  you turn, with the step's place marked on it, the arrow, the distance and
  the place's coordinates. On by default; off (Settings, the tracker's or
  hub's compass button, /pw compass, a key) brings back the old arrow.
- Your coordinates: under the compass, in the tracker, the minimal guide
  and the hub. Off in Settings or with /pw compass coords.
- Rounded corners on the new windows (the client has no rounded clipping:
  they are drawn from corner textures).
- Themes: 17 palettes, each the whole look (grounds, text, borders and
  accent): Pathwise Blue, Midnight, Graphite, Rose, Amethyst, Emerald,
  Ocean, Gold, Sunset, Crimson and High Contrast (dark); Snow, Sky,
  Blossom, Lavender, Mint and Sand (light). Pick one in Settings > Theme
  (a tile in each theme's colours) or with /pw theme. All pass the same
  contrast checks; the compass and minimal guide stay light over the game.
  Your class colour or your own accent still go on top.
- Resize any of them: drag the corner grip. The hub to any width and
  height (narrow, its routes column steps aside and the guide takes the
  room; shorter, it lists fewer professions); the tracker, the minimal
  guide and the compass to any width. Right-click the grip for the usual
  size again.
- Pins: the hub, the tracker, the guide window and the minimal guide have a
  pin; Settings has Pin the compass. A pinned window neither moves nor
  resizes; the minimal guide and the compass then let clicks through.
- The Pathwise emblem, drawn from the addon's logo (the compass star with
  its ring, the star at its heart and the winding path), in the hub, the
  tracker, the minimap button and the addon list; in the hub and tracker
  it takes the theme's colours.
- Faction crests, Pathwise's own after the factions' emblems: a blue shield
  in a flaming gold border (Alliance), a red spiked arch on two blades
  (Horde), each with the Pathwise star and path; on the hub, the tracker
  and the guide window, by the route's side.
- The hub's route cards show the zone's map (the game's own art) with the
  route drawn across it, start to finish; the Class tab your class's icon;
  professions their icons. Where the game has no such art, Pathwise draws
  its own (21 marks, one per class and profession).
- Every Pathwise window in the new look: Settings, the route book, the
  recipe book, the side panels, the quest item button, Pathwise Bags and
  Pathwise Gear have rounded corners, rounded buttons and rows, and follow
  the theme (a chosen card or row is the ground leaning toward the accent).
- Settings is a window of its own: it no longer opens beside the guide.
  Drag it anywhere (it opens there again), pin it, close it with Escape; it
  stays above the hub. Its pages (About, Waypoint & tools, the suite's)
  open in it too. Skip, Professions and Dungeons still open by the guide.
- npm run preview draws the interface from the addon's own code, without
  the game (tools/preview).
- Not checked in game.

## 0.2.34 (2026-11-11)

### Pathwise: the route book
- Zones for your level is now the route book, a window of its own laid out
  like the recipe book. It has six chapters by level (1-10 to 50-60) and a
  card per zone route for your character, showing its levels, whether it
  fits your level and how far you are. Your route is outlined.
- Click a route for its page: every step with what you do there, done
  steps faded and yours marked. Follow this route switches the guide to
  it. Click any step to start the route from there; Settings, Marked done
  by you, Bring back undoes that.
- Zones on a route's page: Go to Thousand Needles (say) and the guide
  moves to that zone's steps at once, then carries on with the route. A
  zone in the old Zones list does the same.
- Then: pick which route comes after this one. The guide hands over to
  your pick when the route ends.
- /pw zones opens it too. Drag it anywhere; Escape closes it.
- Synced with your quest log: on a route you pick part-done, the guide
  starts after what you did. A hearth or "reach level" step behind your
  furthest finished quest no longer holds you back, so it can't send you
  back to set a home you have left.
- Not checked in game.

## 0.2.33 (2026-11-11)

### Pathwise: Un'Goro without a trip back to Torwa
- Alliance Un'Goro: The Apes of Un'Goro is taken on the first visit to
  Torwa Pathfinder. The route used to come back to him for it alone. Not
  checked in game.

## 0.2.32 (2026-11-11)

### Pathwise: Zones for your level
- A zone a route works in now shows that route, not "Route coming":
  Thousand Needles shows Ashenvale & Thousand Needles, for example.
  Cities say the routes stop there for trainers and hand-ins, and another
  race's starting zone names its route.
- Picking a zone or route you have outlevelled now switches to it. Before,
  its quests counted as passed, and the guide went straight back to the
  route you were on. A route you pick keeps its quests.
- Not checked in game.

## 0.2.31 (2026-11-11)

### Pathwise: quest data from after launch
- The guide's quest data is rebuilt from QuestieDB's latest Forever data,
  which now comes from the live game: quest levels, givers, objectives and
  chains corrected in the first weeks (Silverpine, the sleeping bag chains,
  The Sleeper Has Awakened and more). Some quests now open at the level the
  live game asks, so the guide waits for it. Not checked in game.

### Pathwise: route fixes of our own
- Ashenvale (Horde): Ursangous's Paw, Sharptalon's Claw and Shadumbra's
  Head only drop once The Ashenvale Hunt is handed in. The hunts now wait
  for it, and Senani offers it on the first Splintertree stop to a player
  who never took it.
- Ashenvale & Thousand Needles (Horde): the Galak Messenger's note is
  optional, so missing him no longer holds the step.
- Thousand Needles (Alliance): Lightforge Ingots is gone from the Menethil
  stop. It can't be taken that early.
- Not checked in game.

## 0.2.30 (2026-11-11)

### Pathwise: quests that start from an item
- A step to accept a quest no one gives, like The Befouled Element (from
  Tideress's Befouled Water Globe), had no arrow and no map pin. It now
  reads "Use Befouled Water Globe: accept The Befouled Element". Until you
  have the item, the arrow leads to what drops it. Once it's in your bags,
  the step item button offers it, and one click accepts the quest. About
  30 quests on the routes start this way. Not checked in game.

## 0.2.29 (2026-11-10)

### Pathwise UI: debuffs on your target in a fight
- Bleeds and other debuffs didn't show on the target you were fighting
  (or on nameplates). In a fight the game makes debuff details secret, and
  Pathwise UI stopped when it compared them. Now the icons show in a fight;
  stack counts and timers show only when the game shares them. Not checked
  in game.
- New: `/pwui auras` prints what the game gives Pathwise UI for your
  target's debuffs. Typed in a fight, it shows why any are missing, for a
  bug report.

## 0.2.28 (2026-11-10)

### Pathwise Loot: each boss once, and For my class filters
- Blackfathom Deeps, Gnomeregan and Sunken Temple listed some bosses two or
  three times (the client keeps a row per version of a boss). Each is now
  one boss with all its loot: Blackfathom Deeps has 8, Gnomeregan 6, Sunken
  Temple 11. A kill the game reports under any version counts for that boss,
  and drops you saw before move to it. Gelihast now has its loot.
- "For my class" hides armour your class can't wear (it counts mail and
  plate from level 40), shields, other classes' librams, idols and totems,
  and weapons it can't use. Before, it only checked the rare "Classes:" line.
- Not checked in game yet.

## 0.2.27 (2026-11-09)

### Pathwise: drag the arrow to move it
- The waypoint arrow moves with a plain drag; it used to need Shift held,
  which players did not find. Hovering it says so.
- Settings, Waypoint arrow: Lock the arrow (off by default). Locked, it
  stays put and clicks on it go through to the world.
- Not checked in game.

### Pathwise UI: the game's unit frames go away
- A player saw the game's own player frame stay on screen beside Pathwise
  UI's. If the game will not let Pathwise UI move one of its unit frames
  out of sight, that frame is now made invisible and unclickable instead,
  and stays that way when the game shows it again. Pathwise UI also checks
  again after each loading screen. Not checked in game.
- New: `/pwui frames` prints what happened to each of the game's unit
  frames, for a bug report.

## 0.2.26 (2026-11-09)

### Pathwise Loot: the browser looks like the recipe book
- The loot window is laid out like Pathwise's recipe book: a tab per boss
  along the top, the boss's name, buttons for All, Armor, Weapons, Jewelry
  and Other with their counts, and a card per item in two columns.
  Upgrades from Pathwise Gear are outlined. The footer shows everything or
  only what your class can use, with arrows to the boss before or after.
- Each boss tab shows the boss's portrait, the art the game's Encounter
  Journal uses (222 of the 338 bosses). Where the game has no portrait it
  shows the boss's best gear instead.
- "All instances" opens a card per dungeon and raid, marking the ones at
  your level and the one you are in. Your wishlist is a button there.
- The instance, boss and slot names that went blank when picked are gone
  with the old lists (the new window never changes a font when you pick).
- Not checked in game.

## 0.2.25 (2026-11-09)

### Pathwise: Back, Skip and Next have their labels from the start
- After starting the game, the buttons under the guide could be blank until
  a /reload. Their labels are now drawn again once the game has loaded and
  each time the step changes. Not checked in game.

## 0.2.24 (2026-11-09)

### Pathwise Heal: buffs in a fight
- A player saw no buffs on the healing frames in fights (fine out of one).
  When the game refuses Pathwise Heal's aura reads in a fight, the game's own
  icons now draw the buff row too, until the fight ends, instead of leaving
  it empty. Not checked in game.
- New: `/pwheal auras` prints what the game gives Pathwise Heal for each
  frame. Typed in a fight, it shows why buffs are missing, for a bug report.

## 0.2.23 (2026-11-09)

### Pathwise Heal: its own frames, apart from Pathwise UI's
- Left click on a healing frame heals again, as before 0.2.22: the Ctrl +
  left move and the "Left click targets" option are gone. A character 0.2.22
  moved over goes back by itself; clicks you set yourself stay. To target
  someone, click Pathwise UI's party frame for them.
- With Pathwise UI's party frames showing, the healing frames now start to
  their right instead of on top of them, so each set can be clicked on its
  own. A place you moved them to is kept.
- Right click on the minimap button: a menu of the options pages, each
  opening straight to it, and Move everything (Lock everything while
  unlocked) to put the frames where you want them. Pathwise UI, Encounters
  and Loot's buttons get the same menu.

## 0.2.22 (2026-11-08)

### Pathwise Heal: party frames and targeting
- With Pathwise UI installed, its party frames now stay on screen alongside
  the healing frames (before, Pathwise Heal hid them). Healing, Size and
  place: Hide Pathwise UI's party frames (off by default) puts the old way
  back.
- Left click on a healing frame now targets that person, as clicking anyone
  in the game does, so you can trade, inspect or follow; the preset's quick
  heal moves to Ctrl + left. Healing, Click-casting: Left click targets (on
  by default); off, left click heals as before. Clicks you set yourself are
  never moved; a character set up before moves over by itself.

## 0.2.21 (2026-11-08)

### The guide follows your quest log
- Starting Pathwise mid-leveling, or going your own way, no longer pushes
  you back onto the start of a route. The route is picked by the quests in
  your log: hold Westfall quests at level 20 and you get the Westfall route,
  even if the log was still empty at login.
- Quests you have passed are left out: green and grey quests behind the
  last quest you did on the route, and on a route you have outlevelled,
  unless a later quest needs them. It happens again as you level, without
  a reload. Settings, Route: Skip quests you have passed (on by default).
- A new "From your quest log" list under the step shows quests you hold
  near you: one ready to hand in, or one whose objectives are right here.
  When a ready hand-in is nearer than the step, the arrow leads there and
  Pathwise hands it in. Not yet checked in game.

## 0.2.20 (2026-11-08)

### Pathwise UI: enemy cast bars move smoothly
- An enemy's cast bar moved in jumps. It counted the cast in milliseconds
  of the game's clock, numbers so big that a bar can only show them in
  steps. Now it uses the cast's own length in seconds, which the game
  gives for the cast, so it fills (or, for a channel, drains) smoothly.
  Not yet checked in game.

### Pathwise UI: bleeds, taunts and other debuffs on your target
- Some debuffs never showed on your target or on nameplates: ones the
  game marks as nameplate debuffs, which may include bleeds and taunts.
  Pathwise UI now asks for them the way the game's own target frame
  does. Not yet checked in game.

## 0.2.19 (2026-11-08)

### Pathwise UI: combo points for rogues and cat druids
- Combo points didn't show anywhere: on Forever they sit on the game's
  target frame, which Pathwise UI hides. Now a row of pips in your accent
  color sits over the top right of your target's frame, for rogues and
  for druids in cat form. "Combo points" on the Unit frames page switches
  them off. Not yet checked in game.

### Pathwise UI: the main bar swaps with your stance or form again
- Warrior stances, druid forms and stealth could leave the main bar on
  its normal page. The bar picked its page from its own list of stance
  numbers, which need not match Forever's. Now it asks the game for the
  page, the same way the game's own bar does, whenever your stance, form,
  stealth or page changes. Not yet checked in game.

## 0.2.18 (2026-11-08)

### Pathwise: a quest split over several stops moves on after each one
- Some quests send you to several places in turn, like The Warsong
  Reports (the Warsong Scout, Runner and Outrider). The guide stayed on
  the first stop until every part of the quest was done, so it never
  said where to go next. Now each stop is done once its own part is, and
  it lists only that part. Not yet checked in game.

## 0.2.17 (2026-11-08)

### Pathwise: the level line stays in view in a smaller guide window
- With the guide window resized shorter, the line with your level, XP per
  hour and time to the next level scrolled away with the steps. Now it
  stays just above Back, Skip and Next. Not yet checked in game.

## 0.2.16 (2026-11-08)

### Pathwise: the recipe book, laid out like the spellbook
- The recipe book is now one window with a tab for each profession
  along the top, using the game's own profession icons. Professions you
  have are in colour; the others are greyed.
- Each rank (Apprentice, Journeyman, Expert, Artisan) is a chapter. The
  book opens on the chapter you are in, and every skill range in it is a
  card with its craft's icon, how many to make and its colour now. Your
  card is outlined. Click a card for what to make, the materials, a bar
  from orange to grey with your skill on it, and where the recipe is
  sold, with the arrow. The arrows at the bottom turn the pages.
- A rank you still have to train shows what it takes and the trainer,
  with the arrow. Other ways through some ranges (Strange Dust,
  Smelting) are at the bottom of the window.
- Drag any edge or corner, or the grip, to resize it. The tabs shrink to
  stay in one row and the cards fill the width. The size and place are
  saved; right-click the grip for the size it opens at.
- Not yet checked in game.

## 0.2.15 (2026-11-08)

### Pathwise: resize the guide window from its corner
- Drag the grip in the guide window's bottom-right corner to change its
  width and height. The size is saved and comes back at login. A step
  taller than the window scrolls with the mouse wheel, with Back, Skip and
  Next kept at the bottom. Right-click the grip, or Window height > Fit to
  step in Settings, to let the window fit each step again. Not yet checked
  in game.

## 0.2.14 (2026-11-07)

### Pathwise UI: the main bar changes with your stance or form at once
- Changing stance (warrior), form (druid) or stealth left the main bar
  showing the old spells until you moused over it. Now its buttons
  change with it straight away, in combat too. Not yet checked in game.

### Pathwise UI: enemies' cast bars fill as they cast
- An enemy's cast bar, on your target and on nameplates, stayed full for
  the whole cast: Forever keeps its cast times secret. Now the bar fills
  as the cast goes on, and a channel drains, worked out by the game
  itself. Not yet checked in game.

## 0.2.13 (2026-11-07)

### Pathwise Heal: buff icons no longer overlap
- A buff's countdown shows only in its last minute. A long buff's "57m"
  was wider than its icon and ran over the icons beside it; now a long
  buff shows just its icon. Not yet checked in game.

## 0.2.12 (2026-11-07)

### Pathwise UI: mana on the slim frames, percent or both, auras on your frame
- The slim unit frames show your mana (or rage, energy) beside your
  health, in its color: "Freezer   543 / 587   400 / 600". "Power
  numbers" switches it off.
- Health text and the new Power text each offer Numbers (543 / 587),
  Current, Percent (93%) or Both (543 / 587 · 93%), under /pwui > Unit
  frames. Percent of power where Forever keeps it secret is not yet
  checked in game.
- Your own frame shows your buffs and debuffs (curses, poisons, magic and
  diseases framed in their color), as your target's does. Not yet checked
  in game.

## 0.2.11 (2026-11-07)

### Pathwise Heal: your HoTs stay on the frames in a fight
- In a fight the buff row went empty: the game's own row, which took over
  there, leaves your HoTs out. Now the buff row stays Pathwise's own in a
  fight, with your HoTs and big defensives, and the game draws only the
  debuff row. Forever keeps the time left on auras secret in a fight, so a
  HoT shows its icon then, and its countdown only where the game allows it.
  Not yet checked in game.

## 0.2.10 (2026-11-07)

### Pathwise Heal: fixed
- 0.2.9 showed "bad argument #1 to 'ipairs'" (Auras.lua:275) on every health,
  power or threat change, and the buff and debuff rows stayed empty. The
  time left on a HoT was written before its font was set, which the game
  refuses, so each frame's rows were only half made. Fixed, and a frame
  whose rows are half made is now left alone instead of erroring on every
  update. The tests now refuse text without a font, as the game does.

## 0.2.9 (2026-11-06)

### Pathwise Heal: the time left on your HoTs
- Each healing frame shows your HoTs and shields top right, with the time
  left on each. In its last seconds the number turns red and the icon
  blinks, so you can see when to renew it. In a fight, when Forever hides
  auras from addons, the game draws your HoTs there itself with its own
  countdown. On by default ("Time left on buffs" under /pwheal > Healing).
  Not yet checked in game.

### Pathwise Heal: a buff row and a debuff row, and click a debuff to remove it
- Each healing frame has a buff row (top right: your HoTs first, then big
  defensives and the buffs you put on them) and a debuff row along the
  bottom: the debuffs you can remove on the left, in their type's color,
  the others on the right.
- Left click on a debuff you can remove casts the spell that removes it
  (Remove Curse on a curse, Abolish Poison on a poison). Every other click
  on it does what that click does on the frame. Between fights only: in a
  fight the game draws the rows, so use your cleanse clicks (Shift or Alt +
  right) there.
- In a fight the game draws both rows in the same places with its own
  countdown, as one set (the cleanse icons no longer sit on top of the
  HoTs). /pwheal > Healing > Buffs and debuffs has each row, the cleanse
  click, the colored edge and both icon sizes. Not yet checked in game.

## 0.2.8 (2026-11-06)

### Professions: the recipe book in its own window, and the list knows your rank
- The recipe book opens in a window of its own instead of beside the
  guide. Drag it anywhere and it stays there. Escape or its close button
  closes it, and the Professions panel stays open while it is up.
- The Professions list said "Now: Apprentice" for a profession well past
  that rank (Enchanting 150/150) once its Apprentice materials were used up.
  A step now counts as behind you once your skill passes a later step's
  skill, craft or training goal.

## 0.2.7 (2026-11-06)

### Professions: a recipe book for every profession
- Each profession's page has a new Recipe book, and the Professions list
  opens the books for all twelve, learned or not. A book goes skill range by
  skill range: what to craft and how many, cheaper alternatives, each
  recipe's materials and its colour at your skill, and the materials for the
  range in all. For gathering it lists the herbs, ore, zones or mobs per
  range.
- It shows the next rank to train, with the level, skill and cost it needs and
  your faction's trainers (or the book or quest that teaches it). Click one
  for the arrow.
- "Show every step" adds where each recipe comes from (the vendors, the drop
  or the quest), the late recipes from drops and reputation, tools, and items
  that raise your skill. Enchanting, Leatherworking, First Aid and Mining
  offer a second way through some ranges (Strange Dust, Heavy Leather,
  healing potions, smelting bought ore).
- The recipe choices come from wow-professions.com's Forever guides, written
  on the beta. Each book says from which skill the guide was not tested
  there. Names, materials, colours and recipe items are Forever's own client
  data. Trainers, vendors and recipe sources come from QuestieDB's Forever
  data. Green is an estimate (halfway from yellow to grey).

## 0.2.6 (2026-11-06)

### The website and the Discord, from every addon
- Report this step now offers two places to send the report: the website
  (pathwise.quest/report, log in with Discord and paste it into the form) or
  the Discord's #report-a-bug. Both links sit in boxes to copy, since the game
  opens no links. About shows the website too.
- Pathwise UI, Pathwise Heal and Pathwise Loot have a new "Help and feedback"
  page in their options: links to report a bug, suggest a feature, see the
  known issues, and join the Discord, each ready to copy (Ctrl+C) and paste
  into a browser.

## 0.2.5 (2026-11-06)

### Pathwise UI: your target's buffs show
- The target frame showed only debuffs, so a target's buffs never appeared.
  Its buffs now sit in a row under the frame, with the debuffs under them
  (moving up when there are no buffs). "Buffs and debuffs on your target" in
  Unit frames switches both.

### Pathwise UI: the Adventure Guide's tray slot opens Pathwise Loot
- Forever has the Adventure Guide switched off (the server says so; its key
  bindings have no Shift+J for it either), so its tray button opened nothing.
  With Pathwise Loot installed, that slot now holds a button that opens the
  loot browser: what each boss drops. Without Pathwise Loot the game's button
  stays, and if Forever ever turns the Adventure Guide on, its own button
  comes back by itself.

### Minimap buttons in each addon's logo colour
- Pathwise UI, Pathwise Heal, Pathwise Encounters and Pathwise Loot drew the
  same compass in your accent, so their minimap buttons looked alike. Each
  mark is now in its logo's colour: UI royal blue, Heal pink, Encounters red,
  Loot purple. Pathwise (icy blue), Gear (gold) and Bags (green) already
  matched theirs. Your accent still colours everything else.

### Pathwise UI
- Unit frames in Pathwise's own look (the new default, "Slim"): the name and
  "207 / 207" in Pathwise's typeface on the dark ground, over a slim health
  bar in the class colour and a thin power bar, so no text sits on a coloured
  bar; the level and LEADER, COMBAT or RESTING as a small label over the frame
  ("LEVEL 10 · LEADER", the words in your accent). "Full bars" keeps the old
  look, with very light class colours drawn a shade deeper and the power
  number fitting its bar. Health text has a new "Auto" choice (the default).
- Your cast bar sits over the top action bar, as wide as it, in the Pathwise
  look; the game's own cast bar no longer shows on the experience bar. Unit
  frames options: over the action bars, under your frame, or the game's.

### Pathwise: quest markers stand out on the world map
- The "!" of a quest to take, the "?" of a hand-in and dungeon entrances were
  thin pale-gold glyphs, nearly the colour of the map's parchment and hard to
  see. Each is now a solid badge: the glyph, larger, on a dark disc with a
  soft edge and a ring in the marker's colour. Objective dots are opaque and
  outlined too. The minimap shows the same badges, smaller.
- Quest markers show only the quests you are following, so the map is not
  crowded: a "!" for a quest the guide's step says to take, and a "?" or
  objective dots for the step's quests and for the quests ticked as tracked
  in the quest log. Untick a quest in the log to hide its markers. Where the
  step's own pin stands on a giver or a hand-in, it wears the "!" or "?"
  badge and keeps its step number. The "Low-level quests" setting is gone:
  quests around you that you are not following are no longer shown.

## 0.2.4 (2026-11-06)

### Pathwise Loot (new addon)
- What every dungeon and raid boss in Forever drops, working with or without
  the other Pathwise addons: `/pwloot` or its minimap button (right-click for
  options). Its CurseForge page is still to come.
- A loot browser: Forever's 39 dungeons and raids and their 338 bosses, from
  the game's own boss list, each boss's drops with quality colors, slots and
  levels, the game's item tooltip, and shift- and ctrl-click as in the game.
  Search every boss's loot, filter by slot or by what your class can use, and
  keep a wishlist per character.
- Drops come from QuestieDB's Forever data (good for dungeons, thin for
  raids, no drop chances) and from what you see drop: a boss's corpse, the
  group's loot rolls and loot received are added to that boss as you play.
- With Pathwise Gear: upgrade marks for your spec. Item tooltips say which
  boss drops an item.
- Nothing comes from AtlasLoot: its GPL-2.0 licence can't be combined with
  Pathwise's GPL-3.0, and its data is not Forever's.
- Not yet played in game.

### Pathwise UI, Pathwise Heal, Pathwise Encounters
- They share one accent color with Pathwise Loot too.

## 0.2.3 (2026-11-06)

### Pathwise Bags: the reagent bag shows in the window
- The reagent bag and its items were missing from the bag window (it read
  only the backpack and bags 1-4, and kept the game's own reagent bag hidden).
  Its items are now in every view, it has its own section in "By bag" and a
  tile on the bag bar, and its tile in the game's bag bar opens the window.
  Its slots are not counted in the free-slot count or the "bags nearly full"
  warning, since it holds only reagents. Nothing changes on a client without
  a reagent bag.
- Checked in game.

## 0.2.2 (2026-11-05)

### Pathwise: world map pins show again
- The step numbers, the step's places, quest markers and dungeon entrances on
  the world map were drawn under Forever's map (its own frames sit far higher
  than Pathwise's pin layer did). The layer now stays above them.

### Releases
- A release uploads to CurseForge only the addons that changed: one whose only
  change is its new version number is skipped.

## 0.2.1 (2026-11-05)

### Pathwise: the guide follows the character you play
- A saved route for another race, side or class (from a deleted character of
  the same name, or one picked with `/pw route`) is let go at login and on
  Sync, and the route that suits this character is chosen instead. A side
  guide for another character is let go too.
- The first route is chosen only once the game lets the addon read race,
  class and side; before, a character whose race and side could not be read
  yet at login could be given the other side's route (Westfall for a Tauren).
- Not checked in game.

### Pathwise Encounters (new addon)
- A boss mod for Forever, working with or without the other Pathwise addons:
  `/pwenc` or its minimap button. Its CurseForge page is still to come.
- Timer bars and "soon" warnings (big text and a sound) for every Molten Core
  boss and Onyxia. Ragnaros' submerge is timed; Onyxia's phases are moved on
  with `/pwenc phase 2` and `/pwenc phase 3`. Every other Forever raid boss is
  recognised by name and fight time, with no timers yet.
- The timers are estimates: Forever closes the combat log to addons and keeps a
  boss's casts secret in a fight, so they count from the pull, using timings
  from cmangos' GPL boss scripts that have not been timed on Forever.
- The game's own encounter timeline and warnings, when Forever sends them, are
  shown in the same bars and warnings. Pathwise's timers can be put on the
  game's timeline too.
- `/pwenc pull` (the game's group countdown), `/pwenc break` (a break bar sent
  to the group) and `/pwenc range` (who is close, where the game allows it).
  Each pull is kept: kill or wipe, and how long it took.
- Not yet played in game: none of this has been checked on Forever.

## 0.2.0 (2026-11-05)

### Leveling, professions and the suite
- The guide window reads like you play: a "Step N" card with what to do right
  now (the person or quest picked out in colour, objective counts), then the
  steps ahead as a numbered list, one line per action ("Talk to ...",
  "Accept ...", "Turn in ..."). Settings: how many steps are listed.
- Automation, only for what the route asks (hold Shift to do it yourself):
  accept and hand in the route's quests, take a reward when there is no
  choice (or Pathwise Gear's pick, if you switch that on), fly where the step
  says, set the hearthstone at the step's inn, and (off by default) learn
  what the trainer has when the step is training. Each can be switched off.
- A quest item button beside the guide for the item the step wants used,
  with its own key binding.
- A leveling tracker: XP per hour this session and time to your next level
  in the guide window, and the time each level took (Settings > Leveling
  tracker > Times).
- Sync with your quest log, mark a quest or step done yourself, and quest
  markers for every quest around you on the map and minimap.
- Gathering guides for Herbalism and Mining: every Classic herb and ore node
  (about 25,000, from QuestieDB's Forever data, with the skill each needs
  from Forever's own tables) on the map and minimap in its skill-up colour,
  for the gathering professions you have; the profession's page lists the
  zones with the most skill-ups for your skill and level, and a click sets
  the arrow there. Forever's new herbs and ores have no node data yet; nodes
  in Mulgore, Eastern Plaguelands, Redridge and Stormwind are marked as not
  checked on Forever.
- Pathwise Bags: the bag key opens the window with one press (it needed two);
  selling to a vendor, tooltips with gear comparison and using items work
  from the window.
- Pathwise UI: nameplates (a slim bar in the game's own health colors, your
  target framed, cast bar and your debuffs; the game's plate no longer shows
  through), a tidier tray and bag bar, and cleaner buttons while casting.
- Releases: a version tag uploads the changed addons to their CurseForge
  projects (tools/curseforge.js, .github/workflows/release.yml).

### Pathwise Heal: click-to-heal frames as their own addon
- The healing frames (click-casting, a preset for every healing spec, heals
  on the way, cleanses, HoTs, aggro, range) move out of Pathwise UI into
  Pathwise Heal (`Pathwise_Heal/`), its own download. It works on its own:
  players who don't want Pathwise UI don't need it. Options: `/pwheal` or
  its minimap button; settings in PathwiseHealSettings.
- With Pathwise UI installed too: one accent between them (set from either;
  Pathwise UI's wins at login), and Pathwise UI's party frames step aside
  while Pathwise Heal shows your party (Pathwise Heal > Healing > "Hide
  Pathwise UI's party frames"). Pathwise UI's Healing page points to it.
- Pathwise UI's core, theme, motion, widgets, move mode, options window and
  minimap button are now shared: told who they serve by each addon's
  `Identity.lua` (name, global, saved variables, slash command, frame
  names), so both addons run side by side. `tools/kit.js` (`npm run kit`)
  copies them and the media into `Pathwise_Heal/`; the tests and
  `tools/pack.js` refuse stale copies. The options window is split into the
  shared `Options.lua` and each addon's `Pages.lua`.
- Tests: `tests/heal/` (`npm run test:heal`): the healing tests, Pathwise Heal
  alone, the copies matching, and both addons together (no clashes, one
  accent, party frames stepping aside).

### Pathwise UI joins this repository (new addon, its own CurseForge project)
- Pathwise UI (unit frames, action bars, healing frames, tooltips, fonts and
  the game's windows in the Pathwise look) moves here from its own
  repository, from its last commit there (pathwise-nn/Pathwise-UI 6e02f4b),
  as `PathwiseUI/`. It works on its own; with Pathwise it shares the accent.
- Its tests run with Pathwise's: `npm test` runs both, `npm run test:ui`
  only its own (`tests/ui/`). `tools/media-ui.js` draws its textures.
- `npm run set-version`, `tools/pack.js` and `tools/link.js` take it in;
  it shares the suite's version (0.1.1). A test checks the four agree.
- What it has so far:

#### Wayfarer look
- Signature plus Etched and Codex details: T.Etch (top highlight, bottom
  shadow, vertical sheen) on every panel, action button and tray slot;
  T.Sheen on health, power, cast, healing and experience bars.
- Cormorant Garamond Bold (OFL) for the options title, headings, the move
  bar and unit frame names; headings in title case with a fading rule.
- Trim color ("flair") from a dropdown (T.Dropdown, a new widget): Class
  (your class color), Default (each scheme's gold) or Custom (the color
  wheel, shown only then); on the Colors page and in scheme codes. The window's top line fades at both ends.
- Capsule switches (Media/disc.tga ends and knob, drawn by tools/media.js)
  with a soft knob shadow; picked choices pressed in (top inner shadow).
- The selected category's label in the trim color.

#### Healing frames (ideas from HealForever's notes and VuhDo's feature list; none of either's code or art used)
- Healing/Heal.lua, Clicks.lua, Heal.xml: a SecureGroupHeaderTemplate of
  secure unit buttons (party and raid, solo optional), off by default; a
  healer class is asked once (per character, ns.CharData).
- Health and incoming heals (UnitGetIncomingHeals) passed to bars as they
  come (secret or not); text from UnitHealthPercent with a curve or
  UnitHealthMissing + C_StringUtil.TruncateWhenZero; health color by class,
  green, or a game-evaluated color curve; range fade through
  C_CurveUtil.EvaluateColorValueFromBoolean; target edge the same way.
- Dispellable debuffs drawn by the game (C_UnitAuras.AddPrivateAuraAnchor),
  in combat too; out of combat a dispel-colored edge and your HoTs (own aura
  reads, paused when the client refuses). Aggro when UnitThreatSituation is
  readable. Mana bars.
- Click-casting: 11 mouse combos as secure attributes by spell name, class
  defaults (heal, HoT, big heal, cleanse, shield), drag a spell from the
  spellbook onto a box; applied out of combat. ClickCastFrames registered.
- Presets for every healing spec: Holy and Discipline Priest, Restoration
  Druid, Restoration Shaman, Holy Paladin (other classes: target and menu; a
  mage's Remove Lesser Curse). One layout for all: quick heal, HoT or
  instant, shield, big heal, two cleanses, group heal, target, menu and the
  spec's own spells on buttons 4 and 5. Spec from your talents (the tree with
  the most points) or a Spec dropdown on the Healing page.
- Forever's new healing spells in the presets: Penance, Prayer of Mending,
  Binding Heal, Riptide, Wild Growth, Oath of Light, named from Forever's
  class previews; not checked in game. A name the game doesn't know is
  skipped, never cast.
- Clicks fill in as you learn spells (a talent, a better heal as you level,
  a new spec), on SPELLS_CHANGED, LEARNED_SPELL_IN_SKILL_LINE, level and
  talent events, out of combat. A click you set or emptied yourself is never
  changed.
- Options page, move mode, hides the game's raid/party frames and Pathwise
  party frames while on.

#### Polish (ideas from studying EllesmereUI; none of its code or art used)
- Color schemes and every color your own (Colors page): six schemes,
  24 colors on the game's color wheel (ColorPickerFrame), right-click to
  reset one, back to the scheme, scheme codes to share (PWUI1:...).
- Motion (Anim.lua): one shared driver, idle when nothing moves; eased
  hovers, sliding switches, segmented choices with a gliding highlight,
  smooth scrolling with a fading thumb, fading windows, pages, bars, auras,
  cast bars (interrupted in red), XP numbers; health, power and experience
  eased by the game (StatusBarInterpolation, secret values included).
  "look.motion" off makes it all instant.
- Options window rebuilt: rows with label left and control right, hover
  grounds and dividers, the selected category a tab joined to the page,
  choices that look pressed in, "Move everything".
- Move mode (Movers.lua): one handle style for unit frames, bars and the
  tray (dimmed, corner brackets, plain names); a grid; drops snap to 8 px (Shift: free);
  Done locks all. /pwui move.
- Money display (Bottom/Money.lua): GetMoney/PLAYER_MONEY, gold/silver/
  copper in scheme colors (Colors > Money), counts to new amounts with a
  green/red flash, tooltip with this session and every character on the
  realm (account-wide ns.Data, untouched by resets; /pwui forget Name),
  click for bags, three styles, moves in move mode.
- Pixel-perfect 1 px borders (T.Border), one helper instead of five copies.
- Your target's accent line on party and focus frames.

#### Action bars
- Five bars of the game's own secure action buttons (ActionBarButtonTemplate)
  on Pathwise UI's bars: pages as the game's bars (main 1, bar 2 = 6,
  bar 3 = 5, right = 3, right 2 = 4); the main bar pages with stances, forms,
  stealth, vehicles and override bars through a state driver.
- Your bindings for the game's bars point at these (override bindings).
- Pathwise look: dark slot, thin border, accent on hover and checked, Inter
  key names and counts; buttons per row, size, spacing, empty slots, fade
  out of combat; move, reset; the game's action bars put away while on.
- Experience bar (UnitXP, GetXPExhaustion; reputation by
  C_Reputation.GetWatchedFactionData at the cap): as wide as the main bar and
  under it; the game's StatusTrackingBarManager put away.
- System tray and bag buttons: the game's own micro and bag buttons moved
  into two Pathwise rows, drawn as action-bar slots with glyphs; put back
  after the game lays them out again (MicroMenu, BagsBar).

#### Unit frames
- You, your target, its target, your pet, your focus (off by default) and
  your party: class-colored health (others by reaction), power, names,
  levels, short numbers; click to target, right-click for the menu.
- Debuffs (target, party; only yours optional), cast bars (you, target,
  focus), combat/resting/leader marks, portraits.
- Move, size, reset; the game's own unit frames put away while on.
- Secret values (Forever): passed straight to bars and text, never used in
  sums; timers and stack counts only when readable.

#### Look and feel

- Accent color: Pathwise blue, your class color, or one you type; shared
  with Pathwise when it is installed.
- Tooltips in the Pathwise look: flat ground, thin border by item quality or
  class color, class-colored names and health bars, optional mouse anchor.
- Inter for all the game's text, at your size; the game's font back when off.
- The game's windows on a flat ground with your accent along the top (modern
  frames only; others keep their look).
- Profiles: shared by every character or each its own; back to defaults.
- Options window (/pwui), minimap button, listed in Pathwise's suite.

#### Not checked in game yet
- Everything: the look of tooltips and windows on Forever, the fonts, the
  unit frames (health percent in particular: its 0-1 scale is a guess from
  the documentation), the action bars (casting, paging and keys in game).

## 0.1.1 (2026-11-04)

### Changed
- Pathwise Gear and Pathwise Bags are their own downloads on CurseForge,
  each needing Pathwise. Pathwise's download no longer includes them: if you
  use either, install it from its own page. Updating Pathwise may remove the
  copies that came with 0.1.0.
- `node tools/pack.js` builds one zip per addon (`dist/<Addon>-<x.y.z>.zip`);
  `docs/curseforge/` has a description and project settings for each.

## 0.1.0 (2026-11-04)

First version of the independent Pathwise, released as a beta on CurseForge.

### Leveling
- Leveling routes from 1 to 60 for every starting race on both sides
  (Durotar, Mulgore, Tirisfal Glades, Zephras Isle; Elwynn Forest, Dun Morogh,
  Teldrassil, Zephras Isle), handing over to the next zone by themselves.
- The guide follows the quest log: steps tick off as quests are taken,
  completed and handed in; class, race and faction steps show only to those
  characters; a quest not offered yet never holds the route.
- Skip a quest (or a quest and its follow-ups) and pick one nearby instead;
  the route resumes after it.
- Zones for your level, and a Routes panel with leveling, class quest,
  reputation, mount, pet and exploration guides.
### Pathwise Gear (new addon, part of the Pathwise suite)
- Upgrade advice in gold: a line on item tooltips ("+12.4% upgrade · Head"),
  an arrow on bag items that are upgrades, and the best quest reward.
- Scores on its own, needing no other addon: Pathwise's weights for all 27
  specs, ordered as the Icy Veins and Mobalytics Forever guides advise and
  spaced by Forever's stat rules (Warcraft Tavern). Picks the spec from your
  talents, or you choose. Shows each spec's stat priority.
- Forever's stats: shared crit for casters and melee, attack power that
  counts for ranged, Haste and Expertise (their names on items are not yet
  checked in game).
- Optional custom weights you paste in ("Intellect=1.2, Stamina=0.5").
- Best in Slot (Level): slot by slot, the best item this character can
  get by now (or a few levels ahead), where it comes from (quest, dungeon
  and boss, monster, vendor, world drop) and whether you have it. Click a
  slot: the arrow leads to the quest giver, dungeon entrance, monster or
  vendor. Worked out in game from the item stats the game gives and
  QuestieDB's Forever data; no BiS site's lists are used.
- Crafted gear in the list (1,576 weapons and armour from Forever's recipes):
  "Craft it: Tailoring 110", the recipe and where it is sold or drops (the
  arrow leads there), or "Crafted: ... (Auction House or a crafter)" for
  someone else's craft. Bind-on-pickup crafts count only for their crafter.
  Choose all crafts, only your professions', or none. Season of Discovery
  recipes Forever's files hold (99 make gear) are shown, marked "found in
  Forever, not confirmed", and can be hidden.
- Picking up a best-in-slot item for your level, or for the higher level it
  needs, is announced on screen with a sound and a chat line; such items
  get a gold star in the bags and a "Best in slot" tooltip line.
- Knows what each class can wear and wield, two-handers against both hands,
  rings and trinkets against the weaker one.

### Pathwise Bags (new addon, part of the Pathwise suite)
- One bag window in the Pathwise look (green), opened by your bag key: items
  grouped by what they are to you (Quest, Upgrades, Equipment, Consumables,
  Professions, Other, Junk) or as one grid; search by name, quest, upgrade or
  junk; the game's sort; free slots and money. Uses the game's own item
  buttons, so using, selling and dragging work as usual. Can be turned off.
- Markers on items: needed for a quest (in your log or later), material for
  your profession route, Pathwise Gear upgrade or best in slot, kept by you,
  can be sold.
- Selling junk: a "Sell junk" button on the vendor window with the count and
  gold (or sell on its own): greys and items you mark; optionally bound gear
  you can't use or is worse. Never what you keep, quest items you need,
  profession materials, upgrades.
- Bag space: a warning when bags are nearly full, with what to let go first.
- Mark items: keep (never sold) or junk, from the bag window.

### Maps and dungeons
- World map pins for the step shown (the arrow's target, the other goals,
  and where an objective's monsters are) and minimap pins that follow zoom,
  indoor scale and a rotating minimap; the arrow's target stays on the rim.
  Pathwise only reads the map, so it never taints it.
- Dungeons and raids for your level (29, Forever's own included): levels
  from the monsters inside, their quests with what stands for each, and the
  nearest entrance with an arrow to it; entrance pins on the world map.

### Professions
- Profession routes from 1 to 300 for all twelve professions, followed
  beside the leveling route: the next profession step shows in the guide
  window when it is on the way (Speed, Balanced or Crafting).
- Professions: a list of yours with skill and what is next; click one for its
  page. Professions dashboard: skill, where the guide stands, the best craft now and
  how many the bags make, materials for this rank, disenchanting, and the
  Tailoring + Enchanting tip. Advice only.
### No commands needed
- A minimap button (guide, settings; drag to move), key bindings in the
  game's Key Bindings menu, and a Waypoint & tools panel (a waypoint by
  coordinates, where you are, what the arrow sees). Every command's job is in
  the menus; the commands still work.

### Interface
- The Pathwise Signature look: guide window with full and compact modes,
  waypoint arrow, settings panel with sliders and exact values, window size
  50-150%, About, and Report this step (a copyable report for Discord).

### Data and credits
- Quest facts from QuestieDB's Forever data; routes adapted from Polestar
  (both GPL-3.0; see THIRD_PARTY.md).

### Suite
- Accent colour (Settings > Colour): Pathwise blue, your class colour, or one
  you type; "Whole suite in this colour" puts Gear, Bags and the rest in it
  too. Pathwise UI, when installed, keeps the same accent.
- Each suite addon has its own minimap button in its colour (Pathwise Gear:
  gold arrow, Pathwise Bags: green bag), placed apart, draggable, each with
  its own show/hide switch; its settings open beside it.
- Back in the side panel: from a suite addon's settings to where you came
  from, or to Pathwise's settings.

### Fixed
- Enchanting at 225 said "Train new spells at your class trainer" instead of
  where Artisan is taught: it now says Annora teaches it inside Uldaman
  (Badlands). Riding steps in the mount guides name their riding trainer
  too, instead of the class trainer.
- Running the tests on Linux or macOS left a file named `nul` behind.
- Pathwise Gear and Pathwise Bags kept a "-dev" version when a release was
  set; `npm run set-version` now sets all three addons.
- Map pins for an objective's monsters had lost the monster's name.
- Settings, Professions and the other panels drew at the top left of the
  screen with "anchor family connection" errors: the panel's scrolling area
  was anchored to its own contents.
- Sliders swung between their ends while dragged ("Window size" moved the
  panel under the pointer): the panel now holds still while a slider is
  dragged, and the value follows the pointer step by step.
- Count sliders (bag window width, free slots) showed "1200 %".
- Setting labels ran under their buttons; they now wrap.
- The bag key opened the Pathwise bag window and closed it at once.
- An error at login on Forever: Pathwise listened for a Classic event name
  (LEARNED_SPELL_IN_TAB); it uses Forever's (LEARNED_SPELL_IN_SKILL_LINE)
  and skips any event the client does not have. Tests now reject events
  Forever lacks.

### Not verified in game yet
- Reading recipes from the profession window, and the Enchanting skill needed
  per item level (Classic's table, shown with "≈").
- Most routes past the Tirisfal Glades start.
