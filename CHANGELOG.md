# Changelog

Format: [keep a changelog](https://keepachangelog.com/en/1.1.0/).
Version headings match `manifest.json`'s `version`.

## [2.0.1] - 2027-01-01

Tested with WoobOS 2.0.4 and with OmniUI 0.5.6, each on its own.
OmniUI covers Gen 1 to 3.

### Fixed
- OmniUI: the QOL COMP settings page and EDIT START MENU were redrawn as plain
  menus (no title, no pop-up choices), and Gold, Silver and Crystal's RELEARN
  list came out blank. They now show as they are.
- OmniUI: L is A no longer presses A on its bag, PC, Pokedex and shop screens,
  where L already turns the page.
- OmniUI: FULL SCREEN MENUS stands aside while its overlay is on.
- OmniUI: RENAME added to its PC, and DECAPITALIZATION applies to its text.
- WoobOS: FULL SCREEN MENUS no longer scales or blacks out WoobOS's own screens.
- WoobOS on Red, Blue and Yellow: RENAME and RELEARN sit above CANCEL in its
  party menu, as on the other games.

### Changed
- L is A is gone from the GBA games. Ruby, Sapphire, Emerald, FireRed and
  LeafGreen have L=A in their own OPTIONS, under BUTTON MODE.
- GEN 2 BAG leaves the bag to OmniUI's own pockets while its overlay is on.
- With WoobOS installed, EDIT START MENU can move SAVE but not hide it.

## [2.0.0] - 2026-12-31

### Added
- HeartGold and SoulSilver. CHOOSE PKMN, DECAPITALIZATION, EXP SHARE, FAST
  POKECENTER, FIELD MOVES, HM BADGES, FORGET HMS, HIDDEN ITEM SHINE, KEEP TMS, LOW
  HP BEEP, RELEARN MOVES, REMATCH, RENAME, SCROLLING and SELECT SWITCH work there,
  and the QOL COMP row is in their OPTIONS as well. SELECT SWITCH also works in
  the PC's MOVE POKEMON. REMATCH lets the Gym Leaders agree on any day, at any hour.
- SAFARI DAYS and VOLTORB FLIP, for HeartGold and SoulSilver only, on by default:
  what you place in the Safari Zone attracts Pokemon as if it had been there the
  longest, and losing a round no longer drops your level.
- Black and White. CHOOSE PKMN, DECAPITALIZATION, EXP SHARE, FAST POKECENTER, FIELD
  MOVES, FORGET HMS, HIDDEN ITEM SHINE, LOW HP BEEP, RELEARN MOVES, REMATCH, RENAME,
  SCROLLING, SELECT SWITCH and TOGGLE RUN, and the QOL COMP row. REMATCH includes the
  Gym Leaders.
- CITY STAYS (on by default) and SEASON (REAL by default), for Black and White only:
  nobody moves out of Black City and White Forest, and you can pick the season.
- REPEL PROMPT (OFF / ON, on by default), on every game: when a Repel wears off
  you're asked if you want to use another one.

### Changed
- L is A is on every game now, and on by default. It was for Red to Crystal, and off.
- Works with WoobOS 2.0.0 on all 15 games. On WoobOS's screens L only turns the page,
  and FAST POKECENTER stands down while WoobOS's Poke Center setting is on, on every
  game.
- What used to be always on has toggles now, all on by default: BIGGER BAG,
  CAUGHT ICON, EXP BAR, GEN 2 BAG, SELECT SWITCH and SHOP BAG COUNT. Each is
  listed only in the games where it does something.
- DECAPITALIZATION writes a question or a sentence in capitals as a sentence:
  "TEACH WHICH MOVE?" is "Teach which move?" (it was "Teach Which Move?"). A word
  that is only stressed follows its sentence: "This is NOT my day!" is "This is
  not my day!". WFC, DS, GTS, DNA, BGM, IR and EXPN keep their capitals, and a label
  that ends in ON reads "On", like "Off".

## [1.7.9] - 2026-12-31

### Added
- QUEST RECAP (OFF / ON, off by default), on FireRed and LeafGreen only. Off, the
  replay after Continue of what you did before you saved ("Previously on your
  quest...") is skipped and you're straight back in the game. ON is the normal
  game: the recap plays. The game keeps recording either way, so once it's on the
  next save you load shows the recap as usual.

## [1.7.8] - 2026-12-31

### Added
- L is A (OFF / ON, off by default) on Red, Blue, Yellow, Gold, Silver and Crystal,
  the same as the GBA games' own: L stays L and presses A as well. L is the left
  bumper (SPEED - stays on the left trigger), Q on the keyboard, and a new L button
  on the touch screen while the toggle is on.

### Changed
- HM BADGES sits right under FIELD MOVES in the list.

## [1.7.7] - 2026-12-31

### Added
- HM BADGES (OFF / ON, on by default), on every game. ON is the normal game.
  With it off, Cut, Fly, Surf, Strength, Flash, Rock Smash, Waterfall, Whirlpool
  and Dive work outside battle without their Badge: from the party menu, and by
  pressing A on trees, rocks, boulders, water, waterfalls and dive spots. The
  Pokemon still has to know the move, or have it through FIELD MOVES or Free
  Roam. Badges keep everything else they do: obedience, stat boosts in battle,
  and the guards who ask to see them.
- For other mods: `exports.hmBadges(move)`, false while no Badge is needed. Free
  Roam 1.9.9 and up follows it.

### Fixed
- Red, Blue and Yellow: with FIELD MOVES on, a Pokemon that knew Cut, Fly, Surf,
  Strength or Flash could use it before you had its Badge. The Badge is asked
  for again (unless HM BADGES is off).

## [1.7.6] - 2026-12-31

### Fixed
- Red, Blue and Yellow with WoobOS: Poke Balls, the Bicycle, fishing rods, TMs
  and every other Ball or key item did nothing when used, in battle or in the
  field. It happened with Gold, Silver or Crystal imported, when this mod
  gives the bag its Gen 2 pockets: WoobOS looks an item up in the game's own
  bag, and only the open pocket was in there. The whole bag is there now, and
  it turns into pockets only when it is on screen.
- A nickname typed on WoobOS's page after a first catch was lost while RENAME
  was on (the default), on every game. It is kept now. A name any other mod
  gives a caught Pokemon is kept as well.

## [1.7.5] - 2026-12-29

### Fixed
- KEEP TMS on the five GBA games: with WoobOS installed the TM was still used
  up. WoobOS teaches TMs from its own Pokemon menu, and 1.7.4 only kept the TM
  while the game's own menu was open. It now goes by the move being taught, so
  it works from any menu. Selling, tossing, storing or giving a TM to hold
  still uses it up.
- FIELD MOVES on the five GBA games: the cart's own scripts never asked it.
  On Ruby, Sapphire and Emerald, pressing A on trees, rocks, boulders, water,
  waterfalls, dive spots and secret base spots only worked with a Pokemon that
  really knew the move. FireRed and LeafGreen scripts that check for a move are
  covered as well.
- FULL SCREEN MENUS hid part of a menu when another mod draws Pokemon at window
  resolution (WoobleView). Everything drawn after the Pokemon's picture was
  missing. On Emerald, RELEARN's "which move should be forgotten?" screen was
  left with only its frame.
- RELEARN did not open on Ruby and Sapphire. It now opens those games' own
  Move Tutor screen.
- FORGET HMS on Red, Blue, Yellow, Gold, Silver and Crystal: with WoobOS
  installed, its own "which move to forget" list still refused HM moves. It
  follows the toggle now.
- FIELD MOVES on Red, Blue, Yellow, Gold, Silver and Crystal could stay off
  for the whole session if the list of TMs was asked for before the game's
  items had loaded.
- Red, Blue, Yellow, Gold, Silver and Crystal: the button hint at the bottom of
  QoL Comp's own lists (RELEARN, EDIT START MENU, the QOL COMP options page)
  was cut through by the border.

## [1.7.4] - 2026-12-27

### Added
- FORGET HMS (OFF / ON, on by default), on every game. With it on, an HM move
  can be chosen at any "which move should be forgotten?" question: level-ups,
  TMs, move tutors, RARE CANDY, evolution and RELEARN.

### Changed
- Most toggles now start switched on. New defaults: CENTER CAMERA, FIELD MOVES,
  FORGET HMS, FULL SCREEN MENUS, HIDDEN ITEM SHINE, KEEP TMS, RELEARN MOVES,
  RENAME and DECAPITALIZATION on; CHOOSE PKMN on TRAINER; FAST POKECENTER on
  FAST; LOW HP BEEP on OFF (MUTED); REMATCH on NORMAL; RUNNING SHOES on B TO RUN;
  SCROLLING on NORMAL. EXP SHARE, GAMBLE ODDS and TOGGLE RUN still start at the
  normal game. A toggle you have already changed keeps your setting; one you
  never touched moves to the new default.
- Shops on the GBA games: the count while browsing the list is gone. Emerald,
  FireRed and LeafGreen already show IN BAG while you choose how many to buy,
  and are now left as they are. Ruby and Sapphire never had that box, so they
  get one of their own at the same moment. Gen 1 and Gen 2 are unchanged.

### Fixed
- KEEP TMS did nothing on Ruby, Sapphire, Emerald, FireRed and LeafGreen. The
  GBA party menu spends the TM itself, and the toggle only covered a different
  route. Selling, tossing, storing or giving a TM to hold still uses it up.
- FAST POKECENTER did nothing on the five GBA games. It looked for the nurse
  by name, but GBA scripts are known only by address. It now recognises her
  script by what it does. FireRed and LeafGreen also ask their question in a
  different way from the other three, which is answered now too.
- FAST POKECENTER on Gold, Silver and Crystal: the nurse could turn her back
  and turn round again instead of bowing. The cart bows her by facing her UP,
  which is a bow only on its own nurse sprite. She now stays facing you and
  bows, for a little longer than before. On a replacement sprite with no bow
  she dips instead. Red, Blue and Yellow got the same protection.
- RENAME on Emerald: Prof. Birch no longer asks for a nickname for your
  starter.
- CHOOSE PKMN on Gold, Silver and Crystal: the first Pokemon's PSN, PAR and so
  on no longer shows on the one you picked.

## [1.7.3] - 2026-12-22

### Changed
- TOGGLE RUN now sits right under RUNNING SHOES in the options, with
  SCROLLING below it.
- Theeohn's own code is now under the MIT license (1.7.2 and earlier were
  GPL-3.0). Parts from other projects keep their own terms; see `LICENSE`.

## [1.7.2] - 2026-12-19

### Added
- TOGGLE RUN (OFF / ON, off by default), on every game. With RUNNING SHOES
  set to B TO RUN, a press of B on the field starts running and keeps you
  running until you press B again. A B that closes a menu or text box does
  not count.

## [1.7.1] - 2026-12-16

### Fixed
- Crash at boot ("Maximum stack depth reached") with SuperVoxel69 installed
  and DECAPITALIZATION on, on Red, Blue, Yellow, Gold, Silver and Crystal.
  With the toggle on, the game's text-width function returned an extra empty
  value, which made SuperVoxel69's "building voxels" screen fail on every
  frame. The GBA games use a different font and did not have this bug.
- The same mistake in the mod's other wrappers, on every game: each now hands
  back exactly what the game's own function returned.
- FULL SCREEN MENUS: a failed draw can no longer leave the graphics state
  pushed.

## [1.7.0] - 2026-12-13

Checked against gen1recomp v0.4.12 plus the two commits after it (f39b91e3).

### Changed
- SELECT quick switch stands down while WoobOS is installed, on every game.
  It is meant for the game's own party menu.
- Every fallback after an engine error now writes one warning to the log
  instead of staying silent.

### Fixed
- CHOOSE PKMN, Gold / Silver / Crystal with WoobOS: A now closes the lead
  list after sending the pick.
- CHOOSE PKMN, GBA games: the "Go!" line is no longer skipped after a pick.
- CHOOSE PKMN, Red / Blue / Yellow: picking a fainted Pokemon no longer
  errors; it says why and asks again.
- CHOOSE PKMN, GBA double battles: the partner's Pokemon can no longer be
  picked as the lead too (it would have been on the field twice).
- CHOOSE PKMN, GBA games: a refused pick shows the game's own message instead
  of the word "fainted" or "egg".
- RENAME and RELEARN, GBA games: they now change the real Pokemon when another
  mod also hooks the party menu.

## [1.62] - 2026-12-13

### Changed

- FIELD MOVES stands back while Free Roam 1.4.0 or later is installed.
  Free Roam now has the same field moves built in, always on. QoL Comp
  sees Free Roam's `fieldMoves` export and adds no rows of its own, so no
  move is listed twice. With an older Free Roam, or without it, FIELD
  MOVES works as before.

## [1.61] - 2026-11-29

A review pass: bug fixes, error reporting and per-frame cost. No option,
value or default has changed.

### Fixed

- HIDDEN ITEM SHINE now shows on Gold, Silver and Crystal. The ground-pass
  wrapper called its drawer before the drawer was declared, so it reached
  for a global that was never set. The error was caught and dropped, and no
  sparkle was ever drawn.
- FIELD MOVES on the Gen 3 games could stay off for a whole session. The
  TM/HM table was built once and never rebuilt, so a lookup made before the
  game's data had loaded kept an empty table. An empty walk is no longer
  kept, and the table is rebuilt on every game load.
- The Gen 2 pocketed bag on Red, Blue and Yellow could leave the graphics
  stack one level deeper on every frame if its pocket header failed to
  draw, until LÖVE stopped with a stack overflow. The state is now always
  popped.
- Gen 1's shop list puts its item counts back even if the list fails to
  draw. Before, a failed draw left rows showing the borrowed "×999" label
  with no count.
- FULL SCREEN MENUS keeps the menu on whole pixels. The scale is kept to two
  decimal places, rounded down so it never overruns the window, and the
  menu's corner is placed on a whole pixel, so no column of the scaled menu
  comes out wider than its neighbours.

### Changed

- Failures that were silently dropped are now logged once each in the mod
  log, which helps bug reports. This covers sound cues, the rematch
  battle music and flags, the nickname-skip answer, EXP SHARE's Gen 3 EVs,
  option reads and START menu layout saves. The game still carries on
  exactly as before.
- When a draw that QoL Comp adds (EXP bars, shop counts, hidden-item
  sparkles) fails part-way, the colour it had set is put back, so the rest
  of the frame is not tinted. The failure is logged once.
- Less garbage collection while menus are open. The shop counts on every
  generation and the Gen 3 options page no longer build new functions or
  option tables every frame, and Gen 3's "IN BAG" label is looked up once
  per session instead of every frame.

### Development

- `.luacheckrc` added (LuaJIT 2.1 profile). `luacheck .` now reports no
  warnings. It is a dotfile, so it stays out of the release zip.
- 13 new headless tests (740 in all) cover the Gen 2 sparkle, the draw
  guard's colour restore and log-once, two-place scale rounding and the
  FULL SCREEN MENUS scale.

## [1.6] - 2026-11-26

### Added

- EXP SHARE: OFF / ON (GEN2) / ON (GEN6), on all eleven games.
  - ON (GEN2): after the normal award, the next Pokémon in the party (not
    fainted, not an egg, didn't fight) gets half the EXP and half the EVs or
    stat exp of each Pokémon that fought.
  - ON (GEN6): every non-fainted, non-egg Pokémon in the party gets EXP when
    a foe faints or is caught. Pokémon that fought get the full amount each;
    the rest get 50%. Every one of them gets the full EVs, level 100 included.
    A held EXP. SHARE has no effect in this mode.
  - Both modes pay through each game's own EXP routine, so level-ups, moves,
    evolutions, the traded and Lucky Egg boosts and Pokérus work as normal.
    That includes mods that split Gen 1's SPECIAL stat.

## [1.53] - 2026-11-25

### Fixed

- EDIT START MENU no longer rearranges rows on its own. The layout is now a
  single stored column in your order. The editor shows it, MOVE swaps two
  neighbouring rows in it, and the START menu is its rows sorted by that
  column with hidden ones left out. The old rules that ranked placed rows,
  appended "the rest" and kept QUIT last could reshuffle rows you'd placed
  (a row put below QUIT jumped back above it, for example). They're gone,
  on every game.
- A row that appears later (POKéDEX and POKéGEAR on Gold, Silver and
  Crystal, or a mod installed since) goes just above the row that follows it
  in the game's own menu, once, and stays wherever you then put it.

### Changed

- RUNNING SHOES (B TO RUN) on Gen 3 now lets you run anywhere you can walk,
  including indoors, in long grass, in hot springs, and on Pacifidlog's logs
  and Fortree's bridges. This works with or without the real shoes. Bike,
  surfing and underwater are unchanged.

## [1.52] - 2026-11-25

### Fixed

- EDIT START MENU's list was not always the START menu's order, so moves
  landed in the wrong place. The editor listed rows in the order the mod first
  saw them. On Crystal, POKéDEX and POKéGEAR unlock after that, so they sat at
  the bottom of the editor while the menu kept them near the top. A row that
  appeared after a layout was set was also placed differently in each (above
  QUIT in the menu, after it in the editor). The editor and the START menu are
  now laid out by the same code on every game, so the list you edit is the
  menu you get.

## [1.51] - 2026-11-25

### Fixed

- EDIT START MENU changes now show as soon as you back out of the editor.
  On Gold, Silver, Crystal and the Gen 3 games, the editor is reached from
  inside the START menu (START → OPTION → QOL COMP, or START → MODS). Those
  games go back to the START menu that was already open, built before the
  edit, so the new order or hidden rows didn't appear until START was closed
  and opened again. The open menu is now rebuilt after every MOVE, HIDE, SHOW
  and RESET LAYOUT. Red, Blue and Yellow already rebuilt it.

## [1.5] - 2026-11-25

### Fixed

- EDIT START MENU could list rows twice, slightly out of order. A row
  learned once by its id and once by its label is now one row. The editor
  lists only the rows the START menu actually shows, and a layout that
  was already doubled is repaired the first time it loads.
- The QOL COMP button in the game's OPTIONS screen opened the Mod Manager's
  mod list. It now opens QoL Comp's own toggles, on every game; B returns to
  OPTIONS.

### Changed

- RENAME is now in the PC too: on the menu a Pokémon opens in a box (and,
  on Gen 3, in the party list), just above CANCEL.
- RENAME also skips the "give a nickname?" question when a Pokémon joins
  you (catches, gifts, the Bug-Catching Contest and egg hatches on every
  game). It keeps its species name, as answering NO would.
- Shorter description in the Mod Manager.

## [1.4] - 2026-11-25

First public release.
