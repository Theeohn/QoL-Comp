-- QoL Comp: one quality-of-life compilation for fifteen games of the
-- Gen1Recomp Deluxe project -- Red, Blue, Yellow, Gold, Silver, Crystal,
-- Ruby, Sapphire, Emerald, FireRed, LeafGreen, HeartGold, SoulSilver,
-- Black and White.
--
-- Every option lives in this mod's own options list, reached from the Mod
-- Manager (QoL Comp -> OPTIONS) or straight from the game's own OPTIONS
-- screen (QOL COMP); nothing is added to the START menu.  EDIT START MENU is
-- pinned to the top of that list, the toggles follow in alphabetical order
-- (but HM BADGES sits under FIELD MOVES, which it goes with, and TOGGLE RUN
-- under RUNNING SHOES, which it needs).  Most toggles
-- ship ON (since 1.7.4; before that every one shipped OFF): a fresh install
-- plays with the mod's changes from the first boot, and EXP SHARE, GAMBLE ODDS,
-- QUEST RECAP and TOGGLE RUN are the ones left off.  A value the player
-- has set is stored by the engine and always wins over the default here.
-- Everything the mod changes has a toggle (since 2.0.0), and a game lists only
-- the toggles that do something in it (ONLY, below).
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
--   lib/lbutton.lua    L is A
--   lib/repel.lua      REPEL PROMPT
--   lib/compat.lua     what changes with WoobOS or OmniUI installed
--   lib/expshare.lua   EXP SHARE: OFF / ON (GEN2) / ON (GEN6)
--   lib/common.lua     toggles whose seam is one hook on every generation
--   lib/gen1.lua       Red / Blue / Yellow seams
--   lib/gen2.lua       Gold / Silver / Crystal seams
--   lib/gen3.lua       Ruby / Sapphire / Emerald / FireRed / LeafGreen seams
--   lib/gen4.lua       HeartGold / SoulSilver, all of it
--   lib/gen5.lua       Black / White, all of it
--   lib/bag999.lua     the engine's Bag module with a 999 stack (Gen 1/2)
--
-- Each generation file requires only that generation's engine modules, and
-- only on that generation's boot: the loader refuses a cross-generation
-- require, and a lazy, branch-local require is what keeps one entry file
-- loading everywhere.

local mod = ...

-- The hooks and events as the game hands them out, the same on every game.
-- (HeartGold and SoulSilver need mod API 3, and that API would hand copies of
-- the game's own tables to this mod's wrappers in the older games.)
do
  local ok, Runtime = pcall(require, "src.mods.Runtime")
  if ok and type(Runtime) == "table" and Runtime.hooks and Runtime.events then
    local id = mod.id or "qol_comp"
    local inner = mod
    mod = setmetatable({
      hooks = { wrap = function(_, name, fn, priority) return Runtime.hooks:wrap(name, fn, priority, id) end },
      events = {
        on = function(_, name, fn, priority) return Runtime.events:on(name, fn, priority, id) end,
        once = function(_, name, fn, priority) return Runtime.events:once(name, fn, priority, id) end,
      },
    }, { __index = inner, __newindex = inner })
  end
end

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
  if n and n >= 1 and n <= 5 and n % 1 == 0 then return n end
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  if ok and GameVersion and type(GameVersion.generation) == "function" then
    local g = GameVersion.generation()
    if g == 2 or g == 3 or g == 4 or g == 5 then return g end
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
  { key = "bigger_bag", label = "BIGGER BAG", type = "toggle", default = true },
  -- (Red / Blue / Yellow: every later game has it)
  { key = "caught_icon", label = "CAUGHT ICON", type = "toggle", default = true },
  -- Gen 1 / Gen 2 only (spliced out below on a Gen 3 boot: the GBA field
  -- is already centred)
  { key = "center_camera", label = "CENTER CAMERA", type = "toggle", default = true },
  { key = "choose_pkmn", label = "CHOOSE PKMN", type = "choice", default = "trainer",
    choices = { { "OFF", "off" }, { "TRAINER", "trainer" }, { "T+WILD", "both" } } },
  -- Black / White only, like SEASON below
  { key = "city_stays", label = "CITY STAYS", type = "toggle", default = true },
  { key = "decap", label = "DECAPITALIZATION", type = "toggle", default = true },
  -- Red / Blue / Yellow only, as well
  { key = "exp_bar", label = "EXP BAR", type = "toggle", default = true },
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
  -- Red / Blue / Yellow, with Gold, Silver or Crystal imported
  { key = "gen2_bag", label = "GEN 2 BAG", type = "toggle", default = true },
  { key = "hidden_shine", label = "HIDDEN ITEM SHINE", type = "toggle", default = true },
  { key = "keep_tms", label = "KEEP TMS", type = "toggle", default = true },
  { key = "l_is_a", label = "L is A", type = "toggle", default = true },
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
  { key = "repel_prompt", label = "REPEL PROMPT", type = "toggle", default = true },
  { key = "running_shoes", label = "RUNNING SHOES", type = "choice", default = "b",
    choices = { { "OFF", "off" }, { "B TO RUN", "b" } } },
  -- B TO RUN's other half: press B once to start running, again to stop
  { key = "toggle_run", label = "TOGGLE RUN", type = "toggle", default = false },
  -- HeartGold / SoulSilver only, like VOLTORB FLIP below
  { key = "safari_days", label = "SAFARI DAYS", type = "toggle", default = true },
  { key = "scrolling", label = "SCROLLING", type = "choice", default = "normal",
    choices = { { "OFF", "off" }, { "NORMAL", "normal" }, { "FAST", "fast" } } },
  { key = "season", label = "SEASON", type = "choice", default = "real",
    choices = { { "REAL", "real" }, { "SPRING", "spring" }, { "SUMMER", "summer" }, { "AUTUMN", "autumn" },
      { "WINTER", "winter" } } },
  { key = "select_switch", label = "SELECT SWITCH", type = "toggle", default = true },
  -- Emerald, FireRed, LeafGreen, HeartGold and SoulSilver have their own
  { key = "shop_count", label = "SHOP BAG COUNT", type = "toggle", default = true },
  { key = "voltorb_flip", label = "VOLTORB FLIP", type = "toggle", default = true },
}

