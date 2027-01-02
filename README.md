# QoL Comp

A quality-of-life compilation for **fifteen games, Red to Black and White**:
toggles for everything it changes, and a START menu editor on the
older games, in one mod. Most toggles are on from the start, so you get the
improvements as soon as you install it. Anything you don't want can be turned
off, and the normal game comes straight back. Nothing is hidden: if the mod
changes it, there's a toggle for it.

- **Faster everyday play:** hold the d-pad to scroll menus, run with B, a
  quicker Pokémon Center, TMs that aren't used up.
- **More control:** rename from the party menu or PC, relearn moves, use field
  moves without teaching them, pick who leads a battle, rematch beaten
  trainers, share EXP with the whole team.
- **Easier on the eyes:** normal-case text instead of ALL CAPS, a centred
  camera on the Game Boy games, full-screen menus on the GBA games.
- **Your START menu, your way:** move or hide any row, including rows other
  mods add.

## Install

**Easiest:** in the game's launcher, use **Import mod .zip** (or just drag
`qol_comp-2.0.1.zip` onto the game window). Works the same on Windows, Mac and
Linux.

**Manually:** unzip `qol_comp-2.0.1.zip` into a `qol_comp` folder inside the
game's `mods` folder:

| OS | Mods folder |
| --- | --- |
| Windows | `%APPDATA%\LOVE\pokemon-love2d\mods\qol_comp` |
| macOS | `~/Library/Application Support/LOVE/pokemon-love2d/mods/qol_comp` |
| Linux | `~/.local/share/love/pokemon-love2d/mods/qol_comp` |

