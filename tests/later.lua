-- What an app does later with what it got out of a program: the lines under its word, a text that stays up to date, a taught word (`T.for_later`).
-- A slip in one part is told on its line, and the other parts play on. And the line of a place that it noted, as it is now (`app.place(noted)`).
-- Each program is small, and what comes out was worked out by hand. The app is there with kit 4 and with kit 3, where all is as it was.
local me = "tests/later"
local function brings(kit, more)
  return { name = "later", kit = kit, goes_on = true, uses = { "library" }, setup = function(app)
    local kept, seen = app.memory(), {}
    kept.parts, kept.noted = {}, {}
    local function say(...) app.tell("print", table.concat({ ... }, " ")) end
    local function word(d) d.help = "Made up."; app.word(d) end
    local function layer(who) return app.layer(who, function(length) if app.seconds(length) == 7 then local x; return x.y end say("every", app.text(length)); return true end) end
    local function done(p)                                           -- one part, as an app goes over them
      local r = p.lines and p.lines(layer(p.who))
      say(p.name, r == nil and "nothing" or tostring(r))
    end
    local function all() for _, p in ipairs(kept.parts) do done(p) end end
    local function keep(who, name, lines) kept.parts[#kept.parts + 1] = { who = who, name = name, lines = lines } end
    word { name = "play", example = 'play "a"', takes = { { "name", "text" } }, opens = "part", run = keep }
    word { name = "plays", example = 'plays "a" 5', takes = { { "name", "text" }, { "much", "number", start = 1 } }, any_order = true, opens = "part", run = function(who, name, _, lines) keep(who, name, lines) end }
    word { name = "next", example = 'next "a"', takes = { { "name", "text" } }, opens = "part", run = function(...) all(); keep(...) end }
    word { name = "now", example = "now", opens = "part", run = function(who, lines) say("now", tostring(lines(layer(who)))); keep(who, "now", lines) end }
    word { name = "catches", example = "catches", opens = "part", run = function(who, lines)
      for _ = 1, 2 do local ok, why = pcall(lines, layer(who)); say("caught", tostring(ok), type(why) == "table" and tostring(why) or "-") end
      keep(who, "catches", lines) end }
    word { name = "fast", example = "fast 2", takes = { { "n", "number" } }, under = "part", run = function(_, n) say("fast", app.text(n)) end }
    word { name = "bring", example = "bring cat", takes = { { "what", "new thing" } }, run = function(who, what) app.new(what, who) end }
    word { name = "cracked", run = function() local x; return x.y end }
    word { name = "strike", run = all }
    word { name = "naps", takes_time = true, run = function() app.wait(app.time(50, "ms")); all() end }
    word { name = "sign", example = 'sign "a"', takes = { { "what", "live" } }, run = function(_, what) kept.sign = what end }
    word { name = "does", example = 'does "hop"', takes = { { "what", "taught word" } }, run = function(_, what) kept.does = what end }
    word { name = "patient", run = function()                         -- a part, and what is so for this word then
      local before = app.place("what"); all(); say("place", before == nil and app.place("what") == nil and "none" or "one") end }
    word { name = "typed", example = 'typed "a"', takes = { { "what", "text" } }, run = function() local a = app.place("what"); all(); local b = app.place("what"); say("typed", a.from, b.from) end }
    word { name = "finds", example = "if finds cat", takes = { { "who", "thing" } }, finds = true, run = function(_, who) all(); return app.items(who)[1] end }
    word { name = "fails", example = 'fails "a"', takes = { { "name", "text" } }, opens = "part", run = function(who, name, lines) keep(who, name, lines); local x; return x.y end }
    app.event { name = "ask", run = all }
    app.event { name = "sign", run = function() say("sign", tostring(kept.sign())) end }
    app.event { name = "peek", run = function() local r = app.peek(kept.sign); say("peek", tostring(r)) end }
    app.event { name = "hop", run = function(...) local r = kept.does(...); say("hop", r == nil and "nil" or app.text(r)) end, takes = { { "n", "any", maybe = true } } }
    app.event { name = "own", run = function() all(); local x; return x.y end }
    app.event { name = "catch", run = function() for _, p in ipairs(kept.parts) do local ok, why = pcall(done, p); say(p.name, "caught", tostring(ok), type(why) == "table" and tostring(why) or "-") end end }
    app.event { name = "fails", run = function() app.call("fails", app.program(), "f", function(on) say("in f"); if on then app.fail("no") end end) end }
    app.on("after step", function() if kept.each_step then all() end end)
    word { name = "hush", run = function() for _, p in ipairs(kept.parts) do p.lines(p.who) end end }
    word { name = "each_step", run = function() kept.each_step = true end }
    -- places
    word { name = "note", example = 'note "a"', takes = { { "what", "text" }, { "more", "text", many = true, maybe = true } }, run = function(_, what, ...)
      kept.noted[#kept.noted + 1] = app.place("what"); for i = 1, select("#", ...) do kept.noted[#kept.noted + 1] = app.place("more", i) end; seen[#seen + 1] = what end }
    word { name = "notes", example = 'notes 5 "a"', any_order = true, takes = { { "n", "number" }, { "what", "text" } }, run = function() kept.noted[#kept.noted + 1] = app.place("what") end }
    app.offers { name = "noted", run = function() return kept.noted end }
    app.offers { name = "places", run = function()
      local r = {}
      for i, p in ipairs(kept.noted) do local q = app.place(p); r[i] = q and (q.file and q.file .. " " or "") .. q.line .. (q.from and " " .. q.from .. "-" .. q.to or "") or "nil" end
      return table.concat(r, ", ")
    end }
    app.tells { name = "mark", takes = { { "place", "any" } } }
    app.event { name = "hand", takes = { { "place", "any" } }, run = function(p) local q = app.place(p); say("handed", q and q.line or "nil") end }
    -- one with a card, in a program that has lines for it
    app.puts(function(name) return name == "p" end)
    app.on("start", function() app.put("p", {}) end)
    app.event { name = "card", takes = { { "m", "number" } }, run = function(m) app.change(app.thing("p"), { m = m }) end }
    if more then more(app, kept, say) end
  end }
end
local ZERO = "Nothing can be divided by 0."
local LONG = "This has been going round for 5 seconds without an end."
local ONCE = "This takes time, and these lines are all done at one moment. Put it on a line before them, or under a `when` or an `every` of its own."
local EVER = "`repeat` without a number takes time, and these lines are all done at one moment. Say how often, like `repeat 4`."
local TIME = "This takes time, so it can't stand in a test or in a line that stays up to date. Do it first and give what comes back a name."
local UNHEARD = "These lines are all done at one moment, outside of all others, so nobody can be told something in them. Put the `tell` under a `when` or an `every` of its own."
local BROKEN = "Something went wrong in `%s` itself. It isn't your mistake."
local TWO = 'n = 0\na\n  play "a"\n    fast 5 / n\nb\n  play "b"\n    fast 2'
local HANGS = 'a\n  play "a"\n    repeat while yes\n      x = 1\nb\n  play "b"\n    fast 2'
local PART = 'n = 0\nplay "a"\n  '
-- { what, the program, what happens then, what comes out }. `/` stands before each thing that happens: `step`, or an event. A mistake is `!line text`
local CASES = {
  { "divided by 0, from an event", TWO, "ask ask", "/ !4 " .. ZERO .. " | a nothing | fast 2 | b true / a nothing | fast 2 | b true" },
  { "in any order", (TWO:gsub('play "a"', 'plays 5 "a"')), "ask", "/ !4 " .. ZERO .. " | a nothing | fast 2 | b true" },
  { "divided by 0, after each step", TWO .. "\neach_step", "step step", "/ !4 " .. ZERO .. " | a nothing | fast 2 | b true / a nothing | fast 2 | b true" },
  { "divided by 0, from a word of another task", TWO .. "\nc\n  wait 20ms\n  strike\n  print \"on\"", "step step", "/ / !4 " .. ZERO .. " | a nothing | fast 2 | b true | on" },
  { "divided by 0, from another word of the same one", 'n = 0\nplay "a"\n  fast 5 / n\nplay "b"\n  fast 2\nstrike\nprint "on"', "", "!3 " .. ZERO .. " | a nothing | fast 2 | b true | on" },
  { "from a word that waits", 'n = 0\nplay "a"\n  fast 5 / n\nnaps\nprint "on"', "step step step", "/ / / !3 " .. ZERO .. " | a nothing | on" },
  { "from a word in a try", 'n = 0\nplay "a"\n  fast 5 / n\ntry\n  strike\n  print "on"\nelse\n  print it', "", "!3 " .. ZERO .. " | a nothing | on" },
  { "without an end", HANGS, "ask ask", "/ !3 " .. LONG .. " | a nothing | fast 2 | b true / a nothing | fast 2 | b true", tick = 1 },
  { "without an end, and it brings things", 'coin\n  x = 1\na\n  play "a"\n    repeat while yes\n      bring coin\nb\n  play "b"\n    fast 2', "ask ask",
    "/ !5 " .. LONG .. " | a nothing | fast 2 | b true / a nothing | fast 2 | b true", tick = 1 },
  { "without an end, from a word of another task", HANGS .. '\nc\n  wait 20ms\n  strike\n  print "on"', "step step", "/ / !3 " .. LONG .. " | a nothing | fast 2 | b true | on", tick = 1 },
  { "while its own word is done", 'n = 0\nnow\n  fast 2\nnow\n  fast 5 / n\nprint "never"', "ask", "fast 2 | now true | !5 " .. ZERO .. " / fast 2 | now true" },
  { "its own word catches it", 'n = 0\ncatches\n  fast 5 / n\nprint "on"', "ask", "caught false " .. ZERO .. " | caught false " .. ZERO .. " | on / !3 " .. ZERO .. " | catches nothing" },
  { "a word that failed in a `try` isn't done any more", 'n = 0\ntry\n  fails "a"\n    fast 5 / n\nelse\n  print "caught"\nstrike\nprint "on"', "ask",
    "BUG later, word `fails` | caught | !4 " .. ZERO .. " | a nothing | on / a nothing" },
  { "the same word again", 'n = 0\nfails "a"\n  fast 5 / n', "ask", "BUG later, word `fails` | !2 " .. BROKEN:format("fails") .. " / !3 " .. ZERO .. " | a nothing" },
  { "the same word does those before it", 'n = 0\nnext "a"\n  fast 5 / n\nnext "b"\n  fast 2\nprint "on"', "ask", "!3 " .. ZERO .. " | a nothing | on / a nothing | fast 2 | b true" },
  { "a word that an event did, and it failed, at the same moment", 'x = 1', "fails+ask", "/ BUG later, event `fails` | !? " .. BROKEN:format("later") .. " | in f | !? No | f nothing" },
  { "a word that an event did, and it failed", 'x = 1', "fails ask", "/ BUG later, event `fails` | !? " .. BROKEN:format("later") .. " / in f | !? No | f nothing" },
  { "what takes time", PART .. 'wait 1s', "ask", "/ !3 " .. ONCE .. " | a nothing" },
  { "a `while`", PART .. 'while n is 0\n    fast 1', "ask", "/ !3 " .. ONCE .. " | a nothing" },
  { "`repeat` without a number", PART .. "fast 1\n  repeat\n    fast 2", "ask ask", "/ fast 1 | !4 " .. EVER .. " | a nothing / fast 1 | a nothing" },
  { "`repeat` with a number", PART .. "repeat 2\n    fast 2", "ask", "/ fast 2 | fast 2 | a true" },
  { "`repeat` without a number, in a taught word in it", 'teach f\n  repeat\n    x = 1\nplay "a"\n  f', "ask", "/ !2 " .. EVER .. " | a nothing" },
  { "somebody is told something", 'cat\n  teach go\n    x = 1\nplay "a"\n  tell cat go', "ask", "/ !5 " .. UNHEARD .. " | a nothing" },
  { "a value that isn't there yet", 'cat\n  wait 1s\n  m = 1\nplay "a"\n  fast cat.m', "ask", "/ !5 `cat.m` has no value yet. If it may be missing, begin with `m = nothing` in `cat`. | a nothing" },
  { "`fail`", PART .. 'fail "Not so loud"', "ask", "/ !3 Not so loud | a nothing" },
  { "a `try`", PART .. 'try\n    fast 5 / n\n  else\n    print it', "ask", "/ " .. ZERO .. " | a true" },
  { "a taught word in it", 'n = 0\nteach f\n  print 5 / n\nplay "a"\n  f', "ask", "/ !3 " .. ZERO .. " | a nothing" },
  { "a word of the app breaks in it", PART .. "cracked", "ask", "/ BUG later, word `cracked` | !3 " .. BROKEN:format("cracked") .. " | a nothing" },
  { "a function of the app for them breaks", PART .. "every 7s\n    fast 1", "ask", "/ BUG later, word `play` | !3 " .. BROKEN:format("play") .. " | a nothing" },
  { "the app itself, behind them", TWO, "own", "/ !4 " .. ZERO .. " | a nothing | fast 2 | b true | BUG later, event `own` | !? " .. BROKEN:format("later") },
  { "they do themselves", PART .. 'strike\n  strike', "ask", "/ !3 These lines do themselves again and again, one inside the other, and that is too deep. | a nothing" },
  { "a word of one's own that does itself in them", 'teach f\n  now\n    f\nf', "", "!3 `f` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`." },
  { "a text", 'n = 1\nsign "{5 / n}"\nwait 20ms\nn = 0', "sign step step sign sign peek", "/ sign 5 / / / !2 " .. ZERO .. " | sign nil / sign nil / peek nil" },
  { "a text that takes time", 'teach f\n  wait 1s\n  give 1\nsign "{f}"', "sign", "/ !4 " .. TIME .. " | sign nil", refused = true },
  { "a text with `repeat` without a number behind it", 'teach f\n  repeat\n    x = 1\n  give 1\nsign "{f}"', "sign", "/ !5 " .. TIME .. " | sign nil" },
  { "a text whose value isn't there yet", 'cat\n  wait 20ms\n  m = 1\nsign "{cat.m}"', "sign step step sign", "/ sign nil / / / sign 1" },
  { "a taught word", 'n = 1\nteach hop\n  give 5 / n\ndoes "hop"\nwait 20ms\nn = 0', "hop step step hop hop", "/ hop 5 / / / !3 " .. ZERO .. " | hop nil / hop nil" },
  { "a taught word that takes time", 'teach hop\n  wait 1s\ndoes "hop"', "hop", "/ !2 " .. TIME .. " | hop nil" },
  { "a taught word with `repeat` without a number", 'teach hop\n  repeat\n    x = 1\ndoes "hop"', "hop", "/ !2 " .. EVER .. " | hop nil" },
  { "its text is missing, with lines under it", 'a\n  play\n    fast 1', "", '<2: `play` needs a value after it. For example: play "a">' },
  { "its text is missing, and the lines look like those of a thing", 'play\n  x = 1\n  every 1s\n    fast 1', "", '<1: `play` needs a value after it. For example: play "a">' },
  { "and so in a thing", 'a\n  play\n    every 1s\n      fast 1', "", '<2: `play` needs a value after it. For example: play "a">' },
  { "and the line is in a thing inside", 'play\n  x = 1\n  b\n    fast 1', "", '<1: `play` needs a value after it. For example: play "a">' },
  { "and in one deeper in", 'a\n  play\n    x = 1\n    b\n      y = 1\n      every 1s\n        fast 1', "", '<2: `play` needs a value after it. For example: play "a">' },
  { "in a thing inside of one that isn't called like it", 'a\n  x = 1\n  b\n    fast 1', "", "<4: `fast` goes under a `catches` or `fails` or `next` or `now` or `play` or `plays` line, moved in.>" },
  { "a thing called like it, with none of its lines", 'play\n  x = 1\n  print x', "", "1" },
  { "a taught word without an end", 'teach hop\n  repeat while yes\n    n = 1\ndoes "hop"', "hop hop", "/ !2 " .. LONG .. " | hop nil / hop nil", tick = 1 },
  { "the patience of who asks is what it was", 'play "a"\n  x = 1\nteach hop\n  repeat while yes\n    hush\ndoes "hop"', "hop", "/ !4 " .. LONG .. " | hop nil", tick = 1 },
  { "`it` is what it was", 'n = 0\ncat\n  x = 1\nplay "a"\n  each 1, 2\n    if it is 3\n      fast 1\nif finds cat\n  print it', "", "a true | cat" },
  { "the place is what it was", 'x = "z"\nplay "a"\n  note "bc"\ntyped "ab"\npatient', "", "a true | typed 8 8 | BUG later, word `patient` | !5 " .. BROKEN:format("patient") },
}
-- With kit 3: what goes wrong is thrown at the app
local OLD = {
  { "from an event", TWO, "ask ask", "/ BUG later, event `ask` | !4 " .. BROKEN:format("later") .. " / BUG later, event `ask`" },
  { "the app catches it", TWO, "catch", "/ a caught false " .. ZERO .. " | fast 2 | b nothing | b caught true -" },
  { "from a word of another task", TWO .. "\nc\n  wait 20ms\n  strike\n  print \"on\"", "step step", "/ / !4 " .. ZERO },
  { "a text", 'n = 0\nsign "{5 / n}"', "peek sign", "/ !2 " .. ZERO .. " | peek nil / BUG later, event `sign` | !2 " .. BROKEN:format("later") },
}

local function open(H, kit, tick, more)
  local run, said = nil, {}
  local function note(s) said[#said + 1] = s end
  local hears = { print = note, remark = function() end, bug = function(text) note("BUG " .. text:match("^[^:]*")) end, mark = function(p) run.marked = p end,
    problem = function(line, text) note("!" .. tostring(line or "?") .. " " .. text) end }
  run = H.module("host").open({ apps = { "later" }, hears = hears, patience = H.ticking(tick or 0) }, function(path) return path == "later/words" and brings(kit, more) or H.file("apps/" .. path) end,
    function(T, source) return H.make(T, source, {}, me) end)
  return run, function() local r = table.concat(said, " | "); said = {}; return r end
end
local function played(H, kit, source, acts, tick)
  local run, said = open(H, kit, tick)
  local ok, line, text = run:start(source)
  if not ok then return ("<%s: %s>"):format(tostring(line), text) end
  local r = said()
  for act in acts:gmatch("%S+") do
    for event in act:gmatch("[^+]+") do if event ~= "step" then run:send(event) end end
    run:step()                                                       -- what was sent is there when the program goes on
    r = r .. " / " .. said()
  end
  return (r:gsub("^ ", ""):gsub("  ", " "):gsub(" $", "")), run
end
local function plays(H, is)
  for _, c in ipairs(CASES) do H.try("later: " .. c[1], function() is(c[1], played(H, 4, c[2], c[3], c.tick), c[4]) end) end
  for _, c in ipairs(OLD) do H.try("later: kit 3, " .. c[1], function() is("kit 3, " .. c[1], played(H, 3, c[2], c[3], c.tick), c[4]) end) end
end
-- ---------------------------------------------------------------- and a new program comes
local HANGS_NOT = HANGS:gsub("x = 1", "x = 1\n      stop")
local SAYS = 'a\n  play "a"\n    fast 1\n    repeat while yes\n      x = 1'
local MAYBE = 'n = 0\na\n  play "a"\n    repeat while n is 5\n      x = 1'
local MAYBE_NOT = MAYBE:gsub("n = 0", "n = 5") .. "\nstrike"
local CARD = 'p\n  m = 5\n  play "a"\n    repeat while m is 5\n      x = 1'
local ZERO_Z = 'z = 0\na\n  play "a"\n    repeat while z is 0\n      x = 1\nb\n  play "b"\n    fast 2'
-- What goes wrong is told once. After a save that is taken all lines are tried again, also those that had no end, and told again if it is still so. So with another card
local function saves(H, is)
  local run, said
  local function with(source, more) run, said = open(H, 4, 1, more); assert(run:start(source)); run:step(); said() end
  local function asked(name, ...) run:send(name or "ask", ...); run:step(); return said() end
  with(TWO)
  local ON = "a nothing | fast 2 | b true"
  is("a slip", asked(), "!4 " .. ZERO .. " | " .. ON)
  assert(run:replace("\n" .. TWO)); is("a save that didn't mend it", asked(), "!5 " .. ZERO .. " | " .. ON); is("and then once", asked(), ON)
  is("one that is refused", tostring((run:replace(TWO .. "\nprnt 1"))) .. " " .. tostring((run:replace(TWO .. "\nprint 1 / 0"))) .. " " .. asked(), "nil nil " .. ON)
  with(HANGS); is("no end", asked(), "!3 " .. LONG .. " | " .. ON)
  is("no end, and one that is refused", tostring((run:replace(HANGS .. "\nprnt 1"))) .. " " .. tostring((run:replace(HANGS .. "\nprint 1 / 0"))) .. " " .. asked(), "nil nil " .. ON)
  assert(run:replace("\n" .. HANGS)); is("no end, and a save that didn't mend it", asked(), "!4 " .. LONG .. " | " .. ON); is("no end, and then once", asked(), ON)
  assert(run:replace(HANGS_NOT)); is("no end, and it was mended", asked(), "!? " .. LONG .. " | " .. ON .. " | a true")      -- this app forgets no lines, so the old ones are done too, and they stand nowhere now, as with any slip
  -- told once doesn't show whether it was begun again: the line before it does
  with(SAYS); is("no end, the lines before it", asked() .. " / " .. asked(), "fast 1 | !4 " .. LONG .. " | a nothing / a nothing")
  is("no end, and not begun again after one that is refused", tostring((run:replace(SAYS .. "\nprnt 1"))) .. " " .. tostring((run:replace(SAYS .. "\nprint 1 / 0"))) .. " " .. asked(), "nil nil a nothing")
  with(ZERO_Z); is("no end, for a value", asked(), "!4 " .. LONG .. " | " .. ON)
  assert(run:replace((ZERO_Z:gsub("z = 0", "z = 1")))); is("no end, and it was mended elsewhere", asked(), "a true | fast 2 | b true")
  -- as with any slip: if it shows in the first moment of the new program, that isn't taken
  for what, source in pairs { ["divided by 0"] = TWO, ["no end"] = HANGS } do
    with(source); asked(); is(what .. ", in the first moment", tostring((run:replace(source .. "\nstrike"))) .. " " .. asked(), "nil " .. ON)
  end
  -- it hangs only in the first moment of a program that is refused: with the values of the old one it has an end
  with(MAYBE); is("it has an end", asked(), "a true")
  is("no end in a program that is refused", table.concat({ select(2, run:replace(MAYBE_NOT)) }, " "), "4 " .. LONG); is("and then it has one again", asked(), "a true")
  with(CARD)
  is("a thing with a card, no end", asked() .. " / " .. asked(), "!4 " .. LONG .. " | a nothing / a nothing"); asked("card", 0)
  is("and with another card", asked(), "a true")
end
-- ---------------------------------------------------------------- the line of a place as it is now
local NOTED = 'x = 1\ncat\n  note "ab" "cd"\n  notes 5 "ab"\n  n = 1\n  note "a{n}"\ndog\n  note "ab"\n'
local CAT = 'cat\n  note "ab" "cd"\n  notes 5 "ab"\n  n = 1\n  note "a{n}"\n'
local AT = "3 9-10, 3 14-15, 4 12-13, 6, 8 9-10"                      -- of NOTED
-- { what, the program that comes then, whether it is taken, where the five stand now }. The app forgets nothing here, so what begins anew is noted once more
local MOVES = {
  { "two lines above", "-- a\n\n" .. NOTED, "true", "5 9-10, 5 14-15, 6 12-13, 8, 10 9-10" },
  { "wider gaps, and moved in by a tab", 'x = 1\ncat\n\tnote   "ab"  "cd"\n\tnotes 5  "ab"\n\tn = 1\n\tnote "a{n}"\ndog\n  note "ab"\n', "true", "3 10-11, 3 16-17, 4 12-13, 6, 8 9-10" },
  { "a thing between, and they change places", 'x = 1\ndog\n  note "ab"\nbird\n  y = 1\n' .. CAT, "true", "7 9-10, 7 14-15, 8 12-13, 10, 3 9-10" },
  { "one has other lines", (NOTED:gsub("n = 1", "n = 2")), "true", "nil, nil, nil, nil, 8 9-10, 3 9-10, 3 14-15, 4 12-13, 6" },
  { "one is gone", 'x = 1\n' .. CAT, "true", "3 9-10, 3 14-15, 4 12-13, 6, nil" },
  { "a line in one is off", (NOTED:gsub("  n = 1", "  - n = 1"):gsub("a{n}", "a")), "true", "nil, nil, nil, nil, 8 9-10, 3 9-10, 3 14-15, 4 12-13, 6 9-9" },
  -- its lines are as they were, and the text stands there still
  { "one is off", (NOTED:gsub("dog", "- dog")), "true", AT },
  { "another name", (NOTED:gsub("dog", "cow")), "true", "3 9-10, 3 14-15, 4 12-13, 6, nil, 8 9-10" },
  { "refused before it begins", "\n" .. NOTED .. "prnt 1", "nil", AT },
  { "refused in its first moment", "\n" .. NOTED .. "print 1 / 0", "nil", AT },
}
local WITH = { ["tools.tell"] = '-- a\ncat\n  note "ab"\n' }
local WITH_THEN = { ["tools.tell"] = '\n\n-- a\ncat\n  note "ab"\n' }
local USES, USES_THEN = 'use "tools"\nx = 1', 'use "tools"\nx = 1\n-- a'
local TIMES = { NOTED, "\n" .. NOTED, "\n\n" .. NOTED, (NOTED:gsub("dog\n", "dog\n  m = 1\n")), NOTED }
local HANDED = 'cat\n  note "ab"'
local function places(H, is)
  local function fresh(kit, more) local run, said = open(H, kit or 4, 0, more); return run, said end
  local function look(run) return run:look("places") end
  for _, how in ipairs { "read", "made ready" } do
    local function of(source) return how == "read" and source or H.ready(me, source) end
    for _, c in ipairs(MOVES) do if how == "read" or c[1] ~= "refused before it begins" then H.try("later: " .. c[1] .. ", " .. how, function()
      local run = fresh(); assert(run:start(of(NOTED)))
      is("as it was, " .. how, look(run), AT)
      is(c[1] .. ", " .. how, tostring((run:replace(of(c[2])))) .. ": " .. look(run), c[3] .. ": " .. c[4])
    end) end end
  end
  local run, said = fresh(); run:start(NOTED)
  local r = {}
  for i = 2, #TIMES do assert(run:replace(TIMES[i])); r[#r + 1] = look(run) end
  is("one after another", table.concat(r, " / "), "4 9-10, 4 14-15, 5 12-13, 7, 9 9-10 / 5 9-10, 5 14-15, 6 12-13, 8, 10 9-10 / 3 9-10, 3 14-15, 4 12-13, 6, nil, 9 9-10 / "
    .. AT .. ", nil, 8 9-10")          -- what was in between is another text, and the one of the first is back
  -- a file of `use`
  run = fresh(); assert(run:start(H.ready(me, USES, WITH))); is("a file of `use`", look(run), "tools 3 9-10")
  assert(run:replace(H.ready(me, USES_THEN, WITH_THEN))); is("a file of `use`, then", look(run), "tools 5 9-10")
  -- handed on: to the host and back, and to a program that begins all over
  run, said = fresh(4, function(app, kept) app.on("replaced", function() app.tell("mark", app.place(kept.noted[1]) or app.nothing); app.tell("mark", kept.noted[1]) end) end)
  assert(run:start(HANDED)); assert(run:replace("\n" .. HANDED))
  is("told to the host", run.marked.line, 1 + 1)
  said(); run:send("hand", run.marked); run:step(); is("and it comes back", said(), "handed 3")
  assert(run:reload("\n\n" .. HANDED)); said(); run:send("hand", run.marked); run:step(); is("in a program that begins all over", said(), "handed 4")
  assert(run:reload("x = 1")); said(); run:send("hand", run.marked); run:step(); is("where it is gone", said(), "handed nil")
  -- what isn't one, and an app of kit 3
  for _, c in ipairs { { 4, { line = 2, from = 9, to = 10 }, "later: `app.place` takes the name of a value, or a place that it gave. This table is none: keep the one it gave, not a copy." },
    { 3, {}, "later: `app.place` with a place that it gave came with kit 4, so it needs `kit = 4`." } } do
    local why
    run = fresh(c[1], function(app) app.on("start", function() why = select(2, pcall(app.place, c[2])) end) end); run:start("x = 1")
    is("a table of somebody's own, kit " .. c[1], tostring(why), c[3])
  end
  for kit = 3, 4 do
    run = fresh(kit); run:start(HANDED)
    is("is it a plain table, kit " .. kit, tostring(getmetatable(run:look("noted")[1]) == nil), tostring(kit == 3))
  end
end
local small = { "\n" .. TWO, TWO .. "\nprnt 1", TWO .. "\nprint 1 / 0", "\n" .. HANGS, HANGS .. "\nprnt 1", HANGS .. "\nprint 1 / 0", SAYS, SAYS .. "\nprnt 1", SAYS .. "\nprint 1 / 0", HANGS .. "\nstrike", TWO .. "\nstrike", HANGS_NOT, ZERO_Z, (ZERO_Z:gsub("z = 0", "z = 1")), MAYBE, MAYBE_NOT, CARD, NOTED, HANDED, "\n" .. HANDED, "\n\n" .. HANDED, "x = 1" }
for _, c in ipairs(MOVES) do small[#small + 1] = c[2] end
for i, source in ipairs(TIMES) do if i > 1 and i < #TIMES then small[#small + 1] = source end end
for _, list in ipairs { CASES, OLD } do for _, c in ipairs(list) do small[#small + 1] = c[2] end end
local function main(H)
  local function is(name, got, want) H.check("later: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  plays(H, is)
  H.try("later: saves", function() saves(H, is) end)
  H.try("later: places", function() places(H, is) end)
end
return { app = brings(4), small = { [me] = small }, ready = { { me, USES, WITH }, { me, USES_THEN, WITH_THEN } }, main = main }
