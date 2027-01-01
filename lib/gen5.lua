-- QoL Comp / gen5: Black and White (2.0.0).
--
-- Like lib/gen4.lua: an engine of their own, a seam of its own for every toggle,
-- and all of it is taken off again when the game is left.  What a script says and
-- asks runs in a coroutine (Game5:event, :say, :ask), which makes most of this short.
--
-- What the games already have is left to them: TMs that last, HMs without a Badge,
-- the running shoes, 999 to a stack, the EXP bar, the ball beside a caught kind, the
-- count in the shops, and SELECT in the PC.
--
--   CHOOSE PKMN      when the opponent is out (battle/Rules.enter), before "Go!"
--   CITY STAYS       the day's change in Black City and White Forest
--   DECAPITALIZATION the font: menu words, and the names of moves and items there
--   EXP SHARE        lib/expshare.lua
--   FAST POKECENTER  the nurse (Services.interact)
--   FIELD MOVES      ui.party.submenu and fieldmove.eligibility
--   FORGET HMS       Progression.hidden
--   HIDDEN ITEM SHINE  over the field's picture
--   L is A           lib/lbutton.lua
--   LOW HP BEEP      battle.low_health_alarm
--   RELEARN MOVES    the game's own reminder, from the party menu
--   REMATCH          world.talk and trainer.party, Gym Leaders included
--   RENAME           the game's own naming screen, from the party menu
--   REPEL PROMPT     lib/repel.lua
--   SCROLLING        lib/scroll.lua
--   SEASON           before the game looks at its calendar (Services.visit)
--   SELECT SWITCH    the party menu
--   TOGGLE RUN       a B that stays down for Game5:walk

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

local function game5() return req("src.core.Game5") end

-- ------------------------------------------------------------ field moves

-- what a machine teaches that works outside a battle, in the order of the menu
local FIELD = { 19, 57, 15, 70, 127, 291, 91, 148 }

local machines
local function machineOf(cart, move)
  if not machines then
    machines = {}
    local Inventory = req("src.core.game5.Inventory")
    for id = 328, 425 do
      local info = Inventory.info(cart, id)
      if info and info.machine then machines[info.machine] = { id = id, bit = info.bit } end
    end
    for id = 618, 620 do
      local info = Inventory.info(cart, id)
      if info and info.machine then machines[info.machine] = { id = id, bit = info.bit } end
    end
  end
  return machines[move]
end

local function knows(mon, move)
  for _, m in ipairs(mon.moves or {}) do if m.id == move then return true end end
  return false
end

local function canLearn(game, mon, machine, move)
  local Inventory = req("src.core.game5.Inventory")
  local ok, yes = C.check("field_moves.teach", Inventory.learns, game.cart, mon.id, machine.id)
  if ok and yes == true then return true end
  for _, row in ipairs(game.battle.data:personal(mon.id, mon.form).learn or {}) do
    if row.id == move then return true end
  end
  return false
end

function A.canBorrow(game, mon, move)
  if mon.egg or knows(mon, move) then return false end
  local machine = machineOf(game.cart, move)
  if not machine then return false end
  return (req("src.core.game5.Inventory").count(game.player, machine.id) or 0) > 0
    and canLearn(game, mon, machine, move)
end

local function fieldMovesOn()
  return C.on("field_moves") and not K.freeRoamFieldMoves()
end

-- would it work right here?  The questions are the ones Moves.use asks
local function worksHere(game, move)
  local Services, p = req("src.core.game5.Services"), game.player
  local zone = game.field:zone(p.map)
  if not zone then return false end
  if move == 19 then return zone.fly and true or false
  elseif move == 91 then return Services.exit(game) ~= nil
  elseif move == 148 then
    local Dark = req("src.core.game5.field.Dark")
    return Dark.uses(game.field, p) and not Dark.lit(p)
  end
  return Services.faces(game) == move
end

-- ------------------------------------------------------------ the party menu's rows

-- the picture of the party stays while the screen goes dark, and then whatever `fn`
-- shows is the field's.  Afterwards the party is back.
local function away(game, fn)
  local Services, Scenes = req("src.core.game5.menu.Services"), req("src.core.game5.Scenes")
  Services.fade(game, function() Scenes.cover(game, "services", 6) end)
  Scenes.reveal(game, 6)
  fn()
  return req("src.core.game5.menu.Member").open(game)