-- rows that only some of the games have: a toggle is only listed where it does
-- something
local function edition()
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  return ok and GameVersion and type(GameVersion.get) == "function" and GameVersion.get() or nil
end
local GEN, ID = V.generation, edition()
local HERE = {
  gb = GEN <= 2,
  rby = GEN == 1,
  gba = GEN == 3,
  -- Ruby to LeafGreen have L=A themselves (OPTIONS, BUTTON MODE)
  notgba = GEN ~= 3,
  frlg = ID == "firered" or ID == "leafgreen",
  ds = GEN == 4,
  unova = GEN == 5,
  -- HMs need no Badge in Black and White, and a TM is never used up
  badges = GEN <= 4,
  run = GEN ~= 4,
  older = GEN <= 3,
  -- no count of its own in the shops
  shops = GEN <= 2 or ID == "ruby" or ID == "sapphire",
  -- FireRed and LeafGreen stack to 999 themselves
  bag = GEN <= 2 or ID == "ruby" or ID == "sapphire" or ID == "emerald",
}
local ONLY = { edit_start_menu = "older", l_is_a = "notgba", bigger_bag = "bag", caught_icon = "rby", center_camera = "gb",
  exp_bar = "rby", full_screen_menus = "gba", gamble_odds = "older", gen2_bag = "rby", city_stays = "unova",
  hm_badges = "badges", keep_tms = "badges", quest_recap = "frlg", running_shoes = "older", toggle_run = "run",
  safari_days = "ds", season = "unova", shop_count = "shops", voltorb_flip = "ds" }
for i = #V.SCHEMA, 1, -1 do
  local only = ONLY[V.SCHEMA[i].key]
  if only and not HERE[only] then table.remove(V.SCHEMA, i) end
end
if HERE.unova then
  -- with no RUNNING SHOES row to stand under, TOGGLE RUN goes by its letter
  for i, row in ipairs(V.SCHEMA) do
    if row.key == "toggle_run" then table.insert(V.SCHEMA, table.remove(V.SCHEMA, i)) break end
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
V.repel = V.require("repel")
V.compat = V.require("compat")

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

local OLDER = V.generation <= 3

C.try("scroll.install", V.scroll.install, mod)
C.try("optionsrow.install", V.optionsrow.install, mod)
C.try("expshare.install", V.expshare.install, mod)
if OLDER then
  C.try("startmenu.install", V.startmenu.install, mod)
  C.try("nickskip.install", V.nickskip.install, mod)
end
C.try("lbutton.install", V.lbutton.install, mod)
C.try("repel.install", V.repel.install)
C.try("compat.install", V.compat.install, mod)

local armName = "gen" .. V.generation
local okArm, arm = pcall(V.require, armName)
if okArm and arm then
  V.arm = arm
  local ok, err = pcall(arm.install, mod)
  if not ok then C.warnOnce(armName .. ".install", err) end
  if OLDER then C.try("pcrename.install", V.pcrename.install, arm.A or arm) end
else
  C.warnOnce(armName .. ".load", arm)
end
-- (what hangs on a toggle is put on now, not at the first change of one)
C.refresh()

-- ------- exports, for other mods and the headless suite

mod.exports.version = "2.0.1"
mod.exports.generation = V.generation
mod.exports.option = function(key) return C.opt(key) end
-- HM BADGES: does this field move ("SURF", "FLY", ...) need its Badge right
-- now?  false while the toggle is OFF.  Free Roam 1.9.9 and up asks this.
mod.exports.hmBadges = function(move) return not V.common.badgeless(move) end
mod.exports._internal = {
  core = C, decap = V.decap, common = V.common, startmenu = V.startmenu,
  ui = V.ui, scroll = V.scroll, arm = V.arm, optionsrow = V.optionsrow,
  nickskip = V.nickskip, pcrename = V.pcrename, expshare = V.expshare, lbutton = V.lbutton, repel = V.repel, V = V,
}
