-- QoL Comp / gen4: HeartGold and SoulSilver (2.0.0).
--
-- The two games run on an engine of their own: the cartridge's scripts, two
-- screens, a field in 3D.  So every toggle has its seam here, and nothing of the
-- older games' arms is loaded.  The engine's hooks are used where it has one; the
-- rest wraps the engine's own functions (C.patch), and all of it is taken off
-- again when the game is left (C.unpatch), because the next one may start with
-- other mods in the same run of the program.
--
-- What the games already have is left to them: 999 to a stack, the count in the
-- shops, the EXP bar, the ball beside a caught kind and the
-- button that keeps the running shoes on.
--
--   CHOOSE PKMN      the send-out of a battle's opening
--   DECAPITALIZATION the font: Pokemon's names and menu words are all that is in
--                    capitals here
--   EXP SHARE        lib/expshare.lua
--   FAST POKECENTER  the nurse's script (2002)
--   FIELD MOVES      ui.party.submenu and fieldmove.eligibility
--   HM BADGES        the party menu's, the water's and the scripts' Badge checks
--   FORGET HMS       Inventory.locked, and the list in a battle
--   HIDDEN ITEM SHINE  over the field's picture
--   KEEP TMS         teaching takes nothing out of the Bag
--   LOW HP BEEP      battle.low_health_alarm
--   RELEARN MOVES    the game's own relearner, from the party menu
--   REMATCH          world.talk and trainer.party; for the Gym Leaders, every day and
--                    hour is theirs for the Dojo
--   RENAME           the game's own naming screen, from the party menu
--   SAFARI DAYS      what was placed counts as if it had been out the longest
--   SCROLLING        lib/scroll.lua
--   SELECT SWITCH    the party menu, and MOVE POKEMON in the PC
--   VOLTORB FLIP     the level never drops

local V = ...
local C = V.core
local K = V.common
local D = V.decap

local G, A = {}, {}
G.A = A

local function req(name)
  local ok, m = C.check(name, require, name)
  return ok and m or nil
end

-- ------------------------------------------------------------ field moves

-- the moves a machine teaches that work outside a battle, and what the game calls
-- them; the order is the party menu's
local FIELD = { { "FLY", 19 }, { "SURF", 57 }, { "CUT", 15 }, { "STRENGTH", 70 }, { "ROCK_SMASH", 249 },
  { "WATERFALL", 127 }, { "WHIRLPOOL", 250 }, { "ROCK_CLIMB", 431 }, { "FLASH", 148 }, { "DIG", 91 } }

local machine    -- by move: the item that teaches it
local function machineOf(move)
  if not machine then
    machine = {}
    for i, m in ipairs(req("src.core.game4.Machines") or {}) do machine[m] = 327 + i end
  end
  return machine[move]
end

function A.knows(mon, move)
  for _, m in ipairs(not mon.egg and mon.moves or {}) do if m == move then return true end end
  return false
end

local function canLearn(game, mon, move)
  local Inventory, Rules, Forms = req("src.core.game4.Inventory"), req("src.core.game4.battle.Rules"),
    req("src.core.game4.Forms")
  local ok, yes = C.check("field_moves.teach", Inventory.canTeach, game.cart, machineOf(move), mon)
  if ok and yes == true then return true end
  local okL, list = C.check("field_moves.learnset", Rules.learnset, game.cart,
    Forms.index(mon.species, mon.form), 100, 0)
  for _, id in ipairs(okL and list or {}) do if id == move then return true end end
  return false
end

-- may it use a move it doesn't know?  With the TM or HM in the Bag, if it could
-- learn it: the rule of every other game
function A.canBorrow(game, mon, move)
  if mon.egg or A.knows(mon, move) or not machineOf(move) then return false end
  local Inventory = req("src.core.game4.Inventory")
  return (Inventory.count(game.player, machineOf(move)) or 0) > 0 and canLearn(game, mon, move)
end

local function fieldMovesOn()
  return C.on("field_moves") and not K.freeRoamFieldMoves()
end

-- ------------------------------------------------------------ HM BADGES

local EVERY = setmetatable({}, { __index = function() return true end })

-- run fn while the player has every Badge in its eyes
local function withBadges(p, fn, ...)
  if not (K.badgeless() and type(p) == "table") then return fn(...) end
  local own = p.badgeSet
  p.badgeSet = EVERY
  local function done(ok, ...)
    p.badgeSet = own
    if not ok then error((...), 0) end
    return ...
  end
  return done(pcall(fn, ...))