end

-- With WoobOS its own list is up instead, and the game's event waits under it.
-- WoobOS plays a screen of the game's in that event, its list out of the way, and
-- shows the list again afterwards.  It hands that out with its exports; should it
-- stop, the row says so and does nothing.
local function overWoobOS(game, fn)
  local found = C.check("find.woob_os", V.mod.find, "woob_os") and V.mod.find("woob_os")
  local parts = type(found) == "table" and type(found.exports) == "table" and found.exports._test
  local menus = type(parts) == "table" and parts.menus
  if type(menus) ~= "table" or type(menus.outside) ~= "function" then
    C.warnOnce("woob_os.outside", "WoobOS has no way in for a screen of the game")
    return
  end
  local Scenes = req("src.core.game5.Scenes")
  menus.outside(function(g)
    Scenes.cover(g, "field", 6)
    fn(g)
    Scenes.reveal(g, 6)
  end, function() end)
end

local function open(game, fn)
  if K.woobScreen(game) then return overWoobOS(game, fn) end
  return away(game, fn)
end

function G.rename(game, mon)
  local name = req("src.core.game5.Story").nickname(game, mon)
  local species = game.battle.data:personal(mon.id, mon.form).name
  if name and name ~= (mon.nickname or species) then
    mon.nickname = name ~= species and name or nil
  end
end

