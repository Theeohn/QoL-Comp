-- QoL Comp / compat: what QoL Comp does differently when WoobOS or OmniUI is
-- installed.  With neither, everything here stands idle.
--
-- OmniUI hides the game's screens and draws its own over them.  It takes any
-- screen it does not know for an ordinary menu, so this mod's pages (the QOL
-- COMP settings, EDIT START MENU, Gold's RELEARN list) are registered with it
-- and drawn by their own code, DECAPITALIZATION is applied to its text, and
-- RENAME is added to its PC.

local V = ...
local C = V.core

local M = {}

local function found(id)
  local mod = V.mod
  if not (mod and type(mod.find) == "function") then return nil end
  local ok, other = C.check("find." .. id, mod.find, id)
  return ok and type(other) == "table" and other or nil
end

-- OmniUI is installed and drawing (its own "overlay" switch can turn it off)
function M.omniOn()
  if not found("omni_ui") then return false end
  local loader = V.game and V.game.mods
  local all = loader and loader.modOptions
  local opts = type(all) == "table" and all.omni_ui
  return not (type(opts) == "table" and opts.overlay == false)
end

-- Is one of OmniUI's screens that turns pages with L what has the buttons?
-- (Gen 1 and 2: the GBA games have no L is A here)
local MARKS = { "__omniUiControlsAttached", "__omniUiStorageAttached", "__omniUiPlayerPcAttached",
  "__omniUiPokedexAttached", "__omniUiShopAttached", "__storageController" }
function M.omniPaging(game)
  if not M.omniOn() then return false end
  local stack = game and game.stack
  local top = stack and stack.top and stack:top()
  if type(top) ~= "table" then return false end
  for _, mark in ipairs(MARKS) do
    if top[mark] then return true end
  end
  return false
end

-- a layer of WoobOS's own on the GBA games' screen stack
function M.woobLayer(layer)
  return type(layer) == "table" and type(layer.id) == "string"
    and layer.id:sub(1, 5) == "woob_"
end

-- ------- our own pages under OmniUI

function M.isOwnScreen(state)
  return type(state) == "table" and state.qolCompScreen == true
end

-- On the GBA games our page is a layer the game draws as well, under OmniUI's.
-- While OmniUI is showing it, the game's copy is left out (lib/ui.lua).
local shownAt, drawing = -1, false
local function clock() return love.timer and love.timer.getTime and love.timer.getTime() or 0 end
function M.pageShown() return not drawing and clock() - shownAt < 0.25 and M.omniOn() end

-- `w` x `h` is the room OmniUI gives a full page; ours is drawn in it at the
-- largest size that fits, whole pixels where there is room for them
function M.drawOwnScreen(_, state, w, h)
  local draw = type(state) == "table" and state.draw
  if type(draw) ~= "function" then return end
  local gen3 = V.generation == 3
  local sw, sh = gen3 and 240 or 160, gen3 and 160 or 144
  local scale = math.min(w / sw, h / sh)
  if scale >= 1 then scale = math.floor(scale) end
  local g = love.graphics
  g.push("all")
  g.translate(math.floor((w - sw * scale) / 2), math.floor((h - sh * scale) / 2))
  g.scale(scale, scale)
  g.setColor(1, 1, 1, 1)
  drawing = true
  local ok, err = pcall(draw, state)
  drawing = false
  shownAt = ok and clock() or -1
  g.pop()
  if not ok then C.warnOnce("omni_ui.page", err) end
end

-- ------- DECAPITALIZATION on OmniUI's text

local function decapped(text)
  if type(text) == "string" and C.on("decap") then return V.decap.cached(text) end
  return text
end

local function installText(layout)
  if type(layout) ~= "table" then return end
  for _, name in ipairs({ "drawText", "drawTextWrapped", "textWidth" }) do
    C.patch(layout, name, function(orig, text, ...)
      return orig(decapped(text), ...)
    end)
  end
end

-- ------- RENAME in OmniUI's PC
--
-- Its PC has its own list of actions, kept by a controller it hangs on the
-- game's PC screen; the row is added to that one controller.

local RENAME_ID = "qol_comp_rename"
local patched = setmetatable({}, { __mode = "k" })

local function monOf(entry)
  if type(entry) ~= "table" then return nil end
  return type(entry.raw) == "table" and entry.raw or entry
end

local function renamable(mon)
  if type(mon) ~= "table" or mon.isEgg == true or mon.egg == true then return false end
  local A = V.arm and (V.arm.A or V.arm)
  return not (A and A.isEgg and A.isEgg(mon))
end

function M.addPcRename(ctrl)
  if type(ctrl) ~= "table" or patched[ctrl] then return end
  local actions, execute = ctrl.getAvailableActions, ctrl.executeAction
  if type(actions) ~= "function" or type(execute) ~= "function"
      or type(ctrl.getCurrentSelection) ~= "function" then
    return
  end
  patched[ctrl] = true
  local function selected(self) return monOf((self:getCurrentSelection())) end
  ctrl.getAvailableActions = function(self, ...)
    local list = actions(self, ...)
    if type(list) ~= "table" or not C.on("rename") or not renamable(selected(self)) then
      return list
    end
    local out = {}
    for _, act in ipairs(list) do
      if act.id == "cancel" then out[#out + 1] = { id = RENAME_ID, label = "RENAME" } end
      out[#out + 1] = act
    end
    if #out == #list then out[#out + 1] = { id = RENAME_ID, label = "RENAME" } end
    return out
  end
  ctrl.executeAction = function(self, id, ...)
    if id ~= RENAME_ID then return execute(self, id, ...) end
    local mon = selected(self)
    self.mode = "browse"
    local A = V.arm and (V.arm.A or V.arm)
    if not (mon and A and A.rename) then return end
    local function say(text)
      -- (its box has room for one line)
      self.message, self.messageTimer = tostring(text):gsub("%s*[\n\v\f]%s*", " "), 2
    end
    local ok, err = pcall(A.rename, V.game, mon, {
      say = say,
      after = function() if self.refresh then self:refresh() end end,
    })
    if not ok then
      C.warn("omni_ui.rename", err)
      say("RENAME isn't available here.")
    end
  end
end

-- the PC screen OmniUI's controller hangs on, while one is open
local function pcController()
  if V.generation == 3 then
    local Stack = C.engine("src.ui.game3.stack")
    local UI = C.engine("src.ui.game3.box_storage_ui")
    if not (Stack and Stack.has and Stack.has("box_storage")) then return nil end
    return UI and UI.__storageController
  end
  local states = V.game and V.game.stack and V.game.stack.states
  if type(states) ~= "table" then return nil end
  for i = #states, 1, -1 do
    local s = states[i]
    if type(s) == "table" and s.__storageController then return s.__storageController end
  end
  return nil
end

-- ------- install

local hooked = false

local function hookOmni()
  local omni = found("omni_ui")
  local api = omni and omni.exports
  if V.generation > 3 or hooked or type(api) ~= "table" or type(api.registerScreen) ~= "function" then return end
  hooked = true
  api.registerScreen("qol_comp_page", { match = M.isOwnScreen, draw = M.drawOwnScreen })
  installText(api.Layout)
  C.onFrame(function()
    local ctrl = pcController()
    if ctrl then M.addPcRename(ctrl) end
  end)
end

function M.install(mod)
  -- (whichever of the two loads first)
  mod.events:on("mods.loaded", function() C.try("omni_ui.hook", hookOmni) end)
  mod.events:on("game.ready", function() C.try("omni_ui.hook", hookOmni) end)
end

return M
