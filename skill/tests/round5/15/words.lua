-- A garden. The host has the flowers, each with a number, and the program says what a flower does.
-- The host sends `load` with what is in the garden, and then starts the program. That garden is plain data:
--   { flowers = { { number = 1, asleep = false, values = { ... } }, ... }, program = { ... }, things = { ... } }
-- A new one needs only the numbers. `look("save")` gives the same for a file.
return { name = "garden", kit = 4, goes_on = true, saves = true, uses = { "library" }, setup = function(app)
  local state = { flowers = {} }                       -- what was loaded
  local thing_of, number_of = app.memory(), app.memory()
  local asleep = app.memory()                          -- by number
  local after = app.memory()                           -- values to give once the first lines are done
  local now = app.memory()                             -- now.fresh: there are flowers whose first lines aren't done

  app.setting { name = "height", kind = "number", from = 0, start = 0, help = "How high it is." }
  app.word { name = "grow", help = "Makes a flower so much higher.", example = "grow 2",
    takes = { { "much", "number", from = 0 } }, sets = { "height" },
    run = function(me, much)
      if me == app.program() then app.fail("Only a thing can grow. Put `grow` into the lines of `flower`.") end
      me.height = app.plus(me.height, much)
    end }

  local function name_of(thing) return app.text(thing):match("[^.]+$") end
  local function flower(n)                             -- the thing, if it is there
    local thing = thing_of[n]
    if thing and not app.gone(thing) then return thing end
  end

  -- One of Tell's values as plain data, and back. A thing is the number of its flower or its name there, and for
  -- a part also the way to it. What can't be saved goes into `lost`, and what isn't there yet into `missing`
  local function plain(v, lost)
    local kind = app.kind(v)
    if kind == "number" or kind == "text" or kind == "yes or no" then return v end
    if v == app.nothing or kind == "thing" and app.gone(v) then return { is = "nothing" } end
    local r = { is = kind }
    if kind == "list" then
      for _, x in ipairs(v) do
        if not (app.kind(x) == "thing" and app.gone(x)) then r[#r + 1] = plain(x, lost) end
      end
    elseif kind == "named" then
      for _, name in ipairs(v.order) do r[#r + 1] = { name, plain(v.by[name], lost) } end
    elseif kind == "time" then
      r.of = {}
      for unit, n in pairs(v) do r.of[unit] = n end
    elseif kind == "thing" then
      r.way = {}
      while app.outer(v) do
        table.insert(r.way, 1, name_of(v))
        v = app.outer(v)
      end
      r.number = number_of[v]
      if not r.number then r.name = name_of(v) end
    else
      lost[#lost + 1] = app.what(v)
    end
    return r
  end
  local function find(p)
    local thing
    if p.number then thing = flower(p.number) else thing = app.things(p.name)[1] end
    for _, name in ipairs(p.way) do
      local part
      for _, x in ipairs(thing and app.parts(thing) or {}) do
        if name_of(x) == name then part = x end
      end
      thing = part
    end
    return thing
  end
  local function back(p, missing)
    if type(p) ~= "table" then return p end
    if p.is == "nothing" then return app.nothing end
    if p.is == "thing" then
      local thing = find(p)
      if not thing then missing[#missing + 1] = p end
      return thing or app.nothing
    end
    local r, by = {}, {}
    if p.is == "time" then
      for unit, n in pairs(p.of) do r[unit] = n end
      return app.time(r)
    elseif p.is == "list" then
      for i, x in ipairs(p) do r[i] = back(x, missing) end
      return app.list(r)
    end
    for i, x in ipairs(p) do r[i], by[x[1]] = x[1], back(x[2], missing) end
    return app.named(r, by)
  end

  -- One by one, so a wrong value harms no other. A value that holds a thing which isn't there yet comes later
  local function give(what, values, at_last)
    for name, p in pairs(values or {}) do
      local missing = {}
      local v = back(p, missing)
      if missing[1] and not at_last then
        after[what] = after[what] or {}
        after[what][name] = p
      else
        local ok, why = app.give(what, { [name] = v })
        if not ok then app.tell("print", why) end
      end
    end
  end

  -- Puts the flowers that were never there. One that is gone, because the program lost its lines, comes back by itself
  local function put_missing()
    local new, wrong = {}, nil
    for _, o in ipairs(state.flowers) do
      if not thing_of[o.number] then
        local thing, why = app.put("flower", nil, o.number)
        if thing then
          thing_of[o.number], number_of[thing] = thing, o.number
          new[#new + 1] = o
        else wrong = why end
      end
    end
    if wrong then app.tell("print", wrong) end
    for _, o in ipairs(new) do                         -- by now all are there, for a value may be any of them
      local thing = thing_of[o.number]
      now.fresh = true
      give(thing, o.values)
      if asleep[o.number] and o.values then            -- its first lines are done, but it mustn't grow by them
        after[thing] = {}
        for name, p in pairs(o.values) do after[thing][name] = p end
      end
    end
  end

  app.puts(function(name) return name:lower() == "flower" end)
  app.event { name = "load", takes = { { "garden", "any" } }, lasts = true,
    run = function(garden) state = garden end }
  app.on("start", function()
    now.fresh = true
    for _, o in ipairs(state.flowers) do asleep[o.number] = o.asleep or nil end
    put_missing()
    give(app.program(), state.program)
  end)
  app.on("replaced", put_missing)
  local had = app.memory()                             -- other things of the program that got their values
  app.on("new", function(thing, n)
    if n ~= nil or app.outer(thing) then return end
    local name = name_of(thing)
    if not had[name] then
      had[name] = true
      give(thing, (state.things or {})[name])
    end
  end)

  -- New lines of a flower that sleeps: it does the first ones, so what was typed counts, and sleeps on
  app.on("anew", function(thing)
    after[thing] = nil
    if number_of[thing] and asleep[number_of[thing]] then app.let_go(thing) end
  end)
  app.on("after step", function()
    for n in pairs(asleep) do
      local thing = flower(n)
      if thing and not app.held(thing) then app.hold(thing) end
    end
    if now.fresh then
      now.fresh = false
      for what, values in pairs(after) do
        if what == app.program() or not app.gone(what) then give(what, values, true) end
        after[what] = nil
      end
    end
  end)

  local function known(n)
    for _, o in ipairs(state.flowers) do
      if o.number == n then return true end
    end
    app.tell("print", "There is no flower with the number " .. app.text(n) .. ".")
  end
  app.event { name = "sleep", takes = { { "number", "number" } }, run = function(n)
    if not known(n) then return end
    asleep[n] = true
    if flower(n) and not now.fresh then app.hold(flower(n)) end   -- a fresh one after this step
  end }
  app.event { name = "wake", takes = { { "number", "number" } }, run = function(n)
    if not known(n) then return end
    asleep[n] = nil
    if flower(n) then app.let_go(flower(n)) end
  end }

  local function height_of(o)                          -- one that is gone keeps its last height
    local thing = thing_of[o.number]
    if thing then return thing.height end
    return (o.values or {}).height or 0
  end
  app.offers { name = "garden", run = function()
    local r = {}
    for i, o in ipairs(state.flowers) do
      r[i] = { number = o.number, height = height_of(o), asleep = asleep[o.number] == true }
    end
    table.sort(r, function(a, b) return a.number < b.number end)
    return r
  end }

  -- `before` is what was loaded: a value that this program has no line for stays in the save
  local function heights(thing, way, r, rows)          -- a height without a line has no row
    local name = way .. "height"
    if not rows[name] then r[name], rows[name] = thing.height, true end
    for _, part in ipairs(app.parts(thing)) do heights(part, way .. name_of(part) .. ".", r, rows) end
  end
  local function saved(what, before, lost)
    local r, rows = {}, {}
    for _, row in ipairs(app.card(what) or {}) do
      rows[row.name] = true
      local v = row.now
      if v == nil then v = row.waits end               -- its line hasn't had its turn yet
      if v ~= nil then r[row.name] = plain(v, lost) end
    end
    if what ~= app.program() then heights(what, "", r, rows) end
    for name, p in pairs(before or {}) do
      if not rows[name] then r[name] = p end
    end
    return r
  end
  app.offers { name = "save", run = function()
    local lost, flowers, things = {}, {}, {}
    for i, o in ipairs(state.flowers) do
      local values = {}
      if flower(o.number) then values = saved(flower(o.number), o.values, lost)
      else
        for name, p in pairs(o.values or {}) do values[name] = p end
        values.height = height_of(o)
      end
      flowers[i] = { number = o.number, asleep = asleep[o.number] == true, values = values }
    end
    for name, values in pairs(state.things or {}) do things[name] = values end
    for _, thing in ipairs(app.things()) do
      if not number_of[thing] and not app.outer(thing) then
        local name = name_of(thing)
        things[name] = saved(thing, (state.things or {})[name], lost)
      end
    end
    return { flowers = flowers, things = things, program = saved(app.program(), state.program, lost), lost = lost }
  end }
end }
