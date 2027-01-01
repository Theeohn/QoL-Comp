-- QoL Comp: one quality-of-life compilation for all eleven games of the
-- Gen1Recomp Deluxe project -- Red, Blue, Yellow, Gold, Silver, Crystal,
-- Ruby, Sapphire, Emerald, FireRed and LeafGreen.
--
-- Every option lives in this mod's own options list, reached from the Mod
-- Manager (QoL Comp -> OPTIONS) or straight from the game's own OPTIONS
-- screen (QOL COMP); nothing is added to the START menu.  EDIT START MENU is
-- pinned to the top of that list, the toggles follow in alphabetical order
-- (but HM BADGES sits under FIELD MOVES, which it goes with, and TOGGLE RUN
-- under RUNNING SHOES, which it needs).  Most toggles
-- ship ON (since 1.7.4; before that every one shipped OFF): a fresh install
-- plays with the mod's changes from the first boot, and EXP SHARE, GAMBLE ODDS,
-- L is A and TOGGLE RUN are the four left at the normal game.  A value the player has
-- set is stored by the engine and always wins over the default here.  The
-- always-on changes (SELECT party switch, bigger bag, the Gen 1/2 shop bag
-- count, Ruby and Sapphire's IN BAG box; on Red/Blue/Yellow the EXP bar,
-- caught icon and the Gen 2 bag) have no toggle.
--
-- Layout:
--   lib/core.lua       options cache, reload-safe patching, tiny store
--   lib/decap.lua      the DECAPITALIZATION text engine (pure)
--   lib/scroll.lua     SCROLLING (hold the d-pad in menus)
--   lib/ui.lua         the list screen the mod's own menus use
--   lib/startmenu.lua  EDIT START MENU
--   lib/optionsrow.lua a QOL COMP row in each game's own OPTIONS screen,
--                      opening this mod's own toggles page
--   lib/nickskip.lua   RENAME's other half: no nickname question on arrival
--   lib/pcrename.lua   RENAME in the PC's per-Pokemon menu
--   lib/lbutton.lua    L is A (Gen 1/2)
--   lib/expshare.lua   EXP SHARE: OFF / ON (GEN2) / ON (GEN6)
--   lib/common.lua     toggles whose seam is one hook on every generation
--   lib/gen1.lua       Red / Blue / Yellow seams
--   lib/gen2.lua       Gold / Silver / Crystal seams
--   lib/gen3.lua       Ruby / Sapphire / Emerald / FireRed / LeafGreen seams
--   lib/bag999.lua     the engine's Bag module with a 999 stack (Gen 1/2)
--
-- Each generation file requires only that generation's engine modules, and
-- only on that generation's boot: the loader refuses a cross-generation
-- require, and a lazy, branch-local require is what keeps one entry file
-- loading everywhere.

local mod = ...

local V = { mod = mod }

-- ------- module loader (mod:read + load: a mod folder is not on package.path)

local modules = {}
function V.require(name)
  local hit = modules[name]
  if hit ~= nil then return hit end
  local source = mod:read("lib/" .. name .. ".lua")
  if not source then
    error("qol_comp: lib/" .. name .. ".lua is missing -- reinstall the mod", 0)
  end
  local chunk, err = load(source, "=qol_comp/lib/" .. name)
  if not chunk then
    error("qol_comp: lib/" .. name .. " did not compile: " .. tostring(err), 0)
  end
  local value = chunk(V)
  modules[name] = value
  return value
end


-- ------- which generation is this boot?

local function generation()
  -- the loader stamps the boot's generation on the mod object; GameVersion
  -- is the older answer for engines that predate the field
  local n = tonumber(mod.generation)
  if n == 1 or n == 2 or n == 3 then return n end
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  if ok and GameVersion and type(GameVersion.generation) == "function" then
    local g = GameVersion.generation()
    if g == 2 or g == 3 then return g end
  elseif not ok and mod.log and mod.log.warn then
    mod.log:warn("generation: %s", tostring(GameVersion))
  end
  return 1
end

V.generation = generation()
V.game = nil

