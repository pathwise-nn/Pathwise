# Pathwise Heal

Click-to-heal party and raid frames for World of Warcraft: Forever, like
HealBot or VuhDo. A free, open-source addon by **leight_nn & florp** (`_nn`).

**Works on its own.** You don't need Pathwise or Pathwise UI. With either
installed it keeps the same accent color; with Pathwise UI it can hide Pathwise
UI's party frames while its own frames show your party. Options: `/pwheal`
or its minimap button.

## Healing frames (off until you want them)

- Your party or raid as a grid built for healing; a priest, druid, paladin or
  shaman is asked once, and anyone can turn it on: type /pwheal.
- Keybinds, like the game's own Key Bindings: under /pwheal > Healing >
  Keybinds, click Create a keybind, press what you want, then give it a
  spell (type the name or drag it from your spellbook). Press a mouse button
  on the box (left, right, middle, 4 or 5), roll the mouse wheel or press a
  key, alone or with any of Shift, Ctrl and Alt. A mouse button is that click
  on a frame; a key or the wheel casts on whoever your mouse is over, in a
  fight too, and over a healing frame takes the place of what it does
  elsewhere (keys: up to 10, kept per spec). The × beside one removes it.
- The tooltip over a frame lists your keybinds: hover for the plain ones,
  hold Shift, Ctrl or Alt to see theirs (Show them in the tooltip turns it
  off).
- Profiles: named sets of keybinds and spec (PvE, PvP, Raid...),
  per character. Your first set is Default. Under /pwheal > Healing >
  Profiles, click Create a profile, give it any name and Save: it joins the
  list and starts empty, for the keybinds you make (or Use the preset to
  fill it). Switch with the Profile dropdown or
  /pwheal profile <name>, which works in a macro. In a fight the frames keep
  the old clicks until it ends.
- Trinkets: a keybind can use your top or bottom trinket on
  the person (type trinket 1 or trinket 2, or drag a worn trinket from your
  character pane onto the box). Whatever trinket is in that slot is used.
- A preset for every healing spec: Holy or Discipline Priest, Restoration
  Druid, Restoration Shaman, Holy Paladin. Pathwise Heal picks it from your
  talents, or choose it under /pwheal > Healing > Spec. The same layout for
  every spec: left quick heal, right HoT, middle shield, Shift big heal or
  cleanse, Alt group heal or second cleanse, Ctrl target or menu, buttons 4
  and 5 your spec's own spells.
- Spells fill in as you learn them: talents like Penance, Swiftmend or Holy
  Shock appear once you have them, and a better heal replaces a lower one as
  you level. A click you set yourself is never changed.
- Role icons in the top left (tank, healer, damage): the role the game has
  for them, a raid's main tank, or the only role their class can take.
- Heals on the way, what each person is missing (or their percent), aggro,
  mana, and fading out of range.
- A buff row (top right): your HoTs first, with the time left in its last
  minute (red and blinking when one is about to run out), then big defensives and the
  buffs you put on them. A debuff row (along the bottom): the ones you can
  remove on the left, in their type's color, the others on the right.
- Left click on a debuff you can remove casts the spell that removes it;
  every other click on it is the frame's own. In a fight Blizzard's aura
  containers draw the same rows: your buffs (HoTs first, with the time left)
  and someone else's big defensive, the debuffs you can remove with the
  game's border and corner icon for their type (Magic, Curse, Disease,
  Poison) and the frame's edge in that color, the others with their type's
  border. Your cleanse clicks (Shift or Alt + right) remove debuffs there.
  A client without the containers gets the game's private aura row instead.
- Forever keeps health, range and auras secret from addons: the frames pass
  those straight to the game's bars and let the game draw what it hides.

## Developing

Pathwise Heal lives in this repository beside Pathwise and Pathwise UI
(folder `Pathwise_Heal/`).

- Its own code: `Healing/` (the frames, their buff and debuff rows in
  `Auras.lua`, and click-casting), `Pages.lua` (its
  options pages) and `Identity.lua` (its name, settings and `/pwheal`).
- `Kit/` and `Media/` are **copies** of Pathwise UI's shared files (settings
  and events, theme, motion, widgets, move mode, options window, minimap
  button) and its media, so Pathwise Heal can stand alone. Edit the originals
  in `PathwiseUI/`, then run `npm run kit`. The tests fail, and
  `node tools/pack.js` refuses to build, while a copy is out of date.
- `npm run test:heal` (`lua5.1 tests/heal/run.lua`): its tests, alone and
  beside Pathwise UI. `npm test` runs every suite.

GPL-3.0 (see `LICENSE`). Third-party material: `THIRD_PARTY.md`.
