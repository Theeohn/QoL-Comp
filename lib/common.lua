-- QoL Comp / common: the toggles whose engine seam is the same hook on every
-- generation.  What differs per game (move ids, learnsets, which row is
-- CANCEL, how a naming screen opens) comes from the active arm, `A`, which
-- the generation file fills in before install() runs.
--
--   LOW HP BEEP      battle.low_health_alarm (all three generations)
--   RUNNING SHOES    movement.speed (Gen 1 / Gen 2; Gen 3 is in lib/gen3.lua)
--   TOGGLE RUN       B press latches RUNNING SHOES' run on / off (all gens)
--   FIELD MOVES      ui.party.submenu + fieldmove.eligibility
--   HM BADGES        policy only (K.badgeless); each arm owns its Badge check
--   RENAME           ui.party.submenu
--   RELEARN MOVES    ui.party.submenu
--   CHOOSE PKMN      policy only; each arm owns its intro seam
--   REMATCH          trainer.party (the TRAINING level scaling)
--   FORGET HMS       K.forgetAs: the engine's own "forget a move?" flow with
--                    its HM check answered for one call (Gen 1 / Gen 2; Gen 3
--                    has one function to ask, see lib/gen3.lua)
--   FAST POKECENTER  K.bowFrame / K.bow: which drawing is the nurse's bow

local V = ...
local C = V.core

local K = {}

-- The party submenu box holds eight rows on every cart.
K.MAX_SUBMENU_ROWS = 8

-- 16-frame walk / 1.7 = 9.4; the engine counts whole frames, and 9 is the
-- closest whole number (10 would be 1.6x).  See README "Running Shoes".
K.RUN_DIVISOR = 1.7

