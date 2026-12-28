# Changelog

Format: [keep a changelog](https://keepachangelog.com/en/1.1.0/).
Version headings match `manifest.json`'s `version`.

## [0.3.1] - 2026-12-27

### Fixed
- **No fog at all in Papermon's 3D on phones** and other devices that draw with
  OpenGL ES, in Crystal, FireRed and LeafGreen. It showed most in Crystal: since
  Papermon 1.13.0 all of it is in 3D, where most of it was flat before.
- **Crystal with Papermon 1.13:** the fog follows its new 3D everywhere in Johto and
  Kanto. The clear circle sat too far south outdoors, and was the wrong size and
  in the wrong place in larger rooms.
- FireRed and LeafGreen in 3D: the fog was a little off on the harbours' quays.

### Changed
- In Crystal the fog measures Papermon's view as it is drawn instead of working it
  out, so a change to its camera or its rooms should not put the fog out of place.
- Checked with Papermon 1.13.2; 1.12.10 still works.

## [0.3.0] - 2026-12-26

### Changed
- **Denser fog on every level.** THIN is what DENSE was, and the others come
  closer with it: THIN 6 tiles (it was 11), FOGGY 5 (9), DENSE 4 (6). What you
  have cleared already stays clear.
- **NIGHT FOG** takes 2 tiles off instead of 3: 4, 3 and 2 tiles at night.
- Checked with Papermon 1.12.10.

## [0.2.0] - 2026-12-23

### Added
- **The fog in [Papermon](https://github.com/Nexhas28/papermon)'s 3D**, in its 3D,
  Original and HGSS views: FireRed, LeafGreen, and what it shows of Crystal. A
  tree or a house is in the fog by the tile it stands on, people in it are
  hidden, and buildings are silhouettes, as in the flat view. Papermon itself is
  not changed.
- **MAP SIZE:** the mini-map in SMALL, MEDIUM or LARGE. It starts on MEDIUM, 35%
  smaller than it was before; LARGE is 15% smaller than it was, and SMALL is 15%
  smaller than MEDIUM.
- **NIGHT FOG** follows the hour Papermon is lit for, when another mod sets it.

### Fixed
- **Tiles were not remembered in 3D** on Gen 2 and 3, in any 3D view: nothing you
  walked past was cleared, and the mini-map did not fill in.
- **Silhouettes with pieces missing** in FireRed and LeafGreen: most of Celadon,
  the gates on the routes, the upper floors of Pokemon Tower and Trainer Tower,
  the Pokemon League's roof, the Sevii Islands' harbours, and the top of the
  roof of Marts and Gyms.
- Gen 2: people went missing in a 3D view, by the fog of the last flat map.
- Gen 3: when a 3D view passes a frame back to the game's own flat drawing,
  that frame now has its fog.
- Gen 3 with TILT: people on the next map had their reflections and shadows
  drawn in the fog.

## [0.1.1] - 2026-12-22

### Added
- **Achievements**, through
  [Recomp Achievements](https://github.com/ElvieBlooms/recomp_achievements) if
  you have it: 15 to 20 of them, depending on the game, in a HAZY MEMORY tab.
  What your save already remembers counts, so progress from 0.1.0 is not lost.
  Without that mod nothing changes.

## [0.1.0] - 2026-12-22

First version, for Red, Blue, Yellow, Gold, Silver, Crystal, Ruby, Sapphire,
Emerald, FireRed and LeafGreen.

### Added
- **Fog of war on the overworld**, indoors and in caves, counted in map tiles:
  the same whatever the zoom, and a circle on the ground with TILT on.
- **Memory:** every tile that has been inside your circle stays clear for good,
  in your save file.
- **FOG:** THIN (you see 11 tiles), FOGGY (9), DENSE (6). Past that the fog is
  solid.
- **Landmarks:** buildings are soft silhouettes in the fog. People, overworld
  Pokémon and items are hidden.
- **NIGHT FOG** (OFF to start): 3 tiles less at night, on the game's clock or
  another mod's.
- **Flying with Free Roam:** 2 tiles farther in the air on every FOG setting,
  except with NIGHT FOG on.
- **SHOW MINI-MAP:** a round map under the same fog. OFF, START MENU,
  OVERWORLD or BOTH, in the corner you choose.
- **MAP THEME:** the mini-map's rim as a POKE BALL (red and white), GREAT BALL
  (blue and white), ULTRA BALL (yellow and black) or MASTER BALL (purple and
  white).
- Exports for other mods: time sources, the radius, cleared tiles.