-- every move of its list up to its level that it doesn't know, the latest first
function G.forgotten(game, mon)
  local seen, out = {}, {}
  for _, m in ipairs(mon.moves) do seen[m.id] = true end
  local learn = game.battle.data:personal(mon.id, mon.form).learn or {}
  for i = #learn, 1, -1 do
    local row = learn[i]
    if row.level <= mon.level and not seen[row.id] then
      seen[row.id] = true
      out[#out + 1] = row.id
    end
  end
  return out
end

local function submenu(next, game, items, mon, ctx)
  local list = next(game, items, mon, ctx)
  if type(list) ~= "table" or type(mon) ~= "table" or mon.egg then return list end
  local out, at = {}, 1
  for i, row in ipairs(list) do
    out[i] = row
    if type(row) == "table" and row.move then at = i + 1 end
  end
  if fieldMovesOn() then
    for _, move in ipairs(FIELD) do
      if A.canBorrow(game, mon, move) and worksHere(game, move) then
        table.insert(out, at, { label = game.battle:move(move).name,
          move = req("src.mods.DSRecords").id(move, "move", 5, game.data) })
        at = at + 1
      end
    end
  end
  if C.on("rename") then
    out[#out + 1] = { label = K.rowLabel(game, "RENAME"), onSelect = function(record, g)
      g, record = g or game, record or mon
      return open(g, function() G.rename(g, record) end)
    end }
  end
  if C.on("relearn_moves") then
    out[#out + 1] = { label = K.rowLabel(game, "RELEARN"), onSelect = function(record, g)
      g, record = g or game, record or mon
      return open(g, function()
        local ids = G.forgotten(g, record)
        if #ids == 0 then return g:say(g.battle:label(record) .. " has no move to relearn.") end
        req("src.core.game5.menu.Reminder").run(g, record, ids)
        req("src.core.game5.Scenes").reveal(g, 6)
      end)
    end }
  end
  return out
end

-- ------------------------------------------------------------ the nurse

local NURSE = 2100

--   FAST  the greeting is shown, and nothing else: reading it is the answer
--   NOW   no text at all
-- What she has to say about the Pokerus, once, is always said.  The player turns
-- around afterwards.
local function installNurse()
  local Services = req("src.core.game5.Services")
  C.patch(Services, "interact", function(orig, g, kind, x, y, ...)
    local mode = K.nurseMode()
    if mode ~= "fast" and mode ~= "now" or not (x and y and g.field.attribute) then return orig(g, kind, x, y, ...) end
    local p = g.player
    local dx, dy = x - p.x, y - p.y
    local obj = math.abs(dx) + math.abs(dy) == 1 and g.field:objectAt(p, x, y)
      or g.field:attribute(p, x, y) == 212 and g.field:objectAt(p, x + dx, y + dy)
    if not (obj and obj.script == NURSE) then return orig(g, kind, x, y, ...) end
    local function line(id)
      return (g.text:get(346, id, true):gsub("{be01:0}\n?", "\f"):gsub("{be00:0}\n?", "\n"):gsub("\f$", ""))
    end
    if mode == "fast" then g:say(line(0):match("^([^\f]*)")) end
    Services.heal(g)
    if not p.flags[0x65] and req("src.core.game5.Pokerus").inParty(p.party) then
      p.flags[0x65] = true
      g:say(line(12))
    end
    if p.dir == "up" then p.dir = "down" end
    return true
  end)
end

-- ------------------------------------------------------------ CHOOSE PKMN

local KINDS = { wild = "wild", trainer = "trainer", bianca = "trainer", cheren = "trainer" }

local function mayChoose(b)
  if not KINDS[b.kind] or b.format ~= 0 or b.partner or b.facility or b.tape or b.duel or b.judge
      or b.turn ~= 1 or not K.chooseWanted(KINDS[b.kind]) then return false end
  local fit = 0
  for _, mon in ipairs(b.p.party) do if mon.hp > 0 and not mon.egg then fit = fit + 1 end end
  return fit >= 2
end

local function installLead()
  local Rules, Party = req("src.core.game5.battle.Rules"), req("src.core.game5.battle.BattleParty")
  -- The opponent is out and nobody has said "Go!": this runs inside the battle's own
  -- coroutine, so it can simply ask.
  local function ask(b)
    local index
    for i, mon in ipairs(b.p.party) do if mon == b.hero then index = i end end
    b.qolLead = true
    -- (nobody of ours is on the field yet)
    local first, fallen = b.hero, b.fallen[b.hero]
    b.fallen[first] = true
    b.mode, b.count, b.cursor, b.elapsed = "party", #b.p.party, index or 1, 0
    Party.open(b, "party")
    local pick = coroutine.yield()
    b.qolLead = nil
    b.fallen[first] = fallen
    local mon = pick and b.p.party[pick]
    if not mon or mon == b.hero or mon.hp <= 0 or mon.egg then return end
    b.stages[b.hero] = nil
    b.hero = mon
    b.stages[mon] = {}
    b.used = { [mon] = true }
  end
  C.patch(Rules, "enter", function(orig, b, mon, ...)
    if mon == b.foe and b.qolAsked ~= b.script then
      b.qolAsked = b.script
      local ok, may = C.check("choose_pkmn.may", mayChoose, b)
      if ok and may then ask(b) end
    end
    return orig(b, mon, ...)
  end)
  local Formation = req("src.core.game5.battle.Formation")
  C.patch(Formation, "prompt", function(orig, b, ...)
    if b.qolLead then return "Which Pok\195\169mon will you send out?" end
    return orig(b, ...)
  end)
  -- the one in front isn't in battle yet, so it can be picked as well
  C.patch(Party, "refused", function(orig, b, index, ...)
    if b.qolLead and index <= 6 then
      local mon = b.p.party[index]
      if mon and mon == b.hero and mon.hp > 0 then return nil end
    end
    return orig(b, index, ...)
  end)
end

-- ------------------------------------------------------------ REMATCH

K.STORY_LEVELS.unova = { 14, 20, 23, 27, 31, 35, 39, 43, 54 }

-- The Gym Leaders have no trainer number on them, only a script: by zone, the
-- script of the one who stands there, and the number of the battle it starts.  In
-- Opelucid it is one leader in Black and another in White.
local LEADERS = {
  [7] = { badge = 1, [3] = 11, [4] = 13, [5] = 12 },
  [19] = { badge = 2, [2] = 21 },
  [29] = { badge = 3, [20] = 22 },
  [63] = { badge = 4, [1] = 23 },
  [97] = { badge = 5, [1] = 24 },
  [108] = { badge = 6, [5] = 25 },
  [114] = { badge = 7, [1] = 131 },
  [121] = { badge = 8, [1] = { black = 133, white = 132 } },
}

function G.opponent(game, target)
  local p = game.player
  local Trainers = req("src.core.game5.script.Trainers")
  if type(target.script) ~= "number" then return nil end
  local id = target.trainer and Trainers.number(target)
  if id then return p.defeatedTrainers and p.defeatedTrainers[id] and id or nil end
  local zone = game.field:zone(p.map)
  local gym = zone and LEADERS[zone.id]
  local leader = gym and p.badges and p.badges[gym.badge] and gym[target.script]
  if type(leader) == "table" then leader = leader[game.version] end
  return leader or nil
end

local function badgeCount(p)
  local n = 0
  for i = 1, 8 do if p.badges and p.badges[i] then n = n + 1 end end
  return n
end

local function partyLevels(p)
  local out = {}
  for _, mon in ipairs(p.party or {}) do if not mon.egg then out[#out + 1] = mon.level end end
  return out
end

function A.scaleTrainerParty(party, pending)
  local levels = {}
  for i, mon in ipairs(party) do levels[i] = mon.level end
  for i, level in ipairs(K.scaleLevels(levels, pending.anchor)) do
    local mon = party[i]
    mon.level = level
    mon.maxHp = pending.game.battle.data:stat(mon, 1)
    mon.hp = mon.maxHp
  end
  return party
end

local function installRematch(mod)
  mod.hooks:wrap("world.talk", function(next, game, target)
    local p = game and game.player
    local id
    if K.rematchOn() and p and type(target) == "table" and not game.script then
      local ok, found = C.check("rematch.who", G.opponent, game, target)
      id = ok and found or nil
    end
    if not id then return next(game, target) end
    local data = game.battle.data:trainer(id)
    local fit = 0
    for _, mon in ipairs(p.party) do if mon.hp > 0 and not mon.egg then fit = fit + 1 end end
    if data.format ~= 0 and fit < 2 then return next(game, target) end
    game:event(function(g)
      if not g:ask("Would you like a rematch?") then
        g.afterEvent = function() next(game, target) end
        return
      end
      if C.opt("rematch") == "training" then
        K.pendingRematch = { training = true, game = g,
          anchor = K.trainingAnchor(K.STORY_LEVELS.unova, badgeCount(p), partyLevels(p)) }
      end
      local result = g:fight("trainer", { trainerId = id })
      K.pendingRematch = nil
      if result == "lose" then req("src.core.game5.Story").blackout(g) end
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

-- ------------------------------------------------------------ SEASON and CITY STAYS

local SEASONS = { spring = 1, summer = 2, autumn = 3, winter = 4 }

-- Around Twist Mountain and Icirrus City winter is another map.  The game itself
-- leaves a change of season there until you go; so does this.
local SNOW = { ["zone:199"] = true, ["zone:200"] = true, ["zone:201"] = true, ["zone:202"] = true,
  ["zone:203"] = true, ["zone:204"] = true, ["zone:113"] = true, ["zone:345"] = true }

local function installOwn()
  local Services = req("src.core.game5.Services")
  C.patch(Services, "visit", function(orig, g, ...)
    local p = g.player
    local want = SEASONS[C.opt("season")]
    if p and not SNOW[p.map] then
      -- (with none, the game reads it off its calendar)
      if want then p.season = p.season and want else p.season = nil end
    end
    return C.after(function()
      if p and want and not SNOW[p.map] and p.season ~= want then
        p.season, g.season = want, want
      end
    end, nil, nil, orig(g, ...))
  end)

  -- Everybody there loses five points a day and gets three back for a visit, and
  -- moves out at none.  The rest of a new day (who battles and sells again) goes on.
  local City = req("src.core.game5.field.BlackCity")
  C.patch(City, "daily", function(orig, city, ...)
    if not C.on("city_stays") or type(city.residents) ~= "table" then return orig(city, ...) end
    for _, resident in ipairs(city.residents) do resident.flags = 7 end
  end)
end

-- ------------------------------------------------------------ HIDDEN ITEM SHINE

local DARK = { 0.2, 0.2, 0.2 }

local function installShine()
  local Route, Rewards = req("src.core.game5.field.Route"), req("src.core.game5.script.Rewards")
  local near = {}
  -- the hidden items around the player: the same signs the Dowsing Machine looks for
  local function items(g)
    local p, field = g.player, g.field
    if near.map == p.map and near.x == p.x and near.y == p.y and near.field == field then return near.list end
    near.map, near.x, near.y, near.field, near.list = p.map, p.x, p.y, field, {}
    if p.rail ~= nil then return near.list end
    local seen = {}
    for dy = -16, 16, 16 do
      for dx = -16, 16, 16 do
        local _, owner = field:gridCell(p, p.x + dx, p.y + dy)
        if owner and not seen[owner] then
          seen[owner] = true
          local zone = field:zone(field:mapName(owner))
          for _, sign in ipairs(zone and zone.signs or {}) do
            if sign.script >= 8000 and sign.script <= 8176 and math.abs(sign.x - p.x) < 24
                and math.abs(sign.y - p.y) < 24 then
              near.list[#near.list + 1] = { x = sign.x, y = sign.y, flag = Rewards.hiddenFlag(g.cart, sign.script) }
            end
          end
        end
      end
    end
    return near.list
  end
  local function shine(g)
    local r = K.sparkleRadius()
    if not r then return end
    for _, item in ipairs(items(g)) do
      if not g.player.flags[item.flag] then
        local x, y, size = Route.project(g, item.x, item.y, 0)
        if x then
          K.drawSparkleAt(math.floor(x), math.floor(y), r, math.max(1, math.floor(size + 0.5)), DARK)
        end
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  C.patch(Route, "draw", function(orig, g, ...)
    if C.on("hidden_shine") then C.draw("hidden_shine.gen5", shine, g) end
    return orig(g, ...)
  end)
end

-- ------------------------------------------------------------ DECAPITALIZATION

local CIPHER = { 253, 254, 255, 256 }    -- what is written in the Abyssal Ruins

local function installDecap(mod)
  mod.events:on("game.ready", function(ev)
    local game = ev and ev.game
    if not (game and game.text) then return end
    for _, bank in ipairs(CIPHER) do
      for i = 0, 99 do
        local ok, text = pcall(game.text.get, game.text, bank, i, true)
        if not ok or type(text) ~= "string" then break end
        for word in text:gsub("{.-}", " "):gmatch("%u%u%u%u+") do D.KEEP[word] = true end
      end
    end
    D.clearCache()
  end)
  local Font = req("src.core.game5.Font")
  for _, name in ipairs({ "draw", "width", "wrap" }) do
    C.togglePatch(Font, name, "decap", function(orig, self, text, ...)
      if type(text) == "string" and text:find("%u%u") then text = D.cached(text) end
      return orig(self, text, ...)
    end)
  end
end

-- ------------------------------------------------------------ SELECT SWITCH

local PICK, SWITCH = 9, 11    -- what the list asks: whom, or with whom

local function installSelect()
  local Member, Party = req("src.core.game5.menu.Member"), req("src.core.game5.Party")
  -- only the party of the field menu; the same list is used to ask for somebody
  C.patch(Member, "open", function(orig, g, ...)
    g.qolParty = true
    return C.after(function() g.qolParty = nil end, nil, nil, orig(g, ...))
  end)
  local function finish(g, s, swap)
    local from = s.qolFrom
    s.qolFrom, s.from, s.prompt = nil, nil, PICK
    if swap and s.index ~= from then Party.swap(g.player, from, s.index) end
    g.audio:effect(swap and 0x54d or 0x551)
  end
  C.patch(Member, "press", function(orig, g, key, ...)
    local s = g.service
    if not (g.qolParty and s and not s.line and not s.menu) then return orig(g, key, ...) end
    if s.qolFrom then
      if key == "a" or key == "select" then return finish(g, s, true)
      elseif key == "b" then return finish(g, s, false) end
    elseif key == "select" and C.on("select_switch") then
      if s.prompt == SWITCH then return orig(g, "a", ...) end
      if s.prompt == PICK and g.player.party[2] then
        s.qolFrom, s.from, s.prompt = s.index, s.index, SWITCH
        g.audio:effect(0x54d)
      end
      return
    end
    return orig(g, key, ...)
  end)

  -- The rows of a Pokemon stand on top of each other, and eight reach the top of the
  -- screen.  With more, the eight around the cursor are shown.
  local ROWS = 8
  local function part(s)
    local n = s.rows and #s.rows or 0
    if n <= ROWS or not s.menu then return nil end
    local first = C.clamp(s.menu - math.floor(ROWS / 2), 1, n - ROWS + 1)
    local out = {}
    for i = 1, ROWS do out[i] = s.rows[first + i - 1] end
    return out, first - 1
  end
  for _, name in ipairs({ "draw", "tap" }) do
    C.patch(Member, name, function(orig, g, ...)
      local s = g.service
      local some, skipped
      if s then some, skipped = part(s) end
      if not some then return orig(g, ...) end
      local all = s.rows
      s.rows, s.menu = some, s.menu - skipped
      return C.after(function()
        if s.rows == some then s.rows, s.menu = all, s.menu and s.menu + skipped end
      end, nil, nil, orig(g, ...))
    end)
  end
end

-- ------------------------------------------------------------ TOGGLE RUN

function A.fieldFree(game)
  -- (WoobPad, or another mod's screen, lies over the field)
  local over = game.stack and game.stack.states
  return game.mode == "field" and not game.script and not game.service and not (over and over[1])
end

local function installRun()
  local Game5, Input = game5(), req("src.core.Input")
  local function down(real)
    return function(self, key) return key == "b" or real(self, key) end
  end
  C.patch(Game5, "walk", function(orig, self, ...)
    if not (K.runLatched and K.toggleRunOn()) then return orig(self, ...) end
    local real = rawget(Input, "isDown")
    Input.isDown = down(Input.isDown)
    return C.restore(Input, "isDown", real, pcall(orig, self, ...))
  end)
  C.onFrame(K.runTick)
end

-- ------------------------------------------------------------ nickname questions

local function installQuestions()
  C.patch(game5(), "ask", function(orig, self, prompt, ...)
    if C.on("rename") and G.asksNickname(prompt) then return false end
    return orig(self, prompt, ...)
  end)
end

function G.asksNickname(text)
  text = type(text) == "string" and text:gsub("%s+", " ") or ""
  return (text:find("a nickname to ", 1, true) or text:find("like to nickname ", 1, true)) ~= nil
end

-- ------------------------------------------------------------ SCROLLING: which menu is up

-- the maps move as long as a direction is held
local HELD = { "TownMap", "DexArea", "DexDetail", "BadgeCase" }

local function ownHold(screen)
  for _, name in ipairs(HELD) do
    if package.loaded["src.core.game5.menu." .. name] == screen then return true end
  end
  return false
end

local MODES = { menu = true, party = true, bag = true }
local BATTLE = { bag = true, party = true }

function A.menuContext(game)
  if game.motion or game.cruise or game.credits or game.musical or game.global then return false end
  local menu = game.menu
  if menu and menu.recomp then
    local page = menu.recomp:top()
    return type(page) == "table" and not page.capture and not (type(page.labels) == "table" and #page.labels == 2)
  end
  if game.mode == "battle" then return BATTLE[game.battle and game.battle.mode] == true end
  if MODES[game.mode] then return true end
  if game.mode ~= "services" then return false end
  local s = game.service
  if type(s) ~= "table" then return false end
  if s.screen then return not (ownHold(s.screen) or s.line) end
  return s.rows ~= nil and #s.rows > 2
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
    if mon or not fieldMovesOn() or not (game and game.player) or move == 19 and not game.field then return mon end
    for _, one in ipairs(game.player.party or {}) do
      local ok, may = C.check("fieldmove.eligibility", A.canBorrow, game, one, move)
      if ok and may then return one end
    end
  end)
  local Progression = req("src.core.game5.Progression")
  C.patch(Progression, "hidden", function(orig, ...)
    if C.on("forget_hms") then return false end
    return orig(...)
  end)
  C.try("install.fast_pokecenter", installNurse)
  C.try("install.choose_pkmn", installLead)
  C.try("install.rematch", installRematch, mod)
  C.try("install.own", installOwn)
  C.try("install.hidden_shine", installShine)
  C.try("install.decap", installDecap, mod)
  C.try("install.select_switch", installSelect)
  C.try("install.toggle_run", installRun)
  C.try("install.nicknames", installQuestions)
  C.refresh()
  mod.events:on("session.ending", function() C.unpatch() end)
end

return G