-- ------------------------------------------------------------ LOW HP BEEP
--
-- Two settings: ON (BEEPS) is the normal game, OFF (MUTED) never lets the
-- low-HP siren start.  (0.1.2's REDUCED is gone.)

-- anything but "mute" is the normal game (older options files said "off"
-- or "reduced")
function K.lowHpMode()
  return C.opt("low_hp_beep") == "mute" and "mute" or "on"
end

local function lowHp(next, ctx)
  if K.lowHpMode() == "mute" and type(ctx) == "table" then ctx.on = false end
  return next(ctx)
end

-- ------------------------------------------------------------ TOGGLE RUN
--
-- With RUNNING SHOES on B TO RUN and TOGGLE RUN on, a press of B on the
-- field starts the run and the next press stops it, instead of running only
-- while B is held.  The latch is plain state here; the Game Boy seam
-- (runFrames below) and the GBA seam (Player.tryMove, lib/gen3.lua) read it.
--
-- A press only counts when the player was free on the field at the START of
-- the step that polled it (A.fieldFree, per generation): B closes menus and
-- text boxes, and the press that closes one has already changed the screen
-- by the time the next step looks.  Turning TOGGLE RUN (or B TO RUN) off
-- puts the latch back to walking.

K.runLatched = false
local freeBefore = false

K.lowHp = lowHp

function K.rematchOn()
  local mode = C.opt("rematch")
  return mode == "normal" or mode == "training"
end

function K.toggleRunOn()
  -- (Black and White have their shoes from the start, and no toggle for them)
  return (V.generation == 5 or C.opt("running_shoes") == "b") and C.on("toggle_run")
end

function K.resetRun()
  K.runLatched = false
  freeBefore = false
end

-- runs from main.lua's one input.step wrapper (C.onFrame)
function K.runTick(game)
  if not K.toggleRunOn() then
    if K.runLatched or freeBefore then K.resetRun() end
    return
  end
  game = game or V.game
  local input = type(game) == "table" and game.input
  if type(input) ~= "table" then return end
  if freeBefore and type(input.wasPressed) == "function" then
    local ok, pressed = C.check("toggle_run.input", input.wasPressed, input, "b")
    if ok and pressed then K.runLatched = not K.runLatched end
  end
  local A = K.arm
  freeBefore = false
  if A and type(A.fieldFree) == "function" then
    local ok, free = C.check("toggle_run.free", A.fieldFree, game)
    freeBefore = ok and free == true
  end
end

-- ------------------------------------------------------------ RUNNING SHOES

local function runFrames(next, frames, ctx)
  local out = next(frames, ctx)
  local player = ctx and ctx.player
  local running = false
  if C.opt("running_shoes") == "b" and type(ctx) == "table" and not ctx.onBike
      and not ctx.surfing and not ctx.slope and not ctx.downhill then
    local input = ctx.input
    local ok, held = false, false
    if C.on("toggle_run") then
      -- TOGGLE RUN: the latch decides, not whether B is down right now
      ok, held = true, K.runLatched
    elseif type(input) == "table" and input.isDown then
      ok, held = C.check("running_shoes.input", input.isDown, input, "b")
    end
    if ok and held then
      local n = tonumber(out) or 16
      out = math.max(1, math.floor(n / K.RUN_DIVISOR))
      running = true
    end
  end
  if type(player) == "table" then player.qolCompRun = running or nil end
  return out
end

-- ------------------------------------------------------------ PARTY SUBMENU

local function isEgg(A, mon)
  return type(mon) ~= "table" or mon.isEgg or mon.egg or (A.isEgg and A.isEgg(mon))
end

-- HM BADGES: ON is the normal game.  OFF: no field move asks for its Badge,
-- whether the Pokemon knows the move or FIELD MOVES (here or in Free Roam)
-- lends it.  Only field moves: a Badge still does everything else it does --
-- obedience, the boosts in battle, guards and gates, the trainer card -- so
-- the arms answer the field moves' own checks and never the Badges themselves.
-- (an option that can't be read is the normal game, never a free pass)
function K.badgeless()
  return not C.on("hm_badges") and C.opts.hm_badges ~= nil
end

-- FIELD MOVES' one rule, the same on every game: a Pokemon may use a field
-- move it does not know only when the player HOLDS the TM or HM that
-- teaches it, and the Pokemon could learn that move (by level or by that
-- machine).  A move no TM/HM teaches (TELEPORT, SOFTBOILED, MILK DRINK...)
-- is only ever usable by a Pokemon that knows it -- vanilla.
--
-- (v0.1.2 let a move the species learns by level-up through with no bag
-- check at all, so DEOXYS offered TELEPORT and every Bulbasaur line CUT
-- before any TM or HM was found.)
function K.canUseUnknown(A, game, mon, id)
  if not A.holdsMachineFor(game, id) then return false end
  -- the badge an HM needs, where the game checks it with the party
  -- (Gen 1); the other games gate the badge in the move's own check
  if A.badgeOk and not A.badgeOk(game, id) then return false end
  return A.canLearnMachine(game, mon, id) or A.canLearnLevel(game, mon, id)
end

-- ...and its row only appears where the move would actually work right
-- now: SURF facing water, FLASH in a dark cave, CUT / HEADBUTT / ROCK SMASH
-- facing the tree or rock, STRENGTH facing a boulder, FLY / TELEPORT
-- outdoors, DIG in a cave, and so on.  Each game's own "can I use that
-- here?" check decides (A.fieldMoveUsableHere in the arms), so a row never
-- shows for a move the game would refuse.
function K.usableHere(A, game, mon, id)
  if not A.fieldMoveUsableHere then return true end
  local ok, usable = pcall(A.fieldMoveUsableHere, game, mon, id)
  if not ok then
    C.warnOnce("field_moves.context." .. tostring(id), usable)
    return false
  end
  return usable == true
end

function K.learnableFieldMoves(A, game, mon)
  local out = {}
  if isEgg(A, mon) then return out end
  for _, id in ipairs(A.fieldMoveList(game)) do
    if not A.knows(mon, id) and K.canUseUnknown(A, game, mon, id)
        and K.usableHere(A, game, mon, id) then
      out[#out + 1] = id
    end
  end
  return out
end

-- a party member that may run `moveId` outside battle: one that knows it,
-- else (FIELD MOVES on) one that could learn it under the same rule
function K.eligibleMon(A, game, party, moveId)
  -- (Red, Blue and Yellow ask for the Badge and the move in one go, so a no
  -- can mean the Badge: knowing the move is not enough then either)
  if A.badgeOk and not A.badgeOk(game, moveId) then return nil end
  for _, mon in ipairs(party or {}) do
    if not isEgg(A, mon) and A.knows(mon, moveId) then return mon end
  end
  for _, mon in ipairs(party or {}) do
    if not isEgg(A, mon) and K.canUseUnknown(A, game, mon, moveId) then
      return mon
    end
  end
  return nil
end

local function fieldRowAfter(A, list)
  local at = 0
  for i, row in ipairs(list) do
    if A.rowIsFieldMove(row) then at = i end
  end
  if at == 0 and A.fieldRowsFirst then return 1 end
  if at == 0 then
    -- Gen 2 puts field moves before STATS; with none, they open the list
    return 1
  end
  return at + 1
end

-- The REAL party member a submenu row was chosen for.
--
-- The Pokemon handed to a row's callback is not always the party's own
-- table: when any mod on the engine's API 3 also hooks the party submenu,
-- the engine wraps every row below it and hands it a COPY, copying edits
-- back only for as long as the callback is running
-- (src/mods/UnifiedCallbacks.lua menuSelections).  RENAME and RELEARN
-- finish later -- after the naming or move screen closes -- so their edits
-- landed on that copy and the party never changed.  The party menu itself
-- is the authority: the open menu's party[index] is the Pokemon the player
-- picked.

-- what tells one party member from another, read off the Pokemon itself or,
-- for an API 3 copy, off the untouched record the copy carries in `native`
local function identity(mon)
  local m = type(mon.native) == "table" and mon.native or mon
  local dvs = type(m.dvs) == "table" and m.dvs or {}
  if not (m.personality or m.exp or m.experience or next(dvs)) then return nil end
  local parts = { m.personality, m.otId, m.exp or m.experience, m.level, m.nickname,
    dvs.atk or dvs.attack, dvs.def or dvs.defense, dvs.spd or dvs.speed,
    dvs.spc or dvs.special }
  for i = 1, 9 do parts[i] = tostring(parts[i]) end
  return table.concat(parts, "|")
end

-- the one party member a copy was made from; nil when there is none or more
-- than one (better to change nothing than the wrong Pokemon)
local function originalOf(party, given)
  local id = identity(given)
  if not id then return nil end
  local found
  for _, m in ipairs(party) do
    if identity(m) == id then
      if found then return nil end
      found = m
    end
  end
  return found
end

function K.liveMon(A, game, given)
  local stack = type(game) == "table" and game.stack or nil
  local states = type(stack) == "table" and stack.states or nil
  if A.isPartyMenu and type(states) == "table" then
    for i = #states, 1, -1 do
      local s = states[i]
      if type(s) == "table" and A.isPartyMenu(s) then
        local party = s.party or (game.save and game.save.party)
        local idx = tonumber(s.index)
        local m = type(party) == "table" and idx and party[idx] or nil
        if type(m) == "table" then return m end
        break
      end
    end
  end
  local party = A.party and A.party()
    or type(game) == "table" and game.save and game.save.party or nil
  if type(party) == "table" and type(given) == "table" then
    for _, m in ipairs(party) do
      if m == given then return m end
    end
    return originalOf(party, given) or given
  end
  return given
end

-- FIELD MOVES stands back while Free Roam (1.4.0 and up) is installed: it
-- adds the same rows itself, always on, and would replace these anyway
function K.freeRoamFieldMoves()
  local mod = V.mod
  if not (mod and type(mod.find) == "function") then return false end
  local ok, found = C.check("find.free_roam", mod.find, "Free-Roam")
  return ok and type(found) == "table" and type(found.exports) == "table"
    and found.exports.fieldMoves == true
end

-- SELECT quick switch is for the game's own party menu: with WoobOS
-- installed it stands back and leaves SELECT to WoobOS's screens
function K.woobOS()
  local mod = V.mod
  if not (mod and type(mod.find) == "function") then return false end
  local ok, found = C.check("find.woob_os", mod.find, "woob_os")
  return ok and type(found) == "table"
end

-- FAST POKECENTER.  WoobOS has its own way with the nurse (its Pokemon Center setting,
-- on by default), and that is left alone altogether: while it is on, she and her
-- machine do what they do without this mod.
function K.nurseMode()
  if K.woobOS() then
    local game = V.game
    local loader = type(game) == "table" and game.mods
    local live = type(loader) == "table" and type(loader.modOptions) == "table" and loader.modOptions.woob_os
    live = type(live) == "table" and live or {}
    if live.modernUi ~= false and live.pokecenter ~= false then return "off" end
  end
  return C.opt("fast_pokecenter")
end

-- Is one of WoobOS's screens what has the buttons right now: its PC, WoobPad, menus
-- and apps?  On the GBA games they are layers of the game's own list of screens, in
-- every other game states on the mods' stack, and WoobOS marks them as its own on
-- both.  (Its scenes, an evolution or a catch, are only words to read on with A.)
function K.woobScreen(game)
  if not K.woobOS() then return false end
  local top
  if V.generation == 3 then
    local Stack = C.engine("src.ui.game3.stack")
    top = Stack and Stack.top and Stack.top()
    top = type(top) == "table" and top.id
  else
    local stack = type(game) == "table" and game.stack
    local list = type(stack) == "table" and stack.states
    top = type(list) == "table" and list[#list]
    top = type(top) == "table" and rawget(top, "woobOs")
  end
  return type(top) == "string" and top:sub(1, 5) == "woob_" and top ~= "woob_scene"
end

-- a row of ours for a party menu: WoobOS writes its own as "Summary", "Switch"
function K.rowLabel(game, text)
  if not K.woobScreen(game) then return text end
  return text:sub(1, 1) .. text:sub(2):lower()
end

-- SELECT SWITCH, unless WoobOS has its own screens up
function K.selectSwitch()
  return C.on("select_switch") and not K.woobOS()
end

-- BIGGER BAG on a Game Boy game: 999 to a stack (lib/bag999.lua, the engine's
-- own Bag with a larger cap) and 255 rows in the item pocket.  The functions
-- go on with the toggle and come off with it, and the row count is put back.
-- Nothing is taken out of a bag that holds more than the cart's: it stays, and
-- there is just no room for more until it is back under 99 and 20.
function K.installBiggerBag(mod)
  local Bag = require("src.inventory.Bag")
  local ok, Fresh = pcall(function()
    local src = assert(mod:read("lib/bag999.lua"))
    return assert(load(src, "=qol_comp/lib/bag999"))()
  end)
  if ok and type(Fresh) == "table" then
    for k, v in pairs(Fresh) do
      if type(v) == "function" and type(Bag[k]) == "function" then
        C.togglePatch(Bag, k, "bigger_bag", function(_, ...) return v(...) end)
      end
    end
  else
    C.warnOnce("bag999", Fresh)
  end
  local data, own, mine
  local function size()
    local c = data and data.constants
    if not c then return end
    if C.on("bigger_bag") then
      if not mine and (tonumber(c.bagSize) or 20) < 255 then
        own, mine = c.bagSize, true
        c.bagSize = 255
      end
    elseif mine then
      if c.bagSize == 255 then c.bagSize = own end
      mine = nil
    end
  end
  mod.events:on("game.ready", function(ev)
    local d = ev and ev.game and ev.game.data
    if not d then return end
    d.constants = d.constants or {}
    if d ~= data then data, mine = d, nil end
    size()
  end)
  C.watch("bigger_bag", size)
end

local function fieldMovesOn()
  return C.on("field_moves") and not K.freeRoamFieldMoves()
end

-- who may use `moveId` on what the player faces, for a game that asks its
-- scripts rather than fieldmove.eligibility; nil with FIELD MOVES off
function K.fieldMoveUser(A, game, party, moveId)
  if not fieldMovesOn() then return nil end
  return K.eligibleMon(A, game or V.game, party, moveId)
end

-- the whole submenu rewrite, after the rest of the chain has run
function K.submenu(A, game, list, mon, ctx)
  if type(list) ~= "table" then return list end
  if (ctx and ctx.battle) or isEgg(A, mon) then return list end
  local phantom = {}
  if fieldMovesOn() then
    local ok, learnable = pcall(K.learnableFieldMoves, A, game, mon)
    if ok then
      local at = fieldRowAfter(A, list)
      for _, id in ipairs(learnable) do
        local row = A.makeFieldRow(game, id)
        if row then
          row.qolCompPhantom = true
          table.insert(list, at, row)
          phantom[row] = true
          at = at + 1
        end
      end
    else
      C.warnOnce("field_moves.submenu", learnable)
    end
  end
  local extras = {}
  -- the row's callback: whatever goes wrong, the player is told what
  local function runner(what, label, key)
    return function(m, g)
      g, m = g or game, m or mon
      local ok, err = pcall(function()
        return A[key](g, K.liveMon(A, g, m))
      end)
      if not ok then
        C.warn(what, err)
        K.refuse(A, g, K.failText(label, err))
      end
    end
  end
  if C.on("rename") and A.rename then
    extras[#extras + 1] = { id = "QOL_RENAME", label = A.label("RENAME"),
      onSelect = runner("rename", "RENAME", "rename") }
  end
  if C.on("relearn_moves") and A.relearn then
    extras[#extras + 1] = { id = "QOL_RELEARN", label = A.label("RELEARN"),
      onSelect = runner("relearn", "RELEARN", "relearn") }
  end
  -- the eight-row cap: CANCEL goes first (B still backs out), then the
  -- added field-move rows from the end, then any field-move row
  local function overflow() return #list + #extras > K.MAX_SUBMENU_ROWS end
  if overflow() then
    for i = #list, 1, -1 do
      if A.rowIsCancel(list[i]) then table.remove(list, i) break end
    end
  end
  while overflow() do
    local dropped = false
    for i = #list, 1, -1 do
      if phantom[list[i]] then table.remove(list, i); dropped = true; break end
    end
    if not dropped then
      for i = #list, 1, -1 do
        if A.rowIsFieldMove(list[i]) then table.remove(list, i); dropped = true; break end
      end
    end
    if not dropped then break end
  end
  -- extra rows sit just above CANCEL when it is still there
  local cancelAt
  for i = #list, 1, -1 do
    if A.rowIsCancel(list[i]) then cancelAt = i break end
  end
  for _, row in ipairs(extras) do
    if #list >= K.MAX_SUBMENU_ROWS then break end
    if cancelAt then
      table.insert(list, cancelAt, row)
      cancelAt = cancelAt + 1
    else
      list[#list + 1] = row
    end
  end
  for row in pairs(phantom) do row.qolCompPhantom = nil end
  return list
end

-- The message for a row that failed: what failed and why, in the text
-- box's 18 columns, at most four lines.  The engine's "file.lua:123: "
-- prefix is dropped; the reason itself is what the player can report.
function K.failText(label, err)
  local reason = tostring(err or "unknown error")
  reason = reason:gsub("^[^\n]-%.lua:%d+:%s*", "")
  reason = reason:gsub("%s+", " ")
  local lines = { tostring(label) .. " failed:" }
  local line = ""
  for word in reason:gmatch("%S+") do
    if #word > 18 then word = word:sub(1, 18) end
    if line == "" then
      line = word
    elseif #line + 1 + #word <= 18 then
      line = line .. " " .. word
    else
      lines[#lines + 1] = line
      line = word
    end
    if #lines >= 4 then break end
  end
  if line ~= "" and #lines < 4 then lines[#lines + 1] = line end
  -- two lines a page: "\n" inside a page, "\f" between pages
  local out = {}
  for i, l in ipairs(lines) do
    if i > 1 then out[#out + 1] = (i % 2 == 0) and "\n" or "\f" end
    out[#out + 1] = l
  end
  return table.concat(out)
end

-- A party-submenu action that cannot run says so on screen.  A row that
-- silently does nothing is indistinguishable from a broken mod, and this is
-- the one thing the player can report back.
function K.refuse(A, game, text)
  if A.say then C.try("refuse", A.say, game, text) end
end

-- ------------------------------------------------------------ CHOOSE PKMN
--
-- The pick belongs AFTER the opponent is on screen and immediately before
-- the player's own send-out, never before the battle starts: that is where
-- the cart would have asked, and it is the only point at which the lead can
-- be rebound without touching the party or counting as a switch.  Each arm
-- owns its generation's intro seam; this is just the shared policy.
-- (Seam idea from ZyranCZ's Trainers-Let-You-Choose-Lead-Pokemon.)

function K.chooseWanted(kind)
  local mode = C.opt("choose_pkmn")
  if mode == "trainer" then return kind == "trainer" end
  if mode == "both" then return kind == "trainer" or kind == "wild" end
  return false
end

-- at least two members could lead, or there is nothing to ask
function K.enoughLeads(party, legal)
  local n = 0
  for _, mon in ipairs(party or {}) do
    if legal(mon) then n = n + 1 end
  end
  return n >= 2
end

-- ------------------------------------------------------------ FORGET HMS
--
-- Gen 1 and Gen 2 keep the list of HM moves in a local table right beside the
-- "which move should be forgotten?" menu, so there is no function to answer
-- differently.  Rather than copy the menu's learn-and-forget code, the chosen
-- slot is dressed for the length of that ONE call: same move, same name, an id
-- that is not on the HM list.  The engine then replaces it as it would any
-- other move, with its own text, sound and events.  Everything is put back
-- before anything else can look.

K.HM_MOVES = { CUT = true, FLY = true, SURF = true, STRENGTH = true, FLASH = true,
  WATERFALL = true, WHIRLPOOL = true }

local STAND_IN = "QOL_COMP_FORGET"

function K.forgetAs(data, mon, slot, fn, ...)
  local moves = data and data.moves
  local real = mon and mon.moves and mon.moves[slot]
  local def = type(moves) == "table" and type(real) == "table" and moves[real.id]
  if not def then return fn(...) end
  local dressed = setmetatable({ id = STAND_IN }, { __index = real })
  rawset(moves, STAND_IN, def)
  mon.moves[slot] = dressed
  local function done(ok, ...)
    rawset(moves, STAND_IN, nil)
    if mon.moves[slot] == dressed then mon.moves[slot] = real end
    if not ok then error((...), 0) end
    return ...
  end
  return done(pcall(fn, ...))
end

-- With WoobOS on a Game Boy game the question is asked on WoobOS's own list,
-- which refuses HM moves by a check of its own (its box model's isHm; on the
-- GBA games that check asks the game, which FORGET HMS already answers).  It
-- is answered here while the toggle is on.  WoobOS hands that model out with
-- its exports; should it stop, its list simply keeps HM moves locked.
function K.forgetHmsInWoobOS(mod)
  local function hook()
    if type(mod.find) ~= "function" then return end
    local ok, found = C.check("find.woob_os", mod.find, "woob_os")
    local ex = ok and type(found) == "table" and found.exports
    local parts = type(ex) == "table" and ex._test
    local bx = type(parts) == "table" and parts.bx
    if type(bx) ~= "table" or type(bx.isHm) ~= "function" then return end
    C.patch(bx, "isHm", function(orig, ...)
      if C.on("forget_hms") then return false end
      return orig(...)
    end)
  end
  -- (whichever of the two loads first)
  mod.events:on("mods.loaded", function() C.try("forget_hms.woob_os", hook) end)
  mod.events:on("game.ready", function() C.try("forget_hms.woob_os", hook) end)
end

-- ------------------------------------------------------------ THE NURSE'S BOW
--
-- The Game Boy games have no "bow" pose: they borrow a slot of the nurse's own
-- sheet.  On the Red/Blue and Gold/Silver/Crystal sheets that is the slot any
-- other person's BACK is in (frame 1), and Gold and Crystal's script bows her
-- by telling her to face UP.  Yellow's sheet does have her back there, and
-- keeps the bow in a fourth frame.  So a nurse drawn from any other sheet, or
-- by a mod that turns people by the way they face, spun round instead of
-- bowing.  With FAST POKECENTER she keeps facing the player and the bow is
-- drawn by its frame.

-- the sheet's bow frame, or nil when it has none
function K.bowFrame(sprite)
  local def = type(sprite) == "table" and sprite.def
  if type(def) ~= "table" then return nil end
  local count = tonumber(sprite.frameCount or def.frames) or 1
  if count == 4 then return 3 end
  if count ~= 3 or type(def.image) ~= "string" then return nil end
  -- three frames are front / bow / side only on the cart's own sheet; another
  -- mod's picture under the same name has her back in the middle
  local Assets = C.engine("src.render.Assets")
  if Assets and Assets.resolve then
    local ok, path = C.check("nurse.sheet", Assets.resolve, def.image)
    if not ok or path ~= def.image then return nil end
    if Assets.isComposed and Assets.isComposed(def.image) then return nil end
  end
  return 1
end

-- a sheet with no bow: she dips this many pixels instead
K.BOW_DIP = 2

-- ------------------------------------------------------------ REMATCH (TRAINING)

-- The level a TRAINING rematch fights at: the story's level for the badges
-- the player holds, or the player's own team when that is higher, so a
-- rematch always lands in the range the player is currently playing at.
-- The curves are each region's next gym leader ace, then the League.
K.STORY_LEVELS = {
  [1] = { 14, 21, 24, 29, 43, 43, 47, 50, 62 },
  [2] = { 9, 16, 20, 25, 30, 35, 31, 40, 47, 48, 50, 52, 54, 56, 58, 60, 62 },
  rse = { 15, 18, 21, 27, 31, 33, 42, 46, 55 },
  frlg = { 14, 21, 24, 29, 43, 43, 47, 50, 63 },
}

function K.trainingAnchor(curve, badges, partyLevels)
  curve = curve or K.STORY_LEVELS[1]
  local story = curve[C.clamp((badges or 0) + 1, 1, #curve)]
  local sum, n = 0, 0
  for _, lv in ipairs(partyLevels or {}) do
    lv = tonumber(lv)
    if lv and lv > 0 then sum, n = sum + lv, n + 1 end
  end
  local team = n > 0 and C.round(sum / n) or story
  return math.max(story, team)
end

-- the trainer keeps its own spread: its strongest mon lands on the anchor
-- and the rest stay the same number of levels below it
function K.scaleLevels(levels, anchor)
  local top = 0
  for _, lv in ipairs(levels) do
    if (tonumber(lv) or 0) > top then top = tonumber(lv) end
  end
  local out = {}
  for i, lv in ipairs(levels) do
    out[i] = C.clamp(anchor - (top - (tonumber(lv) or top)), 2, 100)
  end
  return out
end

-- set by the arm while it starts a rematch; read by trainer.party
K.pendingRematch = nil

-- ------------------------------------------------------------ CENTER CAMERA

-- Gen 1 / Gen 2 only.  The Game Boy field is 10 tiles wide, an even count
-- with no middle column, so the cart parks the player in column 4: the
-- player's tile centre sits at x 72 on a 160-pixel screen whose centre is
-- 80.  src/render/Camera.lua carries that framing to every view size
-- (zoom, tilt, phone fill) as the same flat 8 pixels, so one constant after
-- the engine's own follow puts the player on the true centre everywhere.
-- Rows are 9, an odd count, so the vertical framing was already true.
-- Idea and analysis from Nezara's gen1recomp-centered-camera.
K.CENTER_SHIFT_X = 8

function K.installCenterCamera()
  local ok, Camera = C.check("require.camera", require, "src.render.Camera")
  if not ok or type(Camera) ~= "table" then return end
  local function shift(self)
    if C.on("center_camera") and type(self.x) == "number" then
      self.x = self.x - K.CENTER_SHIFT_X
    end
  end
  C.patch(Camera, "follow", function(orig, self, ...)
    return C.after(shift, self, nil, orig(self, ...))
  end)
end

-- ------------------------------------------------------------ install

-- ------- HIDDEN ITEM SHINE, shared by the three games
--
-- The sparkle shows for 0.45 s of every 1.2 s.  The ground-pass wrappers
-- ask K.sparkleRadius() first and do nothing at all the rest of the time
-- (no list, no flag lookups, no graphics state), which is most frames.
function K.sparkleRadius()
  local t = (love.timer and love.timer.getTime() or 0) % 1.2
  if t > 0.45 then return nil end
  return (t < 0.22) and 1 or 2
end

-- one sparkle around (x, y): r from K.sparkleRadius, s the pixel scale,
-- dark the outline colour {r, g, b}.  The caller puts its colour back.
function K.drawSparkleAt(x, y, r, s, dark)
  local g = love.graphics
  s = s or 1
  g.setColor(dark[1], dark[2], dark[3], 1)
  g.rectangle("fill", x + (-r - 1) * s, y, (2 * r + 3) * s, s)
  g.rectangle("fill", x, y + (-r - 1) * s, s, (2 * r + 3) * s)
  g.setColor(1, 1, 1, 1)
  g.rectangle("fill", x - r * s, y, (2 * r + 1) * s, s)
  g.rectangle("fill", x, y - r * s, s, (2 * r + 1) * s)
end

-- DECAP on the Game Boy font (Gen 1 and 2).  Replacing Font.encode is what
-- reaches every string, but the engine only uses its glyph and width caches
-- while encode is the stock one, and the stock encode hands back a fresh
-- copy of the codes every call -- so with the toggle on, every label on
-- screen was re-encoded and re-measured from scratch each frame.  Font.draw
-- and Font.width (the two calls made every frame) are wrapped too: they
-- convert the text once (D.cached) and run the engine's own cached path
-- with the stock encode put back for the length of the call.  Everything
-- else that encodes (wrapping, the typewriter) still goes through the
-- converting encode.  All three are on only while DECAP is.
function K.installDecapFont(Font, D)
  if type(Font) ~= "table" then return end
  local function convertingEncode(orig, text, ...)
    if type(text) == "string" then text = D.cached(text) end
    return orig(text, ...)
  end
  C.togglePatch(Font, "encode", "decap", convertingEncode)
  local entry = C._toggled[#C._toggled]
  local function fast(orig, text, ...)
    if type(text) ~= "string" then return orig(text, ...) end
    text = D.cached(text)
    local live = Font.encode
    -- only when ours is the encode on top: a mod wrapping it after us
    -- keeps its say
    if not (entry and live == entry.installed) then return orig(text, ...) end
    Font.encode = C.original(Font, "encode")
    return C.restore(Font, "encode", live, pcall(orig, text, ...))
  end
  if Font.draw then C.togglePatch(Font, "draw", "decap", fast) end
  if Font.width then C.togglePatch(Font, "width", "decap", fast) end
end

function K.install(mod, A)
  K.arm = A
  mod.hooks:wrap("battle.low_health_alarm", lowHp)
  if V.generation ~= 3 then
    mod.hooks:wrap("movement.speed", runFrames)
    K.installCenterCamera()
  end
  -- TOGGLE RUN (all generations): the B-press latch
  C.onFrame(K.runTick)
  mod.events:on("game.ready", K.resetRun)

  mod.hooks:wrap("ui.party.submenu", function(next, game, items, mon, ctx)
    local list = next(game, items, mon, ctx)
    if type(list) ~= "table" then return list end
    local ok, out = pcall(K.submenu, A, game, list, mon, ctx)
    if ok and type(out) == "table" then return out end
    if not ok then C.warnOnce("ui.party.submenu", out) end
    return list
  end)

  mod.hooks:wrap("fieldmove.eligibility", function(next, moveId, ctx)
    local mon = next(moveId, ctx)
    if mon or not fieldMovesOn() or type(ctx) ~= "table" then return mon end
    local game = ctx.game or V.game
    local ok, found = pcall(K.eligibleMon, A, game, ctx.party, A.normalizeMove(moveId))
    if ok then return found end
    C.warnOnce("fieldmove.eligibility", found)
    return mon
  end)

  -- REMATCH (TRAINING): only the battle a rematch started is touched
  mod.hooks:wrap("trainer.party", function(next, class, index, party)
    local out = next(class, index, party)
    local pending = K.pendingRematch
    if not (pending and pending.training) or type(out) ~= "table" then return out end
    K.pendingRematch = nil
    local ok, scaled = pcall(A.scaleTrainerParty, out, pending)
    if not ok then
      C.warnOnce("rematch.scale", scaled)
      return out
    end
    return scaled or out
  end)
end

return K
