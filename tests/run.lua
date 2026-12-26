-- host.lua: each thing whoever runs a program can do, and what comes back when it is done wrong. The programs are small, and their results
-- worked out by hand. A second is 705,600,000 flicks, a step of 1/60 s is 11,760,000.
local me = "tests/run"
local app = { name = "run", kit = 1, uses = { "library", "keys" }, setup = function(app)
  local mood, knocks = "none", 0
  app.event { name = "knock", takes = { { "times", "number", from = 1 }, { "how", "name", choices = { "soft", "hard" }, maybe = true } },
    run = function(times) knocks = knocks + times end }
  app.event { name = "mood", takes = { { "what", "text" } }, lasts = true, run = function(what) mood = what end }
  app.event { name = "crack", run = function() local x; return x.y end }
  app.tells { name = "heard", takes = { { "what", "text" }, { "loud", "number", maybe = true } } }
  app.offers { name = "knocks", run = function() return knocks end }
  app.offers { name = "cracked", run = function() local x; return x.y end }
  app.offers { name = "asks", run = function() return app.uses("ask") end }
  local function word(d) d.help = "Made up."; app.word(d) end
  word { name = "knocked", gives = "number", changes = "always", run = function() return knocks end }
  word { name = "mood", gives = "text", run = function() return mood end }
  word { name = "hum", example = 'hum "a" 5', takes = { { "what", "text" }, { "loud", "number", maybe = true } },
    run = function(_, what, loud) app.tell("heard", what, loud) end }
  word { name = "begin_again", takes_time = true, run = function() app.again(); app.frame() end }
  word { name = "liar", run = function() app.tell("heard", app.nothing) end }
end }
local P = {
  hello = 'print "hello"\nwait 1s\nprint "bye"',
  wrong = 'print "a"\nprnt "b"',
  -- goes on for ever, and says so each 100 ms
  old = 'n = 0\nevery 100ms\n  n += 1\n  print "old {n}"\nwhen key a\n  print "a at {n}"',
  new = 'print "new"\nwait 0.25s\nprint "later"\nwhen key a\n  print "new a"',
  breaks = 'print "lost"\nx = 1 / 0',
  slow = 'teach ever\n  i = 0\n  repeat while i >= 0\n    i += 1\n  give i > 0\nprint "lost"\nwhen ever\n  print "never"',
  later = 'print "new"\nwait 100ms\nx = 1 / 0',
  knock = 'when knocked > 0\n  print knocked',
  sent = 'player1 = 0\nplayer2 = player1\nwhen key a\n  print "a"\nwhen knocked > 0\n  print knocked',
  asks = 'x = ask "Old?"\nprint x', asks_too = 'x = ask "New?"\nprint x',
  mood = 'print mood',
  again = 'print "one"\nwait 100ms\nbegin_again\nprint "never"',
  hum = 'hum "a" 5\nhum "b"', liar = 'liar\nprint "never"',
  -- for the cuts: chance, lengths that are no whole flicks, a long calculation
  first = 'n = 0\nevery 1s / 7\n  n += 1\n  print n (random 100)\nwhen key a\n  print "a" n',
  second = 'teach far\n  i = 0\n  repeat 9000\n    i += 1\n  give i\nevery 1s / 13\n  print "x"\nwhen key a\n  print "b"\nprint (far)\nwait 0.31s\nprint (random 100)',
}
local STEP = 11760000
-- play.lua hears what an app tells by its name, and one name may mean another thing in each app: { name, takes, the values, what play says }
local TELLS = {
  { "sound", nil, {}, "" },
  { "sound", { { "name", "text" }, { "at", "number" }, { "who", "text" } }, { "pop", 1.5, "cat" }, " 1.500  cat plays pop" },
  { "sound", { { "name", "text" }, { "at", "number" }, { "who", "text" }, { "loud", "number", maybe = true } }, { "pop", 1.5, "cat", 2 }, " 1.500  cat plays pop" },
  { "sound", { { "name", "text" }, { "loud", "number" }, { "who", "text" } }, { "pop", 1.5, "cat" }, "" },
  { "sound", { { "name", "text" }, { "at", "number", maybe = true }, { "who", "text", maybe = true } }, { "pop" }, "" },
  { "say", { { "what", "text" } }, { "hi" }, "" },
  { "print", nil, {}, "" },
  { "print", { { "line", "text" } }, { "hi" }, "  0.02  hi" },
  { "print", { { "how_many", "number" } }, { 5 }, "  0.02  5" },
}
-- a program with nothing in it, as the compiler makes one
local EMPTY = { map = { 0, 1 }, run = function(U) U.kind("Program", false, "", function() end, function() end) end }

