-- QoL Comp / gen3: Ruby, Sapphire, Emerald, FireRed and LeafGreen.
--
-- Gen 3 is its own engine (src/core/game3, src/ui/game3): numeric species
-- and move ids, a session instead of a save table, a UI stack of layers,
-- and the cart's own script bytecode for every NPC.  Required from
-- install() alone, which main.lua calls on a Gen 3 boot.
--
-- Not here, on purpose: CENTER CAMERA (the GBA field is already centred),
-- the Gen 1 EXP bar / caught icon / Gen 2 bag (Gen 3 has all three).
-- RUNNING SHOES here is the game's own Running Shoes run, unlocked early
-- (see Player.canDash below), not the Game Boy 1.7x step.
--
-- Gen 3 only: FULL SCREEN MENUS (adapted from Panduino's Gen3-Full-Height-
-- Menus), which scales a menu that covers the whole screen up to the
-- window's height.

local V = ...
local C, K, D = V.core, V.common, V.decap

local A = {}
local G = { A = A }

-- Engine modules, looked up once.  A mod's require goes through the
-- loader's sandbox checks (about half a microsecond and a small table a
-- call), and the hot paths here ask several times a frame.  The cache is
-- dropped on every game.ready, so a new session never sees a module table
-- from the last one.
local reqCache = {}

local function req(name)
  local m = reqCache[name]
  if m then return m end
  local ok, mod = C.check(name, require, name)
  if ok and type(mod) == "table" then
    reqCache[name] = mod
    return mod
  end
  return nil
end

G._clearReqCache = function() for k in pairs(reqCache) do reqCache[k] = nil end end

local function session()
  local Runtime = req("src.core.game3.runtime")
  return Runtime and Runtime.getSession and Runtime.getSession() or nil
end

local function bagOf(s)
  s = s or session()
  return s and (s.bag or s.inventory)
end

local function noop() end

-- the party lives on the session here (lib/common.lua K.liveMon)
function A.party()
  local PartyMenu = req("src.ui.game3.party_menu")
  local s = session() or (PartyMenu and PartyMenu._session)
  return s and s.party or nil
end

-- a menu sound, by its SE_ name (a named function: no closure per press)
local function playSe3(name)
  return require("src.core.game3.audio").playSe(require("src.core.game3.se_ids").resolve(name))
end

local function store()
  local Space = req("src.core.game3.scripting.space")
  if Space and Space.getStore then
    local ok, st = C.check("store", Space.getStore)
    if ok and st then return st, Space end
  end
  return Space and Space.store, Space
end

local function versionId()
  local GV = req("src.core.GameVersion")
  if not (GV and GV.get) then return "" end
  local ok, id = C.check("version", GV.get)
  return ok and tostring(id or ""):lower() or ""
end

local function isRse()
  local id = versionId()
  return id == "ruby" or id == "sapphire" or id == "emerald"
end

-- ------------------------------------------------------------ adapter

local function FieldMoves() return req("src.core.game3.field_moves") end
local function Pokemon() return req("src.core.game3.pokemon") end

local FIELD_LIST = { "CUT", "FLY", "SURF", "STRENGTH", "FLASH", "ROCK_SMASH",
  "WATERFALL", "DIVE", "DIG", "TELEPORT", "SOFTBOILED", "MILK_DRINK",
  "SWEET_SCENT", "SECRET_POWER" }

function A.fieldMoveList()
  local out = {}
  for _, name in ipairs(FIELD_LIST) do
    -- DIVE and SECRET POWER only exist in Hoenn's field menu
    if (name ~= "DIVE" and name ~= "SECRET_POWER") or isRse() then out[#out + 1] = name end
  end
  return out
end

local function moveNum(name)
  local FM = FieldMoves()
  if type(name) == "number" then return name end
  return FM and FM.MOVES[tostring(name):upper():gsub(" ", "_")] or nil
end

function A.normalizeMove(id)
  if type(id) == "number" then
    local FM = FieldMoves()
    return FM and FM.MOVE_NAME_BY_ID[id] or tostring(id)
  end
  return (tostring(id or ""):upper():gsub("^MOVE_", ""):gsub(" ", "_"))
end

local function speciesOf(mon)
  local P = Pokemon()
  if P and P.speciesOf then
    local ok, sp = C.check("species_of", P.speciesOf, mon)
    if ok and sp then return tonumber(sp) end
  end
  return tonumber(mon.species)
end

function A.knows(mon, name)
  local P = Pokemon()
  local id = moveNum(name)
  return P ~= nil and id ~= nil and P.knowsMove(mon, id) == true
end

function A.canLearnLevel(_, mon, name)
  local P = Pokemon()
  local id = moveNum(name)
  if not (P and id) then return false end
  for _, e in ipairs(P.learnset(speciesOf(mon)) or {}) do
    if tonumber(e[2] or e.move) == id then return true end
  end
  return false
end

-- the TM/HM item (289..346) whose machine teaches this move.  Walked once
-- per session and kept: the walk is 58 lookups and the answer only changes
-- with the game's data.  A walk that found nothing (the data not loaded
-- yet) is not kept, and game.ready drops the table (G.install), so an
-- early miss can no longer switch FIELD MOVES off for the whole session
-- the way 1.6's never-reset cache could.
local tmByMove = nil

local function machineItem(name)
  local P = Pokemon()
  local id = moveNum(name)
  if not (P and id) then return nil end
  if not tmByMove then
    local found, any = {}, false
    for i = 0, 57 do
      local ok, move = C.check("field_moves.tm_item", P.moveFromTmItem, 289 + i)
      if ok and move then found[move] = { 289 + i, i }; any = true end
    end
    if not any then
      C.warnOnce("field_moves.tm_table", "no TM/HM moves found yet")
      return nil
    end
    tmByMove = found
  end
  local hit = tmByMove[id]
  if not hit then return nil end
  return hit[1], hit[2]
end

local function resetTmCache() tmByMove = nil end
G._resetTmCache = resetTmCache

function A.canLearnMachine(_, mon, name)
  local P = Pokemon()
  local item, index = machineItem(name)
  if not (P and item) then return false end
  -- the check the game's own TM use makes, so a mod that adds species or
  -- changes who learns what is followed here too
  if type(P.canLearnTmItem) == "function" then return P.canLearnTmItem(speciesOf(mon), item) == true end
  return P.canLearnTmIndex(speciesOf(mon), index) == true
end

function A.holdsMachineFor(_, name)
  local item = machineItem(name)
  local Bag = req("src.core.game3.bag")
  local bag = bagOf()
  if not (item and Bag and bag) then return false end
  local ok, has = C.check("field_moves.bag", Bag.has, bag, item, 1)
  return ok and has == true
end

function A.isEgg(mon)
  local P = Pokemon()
  return P ~= nil and P.isEgg(mon) == true
end

function A.rowIsCancel(row)
  return type(row) == "table" and (row.action == "CANCEL" or row.action == "CANCEL2")
end

local NON_FIELD = { SUMMARY = true, SWITCH = true, CANCEL = true, ITEM = true,
  GIVE = true, TAKE = true, MAIL = true, TAKE_MAIL = true, READ = true,
  CANCEL2 = true, SHIFT = true, ["SEND OUT"] = true, ENTER = true,
  ["NO ENTRY"] = true, STORE = true }

function A.rowIsFieldMove(row)
  if type(row) ~= "table" then return false end
  if row.move ~= nil and row.onSelect == nil then return true end
  return type(row.action) == "string" and not NON_FIELD[row.action] and row.onSelect == nil
end

-- the engine labels the row itself (and drops a move this cart's menu has
-- no slot for), so only the move is handed down
-- The cart's own SetUpFieldMove_* checks (src/core/game3/field_moves.lua
-- fromMenu), with the context the party menu builds for them
-- (party_menu.lua): true only where the move would work now.  DIVE and
-- SECRET POWER's own checks also SET things up (the dive warp, the secret
-- base script), so their "can I?" half is asked here instead.
local function mapFlag(def, key) return def ~= nil and (tonumber(def[key]) or 0) ~= 0 end