-- ------- options: EDIT START MENU on top, then A-Z (HM BADGES under FIELD
-- MOVES, TOGGLE RUN under RUNNING SHOES)
--
-- Gen 3's manager cuts a row's value at eight characters.  Its value column
-- has room for about twelve, so the labels that are longer -- LOW HP BEEP's
-- two and EXP SHARE's two -- are drawn whole by lib/gen3.lua (see
-- LONG_VALUES there); every other choice label is eight or fewer.

local OPEN_HINT = (V.generation == 3) and "OPEN" or "A TO OPEN"

V.SCHEMA = {
  { key = "edit_start_menu", label = "EDIT START MENU", type = "choice",
    default = "open", choices = { { OPEN_HINT, "open" } } },
  -- Gen 1 / Gen 2 only (spliced out below on a Gen 3 boot: the GBA field
  -- is already centred)
  { key = "center_camera", label = "CENTER CAMERA", type = "toggle", default = true },
  { key = "choose_pkmn", label = "CHOOSE PKMN", type = "choice", default = "trainer",
    choices = { { "OFF", "off" }, { "TRAINER", "trainer" }, { "T+WILD", "both" } } },
  { key = "decap", label = "DECAPITALIZATION", type = "toggle", default = true },
  { key = "exp_share", label = "EXP SHARE", type = "choice", default = "off",
    choices = { { "OFF", "off" }, { "ON (GEN2)", "gen2" }, { "ON (GEN6)", "gen6" } } },
  { key = "fast_pokecenter", label = "FAST POKECENTER", type = "choice", default = "fast",
    choices = { { "OFF", "off" }, { "FAST", "fast" }, { "NOW", "now" } } },
  { key = "field_moves", label = "FIELD MOVES", type = "toggle", default = true },
  -- ON is the normal game: a field move needs its Badge
  { key = "hm_badges", label = "HM BADGES", type = "toggle", default = true },
  { key = "forget_hms", label = "FORGET HMS", type = "toggle", default = true },
  -- Gen 3 only (spliced out below on a Game Boy boot): full-screen menus
  -- scaled up to the window's height
  { key = "full_screen_menus", label = "FULL SCREEN MENUS", type = "toggle", default = true },
  { key = "gamble_odds", label = "GAMBLE ODDS", type = "choice", default = "normal",
    choices = { { "NORMAL", "normal" }, { "LUCKY", "lucky" } } },
  { key = "hidden_shine", label = "HIDDEN ITEM SHINE", type = "toggle", default = true },
  { key = "keep_tms", label = "KEEP TMS", type = "toggle", default = true },
  -- Gen 1 / Gen 2 only: the GBA games have their own
  { key = "l_is_a", label = "L is A", type = "toggle", default = false },
  -- ON (BEEPS) is the normal game
  { key = "low_hp_beep", label = "LOW HP BEEP", type = "choice", default = "mute",
    choices = { { "ON (BEEPS)", "on" }, { "OFF (MUTED)", "mute" } } },
  -- FireRed / LeafGreen only: "Previously on your quest..." after Continue.
  -- OFF, as it ships, skips it; ON is the normal game
  { key = "quest_recap", label = "QUEST RECAP", type = "toggle", default = false },
  { key = "relearn_moves", label = "RELEARN MOVES", type = "toggle", default = true },
  { key = "rematch", label = "REMATCH", type = "choice", default = "normal",
    choices = { { "OFF", "off" }, { "NORMAL", "normal" }, { "TRAINING", "training" } } },
  { key = "rename", label = "RENAME", type = "toggle", default = true },
  { key = "running_shoes", label = "RUNNING SHOES", type = "choice", default = "b",
    choices = { { "OFF", "off" }, { "B TO RUN", "b" } } },
  -- B TO RUN's other half: press B once to start running, again to stop
  { key = "toggle_run", label = "TOGGLE RUN", type = "toggle", default = false },
  { key = "scrolling", label = "SCROLLING", type = "choice", default = "normal",
    choices = { { "OFF", "off" }, { "NORMAL", "normal" }, { "FAST", "fast" } } },
}

-- is this boot FireRed or LeafGreen?
local function frlg()
  if V.generation ~= 3 then return false end
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  local id = ok and GameVersion and type(GameVersion.get) == "function" and GameVersion.get()
  return id == "firered" or id == "leafgreen"