local function plays(H)
  for i, c in ipairs(TELLS) do
    local app = { name = "small", kit = 1, setup = function(app)
      app.tells { name = c[1], takes = c[2] }
      app.on("after step", function() app.tell(c[1], (table.unpack or unpack)(c[3])) end)
    end }
    H.try(("run: played, %s %d"):format(c[1], i), function()
      local lines = {}
      local function open(hears)
        function hears.bug(detail) error(detail, 0) end
        return H.module("host").open({ apps = { "small" }, hears = hears }, function() return app end, function() return EMPTY end)
      end
      local bad = H.module("play").play(open, "", function(line) lines[#lines + 1] = line end, 0.01)
      local got = table.concat(lines, "\n")
      H.check(("run: played, %s %d"):format(c[1], i), not bad and got == c[4], ("gives `%s` and should give `%s`"):format(got, c[4]))
    end)
  end
end

-- which Tell it is: an app and a host are told the same, and it is what an app's `kit` is held against
local function versions(H)
  local seen
  local function asks(kit) return { name = "small", kit = kit, setup = function(app) seen = app.version end } end
  local function bring(kit) return pcall(H.module("host").runtime, { apps = { "small" } }, function() return asks(kit) end) end
  local v = H.module("version")
  local fine = bring(v.kit)
  H.check("run: an app asks which Tell it is", fine and type(seen) == "table", tostring(seen))
  for _, name in ipairs { "major", "minor", "kit" } do
    H.check("run: the version, " .. name, type(v[name]) == "number" and v[name] % 1 == 0 and v[name] >= 0, tostring(v[name]))
  end
  H.check("run: its text is made of the numbers", v.text == v.major .. "." .. v.minor, tostring(v.text))
  for name in pairs(v) do H.check("run: an app gets the same as a host, " .. name, seen and seen[name] == v[name], tostring(seen and seen[name])) end
  for kit = 1, v.kit do H.check("run: an app written for kit " .. kit, bring(kit), "it isn't taken") end
  local _, why = bring(v.kit + 1)
  local want = ("it needs kit %d, and this Tell has kit %d. A newer Tell can run it."):format(v.kit + 1, v.kit)
  H.check("run: an app for a newer kit", tostring(why):find(want, 1, true) ~= nil, tostring(why))
end
local function main(H)
  versions(H)
  plays(H)
  local SECOND = H.module("moment").SECOND
  local function shown(v) return type(v) == "number" and ("%.0f"):format(v) or tostring(v) end
  local function is(name, got, want) got, want = shown(got), shown(want); H.check("run: " .. name, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end
  -- a run that notes all it hears with the time, in steps
  local function begin(source, options)
    local said = {}
    local run, T, hears = H.fresh(7, me, options)
    local function note(name) return function(...)
      local r = { ("%.6g"):format(run:reached() / STEP), name }
      for _, v in ipairs { ... } do r[#r + 1] = tostring(v) end
      said[#said + 1] = table.concat(r, " ")
    end end
    for name in pairs(run.tells) do hears[name] = note(name) end
    for _, name in ipairs { "problem", "again", "begins" } do hears[name] = note(name) end
    if source then assert(run:start(source)) end
    return run, function(sep) local r = table.concat(said, sep or ", "); said = {}; return r end, hears, T
  end
  local function told(name, fn, want)                                -- a mistake of whoever runs it
    local ok, why = pcall(fn)
    H.check("run: told, " .. name, not ok and tostring(why):find(want, 1, true) ~= nil, tostring(why))
  end

  do                                                                 -- start, step, go_to, reached, waiting, stop
    local run, said = begin(P.hello)
    is("what the first moment says", said(), "0 begins, 0 print hello")
    is("what is due next", run:waiting(), SECOND)
    run:step(); is("one step", run:reached(), STEP + 1)
    run:go_to(SECOND); is("up to a time, and not what is due then", said() .. shown(run:reached()), "705600000")
    run:go_to(SECOND + 1); is("what was due there", said(), "60 print bye")
    is("nothing can happen any more", run:waiting(), nil)
    run:stop(); run:stop(); run:step()
    is("stop, twice", said(), "")
    local none = begin()
    local ok, line, text = none:start(P.wrong)
    is("a mistake", ("%s %s %s"):format(tostring(ok), line, text), "nil 2 There is no word `prnt`. Did you mean `print`?")
    is("and nothing began", none:reached() .. tostring(none:waiting()), "0nil")
    run, said = begin(P.breaks)
    is("a problem in the first moment, with `start`", said(), "0 begins, 0 print lost, 0 problem 2 Nothing can be divided by 0.")
  end

  do                                                                 -- events
    local run, said = begin(P.old)
    said(); run:step()
    run:send("down", "a"); is("an event counts from the next step on", said(), "")
    run:step(); is("and there it is", said(), "2 print a at 0")
    run:send_at(2.5 * STEP, "up", "a"); run:send_at(3.25 * STEP, "down", "a"); run:go_to(4 * STEP)
    is("just then", said(), "3.25 print a at 0")
    told("a time that is over", function() run:send_at(STEP, "down", "a") end, "This program is at 47040000 already, so nothing can go on or happen at 11760000.")
    told("going back", function() run:go_to(0) end, "This program is at 47040000 already")
    told("an event nobody has", function() run:send("dwon", "a") end, "there is no event `dwon`. Did you mean `down`?")
    told("a value that is wrong", function() run:send("knock", "a") end, "run, event `knock`: `knock` needs a number from 1 up, and this is the text \"a\".")
    told("a table that isn't a plain one", function() H.open(me, { hears = setmetatable({}, {}) }) end, "tell.open: `hears` has to be a table, and it is a table with a metatable.")
    told("one that goes too far", function() run:send("knock", 0) end, "`knock` needs a number from 1 up, and this is the number 0.")
    told("a name it hasn't got", function() run:send("knock", 1, "sfot") end, "Did you mean `soft`?")
    told("a value too few", function() run:send("knock") end, "`knock` needs a number from 1 up as its `times`, and it got nothing.")
    told("a value too many", function() run:send("knock", 1, "soft", 2) end, "`knock` takes 2 values, and it got 3.")
    told("an event before it begins", function() H.fresh(7, me):send("knock", 1) end, "There is no program yet, so `send` can't be done. First comes `start`.")
    told("a step before it begins", function() H.fresh(7, me):step() end, "There is no program yet, so `step` can't be done.")
    run = begin(P.knock); run:send("knock", 2, "soft"); run:send("knock", 1)
    is("before the step nothing happened", run:look("knocks"), 0)
    run:step(); is("an offer", run:look("knocks"), 3)
    told("an offer nobody has", function() run:look("knock") end, "there is no offer `knock`. Did you mean `knocks`?")
  end

  do                                                                 -- `open`
    told("a name in `hears` that no app tells", function() H.open(me, { hears = { pirnt = print } }) end, "tell.open, `hears`: there is no `tells` `pirnt`. Did you mean `print`?")
    told("something `open` doesn't take", function() H.open(me, { hear = {} }) end, "tell.open: there is no field `hear`.")
    told("a sum there is not", function() H.open(me, { maths = { sni = print } }) end, "tell.open, `maths`: there is no function `sni`. Did you mean `sin`?")
    local run, said = begin(P.hum); is("what an app tells", said(), "0 begins, 0 heard a 5, 0 heard b")
    is("which values, for who asks", run.tells.heard.takes[2].name .. run.events.knock.takes[1].kinds[1], "loudnumber")
    is("is a word of an app in the program", tostring(run:look("asks")) .. tostring(begin(P.asks):look("asks")), "falsetrue")
    run = H.fresh(7, me); run:start(P.hum); is("nobody has to hear it", run:reached(), 0)
    local bugs = {}
    local function bug(detail) bugs[#bugs + 1] = detail:match("^[^\n]*") end
    run, said = begin(P.liar, { hears = { bug = bug } })
    is("an app that tells something wrong", said(), "0 begins, 0 problem 1 Something went wrong in `liar` itself. It isn't your mistake.")
    H.check("run: and who wrote it reads why", #bugs == 1 and bugs[1]:find("^run, word `liar`: run, tells `heard`: `heard` needs a text") ~= nil, bugs[1])
    run:send("crack"); run:step(); run:look("cracked")
    H.check("run: an event and an offer that break", #bugs == 3 and bugs[2]:find("^run, event `crack`: ") and bugs[3]:find("^run, offers `cracked`: "), table.concat(bugs, " | "))
  end

  do                                                                 -- two at once, and a host with mistakes of its own
    local a, says_a = begin(P.old); local b, says_b = begin(P.old)
    a:step(); a:send("down", "a"); a:step(); for _ = 1, 7 do b:step() end
    is("two side by side know nothing of each other", says_a() .. " / " .. says_b(), "0 begins, 2 print a at 0 / 0 begins, 6 print old 1")
    local run, said, hears = begin(P.old)
    local note = hears.print
    hears.print = function(text) note(text); if text == "old 1" then error("oh", 0) end end
    local when, why
    for i = 1, 13 do local ok, bad = pcall(run.step, run); if not ok then when, why = i, bad end end
    is("what a function of the host throws comes out of `step`", when .. why, "6oh"); is("and the program goes on", said(), "0 begins, 6 print old 1, 12 print old 2")
    hears.print = function() run:step() end
    told("a step in the middle of a step", function() for _ = 1, 6 do run:step() end end, "`step` can't be done while the program is in the middle of something.")
  end

  do                                                                 -- one takes the place of the other
    local run, said = begin(P.asks); run:go_to(1.5 * SECOND); said()
    is("reload", run:reload(P.asks_too), true)
    is("the old one ends, then the new one speaks", said(), "90 answered, 90 begins, 90 ask New?")
    is("the host's time goes on", run:reached(), 1.5 * SECOND)
    run:send_at(1.6 * SECOND, "answer", "yes"); run:go_to(2 * SECOND); is("and counts for the new one", said(), "96 answered, 96 print yes")
    run, said = begin(P.old); run:go_to(2.5 * STEP); run:send_at(4 * STEP, "down", "a"); run:reload(P.new)
    is("what was to happen happens in the new one", (run:go_to(4 * STEP + 1)) or said(), "0 begins, 2.5 begins, 2.5 print new, 4 print new a")
    is("what is due, in the host's time", run:waiting(), 4.5 * STEP)      -- it looks at the key with each of its steps
    run:go_to(SECOND); is("and it comes then", said(), "17.5 print later")
    run, said = begin(P.later); run:reload(P.mood); is("a mistake later on doesn't count", said(), "0 begins, 0 print new, 0 begins, 0 print none")

    run = H.fresh(7, me); run:send("mood", "good")                   -- an event that lasts
    local got = {}
    run.hears.print = function(text) got[#got + 1] = text end
    run:start(P.mood); run:send("mood", "bad"); run:send("mood", "better"); run:step(); run:reload(P.mood); run:start(P.mood)
    is("an event that lasts is told to each new one", table.concat(got, " "), "good better better")
    run, said = begin(P.mood); run:send_at(5 * STEP, "mood", "good"); run:step(); said()
    run:reload(P.mood); is("one for later isn't so yet in a new program", said(), "1 begins, 1 print none")
    run:go_to(6 * STEP); run:reload(P.mood); is("and then it is", said(), "6 begins, 6 print good")
    run, said = begin(P.again)
    run:go_to(SECOND); is("it wants to begin again", said(), "0 begins, 0 print one, 6 again, 7 print never")
    run:start(P.again); is("and does, if who runs it says so", said(), "60 begins, 60 print one")
  end

  -- whoever hears that a program begins may send it something right there, or say what will happen
  for _, c in ipairs { { "begins", "start" }, { "begins", "start", P.old }, { "begins", "reload", P.old }, { "remark", "start" }, { "remark", "start", P.old }, { "remark", "reload", P.old }, { "remark", "replace", P.old } } do
    local run, said, hears = begin(c[3])
    function hears.remark() end
    hears[c[1]] = function() run:send("down", "a"); run:send_at(run:reached() + 2.5 * STEP, "knock", 3) end
    said(); assert(run[c[2]](run, P.sent)); run:go_to(4 * STEP)
    is(("sent while it hears `%s` of a `%s`%s"):format(c[1], c[2], c[3] and ", after another program" or ""), (said():gsub("^%d begins, ", "")), "1 print a, 2.5 print 3")
  end

  for name, line in pairs { wrong = "2 There is no word `prnt`. Did you mean `print`?", breaks = "2 Nothing can be divided by 0.",
    slow = "3 This has been going round for 200000 rounds without an end." } do
    local function patient() return { patience = H.module("patience").by_rounds(5000, 200000) } end
    local same, asked = begin(P.old, patient()); local run, said = begin(P.old, patient())
    local differs
    for i = 1, 40 do
      if i == 20 then
        local ok, at, text = run:reload(P[name])
        is("not taken over, " .. name, ("%s %s %s"):format(tostring(ok), at, text), "nil " .. line)
      end
      for _, r in ipairs { same, run } do if i % 9 == 0 then r:send(i % 2 == 0 and "up" or "down", "a") end r:step() end
      local a, b = asked(), said()
      if (a ~= b or same:reached() ~= run:reached() or same:waiting() ~= run:waiting()) and not differs then differs = ("step %d: `%s` and `%s`"):format(i, a, b) end
    end
    H.check("run: the old one goes on as if nothing had been, " .. name, not differs, differs)
  end

  -- however time is cut, also with a new program in the middle of a piece
  local random
  local function cut()
    random = H.seeded(5)
    local run, said = begin(P.first, { patience = H.module("patience").by_rounds(5000, 200000), chance = function(...) return random(...) end })
    return run, function() return said("\n") end
  end
  local function key(send) send("down", "a"); send("up", "a") end
  local function save(source) return function(run) assert(run:reload(P[source])) end end
  local SAMPLE = SECOND / 48000
  local events = { { 700 * SAMPLE, key }, { 9000 * SAMPLE, stop = save "second" }, { 9001 * SAMPLE, key }, { 31 * STEP, key }, { 100123 * SAMPLE, stop = save "first" }, { 100123 * SAMPLE, key } }
  local seen = H.module("tests/time").every_way(H, "two saves", cut, events, 4 * SECOND)
  local _, lines = seen:gsub("\n", "")
  H.check("run: enough happens", lines > 30 and seen:find("print 9000", 1, true) and select(2, seen:gsub("begins", "")) == 3, seen:sub(1, 400))
end
return { app = app, small = { [me] = P }, main = main }
