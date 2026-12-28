-- Hazy Memory: a fog of war for the overworld, for Generation 1, 2 and 3 of
-- the recomp.
--
-- One circle, counted in map cells round the player. What has been inside it is
-- shown, and stays clear for good. All the rest is fog: no ground, nobody in
-- sight, only the silhouettes of buildings.
--
-- The fog is a drawing. Nothing about the world changes under it: trainers,
-- items, wild Pokemon, scripts and collision are the game's own.
--
--   lib/memory         what has been cleared, map by map, kept in the save file
--   lib/fog            the radius, the mask, the fog and its shader
--   lib/landmarks      which cells are buildings (landmark_data: the lists)
--   lib/clock          day or night, for NIGHT FOG, from the game or other mods
--   lib/view3d         the fog in Papermon's 3D; what is remembered in any 3D view
--   lib/gen1 gen2 gen3 where each engine draws its ground and its people
--   lib/minimap        the round map (lib/terrain: its picture)
--   lib/achievements   for Recomp Achievements, if it is installed (lib/atlas: how
--                      much of each map is left; atlas_data: how much there is)

local mod = ...

-- ------- the mod namespace
--
-- lib/ modules are loaded with mod:read + load: a mod directory is not on
-- package.path and may live inside a mounted archive. Each is handed V.
local V = { mod = mod }

local modules = {}
function V.require(name)
  if modules[name] ~= nil then return modules[name] end
  local source = mod:read("lib/" .. name .. ".lua")
  if not source then error("hazy_memory: lib/" .. name .. ".lua is missing -- reinstall the mod", 0) end
  local chunk, err = load(source, "=hazy_memory/lib/" .. name)
  if not chunk then error("hazy_memory: lib/" .. name .. " did not compile: " .. tostring(err), 0) end
  modules[name] = chunk(V)
  return modules[name]
end

-- ------- options

mod.options:define({
  { key = "enabled",  label = "HAZY MEMORY",   type = "toggle", default = true },
  { key = "level",    label = "FOG",           type = "choice", default = "foggy",
    choices = { { "THIN", "thin" }, { "FOGGY", "foggy" }, { "DENSE", "dense" } } },
  { key = "nightFog", label = "NIGHT FOG",     type = "toggle", default = false },
  { key = "minimap",  label = "SHOW MINI-MAP", type = "choice", default = "start",
    choices = { { "OFF", "off" }, { "START MENU", "start" }, { "OVERWORLD", "world" }, { "BOTH", "both" } } },
  { key = "size",     label = "MAP SIZE",      type = "choice", default = "medium",
    choices = { { "SMALL", "small" }, { "MEDIUM", "medium" }, { "LARGE", "large" } } },
  { key = "theme",    label = "MAP THEME",     type = "choice", default = "poke",
    choices = { { "POKE BALL", "poke" }, { "GREAT BALL", "great" },
                { "ULTRA BALL", "ultra" }, { "MASTER BALL", "master" } } },
  { key = "corner",   label = "MAP CORNER",    type = "choice", default = "topleft",
    choices = { { "TOP LEFT", "topleft" }, { "TOP RIGHT", "topright" },
                { "BOTTOM LEFT", "bottomleft" }, { "BOTTOM RIGHT", "bottomright" } } },
})

function V.option(key, default)
  local ok, value = pcall(mod.options.get, mod.options, key)
  if not ok or value == nil then return default end
  return value
end

-- ------- logging, and calls that must never take the game down

V.warnings = {}
function V.warn(label, err)
  V.warnings[#V.warnings + 1] = tostring(label) .. ": " .. tostring(err)
  mod.log:warn("%s", tostring(label) .. ": " .. tostring(err))
end

local warned = {}
function V.warnOnce(label, err)
  if warned[label] then return end
  warned[label] = true
  V.warn(label, err)
end

function V.try(label, fn, ...)
  local depth = love.graphics.getStackDepth and love.graphics.getStackDepth()
  local ok, a = pcall(fn, ...)
  if ok then return a end
  while depth and love.graphics.getStackDepth() > depth do love.graphics.pop() end
  V.warnOnce(label, a)
  return nil
end

-- ------- the engine and the other mods

function V.engine(name)
  local ok, module = pcall(require, name)
  return ok and type(module) == "table" and module or nil
end

function V.other(id)
  local ok, found = pcall(mod.find, mod, id)
  return ok and found or nil
end

function V.version()
  local GameVersion = V.engine("src.core.GameVersion")
  return GameVersion and GameVersion.get and GameVersion.get() or nil
end

local generation = tonumber(mod.generation)
if not generation then
  local GameVersion = V.engine("src.core.GameVersion")
  generation = GameVersion and GameVersion.generation and GameVersion.generation() or 1
end
V.generation = generation

V.memory = V.require("memory")
V.atlas = V.require("atlas")
V.achievements = V.require("achievements")
V.clock = V.require("clock")
V.landmarks = V.require("landmarks")
V.fog = V.require("fog")
V.view3d = V.require("view3d")
V.terrain = V.require("terrain")
V.minimap = V.require("minimap")

-- ------- the arm of this generation
--
-- Mods reloaded in a running game (the dev build's F5) find our wraps already
-- in the engine: they are handed the new V instead of being made twice.
local function anchor(module)
  local live = rawget(module, "hazyMemory")
  if live then
    live.V = V
    return true
  end
  module.hazyMemory = { V = V }
  return false
end

V.arm = V.require("gen" .. generation)
local ok, err = pcall(V.arm.install, anchor)
if not ok then V.warn("install", err) end

mod.hooks:wrap("render.hud", function(next, game, viewport)
  next(game, viewport)
  -- the wraps that must sit outside every other mod's go in on the first frame
  local live = V.arm.anchorModule and rawget(V.arm.anchorModule, "hazyMemory")
  if live and live.hooks then V.try("hooks", live.hooks) end
  V.try("minimap", V.minimap.draw, viewport)
  V.try("achievements", V.achievements.frame)
end)

mod.hooks:wrap("save.write", function(next, ...)
  V.try("save", V.memory.flush)
  return next(...)
end)

V.try("achievements", V.achievements.install)

-- ------- for other mods (see README, "For mod makers")

mod.exports.apiVersion = 1
-- fn() -> "day" / "night", true (night) / false, an hour 0-23, or nil: no answer
mod.exports.registerTimeSource = function(id, fn) V.clock.register(id, fn) end
mod.exports.unregisterTimeSource = function(id) V.clock.unregister(id) end
mod.exports.isNight = function() return V.clock.isNight() end
-- how far the player sees now, in map cells
mod.exports.radius = function() return V.fog.radius() end
-- has the player cleared this cell of this map?
mod.exports.isCleared = function(mapId, x, y)
  local grid = V.memory.grid(mapId)
  return grid ~= nil and V.memory.has(grid, x, y)
end
-- keep this actor in sight over the fog (a scene of yours is moving it)
mod.exports.keepInSight = function(actor) V.fog.show(actor) end
