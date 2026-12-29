-- A unit that goes along (`goes_along`): if it gets another length while something waits, so does what is left of that wait, at that very moment, however
-- the host cuts time. Every result here was worked out by hand. At first there are 120 swings a minute, so a swing is 0.5 s and a peal 2 s; at 60 it is twice that.
-- `puls` and `phrase` are as long as `swing` and `peal`, and say nothing: with them each program does what it did in Tell 1.2.
local me = "tests/along"
-- What the host changes by itself, without telling Tell: `rate`, in the place of the program's own. crack: what `seconds` gives in the place of a number.
-- One for all runs, so each begins with `begin`
local host = {}
local app = { name = "along", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
  local kept, trace = app.memory(), {}
  local function out(...)
    local r = { ... }
    for i, v in ipairs(r) do r[i] = app.text(v) end
    trace[#trace + 1] = ("%.0f %s"):format(app.moment().at, table.concat(r, " "))
  end
  app.offers { name = "trace", run = function() return trace end }
  app.setting { name = "rate", kind = "number", above = 0, start = 120, help = "How many swings in a minute." }
  app.setting { name = "far", kind = "number", start = 0, help = "How far it is." }
  local function swing()
    if host.crack then return host.crack() end
    return kept.still and math.huge or 60 / (host.rate or app.program().rate)
  end
  app.unit { name = "swing", shown = "swings", goes_along = true, seconds = swing }
  app.unit { name = "peal", shown = "peals", goes_along = true, seconds = function() return 4 * swing() end }
  app.unit { name = "puls", seconds = swing }
  app.unit { name = "phrase", shown = "phrases", seconds = function() return 4 * swing() end }
  app.unit { name = "nap", shown = "naps", seconds = function() return host.nap or 1 end }      -- this one has another length sometimes, and says nothing
  local function word(d) d.help = "Made up."; app.word(d) end
  word { name = "out", example = "out 1", takes = { { "values", "shown", many = true } }, run = function(_, ...) out(...) end }
  word { name = "pace", example = "pace 60", takes = { { "much", "number" } }, run = function(_, much) app.program().rate = much end }
  word { name = "halt", run = function() kept.still = true end }
  word { name = "drop", run = function(who) app.remove(who) end }
  word { name = "slide", example = "slide 2s", takes = { { "long", "time" } }, takes_time = true, sets = { "far" },
    run = function(who, long) local from = who.far; app.during(long, function(k) who.far = from + 100 * k end) end }
  word { name = "hits", example = 'hits "peal"', takes = { { "unit", "text" } }, takes_time = true,
    run = function(_, unit) for _ = 1, 4 do out("hit"); app.wait(app.time(0.25, unit)) end end }
  word { name = "nested", example = "nested 2s 1s", takes = { { "long", "time" }, { "short", "time" } }, takes_time = true, run = function(_, long, short)
    local first = true
    app.during(long, function() if first then first = false; app.wait(short); out("in it") end end)
  end }
  word { name = "cracks", example = "cracks 2s", takes = { { "long", "time" } }, takes_time = true, run = function(_, long) app.during(long, function(k) if k > 0.2475 then app.fail("no") end end) end }
  word { name = "promised", example = "promised 2s", takes = { { "long", "time" } }, takes_time = true, run = function(_, long) app.wait_until(app.later(app.moment(), long)) end }
  word { name = "due", example = "due 2s", takes = { { "long", "time" } }, run = function(_, long) out(app.seconds(app.later(app.moment(), long))) end }
  app.on("before step", function() if host.at and app.now() >= host.at then app.program().rate, host.at = 60, nil end end)
  app.on("before step", function() if host.halts and app.now() >= host.halts then kept.still, host.halts = true, nil end end)
  app.event { name = "pace", takes = { { "much", "number" } }, run = function(much) app.program().rate = much end }
  app.event { name = "still", run = function() kept.still = true end }
  app.event { name = "on", run = function() kept.still = false end }
  app.event { name = "let", takes = { { "word", "text" } }, run = function(name) app.let(app.things("cat")[1], name) end }
end }

local function old_units(source) return (source:gsub("swings", "pulses"):gsub("(%d)swing", "%1puls"):gsub("pulses", "puls"):gsub("peals", "phrases"):gsub("(%d)peal", "%1phrase"):gsub('"peal"', '"phrase"')) end
local TO60 = "\nb\n  wait %s\n  pace 60"
local function at(when) return TO60:format(when) end
local TRIO = { a = "a\n  wait 1s\n  wait 4swings\n  out \"a\"", b = "b\n  wait 1s\n  wait 4swings\n  out \"b\"", c = "c\n  wait 1s\n  pace 60" }
local function trio(x, y, z) return TRIO[x] .. "\n" .. TRIO[y] .. "\n" .. TRIO[z] end
local CRACKS = 'try\n  cracks 4swings\nelse\n  wait 1swing\n  out "x"\nwait 9s'
-- { what, the program, up to so many seconds, what comes with units that go along, and with those that don't, events = { seconds, name, value } }.
-- at: when the app itself changes it to 60, before a step. halts: when it stops the clock there. What comes: "14 x" is an x after 14 s. A number in brackets is in flicks
local CASES = {
  { "four peals", 'wait 4peals\nout "x"' .. at "2s", 15, "14 x", "8 x" },
  { "changed between two steps", 'wait 4peals\nout "x"' .. at "2.005s", 15, "13.995 x", "8 x" },
  { "changed soon", 'wait 4peals\nout "x"' .. at "1.234s", 15, "14.766 x", "8 x" },
  { "changed by an event", 'wait 4peals\nout "x"', 15, "13.995 x", "8 x", events = { { 2.005, "pace", 60 } } },
  { "twice as fast", 'wait 4peals\nout "x"', 9, "5 x", "8 x", events = { { 2, "pace", 240 } } },
  { "two units", 'wait 1s + 4swings\nout "x"' .. at "1.5s", 5, "4 x", "3 x" },
  { "every", 'every 4swings\n  out "x"' .. at "5s", 20, "2 x|4 x|7 x|11 x|15 x|19 x", "2 x|4 x|6 x|10 x|14 x|18 x" },
  { "four hits", 'b\n  wait 1s\n  pace 60\na\n  hits "peal"\n  out "x"', 5, "0 hit|0.5 hit|1 hit|2 hit|3 x", "0 hit|0.5 hit|1 hit|2 hit|3 x" },
  { "four hits, changed in the middle of one", 'hits "peal"\nout "x"' .. at "0.75s", 5, "0 hit|0.5 hit|1.25 hit|2.25 hit|3.25 x", "0 hit|0.5 hit|1 hit|2 hit|3 x" },
  { "a word that moves", 'wait 1s\nrate = 60\nbox\n  slide 4swings\n  out "there" far\neye\n  every 0.5s\n    out box.far', 3.2,
    "0.5 25|1 50|1.5 62.5|2 75|2.5 87.5|3 there 100|3 100", "0.5 25|1 50|1.5 75|2 there 100|2 100|2.5 100|3 100" },
  { "the change goes first", trio("c", "a", "b"), 6, "5 a|5 b", "5 a|5 b" },
  { "the change in between", trio("a", "c", "b"), 6, "5 a|5 b", "3 a|5 b" },
  { "the change goes last", trio("a", "b", "c"), 6, "5 a|5 b", "3 a|3 b" },
  { "changed and changed back at one moment", "wait 1swing\n" .. trio("c", "a", "b") .. "\nd\n  wait 1s\n  pace 120", 6, "3 a|3 b", "5 a|5 b" },
  { "a clock that is stopped and goes on", 'every 1swing\n  out "x"', 4.7, "0.5 x|1 x|3.5 x|4 x|4.5 x", "0.5 x|1 x|1.5 x", events = { { 1.2, "still" }, { 3.2, "on" } } },
  -- what the host sends at a moment comes before the waits that end there, and then the clock stands still, so none does. As with a thing that is held just then
  { "stopped just where a wait ends", 'wait 4swings\nout "x"', 9, "3 x", "2 x", events = { { 2, "still" }, { 3, "on" } } },
  { "stopped just where an every comes", 'every 4swings\n  out "x"', 6, "3 x|5 x", "2 x", events = { { 2, "still" }, { 3, "on" } } },
  { "stopped just where a move ends", 'box\n  slide 4swings\n  out "there" far', 6, "3 there 100", "2 there 100", events = { { 2, "still" }, { 3, "on" } } },
  { "stopped before the step in which a wait ends", 'wait 4swings\nout "x"', 9, "3 x", "2 x", events = { { 3, "on" } }, halts = 2 },
  -- the move is over at 1.99 s, and it sees that with the step at 2 s
  { "stopped between the end of a move and the next step", 'box\n  slide 3.98swings\n  out "there" far', 6, "1.99 there 100", "1.99 there 100", events = { { 1.995, "still" }, { 3, "on" } } },
  { "slower just where a wait ends", 'wait 4swings\nout "x"', 9, "2 x", "2 x", events = { { 2, "pace", 60 } } },
  -- lines of one moment go one after the other, and what is due just then is due already
  { "stopped by a line, just where a wait ends", 'wait 2s\nhalt\nb\n  wait 4swings\n  out "x"', 9, "2 x", "2 x", events = { { 3, "on" } } },
  -- 16 swings: up to the stop 2 for each second, 0.6 from 7.7 s to 8 s, and the rest takes 1 s each: 8 + 16 - 0.6 - 2 * 2.1234567 = 19.1530866
  { "stopped, on, and changed", 'wait 4peals\nout "x"\nb\n  wait 5s\n  out "b"', 20, "5 b|" .. "(23.4 - 2 * 2.1234567) x", "5 b|8 x", events = { { 2.1234567, "still" }, { 7.7, "on" }, { 8, "pace", 60 } } },
  { "nothing is left", 'wait 4swings - 1s\nout "x"', 2, "0.5 x", "1 x", events = { { 0.5, "pace", 600 } } },
  { "to and fro", 'wait 100peals\nout "x"\nb\n  while yes\n    pace 120\n    wait 0.1s\n    pace 60\n    wait 0.1s', 267, "266.65 x", "200 x" },
  { "in a try", 'try\n  wait 4peals\n  out "x"\n  y = 1 / 0\nelse\n  out "else"\nwait 1peal\nout "y"' .. at "2s", 20, "14 x|14 else|18 y", "8 x|8 else|12 y" },
  { "in a word that somebody is told", 'cat\n  teach nap_long\n    wait 4peals\n    out "x"\ntell cat nap_long' .. at "2s", 20, "14 x", "8 x" },
  { "in a word that others wait for", 'teach rest\n  wait 4peals\nrest\nout "x"' .. at "2s", 20, "14 x", "8 x" },
  { "under a while that ends in the middle", 'teach go\n  while clock.passed < 3\n    wait 4peals\n    out "never"\n  out "x"\ngo' .. at "2s", 20, "3 x", "3 x" },
  { "a thing that goes in the middle", 'cat\n  every 3s\n    drop\n  wait 4peals\n  out "never"\ndog\n  wait 2peals\n  out "x"' .. at "2s", 20, "6 x", "4 x" },
  { "what an app lets a thing do", 'cat\n  teach go\n    wait 4peals\n    out "x"', 20, "15 x", "9 x", events = { { 1, "let", "go" }, { 3, "pace", 60 } } },
  -- the inner one has 0.5 of its swing left at 0.25 s, the outer one 7/8 of 4
  { "a word that waits in what goes on", 'nested 4swings 1swing\nout "x"' .. at "0.25s", 5, "0.75 in it|3.75 x", "0.5 in it|2 x" },
  -- another unit in each: 7/8 of a peal are left at 0.25 s, and 15/16 of 8 swings
  { "a word that waits in what goes on, in another unit", 'nested 8swings 1peal\nout "x"' .. at "0.25s", 9, "3.75 in it|7.75 x", "2 in it|4 x" },
  { "in a try, and a mistake while something goes on", 'try\n  nested 4swings 1swing\n  y = 1 / 0\nelse\n  wait 1swing\n  out "x"' .. at "0.25s", 6, "0.75 in it|4.75 x", "0.5 in it|3 x" },
  -- it breaks with the first step in which more than 0.2475 of it are over: at 0.5 s, and at 0.75 s if it gets longer at 0.25 s
  { "a mistake in what goes on, in a try", CRACKS .. at "0.25s", 6, "1.75 x", "1.5 x" },
  -- the lines behind a word that moves are done with the next step, at 0.5167 s, and count from 0.51 s. They find the length that holds then
  { "changed between the end of a move and its step", 'slide 0.51s\nwait 4swings\nout "x"', 6, "4.51 x", "4.51 x", events = { { 0.513, "pace", 60 } } },
  { "a moment is promised", 'promised 4peals\nout "x"' .. at "2s", 15, "8 x", "8 x" },
  { "what the host was told stays", 'due 4peals\nwait 4peals\nout "x"' .. at "2s", 15, "0 8|14 x", "0 8|8 x" },
  { "changed before a step", 'wait 4peals\nout "x"', 15, "14 x", "8 x", at = 2 },
  { "one of its own is another one", 'rate = 120\nwait 4peals\nout "x"\nb\n  wait 2s\n  rate = 60', 15, "8 x", "8 x" },
  { "stopped when it begins", 'wait 1s\nwait 4swings\nout "x"', 6, "5 x", "", events = { { 0.5, "still" }, { 3, "on" } } },
  { "0 of it", 'wait 1s\nwait 0swings\nout "x"', 6, "1 x", "", events = { { 0.5, "still" } }, without = true },
  { "as much as was taken away", 'wait 1s\nwait 1peal - 4swings\nout "x"', 6, "3 x", "", events = { { 0.5, "still" }, { 3, "on" } }, without = true },
  { "more than was there", 'wait 1s\nwait 1s - 1swing\nout "x"', 6, "line 2: Wait can't go back in time, and this is -infs.", "", events = { { 0.5, "still" } }, without = true },
  -- 4 s - 1 swing are 3.5 s: 1.5 s of them are over. While the clock stands still it doesn't end either, and then 2 s are left
  { "a swing less, and stopped", 'wait 4s - 1swing\nout "x"', 9, "5.5 x", "3.5 x", events = { { 1.5, "still" }, { 3.5, "on" } } },
  -- a nap gets longer after 0.5 s, and that says nothing. A quarter of 1 s + 2 swings is over then, so 3/4 of 3 s are left
  { "beside a unit that says nothing", 'wait 1nap + 2swings\nout "x"', 5, "2.75 x", "2 x", events = { { 0.5, "pace", 60 } }, nap = 0.5 },
}

local SECOND
local function begin(H, source, more, at, halts)                            -- a run that has begun, and a function that gives its trace
  return function()
    host.rate, host.crack, host.nap, host.at, host.halts = nil, nil, nil, at, halts
    local run, T, hears = H.fresh(7, me, more)
    hears.problem = function(line, text) table.insert(run:look("trace"), ("line %s: %s"):format(tostring(line), text)) end
    assert(run:start(source))
    return run, function() return table.concat(run:look("trace"), "|") end, T
  end
end
local function in_flicks(text)                                       -- "14 x|15 y", with the times in flicks
  local r = {}
  for one in text:gmatch("[^|]+") do
    local stopped = one:match("^%(23%.4 %- 2 %* 2%.1234567%)")
    local n = stopped and (23.4 * SECOND - 2 * math.floor(2.1234567 * SECOND + 0.5)) or tonumber(one:match("^[%d%.]+ "))
    r[#r + 1] = n and ("%.0f%s"):format(stopped and n or n * SECOND, one:match(stopped and "%).*$" or " .*$"):gsub("^%)", "")) or one
  end
  return table.concat(r, "|")
end
local function events_of(c)
  local r = {}
  for i, e in ipairs(c.events or {}) do r[i] = { math.floor(e[1] * SECOND + 0.5), function(send) if c.nap then host.nap = c.nap end if e[3] then send(e[2], e[3]) else send(e[2]) end end } end
  return r
end
local function rows(H, is)
  local every_way = H.module("tests/time").every_way
  for _, c in ipairs(CASES) do for _, goes in ipairs { true, false } do if goes or not c.without then
    local name = c[1] .. (goes and "" or ", and it says nothing")
    H.try("along: " .. name, function()
      is(name, every_way(H, "along, " .. name, begin(H, goes and c[2] or old_units(c[2]), nil, c.at, c.halts), events_of(c), c[3] * SECOND), in_flicks(c[goes and 4 or 5]))
    end)
  end end end
end

-- Gliding: 10 swings a minute less in each second, from 120 to 60. The sum goes over the steps and asks nothing of Tell
local GLIDES = 'a\n  repeat 4\n    wait 2peals\n    out "x"\nwhile rate > 60\n  rate -= 10 * deltatime'
local function gliding(H)
  local got = H.module("tests/time").every_way(H, "along, gliding", begin(H, GLIDES), {}, 30 * SECOND)
  local rate, now, swings, ends = 120, 0, 0, {}
  while #ends < 4 do
    if rate > 60 + 1e-9 then rate = rate - 10 / 60 end
    local more = rate / 60 / 60                                      -- so many swings until the next step
    if swings + more >= 8 * (#ends + 1) then ends[#ends + 1] = now + (8 * (#ends + 1) - swings) / rate * 60 end
    now, swings = now + 1 / 60, swings + more
  end
  local n, wrong = 0, nil
  for x in got:gmatch("(%d+) x") do n = n + 1; if not ends[n] or math.abs(x - ends[n] * SECOND) > 1 then wrong = ("%d: %s and %.2f"):format(n, x, (ends[n] or 0) * SECOND) end end
  H.check("along: gliding", n == 4 and not wrong and math.abs(ends[1] - 5.0779116) < 1e-7 and math.abs(ends[4] - 29.0083333) < 1e-7, wrong or got)
end

local FOUR = 'wait 4peals\nout "x"'
local X14, X8 = "14 x", "8 x"
local function by_the_host(H, is)                                    -- it changes the length itself, between two calls of `go_to`
  for _, before in ipairs { 1, 7, 100 } do for _, behind in ipairs { 1, 7, 100 } do
    local run, trace = begin(H, FOUR)()
    for i = 1, before do run:go_to(2 * SECOND * i / before) end
    host.rate = 60
    for i = 1, behind do run:go_to((2 + 13 * i / behind) * SECOND) end
    is(("the host changes it, %d pieces and %d"):format(before, behind), trace(), in_flicks(X14))
  end end
  local run, trace = begin(H, FOUR)()
  run:go_to(2 * SECOND)
  is("when it is due", run:waiting(), 8 * SECOND)
  host.rate = 60
  is("when it is due, right after the host changed it", run:waiting(), 14 * SECOND)
  run:go_to(15 * SECOND)
  is("and then it ends there", trace(), in_flicks(X14))
  is("nothing can happen any more", run:waiting(), nil)
  run, trace = begin(H, FOUR)()                                      -- due just where the host stands: over, whatever it changes then
  run:go_to(8 * SECOND); host.rate = 60; run:go_to(20 * SECOND)
  is("the host changes it where it ends", trace(), in_flicks(X8))
end
local GONE = 'cat\n  every 1.5s\n    drop\n  wait 4peals\nb\n  wait 1s\n  halt'
local BETWEEN = 'wait 4.01swings\nout "x"'
local ENDS = 'rate = 137\nwait 5swings\nout "x"'                    -- 300 / 137 s are 1545109489.05 flicks: it ends at a whole one, and a bit is over
local function at_the_end(H, is)                                     -- changed at the very moment when a wait ends
  for _, how in ipairs { "by the host", "by an event" } do
    local run, trace = begin(H, ENDS)()
    if how == "by the host" then run:go_to(1545109489); host.rate = 60 else run:send_at(1545109489, "pace", 60) end
    run:go_to(9 * SECOND)
    is("changed where it ends, " .. how, trace(), "1545109489 x")
  end
  -- sent without a time, between two steps: it comes with what is due next, and before that
  local run, trace = begin(H, BETWEEN)()
  run:go_to(2.005 * SECOND); run:send("still"); run:go_to(3.005 * SECOND); run:send("on"); run:go_to(9 * SECOND)
  is("stopped where it ends, without a time", trace(), "2128560000 x")      -- 3.0167 s: so does `on`, and that is the next step
  local _, T
  run, _, T = begin(H, CRACKS)()
  run:go_to(3 * SECOND)
  is("nothing is left of what broke in a try", #T.tasks == 1 and T.tasks[1].waits, nil)
end
local function standing(H, is)                                       -- `waiting` while the clock stands still
  local run, trace = begin(H, FOUR)()
  local step = SECOND / 60
  run:send_at(2 * SECOND + 5, "still"); run:go_to(2 * SECOND + 10)
  is("the next step, while it stands still", run:waiting(), 2 * SECOND + step)
  run:go_to(3 * SECOND)
  is("later too", run:waiting(), 3 * SECOND)                         -- the step just there is still to come
  for _ = 1, 30 do run:step() end
  is("and with steps", run:waiting(), 3 * SECOND + 30 * step)
  run:send_at(4 * SECOND, "on"); run:go_to(4 * SECOND + 1)
  is("it goes on", run:waiting(), 10 * SECOND - 5)
  run:go_to(11 * SECOND)
  is("with what was left", trace(), ("%.0f x"):format(10 * SECOND - 5))
  is("nothing any more", run:waiting(), nil)
  run = begin(H, GONE)()
  run:go_to(3 * SECOND)
  is("one that is gone doesn't wait", run:waiting(), nil)
  run = begin(H, FOUR)(); run:stop()
  is("after `stop`", run:waiting(), nil)
end

-- a new program, while `a` waits
local WAITS = 'a\n  wait 4peals\n  out "x"\n'
local OTHER, WRONG = "rate = 60\n" .. WAITS, "rate = 60\n" .. WAITS .. "wait 0swings\ny = 1 / 0"
local WRONG_TOO = "rate = 60\n" .. WAITS .. "b\n  wait 1peal\n  out \"b\"\nc\n  y = 1 / 0"
local WITH_B = "rate = 60\n" .. WAITS .. 'b\n  wait 1peal\n  out "b"'
local function anew(H, is)
  local function play(name, how, source, taken, want, events, more)
    H.try("along: " .. name, function()
      local run, trace = begin(H, WAITS)()
      for _, e in ipairs(events or {}) do run:send_at(e[1] * SECOND, e[2]) end
      run:go_to(2 * SECOND)
      is(name .. ": is it taken", (run[how](run, source)) == true, taken)
      if more then more(run) end
      run:go_to(25 * SECOND)
      is(name, trace(), in_flicks(want))
    end)
  end
  play("a new left edge with another rate", "replace", OTHER, true, X14)
  play("one that has a wait too", "replace", WITH_B, true, "6 b|14 x")
  play("a refused one", "replace", WRONG, false, X8)
  play("a refused one that has a wait too", "replace", WRONG_TOO, false, X8)
  play("a refused one, and changed after it", "replace", WRONG_TOO, false, X14, nil, function(run) run:send_at(2 * SECOND, "pace", 60) end)
  play("a refused `reload`", "reload", WRONG_TOO, false, X8)
  play("`reload`", "reload", WITH_B, true, "4 b|16 x")               -- all begins anew, with 60, and its own time does too
  -- it stands still from 1 s to 4 s, so 1 of 8 s is over
  local STILL = { { 1, "still" }, { 4, "on" } }
  play("a new one while it stands still", "replace", OTHER, true, "18 x", STILL)
  play("a new one with a wait while it stands still", "replace", WITH_B, true, "8 b|18 x", STILL)
  play("a refused one while it stands still", "replace", WRONG_TOO, false, "11 x", STILL)
end

local BROKEN = "Something went wrong in `swing` itself. It isn't your mistake."
local MORE = '\nb\n  wait 4s\n  wait 1swing\n  out "b"'
local function breaks(H, is)
  for _, c in ipairs { { "a text", function() return "a" end, 'gave the text "a"' }, { "a mistake", function() error("oh", 0) end, "says: oh" }, { "0", function() return 0 end, "gave the number 0" } } do
    local bugs = {}
    local run, trace = begin(H, 'wait 4swings + 6s\nout "x"', { hears = { bug = function(detail) bugs[#bugs + 1] = detail end } })()
    run:go_to(2 * SECOND); host.crack = c[2]
    for i = 1, 60 do run:go_to((2 + i / 10) * SECOND) end
    is("told once, " .. c[1], trace(), "line nil: " .. BROKEN)
    is("and to who wrote it, " .. c[1], table.concat(bugs, "|"), "along, unit `swing`: `seconds` has to give a number above 0, and it " .. c[3] .. ".")
    is("it waits as long as it did, " .. c[1], run:waiting(), 8 * SECOND)
    run:go_to(9 * SECOND)
    is("and it ends there, " .. c[1], trace(), "line nil: " .. BROKEN .. "|" .. in_flicks(X8))
  end
  -- It breaks at 2 s and is well again at 3 s, with 60. Until then it goes on as it was, so 6 of 16 swings are over, and the 10 that are left take 10 s
  local function bad() return "a" end
  local function begun(source) local bugs = {}; local run, trace = begin(H, source, { hears = { bug = function() bugs[#bugs + 1] = 1 end } })(); return run, trace, bugs end
  local run, trace = begun('wait 16swings\nout "x"' .. MORE)
  run:go_to(2 * SECOND); host.crack = bad
  run:go_to(3 * SECOND); host.crack, host.rate = nil, 60
  is("well again, and it goes along", run:waiting(), 4 * SECOND)
  run:go_to(14 * SECOND)
  is("nobody else has to wait in it for that", trace(), "line nil: " .. BROKEN .. "|" .. in_flicks "5 b|13 x")
  -- broken twice, and well in between: told twice. The second time it is broken by a word that lasts
  local bugs
  run, trace, bugs = begun('nested 16swings 20s\nout "x"')
  for i = 1, 40 do
    host.crack = (i > 10 and i <= 20 or i > 30) and bad or nil
    run:go_to(i / 10 * SECOND)
  end
  is("broken twice, and well in between", trace() .. " " .. #bugs, "line nil: " .. BROKEN .. "|line nil: " .. BROKEN .. " 2")
  -- a new program tells its own anew, though it is broken all the time
  run, trace, bugs = begun(WAITS)
  run:go_to(1 * SECOND); host.crack = bad; run:go_to(2 * SECOND)
  assert(run:replace("n = 1\n" .. WAITS)); run:go_to(3 * SECOND); run:go_to(4 * SECOND)
  is("told again to a new program", trace() .. " " .. #bugs, (("line nil: " .. BROKEN .. "|line nil: " .. BROKEN .. " 2"):gsub("swing", "peal")))
end
-- A wait that begins while its unit gives no length takes the last good one. { what, the program, broken from and until, what else happens: { at, fn }, what comes }. A peal is 2 s
local ROUNDS = 'every 1peal\n  out "x"'
local ROUNDS_ANEW, ROUNDS_REFUSED = "n = 1\n" .. ROUNDS, ROUNDS .. "\ny = 1 / 0"
local LATE = 'wait 1peal\nout "x"\nwait 1s\nwait 1peal\nout "x"'
local BEGINS = {
  { "a round of `every`", ROUNDS, 3.9, 4.1, nil, "2 x|4 x|6 x|8 x" },
  { "a round of `repeat`", 'repeat\n  wait 1peal\n  out "x"', 3.9, 4.1, nil, "2 x|4 x|6 x|8 x" },
  { "broken for many rounds", ROUNDS, 1.9, 6.5, nil, "2 x|4 x|6 x|8 x" },
  { "a word that waits", 'wait 1peal\nhits "peal"', 1.9, 2.1, nil, "2 hit|2.5 hit|3 hit|3.5 hit" },
  { "a word that lasts", 'wait 1peal\nslide 1peal\nout "x"', 1.9, 2.1, nil, "4 x" },
  { "seconds and peals", 'repeat 2\n  wait 1s + 1peal\n  out "x"', 2.9, 3.1, nil, "3 x|6 x" },
  { "in a `try`", 'wait 1peal\ntry\n  wait 1peal\n  out "x"\nelse\n  out "else"', 1.9, 2.1, nil, "4 x" },
  { "a time is asked for", 'wait 1peal\ndue 1peal\nout "x"', 1.9, 2.1, nil, "2 4|2 x" },
  -- another length came while nobody waited in it, and nobody saw it. So 2 s hold until it is well again at 4 s: then half is left, and that is 2 s of 4
  { "nobody has waited in it for a while", LATE, 2.6, 4, { 2.3, function() host.rate = 60 end }, "2 x|6 x" },
  -- a peal is 1 s from 2.5 s on, and that was the last good one: 3/4 of it are left, and the next rounds take 1 s
  { "another length came before that", ROUNDS, 2.9, 5, { 2.5, function() host.rate = 240 end }, "2 x|3.25 x|4.25 x|5.25 x|6.25 x|7.25 x|8.25 x" },
  { "a new program begins such a wait", ROUNDS, 1.9, 3, { 1.95, function(run) assert(run:replace(ROUNDS_ANEW)) end }, "3.95 x|5.95 x|7.95 x", 2 },
  { "a new program isn't taken", ROUNDS, 1.9, 3, { 1.95, function(run) assert(not run:replace(ROUNDS_REFUSED)) end }, "2 x|4 x|6 x|8 x" },
}
local function begins_broken(H, is)
  for _, c in ipairs(BEGINS) do
    local bugs, what = 0, "it begins while broken: " .. c[1]
    local run, trace = begin(H, c[2], { hears = { bug = function() bugs = bugs + 1 end } })()
    for i = 1, 170 do
      local now = i / 20
      run:go_to(now * SECOND)
      if now == c[3] then host.crack = function() return 0 end elseif now == c[4] then host.crack = nil end
      if c[5] and now == c[5][1] then c[5][2](run) end
    end
    local told, rest = 0, {}
    for one in trace():gmatch("[^|]+") do if one == "line nil: " .. BROKEN:gsub("swing", "peal") then told = told + 1 else rest[#rest + 1] = one end end
    is(what, table.concat(rest, "|"), in_flicks(c[6]))
    is(what .. ", how often it is told", told .. " " .. bugs, (c[7] or 1) .. " " .. (c[7] or 1))
  end
  -- it never gave one: there is nothing to go on with, so the line that needs it goes wrong
  local bugs = 0
  local run, trace = begin(H, 'wait 1s\nwait 1peal\nout "x"\nb\n  wait 3s\n  out "b"', { hears = { bug = function() bugs = bugs + 1 end } })()
  host.crack = function() return 0 end; run:go_to(5 * SECOND)
  is("one that never gave a length", trace() .. " " .. bugs, "line 2: " .. BROKEN:gsub("swing", "peal") .. "|" .. in_flicks "3 b" .. " 1")
end
-- A unit is asked only while something that lives waits in it. { what, the program, at 2 s nothing waits in it any more }
local IDLE = { { "one that was never used", 'every 0.1s\n  x = 1' }, { "a wait that is over", 'wait 1swing\nwait 20s' }, { "a word that lasted", 'slide 2swings\nwait 20s' }, { "a thing that is gone", GONE },
  { "one that broke in a try", CRACKS }, { "a `while` that ended", 'while clock.passed < 1\n  wait 4peals\nwait 20s' }, { "a mistake ended it", 'cat\n  every 1s\n    y = 1 / 0\ntry\n  nested 2swings 1swing\n  y = 1 / 0\nelse\n  wait 20s' } }
local function asked(H, is)
  for _, c in ipairs(IDLE) do
    local n, bugs = 0, 0
    local run, trace = begin(H, c[2], { hears = { bug = function() bugs = bugs + 1 end } })()
    run:go_to(2 * SECOND)
    local before = trace()
    host.crack = function() n = n + 1; return "a" end
    for i = 21, 50 do run:go_to(i / 10 * SECOND); run:waiting() end
    is("nobody asks: " .. c[1], n .. " " .. bugs, "0 0")
    is("and nothing is told: " .. c[1], trace():find("swing", 1, true) or before:find("swing", 1, true), nil)
  end
  -- two wait in it, and one of them ends: the other still goes along
  local run, trace = begin(H, 'wait 1swing\nout "x"\nwait 20s\nb\n  wait 16swings\n  out "b"')()
  run:go_to(2 * SECOND); host.rate = 60; run:go_to(15 * SECOND)
  is("another one still waits in it", trace(), in_flicks "0.5 x|14 b")
  -- nothing waits in it for a while, and it gets another length then
  run, trace = begin(H, 'wait 1swing\nwait 2.5s\nwait 2swings\nout "x"\nb\n  wait 4s\n  pace 30')()
  run:go_to(1 * SECOND); run:send_at(2 * SECOND, "pace", 60); run:go_to(9 * SECOND)
  is("used again later", trace(), in_flicks "6 x")
end
local function said(H, is)                                           -- what who writes an app says
  local function open(kit, goes)
    return pcall(H.module("host").runtime, { apps = { "one" } }, function()
      return { name = "one", kit = kit, setup = function(a) a.unit { name = "swing", shown = "swings", goes_along = goes, seconds = function() return 1 end } end }
    end)
  end
  is("in kit 3", tostring(select(2, open(3, true))), "one, unit `swing`: `goes_along` came with kit 4, so it needs `kit = 4`.")
  is("no", tostring(select(2, open(4, false))), "one, unit `swing`: `goes_along` has to be true, and it is false.")
  local mark = H.module("ready").marks
  is("a program made ready without it doesn't fit", mark(select(2, open(4, true))).one ~= mark(select(2, open(4))).one, true)
end

local small = { FOUR, BETWEEN, ENDS, CRACKS, GLIDES, WAITS, OTHER, WRONG, WRONG_TOO, WITH_B, GONE, 'wait 4swings + 6s\nout "x"', 'wait 16swings\nout "x"' .. MORE, 'nested 16swings 20s\nout "x"', "n = 1\n" .. WAITS,
  'wait 1swing\nout "x"\nwait 20s\nb\n  wait 16swings\n  out "b"', 'wait 1swing\nwait 2.5s\nwait 2swings\nout "x"\nb\n  wait 4s\n  pace 30' }
for _, c in ipairs(IDLE) do small[#small + 1] = c[2] end
for _, c in ipairs(BEGINS) do small[#small + 1] = c[2] end
for _, source in ipairs { ROUNDS_ANEW, ROUNDS_REFUSED, 'wait 1s\nwait 1peal\nout "x"\nb\n  wait 3s\n  out "b"' } do small[#small + 1] = source end
for _, c in ipairs(CASES) do small[#small + 1] = c[2]; small[#small + 1] = old_units(c[2]) end
local function main(H)
  SECOND = H.module("moment").SECOND
  local function is(name, got, want) H.check("along: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  rows(H, is)
  for name, fn in pairs { gliding = gliding, by_the_host = by_the_host, standing = standing, at_the_end = at_the_end, anew = anew, breaks = breaks, begins_broken = begins_broken, asked = asked, said = said } do H.try("along: " .. name, function() fn(H, is) end) end
end
return { long = "long", app = app, small = { [me] = small }, main = main }
