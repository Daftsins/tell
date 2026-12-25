-- the tests on any Lua. No files and no system here: whoever runs it hands over H (host.lua for a Lua with files, luau.lua
-- for programs built ahead of time) with
--   source(path), expected(path), files(folder, ending), file(path), out(line), make(T, source, options): what `start` of a run needs (`load` in
--   host.lua), program(app, source) and from_file(app, source): what the compiler made, loaded; sound(app, source): the same for a sound
-- A suite is a file that gives { main = function(H), slips = function(H), long = "long" or "longest" if its main takes long, small = { [app] = { name = source } }, app = its stand-in }.
-- Every small program a suite starts stands in its `small`, so it can be built ahead. `app` is what the words.lua of an app gives (kit.lua), with words of its own.
return function(H)
  local count, failed, ran, names = 0, 0, {}, {}
  local need = H.file("need")(H.file)
  function H.module(path) return (path == "compiler" or path == "runtime" or path == "host" or path:find("^kit")) and need(path) or H.file(path) end      -- all other files stand alone
  function H.language()                                              -- the files of Tell itself
    local r = H.files("", ".lua")
    for _, folder in ipairs { "compiler", "kit" } do for _, path in ipairs(H.files(folder, ".lua")) do r[#r + 1] = path end end
    return r
  end
  H.compiler = H.module("compiler")

  -- apps by name: a folder in apps/, "print" (tests/print.lua: only that word), "none", or the path of a suite that brings its own stand-in
  local standins = { none = { name = "none", kit = 1, setup = function() end } }
  local function fetch(path)                                         -- a file of an app, for the kit: "library/words"
    local app = path:match("^(.*)/words$")
    if app == "print" then return H.file("tests/print") end
    return standins[app] or H.file("apps/" .. path)
  end
  function H.apps()
    local r = {}
    for _, path in ipairs(H.files("apps", "/tests.lua")) do r[#r + 1] = path:match("^apps/([^/]+)/tests%.lua$") end
    return r
  end
  function H.app_of(path) return path:match("^apps/([^/]+)/") or "print" end
  local function disk()                                              -- no test ever writes a real file
    local all = {}
    local function gone(n) return not all[n] and "/a/path: No such file or directory" or nil end
    return { read = function(n) return all[n] end, write = function(n, s, more) all[n] = (more and all[n] or "") .. s; return true end,
      delete = function(n) if gone(n) then return nil, gone(n) end all[n] = nil; return true end,
      rename = function(n, to) if gone(n) then return nil, gone(n) end all[to], all[n] = all[n], nil; return true end }
  end
  -- a runtime with that app in it and nobody who runs it
  function H.runtime(app, hear) return H.module("host").runtime({ apps = { app } }, fetch, hear) end
  function H.vocabulary(app) return H.runtime(app).vocabulary end    -- all that this app brings, for the compiler
  -- A run (host.lua) with that app. options: as for `open`; files = false: there are none. Gives also its insides, the runtime of its first program,
  -- which only tests may look into, and `hears`: what is put in there later counts too. T.event and T.look are the `send` and `look` of the run; T.shown() is what an
  -- app with a screen writes on it.
  function H.open(app, options)
    local all = { apps = { app }, hears = {}, files = disk() }
    for k, v in pairs(options or {}) do all[k] = v or nil end
    all.hears.bug = all.hears.bug or function(detail) error("Tell itself: " .. tostring(detail), 0) end      -- never right, whatever the program says
    local run = H.module("host").open(all, fetch, function(T, source) return H.make(T, source, all) end)
    local T = run.next
    function T.event(...) run:send(...) end
    function T.look(name) return run:look(name) end
    if run.offers.shows then function T.shown() return table.concat(run:look("shows"), " | ") end end
    return run, T, all.hears
  end
  local OWN = { "clean", "word", "separate", "units", "language", "kit", "vocabulary", "plain", "names", "own", "mistakes", "time", "maths", "run", "once", "planted", "meant", "small", "rules", "shake", "differences", "sound", "sound_page", "suggest" }
  local function apps(only) return only and { not only:find("/") and only or nil } or H.apps() end
  function H.suites(only)                                            -- all, or those of one app, or one of Tell's own: "tests/names"
    local r = {}
    if not only then for _, name in ipairs(OWN) do r[#r + 1] = "tests/" .. name end elseif only:find("/") then r[1] = only end
    for _, app in ipairs(apps(only)) do r[#r + 1] = "apps/" .. app .. "/tests" end
    for i, path in ipairs(r) do local s = H.module(path); r[i] = { path = path, suite = s }; if s.app then standins[path] = s.app end
      if type(s.small) == "function" then s.small = s.small(H) end end
    return r
  end

  local known, how = {}, {}                                          -- programs that can't work: their writers slipped. how: the one way each may fail
  for l in H.source("tests/known-failures.txt"):gmatch("[^\n]+") do
    local name, why, exact = l:match("^(%S+) %-%- (.-) %-%- (.+)$")
    if name then known[name], how[name] = why, exact else H.out("FAIL tests/known-failures.txt  this line needs ` -- why -- how it fails`: " .. l); failed = failed + 1 end
  end
  H.known = known

  function H.check(name, ok, note)
    count = count + 1
    note = tostring(note or "")
    if known[name] and not ok and not ran[name] and note ~= how[name] then
      failed = failed + 1; H.out(("FAIL %s  it is known to fail, but not like this: %s"):format(name, note))
    elseif known[name] and not ran[name] then
      H.out(ok and ("%s works now: take it off tests/known-failures.txt"):format(name) or ("known  %s  %s"):format(name, known[name]))
    elseif known[name] or not ok then                                -- a known one checked twice would hide the second failure
      failed = failed + 1; H.out(("FAIL %s  %s"):format(name, known[name] and "is checked twice" or note))
    end
    ran[name] = true
  end
  function H.try(name, fn)                                           -- a throw is a failure of that one, and the rest goes on
    local ok, err = pcall(fn)
    if not ok then H.check(name, false, "it threw: " .. (type(err) == "table" and err.text or tostring(err))) end
  end

  -- Park and Miller 1988, "Random number generators: good ones are hard to find". Every step stays exact in a double.
  local function seeded(s)
    return function(a, b)
      s = s * 16807 % 2147483647
      local value = s / 2147483647
      if not a then return value end
      if not b then a, b = 1, a end
      return a + math.floor(value * (b - a + 1))
    end
  end
  H.seeded = seeded
  function H.fresh(seed, app, options)                               -- one that does the same every time, on every Lua
    local all = { patience = H.module("patience").by_clock(function() return 0 end), chance = seeded(seed) }
    for k, v in pairs(options or {}) do all[k] = v end
    return H.open(app, all)
  end
  function H.begin(run, path) return run:start(H.source(path)) end
  -- a patience whose clock goes up `tick` seconds each time somebody asks
  function H.ticking(tick)
    local clock = 0
    return tick and H.module("patience").by_clock(function() clock = clock + tick; return clock end) or nil
  end
  -- plays a small program. Gives its insides, what was told, and the run
  function H.small(app, source, steps, tick)
    local run, T, hears = H.fresh(7, app, { patience = H.ticking(tick) })
    local told = {}
    hears.problem = function(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
    local ok, line, text = run:start(source)
    if not ok then return T, ("line %d: %s"):format(line, text), run end
    for _ = 1, steps do run:step(); if T.shown then T.shown() end end      -- a screen asks its live lines each time
    return T, table.concat(told, " | "), run
  end
  -- play.lua, with a fresh one. out(line). more: more options for `open`. Gives whether there was a problem, the insides and the run
  function H.play(app, source, out, seconds, options, more)
    local run, T
    local bad = H.module("play").play(function(hears)
      local all = { hears = hears }
      for k, v in pairs(more or {}) do all[k] = v end
      run, T = H.fresh(7, app, all)
      return run
    end, source, out, seconds, options)
    return bad, T, run
  end
  -- planted mistakes: { name, source, "line 2: what is told", fix = { a line it shows, ... } }. With such a line in the place of the
  -- wrong one the program has to compile. A line that brings a second one is written "if x > 3\n  jump". Without `fix`: `why` not.
  function H.planted(app, list)
    local function compile(source) return H.compiler.compile(source, H.vocabulary(app)) end
    for _, m in ipairs(list) do
      H.try(m[1], function()
        local ok, line, text = compile(m[2])
        local got = ok and "no mistake" or ("line %d: %s"):format(line, text)
        local wrong = got ~= m[3] and ("gives `%s` and should give `%s`"):format(got, m[3])
        if not wrong and not m.fix and not m.why then wrong = "it shows no line that works, and doesn't say why not" end
        for _, fix in ipairs(not wrong and m.fix or {}) do
          if not text:find(fix:match("^[^\n]*"), 1, true) then wrong = ("`%s` isn't in the message"):format(fix) break end
          local r, n = {}, 0
          for raw in (m[2] .. "\n"):gmatch("(.-)\n") do
            n = n + 1; r[n] = raw
            if n == line then local indent = raw:match("^%s*"); r[n] = indent .. fix:gsub("\n", "\n" .. indent) end
          end
          local fine, l, t = compile(table.concat(r, "\n"))
          if not fine then wrong = ("with `%s` it says: line %d: %s"):format(fix, l, t) break end
        end
        H.check(m[1], not wrong, wrong)
      end)
    end
  end

  local seen = {}
  function H.programs(folder)
    local r = H.files(folder, ".tell")
    if #r == 0 then H.check(folder, false, "there are no programs in this folder") end
    for _, path in ipairs(r) do seen[path] = true end
    return r
  end
  function H.name(path) return path:match("([^/]+/[^/]+)%.tell$") end
  function H.result_path(path)                                       -- apps/x/tests/hard/a.tell -> apps/x/tests/expected/hard/a.txt
    local app, rest = path:match("^(apps/[^/]+/)(.*)$")
    return (app or "") .. "tests/expected/" .. (rest or path):gsub("^tests/", ""):gsub("%.tell$", "") .. ".txt"
  end
  function H.result(path, got)                                       -- is this what was written down? If not, where it goes wrong
    if H.record == H.name(path) then H.write(H.result_path(path), got) end
    local want = H.expected(H.result_path(path))
    if want == got then return true end
    if not want then return false, "it has no expected result in " .. H.result_path(path), true end
    local a, b, n = (want .. "\n"):gmatch("(.-)\n"), (got .. "\n"):gmatch("(.-)\n"), 0
    while true do
      n = n + 1
      local x, y = a(), b()
      if x ~= y or not x then return false, ("line %d should be `%s` and is `%s`"):format(n, x or "(the end)", y or "(the end)") end
    end
  end

  function H.run(part, only)                                         -- gives back whether all went well
    local ok, all = pcall(H.suites, only)
    if not ok then H.check("the suites", false, "they don't load: " .. tostring(all)); all = {} end
    if ok and not only and #H.apps() == 0 then H.check("apps", false, "there are no apps with a tests.lua") end
    for _, s in ipairs(all) do
      local fn = s.suite[part]                                       -- `long` and `longest` run beside the others, as parts of their own
      if part == "long" or part == "longest" then fn = s.suite.long == part and s.suite.main or nil elseif part == "main" and s.suite.long and not only then fn = nil end
      if fn then
        local fine, err = pcall(fn, H)
        H.check("the whole of " .. s.path, fine, "it stopped halfway: " .. (type(err) == "table" and err.text or tostring(err)))
      end
    end
    if part == "main" then
      local belongs = {}
      for path in pairs(seen) do belongs[H.result_path(path)] = true end
      for _, app in ipairs(apps(only)) do names[#names + 1] = "apps/" .. app .. "/tests/expected" end
      if not only then names[#names + 1] = "tests/expected" end
      for _, folder in ipairs(names) do for _, path in ipairs(H.files(folder, ".txt")) do
        if not belongs[path] then H.check(path, false, "this expected result belongs to no program") end
      end end
      names = {}
      for name in pairs(known) do names[#names + 1] = name end
      table.sort(names)
      for _, name in ipairs(only and {} or names) do if not ran[name] then known[name] = nil; H.check(name, false, "is on tests/known-failures.txt, but it never ran") end end
    end
    H.out(("%s: %d checks, %d failed"):format(part, count, failed))
    return failed == 0
  end
  return H
end
