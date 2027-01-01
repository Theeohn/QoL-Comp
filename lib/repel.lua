-- QoL Comp / repel: REPEL PROMPT (2.0.0), on every game.
--
-- When a Repel runs out the games only say so.  With this on they also ask whether
-- to use another one, as Black 2 and White 2 came to do: the kind that was used last
-- if there is one left, or else the weakest in the Bag.  Nothing is asked with none
-- in the Bag.  YES uses it by the game's own way for it, so the steps, the Bag and
-- the line are the game's.
--
-- Each game has its own end of a Repel, so each has its own small arm here:
--   ids     weakest first
--   count   how many are in the Bag
--   name    what the game calls it

local V = ...
local C = V.core

local M = {}

local last    -- the kind used last, as far as this run of the game knows

local function req(name)
  local ok, m = C.check(name, require, name)
  return ok and type(m) == "table" and m or nil
end

-- the one to offer, and the question
local function offer(arm, ...)
  if not C.on("repel_prompt") then return nil end
  local pick
  if last and arm.count(last, ...) > 0 then pick = last end
  for _, id in ipairs(arm.ids) do
    if not pick and arm.count(id, ...) > 0 then pick = id end
  end
  if not pick then return nil end
  return pick, (pick == last and "Use another" or "Use a"), arm.name(pick, ...)
end
M.offer = offer

local function used(line)
  return function(name, item) return tostring(name) .. " used the" .. line .. item .. "." end
end

-- ------- Red, Blue, Yellow

local function gen1()
  local OW, TextBox = req("src.world.OverworldController"), req("src.render.TextBox")
  local Effects, Bag = req("src.inventory.ItemEffects"), req("src.inventory.Bag")
  local arm = { ids = { "REPEL", "SUPER_REPEL", "MAX_REPEL" } }
  function arm.count(id, game) return tonumber(game.save.inventory and game.save.inventory[id]) or 0 end
  function arm.name(id, game)
    local def = game.data.items and game.data.items[id]
    return def and def.name or id:gsub("_", " ")
  end
  C.patch(Effects, "use", function(orig, data, save, id, ...)
    return C.after(function()
      if (id == "REPEL" or id == "SUPER_REPEL" or id == "MAX_REPEL") and (save.repelSteps or 0) > 0 then last = id end
    end, nil, nil, orig(data, save, id, ...))
  end)
  C.patch(OW, "onStepComplete", function(orig, self, ...)
    local game = V.game or req("src.core.Game")
    local save = game and game.save
    local ends = save and save.repelSteps == 1
    return C.after(function()
      if not ends or save.repelSteps ~= 0 then return end
      local box = game.stack and game.stack:top()
      if type(box) ~= "table" or getmetatable(box) ~= TextBox or box.choice then return end
      local id, ask, name = offer(arm, game)
      if not id then return end
      local done = box.onDone
      box.onDone = function()
        game.stack:push(TextBox.new(game, ask .. "\n" .. name .. "?", nil, { choice = function(yes)
          if yes then
            local how, lines = Effects.use(game.data, save, id, nil, nil, nil, self)
            if how == "consumed" then
              Bag.remove(save, id, 1, game.data)
              if type(lines) == "table" and lines[1] then
                game.stack:push(TextBox.new(game, lines[1], done))
                return
              end
            end
          end
          if done then done() end
        end }))
      end
    end, nil, nil, orig(self, ...))
  end)
end

-- ------- Gold, Silver, Crystal

local function gen2()
  local World, TextBox = req("src.world.gen2.World"), req("src.render.TextBox")
  local arm = { ids = { "REPEL", "SUPER_REPEL", "MAX_REPEL" } }
  function arm.count(id, world) return tonumber((world.game.save.inventory or {})[id]) or 0 end
  function arm.name(id, world)
    local def = world.game.data.items and world.game.data.items[id]
    return def and def.name or id:gsub("_", " ")
  end
  local line = used("\n")
  C.patch(World, "useRepel", function(orig, self, id, ...)
    return C.with(function(how) if how == "repel_used" then last = id end end, orig(self, id, ...))
  end)
  C.patch(World, "repelWoreOff", function(orig, self, ...)
    local id, ask, name = offer(arm, self)
    if not id then return orig(self, ...) end
    local game = self.game
    self:showText(self:romLine("_RepelWoreOffText"), function()
      game.stack:push(TextBox.new(game, ask .. "\n" .. name .. "?", nil, { choice = function(yes)
        if yes and self:useRepel(id) == "repel_used" then
          local player = game.save.player
          self:showText(line(type(player) == "table" and player.name or game.save.playerName or "You", name))
        end
      end }))
    end)
  end)
