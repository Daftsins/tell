-- A garden. The host says which flowers there are, and the lines under `flower` say what each of them does.
--
-- The host sends `load` before each `start`, with what `save` gave, or for a new garden with
-- { flowers = { { number = 1 }, { number = 2 } } }. The events `sleep` and `wake` take a flower's number.
-- `garden` and `save` are there to look at.
return { name = "garden", kit = 4, goes_on = true, saves = true, uses = { "library" }, setup = function(app)
  app.setting { name = "height", kind = "number", from = 0, start = 0, help = "How high it is." }
  app.word { name = "grow", help = "Makes it so much higher.", example = "grow 2", sets = { "height" },
    takes = { { "by", "number", from = 0 } },
    run = function(me, by) me.height = app.plus(app.fits("height", me.height), by) end }

  -- What is saved goes by a key: a flower's number, the name of any other thing, and EDGE for the left edge
  local EDGE = 0
  local state = {}                                     -- what the host loaded
  local thing_of, number_of = app.memory(), app.memory()
  local kept = app.memory()
  kept.numbers = {}                                    -- of all flowers, in their order
  kept.asleep = {}                                     -- by number
  kept.slept = {}                                      -- by number: what it had when it fell asleep
  kept.waiting = {}                                    -- by key: saved values of what isn't there yet
  kept.fresh = {}                                      -- by key: saved values, until the first lines are done
  kept.left = {}                                       -- by key: saved values that no line gives any more

  local function there(n)
    local thing = thing_of[n]
    if thing and not app.gone(thing) then return thing end
  end
  local function own_name(thing) return app.text(thing):match("[^.]+$") end
  local function key_of(thing)
    while app.outer(thing) do thing = app.outer(thing) end
    if thing == app.program() then return EDGE end
    return number_of[thing] or app.text(thing)
  end

  -- One of Tell's values as plain data, and back. What can't be saved goes into `lost`
  local function is_gone(v) return app.kind(v) == "thing" and app.gone(v) end
  local function plain(v, lost)
    local kind = app.kind(v)
    if kind == "number" or kind == "text" or kind == "yes or no" then return v end
    if v == app.nothing or is_gone(v) then return { is = "nothing" } end
    local r = { is = kind }
    if kind == "list" then
      for _, x in ipairs(v) do
        if not is_gone(x) then r[#r + 1] = plain(x, lost) end
      end
    elseif kind == "named" then                        -- like `price."apple" = 5`
      for _, name in ipairs(v.order) do
        if not is_gone(v.by[name]) then r[#r + 1] = { name, plain(v.by[name], lost) } end
      end
    elseif kind == "time" then
      r.of = {}
      for unit, n in pairs(v) do r.of[unit] = n end
    elseif app.name(v) then                            -- `flower`: all flowers there are
      r.is, r.name = "name", app.name(v)
    elseif kind == "thing" then                        -- a certain one, or a part of it
      r.key, r.path = key_of(v), {}
      while app.outer(v) do
        table.insert(r.path, 1, own_name(v))
        v = app.outer(v)
      end
    else
      lost[#lost + 1] = app.what(v)
    end
    return r
  end
  local function back(p)
    if type(p) ~= "table" then return p end
    if p.is == "name" then return app.called(p.name) or app.nothing end
    if p.is == "thing" then
      local thing
      if type(p.key) == "number" then thing = there(p.key) else thing = app.thing(p.key) end
      for _, name in ipairs(p.path) do
        local part
        for _, one in ipairs(thing and app.parts(thing) or {}) do
          if own_name(one) == name then part = one end
        end
        thing = part
      end
      return thing or app.nothing
    end
    local r, by = {}, {}
    if p.is == "time" then
      for unit, n in pairs(p.of) do r[unit] = n end
      return app.time(r)
    elseif p.is == "list" then
      for i, x in ipairs(p) do r[i] = back(x) end
      return app.list(r)
    elseif p.is == "named" then
      for i, x in ipairs(p) do r[i], by[x[1]] = x[1], back(x[2]) end
      return app.named(r, by)
    end
    return app.nothing
  end

  -- Saved values are given twice: before the first lines, which then go by them, and once more when these
  -- are done. Else a `grow 2` or a `list += me` in them would count again with each load
  local function give(thing, key, values, tells)
    local left = {}
    for name, v in pairs(values) do                    -- one by one, so a wrong one harms no other
      local _, why = app.give(thing, { [name] = back(v) })
      if why then
        left[name] = v
        if tells then app.tell("print", why) end
      end
    end
    kept.left[key] = left
  end
  local function begin(thing, key)
    local values = kept.waiting[key]
    if not values then return end
    kept.waiting[key], kept.fresh[key] = nil, { thing = thing, values = values }
    give(thing, key, values)
  end

  -- What a thing and its parts have reached, as plain data, and how the first values are typed
  local function reached(thing, key, lost)
    local values, typed, old = {}, {}, kept.slept[key]
    local function look(what, path)
      for _, row in ipairs(app.card(what) or {}) do
        local name, v = path .. row.name, row.now
        if v == nil then v = row.waits end             -- its line hasn't had its turn yet
        if typed[name] == nil then
          typed[name] = row.typed or false
          if old and old.typed[name] ~= typed[name] then
            -- typed anew while it sleeps: that line is still to come, and it counts. So nothing is saved
          elseif v ~= nil then values[name] = plain(v, lost)
          elseif old then values[name] = old.values[name] end
        end
      end
      local name = path .. "height"                    -- a setting without a line has no row
      if typed[name] == nil and (what.height or 0) ~= 0 then values[name] = what.height end
      if what ~= app.program() then
        for _, part in ipairs(app.parts(what)) do look(part, path .. own_name(part) .. ".") end
      end
    end
    look(thing, "")
    return values, typed
  end
  local function saved(thing, key, lost)
    local fresh = kept.fresh[key]
    if fresh then return fresh.values end              -- just loaded, so nothing is new
    local values, typed = reached(thing, key, lost)
    for name, v in pairs(kept.left[key] or {}) do
      if values[name] == nil and typed[name] == nil then values[name] = v end
    end
    return values
  end

  local function settle(n)                             -- lets one stand still that sleeps
    local thing = there(n)
    if kept.asleep[n] and thing and not app.held(thing) then
      local values, typed = reached(thing, n, {})
      kept.slept[n] = { values = values, typed = typed }
      app.hold(thing)
    end
  end

  -- The flowers are put there by the host's numbers. All other things begin by themselves
  app.puts(function(name) return name == "flower" end)
  local function put_missing()                         -- first all of them, for a value may hold any
    local new, why = {}, nil
    for _, n in ipairs(kept.numbers) do
      if not thing_of[n] then
        local thing, wrong = app.put("flower", nil, n)
        if thing then
          thing_of[n], number_of[thing] = thing, n
          new[#new + 1] = n
        else why = why or wrong end
      end
    end
    for _, n in ipairs(new) do begin(thing_of[n], n) end
    return why
  end
  app.on("start", function()
    for _, flower in ipairs(state.flowers or {}) do
      local n = flower.number
      table.insert(kept.numbers, n)
      kept.asleep[n] = flower.asleep or nil
      kept.waiting[n] = flower.values
    end
    table.sort(kept.numbers)
    for name, values in pairs(state.things or {}) do kept.waiting[name] = values end
    kept.waiting[EDGE] = state.program
    local why = put_missing()
    if why then app.tell("print", why) end
    begin(app.program(), EDGE)
  end)
  app.on("replaced", put_missing)                      -- there may be lines for them only now
  app.on("new", function(thing)
    if thing == app.program() or app.outer(thing) then return end
    local name = app.text(thing)
    if name ~= "flower" then begin(thing, name) end
  end)
  app.on("anew", function(thing) kept.fresh[key_of(thing)] = nil end)   -- what is typed now counts
  app.on("after step", function()
    if next(kept.fresh) then
      local fresh = kept.fresh
      kept.fresh = {}
      for key, one in pairs(fresh) do
        if key == EDGE or not app.gone(one.thing) then give(one.thing, key, one.values, true) end
      end
    end
    for _, n in ipairs(kept.numbers) do settle(n) end  -- after loading, when its first lines are done
  end)

  app.event { name = "load", takes = { { "state", "any" } }, lasts = true,
    run = function(new) state = new end }
  local function known(n)
    for _, other in ipairs(kept.numbers) do
      if other == n then return true end
    end
    app.tell("print", "There is no flower with the number " .. app.text(n) .. ".")
    return false
  end
  app.event { name = "sleep", takes = { { "number", "number" } }, run = function(n)
    if known(n) then
      kept.asleep[n] = true
      settle(n)
    end
  end }
  app.event { name = "wake", takes = { { "number", "number" } }, run = function(n)
    if known(n) then
      kept.asleep[n], kept.slept[n] = nil, nil
      if there(n) then app.let_go(there(n)) end
    end
  end }

  local function height_of(n)
    local fresh, thing = kept.fresh[n], there(n)
    if fresh and fresh.values.height then return fresh.values.height end
    for _, row in ipairs(app.card(thing) or {}) do
      if row.name == "height" then
        if row.now ~= nil then return row.now end
        if row.waits ~= nil then return row.waits end
      end
    end
    return thing.height
  end
  app.offers { name = "garden", run = function()
    local r = {}
    for _, n in ipairs(kept.numbers) do
      if there(n) then
        r[#r + 1] = { number = n, height = height_of(n), asleep = kept.asleep[n] == true }
      end
    end
    return r
  end }
  -- Plain data for `load`. If anything stands in `lost`, that can't be saved
  app.offers { name = "save", run = function()
    local lost, flowers, things = {}, {}, {}
    for _, n in ipairs(kept.numbers) do
      local thing = there(n)
      flowers[#flowers + 1] = { number = n, asleep = kept.asleep[n] == true,
        values = thing and saved(thing, n, lost) or kept.waiting[n] }
    end
    for name, values in pairs(kept.waiting) do         -- the program has no lines for these just now
      if type(name) == "string" then things[name] = values end
    end
    for _, thing in ipairs(app.things()) do
      if not app.outer(thing) and not number_of[thing] then
        local name = app.text(thing)
        things[name] = saved(thing, name, lost)
      end
    end
    return { flowers = flowers, things = things, program = saved(app.program(), EDGE, lost), lost = lost }
  end }
end }