end

-- the scripts of the field moves (src/core/game4/field/MenuMoves.lua): the
-- question at a tree, a rock, the water.  Guards and gates have others.
local MOVE_SCRIPTS = {}
for id = 10000, 10018 do MOVE_SCRIPTS[id] = true end
local CHECK_BADGE, YES_NO = 294, 748

-- ------------------------------------------------------------ helpers

-- the party menu that is up, if one is
local function partyMenu(game)
  local Party = req("src.core.game4.Party")
  local m = game.menu
  if type(m) ~= "table" then return nil end
  if getmetatable(m) ~= Party then m = m.panel end
  return type(m) == "table" and getmetatable(m) == Party and m or nil
end

local function speciesName(game, mon) return game.dialogue:message(237, mon.species) end

-- the Name Rater's own rules: an empty keyboard, and a name left empty or typed
-- as it was changes nothing.  (He won't touch one from another Trainer, and in
-- this toggle's other games neither is that asked.)
function G.rename(game, mon, after)
  if not mon or mon.egg then return end
  game:naming("pokemon", mon, function(name)
    local species = speciesName(game, mon)
    if name and name ~= (mon.nickname or species) then
      mon.nickname = name ~= species and name or nil
      C.try("rename.sync", function() req("src.core.game4.battle.Roster").sync(game.player) end)
    end
    if after then after() end
  end)
end

-- the move relearner's screen over whatever is up, and back
function G.relearn(game, mon, after)
  local Relearner = req("src.core.game4.MoveRelearner")
  if not mon or mon.egg or #Relearner.moves(game.cart, mon) == 0 then return false end
  local menu, panel = game.menu, game.fieldPanel
  game.menu = Relearner.new(game, mon, nil, function()
    game.menu, game.fieldPanel = menu, panel
    if after then after() end
  end)
  game.fieldPanel = true
  return true
end

-- ------------------------------------------------------------ the party menu's rows

local function submenu(next, game, items, mon, ctx)
  local list = next(game, items, mon, ctx)
  if type(list) ~= "table" or type(mon) ~= "table" or mon.egg then return list end
  local out, last = {}, nil
  for i, row in ipairs(list) do
    out[i] = row
    if type(row) == "table" and row.move then last = i end
  end
  local function quitAt()
    for i = #out, 1, -1 do if out[i].action == "CANCEL" then return i end end
    return #out + 1
  end
  if fieldMovesOn() then
    local MenuMoves, Records = req("src.core.game4.field.MenuMoves"), req("src.mods.DSRecords")
    -- after the moves it knows, or else at the end of the list
    local first = last and last + 1 or quitAt()
    local at = first
    -- (the menu holds sixteen and CANCEL; with more it leaves out every addition)
    local room = 16 - (#out - 1) - (C.on("rename") and 1 or 0) - (C.on("relearn_moves") and 1 or 0)
    for _, row in ipairs(FIELD) do
      local move = row[2]
      local field = MenuMoves.field(move)
      if at - first < room and field and A.canBorrow(game, mon, move) and not MenuMoves.refusal(game, field) then
        table.insert(out, at, { label = game.dialogue:message(750, move) or row[1],
          move = Records.id(move, "move", 4, game.data) })
        at = at + 1
      end
    end
  end
  local function refresh()
    local menu = partyMenu(game)
    if menu then menu:refresh() end
  end
  if C.on("rename") then
    table.insert(out, quitAt(), { label = K.rowLabel(game, "RENAME"), onSelect = function(record, g)
      C.try("rename", G.rename, g or game, record or mon, refresh)
    end })
  end
  -- (the words for "nothing to relearn" are the game's menu's: on WoobOS's list the
  -- row is simply not there then)
  local function nothing()
    return K.woobScreen(game) and #req("src.core.game4.MoveRelearner").moves(game.cart, mon) == 0
  end
  if C.on("relearn_moves") and not nothing() then
    table.insert(out, quitAt(), { label = K.rowLabel(game, "RELEARN"), onSelect = function(record, g)
      g = g or game
      record = record or mon
      if C.try("relearn", G.relearn, g, record, refresh) == false then
        local menu = partyMenu(g)
        if menu then
          menu.notice = (record.nickname or speciesName(g, record)) .. " has no move\nto relearn."
        end
      end
    end })
  end
  return out
end

-- ------------------------------------------------------------ FORGET HMS

local HMS = { [15] = true, [19] = true, [57] = true, [70] = true, [127] = true, [249] = true, [250] = true, [431] = true }

local function installForget()
  local Inventory, Panels = req("src.core.game4.Inventory"), req("src.core.game4.battle.PanelInput")
  C.patch(Inventory, "locked", function(orig, move)
    if C.on("forget_hms") then return false end
    return orig(move)
  end)
  -- (putting one in its place, and the list in a battle, ask tables of their own)
  local Roster = req("src.core.game4.battle.Roster")
  C.patch(Roster, "replace", function(orig, cart, record, index, id)
    local old = record.moves[index]
    if not (HMS[old] and C.on("forget_hms")) then return orig(cart, record, index, id) end
    record.moves[index] = 0
    if not orig(cart, record, index, id) then
      record.moves[index] = old
      return false
    end
    record.pp[tostring(old)] = nil
    if record.ppUps then record.ppUps[tostring(old)] = nil end
    return true
  end)
  C.patch(Panels, "_select", function(orig, self, ...)
    if self.page == "forget" and self.cursor == 1 and C.on("forget_hms") then
      local move = self.forget <= 4 and self.mon and self.mon.moves[self.forget] or self.newMove
      if move and HMS[move.id] then return self.onClose(self.forget <= 4 and self.forget or nil) end
    end
    return orig(self, ...)
  end)
end

-- ------------------------------------------------------------ KEEP TMS

local function installTms()
  local Inventory = req("src.core.game4.Inventory")
  local teaching    -- the TM being taught: only that one, only for that call
  C.patch(Inventory, "use", function(orig, p, id, ...)
    if not (C.on("keep_tms") and Inventory.move(id)) then
      return C.with(function(ok)
        if ok and V.repel and V.repel.used then V.repel.used(id) end
      end, orig(p, id, ...))
    end
    teaching = id
    local function done(ok, ...)
      teaching = nil
      if not ok then error((...), 0) end
      return ...
    end
    return done(pcall(orig, p, id, ...))
  end)
  C.patch(Inventory, "remove", function(orig, p, id, n)
    if teaching and id == teaching then return true end
    return orig(p, id, n)
  end)
end

-- ------------------------------------------------------------ the scripts: the nurse,
-- the Badge checks, the nickname questions

local NURSE, POKERUS = 2002, 10

function G.asksNickname(text)
  text = type(text) == "string" and text:gsub("\4.", ""):gsub("%s+", " ") or ""
  return (text:find("a nickname to ", 1, true) or text:find("like to nickname ", 1, true)) ~= nil
end

local function installScripts()
  local Script, Commands = req("src.core.game4.field.Script"), req("src.core.game4.field.Commands")

  --   FAST  the greeting is shown, and nothing else: reading it is the answer
  --   NOW   no text at all
  -- The Balls on the machine, her bow and the healing are the script's own.  What
  -- she has to say about the Pokerus, once, is always said.
  C.patch(Script, "execute", function(orig, self, id, ...)
    local mode = id == NURSE and K.nurseMode()
    if mode ~= "fast" and mode ~= "now" then return orig(self, id, ...) end
    self.qolNurse = { mode = mode }
    return C.after(function()
      self.qolNurse = nil
      self.p.dir = "down"
    end, nil, nil, orig(self, id, ...))
  end)
  C.patch(Script, "message", function(orig, self, bank, index, ...)
    local s = self.qolNurse
    if s and index ~= POKERUS then
      if s.mode == "now" or s.greeted then return self:flush() end
      s.greeted = true
    end
    return orig(self, bank, index, ...)
  end)

  C.patch(Commands, "run", function(orig, s, op, bank, a, b, ...)
    if op == CHECK_BADGE and K.badgeless() and s.game.events and MOVE_SCRIPTS[s.game.events.id] then
      return s:set(b, true)
    elseif op == YES_NO then
      if s.qolNurse then
        s:flush()
        return s:set(a, 0)
      elseif C.on("rename") and G.asksNickname(s.pending) then
        s.pending = nil
        return s:set(a, 1)
      end
    end
    return orig(s, op, bank, a, b, ...)
  end)

  -- (an Egg hatches on a screen of its own, which asks for itself)
  local Hatch = req("src.core.game4.field.Hatch")
  C.patch(Hatch, "update", function(orig, self, ...)
    return C.after(function()
      if not C.on("rename") then return end
      if G.asksNickname(self.text) then self.text, self.shown = "", 0 end
      if self.choice and not self.pressed then self.choice, self.pressed = 2, self.tick end
    end, nil, nil, orig(self, ...))
  end)

  -- a Badge for the water's edge, the party menu and the town map
  local MenuMoves, Travel = req("src.core.game4.field.MenuMoves"), req("src.core.game4.field.Travel")
  C.patch(MenuMoves, "refusal", function(orig, game, field)
    return withBadges(game.player, orig, game, field)
  end)
  C.patch(Travel, "boards", function(orig, world, p) return withBadges(p, orig, world, p) end)
end

-- ------------------------------------------------------------ CHOOSE PKMN
--
-- The opponent is out and the game is about to say "Go!": the list comes up, and the
-- one that is picked takes the first one's place before anything was sent.  It is no
-- switch: nobody left, the order of the party stays, and only the one that came out
-- counts as having fought.

local function leads(battle)
  local Roster = req("src.core.game4.battle.Roster")
  local n = 0
  for _, mon in ipairs(battle.player.party or {}) do if Roster.eligible(mon) then n = n + 1 end end
  return n >= 2
end

local function mayChoose(battle)
  return not (battle.double or battle.partner or battle.frontier or battle.duel or battle.tutorialMode
    or battle.safari or battle.contest or battle.losable and not battle.trainer
    or battle.kind ~= nil and battle.kind ~= "wild" and battle.kind ~= "trainer"
    or battle.tape and battle.tape.playing)
    and K.chooseWanted(battle.trainer and "trainer" or "wild") and leads(battle)
end

local function installLead()
  local Battle, Animation = req("src.core.game4.battle.Encounter"), req("src.core.game4.battle.Animation")
  local Panels, Roster = req("src.core.game4.battle.Panels"), req("src.core.game4.battle.Roster")

  local function sendFirst(battle, index)
    local held = battle.qolLead
    battle.qolLead, battle.qolChosen, battle.panel, battle.replaceSlot = nil, true, nil, nil
    if index ~= battle.active then
      local mon = Roster.mon(battle.cart, battle.player.party[index])
      mon.side = battle.sides[1]
      battle:put(1, 1, mon, index)
      battle.participants = { [index] = true }
    end
    battle.asking = nil
    battle:_display(battle:_text(979, battle.ally.name, "Go! " .. battle.ally.name .. "!"), held.resume)
    Animation.send(battle, battle.ally)
  end

  C.patch(Battle, "_display", function(orig, self, message, resume, ...)
    if not self.qolChosen and self.animated and self.turns == 0 and not self.qolLead
        and message == self:_text(979, self.ally.name, "Go! " .. self.ally.name .. "!") then
      self.qolChosen = true
      local ok, may = C.check("choose_pkmn.may", mayChoose, self)
      if ok and may then
        self.qolLead = { resume = resume }
        return
      end
    end
    return orig(self, message, resume, ...)
  end)
  C.patch(Animation, "send", function(orig, battle, mon, ...)
    local held = battle.qolLead
    if held and not held.asked and mon == battle.ally then
      held.asked = true
      battle:_ask()
      battle.panel = Panels.new(battle.cart, battle.player, "forced", nil, battle)
      -- (WoobOS shows a list of its own over this one, and a list that must be answered
      -- has no B there.  This one may go without: the first one is sent)
      if K.woobOS() then
        battle.panel.forced, battle.panel.onClose = nil, function() sendFirst(battle, battle.active) end
      end
      return
    end
    return orig(battle, mon, ...)
  end)
  C.patch(Battle, "switch", function(orig, self, index, ...)
    if not self.qolLead then return orig(self, index, ...) end
    if not Roster.eligible(self.player.party[index]) then return false end
    sendFirst(self, index)
    return true
  end)
  -- B, as in the other games: the first one goes, after all
  C.patch(Panels, "keypressed", function(orig, self, key, ...)
    local battle = self.battle
    if (key == "x" or key == "escape" or key == "backspace") and self.page == "party" and not self.notice
        and battle and battle.qolLead and battle.panel == self then
      return sendFirst(battle, battle.active)
    end
    return orig(self, key, ...)
  end)
  -- (the one in front is not in the field yet: it can be picked as well)
  C.patch(Battle, "isActiveSlot", function(orig, self, ...)
    if self.qolLead then return false end
    return orig(self, ...)
  end)
end

-- ------------------------------------------------------------ REMATCH

local function partyLevels(p)
  local out = {}
  for _, mon in ipairs(p.party or {}) do if not mon.egg then out[#out + 1] = mon.level end end
  return out
end

-- the strongest Pokemon of the next Gym Leader: Johto's eight, Lance, Kanto's eight
K.STORY_LEVELS.ds = { 13, 17, 19, 25, 31, 35, 36, 41, 50, 53, 54, 54, 55, 56, 58, 60, 62 }

local function badgeCount(p)
  local n = 0
  for id = 0, 15 do if p.badgeSet and p.badgeSet[tostring(id)] then n = n + 1 end end
  return n
end

function A.scaleTrainerParty(party, pending)
  local Stats = req("src.core.game4.battle.Stats")
  local levels = {}
  for i, mon in ipairs(party) do levels[i] = mon.level end
  for i, level in ipairs(K.scaleLevels(levels, pending.anchor)) do
    local mon = party[i]
    mon.level = level
    Stats.count(pending.game.cart, mon, mon.iv, nil, (mon.pid or 0) % 25)
    mon.hp = mon.maxHp
  end
  return party
end

local STANDING = { up = "down", down = "up", left = "right", right = "left" }

local function installRematch(mod)
  mod.hooks:wrap("world.talk", function(next, game, npc)
    local mode = C.opt("rematch")
    local p = game and game.player
    if (mode ~= "normal" and mode ~= "training") or type(npc) ~= "table" or not npc.trainer or npc.trainer == 0
        or not (p and p.trainers and p.trainers[tostring(npc.trainer)]) or game.events.thread then
      return next(game, npc)
    end
    -- one that called for a rematch on the Pokegear has a better team ready, and two
    -- at once need two to fight them
    local Calls, Trainer = req("src.core.game4.Calls"), req("src.core.game4.battle.Trainer")
    local entry = Calls.trainer(game.cart, npc.trainer)
    if entry and Calls.seeking(p, entry.id) or Trainer.isDouble(game.cart, npc.trainer)
        and req("src.core.game4.battle.Roster").eligibleCount(p) < 2 then
      return next(game, npc)
    end
    local yes
    npc.dir = STANDING[p.dir] or npc.dir
    game.events:play(npc, function()
      yes = coroutine.yield("text", "Would you like a rematch?", true)
      if not yes then return end
      if mode == "training" then
        K.pendingRematch = { training = true, game = game,
          anchor = K.trainingAnchor(K.STORY_LEVELS.ds, badgeCount(p), partyLevels(p)) }
      end
      local result = coroutine.yield("trainer", npc.trainer)
      K.pendingRematch = nil
      -- a lost one ends where every lost battle does
      if result == "lost" then game:whiteOut() end
    end, function()
      K.pendingRematch = nil
      if not yes then next(game, npc) end
    end)
  end)
  mod.hooks:wrap("trainer.party", function(next, class, id, party)
    local out = next(class, id, party)
    local pending = K.pendingRematch
    if not (pending and pending.training) or type(out) ~= "table" then return out end
    K.pendingRematch = nil
    local ok, scaled = C.check("rematch.scale", A.scaleTrainerParty, out, pending)
    return ok and scaled or out
  end)
end

-- ------------------------------------------------------------ HIDDEN ITEM SHINE

local DARK = { 0.2, 0.2, 0.2 }

local function installShine()
  local Scene, Maps = req("src.core.game4.Scene"), req("src.core.game4.Maps")
  local function shine(scene)
    local game = scene.game
    if scene.photo or not (game and game.events and game.player and game.world) then return end
    local r = K.sparkleRadius()
    if not r then return end
    local p = game.player
    local data = game.events:mapData(p.map)
    local camera = Maps.cameras[game.world:camera(p.map)]
    local unit = camera and camera.fov and 96 * camera.inv / math.tan(camera.fov * math.pi / 32768) or 1
    for _, ev in ipairs(data and data.background or {}) do
      if ev.kind == 2 and not p.flags[tostring(ev.id - 7200)]
          and math.abs(ev.x - p.x) < 24 and math.abs(ev.z - p.z) < 24 then
        local y = game.world:height(p.map, ev.x, ev.z, p.y)
        local x, v, size = scene:project(ev.x * 16 + 8, y, ev.z * 16 + 8)
        if x then
          local s = math.max(1, math.floor(size / unit + 0.5))
          K.drawSparkleAt(math.floor(x), math.floor(v), r, s, DARK)
        end
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  C.patch(Scene, "overlay", function(orig, self, ...)
    return C.after(function()
      if C.on("hidden_shine") then C.draw("hidden_shine.gen4", shine, self) end
    end, nil, nil, orig(self, ...))
  end)
end

-- ------------------------------------------------------------ DECAPITALIZATION
--
-- Only Pokemon's names and the words of menus are in capitals in these games.  The
-- font is the one place all of it goes through: drawn, measured and wrapped as the
-- same text, a word keeps its number of letters.  (Color marks, "\4" and a digit,
-- and places on a line, "\1" and a byte, are no letters.)

function G.decap(text)
  if type(text) ~= "string" or not text:find("%u%u") then return text end
  if not text:find("[\1\4]") then return D.cached(text) end
  return (text:gsub("([\1\4]?.?)([^\1\4]*)", function(mark, part)
    if mark:sub(1, 1) ~= "\1" and mark:sub(1, 1) ~= "\4" then return D.cached(mark .. part) end
    return mark .. D.cached(part)
  end))
end

local function installDecap()
  local Font = req("src.core.game4.Font")
  for _, name in ipairs({ "draw", "width", "wrap" }) do
    C.togglePatch(Font, name, "decap", function(orig, self, text, ...) return orig(self, G.decap(text), ...) end)
  end
end

-- ------------------------------------------------------------ SELECT SWITCH

local function installSelect()
  local Party, PC = req("src.core.game4.Party"), req("src.core.game4.field.PC")
  C.patch(Party, "keypressed", function(orig, self, key)
    if key == "select" and C.on("select_switch") and not (self.bag or self.errand or self.summary or self.notice
        or self.buttons or self.healer or self.pour or self.slide or self.onTarget) then
      if self.switching then return orig(self, "z") end
      local Sound = req("src.core.game4.field.Sound")
      if self.mons[2] and self.mons[self.cursor] then
        self.switching = self.cursor
        Sound.effect(self, Sound.select)
      end
      return
    end
    return orig(self, key)
  end)

  -- MOVE POKEMON in the PC: SELECT takes the one under the hand along at once, and
  -- puts it down again.  It is A and the first row of the menu, MOVE, in one.
  local function movable(self)
    return self.mode == 2 and C.on("select_switch")
  end
  C.patch(PC, "keypressed", function(orig, self, key)
    if (key == "select" or key == "tab") and movable(self) and not self.detail then key = "qol_select" end
    return orig(self, key)
  end)
  C.patch(PC, "poll", function(orig, self)
    if self.qolNext then
      self.qolNext = nil
      coroutine.yield()
      if self:menuOpen() then return "z" end
      return nil
    end
    local key, x, y = orig(self)
    if key ~= "qol_select" then return key, x, y end
    local at = self.at
    if type(at) ~= "number" or self:menuOpen() then return nil end
    if self.carry then return "z" end
    local Grid, Storage = req("src.core.game4.boxes.Grid"), req("src.core.game4.boxes.Storage")
    if self.layout == Grid.tray then
      -- the Box and the party side by side: A already takes one along there
      if at < 36 and self.store:at(at) then return "z" end
    else
      local place = self.layout == Grid.party and at <= 5 and at + Storage.party
        or self.layout == Grid.move and at < Storage.party and at
      if place and self.store:at(place) then
        self.qolNext = true
        return "z"
      end
    end
    -- nobody there: what SELECT does with one screen
    if not self:dual() then self.view = 3 - self.view end
    return nil
  end)
end

-- ------------------------------------------------------------ only in these games

local LEADER = 12    -- the kind of contact the Gym Leaders are

local function installOwn()
  -- REMATCH, for the Gym Leaders: they say yes at one hour of one day of the week.  The hour of
  -- the call is theirs now.
  local Calls = req("src.core.game4.Calls")
  C.patch(Calls, "new", function(orig, ...)
    local call = orig(...)
    if K.rematchOn() and type(call) == "table" and call.entry and call.entry.type == LEADER then
      call.entry = setmetatable({ day = call.day, time = call.time }, { __index = call.entry })
    end
    return call
  end)

  -- SAFARI DAYS: an object brings its Pokemon little by little, over 250 days.  The
  -- save keeps the real days; only what is asked of them is answered as at the end.
  local Zone = req("src.core.game4.safari.Zone")
  local LONGEST = setmetatable({}, { __index = function() return 255 end })
  C.patch(Zone, "strength", function(orig, cart, state, place, own, ...)
    if C.on("safari_days") and own ~= false then
      state = setmetatable({ levels = LONGEST }, { __index = state })
    end
    return orig(cart, state, place, own, ...)
  end)

  -- VOLTORB FLIP: the level reached stays, whatever becomes of a round, until the
  -- game is put away
  local Board = req("src.core.game4.voltorb.Board")
  C.patch(Board, "next", function(orig, self, ...)
    local level = orig(self, ...)
    if C.on("voltorb_flip") and self.qolLevel and self.qolLevel > level then level = self.qolLevel end
    self.qolLevel = level
    return level
  end)
end

-- ------------------------------------------------------------ SCROLLING: which menu is up
--
-- The summary, the Pokedex, the PC and a few more repeat a held direction by
-- themselves, and the maps move as long as one is held.  The rest are lists.

local OWN = { "GearMap", "FlyMap", "VoltorbFlip", "AlphPuzzle", "DressUp", "Signature", "Radio", "BallCapsuleEditor",
  "field.Geonet", "pokeathlon.Ui" }

local function ownHold(screen)
  if type(screen) ~= "table" then return true end
  if type(screen.flow) == "thread" or screen.map or screen.radio then return true end
  local meta = getmetatable(screen)
  for _, name in ipairs(OWN) do
    -- (only what the game itself has loaded: what isn't loaded isn't up)
    if meta and package.loaded["src.core.game4." .. name] == meta then return true end
  end
  return false
end

local BATTLE = { bag = true, party = true, pocket = true }

function A.menuContext(game)
  local battle = game.battle
  if battle then
    local panel = battle.panel
    return type(panel) == "table" and BATTLE[panel.page] == true
  end
  if game.pc or game.title or game.dialog or game.choice or game.namingScreen then return false end
  if game.list then return #(game.list.items or {}) > 2 end
  local menu = game.menu
  if type(menu) ~= "table" then return false end
  if menu.recomp then
    local page = menu.recomp:top()
    return type(page) == "table" and not page.capture and not (type(page.labels) == "table" and #page.labels == 2)
  end
  if menu.saving then return false end
  local screen = menu.panel or menu
  if type(screen.bag) == "table" then screen = screen.bag end
  if type(screen.summary) == "table" then screen = screen.summary end
  return not ownHold(screen)
end

-- ------------------------------------------------------------ install

function G.install(mod)
  K.arm = A
  mod.hooks:wrap("battle.low_health_alarm", K.lowHp)
  mod.hooks:wrap("ui.party.submenu", function(next, game, items, mon, ctx)
    local ok, out = C.check("ui.party.submenu", submenu, next, game, items, mon, ctx)
    return ok and out or items
  end)
  mod.hooks:wrap("fieldmove.eligibility", function(next, move, ctx)
    local mon = next(move, ctx)
    local game = V.game
    if mon or not fieldMovesOn() or not (game and game.player) then return mon end
    for _, one in ipairs(game.player.party or {}) do
      local ok, may = C.check("fieldmove.eligibility", A.canBorrow, game, one, move)
      if ok and may then return one end
    end
  end)
  -- RENAME's other half: no question when one is caught, and one that was given
  -- keeps its kind's name (the scripts' questions are answered above)
  mod.hooks:wrap("catch.nickname", function(next, mon, ctx)
    local answer = next(mon, ctx)
    if not C.on("rename") or type(answer) == "string" then return answer end
    return false
  end)
  C.try("install.scripts", installScripts)
  C.try("install.forget_hms", installForget)
  C.try("install.keep_tms", installTms)
  C.try("install.choose_pkmn", installLead)
  C.try("install.rematch", installRematch, mod)
  C.try("install.hidden_shine", installShine)
  C.try("install.decap", installDecap)
  C.try("install.select_switch", installSelect)
  C.try("install.own", installOwn)
  C.refresh()
  mod.events:on("session.ending", function() C.unpatch() end)
end

return G