-- TOGGLE RUN: true while the field is free, by the same list Player.update
-- walks before it polls the d-pad (src/core/game3/player.lua): no menu,
-- message, fade, warp, script or step event has the player.  Each module is
-- only asked once it is loaded.
function A.fieldFree()
  local Field = req("src.core.game3.field")
  if Field and Field.locked then return false end
  local Fade = req("src.ui.game3.fade")
  if Fade and Fade.lockInput then return false end
  local Warp = req("src.core.game3.warp")
  if Warp and Warp.isBusy and Warp.isBusy() then return false end
  local Runtime = req("src.core.game3.runtime")
  if Runtime and Runtime.uiBusy and Runtime.uiBusy() then return false end
  local StepEvents = req("src.core.game3.step_events")
  if StepEvents and StepEvents.busy and StepEvents.busy() then return false end
  local Space = req("src.core.game3.scripting.space")
  if Space then
    if Space.vm and Space.vm.isRunning and Space.vm:isRunning() then return false end
    if Space._pendingOnFrame then return false end
  end
  return Field ~= nil
end

function A.fieldMoveUsableHere(_, mon, name)
  local FM = FieldMoves()
  local P = req("src.core.game3.player")
  local Collision = req("src.core.game3.collision")
  local Objects = req("src.core.game3.objects")
  local Map = req("src.core.game3.map")
  local Space = req("src.core.game3.scripting.space")
  local PartyMenu = req("src.ui.game3.party_menu")
  if not (FM and P and Collision and Map and P.cellX) then return false end
  if name == "SOFTBOILED" or name == "MILK_DRINK" then
    local maxHp = mon.maxHp or (mon.stats and mon.stats.hp) or 0
    local cost = math.floor(maxHp / 5)
    return cost > 0 and (mon.hp or 0) > cost
  end
  local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local d = DELTA[P.facing or "down"] or DELTA.down
  local fx, fy = P.cellX + d[1], P.cellY + d[2]
  local s = (PartyMenu and PartyMenu._session) or session()
  local mapDef = Map.currentDef and Map.currentDef()
  if name == "DIVE" then
    if not FM.hasBadge({ store = Space and Space.store, session = s }, "DIVE") then return false end
    local Dive = req("src.core.game3.dive")
    if not (Dive and Collision.behavior) then return false end
    local beh = Collision.behavior(P.cellX, P.cellY)
    if Dive.isUnderwaterMap(mapDef) then return not Dive.isUnableToEmerge(beh) end
    return Dive.isDiveable(beh) == true
  elseif name == "SECRET_POWER" then
    local SB = req("src.core.game3.rse.secret_base")
    if not (SB and Collision.behavior) then return false end
    if SB.playerHasBase and SB.playerHasBase(s) then return false end
    if P.facing ~= "up" then return false end
    local beh = Collision.behavior(fx, fy)
    return (SB.isCave(beh) or SB.isTree(beh) or SB.isShrub(beh)) == true
  end
  local function grass3x3()
    if not Collision.isGrass then return false end
    local elev = P.elevation
    for y = P.cellY - 1, P.cellY + 1 do
      for x = P.cellX - 1, P.cellX + 1 do
        local e = Collision.elevationAt and Collision.elevationAt(x, y)
        if (elev == nil or e == elev) and Collision.isGrass(x, y) then return true end
      end
    end
    return false
  end
  local facingBeh = Collision.behavior and Collision.behavior(fx, fy)
  local ctx = {
    party = (PartyMenu and PartyMenu._party) or (s and s.party),
    mon = mon,
    store = Space and Space.store,
    session = s,
    facingObject = Objects and Objects.at and Objects.at(fx, fy) or nil,
    isFacingWater = Collision.isWater and Collision.isWater(fx, fy),
    isFastCurrent = type(FM.isFastWater) == "function" and FM.isFastWater(facingBeh) or nil,
    isFacingWaterfall = FM.isWaterfallBehavior(facingBeh),
    facing = P.facing,
    isSurfing = P.surfing == true,
    hasCuttableGrass = grass3x3(),
    mapType = mapDef and mapDef.mapType,
    isCave = mapFlag(mapDef, "cave"),
    canEscapeRope = mapFlag(mapDef, "allowEscaping"),
    escapeWarp = s and s.escapeWarp,
  }
  local res = FM.fromMenu(name, ctx)
  return type(res) == "table" and res.ok == true
end

function A.makeFieldRow(_, name)
  return { move = name }
end

-- Gen 3 menu labels are mixed case on the cart's own menus
local LABELS = { RENAME = "RENAME", RELEARN = "RELEARN" }
function A.label(s) return LABELS[s] or s end

-- A message to the player.  Over the party menu it goes in the party
-- menu's own message box: the field's message box is drawn UNDER a
-- full-screen menu, so a line put there is never seen.
function A.say(game, text, onDone)
  local PartyMenu = req("src.ui.game3.party_menu")
  if PartyMenu and PartyMenu.isOpen and PartyMenu.isOpen() and PartyMenu.showMessage then
    local ok = C.check("say.gen3", PartyMenu.showMessage, text, function()
      PartyMenu.mode = "list"
      if onDone then onDone() end
    end)
    if ok then return end
  end
  local Message = req("src.ui.game3.message")
  if Message and Message.show then C.try("message.show", Message.show, text, onDone or noop) end
end

local function speciesName(species)
  local P = Pokemon()
  if not (P and P.name) then return nil end
  local ok, name = C.check("species_name", P.name, species)
  return ok and type(name) == "string" and name ~= "" and name or nil
end

local function monName(mon)
  local P = Pokemon()
  if P and P.displayName then
    local ok, name = C.check("display_name", P.displayName, mon)
    if ok and type(name) == "string" and name ~= "" then return name end
  end
  return mon.nickname or speciesName(speciesOf(mon)) or "?"
end

local function closeMessage()
  local Message = req("src.ui.game3.message")
  if Message and Message.isOpen and Message.isOpen() and Message.close then
    C.try("message.close", Message.close)
  end
end

