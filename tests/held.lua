-- A thing that is held still (`app.hold`, held.lua): its clock stands still, and nothing else in the program notices but by asking it. Let go, it goes on
-- from where it was. Every result here was worked out by hand, and each row with times in it comes out the same however the host cuts time.
local me = "tests/held"
-- What a row wants of the app, one for all runs, so each begins with `begin`. new: that one is held in `on("new")`, first: only the first of them. start: the left edge is held at `start`. listens: `on("held")` is told. stops:
-- somebody presses ctrl-C in it. lets_go: it lets that one go in it. takes: it takes that one away in it, when it is held or,
-- with takes_as = false, let go
local host = {}
local function brings(kit)
  return { name = "held", kit = kit, goes_on = true, uses = { "library" }, setup = function(app)
    local kept, trace, SECOND = app.memory(), {}, 705600000
    kept.parts, kept.swing = {}, 1
    local function note(at, ...)
      local r = { ... }
      for i, v in ipairs(r) do r[i] = app.text(v) end
      trace[#trace + 1] = ("%.10g %s"):format(at / SECOND, table.concat(r, " "))
    end
    local function out(...) note(app.moment().at, ...) end           -- where the lines are
    local function say(...) note(host.run and host.run:reached() or 0, ...) end      -- where the host is
    local function result(ok, why) say(ok == nil and "nil" or ok, why or "") end
    kept.asleep = {}
    local function called(name) if name == "Program" then return app.program() end for _, t in ipairs(app.things()) do if app.text(t) == name then return t end end return kept[name] end
    app.offers { name = "trace", run = function() return trace end }
    app.offers { name = "say", run = function() return say end }
    app.puts(function(name) return name == "lamp" end)
    app.on("start", function() kept.lamp = kept.lamp or app.put("lamp"); if host.start then assert(app.hold(app.program())) end end)
    app.on("new", function(t) if app.text(t) == host.new then if host.first then host.new = nil end app.hold(t) end end)
    app.on("before step", function() if host.before and app.now() > 0.5 then local name = host.before; host.before = nil; app.hold(called(name)) end end)
    app.on("held", function(t, yes)
      if host.stops then host.stops = nil; error("interrupted!", 0) end
      if host.listens then say("held", t, yes) end
      if host.lets_go == app.text(t) and yes then app.let_go(t) end
      if host.takes and yes == host.takes_as and app.text(t) == host.takes then app.remove(t) end
    end)
    app.on("gone", function(t) if host.takes then say("gone", t) end end)
    app.setting { name = "far", kind = "number", start = 0, help = "How far it is." }
    app.setting { name = "near", kind = "number", start = 0, help = "In the host, and to read it holds who has it.", get = function(t) if host.get and app.now() > 0.9 then app.hold(t) end return kept[t] or 0 end, set = function(t, v) kept[t] = v end }
    app.setting { name = "awake", kind = "yes or no", start = true, help = "In the host. No holds the thing.", get = function(t) return kept.asleep[t] == nil end,
      set = function(t, v) if v then kept.asleep[t] = nil; app.let_go(t) else kept.asleep[t] = true; app.hold(t) end end }
    app.unit { name = "swing", shown = "swings", goes_along = true, seconds = function() return kept.swing end }
    local function word(d) d.help = "Made up."; app.word(d) end
    word { name = "out", example = "out 1", takes = { { "values", "shown", many = true } }, run = function(_, ...) out(...) end }
    word { name = "hold", example = "hold cat", takes = { { "who", "thing" } }, run = function(_, who) for _, t in ipairs(app.items(who)) do app.hold(t) end end }
    word { name = "let_go", example = "let_go cat", takes = { { "who", "thing" } }, run = function(_, who) for _, t in ipairs(app.items(who)) do app.let_go(t) end end }
    word { name = "pause", run = function() app.hold(app.program()) end }
    word { name = "resume", run = function() app.let_go(app.program()) end }
    word { name = "hold_me", run = function(who) app.hold(who) end }
    word { name = "bring", example = "bring cat", takes = { { "what", "new thing" } }, run = function(who, what) app.new(what, who) end }
    word { name = "hatch", example = "hatch cat", takes = { { "what", "new thing" } }, gives = "thing", run = function(who, what) return app.new(what, who) end }
    word { name = "two", example = "two cat", takes = { { "what", "new thing" } }, gives = "thing", run = function(who, what) local first = app.new(what, who); app.new(what, who); return first end }
    word { name = "lay", example = "lay cat", takes = { { "what", "new thing" } }, gives = "thing", run = function(who, what) local t = app.new(what, who); app.hold(t); return t end }
    word { name = "slide", example = "slide 10 2s", takes = { { "to", "number" }, { "long", "time" } }, takes_time = true, sets = { "far" },
      run = function(who, to, long) local from = who.far; app.during(long, function(k) who.far = from + (to - from) * k end) end }
    word { name = "hits", example = 'hits "a"', takes = { { "name", "text" } }, takes_time = true, run = function(_, name)
      local at = app.moment()
      for i = 1, 4 do out(name .. i); at = app.later(at, app.time(1, "s")); app.wait_until(at) end end }
    word { name = "mark", run = function() kept.mark = app.later(app.moment(), app.time(1, "s")) end }
    word { name = "part", example = 'part "a"', takes = { { "name", "text" } }, opens = "part", run = function(who, name, lines) kept.parts[name] = function() return lines(app.layer(who)) end end }
    word { name = "at_once", example = "at_once", opens = "part", run = function(who, lines) lines(app.layer(who)) end }
    word { name = "hush", example = "hush cat 1s", takes = { { "who", "thing" }, { "long", "time" } }, run = function(_, who, long) who = app.items(who)[1]; app.hold(who); kept.hushed = { who = who, till = app.later(app.moment(), long) } end }
    app.on("before step", function() local h = kept.hushed; if h and app.passed(h.till) then kept.hushed = nil; app.let_go(h.who) end end)
    word { name = "all_of", example = "all_of cat", takes = { { "who", "thing" } }, run = function(_, who) local ok, why = pcall(app.hold, who); out("all_of,", ok or type(why) == "table" and why.text or tostring(why):gsub("^.-(app%.hold)", "%1")) end }
    word { name = "stands", example = "stands cat", takes = { { "who", "thing" } }, gives = "yes or no", run = function(_, who) return app.held(who) end }
    word { name = "does", example = 'does "hop"', takes = { { "what", "taught word" } }, run = function(_, what) kept.does = what end }
    word { name = "does_now", example = 'does_now "hop"', takes = { { "what", "taught word" } }, run = function(_, what) what() end }
    word { name = "its_way", example = 'its_way "hop"', takes = { { "what", "taught word" } }, takes_time = true, run = function(_, what) coroutine.wrap(what)() end }
    word { name = "grab", gives = "number", run = function(who) app.hold(who); return 1 end }
    word { name = "trips", example = "trips 1s", takes = { { "long", "time" } }, takes_time = true, run = function(_, long) app.during(long, function(k) if k > 0 then app.fail("Tripped.") end end) end }
    word { name = "sign", example = 'sign "a"', takes = { { "what", "live" } }, run = function(_, what) kept.sign = what end }
    local function event(name, run) app.event { name = name, run = run, takes = { { "a", "any", maybe = true }, { "b", "any", maybe = true } } } end
    event("hold", function(name) app.hold(called(name)) end)
    event("go", function(name) app.let_go(called(name)) end)
    event("tries", function(what, name) result(app[what](called(name))) end)
    event("drop", function(name) local t = called(name); kept[name] = t; app.remove(t) end)
    event("swing", function(length) kept.swing = length end)
    event("play", function(name) result(kept.parts[name]()) end)
    event("hop", function() result(kept.does()) end)
    event("sign", function() result(kept.sign()) end)
    event("let", function(name, what) result(app.let(called(name), what)) end)
    event("card", function(n) app.change(kept.lamp, { n = n }) end)
    event("near_card", function(near) app.change(kept.lamp, { near = near }) end)
    event("drag", function(name, near) kept[called(name)] = near end)      -- the host moves it, and tells nobody
    event("far", function(name, far) called(name).far = far end)
    event("mark", function() say(app.passed(kept.mark), app.seconds(kept.mark)) end)
    event("all", function() local r = {}; for _, t in ipairs(app.things()) do if app.text(t) ~= "lamp" then r[#r + 1] = app.text(t) .. " " .. app.text(app.held(t)) end end say(table.concat(r, " ")) end)
  end }
end
local function hold(at, name) return { at, "hold", name } end
local function go(at, name) return { at, "go", name } end
local function saves(at, source) return { at, replace = source } end
local STILL = "`cat` is held still, so it doesn't do `hop`."
local function waits(name) return ("`%s` is held still and hasn't begun, so this line waits until it goes on."):format(name or "cat") end
local ZERO = "Nothing can be divided by 0."
local OLD = 'cat\n  n = 0\n  every 1s\n    n += 1\n    out "old" n\ndog\n  every 2s\n    out "dog"'
local NEW, SLIP, SAME = OLD:gsub("old", "new"), OLD:gsub("n = 0", "n = 0\n  far = 1 / n"), "\n-- a note\n" .. OLD
local ALONE = 'dog\n  every 2s\n    out "dog"'
local LAMP = 'lamp\n  n = 0\n  every 1s\n    n += 1\n    out "lamp" n'
local BULB = 'cat\n  every 1s\n    out "cat"\n  bulb\n    every 1s\n      out "bulb"'
-- { what, the program, up to so many seconds, what comes, then what happens: { seconds, event, its values } or { seconds, replace = a program } }. with: what the
-- row wants of the app, see `host`. What comes: "2.2 cat" is a cat after 2.2 s, `!4 text` a mistake on line 4, and `?4 text` a remark on it
local CASES = {
  { "in a wait", 'cat\n  repeat 3\n    wait 1s\n    out "cat"\ndog\n  repeat 3\n    wait 1s\n    out "dog"', 5, "1 dog|2 dog|2.2 cat|3 dog|3.2 cat|4.2 cat", hold(0.5, "cat"), go(1.7, "cat") },
  { "held twice is held", 'cat\n  wait 1s\n  out "cat"', 5, "2.2 cat", hold(0.5, "cat"), hold(1, "cat"), go(1.7, "cat"), go(1.8, "cat") },
  { "between the rounds of an every", 'cat\n  every 1s\n    out "cat"', 4, "1 cat|2.75 cat|3.75 cat", hold(1.5, "cat"), go(2.25, "cat") },
  { "while it moves", 'cat\n  slide 10 2s\n  out "there" far\ndog\n  every 0.5s\n    out cat.far', 3.2, "0.5 2.5|1 5|1.5 5|2 5|2.5 7.5|3 there 10|3 10", hold(1.005, "cat"), go(2.005, "cat") },
  { "while it moves by a unit that goes along", 'cat\n  slide 10 2swings\n  out "there" far', 6, "4 there 10", hold(1, "cat"), { 1.5, "swing", 2 }, go(2, "cat") },
  -- it goes on with the picture: held between two steps for 48 of them, so by 2 s it has gone round 72 times, and the 73rd comes after the others
  { "in a while without a wait", 'cat\n  n = 0\n  while yes\n    n += 1\ndog\n  wait 2s\n  out cat.n', 2.5, "2 72", hold(0.505, "cat"), go(1.305, "cat") },
  -- it moves on with a step, at 1.6167 s, though its time is up at 1.6117 s: 1.6167 - 0.595 s are over then
  { "while it moves, and let go between two steps", 'cat\n  slide 10 2s\n  out "there" far\ndog\n  wait 1.613s\n  out cat.far\n  wait 0.004s\n  out cat.far', 3, "1.613 5|1.617 5.10833333333|2.595 there 10", hold(1.005, "cat"), go(1.6, "cat") },
  { "from moment to moment", 'cat\n  hits "c"', 7, "0 c1|1 c2|3.75 c3|4.75 c4", hold(1.5, "cat"), go(3.25, "cat") },
  -- held after 1 of 4, so 3/4 of it are left. A swing takes 2 s then
  { "in a unit that goes along", 'cat\n  wait 4swing\n  out "x"', 12, "9 x", hold(1, "cat"), { 2, "swing", 2 }, go(3, "cat") },
  { "in a unit that stands still", 'cat\n  wait 4swing\n  out "x"', 12, "7 x", hold(1, "cat"), { 2, "swing", math.huge }, go(3, "cat"), { 4, "swing", 1 } },
  { "the unit changes and changes back in the moment when it goes on", 'cat\n  wait 4swing\n  out "x"', 12, "6 x", hold(1, "cat"), { 3, "swing", 2 }, go(3, "cat"), { 3, "swing", 1 } },
  { "in a try", 'cat\n  try\n    wait 1s\n    n = 1 / 0\n  else\n    out "else"\n  out "on"', 4, "2.5 else|2.5 on", hold(0.5, "cat"), go(2, "cat") },
  -- the lines of the `while` end at 0.66 s, and those around it see that with the next step, at 0.6667 s. In between it is held for 2 s
  { "its while has just ended", 'cat\n  n = 0\n  teach go\n    while n < 1\n      wait 0.11s\n    slide 10 1s\n    out "there" far\n  go\ndog\n  wait 0.655s\n  cat.n = 1', 5, "3.66 there 10", hold(0.663, "cat"), go(2.663, "cat") },
  { "a while under a word that opens lines", 'cat\n  n = 0\n  at_once\n    while n < 3\n      wait 1s\n      n += 1\n      out n\n  out "on"', 6, "1 1|3 2|4 3|4 on", hold(1.5, "cat"), go(2.5, "cat") },
  { "by who it told", 'cat\n  wait 1s\n  tell dog bite\n  out "on"\ndog\n  teach bite\n    hold cat\n    out "bit"\n    wait 1s\n    out "later"', 4, "1 bit|2 later|3 on", go(3, "cat") },
  { "by itself, between two lines", 'cat\n  every 1s\n    out "a"\n    hold_me\n    out "b"', 5, "1 a|2.5 b|3.5 a|4.5 b", go(2.5, "cat"), go(4.5, "cat") },
  { "by itself, in a taught word that a word of the app does", 'cat\n  teach hop\n    hold_me\n    out "hop"\n  does_now "hop"\n  out "on"', 3, "0 hop|1 on", go(1, "cat") },
  { "by itself, in a try in such a word", 'cat\n  teach hop\n    out 1 / far\n  try\n    does_now "hop"\n  else\n    hold_me\n    out "else"', 3, "1 else", go(1, "cat") },
  { "by itself, in a taught word that the app does in a coroutine of its own", 'cat\n  teach hop\n    hold_me\n    out "hop"\n  its_way "hop"\n  out "on"', 3, "0 hop|1 on", go(1, "cat") },
  -- the test is done to its end, and its lines stand still
  { "by itself, in a test", 'cat\n  n = 0\n  teach go\n    while grab > n\n      out "in"\n  wait 1s\n  go\ndog\n  wait 1.5s\n  cat.n = 3', 4, "2 in", go(2, "cat") },
  { "by itself, where a value is read", 'cat\n  wait 1s\n  out "near" near\n  out "on"', 4, "1 near 0|2 on", go(2, "cat"), with = { get = true } },
  { "by itself, where a value is read, and a while comes behind it", 'cat\n  teach go\n    n = near\n    while n < 2\n      out n\n      n += 1\n    out "on"\n  wait 1s\n  go', 4,
    "2 0|2.016666667 1|2.033333333 on", go(2, "cat"), with = { get = true } },
  { "all in one word, itself too", 'cat\n  wait 1s\n  hold everyone\n  out "c"\ndog\n  every 0.4s\n    out "d"', 3.5, "0.4 d|0.8 d|1.5 cat yes dog yes|2.2 d|2.6 d|3 c|3 d|3.4 d", { 1.5, "all" }, go(2, "dog"), go(3, "cat") },
  { "told by another", 'cat\n  teach hop\n    out "hop"\ndog\n  every 1s\n    tell cat hop\n    out "told"\n    tell everyone hop', 3.5, "1 ?6 " .. STILL .. "|1 told|2 told|3 hop|3 told|3 hop", hold(0.5, "cat"), go(2.5, "cat") },
  { "when", 'n = 0\nevery 1s\n  n += 1\ncat\n  when n > 1\n    out "over"\n  when n is 3\n    out "three"', 6, "4.5 over", hold(1.5, "cat"), go(4.5, "cat") },
  { "an every that waits for a value", 'cat\n  every 1s\n    out speed\nwait 1s\nspeed = 5', 4, "3.5 5", hold(0.5, "cat"), go(2.5, "cat") },
  { "a test that broke, and another card", 'lamp\n  n = 0\n  when 1 / n > 1\n    out "x"', 3, "0 !3 " .. ZERO .. "|1.5 !3 " .. ZERO, hold(0.5, "lamp"), { 1, "card", 0 }, go(1.5, "lamp") },
  -- the lines of its `when` are due, and the lines of another hold it first
  { "just as its when begins", 'n = 0\nwait 0.505s\nn = 1\ndog\n  when n is 1\n    hold cat\ncat\n  when n is 1\n    out "w"', 3, "1.507 w", go(1.507, "cat") },
  { "it hasn't begun, and the left edge uses it", 'cat\n  size = 3\n  out "cat"\nout "edge"\nout cat.size\nout "on"', 3, "0 edge|0 ?5 " .. waits() .. "|2 cat|2 3|2 on", go(2, "cat"), with = { new = "cat" } },
  { "it hasn't begun, and a value of it is given", 'cat\n  size = 3\n  out "cat" size\ndog\n  cat.size = 5\n  out cat.size', 3, "0 ?5 " .. waits() .. "|2 cat 3|2 5", go(2, "cat"), with = { new = "cat" } },
  -- who waits began before the lines of the `when`, so it goes first
  { "it hasn't begun, and others ask", 'cat\n  size = 2\nwhen cat.size > 1\n  out "big"\ndog\n  out "dog"\n  out cat.size', 3, "0 dog|0 ?7 " .. waits() .. "|0 ?3 " .. waits() .. "|1 2|1 big", go(1, "cat"), with = { new = "cat" } },
  -- a dog waits for the size before it begins. Nobody waits so for one that is held, or all of the dog would without a word
  { "it has begun, and a value isn't there yet", 'cat\n  wait 1s\n  size = 2\ndog\n  out "dog"\n  out cat.size', 4,
    "0.5 dog|0.5 ?6 `cat` is held still, so this line waits until it goes on.|2.5 2", hold(0.5, "cat"), go(2, "cat") },
  { "it hasn't begun, and its part", 'cat\n  out "cat"\n  bulb\n    out "bulb"\nout "edge"', 3, "0 edge|0 held cat yes|1 held cat no|1 cat|1 bulb", go(1, "cat"), with = { new = "cat", listens = true } },
  { "it hasn't begun, and it is told something", 'cat\n  teach hop\n    out "hop"\ndog\n  each cat\n    tell it hop\n  out "on"', 3, "0 ?6 " .. STILL .. "|0 on", with = { new = "cat" } },
  { "it hasn't begun, and it goes while a line waits", 'cat\n  size = 2\ndog\n  out cat.size\n  out "never"', 2,
    "0 ?4 " .. waits() .. "|1 !4 `cat.size` has no value yet. If it may be missing, begin with `size = nothing` in `cat`.", { 1, "drop", "cat" }, with = { new = "cat" } },
  { "a part by itself, and then the outer one", BULB, 6, "1 cat|2.5 cat|3 cat no bulb yes|3.5 cat|4.5 cat|4.5 bulb|5.5 cat|5.5 bulb", hold(0.5, "bulb"), hold(1.5, "cat"), go(2, "cat"), { 3, "all" }, go(4, "bulb") },
  { "what the app hears", BULB, 0.95, "0.1 held cat yes|0.1 held bulb yes|0.3 cat yes bulb yes|0.4 held cat no|0.4 held bulb no", hold(0.1, "cat"), go(0.2, "bulb"), hold(0.2, "bulb"), go(0.3, "bulb"), { 0.3, "all" }, go(0.4, "cat"), with = { listens = true } },
  { "the app lets it go while it hears", BULB, 1.5, "0.1 held cat yes|0.1 held cat no|0.1 held bulb no|1 cat|1 bulb", hold(0.1, "cat"), with = { listens = true, lets_go = "cat" } },
  { "a new program", OLD, 8, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|6 dog|6.2 new 3|7.2 new 4", hold(2.5, "cat"), saves(3.5, NEW), go(5.2, "cat") },
  { "a new program with another when", 'cat\n  when far > 0\n    out "old"', 4, "1 taken|2 new", hold(0.5, "cat"), saves(1, 'cat\n  when far > 0\n    out "new"'), go(1.5, "cat"), { 2, "far", "cat", 1 } },
  { "a new program with a part in it", 'cat\n  out "cat"', 4, "0 cat|1 taken|2 bulb", hold(0.5, "cat"), saves(1, 'cat\n  out "cat"\n  bulb\n    out "bulb"'), go(2, "cat") },
  -- a bulb needs its cat, and one that is held doesn't keep the bulb from the other
  { "a new program with a part in it, and one of two hasn't begun", 'repeat 2\n  bring cat\ncat\n  out "cat"', 4, "0 cat|1 bulb|1 taken|2 cat|2 bulb", saves(1, 'repeat 2\n  bring cat\ncat\n  out "cat"\n  bulb\n    out "bulb"'), go(2, "cat"), with = { new = "cat", first = true } },
  { "two new programs", OLD, 8, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|4.2 taken|6 dog|6.2 newer 3|7.2 newer 4", hold(2.5, "cat"), saves(3.5, NEW), saves(4.2, (NEW:gsub("new", "newer"))), go(5.2, "cat") },
  { "a new program and back", OLD, 7, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|4.2 taken|6 dog|6.2 old 3", hold(2.5, "cat"), saves(3.5, NEW), saves(4.2, OLD), go(5.2, "cat") },
  { "a new program with the same lines", OLD, 7, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|5.7 old 3|6 dog|6.7 old 4", hold(2.5, "cat"), saves(3.5, SAME), go(5.2, "cat") },
  { "a new program that is refused", OLD, 7, "1 old 1|2 old 2|2 dog|3.5 refused 9 " .. ZERO .. "|4 dog|5.7 old 3|6 dog|6.7 old 4", hold(2.5, "cat"), saves(3.5, NEW .. "\nout 1 / 0"), go(5.2, "cat") },
  { "a new program that holds it and is refused", OLD, 4.5, "1 old 1|2 old 2|2 dog|2.5 refused 10 " .. ZERO .. "|3 old 3|4 old 4|4 dog", saves(2.5, OLD .. "\nhold cat\nout 1 / 0") },
  { "a new program that lets it go and is refused", OLD, 5.5, "1 old 1|2 old 2|2 dog|3 refused 10 " .. ZERO .. "|4 dog|5 old 3", hold(2.5, "cat"), saves(3, OLD .. "\nlet_go cat\nout 1 / 0"), go(4.5, "cat") },
  { "a new program with a mistake in it", OLD, 7, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|5.2 !3 " .. ZERO .. "|6 dog|6.2 old 3", hold(2.5, "cat"), saves(3.5, SLIP), go(5.2, "cat") },
  { "a new program without it, and one with it", OLD, 5.8, "1 old 1|2 old 2|2 dog|3.5 taken|4 dog|4.5 taken|5.5 old 1", hold(2.5, "cat"), saves(3.5, ALONE), saves(4.5, OLD) },
  { "one that the app put there, its lines gone and back", LAMP, 7, "1 lamp 1|1.7 none|1.7 taken|2.7 taken|3 yes |6.2 lamp 1", hold(1.5, "lamp"), saves(1.7, 'out "none"\nn = 1'), saves(2.7, LAMP), { 3, "tries", "held", "lamp" }, go(5.2, "lamp") },
  { "and let go while they are gone", LAMP, 5, "1 lamp 1|1.7 taken|2.7 taken|3.7 lamp 1|4.7 lamp 2", hold(1.5, "lamp"), saves(1.7, "n = 1"), go(2, "lamp"), saves(2.7, LAMP) },
  { "a new program, and others see the settings that it had", 'cat\n  far = 3\n  near = 3\ndog\n  every 1s\n    out cat.far cat.near', 4.5, "1 3 3|1.5 taken|2 3 0|2.7 taken|3 3 0|4 5 0", hold(0.5, "cat"), saves(1.5, 'cat\n  far = 4\n  near = 4\ndog\n  every 1s\n    out cat.far cat.near'),
    saves(2.7, 'cat\n  far = 5\ndog\n  every 1s\n    out cat.far cat.near'), go(3.5, "cat") },
  -- the `set` of such a setting is what lets the thing go, so it can't wait for that
  { "a new line of a setting that holds it lets it go", 'cat\n  awake = no\n  every 1s\n    out "cat"', 3.2, "1.5 taken|2.5 cat", saves(1.5, 'cat\n  awake = yes\n  every 1s\n    out "cat"') },
  { "and so does no line of it", 'cat\n  awake = no\n  every 1s\n    out "cat"', 3.2, "1.5 taken|2.5 cat", saves(1.5, 'cat\n  every 1s\n    out "cat"') },
  { "a card changed meanwhile, of one that is in the host", 'lamp\n  near = 1\nevery 1s\n  out lamp.near', 4.5, "1 1|1.5 taken|2 0|3 30|4 30", hold(0.5, "lamp"), saves(1.5, 'lamp\n  n = 1\nevery 1s\n  out lamp.near'), { 2.5, "near_card", 30 }, go(3.5, "lamp") },
  { "a new program, and the host has the value", 'cat\n  near = 3\ndog\n  every 1s\n    out cat.near', 4.5, "1 3|1.5 taken|2 8|3 8|4 4", hold(0.5, "cat"), saves(1.5, 'cat\n  near = 4\ndog\n  every 1s\n    out cat.near'), { 1.7, "drag", "cat", 8 }, go(3.5, "cat") },
  { "a new program, and somebody gives it a value before its lines", 'cat\n  far = 3\ndog\n  every 1s\n    out cat.far', 4.5, "1 3|1.2 taken|2 7|3 7|4 7", hold(0.5, "cat"), saves(1.2, 'cat\n  n = 1\ndog\n  every 1s\n    out cat.far'), { 1.5, "far", "cat", 7 }, go(3.5, "cat") },
  { "app.let", 'lamp\n  teach on\n    out "on"', 4, "1 nil `lamp` is held still, so it doesn't do `on`.|2 on|2 yes ", hold(0.5, "lamp"), { 1, "let", "lamp", "on" }, go(2, "lamp"), { 2, "let", "lamp", "on" } },
  -- the lamp begins when `n` is there, so it does the word with the step after it was let go
  { "app.let said yes before it was held", 'wait 1s\nn = 5\nlamp\n  size = n\n  teach on\n    out "on" size', 4, "0.5 yes |2.5 on 5", { 0.5, "let", "lamp", "on" }, hold(0.6, "lamp"), go(2.5, "lamp") },
  { "lines that the app does later", 'cat\n  part "a"\n    out "a"', 4, "1 a|1 yes |2 nil `cat` is held still.|3 a|3 yes ", { 1, "play", "a" }, hold(1.5, "cat"), { 2, "play", "a" }, go(2.5, "cat"), { 3, "play", "a" } },
  { "a taught word that the app does later", 'cat\n  teach hop\n    give 5\n  does "hop"', 4, "1 nil `cat` is held still.|2 5 ", hold(0.5, "cat"), { 1, "hop" }, go(1.5, "cat"), { 2, "hop" } },
  { "a text that stays up to date", 'cat\n  n = 1\n  sign "n {n}"\ndog\n  wait 1s\n  cat.n = 2', 4, "0.7 n 1 |1.5 n 2 ", hold(0.5, "cat"), { 0.7, "sign" }, { 1.5, "sign" } },
  { "its values, by a line and by an event", 'cat\n  wait 1s\n  out far\ndog\n  wait 0.7s\n  out cat.far\n  cat.far = 5\n  out cat.far', 4, "0.7 0|0.7 5|2 7", hold(0.5, "cat"), { 1, "far", "cat", 7 }, go(1.5, "cat") },
  { "its values, by a card", 'lamp\n  n = 1\n  wait 1s\n  out n\ndog\n  wait 0.7s\n  out lamp.n', 4, "0.7 9|2 9", hold(0.5, "lamp"), { 0.6, "card", 9 }, go(1.5, "lamp") },
  { "a moment that a line of it took", 'cat\n  mark', 4, "0.4 no 1|1.4 no 1.9|1.8 no 2|2.1 yes 2", { 0.4, "mark" }, hold(0.5, "cat"), { 1.4, "mark" }, go(1.5, "cat"), { 1.8, "mark" }, { 2.1, "mark" } },
  { "and it goes while it is held", 'cat\n  mark', 4, "1.4 no 1.5|1.6 yes 1.5", hold(0.5, "cat"), { 1, "drop", "cat" }, { 1.4, "mark" }, { 1.6, "mark" } },
  { "what the app is told", 'cat\n  out "cat"', 4, "0 cat|1 yes |1 yes |1 yes |1 no |2 nil This `cat` isn't there any more.|2 nil This `cat` isn't there any more.|2 no ",
    { 1, "tries", "hold", "cat" }, { 1, "tries", "held", "cat" }, { 1, "tries", "let_go", "cat" }, { 1, "tries", "held", "cat" },
    { 2, "drop", "cat" }, { 2, "tries", "hold", "cat" }, { 2, "tries", "let_go", "cat" }, { 2, "tries", "held", "cat" } },
}

-- lines that a thing is told: `tell cat` with lines under it. They are its own: nothing of them is done while it is held, and who told them doesn't wait for that
local TOLD = 'cat\n  a = 1\ndog\n  tell cat\n    wait 1s\n    out "in"\n    wait 1s\n    out "end"\n  out "on"'
local FAILS = 'cat\n  a = 1\ndog\n  try\n    tell cat\n      wait 1s\n      out 1 / 0\n  else\n    out "else"\n  out "on"'
local STILL_LINES = "`cat` is held still, so it doesn't do these lines."
for _, c in ipairs {
  { "it is told lines", 'cat\n  n = 0\nwait 1s\ntell cat\n  out "in"\n  n = 7\nout "on" cat.n', 3, "1 ?4 " .. STILL_LINES .. "|1 on 0", hold(0.5, "cat"), go(2, "cat") },
  { "it is told lines before it has begun", 'cat\n  n = 0\n  out "cat"\nwait 1s\ntell cat\n  n = 7\nout "on"', 3, "1 ?5 " .. STILL_LINES .. "|1 on|2 cat", go(2, "cat"), with = { new = "cat" } },
  { "in lines that it was told", TOLD, 5, "0.5 on|2.5 in|3.5 end", hold(0.5, "cat"), go(2, "cat") },
  { "in lines that it was told, twice", TOLD, 5, "0.5 on|2 in|4 end", hold(0.5, "cat"), go(1.5, "cat"), hold(2.5, "cat"), go(3.5, "cat") },
  { "who told them", TOLD, 5, "1 in|2 end|3 on", hold(0.5, "dog"), go(3, "dog") },
  { "who told them, and not for so long", TOLD, 5, "1 in|2 end|2 on", hold(0.5, "dog"), go(1.5, "dog") },
  { "both, and in one moment", TOLD, 5, "2 in|3 end|3 on", hold(0.5, "cat"), hold(0.5, "dog"), go(1.5, "cat"), go(1.5, "dog") },
  { "both, the other way round", TOLD, 5, "2 in|3 end|3 on", hold(0.5, "dog"), hold(0.5, "cat"), go(1.5, "dog"), go(1.5, "cat") },
  -- when the dog goes on, the cat isn't doing these lines any more
  { "both, and who told them goes on first", TOLD, 5, "1.5 on|3 in|4 end", hold(0.5, "dog"), hold(0.7, "cat"), go(1.5, "dog"), go(2.7, "cat") },
  { "both, and it goes while they are held", TOLD, 5, "2 on", hold(0.5, "dog"), hold(0.7, "cat"), { 1, "drop", "cat" }, go(2, "dog") },
  { "lines that a thing tells its own part", 'cat\n  bulb\n    a = 1\n  wait 0.1s\n  tell bulb\n    wait 1s\n    out "in"\n  out "on"', 5, "2.6 in|2.6 on", hold(0.5, "cat"), go(2, "cat") },
  { "lines that a part tells the thing it is in", 'cat\n  a = 1\n  bulb\n    tell cat\n      wait 1s\n      out "in"\n    out "on"', 5, "2.5 in|2.5 on", hold(0.5, "cat"), go(2, "cat") },
  { "lines in lines", 'cat\n  a = 1\nbird\n  b = 1\ndog\n  tell cat\n    tell bird\n      wait 1s\n      out "bird"\n    out "cat"\n  out "dog"', 5, "0.5 dog|1 bird|2 cat", hold(0.5, "cat"), go(2, "cat") },
  { "it holds itself in lines that it was told", 'cat\n  a = 1\ndog\n  tell cat\n    hold cat\n    out "in"\n  out "on"', 3, "0 on|1 in", go(1, "cat") },
  { "it holds itself in them, behind a wait", 'cat\n  a = 1\ndog\n  tell cat\n    wait 1s\n    hold cat\n    out "in"\n  out "on"', 3, "1 on|2 in", go(2, "cat") },
  { "who told them, by a line of them", 'cat\n  a = 1\ndog\n  tell cat\n    hold dog\n    out "in"\n  out "on"', 3, "0 in|1 on", go(1, "dog") },
  { "a slip in such lines, for who told them still waits", FAILS, 5, "2 else|2 on", hold(0.5, "dog"), go(2, "dog") },
  { "a slip in such lines, and who told them went on", FAILS, 5, "0.5 on|2.5 !7 " .. ZERO, hold(0.5, "cat"), go(2, "cat") },
  { "lines under a new thing", 'mine = hatch cat\n  far = 5\nout mine.far\ncat\n  out "cat" far', 3, "0 ?1 " .. waits() .. "|1 cat 0|1 5", go(1, "cat"), with = { new = "cat" } },
  { "nobody is held: such lines come when those of who tells them would", 'cat\n  a = 1\ndog\n  wait 0.5s\n  tell cat\n    wait 0.5s\n    out "dog"\nbird\n  wait 1s\n  out "bird"', 2, "1 dog|1 bird" },
  { "nobody is held: a slip in them goes on where it was made", 'cat\n  a = 1\ndog\n  try\n    tell cat\n      wait 1s\n      out 1 / 0\n  else\n    out "dog"\nbird\n  wait 1s\n  out "bird"', 2, "1 dog|1 bird" },
  { "a moment that such lines took", 'cat\n  a = 1\ndog\n  tell cat\n    mark\n    wait 5s', 4, "1.4 no 1.9|1.8 no 2|2.1 yes 2", hold(0.5, "cat"), { 1.4, "mark" }, go(1.5, "cat"), { 1.8, "mark" }, { 2.1, "mark" } },
  { "a move in such lines", 'cat\n  a = 1\ndog\n  tell cat\n    slide 10 2s\n    out "there" far\n  out "on"', 5, "1 on|3 there 10", hold(1, "cat"), go(2, "cat") },
  -- no time of its own goes by in a round, so the next one comes a step later, as without holding
  { "by itself, in rounds that take no time", 'cat\n  n = 0\n  repeat\n    n += 1\n    out n\n    hold_me', 2.5, "0 1|1.016666667 2|2.016666667 3", go(1, "cat"), go(2, "cat") },
  { "by itself, in rounds of a while", 'cat\n  n = 0\n  while yes\n    n += 1\n    out n\n    hold_me', 2.5, "0 1|1.016666667 2|2.016666667 3", go(1, "cat"), go(2, "cat") },
  -- what the page says about it
  { "just when it is due: what the host sends comes first", 'cat\n  wait 1s\n  out "x"', 4, "2 x", hold(1, "cat"), go(2, "cat") },
  { "a when that was yes and is no again", 'cat\n  n = 0\n  when n > 1\n    out "yes"\ndog\n  wait 1s\n  cat.n = 5\n  wait 0.5s\n  cat.n = 0', 4, "", hold(0.5, "cat"), go(2, "cat") },
  { "let go, and it isn't held", 'cat\n  wait 1s\n  out "x"', 2, "0.5 yes |1 x", { 0.5, "tries", "let_go", "cat" }, with = { listens = true } },
  { "one that comes meanwhile isn't held", 'wait 1s\nbring cat\ncat\n  out "cat"\ndog\n  wait 1.5s\n  out "dog"', 4, "1 cat|2.5 dog", hold(0.5, "dog"), go(1.5, "dog") },
  { "its question stays open", 'cat\n  title = ask "Who?"\n  out title', 4, "3 Tom", hold(1, "cat"), { 2, "answer", "Tom" }, go(3, "cat") },
  { "a new program, and others see the values that it had", 'cat\n  n = 1\n  wait 0.1s\n  n = 5\ndog\n  wait 2s\n  out cat.n', 4, "1 taken|2 5|3 new 6", hold(0.5, "cat"), saves(1, 'cat\n  n = 1\n  wait 0.1s\n  n = 6\n  out "new" n\ndog\n  wait 2s\n  out cat.n'), go(2.9, "cat") },
  { "it goes while it is held, and nobody hears that it isn't any more", 'cat\n  n = 1', 2, "0.5 held cat yes|1.5 no ", hold(0.5, "cat"), { 1, "drop", "cat" }, { 1.5, "tries", "held", "cat" }, with = { listens = true } },
  { "app.let before its first line", 'lamp\n  teach on\n    out "on"\n  out "lamp"', 3, "1 nil `lamp` is held still, so it doesn't do `on`.|2 lamp", { 1, "let", "lamp", "on" }, go(2, "lamp"), with = { new = "lamp" } },
  -- a word that holds for a time keeps the moment, and looks at it before each step. So it is let go also if the lines that said it end
  { "for a time, by a word", 'cat\n  every 1s\n    out "x"\ndog\n  hush cat 1.5s', 4, "2.5 x|3.5 x" },
  { "for a time, by lines that end meanwhile", 'cat\n  every 1s\n    out "x"\ndog\n  hush cat 1.5s', 4, "2.5 x|3.5 x", { 1, "drop", "dog" } },
  -- the compiler knows whose lines these are, so it doesn't matter which one came last, nor whether it has begun
  { "lines under a new thing, and the word brings one more", 'c = two cat\n  far = 5\nout c.far\ncat\n  out "cat" far', 3, "0 ?1 " .. waits() .. "|1 cat 0|1 5", go(1, "cat"), with = { new = "cat" } },
  { "lines under a line that brings a thing", 'two cat\n  far = 5\nout "on"\ncat\n  out "cat" far\n  wait 0.1s\n  out far', 3, "0 ?1 " .. waits() .. "|1 cat 0|1 on|1.1 5", go(1, "cat"), with = { new = "cat" } },
  { "lines under a new thing that the word holds", 'c = lay cat\n  far = 5\nout c.far\ncat\n  out "cat" far', 3, "0 cat 0|0 ?1 `cat` is held still, so this line waits until it goes on.|1 5", go(1, "cat") },
  { "the app takes it away while it hears", BULB, 1.5, "0.1 held cat yes|0.1 gone bulb|0.1 gone cat", hold(0.1, "cat"), with = { listens = true, takes = "cat", takes_as = true } },
  { "the app takes it away while it hears that it goes on", BULB, 1.5, "0.1 held cat yes|0.1 held bulb yes|0.2 held cat no|0.2 gone bulb|0.2 gone cat", hold(0.1, "cat"), go(0.2, "cat"), with = { listens = true, takes = "cat", takes_as = false } },
  -- in lines that a word opens `me` is a layer, and it stands for its thing where one is asked for
  { "by a word that takes a thing, in lines done later", 'cat\n  part "a"\n    hold me\n  wait 2s\n  out "x"', 4, "1 yes |2.5 x", { 1, "play", "a" }, go(1.5, "cat") },
  { "by a word that doesn't, in such lines", 'cat\n  at_once\n    hold_me\n  wait 1s\n  out "x"', 4, "2 x", go(1, "cat") },
  { "`me` in such lines", 'cat\n  teach hop\n    out "hop"\n  at_once\n    tell me hop\n    out (stands me)', 4, "0 hop|0 no" },
  { "its name isn't there yet, and somebody asks for it", 'cat\n  wait 1s\n  name = "Tom"\ndog\n  out cat.name', 4, "0.5 ?5 `cat` is held still, so this line waits until it goes on.|2 Tom", hold(0.5, "cat"), go(1.5, "cat") },
  { "what the app is told of one whose name isn't there yet", 'cat\n  wait 1s\n  name = "Tom"', 1, "0.5 held cat yes", hold(0.5, "cat"), with = { listens = true } },
  -- the first step after half a second
  { "before a step", 'cat\n  every 1s\n    out "x"', 4, "2.683333333 x|3.683333333 x", go(2.2, "cat"), with = { before = "cat" } },
} do CASES[#CASES + 1] = c end
-- the left edge: `app.hold(app.program())` holds its own lines, and nothing of the things
local EDGE = 'n = 1\nwait 0.1s\nn = 5\ncat\n  wait 2s\n  out n'
local EDGE_NEW = 'n = 1\nwait 0.1s\nn = 6\nout "new" n\nm = 3\ncat\n  wait 2s\n  out n\ndog\n  out "dog" m'
local LEFT = "The left edge is held still"
for _, c in ipairs {
  { "a wait and an every", 'wait 1.1s\nout "edge"\nevery 1s\n  out "round"\ncat\n  every 1s\n    out "cat"', 6, "1 cat|2 cat|3 cat|3.2 round|3.3 edge|4 cat|4.2 round|5 cat|5.2 round", hold(0.5, "Program"), go(2.7, "Program") },
  { "a menu goes on while the rest of it stands still", 'score = 0\nevery 1s\n  score += 1\nwhen score is 1\n  out "one"\nmenu\n  wait 0.5s\n  pause\n  wait 3s\n  out score\n  resume\n  out score', 4.5, "3.5 0|3.5 0|4 one" },
  { "a when that a thing makes true", 'n = 0\nwhen n > 1\n  out "over"\ncat\n  every 1s\n    n += 1', 6, "4.5 over", hold(1.5, "Program"), go(4.5, "Program") },
  { "a while", 'n = 0\nwhile n < 3\n  wait 1s\n  n += 1\n  out n\ncat\n  wait 2s\n  out "cat" n', 6, "1 1|2 cat 1|3 2|4 3", hold(1.5, "Program"), go(2.5, "Program") },
  -- `hop` is taught there. The left edge stands still in it, and the cat doesn't
  { "a word that is taught there and done by a thing", 'teach hop\n  wait 1s\n  out "hop"\nhop\nout "edge"\ncat\n  hop\n  out "cat"', 4, "1 hop|1 cat|2.5 hop|2.5 edge", hold(0.5, "Program"), go(2, "Program") },
  { "lines that it tells a thing are done", 'cat\n  a = 1\ntell cat\n  wait 1s\n  out "in"\nout "on"', 4, "1 in|2 on", hold(0.5, "Program"), go(2, "Program") },
  { "it waits for a value of a thing", 'cat\n  wait 1s\n  size = 4\nout cat.size\nout "on"', 4, "2 4|2 on", hold(0.5, "Program"), go(2, "Program") },
  { "by a line of its own", 'every 1s\n  out "a"\n  pause\n  out "b"\ncat\n  every 0.7s\n    out "cat"', 4, "0.7 cat|1 a|1.4 cat|2.1 cat|2.5 b|2.8 cat|3.5 a|3.5 cat", go(2.5, "Program") },
  { "by a line of a thing, which goes on", 'every 0.4s\n  out "e"\ncat\n  wait 1s\n  pause\n  out "on"', 3, "0.4 e|0.8 e|1 on|2.2 e|2.6 e", go(2, "Program") },
  { "just when it is due", 'wait 1s\nout "x"', 4, "2 x", hold(1, "Program"), go(2, "Program") },
  { "before its first line: who needs nothing of it begins", 'n = 5\nout "edge" n\ncat\n  out "cat"\ndog\n  out "dog" n', 3, "0 cat|2 edge 5|2 dog 5", go(2, "Program"), with = { start = true } },
  { "in `new`, before its first line", 'n = 5\nout "edge" n\ncat\n  out "cat"\ndog\n  out "dog" n', 3, "0 cat|2 edge 5|2 dog 5", go(2, "Program"), with = { new = "program" } },
  { "before its first line, with a when and an every", 'n = 5\nwhen n is 5\n  out "when"\nevery 1s\n  out "every"\ncat\n  when n is 5\n    out "cat"', 4, "2 when|2 cat|3 every", go(2, "Program"), with = { start = true } },
  { "a new program with the same lines", 'every 1s\n  out "a"', 4, "1 a|2 taken|3 a", hold(1.5, "Program"), saves(2, '-- a note\nevery 1s\n  out "a"'), go(2.5, "Program") },
  { "a new program with others: they begin when it goes on, and who needs a value of theirs waits", EDGE, 4, "1 taken|2 5|3 new 6|3 dog 3", hold(0.5, "Program"), saves(1, EDGE_NEW), go(2.9, "Program") },
  { "a new program that is refused", EDGE_NEW, 4, "1 refused 10 " .. ZERO .. "|2 1|2.05 new 6|2.05 dog 3", hold(0.05, "Program"), saves(1, (EDGE_NEW:gsub('"dog" m', "1 / 0"))), go(2, "Program") },
  { "a new program that holds it and is refused", 'every 1s\n  out "a"', 3.5, "1 a|1.5 refused 4 " .. ZERO .. "|2 a|3 a", saves(1.5, "pause\ncat\n  a = 1\n  out 1 / 0") },
  { "app.let to a thing that is there", 'every 1s\n  out "a"\nlamp\n  teach on\n    wait 0.2s\n    out "on"', 3, "1 yes |1.2 on|2.6 a", hold(0.4, "Program"), { 1, "let", "lamp", "on" }, go(2, "Program") },
  -- the lamp begins with the cat's value, at 1 s, and what was asked for comes with the step that falls there
  { "app.let to a thing that hasn't begun", 'a = 1\ncat\n  wait 1s\n  size = 4\nlamp\n  k = cat.size\n  teach on\n    out "on" k', 3, "0.5 yes |1 on 4", hold(0.4, "Program"), { 0.5, "let", "lamp", "on" } },
  { "app.let said yes before it was held", 'a = 1\ncat\n  wait 1s\n  size = 4\nlamp\n  k = cat.size\n  teach on\n    out "on" k', 3, "0.4 yes |1 on 4", { 0.4, "let", "lamp", "on" }, hold(0.5, "Program") },
  { "app.let to the program", 'teach hop\n  out "hop"', 3, "1 nil " .. LEFT .. ", so it doesn't do `hop`.|2 hop|2 yes ", hold(0.5, "Program"), { 1, "let", "Program", "hop" }, go(2, "Program"), { 2, "let", "Program", "hop" } },
  { "lines that the app does later", 'part "a"\n  out "a"', 3, "1 nil " .. LEFT .. ".|2 a|2 yes ", hold(0.5, "Program"), { 1, "play", "a" }, go(2, "Program"), { 2, "play", "a" } },
  { "a moment that a line of it took", 'mark', 3, "1.4 no 1.9|1.8 no 2|2.1 yes 2", hold(0.5, "Program"), { 1.4, "mark" }, go(1.5, "Program"), { 1.8, "mark" }, { 2.1, "mark" } },
  { "in a unit that goes along", 'wait 4swing\nout "x"\ncat\n  wait 4swing\n  out "cat"', 12, "7 cat|9 x", hold(1, "Program"), { 1, "swing", 2 }, go(3, "Program") },
  { "a thing too, and each goes on by itself", 'every 1s\n  out "a"\ncat\n  every 1s\n    out "cat"', 4, "2.5 a|3.2 cat|3.5 a", hold(0.5, "cat"), hold(0.5, "Program"), go(2, "Program"), go(2.7, "cat") },
  { "what the app is told of it", 'a = 1\ncat\n  b = 1', 2, "0.5 held program yes|0.6 yes |0.7 no |0.8 yes |1 held program no|1.1 no ", hold(0.5, "Program"), { 0.6, "tries", "held", "Program" }, { 0.7, "tries", "held", "cat" }, { 0.8, "tries", "hold", "Program" },
    go(1, "Program"), { 1.1, "tries", "held", "Program" }, with = { listens = true } },
  { "before a step", 'every 1s\n  out "x"', 3, "2.683333333 x", go(2.2, "Program"), with = { before = "Program" } },
  { "all things and not the left edge", 'every 1s\n  out "a"\ncat\n  hold everyone\n  out "cat"', 2.5, "1 a|2 a" },
} do c[1] = "the left edge: " .. c[1]; CASES[#CASES + 1] = c end
-- held at each step, and let go a thousandth of a second later: what goes on with the picture still does
local STEPS = {}
for i = 1, 90 do STEPS[2 * i - 1], STEPS[2 * i] = hold(i / 60, "cat"), go(i / 60 + 0.001, "cat") end

local THINK = 'cat\n  teach think\n    k = 0\n    repeat 2500\n      k += 1\n    out "done" k\ndog\n  wait 0.1s\n  tell cat think\n  out "on"'
local WAIT, SWINGS, ONE = 'cat\n  wait 1s\n  out "x"', "cat\n  wait 4swing", "lamp\n  out 1"
local TRIPS = 'cat\n  repeat 50\n    try\n      trips 1s\n    else\n      wait 0.01s\n  wait 1s\n  out "x"'
local OFTEN = 'cat\n  n = 0\nrepeat 1000\n  tell cat\n    n += 1'
local ALL_OF = 'cat\n  n = 1\nall_of cat'
local MOVES = 'cat\n  slide 10 1s\n  out "there" far'
local ROUNDS = 'cat\n  n = 0\n  while yes\n    n += 1\ndog\n  wait 1s\n  out cat.n'
local EVERY, COUNTS = 'every 1s\n  out "x"', 'n = 0\nrepeat 2500\n  n += 1\nout "edge" n\ncat\n  out "cat" n'
local LONG = 'a = 1\ncat\n  wait 1s\n  size = 0\nlamp\n  k = cat.size\n  repeat 2500\n    k += 1\n  teach on\n    out "on" k'
local small = { LONG, EVERY, COUNTS, ALL_OF, OFTEN, THINK, WAIT, SWINGS, ONE, BULB, TRIPS, MOVES, ROUNDS }
for _, c in ipairs(CASES) do
  small[#small + 1] = c[2]
  for i = 5, #c do if c[i].replace then small[#small + 1] = c[i].replace end end
end

local SECOND
local function begin(H, source, with, more)                          -- a run that has begun, and a function that gives its trace
  return function()
    for k in pairs(host) do host[k] = nil end
    for k, v in pairs(with or {}) do host[k] = v end
    local run, _, hears = H.fresh(7, me, more)
    host.run = run
    hears.problem = function(line, text) run:look("say")(("!%s %s"):format(tostring(line or "?"), text)) end
    hears.remark = function(line, text) run:look("say")(("?%s %s"):format(tostring(line or "?"), text)) end
    assert(run:start(source))
    return run, function() return table.concat(run:look("trace"), "|") end
  end
end
local function events_of(c)
  local r = {}
  for i = 5, #c do
    local e = c[i]
    local at = math.floor(e[1] * SECOND + 0.5)
    r[#r + 1] = e.replace and { at, stop = function(run)
      local ok, line, text = run:replace(e.replace)
      run:look("say")(ok and "taken" or ("refused %s %s"):format(tostring(line), text))
    end } or { at, function(send) send((table.unpack or unpack)(e, 2)) end }
  end
  return r
end
local function main(H)
  SECOND = H.module("moment").SECOND
  local every_way = H.module("tests/time").every_way
  local function is(name, got, want) H.check("held: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for _, c in ipairs(CASES) do H.try("held: " .. c[1], function()
    is(c[1], every_way(H, "held, " .. c[1], begin(H, c[2], c.with), events_of(c), c[3] * SECOND), c[4])
  end) end
  local function played(source, till, events, with, more)            -- once, and what comes. Gives the run too
    local run, trace = begin(H, source, with, more)()
    for _, e in ipairs(events) do run:send_at(math.floor(e[1] * SECOND + 0.5), e[2], e[3], e[4]) end
    run:go_to(till * SECOND)
    return trace(), run, trace
  end
  -- After 1000 rounds a calculation lets the others go first, up to the next step, so one of 2500 goes on with the first two steps after 0.1 s
  local function slow() return { patience = H.module("patience").by_rounds(999, 1e9) } end
  is("nobody is held in a long calculation", (played(THINK, 3, {}, nil, slow())), "0.1333333333 done 2500|0.1333333333 on")
  is("in a long calculation that another waits for", (played(THINK, 3, { hold(0.11, "cat"), go(1.11, "cat") }, nil, slow())), "0.11 on|1.133333333 done 2500")
  is("who waits for a long calculation", (played(THINK, 3, { hold(0.11, "dog"), go(1.005, "dog") }, nil, slow())), "0.1333333333 done 2500|1.005 on")
  is("who waits for a long calculation of one that goes", (played(THINK, 3, { hold(0.11, "dog"), { 0.112, "drop", "cat" }, go(1.005, "dog") }, nil, slow())), "1.005 on")
  -- the cat needs `n`, and that isn't due before the calculation is over. The same if the left edge begins later
  is("the left edge begins with a long calculation", (played(COUNTS, 3, {}, nil, slow())), "0.03333333333 edge 2500|0.03333333333 cat 2500")
  is("the left edge, held before a long calculation", (played(COUNTS, 3, { go(1, "Program") }, { start = true }, slow())), "1.033333333 edge 2500|1.033333333 cat 2500")
  -- a lamp that begins at 1 s and calculates for two steps, with a word that waits for it
  is("app.let to one that begins with a long calculation, and the left edge held", (played(LONG, 3, { { 0.4, "let", "lamp", "on" }, hold(0.5, "Program") }, nil, slow())), "0.4 yes |1.033333333 on 2500")
  -- lines that a thing is told are a task, and those that are done don't pile up until the next step
  is("a thousand times told in one moment", #select(2, played(OFTEN, 0, {})).T.tasks < 10, true)
  -- while something is held it may be let go at any time, so as with a clock that stands still it is the next step
  local _, run = played(WAIT, 0.7, { hold(0.5, "cat") })
  is("when something is due", run:waiting(), math.floor(0.7 * SECOND + 0.5))
  run:send("go", "cat"); run:step()
  is("when something is due after that", run:waiting(), 1.2 * SECOND)
  is("when something is due, with a unit that goes along", select(2, played(SWINGS, 0.7, { hold(0.5, "cat") })):waiting(), math.floor(0.7 * SECOND + 0.5))
  is("the left edge that hasn't begun", select(2, played(EVERY, 0.5, {}, { start = true })):waiting(), 0.5 * SECOND)
  is("one that hasn't begun", select(2, played(ONE, 0.5, {}, { new = "lamp" })):waiting(), 0.5 * SECOND)
  -- what went wrong in the middle of an app.during is over: else one more would stay with each round, and each of them would move along
  _, run = played(TRIPS, 1.5, { hold(1.4, "cat") })
  local left = 0
  for _, t in ipairs(run.T.tasks) do local way = t.goes; while way do left, way = left + 1, way.outer end end
  is("what is left of 50 that went wrong while they moved", #run.T.tasks .. " " .. left, "1 0")
  -- 64 times up to there: its second is over at 1.063 s, and it sees that behind the 64th, at 1.0677 s
  is("at each step, in a move", (played(MOVES, 1.6, STEPS)), "1.064 there 10")
  -- what is left until its next step is a time like any other, so it gets less at each step until it is over
  is("at each step, in a while", (played(ROUNDS, 1.6, STEPS)), "1 16")
  -- a program that begins again holds nothing, also if the app kept the thing
  for _, how in ipairs { "start", "reload" } do
    local _, again, all = played(WAIT, 0.7, { hold(0.5, "cat") })
    assert(again[how](again, WAIT)); again:go_to(again:reached() + 1.5 * SECOND)
    is("after " .. how, all():match("x$"), "x")
    _, again, all = played(EVERY, 0.7, { hold(0.5, "Program") })
    assert(again[how](again, EVERY)); again:go_to(again:reached() + 1.5 * SECOND)
    is("the left edge after " .. how, all():match("x$"), "x")
  end
  -- somebody presses ctrl-C while the app hears that it is held: no part is left out, and if the host goes on, all is as if nobody had
  local got, trace
  _, run, trace = played(BULB, 0.5, {}, { stops = true })
  run:send("hold", "cat")
  local ok, why = pcall(run.go_to, run, 0.6 * SECOND)
  is("ctrl-C while the app hears of it", tostring(ok) .. " " .. tostring(why), "false interrupted!")
  run:send_at(1.5 * SECOND, "all"); run:send_at(2 * SECOND, "go", "cat"); run:go_to(2.6 * SECOND); got = trace()
  is("ctrl-C while the app hears of it, and it goes on", got:gsub("^1%.5 cat yes bulb yes|(2%.%d+) cat|%1 bulb$", "both"), "both")
  -- what Tell keeps on a thing for this is in nobody's way: an app of kit 3 has hidden settings of names that were free before
  H.try("held: an app of kit 3 with hidden settings", function()
    local NAMES, said = { "Held", "Still", "Stood" }, {}
    -- the library is one of kit 3, and here it has them. They are in no mark, so a program that was built ahead still fits
    local hides, library = {}, H.file("apps/library/words")
    for k, v in pairs(library) do hides[k] = v end
    function hides.setup(app)
      library.setup(app)
      for _, name in ipairs(NAMES) do app.setting { name = name, hidden = true, kind = "number", start = 3, help = "Its own." } end
      app.event { name = "counts", run = function() for _, t in ipairs(app.things()) do for _, name in ipairs(NAMES) do t[name] = t[name] + 1; said[#said + 1] = t[name] end end end }
    end
    H.check("held: the library is of kit 3", library.kit == 3, library.kit)
    local two = H.module("host").open({ apps = { me }, hears = {} }, function(path)
      return path == me .. "/words" and brings(4) or path == "library/words" and hides or H.file("apps/" .. path) end, function(T, source) return H.make(T, source, {}, me) end)
    for k in pairs(host) do host[k] = nil end
    host.run = two
    assert(two:start(WAIT))
    two:send("counts"); two:send_at(0.5 * SECOND, "hold", "cat"); two:send_at(1 * SECOND, "counts"); two:send_at(1.7 * SECOND, "go", "cat"); two:send_at(2 * SECOND, "counts")
    two:go_to(3 * SECOND)
    is("an app of kit 3 with hidden settings", table.concat(said, " ") .. "|" .. table.concat(two:look("trace"), "|"), "4 4 4 5 5 5 6 6 6|2.2 x")
  end)
  -- a word gets every cat there is where only `cat` is said, and the message says what to do with that
  is("app.hold and all of a kind", (played(ALL_OF, 1, {})), "0 all_of, app.hold: it needs a thing of the program. This is every `cat` there is: go through them with `app.items`.")
  -- what came with kit 4
  for _, c in ipairs { { "app.hold", function(app) app.hold() end }, { "app.let_go", function(app) app.let_go() end }, { "app.held", function(app) app.held() end },
    { 'app.on("held")', function(app) app.on("held", function() end) end } } do
    local fine, said = pcall(H.module("host").open, { apps = { "old" }, hears = {} }, function(path)
      return path == "old/words" and { name = "old", kit = 3, setup = c[2] } or H.file("apps/" .. path) end, function() end)
    is("kit 3 has no " .. c[1], not fine and tostring(said):find("`" .. c[1] .. "`", 1, true) ~= nil and tostring(said):find("kit 4", 1, true) ~= nil or said, true)
  end
end
return { long = "hosted", app = brings(4), small = { [me] = small }, main = main }
