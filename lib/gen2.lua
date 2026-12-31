-- QoL Comp / gen2: Gold, Silver and Crystal.
--
-- Gen 2 modules only (src/world/gen2, src/ui/gen2, src/core/Game2), plus the
-- two render modules both Game Boy generations share (TextBox, Camera).
-- Required from install() alone, which main.lua calls on a Gen 2 boot.

local V = ...
local C, K, D = V.core, V.common, V.decap

local A = {}
local G = { A = A }

local Strings = require("src.core.Strings")

local function data(game) return (game and game.data) or V.data() end

-- HIDDEN ITEM SHINE's drawer lives at the bottom of the file, after the
-- install that wraps World.drawGround.  Declared here so that wrapper sees
-- the local: up to 1.6 it named a global that was never set, the protected
-- call swallowed "attempt to call a nil value", and Gold, Silver and
-- Crystal never drew a sparkle.
local drawShine

local function speciesDef(game, mon)
  local d = data(game)
  return mon and d and d.pokemon and d.pokemon[mon.species]
end

-- ------------------------------------------------------------ adapter

local fieldList = nil
function A.fieldMoveList()
  if not fieldList then
    local ok, PartyMenu = C.check("require.party_menu", require, "src.ui.gen2.PartyMenu")
    fieldList = (ok and PartyMenu.FIELD_MOVES) or { "CUT", "FLY", "SURF", "STRENGTH",
      "FLASH", "WATERFALL", "WHIRLPOOL", "DIG", "TELEPORT", "SOFTBOILED",
      "HEADBUTT", "ROCK_SMASH", "MILK_DRINK", "SWEET_SCENT" }
  end
  return fieldList
end

function A.normalizeMove(id)
  return (tostring(id or ""):upper():gsub("^MOVE_", ""):gsub(" ", "_"))
end

-- the open party menu on the game's stack (lib/common.lua K.liveMon reads
-- the picked Pokemon from it: party[index])
function A.isPartyMenu(state)
  local ok, PartyMenu = C.check("require.party_menu", require, "src.ui.gen2.PartyMenu")
  if not ok or type(PartyMenu) ~= "table" then return false end
  return getmetatable(state) == PartyMenu
end

function A.knows(mon, id)
  for _, mv in ipairs(mon.moves or {}) do
    if (type(mv) == "table" and mv.id or mv) == id then return true end
  end
  return false
end

function A.canLearnLevel(game, mon, id)
  local def = speciesDef(game, mon)
  for _, e in ipairs(def and def.levelMoves or {}) do
    if e.move == id then return true end
  end
  return false
end

function A.canLearnMachine(game, mon, id)
  local def = speciesDef(game, mon)
  for _, m in ipairs(def and def.tmhm or {}) do if m == id then return true end end
  return false
end

-- (kept per item table, and only once something was found: a look before the
-- game's items are in cannot switch FIELD MOVES off for the whole session)
local machineFor, machineItems = nil, nil
local function machineItem(game, moveId)
  local items = data(game).items
  if type(items) ~= "table" then return nil end
  if not machineFor or machineItems ~= items then
    local found = {}
    for itemId, def in pairs(items) do
      if type(def) == "table" and def.teaches then found[def.teaches] = itemId end
    end
    if next(found) == nil then return nil end
    machineFor, machineItems = found, items
  end
  return machineFor[moveId]
end

function A.holdsMachineFor(game, moveId)
  local item = machineItem(game, moveId)
  local inv = game and game.save and game.save.inventory
  return item ~= nil and inv ~= nil and (tonumber(inv[item]) or 0) > 0
end

function A.isEgg(mon) return mon.isEgg == true or mon.egg == true or mon.species == "EGG" end

function A.rowIsCancel(row) return type(row) == "table" and row.id == "CANCEL" end

function A.rowIsFieldMove(row)
  return type(row) == "table" and (row.fieldMove == true or (row.move ~= nil and row.onSelect == nil))
end

-- Gold's own party-menu verdicts (src/world/gen2/FieldMoves.lua fromMenu,
-- the function World:useFieldMove asks): true only where the move would
-- work now -- CUT / HEADBUTT / ROCK SMASH / WHIRLPOOL facing their tree,
-- rock or whirlpool, SURF facing water, WATERFALL facing one, FLASH in a
-- dark cave, FLY / TELEPORT outdoors, DIG in a cave, with the badges.
-- STRENGTH (which vanilla lets you switch on anywhere) shows facing a
-- boulder, SWEET SCENT where wild Pokemon live.
local SPRITEMOVEDATA_STRENGTH_BOULDER = 0x19