end

-- ------- the GBA games

local function gen3()
  local Steps, Use = req("src.core.game3.step_events"), req("src.core.game3.item_use")
  local Bag, Items = req("src.core.game3.bag"), req("src.core.game3.items_data")
  local Message, Choice = req("src.ui.game3.message"), req("src.ui.game3.choice")
  local arm = { ids = { 86, 83, 84 } }
  function arm.count(id, session)
    local n = Bag.get(session.bag, id)
    return tonumber(type(n) == "table" and n.qty or n) or 0
  end
  function arm.name(id) return Items.displayName(id) end
  C.patch(Use, "useField", function(orig, session, bag, id, ...)
    local function done(ok, why, ...)
      if ok and why == "repel" then last = Items.toNumericId(id) or id end
      return ok, why, ...
    end
    return done(orig(session, bag, id, ...))
  end)
  C.patch(Steps, "onRepelStep", function(orig, session, game, ...)
    local function done(wore, ...)
      if wore ~= true or type(session) ~= "table" then return wore, ... end
      local event = Steps._queue and Steps._queue[#Steps._queue]
      if type(event) ~= "table" or event.type ~= "repel_wore_off" then return wore, ... end
      local id, ask, name = offer(arm, session)
      if not id then return wore, ... end
      local run = event.run
      event.run = function(onDone)
        run(function()
          Message.show(ask .. " " .. name .. "?", { hold = true, done = function()
            Choice.yesNo(function(yes)
              C.try("repel.close", Message.close)
              local ok, _, text
              if yes then ok, _, text = Use.useField(session, session.bag, id, nil) end
              if ok and text then return Message.show(text, { done = onDone }) end
              onDone()
            end)
          end })
        end)
      end
      return wore, ...
    end
    return done(orig(session, game, ...))
  end)
end

-- ------- HeartGold and SoulSilver: the end is common script 2022

local function gen4()
  local Events, Inventory = req("src.core.game4.field.Events"), req("src.core.game4.Inventory")
  local OVER, BANK, LINE = 2022, 40, 65
  local arm = { ids = { 79, 76, 77 } }
  function arm.count(id, game) return Inventory.count(game.player, id) or 0 end
  function arm.name(id, game) return Inventory.name(game.cart, id) end
  local line = used(" ")
  -- (KEEP TMS has its seam in Inventory.use already, and a function takes only one of
  -- ours: it says so from there what was used, M.used)
  function M.used(id)
    if id == 79 or id == 76 or id == 77 then last = id end
  end
  C.patch(Events, "begin", function(orig, self, id, ...)
    if id ~= OVER or self.thread then return orig(self, id, ...) end
    local game = self.game
    local pick, ask, name = offer(arm, game)
    if not pick then return orig(self, id, ...) end
    return self:play(nil, function()
      coroutine.yield("text", game.dialogue:message(BANK, LINE))
      if coroutine.yield("text", ask .. " " .. name .. "?", true)
          and Inventory.use(game.player, pick) then
        coroutine.yield("text", line(game.player.name or "You", name))
      end
    end)
  end)
end

-- ------- Black and White

local function gen5()
  local Repel, Inventory = req("src.core.game5.Repel"), req("src.core.game5.Inventory")
  local arm = { ids = { 79, 76, 77 } }
  function arm.count(id, g) return Inventory.count(g.player, id) or 0 end
  function arm.name(id, g) return g.text:get(54, id) end
  C.patch(Repel, "use", function(orig, g, id, ...)
    return C.with(function(ok) if ok then last = id end end, orig(g, id, ...))
  end)
  C.patch(Repel, "step", function(orig, g, ...)
    local p = g.player
    if p.repelSteps ~= 1 then return orig(g, ...) end
    local id, ask, name = offer(arm, g)
    if not id then return orig(g, ...) end
    p.repelSteps = nil
    g:event(function()
      g:say(g.text:get(263, 0, true))
      if g:ask(ask .. " " .. name .. "?") then Repel.use(g, id) end
    end)
    return true
  end)
end

local ARMS = { gen1, gen2, gen3, gen4, gen5 }

function M.install()
  last = nil
  ARMS[V.generation]()
end

-- for the headless suite
function M.reset(id) last = id end

return M
