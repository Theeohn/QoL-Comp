-- QoL Comp / lbutton: "L is A", for every game.
--
-- The GBA games, HeartGold and SoulSilver have this in their own OPTIONS (BUTTON
-- MODE): L is still L, and presses A as well.  This is the same for the games that
-- have no such option, and saves setting it in those that do, by the engine's own
-- means for it (Input:setButtonAlias).
--
-- From Ruby on L is a button of the game, and the alias is all there is to do
-- (installLater).  On the GBA games a BUTTON MODE of LR stands: there the player has
-- asked for L to turn pages.  In FireRed and LeafGreen L no longer opens HELP while
-- this is on, as with their own L=A; R still does.
--
-- Red to Crystal never had an L.  There it is the left bumper of a controller (LB, L1), the keyboard's L (Q), and an L on
-- the touch screen, where the Game Boy games have none.  The recomp has SPEED - on
-- the bumper in these games; while this is on it is L there, as it is in the GBA
-- games, and SPEED - is on the left trigger.
--
-- Input's own tables of what a button does are changed after every
-- Input:applyBindings (the options were read, a button was rebound) and put back
-- when the toggle goes off.

local V = ...
local C = V.core

local M = {}

local GameVersion, Input, Touch, Map

-- The input code is one for all games and outlives a boot, so a game that this
-- mod isn't for has to find it the way it was
-- (and WoobOS's screens turn their pages, pockets and Boxes with L: there it is
-- only that, or one press would do two things)
local function presses(game) return not V.common.woobScreen(game or V.game) end

local function on()
  if not C.on("l_is_a") then return false end
  if GameVersion and type(GameVersion.generation) == "function" then
    return GameVersion.generation() == V.generation
  end
  return true
end

-- ------- a controller

local changed = nil       -- { table, key, what it was, ... }, or nil: nothing is

local function set(tbl, key, value)
  if type(tbl) ~= "table" or tbl[key] == value then return end
  local n = #changed
  changed[n + 1] = { tbl, key, tbl[key] }
  tbl[key] = value
end

-- whoever holds the button right now lets go of what it was, and has to press
-- it again for what it is
local function letGo(input, source, button)
  for btn, sources in pairs(input.sources or {}) do
    if sources[source] then input:sourceRelease(btn, source) end
  end
  if button and type(input.padSuppress) == "table" then input.padSuppress[button] = true end
end

local function put(input)
  changed = {}
  set(input.padBindings, "leftshoulder", "l")
  set(input.padActions, "leftshoulder", nil)
  set(input.explicitPadActions, "leftshoulder", nil)
  for _, e in ipairs(input.padPoll or {}) do
    if e.button == "leftshoulder" then set(e, "btn", "l") end
  end
  -- a controller the system has no layout for: its buttons are numbers, and the
  -- fifth is where the bumper usually is.  One the player has bound stays theirs
  if Map and Map.RAW_BUTTON_BINDINGS and type(Map.rawBindings) == "function"
      and Map.rawBindings() == Map.RAW_BUTTON_BINDINGS then
    for index, name in pairs(Map.RAW_TO_GAMEPAD_BUTTON or {}) do
      if name == "leftshoulder" and (input.joyBindings or {})[index] == nil
          and (input.joyActions or {})[index] == nil then
        set(input.joyBindings, index, "l")
        letGo(input, "joy:" .. index)
      end
    end
  end
  letGo(input, "pad:leftshoulder", "leftshoulder")
end

local function takeBack(input)
  local list = changed
  changed = nil
  for i = #list, 1, -1 do
    local c = list[i]
    c[1][c[2]] = c[3]
    if c[1] == input.joyBindings then letGo(input, "joy:" .. c[2]) end
  end
  letGo(input, "pad:leftshoulder", "leftshoulder")
end

-- ------- the touch screen
--
-- The Game Boy games have no L there.  While the toggle is on they get one, in
-- the place and with the picture the GBA games have it (no R: it would do
-- nothing), and it can be moved like the others.

local BUTTONS = { "a", "b", "start", "select", "l" }
local CONTROLS = { "dpad", "a", "b", "start", "select", "hotbar", "l" }
local shown = false

local function touchSync()
  if not Touch then return end
  local want = on()
  if want == shown then return end
  -- (a finger that is on the button when it goes away)
  if not want and Touch.held and Touch.held.l then Touch:reset() end
  shown = want
  Touch.layoutW, Touch.layoutH = nil, nil
end

-- ------- every frame: has the toggle changed?

local aliased = false

function M.sync(game)
  if Input then
    local want = on()
    if want and not changed then put(Input)
    elseif changed and not want then takeBack(Input) end
    -- (Input:reset forgets it)
    want = want and presses(game)
    if want or aliased then Input:setButtonAlias("l", want and "a" or nil) end
    aliased = want
  end
  touchSync()
end

-- ------- Ruby to White

local function lrMode(session)
  local Options = C.engine("src.core.game3.options")
  return Options ~= nil and type(Options.lrMode) == "function" and type(session) == "table"
    and Options.lrMode(session) == true
end

local function installLater()
  if not Input then return end
  if V.generation == 3 then
    local Game3, Help = C.engine("src.core.Game3"), C.engine("src.ui.game3.help_system")
    -- the game sets the alias itself every frame, by its BUTTON MODE
    C.patch(Game3, "_aliasLA", function(orig, self, ...)
      return C.after(function()
        if not (on() and self.input and self.input.setButtonAlias) then return end
        if not presses(self) then self.input:setButtonAlias("l", nil)
        elseif not lrMode(self.session) then self.input:setButtonAlias("l", "a") end
      end, nil, nil, orig(self, ...))
    end)
    C.patch(Help, "update", function(orig, game, ...)
      local input = game and game.input
      if not Help.open and on() and input and input:wasPressed("l") and not input:wasPressed("r") then return false end
      return orig(game, ...)
    end)
    return
  end
  local mine = false
  C.onFrame(function(game)
    local want = on() and presses(game)
    if want or mine then Input:setButtonAlias("l", want and "a" or nil) end
    mine = want
  end)
  V.mod.events:on("session.ending", function() Input:setButtonAlias("l", nil) end)
end

function M.install()
  GameVersion = C.engine("src.core.GameVersion")
  Input = C.engine("src.core.Input")
  Touch = C.engine("src.core.TouchControls")
  Map = C.engine("src.core.GamepadMap")
  if V.generation >= 3 then return installLater() end

  if Input then
    C.patch(Input, "applyBindings", function(orig, self, ...)
      changed = nil                       -- (it builds all its tables anew)
      return C.after(M.sync, nil, nil, orig(self, ...))
    end)
  end
  if Touch then
    C.patch(Touch, "buttons", function(orig, self, ...)
      if on() then return BUTTONS end
      return orig(self, ...)
    end)
    C.patch(Touch, "controls", function(orig, self, ...)
      if on() then return CONTROLS end
      return orig(self, ...)
    end)
  end
  C.onFrame(M.sync)
  M.sync()
end

return M