-- RENAME: the Name Rater's own screen and rules (pokefirered
-- field_specials.c ChangePokemonNickname; natives.lua opens it the same
-- way): the NICKNAME template, ten characters, the keyboard EMPTY as the
-- Name Rater's is.  OK with nothing typed, or the same name again, keeps the
-- old name; a new one is written onto the party member and the player is
-- told which happened.
-- opts (the PC's RENAME row): say(text) reports in the caller's own message
-- line instead of A.say, and after() runs once the name is decided.
function A.rename(game, mon, opts)
  opts = opts or {}
  local say = opts.say or function(text) A.say(game, text) end
  local Naming = req("src.ui.game3.naming")
  if not (Naming and Naming.open) then error("the naming screen was not found", 0) end
  local species = speciesOf(mon)
  local before = monName(mon)
  closeMessage()
  Naming.open({
    template = "NICKNAME",
    maxLen = 10, -- pret POKEMON_NAME_LENGTH
    species = species,
    personality = mon.personality,
    gender = mon.gender,
    -- an empty OK answers the seed: the name it already has
    seed = before,
    title = Naming.monTitle and speciesName(species) and Naming.monTitle(speciesName(species)) or nil,
    session = session(),
    game = game,
    onDone = function(name)
      if type(name) ~= "string" or name:match("^%s*$") or name == before then
        say(before .. " kept its name.")
        if opts.after then opts.after(false) end
        return
      end
      mon.nickname = name
      say(before .. " is now named\n" .. name .. "!")
      if opts.after then opts.after(true) end
    end,
  })
end

-- RELEARN: the cart's own Move Relearner, exactly the screen the
-- relearner NPC opens: Emerald the RSE module (natives_moveteach.lua
-- TeachMoveRelearnerMove), Ruby and Sapphire their own Move Tutor
-- (natives_rs_move_relearner.lua DisplayMoveTutorMenu), which gives the RSE
-- module those carts' words, layout and learning flow, FireRed and LeafGreen
-- the FRLG one.
--
-- (Up to 1.7.4 Ruby and Sapphire opened the RSE module without their Move
-- Tutor, so it looked for Emerald's text, found none, and never opened.)
local function relearnerModule()
  local s = session()
  local Profile = req("src.core.game3.profile")
  local family
  if Profile and Profile.family then
    local ok, f = C.check("profile.family", Profile.family, s)
    if ok then family = f end
  end
  if family == nil then family = isRse() and "rse" or "frlg" end
  if family == "rse" then
    local id = versionId()
    if id == "ruby" or id == "sapphire" then
      local tutor = req("src.ui.game3.rs.move_relearner")
      if tutor and type(tutor.show) == "function" then return tutor end
    end
    return req("src.ui.game3.rse.move_relearner")
  end
  return req("src.ui.game3.move_relearner")
end

function A.relearn(game, mon)
  local Relearner = relearnerModule()
  if not (Relearner and Relearner.show) then error("the Move Relearner screen was not found", 0) end
  local MoveLearn = req("src.core.game3.move_learn")
  if MoveLearn and MoveLearn.relearnableMoves then
    local ok, moves = C.check("relearn.list", MoveLearn.relearnableMoves, mon)
    if ok and type(moves) == "table" and #moves == 0 then
      A.say(game, monName(mon) .. " has no moves\nto relearn.")
      return
    end
  end
  closeMessage()
  Relearner.show(mon, { session = session(), onDone = function() end })
end

local function legalLead(mon)
  return type(mon) == "table" and not A.isEgg(mon) and (tonumber(mon.hp) or 0) > 0
end

G.legalLead = legalLead

-- May party slot `pi` lead as battler 0?  In a double battle the partner's
-- Pokemon is already going out, and a slot that belongs to an ally is not
-- the player's to send.
local function canLead(st, pi)
  local mon = st and st.playerParty and st.playerParty[pi]
  if not legalLead(mon) then return false end
  if st.player and st.player.partyIndex == pi then return true end
  if st.double then
    local State = req("src.core.game3.battle.state")
    if State then
      local partner = State.battler(st, 2)
      if partner and partner.partyIndex == pi and not State.isAbsent(st, 2) then return false end
      if State.ownsSlot and not State.ownsSlot(st, 0, pi) then return false end
    end
  end
  return true
end

G.canLead = canLead

-- the party screen prints whatever the validator hands back, so a refusal is
-- the game's own line for it
local function refusal(st, pi)
  if canLead(st, pi) then return nil end
  local Commands = req("src.core.game3.battle.commands")
  if Commands and Commands.switchError then
    local ok, why = C.check("choose_pkmn.refusal", Commands.switchError, st, pi, true, st.double and 0 or nil)
    if ok and type(why) == "string" then return why end
  end
  return "That POK\195\169MON can't battle!"
end

local function enoughChoices(st)
  local n = 0
  for pi = 1, 6 do
    if canLead(st, pi) then n = n + 1 end
  end
  return n >= 2
end

-- CHOOSE PKMN.
--
-- Gen 3 builds its intro as a list of steps (src/core/game3/battle/
-- intro_seq.lua): the opponent slides in, is sent out, gets its healthbox,
-- and only then comes the player's "Go! X!" message and throw.  A marker
-- step goes in immediately before that message, which is exactly where the
-- cart would have asked, and the pump is frozen on it while the party
-- screen is up.  Choosing rebinds battler 0 before the one throw happens.
--
-- The intro pump is driven from Battle.update, which does not route input
-- to the party screen during the intro, so this drives it directly.

local MARKER = "qol_comp_choose_lead"

local chooser = { open = false }

local function introSendOutIndex(steps, st)
  local IntroSeq = req("src.core.game3.battle.intro_seq")
  if not (IntroSeq and type(steps) == "table") then return nil end
  local okText, goText = C.check("choose_pkmn.send_text", IntroSeq.sendOutText, st, "player")
  for i, step in ipairs(steps) do
    if type(step) == "table" and step.kind == "msg" then
      local text = step.data and step.data.text
      if okText and text ~= nil and text == goText then return i, step end
    end
  end
  -- the throw itself is the fallback anchor when the line was reworded
  for i, step in ipairs(steps) do
    if type(step) == "table" and step.kind == "player_throw" then return i, nil end
  end
  return nil
end

-- rebind battler 0 to party slot `slot`, before any send-out has happened
G.introSendOutIndex = introSendOutIndex

local function commitLead(st, slot, goStep)
  local State = req("src.core.game3.battle.state")
  local party = st and st.playerParty
  local mon = party and party[slot]
  if not (State and mon) then return false end
  if st.player and st.player.partyIndex == slot then return true end
  local fresh = State.makeBattler(mon, "player", { partyIndex = slot, id = 0, st = st })
  if not fresh then return false end
  local before = st.player and st.player.partyIndex
  st.player = fresh
  if st.enemy and st.enemy.participants and before then
    st.enemy.participants[before] = nil
  end
  if State.trackParticipant then State.trackParticipant(st, st.enemy, slot) end
  if st.double and State.resetSentPokes then C.check("choose_pkmn.sent_mons", State.resetSentPokes, st) end
  if goStep and goStep.data then
    local IntroSeq = req("src.core.game3.battle.intro_seq")
    local ok, text = C.check("choose_pkmn.send_text", IntroSeq.sendOutText, st, "player")
    if ok and type(text) == "string" then goStep.data.text = text end
  end
  return true
end

local function openIntroPicker(st, goStep)
  local Ui = req("src.core.game3.battle.ui")
  local PartyMenu = req("src.ui.game3.party_menu")
  if not (Ui and Ui.openPartyMenu and PartyMenu) then return false end
  chooser.open, chooser.st = true, st
  -- The list closes (onClose) before it hands over the pick (onSelect), so
  -- both land here: only the first may move the intro on, or the "Go! X!"
  -- step after the marker is skipped.
  local finished = false
  local function finish()
    if finished then return end
    finished = true
    chooser.open, chooser.st = false, nil
    local IntroSeq = req("src.core.game3.battle.intro_seq")
    if IntroSeq then
      IntroSeq._waitingGen = false
      IntroSeq._i = (IntroSeq._i or 1) + 1
    end
  end
  chooser.finish = finish
  local ok = C.check("choose_pkmn.open", Ui.openPartyMenu, st, 0, {
    validate = function(pi) return refusal(st, pi) end,
    onSelect = function(slot)
      if slot then commitLead(st, slot, goStep) end
      C.try("choose_pkmn.close", PartyMenu.close)
      finish()
    end,
    onClose = function()
      if chooser.open then finish() end
    end,
  })
  if not ok then
    finish()
    return false
  end
  return true
end

function G.installChooseLead(mod)
  local IntroSeq = req("src.core.game3.battle.intro_seq")
  if not IntroSeq then
    C.warnOnce("choose_pkmn.gen3", "the battle intro module was not found")
    return
  end

  -- put the marker in, once the engine has built the steps
  C.patch(IntroSeq, "begin", function(orig, st, opts)
    local started = orig(st, opts)
    if started ~= true or type(st) ~= "table" then return started end
    local kind = st.wild and "wild" or "trainer"
    if st.link or st.pokedude or st.oldManTutorial or st.safari then return started end
    if not K.chooseWanted(kind) then return started end
    if not enoughChoices(st) then return started end
    local steps = IntroSeq._steps
    local at, goStep = introSendOutIndex(steps, st)
    if not at then
      C.warnOnce("choose_pkmn.gen3.seam", "the intro's send-out step was not found")
      return started
    end
    table.insert(steps, at, { kind = MARKER, data = { goStep = goStep } })
    return started
  end)

  -- freeze the pump on the marker, and drive the party screen while it is up
  C.patch(IntroSeq, "update", function(orig, ...)
    if chooser.open then
      local PartyMenu = req("src.ui.game3.party_menu")
      local game = V.game
      if PartyMenu and PartyMenu.isOpen and PartyMenu.isOpen() and game and game.input then
        C.try("choose_pkmn.input", PartyMenu.handleInput, game.input)
        return false
      end
      -- the screen closed without telling us
      if chooser.finish then chooser.finish() end
    end
    local steps = IntroSeq._steps
    local step = steps and steps[IntroSeq._i or 1]
    if type(step) == "table" and step.kind == MARKER then
      local Battle = req("src.core.game3.battle")
      local st = (Battle and Battle._st) or IntroSeq._st
      IntroSeq._waitingGen = true
      if not openIntroPicker(st, step.data and step.data.goStep) then
        IntroSeq._waitingGen = false
        IntroSeq._i = (IntroSeq._i or 1) + 1
      end
      return false
    end
    return orig(...)
  end)
end

local function badgeCount()
  local Flags = req("src.core.game3.scripting.flags")
  local st = store()
  if not (Flags and st and Flags.countBadges) then return 0 end
  local ok, n = C.check("badge_count", Flags.countBadges, st)
  return ok and tonumber(n) or 0
end

local function partyLevels()
  local s = session()
  local out = {}
  for _, mon in ipairs(s and s.party or {}) do out[#out + 1] = mon.level end
  return out
end

-- Gen 3 hands trainer.party copies of the cart's rows (level fields)
function A.scaleTrainerParty(rows, pending)
  local levels = {}
  for i, row in ipairs(rows) do levels[i] = row.level or row.lvl end
  local scaled = K.scaleLevels(levels, pending.anchor)
  for i, row in ipairs(rows) do
    if row.level ~= nil then row.level = scaled[i] else row.lvl = scaled[i] end
  end
  return rows
end

-- ------------------------------------------------------------ misc

-- FAST POKECENTER: is this script a nurse's?
--
-- A GBA script is known by its address in the cart ("g3:0819fd5b"), not by a
-- name, and every Pokemon Center has a script of its own.  (Up to 1.7.3 the
-- key was searched for "nurse", which it never holds, so the option did
-- nothing on any of the five games.)  What they all share is what they do: ask
-- a YES / NO question AND run the ball machine (field effect 25 on every GBA
-- game).  So the script is read, following its calls and jumps; the answer is
-- kept per script.  The wake-up after a blackout uses the machine too, but
-- asks nothing, and is left alone.
local HEAL_MACHINE = 25
local STD_YESNO = 5
local FOLLOW = { call = true, ["goto"] = true, call_if = true, goto_if = true }
local MAX_LISTS = 48 -- a nurse's whole script is about twenty

local nurseMemo = setmetatable({}, { __mode = "k" })

function G.isNurseScript(vm, key)
  local scripts = type(vm) == "table" and vm.scripts
  if type(scripts) ~= "table" or key == nil or type(scripts[key]) ~= "table" then return false end
  local memo = nurseMemo[scripts[key]]
  if memo ~= nil then return memo end
  local Opcodes = req("src.core.game3.scripting.opcodes")
  local function listKey(target)
    if type(target) == "table" then target = target.listKey end
    if type(target) == "number" and Opcodes and Opcodes.key then target = Opcodes.key(target) end
    return target
  end
  local queue, seen, at = { key }, { [key] = true }, 1
  local machine, question = false, false
  while queue[at] and at <= MAX_LISTS and not (machine and question) do
    for _, row in ipairs(scripts[queue[at]]) do
      local op = row.op
      if FOLLOW[op] then
        local conditional = op == "call_if" or op == "goto_if"
        local to = listKey(row.target or row[conditional and 2 or 1])
        if to ~= nil and not seen[to] and type(scripts[to]) == "table" then
          seen[to] = true
          queue[#queue + 1] = to
        end
      elseif op == "dofieldeffect" then
        if tonumber(row[1]) == HEAL_MACHINE then machine = true end
      elseif op == "yesnobox" or op == "multichoice" or op == "multichoicedefault" then
        question = true
      elseif op == "callstd" or op == "gotostd" then
        if tonumber(row.std or row[1]) == STD_YESNO then question = true end
      end
    end
    at = at + 1
  end
  local is = machine and question
  nurseMemo[scripts[key]] = is
  return is
end

-- After a heal that skipped its text, face the player away from the nurse.
local OPPOSITE = { up = "down", down = "up", left = "right", right = "left" }

function G.turnPlayerAround()
  local Player = req("src.core.game3.player")
  if not Player then return end
  local away = OPPOSITE[Player.facing]
  if away then Player.facing = away end
end

-- ------------------------------------------------------------ sparkle

local DARK = { 0.25, 0.25, 0.3 }

function G.drawSparkle(x, y)
  local r = K.sparkleRadius()
  if r then K.drawSparkleAt(x, y, r, 1, DARK) end
end

local function hiddenItemsNow()
  local s = session()
  local mapId = s and s.map
  if not mapId then return {} end
  local game = V.game
  local maps = game and game.data and game.data.maps
  local def = maps and maps[mapId]
  local events = def and def.bgEvents
  local st, Space = store()
  if not events then
    local ev = Space and Space.bundle and Space.bundle.events and Space.bundle.events[mapId]
    events = ev and ev.bgEvents
  end
  local Flags = req("src.core.game3.scripting.flags")
  local out = {}
  for _, ev in ipairs(events or {}) do
    if ev.type == "hidden_item" or ev.kind == 7 then
      local flag = ev.flag or (ev.hiddenItemId and (0x3E8 + ev.hiddenItemId))
      local taken = flag and Flags and st and Flags.getFlag(st, nil, flag)
      if not taken then out[#out + 1] = ev end
    end
  end
  return out
end

-- The list for the map on screen, rebuilt at most every 8 frames (and at
-- once on a new map) rather than every frame: it walks the map's events
-- and reads a flag for each.  An item picked up stops sparkling within 8
-- frames, while its item-found box is still opening.
local shineList, shineMap, shineFrame = nil, nil, -1000

local function hiddenItems()
  local s = session()
  local mapId = s and s.map
  local frame = V.frame or 0
  if shineList == nil or mapId ~= shineMap or frame - shineFrame >= 8
      or frame < shineFrame then
    shineList = hiddenItemsNow()
    shineMap, shineFrame = mapId, frame
  end
  return shineList
end

G._hiddenItemsNow = hiddenItemsNow
G._resetShine = function() shineList = nil end

local function drawShine(camX, camY)
  local r = K.sparkleRadius()
  if not r then return end
  local list = hiddenItems()
  if #list == 0 then return end
  local g = love.graphics
  local cr, cg, cb, ca = g.getColor()
  for i = 1, #list do
    local ev = list[i]
    K.drawSparkleAt(math.floor(ev.x * 16 + 8 - (camX or 0)),
      math.floor(ev.y * 16 + 8 - (camY or 0)), r, 1, DARK)
  end
  g.setColor(cr, cg, cb, ca)
end

-- ------------------------------------------------------------ install

-- Input for the mod's own list screens (EDIT START MENU, notices).
--
-- In a game, the HUD hands input to whatever layer is on top of the Gen 3
-- UI stack (src/ui/game3/hud.lua update_top_menu) -- the mod's screens
-- included -- so nothing extra is needed there.  The one place it does not
-- run is the title screen's mod manager, before a game is loaded, and that
-- is the only time this drives the screen itself.
--
-- (v0.1.1 drove its screens AND the cart's Move Relearner from input.step
-- every frame.  input.step fires before the engine reads the buttons, so
-- that pass saw the previous frame's presses: every press reached those
-- screens twice, which skipped "Teach this move?" prompts and moved the
-- editor's cursor two rows.)
local hudFrame = -10

function G.installScreenInput(mod)
  local Hud = req("src.ui.game3.hud")
  if Hud then
    C.patch(Hud, "update", function(orig, ...)
      hudFrame = V.frame or 0
      return orig(...)
    end)
  end
  -- from main.lua's single input.step wrapper (C.onFrame)
  C.onFrame(function(game, _, frame)
    if hudFrame >= frame - 1 then return end
    local Stack = req("src.ui.game3.stack")
    local top = Stack and Stack.top and Stack.top()
    local layer = type(top) == "table" and top.mod or nil
    if type(layer) == "table" and layer.qolCompScreen == true
        and type(layer.handleInput) == "function" and game and game.input then
      C.try("screen.input", layer.handleInput, game.input)
    end
  end)
end

G._hudFrame = function() return hudFrame end

-- ------------------------------------------------------------ QUEST RECAP
--
-- FireRed and LeafGreen only.  Continue asks the Quest Log for a replay of what
-- you did before you saved ("Previously on your quest...") and plays it before
-- you're back on the field.  With the toggle off it is told there is none, as a
-- save with nothing recorded yet tells it, so the game goes straight to the
-- field by its own way.  The game goes on recording either way: turned on
-- again, the next Continue shows the recap.

function G.installQuestRecap()
  local id = versionId()
  if id ~= "firered" and id ~= "leafgreen" then return end
  local QuestLog = req("src.ui.game3.quest_log")
  if not (QuestLog and type(QuestLog.begin) == "function") then return end
  C.patch(QuestLog, "begin", function(orig, ...)
    if C.opt("quest_recap") == false then return nil end
    return orig(...)
  end)
end

-- ------------------------------------------------------------ FULL SCREEN MENUS
--
-- Adapted from Panduino's Gen3-Full-Height-Menus (render.compose): when a
-- menu that covers the whole playfield is up, the frame is drawn scaled to
-- the window's height (aspect kept, black bars at the sides) instead of at
-- the normal size.  Overlays that leave the overworld visible (the START
-- menu, the save box, a yes/no) are left alone, and so is the field.
-- The title screen, the Continue / New Game menus, Oak's / Birch's intro
-- and the FireRed "Previously on your quest" replay are not on the menu
-- stack, so their draws are marked separately.

local OVERLAY_MENUS = { start = true, start_menu = true, save = true,
  save_menu = true, choice = true, yes_no = true }

local lastStandaloneDraw = -math.huge

local function markDraw()
  if love and love.timer and love.timer.getTime then
    lastStandaloneDraw = love.timer.getTime()
  end
end

function G.fullScreenMenuUp()
  local Stack = req("src.ui.game3.stack")
  local top = Stack and Stack.top and Stack.top()
  -- OmniUI draws its own menus over the window, and WoobOS its screens (some
  -- with the field showing through): neither is to be scaled or blacked out
  if V.compat and (V.compat.omniOn() or V.compat.woobLayer(top)) then return false end
  if type(top) == "table" and top.isMenu == true and not OVERLAY_MENUS[top.id]
      and top.hideBelow ~= false then
    return true
  end
  if love and love.timer and love.timer.getTime then
    -- a standalone screen drew during this render frame
    return love.timer.getTime() - lastStandaloneDraw < 0.05
  end
  return false
end

local fsQuad, fsKey = nil, {}

-- FULL SCREEN MENUS' scale: the largest that fits the window, kept to two
-- decimal places and rounded down (C.floor2), so the scaled menu never
-- overruns the window by a fraction of a pixel
function G.fullScreenScale(ww, wh, menuW, menuH)
  return C.floor2(math.min(ww / menuW, wh / menuH))
end

function G.installFullScreenMenus(mod)
  local Boot = req("src.ui.game3.boot")
  if Boot and type(Boot.draw) == "function" then
    local function markBoot(state)
      if type(state) == "table" and state.phase then markDraw() end
    end
    C.patch(Boot, "draw", function(orig, state, ...)
      return C.after(markBoot, state, nil, orig(state, ...))
    end)
  end
  local QuestLog = req("src.ui.game3.quest_log")
  if QuestLog and type(QuestLog.draw) == "function" then
    C.patch(QuestLog, "draw", function(orig, ...)
      return C.after(markDraw, nil, nil, orig(...))
    end)
  end

  -- The frame-composite hook goes in the first time the option is turned
  -- on, not at load: a render.compose wrapper costs the engine a little
  -- every frame, and most players never turn this on.
  C.onEnable("full_screen_menus", function()
  mod.hooks:wrap("render.compose", function(next, renderer, ctx)
    if not C.on("full_screen_menus") then return next(renderer, ctx) end
    if not (type(ctx) == "table" and ctx.uiCanvas and love and love.graphics) then
      return next(renderer, ctx)
    end
    if not G.fullScreenMenuUp() then return next(renderer, ctx) end
    local g = love.graphics
    local ww = tonumber(ctx.ww) or g.getWidth()
    local wh = tonumber(ctx.wh) or g.getHeight()
    local canvas = ctx.uiCanvas
    local okD, cw, ch = C.check("full_screen_menus.size", canvas.getDimensions, canvas)
    if not okD or not cw or ww <= 0 or wh <= 0 or cw <= 0 or ch <= 0 then
      return next(renderer, ctx)
    end
    -- the GBA screen is 240x160; a larger backing canvas is padding
    local menuW, menuH = math.min(240, cw), math.min(160, ch)
    local scale = G.fullScreenScale(ww, wh, menuW, menuH)
    local dw, dh = menuW * scale, menuH * scale
    -- whole-pixel origin: a half-pixel offset under nearest filtering
    -- makes some source columns one screen pixel wider than the rest
    local bx, by = math.floor((ww - dw) / 2), math.floor((wh - dh) / 2)
    -- The frame goes to the window through Renderer:blitCanvas, the way the
    -- engine's own composite does it, never by drawing the canvas itself.
    -- Mods that draw at window resolution (WoobleView) keep part of the frame
    -- in layers of their own and put them back at that call.  Up to 1.7.4 the
    -- canvas was drawn directly, so with such a mod everything a menu drew
    -- after a Pokemon's picture was missing: Emerald's "which move should be
    -- forgotten?" screen showed its frame and nothing else.
    local host = type(ctx.renderer) == "table" and ctx.renderer or renderer
    local blits = type(host) == "table" and type(host.blitCanvas) == "function"
    -- one quad per canvas size, not a new one every frame (only without
    -- blitCanvas: its clip box does the same job)
    if not blits and not (fsQuad and fsKey[1] == menuW and fsKey[2] == menuH and fsKey[3] == cw
        and fsKey[4] == ch) then
      if fsQuad then C.try("full_screen_menus.release", fsQuad.release, fsQuad) end
      fsQuad = g.newQuad(0, 0, menuW, menuH, cw, ch)
      fsKey[1], fsKey[2], fsKey[3], fsKey[4] = menuW, menuH, cw, ch
    end
    -- set each frame: the engine's own filters may change it between frames
    C.try("full_screen_menus.filter", canvas.setFilter, canvas, "nearest", "nearest")
    g.push("all")
    g.origin()
    g.setScissor()
    g.setShader()
    g.setColor(1, 1, 1, 1)
    g.clear(0, 0, 0, 1)
    -- protected, so a failed draw cannot leave the graphics stack pushed
    local ok, err
    if blits then
      ok, err = pcall(host.blitCanvas, host, canvas, scale, scale, ctx.zones, scale, scale,
        bx, by, bx, by, dw, dh, tonumber(ctx.dpiX) or 1, tonumber(ctx.dpiY) or 1)
    else
      ok, err = pcall(g.draw, canvas, fsQuad, bx, by, 0, scale, scale)
    end
    g.pop()
    if not ok then
      C.warnOnce("full_screen_menus.draw", err)
      return next(renderer, ctx)
    end
    return true
  end, -2500)
  end)
end

-- ------------------------------------------------------------ long values
--
-- The Gen 3 mod manager cuts every option value at eight characters, but
-- its value column (x 146 to the frame at 224) has room for about twelve.
-- LOW HP BEEP's "ON (BEEPS)" and "OFF (MUTED)" are drawn whole on this
-- mod's own options page; nothing else is touched.
local LONG_VALUES = { "ON (BEEPS)", "OFF (MUTED)", "ON (GEN2)", "ON (GEN6)" }
local VALUE_X = 16 + 0x82

function G.installLongValues()
  local MM = req("src.ui.game3.mod_manager")
  local Window = req("src.ui.game3.window")
  if not (MM and Window and MM.draw and Window.printPx) then return end
  local whole = {}
  for _, v in ipairs(LONG_VALUES) do whole[v:sub(1, 8)] = v end
  local function ourPage()
    local m = MM._mgr
    if not (m and m.screen == "options" and type(m.optionRows) == "table") then return false end
    local rows = m.optionRows
    for i = 1, #rows do
      if rows[i].id == "edit_start_menu" then return true end
    end
    return false
  end
  -- Window.printPx (every line of text the GBA games print) is only
  -- wrapped for the length of this mod's own options page draw, and put
  -- back straight after, so no other text pays for it.
  -- one expanding wrapper per printPx it sits on, built when that printPx
  -- is first seen rather than on every frame the page is drawn
  local expandFor, expanded = nil, nil
  local function expanding(orig)
    if orig ~= expandFor then
      expandFor = orig
      expanded = function(text, px, py, opts, ...)
        if px == VALUE_X and whole[text] then text = whole[text] end
        return orig(text, px, py, opts, ...)
      end
    end
    return expanded
  end
  C.patch(MM, "draw", function(orig, ...)
    if not ourPage() then return orig(...) end
    local live = Window.printPx
    Window.printPx = expanding(live)
    return C.restore(Window, "printPx", live, pcall(orig, ...))
  end)
end

G.LONG_VALUES = LONG_VALUES

function G.install(mod)
  mod.events:on("game.ready", G._clearReqCache)
  mod.events:on("game.ready", resetTmCache)
  K.install(mod, A)
  G.installScreenInput(mod)
  C.try("full_screen_menus.install", G.installFullScreenMenus, mod)
  C.try("longvalues.install", G.installLongValues)
  C.try("quest_recap.install", G.installQuestRecap)

  -- DECAPITALIZATION.
  --
  -- Gen 3's font is proportional and lays out its own wrapping, so the one
  -- correct seam is the font itself: draw, measure and wrap all have to see
  -- the same text or centred and right-aligned lines drift.  Everything the
  -- game draws goes through it, which is what makes the toggle reach the
  -- field, battle, menus and the summary screen alike.
  --
  -- The text codes (a 0xFC byte and its arguments, and {TOKEN} names) are
  -- opaque spans in the converter, Braille pages are skipped, and no word
  -- changes length, so a typed-out message stays in step.
  local FrlgFont = req("src.ui.game3.frlg_font")
  if FrlgFont then
    local function braille(opts)
      return type(opts) == "table" and opts.font == "braille"
    end
    local function conv(text, opts)
      if type(text) == "string" and not braille(opts) then return D.cached(text) end
      return text
    end
    -- all three go on and off together, so a measured width always matches
    -- what was drawn
    C.togglePatch(FrlgFont, "draw", "decap", function(orig, text, x, y, opts, ...)
      return orig(conv(text, opts), x, y, opts, ...)
    end)
    C.togglePatch(FrlgFont, "measure", "decap", function(orig, text, opts, ...)
      return orig(conv(text, opts), opts, ...)
    end)
    C.togglePatch(FrlgFont, "wrap", "decap", function(orig, text, width, opts, ...)
      return orig(conv(text, opts), width, opts, ...)
    end)
  else
    C.warnOnce("decap.gen3", "the FireRed font module was not found")
  end

  -- LOW HP BEEP lives in lib/common.lua (the siren's live source is turned
  -- down there on every generation).

  -- KEEP TMS.  Every way of teaching a TM ends at Bag.remove, so that is
  -- where the TM is kept, and only when the removal belongs to teaching:
  -- selling, tossing, storing and giving one to hold still take it out.
  --
  -- What marks teaching is the move being learned, not the screen that asked.
  -- The game's party menu, ItemUse.useTm and other mods' own menus (WoobOS
  -- opens its Pokemon menu in place of the game's) all teach through
  -- Pokemon.teachMove for a free slot and LearnMove for a full set, then
  -- spend the TM before that call or its onDone returns.  (1.7.4 looked for
  -- the game's own party menu being open, so with WoobOS the TM was spent.)
  local ItemUse = req("src.core.game3.item_use")
  local ItemsData = req("src.core.game3.items_data")
  local BagM = req("src.core.game3.bag")
  local TeachMenu = req("src.ui.game3.party_menu")
  if ItemUse and ItemsData and BagM then
    local usingTm = 0
    C.patch(ItemUse, "useTm", function(orig, ...)
      usingTm = usingTm + 1
      local function done(ok, ...)
        usingTm = usingTm - 1
        if not ok then error((...), 0) end
        return ...
      end
      return done(pcall(orig, ...))
    end)
    -- the TM the open party menu is teaching: set by the "use" menu, never by
    -- the "give" one
    local taught, taughtBag = nil, nil
    if TeachMenu then
      C.patch(TeachMenu, "show", function(orig, ...)
        local function note()
          taught, taughtBag = nil, nil
          if TeachMenu.mode == "use" and TeachMenu._item ~= nil then
            taught, taughtBag = ItemsData.toNumericId(TeachMenu._item), TeachMenu._bag
          end
        end
        return C.after(note, nil, nil, orig(...))
      end)
    end
    local Learn = req("src.core.game3.battle.learn_move")
    local PK = req("src.core.game3.pokemon")
    -- the move just taught into a free slot (its TM is spent in the same
    -- frame), and the move whose LearnMove is answering right now
    local taughtMove, taughtFrame, learnedMove = nil, nil, nil
    if PK and type(PK.teachMove) == "function" then
      C.patch(PK, "teachMove", function(orig, mon, moveId, ...)
        local function note(ok, ...)
          if ok then taughtMove, taughtFrame = tonumber(moveId), V.frame or 0 end
          return ok, ...
        end
        return note(orig(mon, moveId, ...))
      end)
    end
    if Learn and type(Learn.begin) == "function" then
      C.patch(Learn, "begin", function(orig, opts, ...)
        if type(opts) ~= "table" or type(opts.onDone) ~= "function" then return orig(opts, ...) end
        local done, move = opts.onDone, tonumber(opts.moveId)
        local mine = {}
        for k, v in pairs(opts) do mine[k] = v end
        mine.onDone = function(learned, ...)
          local before = learnedMove
          learnedMove = learned and move or nil
          local function finish(ok, ...)
            learnedMove = before
            if not ok then error((...), 0) end
            return ...
          end
          return finish(pcall(done, learned, ...))
        end
        return orig(mine, ...)
      end)
    end
    local function justLearned(num)
      local move = PK and type(PK.moveFromTmItem) == "function" and tonumber(PK.moveFromTmItem(num))
      if not move then return false end
      if learnedMove == move then return true end
      if taughtMove == move and taughtFrame == (V.frame or 0) then
        taughtMove = nil
        return true
      end
      return false
    end
    local function teaching(bag, num)
      if usingTm > 0 or justLearned(num) then return true end
      return taught == num and TeachMenu ~= nil and TeachMenu.open == true
        and (taughtBag == nil or bag == nil or taughtBag == bag)
    end
    C.patch(BagM, "remove", function(orig, bag, id, qty, ...)
      if C.on("keep_tms") and (tonumber(qty) or 1) == 1 then
        local num = ItemsData.toNumericId(id)
        if num and ItemsData.isTm(num) and not ItemsData.isHm(num) and teaching(bag, num) then
          return true
        end
      end
      return orig(bag, id, qty, ...)
    end)
  else
    C.warnOnce("keep_tms.gen3", "the item modules were not found")
  end

  -- FIELD MOVES on what the player faces.  Trees, rocks, boulders, water,
  -- waterfalls, dive spots and secret bases run the cart's own scripts, which
  -- ask `checkpartymove` who knows the move -- a command the engine answers
  -- without asking mods.  So when nobody knows it, the Pokemon FIELD MOVES
  -- allows is the answer (the result the cart gives: its party slot, and its
  -- species in 0x8004).
  --
  -- HM BADGES: the scripts for trees, rocks and boulders check the Badge
  -- themselves, right before that command, so with the toggle OFF that one
  -- check says yes.  It is known by what follows it: `checkpartymove` for the
  -- very move the Badge is for.  Every other script that asks for a Badge (a
  -- guard, a gym statue, Victory Road) gets the true answer.
  local Ops = req("src.core.game3.scripting.ops_a")
  local Flags = req("src.core.game3.scripting.flags")
  if Ops and type(Ops.dispatch) == "function" and Flags and Flags.getVar and Flags.setVar then
    local VAR_RESULT, VAR_SPECIES, NOBODY = 0x800D, 0x8004, 6
    local function answer(vm, row)
      local ctx, st = vm.ctx, vm.store
      if tonumber(Flags.getVar(st, ctx, VAR_RESULT)) ~= NOBODY then return end
      local party = A.party()
      local mon = K.fieldMoveUser(A, nil, party, A.normalizeMove(tonumber(row[1]) or 0))
      if not mon then return end
      for i, m in ipairs(party) do
        if m == mon then
          Flags.setVar(st, ctx, VAR_RESULT, i - 1)
          Flags.setVar(st, ctx, VAR_SPECIES, speciesOf(mon) or 0)
          return
        end
      end
    end
    local LOOK_AHEAD = 6
    local function noBadge(vm, row)
      local FM = FieldMoves()
      local pc = vm.ctx and vm.ctx.pc
      local list = pc and vm.scripts and vm.scripts[pc.listKey]
      if not (FM and list) then return end
      for i = pc.index, pc.index + LOOK_AHEAD - 1 do
        local later = list[i]
        if type(later) ~= "table" then return end
        if later.op == "checkpartymove" then
          local move = A.normalizeMove(tonumber(later[1]) or 0)
          if FM.badgeFlag(move) == tonumber(row.flag or row[1]) then vm.ctx.comparisonResult = 1 end
          return
        end
      end
    end
    C.patch(Ops, "dispatch", function(orig, vm, row, ...)
      if type(row) == "table" and row.op == "checkflag" and K.badgeless() then
        return C.after(function() C.try("hm_badges.script", noBadge, vm, row) end, nil, nil, orig(vm, row, ...))
      end
      if type(row) ~= "table" or row.op ~= "checkpartymove" then return orig(vm, row, ...) end
      return C.after(function() C.try("field_moves.script", answer, vm, row) end, nil, nil, orig(vm, row, ...))
    end)
  else
    C.warnOnce("field_moves.gen3_script", "the script commands were not found")
  end

  -- HM BADGES: the engine's own field moves (the party menu, water, waterfalls,
  -- diving, FLY) ask this for the move's Badge
  local FM = FieldMoves()
  if FM and type(FM.hasBadge) == "function" then
    C.patch(FM, "hasBadge", function(orig, ctx, key, ...)
      if K.badgeless() then return true end
      return orig(ctx, key, ...)
    end)
  else
    C.warnOnce("hm_badges.gen3", "the field moves were not found")
  end

  -- FORGET HMS: every "forget a move?" path -- battle, TMs, tutors, RARE CANDY,
  -- the Move Relearner, and all three summary screens -- asks this one
  -- function whether the move is an HM's
  local Mons = req("src.core.game3.pokemon")
  if Mons and type(Mons.isHmMove) == "function" then
    C.patch(Mons, "isHmMove", function(orig, ...)
      if C.on("forget_hms") then return false end
      return orig(...)
    end)
  else
    C.warnOnce("forget_hms.gen3", "the HM move check was not found")
  end

  -- BIGGER BAG: every pocket stacks to 999 (the cart's quantity field holds
  -- it); the pocket ROW counts stay the cart's -- see README
  if ItemsData and ItemsData.slotMax then
    C.patch(ItemsData, "slotMax", function(orig, pocket)
      local n = orig(pocket)
      if not C.on("bigger_bag") then return n end
      return math.max(tonumber(n) or 99, 999)
    end)
  end

  -- FAST POKECENTER.  The nurse is the cart's own script, so the seam is
  -- script.command.  A session opens when a nurse's script starts
  -- (G.isNurseScript), and closes when that script ends.
  --
  --   FAST  the first message is shown, then the box closes and the heal
  --         runs; the question is answered YES for the player
  --   NOW   no text at all
  --
  -- Everything that is not text runs untouched: the ball machine, the heal and
  -- her bow (an applymovement of its own on the GBA games).  Afterwards the
  -- player turns around, so the next step does not walk straight back into the
  -- counter.
  local nurse = nil
  local CtxM = req("src.core.game3.scripting.ctx")
  local VAR_RESULT = (CtxM and CtxM.VAR_RESULT) or 0x800D
  local WAITS = { waitmessage = true, waitbuttonpress = true }

  local function answer(vm, value)
    if Flags and vm and vm.store then
      C.try("fast_pokecenter.answer", Flags.setVar, vm.store, vm.ctx, VAR_RESULT, value)
    end
  end

  mod.events:on("script.started", function(ev)
    local mode = K.nurseMode()
    nurse = nil
    if mode ~= "fast" and mode ~= "now" then return end
    local ctx = ev and ev.ctx
    local vm = ctx and (ctx.vm or ctx.runner)
    if G.isNurseScript(vm, ev and ev.key) then
      nurse = { mode = mode, shown = false, closed = false, healed = false }
    end
  end)

  mod.events:on("script.ended", function()
    if not nurse then return end
    local healed = nurse.healed
    nurse = nil
    -- not when nothing happened (FireRed's quest log replay ends here at once)
    if healed then G.turnPlayerAround() end
  end)

  mod.hooks:wrap("script.command", function(next, ctx, op, row)
    local s = nurse
    if not s then return next(ctx, op, row) end
    local vm = ctx and (ctx.vm or ctx.runner)
    -- the question never reaches the player: YES is 1 from a yes/no box, and
    -- row 0 of FireRed and LeafGreen's YES / NO list
    if op == "yesnobox" then
      answer(vm, 1)
      return false
    end
    if op == "multichoice" or op == "multichoicedefault" then
      answer(vm, 0)
      return false
    end
    if op == "message" then
      if s.mode == "fast" and not s.shown then
        s.shown = true
        return next(ctx, op, row)
      end
      if not s.closed then
        s.closed = true
        if s.shown then next(ctx, "closemessage", { op = "closemessage" }) end
      end
      return false
    end
    if WAITS[op] then
      -- the one message FAST shows is waited for until it has printed
      if s.mode == "fast" and s.shown and not s.waited then
        s.waited = true
        return next(ctx, op, row)
      end
      return false
    end
    if op == "dofieldeffect" then s.healed = true end
    return next(ctx, op, row)
  end)

  -- REMATCH: a beaten trainer's flag is cleared for one talk, so the cart's
  -- own trainer script runs the battle; the flag is set again when that
  -- script ends, won or lost
  local TrainerSight = req("src.core.game3.trainer_sight")
  local restoreFlag = nil
  mod.events:on("script.ended", function()
    if restoreFlag then
      local st = store()
      if Flags and st then C.try("rematch.restore_flag", Flags.setFlag, st, nil, restoreFlag, true) end
      restoreFlag = nil
    end
    K.pendingRematch = nil
  end)

  mod.hooks:wrap("world.talk", function(next, game, eo)
    local mode = C.opt("rematch")
    if (mode ~= "normal" and mode ~= "training") or not (TrainerSight and Flags) then
      return next(game, eo)
    end
    local tid = TrainerSight.getTrainerId(eo)
    local st, Space = store()
    local ctx = Space and Space.vm and Space.vm.ctx
    if not tid or tonumber(tid) == 0 or not st then return next(game, eo) end
    local okD, beaten = C.check("rematch.beaten", TrainerSight.isDefeated, eo, st, ctx)
    if not (okD and beaten) then return next(game, eo) end
    local Message = req("src.ui.game3.message")
    local Choice = req("src.ui.game3.choice")
    if not (Message and Choice) then return next(game, eo) end
    -- `hold` keeps the question on screen under the YES/NO box (the field's
    -- own message + yesnobox pair); without it the line closed first and
    -- the box asked nothing
    Message.show("Would you like a rematch?", { hold = true, done = function()
      Choice.yesNo(function(yes)
        C.try("rematch.close", Message.close)
        if yes then
          local fid = Flags.trainerFlagId(tid)
          C.try("rematch.clear_flag", Flags.setFlag, st, nil, fid, false)
          restoreFlag = fid
          if mode == "training" then
            local curve = isRse() and K.STORY_LEVELS.rse or K.STORY_LEVELS.frlg
            K.pendingRematch = { training = true,
              anchor = K.trainingAnchor(curve, badgeCount(), partyLevels()) }
          end
        end
        next(game, eo)
      end)
    end })
  end)

  G.installChooseLead(mod)

  -- RUNNING SHOES (B TO RUN): the game's own Running Shoes, without having
  -- been handed them.
  --
  -- Player.canDash is the one place the GBA games decide whether holding B
  -- runs (pret field_player_avatar; player.lua Player.update asks it each
  -- step).  Vanilla it needs the Running Shoes flag, then refuses
  -- underwater and wherever running is not allowed: indoor maps (the map
  -- header's allowRunning) and Player.runningDisallowed's tiles -- long
  -- grass, hot springs, Pacifidlog's logs, Fortree's bridges, MB_NO_RUNNING.
  -- With B TO RUN it answers yes without the flag AND in all of those
  -- places, with or without the real shoes: you can run anywhere you can
  -- walk.  Only underwater, the bike and surfing still say no -- the game
  -- has no run there.  Everything after -- the run step, its speed, its
  -- animation -- is the game's own, so the sprite runs exactly as it does
  -- with the real shoes.  (Player.runningDisallowed itself is untouched: the
  -- Acro Bike's tile rules ask the bike's own copy of it.)
  --
  -- (0.1.2 rebuilt the step itself after the game had started it as a
  -- walk, which made Emerald's sprite flicker between the run and a fast
  -- walk.)
  local Player = req("src.core.game3.player")
  if Player and type(Player.canDash) == "function" then
    C.patch(Player, "canDash", function(orig, ...)
      if C.opt("running_shoes") ~= "b" then return orig(...) end
      -- the field must be up, as vanilla requires
      if not store() then return false end
      if Player.underwater or Player.biking or Player.surfing then return false end
      return true
    end)
  else
    C.warnOnce("running_shoes.gen3", "the running-shoes check was not found")
  end

  -- TOGGLE RUN: Player.update decides `run` from B being held, then hands it
  -- to Player.tryMove (its only caller).  With TOGGLE RUN on, the latch
  -- (lib/common.lua: a B press on the free field flips it) decides instead,
  -- through the same canDash check.  The bike is left alone: its own B is
  -- the Acro Bike's hop.
  if Player and type(Player.tryMove) == "function" then
    C.patch(Player, "tryMove", function(orig, dir, game, run, input, ...)
      if not Player.biking and K.toggleRunOn() then
        local ok, can = C.check("toggle_run.canDash", Player.canDash)
        run = (K.runLatched and ok and can) and true or false
      end
      return orig(dir, game, run, input, ...)
    end)
  else
    C.warnOnce("toggle_run.gen3", "Player.tryMove was not found")
  end

  -- HIDDEN ITEM SHINE: on the ground layer, under the sprites
  local FieldEffects = req("src.core.game3.field_effects")
  if FieldEffects then
    local function shine(camX, camY)
      if C.on("hidden_shine") then C.draw("hidden_shine.gen3", drawShine, camX, camY) end
    end
    C.patch(FieldEffects, "drawBehind", function(orig, camX, camY, ...)
      return C.after(shine, camX, camY, orig(camX, camY, ...))
    end)
  end

  -- GAMBLE ODDS (LUCKY): a spin that drew no payout bias draws once more
  local FrlgSlots = req("src.core.game3.slot_machine")
  if FrlgSlots and FrlgSlots.calcBias then
    C.patch(FrlgSlots, "calcBias", function(orig, st, ...)
      local b = orig(st, ...)
      if C.opt("gamble_odds") == "lucky" and b == 0 then b = orig(st, ...) end
      return b
    end)
  end
  local RseSlots = req("src.core.game3.rse.slot_machine")
  if RseSlots and RseSlots.trySelectBiasRegular then
    C.patch(RseSlots, "trySelectBiasRegular", function(orig, self, ...)
      local which = orig(self, ...)
      if C.opt("gamble_odds") == "lucky" and which == 5 then which = orig(self, ...) end
      return which
    end)
  end

  -- SELECT SWITCH on the field party menu: SELECT starts the move,
  -- SELECT (or A) on the second mon swaps them, B cancels
  local PartyMenu = req("src.ui.game3.party_menu")
  if PartyMenu then
    C.patch(PartyMenu, "handleInput", function(orig, input, ...)
      local plain = input and not PartyMenu._battle and not PartyMenu._item
        and not PartyMenu._onChoose and not PartyMenu._onSelect
      if plain and input:wasPressed("select") and K.selectSwitch() then
        local party = (PartyMenu._session and PartyMenu._session.party)
          or (session() and session().party) or {}
        if PartyMenu.mode == "list" and #party > 1 and (PartyMenu.cursor or 7) <= #party then
          PartyMenu.switchFrom = PartyMenu.cursor
          PartyMenu.mode = "switch"
          C.try("sfx.party_select", playSe3, "SE_SELECT")
          return
        end
        if PartyMenu.mode == "switch" then
          -- SELECT finishes the swap exactly as A would
          local proxy = setmetatable({
            wasPressed = function(_, b) if b == "a" then return true end
              if b == "select" then return false end
              return input:wasPressed(b) end,
          }, { __index = function(_, k)
            local v = input[k]
            if type(v) == "function" then return function(_, ...) return v(input, ...) end end
            return v
          end })
          return orig(proxy, ...)
        end
      end
      return orig(input, ...)
    end)
  end

  -- SHOP BAG COUNT, Ruby and Sapphire only on the GBA.
  --
  -- Emerald, FireRed and LeafGreen show how many of an item you own while you
  -- choose how many to buy.  Ruby and Sapphire never got that box, so it is
  -- given to them: the same moment, the same words, their own frame and font.
  -- Their quantity and price box stands where Emerald's IN BAG does (tiles 1-12,
  -- rows 11-12), so this one goes just above it.  They have no such line in
  -- their text either, so the words are the mod's.  The other three games are
  -- left exactly as they are.
  --
  -- (Up to 1.7.3 every GBA game had a count while browsing the list instead.)
  local ShopMenu = req("src.ui.game3.shop_menu")
  if ShopMenu and ShopMenu.draw then
    local IN_BAG = { left = 1, top = 7, width = 12, height = 2 }
    local function drawInBag()
      local Window = req("src.ui.game3.window")
      local Font3 = req("src.ui.game3.frlg_font")
      local Bag = req("src.core.game3.bag")
      local s = ShopMenu._session or session()
      local bag = bagOf(s)
      if not (Window and Font3 and Bag and bag and ShopMenu._itemId) then return end
      local count = tostring(tonumber(Bag.get(bag, ShopMenu._itemId)) or 0)
      local x, y = IN_BAG.left * 8, IN_BAG.top * 8
      Window.stdFrame(Window.template(IN_BAG.left, IN_BAG.top, IN_BAG.width, IN_BAG.height))
      Window.printPx("IN BAG:", x, y)
      -- the number sits against the right edge, as the price below it does
      local w = Font3.measure and Font3.measure(count) or 6 * #count
      Window.printPx(count, x + IN_BAG.width * 8 - w, y)
    end
    local function inBag()
      -- _nativeShopPolicy is the Ruby / Sapphire shop's own skin; decorations
      -- are never bought by the number, so they never reach "qty"
      if C.on("shop_count") and ShopMenu.open and ShopMenu._rse and ShopMenu._nativeShopPolicy
          and ShopMenu.state == "qty" then
        C.draw("in_bag.rs", drawInBag)
      end
    end
    C.patch(ShopMenu, "draw", function(orig, ...)
      return C.after(inBag, nil, nil, orig(...))
    end)
  end
end

return G
