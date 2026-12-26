-- inside.lua: all of Tell by one function, in a Lua without files, `require` and `debug`. Each program runs as always and so, and both have to do the
-- same, but for the line of a mistake that happens while it runs. tests/inside.sh does it in a process of its own, with nothing but the globals that KIT.md names.
local me = "tests/inside"
local CUT = { "io", "dofile", "loadfile", "require", "package", "debug" }
local app = { name = "bells", kit = 1, uses = { "library", "keys" }, setup = function(app)
  app.word { name = "crack", help = "Breaks.", run = function() local x; return x.y end }
  app.word { name = "slowly", help = "Takes its time.", takes_time = true, run = function() app.wait(app.time(0.1, "s")); app.tell("print", "slowly") end }
  app.event { name = "burst", run = function() local x; return x.y end }
end }
local FILES = { ["tools.tell"] = 'teach double n\n  give n * 2\nteach bad\n  y = 1 / 0', ["note.txt"] = "from a file" }
-- { what, app, program, and how many mistakes it tells while it runs }. In `bells` one more: `burst`, which the host sends
local PLAYS = {
  { "waits and rules", "library", 'n = 0\nevery 100ms\n  n += 1\nwhen n is 3\n  print "three"\nwhile n < 2\n  print "low {n}"\n  wait 40ms\ncat\n  wait 250ms\n  print "cat {n}"\nprint "end"', 0 },
  { "try, and a word that does itself", "library", 'teach down n\n  if n is 0\n    give 1 / 0\n  give down (n - 1)\ntry\n  print (down 5)\nelse\n  print it\ntry\n  wait 50ms\n  fail "mine"\nelse\n  print it', 0 },
  { "a mistake while it runs", "library", 'print "a"\ncat\n  wait 100ms\n  x = 1 / 0\nwait 200ms\nprint "b"\ny = 1 + "a".letters', 2 },
  { "the same mistake again and again", "library", 'n = 0\nevery 50ms\n  n += 1\n  x = n / 0\nwait 300ms\nprint n', 1 },
  { "the same in two things", "library", 'cat\n  x = 1 / 0\ndog\n  x = 1 / 0', 2 },
  { "a mistake in a test", "library", 'n = "a"\nwhen n > 5\n  print 1\nprint "on"', 1 },
  { "a remark while it runs", "library", 'a = "5"\nwhen a is 5\n  print 1\nprint "on"\nb = "yes"\nprint (b is yes)', 0 },
  { "a remark about a test that said no", "library", 'if clock.passed > 1\n  print 1\nif clock.passed < 1\n  print 2\nrepeat while clock.passed > 1\n  print 3\nprint "on"', 0 },
  { "a test that takes time", "bells", 'teach late\n  wait 1s\n  give yes\nwhen late\n  print 1\nprint "on"', 2 },
  { "without an end", "library", 'teach go n\n  if n < 0\n    give 0\n  give (go (n + 1)) + 1\ntry\n  print (go 1)\nelse\n  print it\nn = 0\nrepeat\n  n += 1', 0 },
  { "a sum without an end", "library", 'teach ever\n  i = 0\n  repeat while i >= 0\n    i += 1\n  give i > 0\nwhen ever\n  print "never"\nprint "on"', 1 },
  { "a when that starts itself", "library", 'n = 0\nwhen n is 0\n  n = 1\nwhen n is 1\n  n = 0\nwait 100ms\nprint "on"', 1 },
  { "a word that starts itself", "library", 'teach go\n  tell everyone go\ncat\n  go\nprint "on"', 1 },
  { "what it uses, and a file", "library", 'use "tools"\nprint (double 4) (read "note.txt")\nbad', 1, FILES },
  { "a file that isn't there", "library", 'try\n  print (read "none.txt")\nelse\n  print it', 0 },
  { "a key", "bells", 'when key a\n  print "a"\nslowly', 1 },
  { "an app that breaks", "bells", 'crack', 2 },
  { "things", "games", 'score = 0\nshow "score {score}"\ncat\n  while yes\n    move right 5\n  when x > 420\n    score += 1\n    print "far"\n    remove', 0 },
}
local WRONG = { { "a slip", 'print 1\nprnt 2' }, { "a slip in what it uses", 'use "slip"\nprint 1', { ["slip.tell"] = "x = 1\nprnt x" } }, { "a file that isn't there", 'use "none"\nprint 1', {} } }
local TYPED = { { "games", "cat\n  mo" }, { "library", "wait " }, { "library", 'use "tools"\ndou' } }

