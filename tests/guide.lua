-- KIT.md, followed to the letter: every file and command on it, in order, in a copy of Tell. guide.sh runs it, on four Luas.
--   <lua> guide.lua FOLDER            FOLDER is such a copy, with the page in it, and `lua` on the path is the Lua to try
--   <lua> guide.lua FOLDER NAME       first breaks the page in one way (BREAKS). Then this has to fail
-- The page: ``Save this as `PATH`:``, then code. `Type:`, then a command. Behind that `It prints:` and `It says:`, each with code: all that comes
-- out, and all that is told, without the traces Lua adds. What the page doesn't say must not come.
-- `## NAME: ...` with rows ``- `a`, `b`: ...`` is a list of all there is of that name. KNOWN asks Tell the same.
-- tests/promised/KIT.md is the page of the last version that is out, 1.2. What stands in a list there is promised, so it has to stand in the same list now.
-- And each of its headings is still one, as deep as it was: other pages link to them.
local folder, how = arg[1], arg[2]
local PAGE = folder .. "/KIT.md"
local checks, bad = 0, 0
local function check(what, wrong)
  checks = checks + 1
  if wrong then bad = bad + 1; print(("FAIL guide: %s: %s"):format(what, wrong)) end
end
local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a"); f:close(); return s
end
local function write(path, s) local f = assert(io.open(path, "wb")); f:write(s); f:close() end
local function quoted(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

-- ---------------------------------------------------------------- the page
-- Gives { save = path, code, at } and { type = command, prints, says, at } in order, and { name -> { row -> its line } }
local function page_of(source)
  local steps, lists, lines = {}, {}, {}
  for l in (source .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
  local function code_after(i)                                       -- blank lines inside belong to it
    local r, blank = {}, 0
    for k = i + 1, #lines do
      local c = lines[k]:match("^    (.*)$")
      if c then
        for _ = 1, #r > 0 and blank or 0 do r[#r + 1] = "" end
        r[#r + 1], blank = c, 0
      elseif lines[k] == "" then blank = blank + 1 else break end
    end
    if #r == 0 then error(("line %d of the page: code has to follow"):format(i), 0) end
    return table.concat(r, "\n") .. "\n"
  end
  local list
  for i, l in ipairs(lines) do
    local path, last = l:match("^Save this as `([^`]+)`:$"), steps[#steps]
    if path then steps[#steps + 1] = { save = path, code = code_after(i), at = i }
    elseif l == "Type:" then steps[#steps + 1] = { type = code_after(i), at = i }
    elseif l == "It prints:" or l == "It says:" then
      local what = l:match("(%l+):$")
      if not last or not last.type or last[what] then error(("line %d of the page: this belongs to no command"):format(i), 0) end
      last[what] = code_after(i)
    elseif l:find("^#") then
      local name = l:match("^## (%l+): ")
      list = name and {} or nil
      if name then lists[name] = list end
    elseif list and l:find("^%- `") then
      for name in l:match("^%- (.-): "):gmatch("`([^`]+)`") do list[name:match("^[^(]*")] = i end
    end
  end
  return steps, lists, lines
end

-- ---------------------------------------------------------------- its steps
local function without_traces(s)                                     -- each is one line, and then lines that begin with a tab
  local r, trace = {}, false
  for l in s:gmatch("([^\n]*)\n") do
    if l == "stack traceback:" then trace = true elseif not l:find("^\t") then trace = false end
    if not trace then r[#r + 1] = l .. "\n" end
  end
  return table.concat(r)
end
local function differs(got, want)
  if got ~= want then return ("gives `%s` and should give `%s`"):format(got, want or "") end
end
-- What the makers of editors copy, in ordinary use: a program that is refused, a thing whose lines come later, a line that gets another name. The app of
-- "Many objects" as the page has it, and what comes out worked out by hand.
local ORDINARY = [[
local tell = dofile("tell.lua")
local P = 'bell\n  tone = "c"\n  times = 1\n  teach strike\n    repeat times\n      print tone\n  teach where\n    print x\nrope\n  my_bell = nothing\n  teach pull\n    tell my_bell strike\n'
local function but(from, to) local r, n = P:gsub(from, to); assert(n > 0, from); return r end
local function open(program)
  local level = { { name = "rope", x = 0, card = { my_bell = { object = 3 } } }, { name = "bell", x = 10, card = {} }, { name = "bell", x = 20, card = { tone = "e" } } }
  local run = tell.open { apps = { "level" }, hears = { print = print, problem = function(_, text) print("! " .. text) end, bug = function(text) print("BUG " .. text) end } }
  run:send("level", level)
  assert(run:start(program))
  return function(...) run:send(...); run:step(); run:step() end, function(how, source) print(how, (run[how](run, source))); run:step(); run:step() end, level
end
print("-- refused")
local send, take, level = open(P)
for _, how in ipairs { "reload", "replace" } do
  take(how, but("tone = ", "x = 99\n  print 1 / 0\n  tone = "))
  send("let", 1, "pull"); send("edit", 3, "tone", "f"); send("let", 1, "pull"); send("edit", 3, "tone", "e"); send("let", 3, "where")
end
print(level[3].x, level[3].card.tone)
take("reload", but("print tone", 'print "new" tone')); send("let", 1, "pull")
print("-- missing")
send, take = open(but("bell\n", "bel\n"))
send("edit", 3, "tone", "g"); send("let", 3, "strike"); send("show", 3)
take("replace", P); send("let", 1, "pull"); send("let", 3, "where")
take("replace", but("  tone", "  x = 40\n  tone")); send("let", 3, "where"); take("replace", P); send("let", 3, "where")
take("replace", but("bell\n", "bel\n")); send("let", 3, "strike"); take("replace", P); send("let", 1, "pull")
print("-- another name")
send, take = open(P)
take("replace", but("tone", "sound"))
send("edit", 3, "times", 2); send("let", 1, "pull"); send("edit", 3, "tone", "f")
take("replace", P); send("let", 1, "pull")
send("edit", 3, "weight", 99); send("let", 1, "pull")
]]
local ORDINARY_PRINTS = [[
-- refused
reload	nil
e
f
20
replace	nil
e
f
20
20	e
reload	true
new e
-- missing
The program has no lines for this object.
The program has no lines for this object.
The program has no lines for this object.
replace	true
e
20
replace	true
40
replace	true
20
replace	true
This `bell` isn't there any more.
replace	true
e
-- another name
No line straight in `bell` gives `tone` a value.
replace	true
No line straight in `bell` gives `tone` a value.
c
c
No line straight in `bell` gives `tone` a value.
replace	true
f
f
`weight` is always a number from 1 to 50, and this is the number 99.
f
f
]]
-- The host of "Inside your program", as an editor has it: remarks stand beside their lines, one that is refused leaves them there, and the next program
-- that is taken takes them away. `every` goes on, so what is taken is told as `replaced`, and all of it as `begins`.
local EDITOR = [[
local tell = dofile("tell.lua")
local beside, run = {}, nil
local function told(...) print(...) end
local function forget(what) return function() beside = {}; print(what) end end
run = tell.open { apps = { "bells" }, hears = { print = print, problem = told, begins = forget("begins"), replaced = forget("replaced"),
  remark = function(line, text, from, to) beside[#beside + 1] = ("%d %d-%d %s"):format(line, from, to, text:match("^`%a+`")) end } }
local REST = "\ntower\n  n = 0\n  every 1s\n    n += 1\n    print n\n"
local function take(how, source)
  local ok, line, text = run[how](run, source .. REST)
  print(how, ok, line or "-", text and text:match("^[^.]*") or "-")
  run:go_to(run:reached() + tell.SECOND)
  print("beside: " .. table.concat(beside, ", "))
end
take("start", "loudnes = 8\nring")
take("replace", "loudnes = 8\nrign")
take("replace", "loudnes = 8\nring\nprint 1 / 0")
take("replace", "ring\nloudnes = 3")
take("replace", "loudness = 8\nring")
take("reload", "loudnes = 8\nring")
take("reload", "ring")
]]
local EDITOR_PRINTS = [[
begins
ding 5
start	true	-	-
beside: 1 1-7 `loudnes`
replace	nil	2	There is no word `rign`
1
beside: 1 1-7 `loudnes`
replace	nil	3	Nothing can be divided by 0
2
beside: 1 1-7 `loudnes`
replaced
ding 5
replace	true	-	-
3
beside: 2 1-7 `loudnes`
replaced
ding 8
replace	true	-	-
4
beside: 
begins
ding 5
reload	true	-	-
beside: 1 1-7 `loudnes`
begins
ding 5
reload	true	-	-
beside: 
]]
-- behind which command of the page each is tried, for the app has to stand there by then
-- The host of "A unit whose length changes", with a wait that ends where each of them does, and the host's time cut in several ways: every one but the first
-- comes before the line that is due there, as when it goes on in one piece. Where it is comes out a hair above the whole moment in some of them
local MARCH = [[
local f = assert(io.open("apps/march/host.lua")); local host = f:read("*a"); f:close()
local above, n = host:gsub("run:start %[%[.*$", ""); assert(n == 1)
local unit = assert(host:match("wait %d+(%a+)s\n"))
above = above:gsub("local function heard%(text%) .- end\n", "local function heard(text) heard_now(run:reached(), text) end\n")
local load_text = loadstring or load
for _, size in ipairs { 100, 1 / 60, 1 / 3, 0.0101, 512 / 48000 } do
  local r, last = {}, nil
  function heard_now(at, text) if at ~= last then r[#r + 1] = ("%.3f"):format(at / 705600000); last = at end r[#r + 1] = text:match("%d+") or text end
  assert(load_text(above .. "\nlocal size, now = ..., 0\nrun:start 'repeat\\n  print \"line\"\\n  wait 1" .. unit .. "'\nwhile now < 2.2 do now = math.min(2.2, now + size); go(now) end"))(size)
  print(table.concat(r, " "))
end
-- And songs by chance, each in several cuts, with units that get longer and a stopped clock in between, by a line and by the host: the same comes in the same order, what the host
-- gives with each round of the lamp, and before it. Only a line that ends a wait of another length may come before that: the two are up to a flick apart
local pace = assert(host:match("\n(%a+) = 60\n"))
local seed, wrong, given = 1, nil, 0
local function any(n) seed = seed * 16807 % 2147483647; return seed % n + 1 end
local function one(list) return list[any(#list)] end
for i = 1, 30 do
  local lines, acts, first = { pace .. " = " .. any(200) + 40 }, {}, nil
  for _ = 1, any(4) do
    lines[#lines + 1] = "wait " .. one { any(3) .. unit .. "s", any(9) / 4 .. unit .. "s", any(900) / 1000 .. "s" }
    lines[#lines + 1] = one { pace .. " = " .. any(200) + 40, 'print "edge"' }
  end
  lines[#lines + 1] = 'lamp\n  every 1' .. unit .. '\n    print "lamp"\nbell\n  every ' .. one { "2" .. unit .. "s", "1" .. unit .. " / 2", "3" .. unit .. "s" } .. '\n    print "bell"'
  local at, still = 0, false
  for _ = 1, any(4) - 1 do
    at = at + any(1000) / 1000
    if any(3) == 1 then still = not still; acts[#acts + 1] = { at, "stopped", still } else acts[#acts + 1] = { at, pace, any(200) + 40 } end
  end
  for _, size in ipairs { 100, 1 / 60, 0.0101, 0.25 + any(100) / 1000 } do
    local r, said, last = {}, {}, -9
    function heard_now(time, text) r[#r + 1] = { time, text } end
    assert(load_text(above .. "\nlocal size, source, acts = ...\nrun:start(source)\nlocal now, k = 0, 1\nwhile now < 5 do\n  now = math.min(5, now + size)\n" ..
      "  while acts[k] and acts[k][1] <= now do\n    go(acts[k][1]); run:send_at(run:reached(), acts[k][2], acts[k][3]); k = k + 1\n  end\n  go(now)\nend"))(size, table.concat(lines, "\n"), acts)
    for k, e in ipairs(r) do
      said[k] = ("%.4f %s"):format(e[1] / 705600000, e[2])
      if e[2]:find("^" .. unit) then
        given, last = given + 1, e[1]
        if r[k - 1] and e[1] - r[k - 1][1] <= 2 and r[k - 1][2] ~= "edge" then wrong = wrong or i .. ": behind what waits for it: " .. said[k] end
      elseif e[2] == "lamp" and math.abs(e[1] - last) > 2 then wrong = wrong or i .. ": nothing was given: " .. said[k] end
    end
    local all = table.concat(said, "\n")
    first = first or all
    if all ~= first then wrong = wrong or i .. ": in pieces of " .. size .. " it isn't the same" end
  end
end
print("songs by chance", wrong, given > 500)
]]
local MARCH_PRINTS = ("0.000 line 1 0.500 2 line 1.000 3 line 1.500 4 line 2.000 5 line\n"):rep(5) .. "songs by chance\tnil\ttrue\n"
-- The app of "Saving a program", for what its list says and its two programs don't show: loading into a game that runs, a new room that isn't taken, what is told, and
-- 500 values by chance as plain data and back. What comes out is worked out by hand
local SAVED = [[
os.execute("mkdir -p apps/tries")
local f = assert(io.open("apps/tries/words.lua", "w"))
f:write('return { name = "tries", kit = 4, goes_on = true, saves = true, uses = { NAME }, setup = function(app) APP = app; app.on("start", function() if START then START(app) end end) ' ..
  'app.word { name = "bring", help = "Brings one.", example = "bring cat", takes = { { "what", "new thing" } }, run = function(me, what) app.new(what, me) end } end }')
f:close()
local tell, values = dofile("tell.lua"), dofile("apps/house/plain.lua")
local said
local function open(program, state, apps)
  said = {}
  local function to(what) return function(...) local r = { ... }; said[#said + 1] = what .. tostring(r[#r]):match("^[^\n]*") end end
  local run = tell.open { apps = { apps or "house" }, hears = { print = to "", ask = to "ask ", problem = function(_, text) to "! "(text) end, bug = to "BUG " } }
  if state then run:send("load", state) end
  assert(run:start(program))
  local function go(s) run:go_to(run:reached() + (s or 0.1) * tell.SECOND) end
  go()
  return run, go
end
local function show(what) print(what .. ": " .. table.concat(said, " | ")); said = {} end
local function lamps(run) local r = {}; for i, o in ipairs(run:look("save").objects) do r[i] = o.number .. " " .. ("%g"):format(o.values.light) end return table.concat(r, ", ") end
local P = "score = 0\nevery 1s\n  score += 1\n  print score\nlamp\n  light = 1\n  teach touch\n    light += 2\n"
local function three(program) return { program = program or {}, objects = { { number = 1, name = "lamp" }, { number = 2, name = "lamp" }, { number = 3, name = "lamp" } } } end
local run, go = open(P, three())
run:send("do", 2, "touch"); go(1); local saved = run:look("save")
run:send("do", 2, "touch"); run:send("do", 3, "touch"); run:send("take", 1); go(1.5); show("played on")
print(lamps(run)); run:send("load", saved); assert(run:start(P)); go(1.2); show("loaded in the middle of a game"); print(lamps(run))
run:start(P); go(1.5); show("the event lasts"); print(lamps(run))
run:reload(P); go(1.5); show("with `reload` too"); run:send("load", three()); run:start(P); go(1.5); show("a new game"); print(lamps(run))
run:send("load", { program = { gold = 5 }, objects = { { number = 7, name = "lapm" } } }); go(); show("without a line")
-- the host of the page with other rooms: each door does all of its first lines, and there is a room that nobody can go to
local f = assert(io.open("apps/house/game.lua")); local text = f:read("*a"); f:close()
local above, n = text:gsub('\nif arg%[1%] == "new" then.*$', ""); assert(n == 1)
assert((loadstring or load)(above .. "\n" .. [=[
local EDGE = 'score = 0\nprint "the left edge"\n'
game.hall.program = EDGE .. 'door\n  n = 1\n  score += 10\n  print "hall" score\n  every 1s\n    n += 1\n'
game.cellar.program = EDGE .. 'door\n  n = 5\n  score += 100\n  print "cellar" score\n'
game.wall, rooms.wall = { program = EDGE .. "door\n  n = = 1\n" }, {}
rooms.hall = { { number = 1, name = "door" }, { number = 2, name = "door" } }
local function shows()
  local r = { here }
  for i, o in ipairs(run:look("save").objects) do r[i + 1] = o.number .. ":" .. ("%g"):format(o.values.n) end
  print(table.concat(r, " "))
end
run:send("load", { program = {}, objects = rooms.hall }); run:start(game.hall.program); go(1.5); shows()
enter("cellar"); shows(); enter("hall"); shows(); enter("wall"); shows()
-- values that can't be saved, for a part has no number: only that of the door is lost, for the program and the cat go on
print("-- lost")
local ODD = 'all = nothing\ncat\n  n = 9\n  kin = nothing\n  tail\n    t = 1\n  teach count\n    each tail x\n      all = x\n      kin = x\n    print all.t kin.t\ndoor\n  n = 1\n  bolt\n    t = 1\n'
game.hall.program, game.cellar.program = ODD .. "  other = nothing\n  teach touch\n    each bolt b\n      other = b\n", ODD .. '  print "in the cellar"\n'
here, rooms.hall, rooms.cellar = "hall", { { number = 1, name = "door" }, { number = 2, name = "door" }, { number = CAT, name = "cat" } }, { { number = 4, name = "door" } }
run:send("load", { program = {}, objects = rooms.hall }); run:start(game.hall.program); go(0.1); send("do", 2, "touch"); send("do", CAT, "count")
enter("cellar"); shows(); send("do", CAT, "count"); enter("hall"); shows(); send("do", CAT, "count"); send("do", 1, "touch"); enter("wall"); shows(); save()
]=]))()
run, go = open('lamp\n  teach rest\n    active = no\n    n = 1\n    print "one more word" n\n    print "never"\n', { program = {}, objects = { { number = 1, name = "lamp" } } })
run:send("do", 1, "rest"); go(1); show("it switches itself off")
run, go = open('name = ask "Who?"\nn = 5\nprint name\n')
run:send("answer", "Tom"); print(run:look("save").program.name, (run:step()), run:look("save").program.name); show("an answer")
run, go = open("many = nothing\nlamp\n  light = 1\n  bulb\n    n = 1\nwait 0.05s\neach bulb b\n  many = b\n", three()); print("what can't be saved", run:look("save").lost[1]); said = {}
run, go = open("score = 0\nscore += 10\nprint score\nif score > 5\n  late = 1\n", { program = { score = 7 }, objects = {} }); print(run:look("save").program.late); show("the lines below")
-- things that lines bring
NAME = "library"; START = function(app) print("cats at `start`", #app.things("cat")) end
run, go = open("cat\n  print \"a cat\"\n  every 1s\n    print \"still here\"\n", nil, "tries")
START, NAME = nil, "house"; APP.remove(APP.things("cat")[1]); go(2); show("taken away behind `start`")
run, go = open("bring lamp\nlamp\n  light = 1\n", three(), "tries"); print(#APP.things("lamp")); print(lamps(run))
-- a coin that a line made is saved with what it had, and with a name it isn't made again. One that nobody asked about is one more each time
local COINS = 'chest\n  mine = make coin\n  teach pay\n    mine.worth = 9\n    make coin\ncoin\n  worth = 1\n'
local CHEST = { program = {}, objects = { { number = 1, name = "chest" } } }
local function coins(run) local r = {}; for i, o in ipairs(run:look("save").objects) do r[i] = o.number .. " " .. o.name .. " " .. (o.values.worth or o.values.mine.number) end return table.concat(r, ", ") end
run, go = open(COINS, CHEST); print(coins(run)); run:send("do", 1, "pay"); go(); print(coins(run))
saved = run:look("save"); run, go = open(COINS, saved); print(coins(run)); run:send("take", 2); go(); run, go = open(COINS, run:look("save")); print(#run:look("save").objects)
run, go = open("mine = nothing\nchest\n  make coin\ncoin\n  worth = 1\n", { program = {}, objects = { { number = 1, name = "chest", values = {} }, { number = 2, name = "coin", values = { worth = 9 } } } }); print(#run:look("save").objects)
-- a pause holds one that a line makes meanwhile, once its first lines are done
run, go = open('chest\n  teach pay\n    make coin\ncoin\n  n = 1\n  every 0.5s\n    n += 1\n    print n\n', CHEST)
run:send("do", 1, "pay"); go(); run:send("pause", true); go(2); show("paused"); run:send("pause", false); go(0.5); show("and on")
-- a name is saved as one, whoever is there: none, one or two lamps
for n = 0, 2 do
  local state = { program = {}, objects = {} }
  for i = 1, n do state.objects[i] = { number = i, name = "lamp" } end
  local NAMES = "mate = lamp\nbag = lamp.bulb, everyone\nlamp\n  light = 1\n  bulb\n    size = 1\n"
  run, go = open(NAMES, state); saved = run:look("save"); run, go = open(NAMES:gsub("mate = lamp", "mate = 5"), saved)
  local again = run:look("save")
  print(#saved.lost, again.program.mate.is, again.program.mate.name, again.program.bag[1].name, again.program.bag[2].name)
end
-- what the app keeps doesn't grow with those that are gone
local function kept(run) local n = 0; for _, m in ipairs(run.T.memories) do for _ in pairs(m) do n = n + 1 end end return n end
run, go = open("door\n  n = 1\n  active = no\n  make coin\ncoin\n  worth = 1\n", { program = {}, objects = { { number = 1, name = "door" }, { number = 2, name = "door" } } })
local size = kept(run)
for _ = 1, 50 do run:send("load", { program = {}, objects = {} }); go(); run:send("load", { program = {}, objects = { { number = 1, name = "door" }, { number = 2, name = "door" } } }); go() end
print("after 50 rooms", kept(run) - size)
-- the dice of the host
local seed = 3
local function dice(most) seed = seed * 16807 % 2147483647; return seed % most + 1 end
local function rolls(state, seconds)
  local r = {}
  local run = tell.open { apps = { "house" }, chance = dice, hears = { print = function(text) r[#r + 1] = text end } }
  if state then run:send("load", state) end
  run:start("every 1s\n  print (random 1000)\n"); run:go_to(seconds * tell.SECOND)
  return table.concat(r, " "), run:look("save")
end
local all = rolls(nil, 6.5); seed = 3
local first, state = rolls(nil, 3.5); local was = seed; rolls(state, 2.5); seed = was
print("the dice go on", all == first .. " " .. rolls(state, 3.5))
-- values by chance
local app, wrong = APP, 0
local things = app.things("lamp")
local number_of, thing_of = {}, {}
for i, thing in ipairs(things) do number_of[thing], thing_of[i] = i, thing end
local function value(deep)
  local which = math.random(1, deep > 3 and 6 or 8)
  if which == 1 then return math.random(-99, 99) elseif which == 2 then return math.random() elseif which == 3 then return ({ "", "a\nb", "\"" })[math.random(1, 3)]
  elseif which == 4 then return math.random(1, 2) == 1 elseif which == 5 then return ({ app.nothing, things[1], things[2], app.called("lamp"), app.called("everyone") })[math.random(1, 5)] elseif which == 6 then return app.time(math.random(1, 9) / 7, "s") end
  local r, order, by = {}, {}, {}
  for i = 1, math.random(0, 4) do r[i], order[i] = value(deep + 1), "k " .. i; by[order[i] ] = r[i] end
  return which == 7 and app.list(r) or app.named(order, by)
end
for _ = 1, 500 do
  local v = value(1)
  local back = values.back(app, values.plain(app, v, number_of), thing_of)
  if app.kind(v) ~= app.kind(back) or not app.same(v, back) then wrong = wrong + 1 end
end
print("500 values", wrong)
]]
local SAVED_PRINTS = [[
played on: 1 | 2
2 5, 3 3
loaded in the middle of a game: 2
1 1, 2 3, 3 1
the event lasts: 2
1 1, 2 3, 3 1
with `reload` too: 2
a new game: 1
1 1, 2 1, 3 1
without a line: There is no thing `lapm` in this program. Did you mean `lamp`? | No line at the left edge gives `gold` a value.
the left edge
hall 10
hall 20
hall 1:2 2:2
cellar 120
cellar 4:5
hall 130
hall 140
hall 1:2 2:2
4	`=` is in a strange place.
hall 150
hall 160
hall 1:2 2:2
-- lost
1 1
This can't be saved: bolt
in the cellar
cellar 9:9 4:1
1 1
hall 9:9 1:1 2:1
1 1
This can't be saved: bolt
4	`=` is in a strange place.
hall 9:9 1:1 2:1
This can't be saved: tail, tail
it switches itself off: one more word 1
nil	nil	Tom
an answer: ask Who? | Tom
what can't be saved	bulb
nil
the lines below: 17
cats at `start`	0
taken away behind `start`: a cat
4
1 1, 2 1, 3 1, 4 1
1 chest 2, 2 coin 1
1 chest 2, 2 coin 9, 3 coin 1
1 chest 2, 2 coin 9, 3 coin 1
2
3
paused: 
and on: 2
0	name	lamp	lamp.bulb	everyone
0	name	lamp	lamp.bulb	everyone
0	name	lamp	lamp.bulb	everyone
after 50 rooms	0
the dice go on	true
500 values	0
]]
local USES = { ["lua apps/house/game.lua load\n"] = { "the app of \"Saving a program\"", SAVED, SAVED_PRINTS },
  ["lua apps/march/host.lua\n"] = { "the host of \"A unit whose length changes\"", MARCH, MARCH_PRINTS },
  ["lua apps/level/host.lua\n"] = { "the app of \"Many objects\"", ORDINARY, ORDINARY_PRINTS },
  ["lua apps/bells/tower.lua\n"] = { "remarks in an editor", EDITOR, EDITOR_PRINTS } }
local function ordinary(use)
  use.tried = true
  write(folder .. "/ordinary.lua", use[2])
  os.execute(("cd %s && lua ordinary.lua > printed 2>&1 < /dev/null"):format(quoted(folder)))
  check(use[1] .. " in ordinary use", differs(read(folder .. "/printed"), use[3]))
end

local function follow(steps)                                         -- gives the programs that ran without a mistake: path -> what is in it
  local files, ran = {}, {}
  for _, s in ipairs(steps) do
    local at = "line " .. s.at
    if s.save then
      check(at, (s.save:find("^/") or s.save:find("..", 1, true)) and "only files in Tell's folder" or nil)
      os.execute("mkdir -p " .. quoted(folder .. "/" .. (s.save:match("^(.*)/") or "")))
      write(folder .. "/" .. s.save, s.code)
      files[s.save] = s.code
    else
      check(at, not (s.prints or s.says) and "it doesn't say what comes out" or nil)
      local out, err = folder .. "/printed", folder .. "/said"
      os.execute(("cd %s && ( %s ) > printed 2> said < /dev/null"):format(quoted(folder), s.type:gsub("\n$", "")))
      local printed, said = read(out), without_traces(read(err))
      check(at .. ", what is printed", differs(printed, s.prints or ""))
      check(at .. ", what is told", differs(said, s.says or ""))
      os.remove(out); os.remove(err)
      if USES[s.type] then ordinary(USES[s.type]) end
      for path in s.type:gmatch("[%w_/]+%.tell") do if files[path] and said == "" then ran[path] = files[path] end end
    end
  end
  return ran
end

-- ---------------------------------------------------------------- what Tell knows
local function kit(name)
  return assert(loadfile(folder .. "/need.lua"))()(function(path) return dofile(folder .. "/" .. path .. ".lua") end)(name)
end
local NOBODY = "zzzzzzzz"                                            -- no name is one slip away from it
local function all_there_are(ask)                                    -- asked for something it hasn't got, the kit tells all it has
  local r, _, why = {}, pcall(ask)
  for name in tostring(why):match("There are: (.*)$"):gmatch("`([^`]+)`") do r[name] = true end
  return r
end
local function inside_app()                                          -- the names in `app`, in `app.host`, the moments, and what `open` gives
  local parts, host, moments
  local run = kit("host").open({ apps = { "asks" } }, function()
    return { name = "asks", kit = 1, setup = function(app)
      parts = all_there_are(function() return app[NOBODY] end)
      host = all_there_are(function() return app.host[NOBODY] end)
      moments = all_there_are(function() app.on(NOBODY, print) end)
    end }
  end)
  local does = {}
  for name, v in pairs(getmetatable(run).__index) do if type(v) == "function" then does[name] = true end end
  return parts, host, moments, does
end
local function known()                                               -- name of a list -> the names that have to be in it
  local describe, r = kit("kit/describe"), {}
  for name, fields in pairs(describe.FIELDS) do
    r[name] = {}
    for _, f in ipairs(fields) do r[name][tostring(f[1])] = true end
  end
  r.kind, r.own, r.role = describe.KINDS, describe.OWN, {}
  for _, roles in pairs(describe.ROLES) do for name in pairs(roles) do r.role[name] = true end end
  r.inside, r.host, r.moment, r.run = inside_app()
  r.tell = {}
  for name in pairs(dofile(folder .. "/tell.lua")) do r.tell[name] = true end
  r.tell.load, r.tell.look = nil, nil                                -- for the inside of Tell
  return r
end
local function compare(lists)
  local all = known()
  for name, there in pairs(all) do
    check("a list called " .. name, not lists[name] and "it isn't on the page" or nil)
    for x in pairs(there) do check(name .. " " .. x, lists[name] and not lists[name][x] and "it isn't on the page" or nil) end
  end
  for name, list in pairs(lists) do
    check("the list " .. name, not all[name] and "Tell has no such list" or nil)
    for x, at in pairs(list) do check(("line %d, %s"):format(at, x), all[name] and not all[name][x] and "Tell has no such thing" or nil) end
  end
end

-- The functions that a host may bring in `maths`: the page has each, and the two that a host leaves alone. `chance` has an option of its own
local ALONE = { slack = true, level = true, chance = true }
local function maths(lines)
  local there, inside = {}, false
  for _, l in ipairs(lines) do
    if l:find("^`maths` may have ") then inside = true elseif inside and l:find("^Leave ") then
      inside = false
      for name in l:gmatch("`(%l+)`") do there[name] = "alone" end
    elseif inside and l:find("^    ") then there[l:match("^    (%l+)%(") or l] = "brought" end
  end
  local all = kit("runtime")().maths
  for name in pairs(all) do
    check("maths " .. name, there[name] ~= (ALONE[name] and "alone" or "brought") and "it isn't on the page, or not as it is" or nil) end
  for name in pairs(there) do check("maths on the page, " .. name, not all[name] and "Tell has no such function" or nil) end
end

-- What was promised once, and isn't on the page any more: also if Tell itself doesn't know it any longer
local function promised(lists)
  local _, old = page_of(read(folder .. "/tests/promised/KIT.md"))
  local rows = 0
  for name, list in pairs(old) do for x in pairs(list) do
    rows = rows + 1
    check(("promised in 1.2, %s %s"):format(name, x), not (lists[name] and lists[name][x]) and "it isn't on the page any more" or nil)
  end end
  check("the page of 1.2", rows == 0 and "it has no lists" or nil)
end

-- `# NAME` outside of code -> true
local function headings(all)
  local r = {}
  for _, l in ipairs(all) do if l:find("^#+ ") then r[l] = true end end
  return r
end
local function same_headings(lines)
  local _, _, old = page_of(read(folder .. "/tests/promised/KIT.md"))
  local now, rows = headings(lines), 0
  for heading in pairs(headings(old)) do
    rows = rows + 1
    check("a heading of 1.2, " .. heading, not now[heading] and "it isn't on the page any more, or not as deep" or nil)
  end
  check("the headings of 1.2", rows == 0 and "there are none" or nil)
end

-- The app of the page brings a word, a setting and a unit, and one program that ran well uses all three.
local function used_together(steps, ran)
  local name
  for _, s in ipairs(steps) do name = name or s.save and s.save:match("^apps/([^/]+)/words%.lua$") end
  if not name then check("the app of the page", "there is none") return end
  local V = kit("host").runtime({ apps = { name } }, function(path) return dofile(folder .. "/apps/" .. path .. ".lua") end).vocabulary
  local found
  for path, source in pairs(ran) do
    local uses = {}
    for _, what in ipairs { "words", "settings" } do
      for w in source:gmatch("%f[%a]%a+") do if V[what][w] and V[what][w].app == name then uses[what] = true end end end
    for u in source:gmatch("%d(%a+)") do if V.units[u] and V.units[u].app == name then uses.units = true end end
    if uses.words and uses.settings and uses.units then found = path end
  end
  check("its word, value and unit in one program", not found and "no program that ran well has all three" or nil)
end

-- `[A unit](#a-unit)`: is there such a heading? As GitHub makes the names: small letters, `-` for a space, no other signs
local function links(all)
  local there = {}
  for _, l in ipairs(all) do
    local heading = l:match("^#+ (.*)$")
    if heading then there[heading:lower():gsub("[^%w%- ]", ""):gsub(" ", "-")] = true end
  end
  for i, l in ipairs(all) do for to in l:gmatch("%]%(#([^)]*)%)") do
    check(("line %d, the link to %s"):format(i, to), not there[to] and "no heading is called so" or nil)
  end end
end

-- ---------------------------------------------------------------- does this test notice it?
-- Each changes the lines of the page
local BREAKS = {}
BREAKS["a changed result"] = function(steps, _, lines)
  for _, s in ipairs(steps) do if s.prints then
    local i = s.at
    while lines[i] ~= "It prints:" do i = i + 1 end
    repeat i = i + 1 until lines[i]:find("%S")
    lines[i] = lines[i] .. "x"
    return
  end end
end
BREAKS["a missing file"] = function(steps, _, lines) lines[steps[1].at] = "Here is a file:" end
BREAKS["a removed field"] = function(_, lists, lines) local _, at = next(lists.word); table.remove(lines, at) end
BREAKS["a row of 1.2 is gone"] = function(_, lists, lines) table.remove(lines, lists.run.reload) end
BREAKS["a field there is not"] = function(_, lists, lines) local _, at = next(lists.word); table.insert(lines, at, "- `" .. NOBODY .. "`: no.") end

BREAKS["a function of maths is gone"] = function(_, _, lines)
  for i, l in ipairs(lines) do if l:find("^    root%(a%)") then table.remove(lines, i) return end end
end

-- With its row in the list on top, else the link tells it already
BREAKS["a heading of 1.2 is gone"] = function(_, _, lines)
  for i = #lines, 1, -1 do if lines[i] == "### Where a card counts" or lines[i]:find("(#where-a-card-counts)", 1, true) then table.remove(lines, i) end end
end
BREAKS["a heading of 1.2 is deeper"] = function(_, _, lines)
  for i, l in ipairs(lines) do if l == "### Where a card counts" then lines[i] = "#" .. l return end end
end

local steps, lists, lines = page_of(read(PAGE))
if how then
  BREAKS[how](steps, lists, lines)
  steps, lists = page_of(table.concat(lines, "\n"))
end
local ran = follow(steps)
compare(lists)
maths(lines)
promised(lists)
same_headings(lines)
used_together(steps, ran)
for _, use in pairs(USES) do check(use[1], not use.tried and "nobody tried it" or nil) end
links(lines)
print(("guide: %d checks, %d failed"):format(checks, bad))
os.exit(bad == 0 and 0 or 1)