end

-- rows that only some of the games have
local ONLY = { center_camera = "gb", l_is_a = "gb", full_screen_menus = "gba", quest_recap = "frlg" }
local HERE = { gb = V.generation ~= 3, gba = V.generation == 3, frlg = frlg() }
for i = #V.SCHEMA, 1, -1 do
  local only = ONLY[V.SCHEMA[i].key]
  if only and not HERE[only] then
    table.remove(V.SCHEMA, i)
  end
end
mod.options:define(V.SCHEMA)

function V.data() return V.game and V.game.data end

V.core = V.require("core")
V.core.refresh()
V.decap = V.require("decap")
-- decap is pure Lua with no engine access, so it is handed its logger
V.decap.onError = function(err) V.core.warnOnce("decap.convert", err) end
V.ui = V.require("ui")
V.common = V.require("common")
V.startmenu = V.require("startmenu")
V.scroll = V.require("scroll")
V.optionsrow = V.require("optionsrow")
V.nickskip = V.require("nickskip")
V.pcrename = V.require("pcrename")
V.expshare = V.require("expshare")
V.lbutton = V.require("lbutton")

local C = V.core

mod.events:on("game.ready", function(ev)
  if ev and ev.game then V.game = ev.game end
  C.refresh()
end)

-- ------- EDIT START MENU: the row's A press arrives as an options change.
-- RESET DEFAULTS and a profile load rewrite every row in one go, so the
-- editor only opens when edit_start_menu is the ONLY key that changed this
-- frame.  (The layout itself is reset from inside the editor.)

local pendingEditor, changedThisFrame = false, 0

mod.events:on("mod.options_changed", function(ev)
  if not ev or ev.mod ~= mod.id then return end
  C.refresh()
  changedThisFrame = changedThisFrame + 1
  if ev.key == "edit_start_menu" then pendingEditor = true end
end)

local frame = 0
V.frame = 0

-- the mod's ONLY input.step wrapper: SCROLLING's repeat and the Gen 3
-- title-screen input fallback run from here (C.onFrame), not as wrappers
-- of their own
mod.hooks:wrap("input.step", function(next, game, dt)
  if game then V.game = V.game or game end
  frame = frame + 1
  V.frame = frame
  C.newFrame(frame, game, dt)
  if changedThisFrame > 0 then
    local open = pendingEditor and changedThisFrame == 1
    pendingEditor, changedThisFrame = false, 0
    if open then C.try("startmenu.editor", V.startmenu.openEditor, game or V.game) end
  end
  return next(game, dt)
end, 10)

-- ------- install: shared hooks, then this generation's arm

C.try("scroll.install", V.scroll.install, mod)
C.try("startmenu.install", V.startmenu.install, mod)
C.try("optionsrow.install", V.optionsrow.install, mod)
C.try("nickskip.install", V.nickskip.install, mod)
C.try("expshare.install", V.expshare.install, mod)
C.try("lbutton.install", V.lbutton.install, mod)

local armName = (V.generation == 3 and "gen3") or (V.generation == 2 and "gen2") or "gen1"
local okArm, arm = pcall(V.require, armName)
if okArm and arm then
  V.arm = arm
  local ok, err = pcall(arm.install, mod)
  if not ok then C.warnOnce(armName .. ".install", err) end
  C.try("pcrename.install", V.pcrename.install, arm.A or arm)
else
  C.warnOnce(armName .. ".load", arm)
end

-- ------- exports, for other mods and the headless suite

mod.exports.version = "1.7.9"
mod.exports.generation = V.generation
mod.exports.option = function(key) return C.opt(key) end
-- HM BADGES: does this field move ("SURF", "FLY", ...) need its Badge right
-- now?  false while the toggle is OFF.  Free Roam 1.9.9 and up asks this.
mod.exports.hmBadges = function(move) return not V.common.badgeless(move) end
mod.exports._internal = {
  core = C, decap = V.decap, common = V.common, startmenu = V.startmenu,
  ui = V.ui, scroll = V.scroll, arm = V.arm, optionsrow = V.optionsrow,
  nickskip = V.nickskip, pcrename = V.pcrename, expshare = V.expshare, lbutton = V.lbutton, V = V,
}