-- Does fn with none of CUT there. Gives a function that hands over a file as inside.lua wants it: as a text, which is there before. On Luau, which
-- has no texts here, what the file gives: each file has globals of its own there, so it gets others for that time
local TEXTS                                                          -- name -> text, read once
local function without(H, fn, more)
  local cut, was = {}, {}
  for _, name in ipairs(CUT) do cut[name] = true end
  for _, name in ipairs(more or {}) do cut[name] = true end
  if H.load and not TEXTS then
    TEXTS = {}
    for _, list in ipairs { H.language(), H.files("apps", ".lua") } do for _, path in ipairs(list) do TEXTS[path:gsub("%.lua$", "")] = H.source(path) end end
  end
  if H.load then
    for name in pairs(cut) do was[name] = _G[name]; _G[name] = nil end
    local r = { pcall(fn, function(name) return TEXTS[name] end) }
    for name in pairs(cut) do _G[name] = was[name] end
    if not r[1] then error(r[2], 0) end
    return r[2]
  end
  local real = getfenv(H.file)
  local env = setmetatable({}, { __index = function(_, k) if cut[k] then return nil end return real[k] end })
  local r = { pcall(fn, function(name)
    local file = H.file(name)
    if type(file) == "function" and was[file] == nil then was[file] = getfenv(file); setfenv(file, env) end
    return file
  end) }
  for file, old in pairs(was) do setfenv(file, old) end
  if not r[1] then error(r[2], 0) end
  return r[2]
end
local function inside(H, get)                                        -- Tell out of that function, with the app of this suite in it
  local start = get("inside")
  if type(start) == "string" then start = (loadstring or load)(start, "=inside.lua")() end
  return start(function(name) if name == "apps/bells/words" then return app end return get(name) end)
end
local function as_files(all) return { read = function(name) return all[name] end } end
local function options(H, c, hears, files)
  local patience = H.module("patience").by_rounds(1000, 20000)
  return { apps = { c[2] }, hears = hears, files = as_files(files or {}), patience = patience }
end

