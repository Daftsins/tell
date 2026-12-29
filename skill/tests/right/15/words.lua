-- The flowers of a host, each with a number. One can sleep, and all of it can be saved. The parts for plain data are those of "Saving a program" in KIT.md
local function plain(app, v, number_of)
  local kind = app.kind(v)
  if kind == "number" or kind == "text" or kind == "yes or no" then return v end
  if v == app.nothing or kind == "thing" and app.gone(v) then return { is = "nothing" } end
  local r = { is = kind }
  if kind == "list" then for _, x in ipairs(v) do r[#r + 1] = plain(app, x, number_of) end
  elseif kind == "named" then for _, name in ipairs(v.order) do r[#r + 1] = { name, plain(app, v.by[name], number_of) } end
  elseif kind == "time" then r.of = {}; for unit, n in pairs(v) do r.of[unit] = n end
  elseif kind == "thing" and number_of[v] then r.number = number_of[v]
  else return { is = "nothing" } end
  return r
end
local function back(app, p, thing_of)
  if type(p) ~= "table" then return p end
  if p.is == "nothing" then return app.nothing end
  if p.is == "thing" then return thing_of[p.number] or app.nothing end
  local r, by = {}, {}
  if p.is == "time" then for unit, n in pairs(p.of) do r[unit] = n end return app.time(r) end
  if p.is == "list" then for i, x in ipairs(p) do r[i] = back(app, x, thing_of) end return app.list(r) end
  for i, x in ipairs(p) do r[i], by[x[1]] = x[1], back(app, x[2], thing_of) end
  return app.named(r, by)
end

return { name = "garden", kit = 4, goes_on = true, saves = true, uses = { "library" }, setup = function(app)
  local state = { program = {}, flowers = {} }
  local thing_of, number_of, asleep, fresh = app.memory(), app.memory(), app.memory(), app.memory()
  app.setting { name = "height", kind = "number", from = 0, start = 0, help = "How high the flower is." }
  app.word { name = "grow", help = "Makes the flower higher.", example = "grow 2", sets = { "height" },
    takes = { { "much", "number" } }, run = function(me, much) me.height = app.plus(me.height, much) end }
  app.puts(function(name) return name == "flower" end)

  local function settle(n)
    local thing = thing_of[n]
    if not thing or app.gone(thing) then return end
    if asleep[n] then app.hold(thing) else app.let_go(thing) end
  end
  local function give(what, values)
    for name, v in pairs(values or {}) do
      local _, why = app.give(what, { [name] = back(app, v, thing_of) })
      if why then app.tell("print", why) end
    end
  end
  local function plant()
    for _, f in ipairs(state.flowers) do                             -- first all of them, for a value may be any flower
      local n = f.number
      if not thing_of[n] or app.gone(thing_of[n]) then
        local thing, why = app.put("flower", nil, n)
        if thing then thing_of[n], number_of[thing], asleep[n] = thing, n, f.asleep
        else app.tell("print", why) end
      end
    end
    for _, f in ipairs(state.flowers) do if thing_of[f.number] then give(thing_of[f.number], f.values) end end
    give(app.program(), state.program)
    fresh.yes = true
  end
  app.on("start", plant)
  app.on("after step", function()                                    -- by now their first lines are done, so they have their values
    if fresh.yes then fresh.yes = nil; for n in pairs(thing_of) do settle(n) end end
  end)
  app.event { name = "plant", takes = { { "state", "any" } }, lasts = true, run = function(new) state = new end }
  app.event { name = "sleep", takes = { { "flower", "number" } }, run = function(n) asleep[n] = true; settle(n) end }
  app.event { name = "wake", takes = { { "flower", "number" } }, run = function(n) asleep[n] = nil; settle(n) end }

  local function numbers()
    local r = {}
    for n, thing in pairs(thing_of) do if not app.gone(thing) then r[#r + 1] = n end end
    table.sort(r)
    return r
  end
  app.offers { name = "garden", run = function()
    local r = {}
    for i, n in ipairs(numbers()) do r[i] = { number = n, height = thing_of[n].height, asleep = asleep[n] == true } end
    return r
  end }
  local function saved(what)
    local r = {}
    for _, row in ipairs(app.card(what)) do
      local v = row.now
      if v == nil then v = row.waits end
      if v ~= nil then r[row.name] = plain(app, v, number_of) end
    end
    return r
  end
  app.offers { name = "save", run = function()
    local flowers = {}
    for i, n in ipairs(numbers()) do flowers[i] = { number = n, asleep = asleep[n], values = saved(thing_of[n]) } end
    return { program = saved(app.program()), flowers = flowers }
  end }
end }