-- TOGGLE RUN: true while the player is walking free on the field -- no menu
-- or text box over the world, and no script, cutscene or field-move tail has
-- hold of it (World:busy is the cart loop's own "frozen" test)
function A.fieldFree(game)
  local world = game and game.world
  if not (world and world.player) then return false end
  local top = game.stack and game.stack:top()
  if top ~= nil and top ~= world then return false end
  if world.busy and world:busy() then return false end
  return true
end

function A.fieldMoveUsableHere(game, mon, id)
  local world = game and game.world
  if not (world and world.map and world.player and world.fieldContext) then return false end
  local FM = require("src.world.gen2.FieldMoves")
  local ctx = world:fieldContext(mon)
  -- FLASH's Aerodactyl-chamber check SETS the wall flag; never from here
  ctx.openAerodactylWall = nil
  if id == "STRENGTH" then
    if ctx.strengthActive then return false end
    local def = ctx.facingObject and ctx.facingObject.def
    if not (def and def.movement == SPRITEMOVEDATA_STRENGTH_BOULDER) then return false end
  elseif id == "SWEET_SCENT" then
    if not FM.canEncounterWildMon(ctx.environment, ctx.playerColl) then return false end
  end
  local res = FM.fromMenu(id, ctx)
  return type(res) == "table" and res.ok == true
end

function A.makeFieldRow(game, id)
  local mdef = data(game).moves and data(game).moves[id]
  return { label = (mdef and mdef.name) or Strings(id), move = id }
end

function A.label(s) return Strings(s) end

-- A message over the party menu.  Gold's own text box (Game2:say) when the
-- game has one, the shared TextBox otherwise.
function A.say(game, text, onDone)
  if game and type(game.say) == "function" then
    local ok = C.check("say.gen2", game.say, game, text, onDone)
    if ok then return end
  end
  local TextBox = require("src.render.TextBox")
  game.stack:push(TextBox.new(game, text, onDone))
end

local function monName(game, mon)
  local def = speciesDef(game, mon)
  return mon.nickname or mon.name or (def and def.name) or tostring(mon.species)
end

-- RENAME: the Name Rater's own screen (World:renameMon) and its rules.
--
--   * the keyboard opens EMPTY, as the Name Rater's does on the cart, so
--     every letter pressed is typed (a ten-letter name pre-filled into a
--     ten-letter field left no room, and pressing letters seemed to do
--     nothing);
--   * END with nothing typed, or the same name again, keeps the old name;
--   * renameMon only hands the typed name back -- the Name Rater script is
--     what writes it (src/script/gen2/Specials.lua H.NameRater) -- so this
--     writes it onto the party member, then says so.
-- opts (the PC's RENAME row): say(text) reports in the caller's own message
-- line instead of A.say, and after() runs once the name is decided.
function A.rename(game, mon, opts)
  opts = opts or {}
  local say = opts.say or function(text) A.say(game, text) end
  local world = game and game.world
  if not (world and type(world.renameMon) == "function") then
    error("the naming screen is not available here", 0)
  end
  local before = monName(game, mon)
  local opened = world:renameMon(mon, function(name)
    if type(name) ~= "string" or name:match("^%s*$") or name == before then
      say(before .. " kept\nits name.")
        if opts.after then opts.after(false) end
      return
    end
    mon.nickname = name
    say(before .. " is now\nnamed " .. name .. "!")
      if opts.after then opts.after(true) end
  end, { blank = true })
  if opened == false then error("the naming screen did not open", 0) end
end

function A.relearnable(game, mon)
  local def = speciesDef(game, mon)
  local out, seen = {}, {}
  for _, e in ipairs(def and def.levelMoves or {}) do
    if (tonumber(e.level) or 1) <= (mon.level or 1) and not seen[e.move]
        and not A.knows(mon, e.move) then
      seen[e.move] = true
      out[#out + 1] = { move = e.move, level = e.level }
    end
  end
  return out
end

-- The RELEARN list, drawn with Gold's own menu pieces (src/ui/gen2/Chrome:
-- the palette box, the scrolling List and its cursor) so it looks and reads
-- like every other Gold menu: moves in a box, their level on the right, the
-- prompt in the text box below.  A teaches, B backs out.
local VISIBLE_MOVES = 5

function G.openRelearnList(game, mon, moves, onPick)
  local Chrome = require("src.ui.gen2.Chrome")
  local items = {}
  for _, m in ipairs(moves) do
    local mdef = data(game).moves and data(game).moves[m.move]
    items[#items + 1] = { label = (mdef and mdef.name) or tostring(m.move),
      value = m, right = "Lv" .. tostring(m.level or 1) }
  end
  local screen = { isOpaque = true, isMenu = true, qolCompScreen = true,
    screenId = "QolCompRelearn", game = game }
  local function close()
    if game.stack:top() == screen then game.stack:pop() end
  end
  screen.list = Chrome.List.new({
    items = items, x = 2, y = 2, spacing = 2,
    rows = math.min(VISIBLE_MOVES, #items), wrap = false,
    onChoose = function(value)
      close()
      if onPick then onPick(value) end
    end,
    onCancel = close,
  })
  function screen.wantsFillScale() return true end
  function screen.update(s)
    local input = game.input
    if input then s.list:update(input) end
  end
  function screen.draw(s)
    local list = s.list
    Chrome.clear()
    Chrome.box(0, 0, 20, 12)
    list:draw()
    for row = 1, list.rows do
      local item = list.items[row + list.scroll]
      if item then Chrome.printRight(item.right, 19, list.y + (row - 1) * 2) end
    end
    Chrome.box(0, 12, 20, 6)
    Chrome.print("Teach which move", 1, 14)
    Chrome.print("to " .. monName(game, mon) .. "?", 1, 16)
    love.graphics.setColor(1, 1, 1, 1)
  end
  game.stack:push(screen)
  return screen
end

-- RELEARN: pick from the list, then Gold's own teaching flow
-- (Game2:learnMoveOn, the one TMs and level-ups use: a free slot learns
-- straight away, a full moveset asks which move to forget).
function A.relearn(game, mon)
  if not (game and type(game.learnMoveOn) == "function") then
    error("the move-learning screen is not available here", 0)
  end
  local moves = A.relearnable(game, mon)
  if #moves == 0 then
    A.say(game, monName(game, mon) .. " has no\nmoves to relearn.")
    return
  end
  G.openRelearnList(game, mon, moves, function(m)
    game:learnMoveOn(mon, m.move, function() end)
  end)
end

local function legalLead(mon)
  return type(mon) == "table" and not A.isEgg(mon) and (tonumber(mon.hp) or 0) > 0
end

G.legalLead = legalLead

local MARKER = "qol_comp_choose_lead"

local function findSendout(screen)
  local queue = screen and screen.queue
  if type(queue) ~= "table" then return nil end
  for i, row in ipairs(queue) do
    if type(row) == "table" and row.kind == "sendout" then return i, row end
  end
  return nil
end

G.findSendout = findSendout

local function indexOf(party, mon)
  for i, candidate in ipairs(party or {}) do
    if candidate == mon then return i end
  end
  return nil
end

-- Rebind the provisional initial lead.  Everything the screen cached about
-- the old one is replaced, and the Amulet Coin latch is re-taken, because
-- the battle has not had its first real send-out yet.
local function commitLead(screen, index, mon, sendoutRow)
  local battle = screen.battle
  if not (battle and type(battle.party) == "table") then return false end
  if battle.party[index] ~= mon then return false end
  if battle.player == mon then return true end
  if battle.turn and battle.turn ~= 0 then return false end
  if type(battle.syncSides) ~= "function" then return false end
  local oldIndex = battle.playerIndex or indexOf(battle.party, battle.player)
  if not oldIndex then return false end
  battle.participants = battle.participants or {}
  battle.participants[oldIndex] = nil
  battle.playerIndex = index
  battle.player = mon
  battle.participants[index] = true
  battle:syncSides()
  if type(battle.checkAmuletCoin) == "function" then
    battle.amuletCoin = false
    battle:checkAmuletCoin(mon)
  end
  screen.shownMon = screen.shownMon or {}
  screen.shownMon.player = mon
  screen.shownHp = screen.shownHp or {}
  screen.shownHp.player = mon.hp or 0
  screen.shownLevel = mon.level or 1
  -- the status the HUD prints is cached too: without this the first Pokemon's
  -- PSN / PAR stayed on screen for the one that was sent out instead
  if type(screen.shownStatus) == "table" then screen.shownStatus.player = mon.status or false end
  if type(screen.expPixels) == "function" then
    screen.shownExp = screen:expPixels(mon, mon.level, mon.experience)
  end
  if screen.hpAnim and screen.hpAnim.side == "player" then screen.hpAnim = nil end
  screen.expAnim = nil
  if type(screen.name) == "function" then
    -- the game's own line, so a translated game keeps its words
    local ok, text = false, nil
    if type(screen.goMonText) == "function" then
      ok, text = C.check("choose_pkmn.go_text", screen.goMonText, screen, screen:name(mon))
    end
    sendoutRow.text = ok and type(text) == "string" and text or "Go! " .. screen:name(mon) .. "!"
  end
  return true
end

function G.installChooseLead(mod)
  local Screens = require("src.ui.Screens")
  local pending = setmetatable({}, { __mode = "k" })
  local attached = setmetatable({}, { __mode = "k" })

  local function kindOf(ev, battle)
    if ev and ev.kind then return ev.kind end
    if battle and battle.wild ~= nil then return battle.wild and "wild" or "trainer" end
    return battle and battle.kind or nil
  end

  mod.events:on("battle.started", function(ev)
    local battle = ev and ev.battle
    if type(battle) ~= "table" or type(battle.party) ~= "table" then return end
    if battle.link then return end
    if not K.chooseWanted(kindOf(ev, battle)) then return end
    if not K.enoughLeads(battle.party, legalLead) then return end
    pending[battle] = true
  end)
  mod.events:on("battle.ended", function(ev)
    if ev and ev.battle then pending[ev.battle] = nil end
  end)

  local function openPicker(screen, ctx)
    local battle = screen.battle
    local game = screen.game or V.game
    if not (battle and game and game.stack) then
      screen.phase = ctx.resumePhase
      return screen:advanceQueue()
    end
    ctx.resumePhase = screen.phase or ctx.resumePhase or "intro"
    screen.phase = "submenu"
    local function resume()
      screen.phase = ctx.resumePhase
      return screen:advanceQueue()
    end
    -- Close the list the way the engine's own callers do: one pop.  A mod
    -- may stand its own screen over the list's state (WoobOS does) and hear
    -- that pop, so asking for the list to be on top would leave it open.
    -- True once per list: a second answer from it (START after A) is dropped.
    local function dismiss()
      local picker = ctx.picker
      if not picker then return false end
      ctx.picker = nil
      for _, state in ipairs(game.stack.states or {}) do
        if state == picker then
          game.stack:pop()
          break
        end
      end
      return true
    end
    local function closeAndResume()
      if not dismiss() then return end
      return resume()
    end
    -- a refused pick is told why and asked again, the way the cart does
    local function refuse(text)
      if not dismiss() then return end
      table.insert(screen.queue, 1, { kind = MARKER })
      table.insert(screen.queue, 1, { kind = "message", text = text })
      return resume()
    end
    ctx.picker = Screens.push(game, "Gen2PartyMenu", {
      party = battle.party,
      prompt = "choose",
      onCancel = closeAndResume,
      onChoose = function(index, mon)
        mon = mon or battle.party[index]
        if not mon or battle.party[index] ~= mon then return closeAndResume() end
        if A.isEgg(mon) then return refuse("An EGG can't battle!") end
        if (tonumber(mon.hp) or 0) <= 0 then return refuse("There's no will to battle!") end
        commitLead(screen, index, mon, ctx.sendoutRow)
        return closeAndResume()
      end,
    })
    return ctx.picker
  end

  mod.events:on("screen.pushed", function(ev)
    local screen = ev and ev.state
    local battle = screen and screen.battle
    if not (battle and pending[battle]) then return end
    pending[battle] = nil
    if attached[screen] or screen.tutorial or screen.contest then return end
    if screen.phase and screen.phase ~= "intro" then return end
    if battle.turn and battle.turn ~= 0 then return end
    local index, sendoutRow = findSendout(screen)
    local originalAdvance = screen.advanceQueue
    if not index or type(originalAdvance) ~= "function" then
      C.warnOnce("choose_pkmn.seam", "the Gen 2 send-out row was not found")
      return
    end
    local ctx = { sendoutRow = sendoutRow, resumePhase = screen.phase or "intro" }
    table.insert(screen.queue, index, { kind = MARKER })
    -- only this screen is patched, and only to peek for our own marker
    screen.advanceQueue = function(self, ...)
      local row = self.queue and self.queue[1]
      if type(row) == "table" and row.kind == MARKER then
        table.remove(self.queue, 1)
        return openPicker(self, ctx)
      end
      return originalAdvance(self, ...)
    end
    attached[screen] = true
  end)
end

local function badgeCount(game)
  local save = game.save or {}
  local n = 0
  for _, list in ipairs({ save.johtoBadges, save.kantoBadges, save.badges }) do
    if type(list) == "table" then
      for _, v in pairs(list) do if v then n = n + 1 end end
    end
  end
  if n == 0 then
    for id, v in pairs(save.events or {}) do
      if type(id) == "string" and id:find("^ENGINE_.*BADGE$") and v then n = n + 1 end
    end
  end
  return n
end

local function partyLevels(game)
  local out = {}
  for _, mon in ipairs(game.save and game.save.party or {}) do out[#out + 1] = mon.level end
  return out
end

-- trainer.party hands Gen 2 freshly built Mon records; refreshStats runs on
-- each one after the hook, so a new level (and a cleared HP) is enough
function A.scaleTrainerParty(party, pending)
  local levels = {}
  for i, mon in ipairs(party) do levels[i] = mon.level end
  local scaled = K.scaleLevels(levels, pending.anchor)
  for i, mon in ipairs(party) do
    if scaled[i] ~= mon.level then
      mon.level = scaled[i]
      mon.hp = nil
    end
  end
  return party
end

-- ------------------------------------------------------------ install

-- The nurse's bow (lib/common.lua K.bowFrame): she keeps facing the player and
-- NPC:draw is handed the bow's frame, through the one frame number it already
-- asks the person for.
G.BOW_PAUSE = 20 -- a script pause counts double: 40 frames

function G.startBow(s)
  local npc = s and s.npc
  if s.bow or type(npc) ~= "table" then return end
  local bow = { npc = npc }
  local frame = K.bowFrame(npc.sprite)
  if frame then
    npc.bounceFrame = function() return frame end
  else
    bow.offset = npc.spriteYOffset or false
    npc.spriteYOffset = (npc.spriteYOffset or 0) + K.BOW_DIP
  end
  npc.facing = "down"
  s.bow = bow
end

function G.endBow(s)
  local bow = s and s.bow
  if not bow then return end
  s.bow = nil
  bow.npc.bounceFrame = nil -- the class's own method again
  if bow.offset ~= nil then bow.npc.spriteYOffset = bow.offset or nil end
end

function G.install(mod)
  local TextBox = require("src.render.TextBox")
  local Game2 = require("src.core.Game2")
  local World = require("src.world.gen2.World")
  local PartyMenu = require("src.ui.gen2.PartyMenu")
  local BattleState = require("src.ui.gen2.BattleState")

  K.install(mod, A)

  -- HM BADGES: every field move, from the menu or with A on what the player
  -- faces, asks hasBadge(save, BADGE[move]), and a move with no entry there
  -- needs none.  So the entries are not there while the toggle is OFF;
  -- hasBadge itself still tells the truth to whoever asks about a Badge.
  local FM = C.engine("src.world.gen2.FieldMoves")
  if FM and type(FM.BADGE) == "table" then
    local badges = rawget(FM, "__qol_comp_badges")
    if not badges then
      badges = {}
      for move, badge in pairs(FM.BADGE) do badges[move] = badge end
      rawset(FM, "__qol_comp_badges", badges)
    end
    for move in pairs(badges) do FM.BADGE[move] = nil end
    setmetatable(FM.BADGE, { __index = function(_, move)
      if K.badgeless() then return nil end
      return badges[move]
    end })
  else
    C.warnOnce("hm_badges.gen2", "the Badge table was not found")
  end

  -- the Game Boy font draws "#" as POKé; DECAPITALIZATION spells it out
  D.pokeMacro = true

  -- DECAPITALIZATION, in two places -- see lib/gen1.lua for why.
  -- TextBox.substitute gives the sentence rule a whole message to work on;
  -- Font.encode underneath is what makes the toggle reach everything else
  -- (the PACK, the battle screen, the Pokegear, the mart), and running the
  -- conversion twice is harmless.
  local Font = require("src.render.Font")
  C.patch(TextBox, "substitute", function(orig, game, text)
    local out = orig(game, text)
    if C.on("decap") and type(out) == "string" then
      local ok, conv = C.check("decap.textbox", D.convert, out)
      if ok then return conv end
    end
    return out
  end)
  K.installDecapFont(Font, D)

  -- KEEP TMS: every teach path spends the TM through consumeItem
  local function keeps(game, itemId)
    if not C.on("keep_tms") then return false end
    local def = data(game).items and data(game).items[itemId]
    return def ~= nil and def.teaches ~= nil and not tostring(itemId):find("^HM")
  end
  C.patch(Game2, "consumeItem", function(orig, self, itemId, ...)
    if keeps(self, itemId) then return end
    return orig(self, itemId, ...)
  end)
  C.patch(BattleState, "consumeItem", function(orig, self, itemId, ...)
    if keeps(self.game, itemId) then return end
    return orig(self, itemId, ...)
  end)

  -- FORGET HMS.  In battle the check is a method; everywhere else (TMs, the
  -- Move Tutor, RARE CANDY, evolution, RELEARN) it is in Game2:learnMoveOn,
  -- behind the forget list's onChoose (lib/common.lua K.forgetAs).
  if type(BattleState.isHMMove) == "function" then
    C.patch(BattleState, "isHMMove", function(orig, ...)
      if C.on("forget_hms") then return false end
      return orig(...)
    end)
  end
  local function forgetOpts(game, opts)
    -- "forget" is the learning flow; the Move Deleter himself opens the same
    -- screen and never minded HMs
    if not (type(opts) == "table" and opts.layout == "forget" and opts.mon
        and type(opts.onChoose) == "function") or opts.qolCompForget then return opts end
    local choose, mon = opts.onChoose, opts.mon
    local mine = {}
    for k, v in pairs(opts) do mine[k] = v end
    mine.qolCompForget = true
    mine.onChoose = function(slot, ...)
      local move = mon.moves and mon.moves[slot]
      if C.on("forget_hms") and move and K.HM_MOVES[move.id] then
        return K.forgetAs(data(game), mon, slot, choose, slot, ...)
      end
      return choose(slot, ...)
    end
    return mine
  end
  local okList, ForgetList = C.check("require.forget_list", require, "src.ui.gen2.MoveDeleter")
  if okList and type(ForgetList) == "table" then
    C.patch(ForgetList, "new", function(orig, game, opts, ...)
      return orig(game, forgetOpts(game, opts), ...)
    end)
  end
  -- ...and where the screen is asked for by name, since another mod may put
  -- a list of its own there and never build the game's (WoobOS does)
  local okScreens, Screens = C.check("require.screens", require, "src.ui.Screens")
  if okScreens and type(Screens) == "table" then
    C.patch(Screens, "push", function(orig, game, id, opts, ...)
      if id == "Gen2MoveDeleter" then opts = forgetOpts(game, opts) end
      return orig(game, id, opts, ...)
    end)
  end
  K.forgetHmsInWoobOS(mod)

  -- FAST POKECENTER.  The nurse is the cart's own PokecenterNurseScript, so
  -- the seam is script.command: the text the mode does not want is dropped
  -- and the HEAL/CANCEL question is answered for the player.
  --
  --   FAST  the first line is shown, then the box closes and the heal runs
  --   NOW   nothing is shown at all
  --
  -- Afterwards the player turns around, so the next step does not walk back
  -- into the counter.
  local nurse = nil
  local TEXT_OPS = { writetext = true, farwritetext = true, rawtext = true,
                     repeattext = true, promptbutton = true, waitbutton = true }

  local function isNurse(npc)
    local def = npc and npc.def
    if type(def) ~= "table" then return false end
    local sprite = tostring(def.sprite or def.spriteName or def.spriteId or ""):upper()
    local script = tostring(def.scriptKey or def.script or ""):lower()
    return sprite:find("NURSE", 1, true) ~= nil or script:find("pokecenternurse", 1, true) ~= nil
  end

  mod.hooks:wrap("script.command", function(next, ctx, name, args, cmd)
    local s = nurse
    if not s then return next(ctx, name, args, cmd) end
    local vm = ctx and (ctx.vm or ctx.runner)
    -- her bow: `turnobject LAST_TALKED, UP`, a pause, `turnobject ..., DOWN`.
    -- UP is said nowhere else in her script (the machine is to her LEFT).
    if name == "turnobject" then
      local facing = cmd and tonumber(cmd.facing) or type(args) == "table" and tonumber(args[2]) or 0
      if facing % 4 == 1 then
        G.startBow(s)
        return nil
      end
      G.endBow(s)
      return next(ctx, name, args, cmd)
    end
    if name == "pause" and s.bow and type(cmd) == "table" then
      -- there is no farewell line to read meanwhile: hold it long enough to see
      local held = {}
      for k, v in pairs(cmd) do held[k] = v end
      held.frames = math.max(tonumber(cmd.frames or cmd.length) or 0, G.BOW_PAUSE)
      return next(ctx, name, args, held)
    end
    -- the question never reaches the player: answer HEAL
    if name == "yesorno" then
      if vm then vm.scriptVar = 1 end
      return nil
    end
    if TEXT_OPS[name] then
      if s.mode == "fast" and not s.shown then
        -- the greeting, and only the greeting
        s.shown = true
        return next(ctx, name, args, cmd)
      end
      return nil
    end
    if name == "opentext" then
      if s.mode == "now" then return nil end
      if s.shown then return nil end
      return next(ctx, name, args, cmd)
    end
    if name == "closetext" then
      if s.mode == "now" then return nil end
      if s.closed then return nil end
      s.closed = true
      return next(ctx, name, args, cmd)
    end
    return next(ctx, name, args, cmd)
  end)

  local function endNurse(world)
    if not nurse then return end
    G.endBow(nurse)
    nurse = nil
    G.turnPlayerAround(world or (V.game and V.game.world))
  end
  mod.events:on("script.ended", function()
    endNurse(nurse and nurse.world)
  end)
  mod.events:on("map.entered", function()
    if nurse then G.endBow(nurse) end
    nurse = nil
  end)

  -- REMATCH and the nurse session both start from the talk
  mod.hooks:wrap("world.talk", function(next, world, npc)
    local fast = C.opt("fast_pokecenter")
    if (fast == "fast" or fast == "now") and isNurse(npc) then
      nurse = { mode = fast, world = world, npc = npc, shown = false, closed = false }
      return next(world, npc)
    end
    local mode = C.opt("rematch")
    local rec = npc and npc.def and npc.def.trainer
    if (mode ~= "normal" and mode ~= "training") or type(rec) ~= "table"
        or not (world and world.trainerBeaten) then
      return next(world, npc)
    end
    local ok, beaten = C.check("rematch.beaten", world.trainerBeaten, world, rec)
    if not (ok and beaten) then return next(world, npc) end
    local game = world.game or V.game
    game.stack:push(TextBox.new(game, "Would you like a\nrematch?", nil, {
      choice = function(yes)
        if not yes then
          world:talkObject(npc)
          return
        end
        local record = rec
        if world.vm and world.vm.lookupTrainer then
          local okL, looked = C.check("rematch.lookup", world.vm.lookupTrainer, world.vm, rec.class, rec.member)
          if okL and type(looked) == "table" then
            record = {}
            for k, v in pairs(looked) do record[k] = v end
            record.event = rec.event
          end
        end
        if mode == "training" then
          K.pendingRematch = { training = true,
            anchor = K.trainingAnchor(K.STORY_LEVELS[2], badgeCount(game), partyLevels(game)) }
        end
        local okB, err = pcall(world.startScriptedBattle, world, record, nil,
          function() K.pendingRematch = nil end)
        if not okB then
          K.pendingRematch = nil
          C.warnOnce("rematch.gen2", err)
        end
      end }))
  end)

  -- CHOOSE PKMN.  Gen 2's battle object emits battle.started before its
  -- screen (and so its intro queue) exists, so an eligible battle is only
  -- marked here; the marker goes into the queue when the screen is pushed,
  -- immediately before the one native player send-out.  Choosing rebinds
  -- the provisional lead only -- not Battle:switch, no party reorder.
  -- (Two-stage seam from ZyranCZ's Trainers-Let-You-Choose-Lead-Pokemon.)
  G.installChooseLead(mod)

  -- RUNNING SHOES: the leg cadence keeps pace with the shorter step
  local Player = require("src.world.gen2.Player")
  local function runAnim(self)
    if self.moving and self.qolCompRun then
      local len = tonumber(self.stepFrames) or 16
      if len > 0 and len < 16 then
        self.animClock = (self.animClock or 0) + (16 / len - 1)
      end
    end
  end
  C.patch(Player, "update", function(orig, self, ...)
    return C.after(runAnim, self, nil, orig(self, ...))
  end)

  -- HIDDEN ITEM SHINE: on the ground pass (Gold draws at window scale s)
  local okH, HiddenItems = C.check("require.hidden_items", require, "src.world.gen2.HiddenItems")
  local function groundShine(self, s)
    if okH and C.on("hidden_shine") and self.map and self.camera then
      C.draw("hidden_shine.gen2", drawShine, HiddenItems, self, s)
    end
  end
  G._groundShine = groundShine
  C.patch(World, "drawGround", function(orig, self, s, ...)
    return C.after(groundShine, self, s, orig(self, s, ...))
  end)

  -- GAMBLE ODDS (LUCKY): a spin that drew no bias draws once more; a card
  -- flip that would lose takes the hand's other card when that one wins
  local okS, Slots = C.check("require.slots", require, "src.ui.gen2.SlotMachine")
  if okS and Slots then
    C.patch(Slots, "initBias", function(orig, current, lucky, random, ...)
      local b = orig(current, lucky, random, ...)
      if C.opt("gamble_odds") == "lucky" and b == Slots.NO_BIAS then
        b = orig(current, lucky, random, ...)
      end
      return b
    end)
  end
  local okF, CardFlip = C.check("require.card_flip", require, "src.ui.gen2.CardFlip")
  if okF and CardFlip then
    C.patch(CardFlip, "flip", function(orig, self, ...)
      if C.opt("gamble_odds") == "lucky" and type(self.deck) == "table" then
        C.try("gamble_odds.card_flip", function()
          local played, which = self.played or 0, self.which or 0
          local here = played * 2 + which + 1
          local there = played * 2 + (1 - which) + 1
          local mine, other = self.deck[here], self.deck[there]
          if mine and other
              and CardFlip.payout(self.cursorX, self.cursorY, mine) == 0
              and CardFlip.payout(self.cursorX, self.cursorY, other) > 0 then
            self.deck[here], self.deck[there] = other, mine
          end
        end)
      end
      return orig(self, ...)
    end)
  end

  -- ---------------------------------------------- always on

  -- SELECT quick switch, on the field party menu only
  C.patch(PartyMenu, "update", function(orig, self, dt)
    local input = self.game and self.game.input
    if input and self.wantsSubmenu and not self.battle and not self.submenu
        and not self.itemResult and not self.softboiledFrom
        and input:wasPressed("select") and #self.party > 1 and not self:isCancel()
        and not K.woobOS() then
      if self.switchFrom then
        self:finishSwitch()
      else
        self:beginSwitch(self.index)
        C.try("sfx.party_select", self.playSfx, self, "Sfx_Read_Text_2")
      end
      return
    end
    return orig(self, dt)
  end)

  -- SHOP BAG COUNT: under the highlighted item, "×N in bag", on the row the
  -- price sits on.  The price is right-aligned in its 7-column field from
  -- column 10, so the line starts under the name (column 2), or one column
  -- left when a long price needs the room; a price too wide for either gets
  -- the bare "×N".
  local okM, MartMenu = C.check("require.mart_menu", require, "src.ui.gen2.MartMenu")
  if okM and MartMenu then
    local Chrome = require("src.ui.gen2.Chrome")
    local PRICE_X = 10
    local TIMES, IN_BAG = "\xc3\x97", " in bag"
    -- drawn every frame the buy list is up: a named function (no closure
    -- per frame) run through C.draw, which logs a failure once
    local function drawBagCount(self)
      local entry = self.entries and self.entries[self.index]
      if not (entry and entry.id) then return end
      local row = self.index - (self.scroll or 0)
      if row < 1 or row > 4 then return end
      local inv = (self.save and self.save.inventory) or {}
      local n = tonumber(inv[entry.id]) or 0
      local digits = tostring(n)
      local count = TIMES .. digits
      -- the price's first printed column
      local priceAt = PRICE_X
      if MartMenu.moneyText and entry.price then
        local spaces = MartMenu.moneyText(entry.price):match("^( *)") or ""
        priceAt = PRICE_X + #spaces
      end
      local len = #digits + 1 + #IN_BAG  -- × is one glyph
      local ty = 4 + (row - 1) * 2 + 1
      if 2 + len <= priceAt - 1 then
        Chrome.print(count .. IN_BAG, 2, ty)
      elseif 1 + len <= priceAt - 1 then
        Chrome.print(count .. IN_BAG, 1, ty)
      else
        Chrome.print(count, 2, ty)
      end
    end
    local function bagCount(self) C.draw("shop_count.gen2", drawBagCount, self) end
    C.patch(MartMenu, "drawBuyList", function(orig, self, ...)
      return C.after(bagCount, self, nil, orig(self, ...))
    end)
  end

  -- BIGGER BAG: the shared Bag with a 999 stack, and a 255-row ITEM pocket
  local Bag = require("src.inventory.Bag")
  local okLoad, Fresh = pcall(function()
    local src = assert(mod:read("lib/bag999.lua"))
    return assert(load(src, "=qol_comp/lib/bag999"))()
  end)
  if okLoad and type(Fresh) == "table" then
    for k, v in pairs(Fresh) do if type(v) == "function" then Bag[k] = v end end
  else
    C.warnOnce("bag999", Fresh)
  end
  mod.events:on("game.ready", function(ev)
    local d = ev and ev.game and ev.game.data
    if d then
      d.constants = d.constants or {}
      if (tonumber(d.constants.bagSize) or 20) < 255 then d.constants.bagSize = 255 end
    end
  end)
end

-- After a heal that skipped its text, face the player away from the nurse.
local OPPOSITE = { up = "down", down = "up", left = "right", right = "left" }

function G.turnPlayerAround(world)
  local player = world and world.player
  if type(player) ~= "table" then return end
  local away = OPPOSITE[player.facing]
  if away then player.facing = away end
end

-- the sparkle, in local pixels around (x, y)
local DARK = { 0.2, 0.2, 0.2 }

function G.drawSparkle(x, y)
  local r = K.sparkleRadius()
  if r then K.drawSparkleAt(x, y, r, 1, DARK) end
end

-- The unfound list for the map on screen, rebuilt at most every 8 frames
-- (and at once on a new map): HiddenItems.unfound walks the map's events
-- and checks a flag for each, which the old shine did every frame.  An
-- item picked up stops sparkling within 8 frames, while its item-found
-- box is still opening.
local shineList, shineDef, shineEvents, shineFrame = nil, nil, nil, -1000

local function unfound(HiddenItems, self)
  local def, events, frame = self.map.def, self.events, V.frame or 0
  if shineList == nil or def ~= shineDef or events ~= shineEvents
      or frame - shineFrame >= 8 or frame < shineFrame then
    shineList = HiddenItems.unfound(def, events) or {}
    shineDef, shineEvents, shineFrame = def, events, frame
  end
  return shineList
end

function drawShine(HiddenItems, self, s)
  local r = K.sparkleRadius()
  if not r then return end
  local list = unfound(HiddenItems, self)
  if #list == 0 then return end
  local scale = tonumber(s) or 1
  local cam = self.camera
  local g = love.graphics
  local cr, cg, cb, ca = g.getColor()
  for i = 1, #list do
    local item = list[i]
    K.drawSparkleAt(math.floor((item.x * 16 + 8 - cam.x) * scale),
      math.floor((item.y * 16 + 8 - cam.y) * scale), r, scale, DARK)
  end
  g.setColor(cr, cg, cb, ca)
end

return G