-- What a program does, as one text, and how many mistakes had no line. source: the text, or made ready where no text can be loaded
local function played(H, tell, c)
  local said, no_line = {}, 0
  local run
  local function note(...) said[#said + 1] = ("%.0f "):format(run:reached()) .. table.concat({ ... }, " ") end
  run = tell.open(options(H, c, { print = function(text) note("print", text) end, bug = function(text) note("bug", (text:match("^[^\n]*"))) end,
    problem = function(line, text) if not line then no_line = no_line + 1 end note("problem", text) end, remark = function(_, text) note("remark", text) end }, c[5]))
  local function source() return H.load and c[3] or H.ready(c[2] == "bells" and me or c[2], c[3], c[5]) end
  assert(run:start(source()))
  for _ = 1, 15 do run:step() end
  if run.events.down then run:send("down", "a") end
  for _ = 1, 15 do run:step() end
  if run.events.burst then run:send("burst"); run:step() end
  note("again", tostring(run:reload(source())))
  for _ = 1, 5 do run:step() end
  if run.offers.picture then note(#run:look("picture").things .. " things") end
  run:stop()
  return table.concat(said, "\n"), no_line
end
local function rows(tell, H, c)                                      -- the list while somebody types
  local found = tell.typing { apps = { c[1] }, files = as_files(FILES) }(c[2], #c[2])
  local r = { found.from, tostring(found.comes) }
  for _, x in ipairs(found.list) do r[#r + 1] = table.concat({ x.name, x.kind, x.help, x.example }, "|") end
  return table.concat(r, "\n")
end
local function mistake(tell, c)
  local ok, line, text = tell.ready({ apps = { "library" }, files = c[3] and as_files(c[3]) }, c[2])
  return ("%s line %s: %s"):format(tostring(ok), tostring(line), tostring(text))
end

local function the_same(H, is)
  local function as_always() return H.load and H.file("tell") or H.file("inside")(H.file) end
  for i, c in ipairs(PLAYS) do H.try("inside: " .. c[1], function()
    local usual = c[2] == "bells" and inside(H, H.load and function(name) return H.source(name .. ".lua") end or H.file) or as_always()
    local want = played(H, usual, c)
    local got = without(H, function(get) return { played(H, inside(H, get), c) } end)
    is(c[1], got[1], (want:gsub("In `%w+`, line %d+: ", "")))        -- which file belongs to the line
    local first = select(2, (want:match("^(.-)\n%d+ again") or ""):gsub("%d+ problem ", ""))
    is(c[1] .. ": as many mistakes as it has", first, c[4])
    if i == 3 then H.check("inside: without `debug` a mistake while it runs has no line", got[2] > 0, "it has one") end
  end) end
  for _, c in ipairs(WRONG) do is(c[1], without(H, function(get) return mistake(inside(H, get), c) end), mistake(as_always(), c)) end
  is("the line of a slip is there", mistake(as_always(), WRONG[1]), "nil line 2: There is no word `prnt`. Did you mean `print`?")
  is("without files nothing is there to use", without(H, function(get) return mistake(inside(H, get), { "", 'use "none"' }) end), "nil line 1: There is no program called `none` in this folder.")
  for i, c in ipairs(TYPED) do
    local got = without(H, function(get) return rows(inside(H, get), H, c) end)
    is("the list while somebody types, " .. i, got, rows(as_always(), H, c))
    H.check("inside: it has something, " .. i, select(2, got:gsub("\n", "")) > 1, got)
  end
end

-- a Lua may have a part of `debug`
local function parts_of_debug(H, is)
  local c = PLAYS[3]
  local traceback, whole = debug.traceback, played(H, H.file("inside")(H.file), c)
  for name, part in pairs { traceback = { traceback = traceback }, ["none of what is asked"] = {}, ["getinfo or info"] = { getinfo = debug.getinfo, info = debug.info } } do
    local got = without(H, function()
      -- the file itself, for it is asked when the mistake happens
      local real, need = H.file("where"), H.file("need")
      local env = H.load and _G or setmetatable({}, { __index = getfenv(real) })
      local old = not H.load and getfenv(real)
      env.debug = part
      if old then setfenv(real, env) end
      local ok, text = pcall(played, H, H.file("inside")(function(file) return file == "need" and need or H.file(file) end), c)
      if old then setfenv(real, old) end
      return ok and text or "it threw: " .. tostring(text)
    end)
    is("with only " .. name .. " of `debug`", got, whole)
  end
end

local function hands_over(H, is)
  local asked = {}
  local get = function(name) asked[#asked + 1] = name; return H.file(name) end
  local function compiler() local n = 0; for _, name in ipairs(asked) do if name:find("^compiler") then n = n + 1 end end return n end
  local tell = H.file("inside")(get)
  tell.open { apps = { "library" } }
  is("the compiler isn't asked for", compiler(), 0)
  H.check("inside: which files, by their names", (" " .. table.concat(asked, " ") .. " "):find(" need .* runtime .* apps/library/words apps/library/words/asking ") ~= nil, table.concat(asked, " "))
  tell.ready({ apps = { "library" } }, "x = 1")
  H.check("inside: only when there is something to read", compiler() > 10, compiler() .. " files")
  local missing = "Tell needs its file `compiler/lines`, and the function it was given has none."
  tell = H.file("inside")(function(name) if name == "compiler/lines" then return nil end return H.file(name) end)
  for i = 1, 2 do is("a file it has none of, time " .. i, tostring(select(2, pcall(tell.ready, { apps = { "library" } }, "x = 1"))), missing) end
  is("none at all", tostring(select(2, pcall(H.file("inside"), function() end))), "Tell needs its file `need`, and the function it was given has none.")
  H.check("inside: a text that is no Lua", tostring(select(2, pcall(H.file("inside"), function() return "x x" end))):find("^need%.lua:1: ") ~= nil, "it doesn't say which file")
  local has, wants = {}, "SECOND compile cpp load look open patience ready split typing version"
  for name in pairs(tell) do has[#has + 1] = name end
  table.sort(has); is("what is in it", table.concat(has, " "), wants)
end

-- a Lua that can't load a text, as inside many programs
local function no_texts(H, is)
  local c = { apps = { "library" } }
  local source = 'print "a"\nx = 1 / 0'
  local want = H.file("inside")(H.file).ready(c, source)              -- and now each file it needs is there
  local got = without(H, function()
    local start = H.file("inside")
    local old = not H.load and getfenv(start)
    if old then setfenv(start, setmetatable({}, { __index = function(_, k) if k ~= "loadstring" and k ~= "load" then return old[k] end end })) end
    local ok, r = pcall(function()
      local tell = start(H.file)
      local run = tell.open(c)
      return { tell.ready(c, source), tostring(select(2, pcall(run.start, run, source))), mistake(tell, WRONG[1]) }
    end)
    if old then setfenv(start, old) end
    return ok and r or { tostring(r) }
  end, { "load", "loadstring" })
  is("no texts: made ready all the same", got[1], want)
  is("no texts: a text says so", got[2], "This Lua can't load a text, so it only starts a program that was made ready.")
  is("no texts: a mistake", got[3], "nil line 2: There is no word `prnt`. Did you mean `print`?")
end

local function main(H)
  local function is(name, got, want) H.check("inside: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for name, fn in pairs { ["the same"] = the_same, ["parts of debug"] = parts_of_debug, ["hands over"] = hands_over, ["no texts"] = no_texts } do
    H.try("inside: " .. name, function() fn(H, is) end) end
end
local small, ready = {}, {}
for i, c in ipairs(PLAYS) do
  local name = c[2] == "bells" and me or c[2]
  if c[5] then ready[#ready + 1] = { name, c[3], c[5] } else small[name] = small[name] or {}; small[name]["play" .. i] = c[3] end
end
return { app = app, main = main, small = small, ready = ready }
