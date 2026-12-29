-- A setting that is in the host (`get` and `set`) does the same as one that Tell keeps. An app is loaded a second time with its settings put into a table
-- of the test, and then both do the same programs, with keys, clicks and answers by a chance that always begins alike: every program of the repo that
-- starts, and those that tests/cards_all.lua puts together by chance, with `x` and `y` in the host too.
-- At some moments both get a new program: the same again, one that is refused, and one in which all begins anew. After each step both have told the same
-- and show the same. Small programs worked out by hand: tests/cards.lua
local STEPS, EVERY = 200, 40                                         -- so each program is replaced five times
local LEAST = 118                                                    -- programs that start, as in tests/replace_all.lua
local HOSTED = "in the host: "
local APPS = 8                                                       -- so many of these have such settings, their own or of one they use, counted 2026-12-26
-- A place that moves along can't be in the host, for there only the host can move the parts. In the programs by chance nobody asks where a part is
-- app -> settings, its own or of an app that it uses: here both are of the games
local ALSO = { ["tests/cards_all"] = { x = true, y = true } }

-- The app `d`, with a `get` and a `set` for each setting it has. also: those that move along and are in the host too, see ALSO. The host has an object for each thing from the moment it is new until it is gone, so
-- whoever asks too early or too late breaks
local function moved(d, also)
  local r = {}
  for k, v in pairs(d) do r[k] = v end
  r.kit = math.max(3, d.kit)                                         -- `get` and `set` came with kit 3. An app of a later one has more to call
  function r.setup(app)
    -- which object is whose is in the memory of the app, so it is as it was if a program isn't taken. What is in them isn't: a program that isn't
    -- taken and writes something there would be seen
    local which, objects = app.memory(), {}
    local function give(t) objects[#objects + 1] = {}; which[t] = #objects end
    app.on("new", function(t) if not which[t] then give(t) end end)
    local function object(t)
      if t == app.program() and not which[t] then give(t) end        -- it may be asked for in the moment `start`
      return objects[which[t]]
    end
    d.setup(setmetatable({ setting = function(s)
      if s.moves_along and not (also and also[s.name]) then return app.setting(s) end
      if s.get then return app.setting(s) end                        -- the app has it in a host of its own
      local own = {}
      for k, v in pairs(s) do own[k] = v end
      own.moves_along = nil
      function own.get(t) return object(t)[s.name] end
      function own.set(t, v) object(t)[s.name] = v end
      app.setting(own)
    end }, { __index = app }))
    app.on("gone", function(t) which[t] = nil end)
  end
  return r
end

local function programs(H) return H.module("tests/replace_all").programs(H) end
local function side_by_side(H, app, source, made)                    -- made: for each of the two, name -> a program. Gives the first thing that differs
  local all, runs = H.module("tests/replace_all"), {}
  for i, name in ipairs { app, HOSTED .. app } do
    runs[i] = all.open(H, name, made[i])
    runs[i].random = H.seeded(#source + 3)
    runs[i].run:start("alone")
  end
  local function each(fn) for i, r in ipairs(runs) do fn(r, made[i]) end end
  local function replace(name, times)
    each(function(r, programs_of)
      if name ~= "alone" then programs_of[name] = all.all_anew(programs_of[name == "anew" and "alone" or "broken"], times) end
      local ok, line, text = r.run:replace(name)
      r.out[#r.out + 1] = ("%s: %s %s %s"):format(name, tostring(ok), tostring(line), tostring(text))
    end)
  end
  local times, NEXT = 0, { "alone", "breaks", "anew" }
  for i = 1, STEPS do
    if i % EVERY == 7 then times = times + 1; replace(NEXT[times % 3 + 1], times) end
    each(function(r) all.input(r.run, r.random); r.run:step(); all.look(r) end)
    local a, b = runs[1].out, runs[2].out
    for k = 1, math.max(#a, #b) do if a[k] ~= b[k] then
      return ("step %d: `%s`, and in the host `%s`"):format(i, tostring(a[k]), tostring(b[k])) end end
    each(function(r) r.out = {} end)
  end
end

-- What `by_host` in runtime.lua does with `testing`, which says that a test is going on. A `get` sets it for its own time, and then the test it came from goes
-- on, or the lines that are in none. { what, the program, what is told }: worked out by hand, and the same without a host
local TIME = "This takes time, so it can't stand in a test or in a line that stays up to date. Do it first and give what comes back a name."
local SLOW = 'teach slow\n  wait 1s\n  give 1\n'
local ASKS = {
  { "a `while` that asks one, and then for a word that takes time", SLOW .. 'print "a"\ncat\n  size = 3\n  while size is 3 and slow is 1\n    print "never"', "a | ! line 7: " .. TIME },
  { "and in the lines of a thing", SLOW .. 'cat\n  size = 3\n  every 1s\n    while size is 3 and slow is 1\n      print "never"', "! line 7: " .. TIME },
  { "a `repeat while` is in no test, so there it may wait", SLOW .. 'cat\n  size = 3\n  repeat while size < 5 and slow is 1\n    size += 1\n    print size\n  print "done"', "4 | 5 | done" },
  { "lines that ask one, and then wait", SLOW .. 'cat\n  size = 3\n  n = size + 1\n  wait 1s\n  print n size\n  size += slow\n  print size', "4 3 | 4" },
  { "a loop that asks one, and lines in it that wait", 'cat\n  size = 3\n  repeat while size < 5\n    size += 1\n    wait 1s\n    print size\n  print "done"', "4 | 5 | done" },
}
local function asks(H)
  for name in pairs(ALSO["tests/cards_all"]) do
    H.check(("in the host: `%s` is in it by chance"):format(name), H.runtime(HOSTED .. "tests/cards_all").settings[name].get ~= nil and H.runtime(HOSTED .. "games").settings[name].get == nil) end
  H.check("in the host: `size` is in it", H.runtime(HOSTED .. "tests/cards_all").settings.size.get ~= nil and H.runtime("tests/cards_all").settings.size.get == nil)
  for _, c in ipairs(ASKS) do for _, app in ipairs { "tests/cards_all", HOSTED .. "tests/cards_all" } do H.try(app .. ": " .. c[1], function()
    local out, hears = {}, {}
    function hears.print(...) out[#out + 1] = table.concat({ ... }, " ") end
    function hears.problem(line, text) out[#out + 1] = ("! line %s: %s"):format(tostring(line), text) end
    local run = H.open(app, { hears = hears })
    local ok, line, text = run:start(c[2])
    if not ok then error(("line %s: %s"):format(tostring(line), text), 0) end
    for _ = 1, 3 * 60 do run:step() end
    local told = table.concat(out, " | ")
    H.check(app .. ": " .. c[1], told == c[3], ("gives `%s` and should give `%s`"):format(told, c[3]))
  end) end end
end

local function in_it(H, app)                                         -- the settings of an app that should be in the host, and those that are
  local want, there = {}, {}
  for name, s in pairs(H.runtime(app).settings) do if not s.moves_along then want[#want + 1] = name end end
  for name, s in pairs(H.runtime(HOSTED .. app).settings) do if s.get then there[#there + 1] = name end end
  table.sort(want); table.sort(there)
  return table.concat(want, " "), table.concat(there, " ")
end
local function main(H)
  asks(H)
  local started, with = 0, {}
  for _, p in ipairs(programs(H)) do H.try("in the host: " .. p[2], function()
    local app, source, made = p[1], H.source(p[2]), {}
    for i, name in ipairs { app, HOSTED .. app } do
      local T = H.runtime(name)
      made[i] = { alone = H.make(T, source, {}, name), broken = H.make(T, (H.module("tests/replace_all").broken(H, app, source)), {}, name) }
    end
    if not made[1].alone then return end                             -- it has a slip: tests/known-failures.txt
    started, with[app] = started + 1, true
    local differs = side_by_side(H, app, source, made)
    H.check("in the host: " .. p[2], not differs, differs)
  end) end
  H.check("in the host: enough programs", started >= LEAST, started)
  local count = 0
  for app in pairs(with) do
    local want, there = in_it(H, app)
    if want ~= "" then count = count + 1; H.check("in the host: all settings of " .. app, want == there, there .. ", and there should be " .. want) end
  end
  H.check("in the host: enough apps", count >= APPS, count)
  local chance = H.module("tests/cards_all")
  for i = 1, chance.PROGRAMS do H.try("in the host, by chance: " .. i, function()
    local p = chance.pair(i)
    local function get(round) return p.one[round] end
    local a, b = chance.play(H, p, true, get), chance.play(H, p, true, get, HOSTED .. "tests/cards_all")
    local differs = a == nil and "it doesn't start" or chance.differs(a, b)
    H.check("in the host, by chance: " .. i, not differs, differs and differs .. " in\n" .. table.concat(p.one, "\n=====\n"))
  end) end
end
local function small(H)
  local r, chance = {}, H.module("tests/cards_all")
  local function has(app, name, source) r[app] = r[app] or {}; r[app][name] = source end
  for _, p in ipairs(programs(H)) do
    local source = H.source(p[2])
    for _, app in ipairs { p[1], HOSTED .. p[1] } do has(app, p[2] .. ", alone", source); has(app, p[2] .. ", breaks", (H.module("tests/replace_all").broken(H, p[1], source))) end
  end
  for i = 1, chance.PROGRAMS do for round, source in ipairs(chance.pair(i).one) do has(HOSTED .. "tests/cards_all", ("%d, %d"):format(i, round), source) end end
  for i, c in ipairs(ASKS) do for _, app in ipairs { "tests/cards_all", HOSTED .. "tests/cards_all" } do has(app, "asks " .. i, c[2]) end end
  return r
end
return { main = main, small = small, long = "hosted", moved = function(d, app) return moved(d, ALSO[app]) end }