(Portable installs keep `mods` in the game's own folder instead.)

Either way, finish by enabling **QoL Comp** in the Mod Manager (`F10`) or a
profile.

Supports Red/Blue/Yellow, Gold/Silver/Crystal,
Ruby/Sapphire/Emerald/FireRed/LeafGreen, HeartGold/SoulSilver and Black/White.

## Options

The options are in two places, and both show the same settings:

- the game's own **OPTIONS** screen → **QOL COMP**, at the bottom of the list.
  This opens QoL Comp's toggles directly; **B** takes you back to OPTIONS.
- **Mod Manager** (`F10`) → **QoL Comp** → **OPTIONS**

Each game lists only the toggles that do something there; the table says which
those are. HeartGold/SoulSilver and Black/White have a section of their own below.

**EDIT START MENU** is at the top (not on the DS games), followed by the toggles in alphabetical
order, with HM BADGES right under FIELD MOVES and TOGGLE RUN right under
RUNNING SHOES. Press **A** or
**LEFT/RIGHT** to change a value. **RESET DEFAULTS** at the bottom puts every toggle back to the defaults
below (your START menu layout is kept). Updating the mod never changes a toggle
you have already set.

| Option | Values | Default | What it does |
| --- | --- | --- | --- |
| `EDIT START MENU` | press A | – | *Not on HG/SS and B/W.* Opens the START menu editor (see below). |
| `BIGGER BAG` | OFF / ON | ON | *Gen 1/2, Ruby/Sapphire/Emerald.* Up to 999 of an item in one stack. On Gen 1/2 the item pocket also holds 255 different items. (FireRed, LeafGreen and the DS games stack to 999 themselves.) |
| `CAUGHT ICON` | OFF / ON | ON | *Red/Blue/Yellow only.* A ball marker next to wild Pokémon you already own. |
| `CENTER CAMERA` | OFF / ON | ON | *Gen 1/2 only.* Puts the player on the true centre of the screen. The Game Boy screen is an even 10 tiles wide, so the original sits the player half a tile left of centre. |
| `CHOOSE PKMN` | OFF / TRAINER / T+WILD | TRAINER | The opponent comes out first, then you choose which Pokémon to send out. TRAINER asks in trainer battles; T+WILD in wild battles too. B keeps your normal lead. |
| `CITY STAYS` | OFF / ON | ON | *B/W only.* People no longer move out of Black City and White Forest. |
| `DECAPITALIZATION` | OFF / ON | ON | Changes ALL-CAPS text to normal case in dialogue, battles and menus. |
| `EXP BAR` | OFF / ON | ON | *Red/Blue/Yellow only.* An EXP bar in battle under your HP bar, and in the party menu. |
| `EXP SHARE` | OFF / ON (GEN2) / ON (GEN6) | OFF | ON (GEN2): the next Pokémon in the party also gets half the EXP and EVs. ON (GEN6): the whole team shares the EXP, and catching pays out too. |
| `FAST POKECENTER` | OFF / FAST / NOW | FAST | FAST: the nurse's first line, then straight to healing. NOW: heals with no text at all. Either way she still bows, and you're turned away from the counter afterwards. Stands down while WoobOS's Poké Center setting is on. |
| `FIELD MOVES` | OFF / ON | ON | A Pokémon can use a field move it doesn't know, if you have the TM/HM, it could learn the move, and the move would work right where you are. With Free Roam 1.4.0 or later installed this does nothing: Free Roam has the same field moves built in, always on. |
| `HM BADGES` | OFF / ON | ON | *Not on B/W, where HMs never need one.* ON is the normal game. OFF: HM moves work outside battle without their Badge. |
| `FORGET HMS` | OFF / ON | ON | HM moves can be forgotten like any other move, wherever the game asks which move to forget. |
| `FULL SCREEN MENUS` | OFF / ON | ON | *Gen 3 only.* Full-screen menus (bag, party, summary, Pokédex, PC) are scaled up to the window's height. |
| `GAMBLE ODDS` | NORMAL / LUCKY | NORMAL | *Not on HG/SS and B/W.* LUCKY makes the Game Corner pay out about twice as often. |
| `GEN 2 BAG` | OFF / ON | ON | *Red/Blue/Yellow, with Gold, Silver or Crystal imported.* The bag uses Gen 2's four pockets. LEFT/RIGHT switches pockets. With WoobOS installed you see WoobOS's own Bag instead. |
| `HIDDEN ITEM SHINE` | OFF / ON | ON | A small twinkle shows where a hidden item is. |
| `KEEP TMS` | OFF / ON | ON | *Not on B/W, where they last anyway.* TMs aren't used up when you teach them. |
| `L is A` | OFF / ON | ON | *Not on the GBA games, which have L=A in their own OPTIONS.* The L button also presses A. See below. |
| `LOW HP BEEP` | ON (BEEPS) / OFF (MUTED) | OFF (MUTED) | OFF (MUTED) silences the low-HP alarm (on B/W the battle's own music plays on). ON (BEEPS) is the normal game. |
| `QUEST RECAP` | OFF / ON | OFF | *FireRed / LeafGreen only.* OFF skips "Previously on your quest…" after Continue, so you're straight back in the game. ON is the normal game: the recap plays. The game keeps recording either way, so once it's on, the recap shows the next time you load. |
| `RELEARN MOVES` | OFF / ON | ON | Adds a RELEARN row to the party menu. |
| `REMATCH` | OFF / ON (NORMAL) / ON (TRAINING) | NORMAL | Rematch any trainer you've beaten. TRAINING scales their team to your progress. On HG/SS and B/W this covers the Gym Leaders as well: see their sections. |
| `RENAME` | OFF / ON | ON | Adds a RENAME row to the party menu and the PC, and stops the "give a nickname?" question when you catch, receive or hatch a Pokémon. |
| `REPEL PROMPT` | OFF / ON | ON | When a Repel wears off, you're asked if you want to use another one. |
| `RUNNING SHOES` | OFF / B TO RUN | B TO RUN | *Not on HG/SS and B/W.* Hold B to run. |
| `TOGGLE RUN` | OFF / ON | OFF | *Not on HG/SS.* Needs RUNNING SHOES on B TO RUN. Press B once on the field to start running and keep running; press B again to stop. B in menus and text boxes doesn't count. |
| `SAFARI DAYS` | OFF / ON | ON | *HG/SS only.* What you place in the Safari Zone attracts Pokémon as if it had been there the longest. |
| `SCROLLING` | OFF / NORMAL / FAST | NORMAL | Hold the d-pad in a menu and the cursor keeps moving. |
| `SEASON` | REAL / SPRING / SUMMER / AUTUMN / WINTER | REAL | *B/W only.* REAL is the normal game: a new season each month. The others keep it at the one you pick. |
| `SELECT SWITCH` | OFF / ON | ON | In the party menu, SELECT on a Pokémon, then A or SELECT on another, swaps them. B cancels. Stands down while WoobOS is installed. On HG/SS it works in the PC too. |
| `SHOP BAG COUNT` | OFF / ON | ON | *Gen 1/2, Ruby/Sapphire.* Shops show how many of an item you already have: "×6 in bag" on Gen 1/2, the IN BAG box on Ruby/Sapphire. (The later games do this themselves.) |
| `VOLTORB FLIP` | OFF / ON | ON | *HG/SS only.* Losing a round no longer drops your level, until you leave the table. |

### Edit Start Menu

Press A on an entry to get **MOVE** and **HIDE** (or **SHOW** for a hidden
one). MOVE picks the entry up; UP/DOWN carries it and A or B puts it down.

- The editor's list is your START menu, top to bottom. Every row stays
  exactly where you put it.
- Each generation keeps its own layout.
- Rows added by other mods (like GAMESHARK) can be moved and hidden too.
- A row that appears later (POKéDEX or POKéGEAR once you get them, a mod you
  install) goes just above the row that comes after it in the game's own
  menu, or at the bottom if nothing does. After that it stays where you put
  it.
- **MODS** can be moved but never hidden, so the Mod Manager is always
  reachable.
- **RESET LAYOUT**, the last row, restores the game's own order and shows
  everything again.
- Changes show straight away, including in a START menu that's still open
  behind the editor.
- The editor lists what the START menu showed the last time it was opened, so
  open the START menu once before your first edit, and again after installing
  a mod that adds a row. A row that's gone (a mod you've removed) drops off
  the list but keeps its place in case it comes back.

### HeartGold and SoulSilver

The same toggles as above, with these differences:

- **Two of their own.** SAFARI DAYS: blocks in the Safari Zone take up to 250 days to bring their rarest
  Pokémon; now they do from the start. Your save keeps the real number of days,
  so turning it off puts you back where you were. VOLTORB FLIP: as in the table.
- **SELECT SWITCH in the PC.** In MOVE POKÉMON, SELECT picks up the Pokémon under
  the hand without the menu, and puts it down again. On an empty place SELECT
  still turns to the other screen, if you play with one.
- **RENAME** is in the party menu, not in the PC.
- **RELEARN MOVES** opens the game's own move relearner.
- **CHOOSE PKMN** leaves double battles, and battles with a partner, alone.
- **REMATCH** also covers the Gym Leaders. Each one normally agrees at one hour of
  one day of the week when you call; while it's on, any time will do. You still need
  all sixteen Badges and their phone number, and getting the number works as it
  always has. They come to the Fighting Dojo with the stronger team the game has for
  this; TRAINING doesn't change it.
- REMATCH steps aside for a trainer who has phoned you about a rematch: they
  have a better team waiting.
- **SCROLLING** is for the menus that don't repeat by themselves, such as the
  party, the Bag, OPTIONS and the recomp's and other mods' screens. The PC, the
  Pokédex and the summary already do, and keep their own speed.
- **Not there, because these games already have it:** 999 to a stack, the count in
  shops, the EXP bar, the caught icon and a button that keeps the running shoes on.

### Black and White

The same toggles as above, with these differences:

- **Two of their own.** CITY STAYS: everybody in Black City and White Forest loses
  five points a day and gets three back for a visit, so sooner or later they all
  leave; now they lose none. Nobody comes back who has already left. SEASON: pick one
  and it's that season as soon as you close the menu. Around Twist Mountain and
  Icirrus City, where winter is another map, it waits until you leave the area, as
  the game itself does. REAL goes back to the calendar.
- **REMATCH** includes the eight Gym Leaders, who never battle again in the normal
  game. Talk to one whose Badge you have. You get the prize money, but no second
  Badge or TM.
- **CHOOSE PKMN** is for single battles. Double, triple and rotation battles, and
  battles with a partner, are left alone.
- **SELECT SWITCH** is for the party menu. The PC has this itself.
- **RENAME** is in the party menu. These games don't ask for a nickname after a
  catch here, so it skips the question for an Egg and for a Pokémon you're given.
- **TOGGLE RUN** needs nothing else: you have your shoes from the start.
- **DECAPITALIZATION** leaves the writing in the Abyssal Ruins alone.
- **Not there, because these games already have it:** TMs that last, HMs without a
  Badge, running with B, 999 to a stack, the count in shops, the EXP bar and the
  caught icon.

### More on each option

**Choose Pkmn.** The battle opens as normal; when the opponent is out, the
party list opens and the Pokémon you pick is sent out exactly as your first one
would have been. Your party order doesn't change, and it doesn't count as a
switch. Fainted Pokémon and eggs can't be picked, and if only one Pokémon can
battle you aren't asked. Link, Safari, Bug-Catching Contest and tutorial
battles are left alone.

**Decapitalization.** Names and menu words become Title Case (PALLET TOWN →
Pallet Town, QUICK ATTACK → Quick Attack, ITEM / RUN → Item / Run, HALL OF FAME
→ Hall of Fame). A sentence written in capitals gets sentence case ("WHAT IS
IT?" → "What is it?", "TEACH WHICH MOVE?" → "Teach which move?"). Abbreviations keep their capitals (TM, HM, PKMN, HP, PP,
PC, ID, OK, WFC, DS), and so does any word with a digit in it (TM01, B1F). No word
changes length, so nothing moves or re-wraps. Braille is left alone.

**L is A.** L stays L and presses A as well.

- **Red to Crystal:** on a controller L is the left bumper (LB, L1). It is SPEED - in
  these games; while this is on it's L, and SPEED - is on the left trigger. If you've
  bound something else to the bumper, that comes back when you turn this off. The
  touch screen gets an L while it's on, which can be moved like the other buttons. On
  the keyboard L is Q.
- **GBA games:** not listed. All five have it themselves: OPTIONS, BUTTON MODE, L=A.
- **HeartGold/SoulSilver:** the same as their own BUTTON MODE L=A, without having to
  set it. L no longer turns back a Bag pocket or a Pokédex page. In
  the Bag R comes round to the first pocket again, in the Pokédex Up from the top row
  turns back, and the touch screen does both.
- **Black and White:** where L turns a page (the online screens), it presses A too.
- **With WoobOS:** on WoobOS's own screens L only does what it does there, turning
  pages, pockets and Boxes. Everywhere else it is A.

**With WoobOS 2.0.0.** Both mods work side by side on all 15 games:

- RENAME, RELEARN MOVES and FIELD MOVES are rows in WoobOS's party menu, CHOOSE PKMN
  asks on WoobOS's list (B sends out the first one), and FORGET HMS and KEEP TMS hold
  there too. RELEARN isn't shown in HeartGold and SoulSilver for a Pokémon with
  nothing to relearn.
- This page opens from WoobOS's OPTIONS, under "Added by mods".
- FAST POKECENTER leaves the nurse alone while WoobOS's Poké Center setting is on, as
  it is from the start. Turn that off in WoobOS's settings to have FAST or NOW back.
- SELECT SWITCH stands down; WoobOS has its own ways to swap.
- SCROLLING sets the speed on WoobOS's lists as well. OFF leaves them WoobOS's own.
- DECAPITALIZATION doesn't reach everything that WoobOS's Battle UI and Dialogue Boxes
  write. Both are off until you turn them on.

**Field Moves.** With [Free Roam](https://github.com/Theeohn/Free-Roam)
1.4.0 or later installed, Free Roam adds these rows itself (always on, the
same rules), and this toggle stands back so no move is listed twice.

The move appears in the Pokémon's party menu only when it
would work right now, decided by the game's own check: SURF facing water,
WATERFALL / WHIRLPOOL facing one, DIVE on a dive spot, CUT facing a cuttable
tree, HEADBUTT facing a Headbutt tree, ROCK SMASH facing a breakable rock,
STRENGTH facing a boulder, FLASH in an unlit cave, FLY / TELEPORT outdoors, DIG
in a cave, SWEET SCENT where wild Pokémon live, SECRET POWER facing a base
spot, SOFTBOILED / MILK DRINK with HP to spare. So DIG isn't listed in a town
even with TM28 in the bag; it is as soon as you're in a cave.

Pressing A on a tree, rock, boulder, water or waterfall works too, by the same
rules, on the Gen 2 and Gen 3 games. (Red, Blue and Yellow only ever use field
moves from the party menu.)

- You need the HM's badge, unless `HM BADGES` is off.
- No TM/HM in the bag, no row. A move no TM/HM teaches (TELEPORT, SOFTBOILED,
  MILK DRINK) works only for a Pokémon that knows it.
- The menu still holds eight rows; extra moves don't appear.

**HM Badges.** ON is the normal game: Cut, Fly, Surf, Strength, Flash, Rock Smash,
Waterfall, Whirlpool and Dive each need their Badge outside battle. OFF: none of
them does, from the party menu or by pressing A on a tree, a rock, a boulder or
water. The Pokémon still has to know the move, or have it through `FIELD MOVES`
or Free Roam. Badges keep everything else they do: obedience, stat boosts, and
the guards who ask to see them. Free Roam 2.0.0 and later follows this toggle in the air too.

**Forget HMs.** Works on WoobOS's own "which move to forget" list too.

**Rename.** Opens the naming screen with an empty keyboard, like the Name
Rater. Confirming with nothing typed (or the same name) keeps the old name, and
the game tells you which happened. Not shown in battle or for eggs.

In the PC, RENAME is on the menu you get by picking a Pokémon, just above
CANCEL: WITHDRAW and DEPOSIT on Gen 1, the box lists on Gen 2, and the
storage boxes and party on Gen 3. Gen 3's MOVE ITEMS mode doesn't get it.

While RENAME is on, the game no longer asks for a nickname when a Pokémon
joins you: catching one, receiving a gift, the Bug-Catching Contest, or an egg
hatching. It keeps its species name, as if you'd answered NO, and you can name
it from the party menu or the PC whenever you like. Pokémon the game names itself (a
trade, Shuckie) are unchanged.

With WoobOS installed, use RENAME from the party menu: its own PC screens have
no room for other mods' rows. WoobOS's page after a catch still asks for a
nickname (after a first catch, and after every catch in Black and White), and the
one you type there is kept.

**Relearn Moves.** Lists every level-up move the Pokémon could know at its
level but doesn't right now, read from the game's current data (so learnset
mods are respected). Pick one and the game's normal "forget a move?" screen
takes over. On Gen 3 it opens the game's own Move Relearner.

**Rematch.** Talk to a beaten trainer and they ask *"Would you like a
rematch?"*. NO gives their usual line; YES starts the battle.

- **ON (NORMAL):** the same team as the first time.
- **ON (TRAINING):** the team is scaled to you. Their strongest Pokémon matches
  your level, and the rest keep the same gaps below it. Your level is
  whichever is higher: the usual level for your badge count, or your team's
  average.
- Gen 1/2: rematches don't give badges or TMs again. Gen 3: the trainer's own
  script runs the battle, and they're marked as beaten again afterwards.

**Running Shoes.**

- Gen 1/2: hold B while walking to move about 1.78× faster, with a quicker
  walk animation to match. Not on a bike, while surfing, or on slopes.
- Gen 3: the game's own Running Shoes, unlocked from the start, with the
  game's own speed and animation. You can run anywhere you can walk:
  indoors, in long grass, in hot springs, and on Pacifidlog's logs and
  Fortree's bridges. This holds whether or not you have the real shoes.
  Not on a bike, while surfing, or underwater.
- Gen 1/2 already let you run anywhere you can walk.
- **TOGGLE RUN** (off by default) turns B TO RUN into a switch: press B to
  start running, press it again to stop, on every game. It does nothing
  unless RUNNING SHOES is set to B TO RUN, and turning either off puts you
  back to walking. The Acro Bike's B is left alone.

**Repel Prompt.** After "Repel's effect wore off", the game offers the kind you used
last, or else the weakest one in your Bag. YES uses it right there. Nothing is asked
when you have none left. (Which kind was last is forgotten when you close the game.)

**Scrolling.** FAST waits 14 frames, then moves every 8. NORMAL is gentler: 19
frames, then every 11.

**Gamble Odds.** Covers the slot machines on every game and Gold/Silver/
Crystal's Card Flip. Emerald's roulette isn't changed.

**EXP Share.** Works on every game, through each game's own EXP
routine, so level-ups, new moves and evolutions happen as normal. "EVs" means
stat experience on Gen 1/2.

- **ON (GEN2):** everyone who fought gets their normal EXP. Then, for each
  of them, the next Pokémon down the party list that didn't fight also gets
  half that EXP and half those EVs. The search wraps to the top of the list
  and skips fainted Pokémon and eggs. Each Pokémon is paid this way at most
  once per KO.
- **ON (GEN6):** when a foe faints, every Pokémon in the party that isn't
  fainted or an egg gets EXP. The ones that fought get the full amount each,
  not split between them. The rest get 50%. All of them get the full EVs,
  including level 100 Pokémon. Catching a wild Pokémon pays out the same way.
  A held EXP. SHARE (Gen 2/3) has no effect in this mode. The Pokémon that
  fought show their "gained EXP" message; the rest are paid quietly, but
  their level-ups still show.
- From Gen 3 on, EVs are whole numbers, so ON (GEN2)'s half rounds down. A foe
  worth 1 EV gives the next Pokémon none.
- Mods that split Gen 1's SPECIAL into Special Attack and Special Defense
  work with both modes. QoL Comp pays through the game's own routine, which
  pays every stat the game has.

**Fast Pokecenter.** The healing animation and the nurse's bow still play in
both modes. After a blackout the nurse's advice is shown as normal.

**Forget HMs.** Works for level-ups in battle, TMs and HMs, move tutors, RARE
CANDY, evolution and RELEARN. An HM you replace isn't gone: HMs are never used
up, so you can teach it again. Do check that someone can still CUT or SURF
before you walk off, though: the game was built expecting that HM moves stay
put.

**Keep TMs.** Only teaching is free. Selling, tossing, storing a TM or giving
it to a Pokémon to hold still takes it out of your bag.

**Full Screen Menus.** Menus that sit over the field (START, yes/no boxes)
and the field itself are drawn as normal. If you also use
*Gen3-Full-Height-Menus*, turn this off.

## Things to know

- **With OmniUI** (Gen 1–3): QoL Comp's own pages keep their own look, RENAME
  is on OmniUI's PC menu, and DECAPITALIZATION covers its text. OmniUI's bag
  pockets are used in place of GEN 2 BAG, FULL SCREEN MENUS stands aside while
  its overlay is on, and L only turns the page on its bag, PC, Pokédex and shop.
- **With WoobOS**, EDIT START MENU can move SAVE but not hide it.
- **Turning BIGGER BAG off** takes nothing away. A stack that is already larger
  than 99 stays; you just can't add to it past the game's own limit.
- **Ruby/Sapphire/Emerald bigger bag:** stacks go to 999, but each pocket keeps its usual
  number of slots. Adding slots would break Gen 3 saves.
- **Gen 1/2 running** is 1.78×, not a round number: the game moves in whole
  frames per step, and a 9-frame step is the closest it gets to 1.7×.
- **Translation mods:** DECAPITALIZATION's word lists are English, so in a
  translated game it only fixes names that are still in capitals.
- Each feature switches itself off and logs a warning if the part of the game
  it relies on is missing, rather than crashing.
- **Other mods that do the same thing:** turn off QoL Comp's version, or the
  effect is applied twice. That means CENTER CAMERA with a centred-camera mod,
  FULL SCREEN MENUS with Gen3-Full-Height-Menus, and SCROLLING with
  HoldToScroll.
- If anything looks wrong, turn that option off. The normal game returns
  straight away.
- Other UI mods can override a QoL toggle without causing problems. For
  example, SHOP BAG COUNT can be on while another mod changes how the shop
  works entirely.

## Credits

**Contributors**

- **Theeohn**: author.
- **Claude** (Anthropic): co-developer.

**With thanks to the modders whose work this builds on**

- **piftee**: [gen1recomp-modern-ui-suite](https://github.com/piftee/gen1recomp-modern-ui-suite), **Nexhas28**: [qol_toggles](https://github.com/Nexhas28/qol_toggles), and **Waifu4Life**: [Project-Highlander-Gen3](https://github.com/Waifu4Life/Project-Highlander-Gen3). Used as references for where quality-of-life features hook into the game.
- **WizzStar**: [PKMN-G123R-HoldToScroll-Mod](https://github.com/WizzStar/PKMN-G123R-HoldToScroll-Mod) (MIT). SCROLLING is adapted from it.
- **Panduino**: [Gen3-Full-Height-Menus](https://github.com/Panduino/Gen3-Full-Height-Menus/). FULL SCREEN MENUS is adapted from it.
- **ZyranCZ**: [Trainers-Let-You-Choose-Lead-Pokemon](https://github.com/ZyranCZ/Trainers-Let-You-Choose-Lead-Pokemon). CHOOSE PKMN follows its approach of placing the choice inside the battle's own opening.
- **Nezara**: [gen1recomp-centered-camera](https://github.com/Nezara/gen1recomp-centered-camera). CENTER CAMERA is built on its explanation of the 8-pixel offset.
- Built for the Pokémon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC
  (https://github.com/bryanthaboi/gen1recomp).

## License

MIT for Theeohn's own code (see `LICENSE`). A few parts are other people's and
keep their own terms, listed at the end of `LICENSE`; the main one is
`lib/bag999.lua`, which is GPL-3.0 code from the recomp.
