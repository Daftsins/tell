-- the same program with the same events does the same things at the same times, however its host cuts time. What a program did is a
-- trace: each thing with its moment in flicks.
local me = "tests/time"
local app = { name = "time", kit = 1, uses = { "library", "keys" }, setup = function(app)
  local trace = {}
  app.offers { name = "trace", run = function() return trace end }
  app.event { name = "nudge", run = function() end }                 -- nothing happens
  local function word(d) d.help = "Made up."; app.word(d) end
  app.unit { name = "swing", shown = "swings", seconds = function() return 60 / 137 end }      -- no whole number of flicks
  app.unit { name = "hair", shown = "hairs", seconds = function() return 300000.5 / 705600000 end }      -- on the edge: its thirds round to both sides
  app.setting { name = "far", kind = "number", start = 0, help = "Where it is." }
  word { name = "out", example = "out 1", takes = { { "values", "shown", many = true } },
    run = function(_, ...) trace[#trace + 1] = ("%.0f %s"):format(app.moment().at, table.concat({ ... }, " ")) end }
  word { name = "bring", example = "bring cat", takes = { { "what", "new thing" } }, run = function(who, kind) return app.new(kind, who) end }
  word { name = "drop", run = function(who) app.remove(who) end }
  word { name = "slide", example = "slide 2s", takes = { { "long", "time" } }, takes_time = true, sets = { "far" },
    run = function(who, long) local from = who.far; app.during(long, function(k) who.far = from + 100 * k end) end }
end }
local P = {
  rules = 'n = 0\nwhen key a\n  n += 1\n  out "a" n\nwhile key b\n  n += 1\nwhen n is 20\n  out "20"\nevery 100ms\n  out "every" n\nevery 0.7swings\n  out "swing" n\nwhen clock.passed > 0.51\n  out "late"',
  waits = 'teach rest\n  wait 130ms\n  give random 1 1000\ncat\n  mood = 1\n  teach purr\n    mood += 1\n    wait 0.3swings\n    out "purr" mood (random 1 6)\n  while mood < 9\n    out "low" mood\n    wait 170ms\nrepeat 30\n  tell cat purr\n  out rest\n  try\n    wait 1swing\n    out "tried" (random 6)\n    x = 1 / (random 0 1)\n    out x\n  else\n    out it',
  things = 'every 0.9swings\n  bring drop_let\nwhen key a\n  bring drop_let\ndrop_let\n  size = random 5\n  out "new" size\n  while yes\n    size += deltatime\n    if size > 6\n      out "gone" drop_let.count\n      drop',
  slides = 'box\n  slide 1.1swings\n  out "there" far\n  every 50ms\n    out far\nwhen key a\n  out "at" box.far',
  together = 'every 1swing\n  out "one"\nevery 1swing / 3\n  out "third"\nevery 1swing / 7\n  out "seventh"',
  half = 'every 1hair\n  out "one"\nevery 1hair / 3\n  out "third"',
  steps = 'n = 0\nwhile yes\n  n += 1\nbox\n  slide 2s\n  out "there" far\nwait 1s\nout "rounds" n',
  days = 'wait 8640000s\nout "day"\nwait 1s / 48000\nout "sample"\nwait 1s / 48000\nout "sample"',
  tiny = 'repeat 5\n  wait 0.0000001ms\nout "on"',
}
local function forever() return math.huge end
-- Plays up to `till`, in pieces: next(from) says where the one that begins there ends. begin() gives a run that has begun, and a function that
-- gives its trace. events: { when, fn(send) }, in their order; send("down", "a") says what happens then. Or { when, stop = fn(run) }: the host does
-- something there itself, in the middle of a piece. early: all events are told ahead. looks: a clock made wrong, that looks at the tests where a
-- piece ends
local function play(begin, events, till, next, early, looks)
  local run, trace = begin()
  local reached, k, stops = 0, 1, {}
  local function tell(before)
    while events[k] and events[k][1] < before do
      local at, fn, stop = events[k][1], events[k][2], events[k].stop
      if fn then fn(function(...) run:send_at(at, ...) end) end
      if stop and early then stops[#stops + 1] = events[k] elseif stop then run:go_to(at); stop(run) end
      k = k + 1
    end
  end
  if early then tell(till) end
  while reached < till do
    local to = math.min(till, next(reached))
    tell(to)
    while stops[1] and stops[1][1] < to do local s = table.remove(stops, 1); run:go_to(s[1]); s.stop(run) end
    run:go_to(to)
    if looks and to < till then run:send_at(to, "nudge") end
    reached = to
  end
  return trace(), run
end
local function samples(n, rate, second) return function(from) return from + n * second / rate end end
local function by_step(step) return function(from) return (math.floor((from - 1) / step) + 1) * step + 1 end end      -- as `run:step` does
local function first_difference(a, b)
  local x, y = (a .. "\n"):gmatch("(.-)\n"), (b .. "\n"):gmatch("(.-)\n")
  while true do local l, m = x(), y(); if l ~= m or not l then return ("`%s` and `%s`"):format(tostring(l), tostring(m)) end end
end
-- The same however time is cut? For the suites of apps too. Gives the trace
local function every_way(H, name, begin, events, till)
  local SECOND = H.module("moment").SECOND
  local random = H.seeded(11)
  local function by_event(from) for _, e in ipairs(events) do if e[1] > from then return e[1] end end return math.huge end
  local whole, short = play(begin, events, till, forever, true), play(begin, events, SECOND / 2, forever, true)
  for _, cut in ipairs { { "1 sample", samples(1, 48000, SECOND), SECOND / 2 }, { "64 samples", samples(64, 48000, SECOND) }, { "511 samples", samples(511, 48000, SECOND) },
    { "512 samples", samples(512, 48000, SECOND) }, { "64 samples at 44.1 kHz", samples(64, 44100, SECOND) },
    { "pieces by chance", function(from) return from + random(1, 3000) * SECOND / 48000 + random(0, 5000) end }, { "from event to event", by_event }, { "steps", by_step(SECOND / 60) } } do
    local got = play(begin, events, cut[3] or till, cut[2])
    local want = cut[3] and short or whole
    H.check(("time: %s in %s"):format(name, cut[1]), got == want, first_difference(want, got))
  end
  return whole
end
local function main(H)
  local moment = H.module("moment")
  local SECOND = moment.SECOND
  local STEP, SAMPLE = SECOND / 60, SECOND / 48000
  local function key(name) return function(send) send("down", name); send("up", name) end end
  -- two at one time, on a step, at whole samples, at the first and at the last one of a piece of 512
  local EVENTS = { { 7 * SAMPLE, key "a" }, { 30 * STEP, key "b" }, { 30 * STEP, key "a" }, { 50 * 512 * SAMPLE, key "b" }, { 100 * 512 * SAMPLE - SAMPLE, key "a" },
    { 200000 * SAMPLE, key "a" }, { 300 * STEP, key "a" }, { 301 * STEP, key "b" }, { 400123 * SAMPLE, key "a" } }
  local function begin(name) return function()
    local run, _, hears = H.fresh(7, me)
    hears.problem = function(line, text) table.insert(run:look("trace"), ("line %s: %s"):format(tostring(line), text)) end
    assert(run:start(P[name]))
    return run, function() return table.concat(run:look("trace"), "\n") end
  end end
  for _, name in ipairs { "rules", "waits", "things", "slides", "together" } do
    local whole = every_way(H, name, begin(name), EVENTS, 10 * SECOND)
    local _, count = whole:gsub("\n", "")
    H.check("time: enough happens in " .. name, count > 30 and not whole:find("line %d+: [^N]"), count .. " lines, " .. whole:sub(1, 300))
  end
  local blocks = samples(512, 48000, SECOND)
  H.check("time: a clock that looks where a piece ends would be noticed",
    play(begin "rules", EVENTS, 10 * SECOND, blocks, false, true) ~= play(begin "rules", EVENTS, 10 * SECOND, blocks), "nothing differs")

  local run, T = H.fresh(7, me)                                      -- `step` itself
  assert(run:start(P.together)); for _ = 1, 600 do run:step() end
  H.check("time: 600 steps are 10 s", T.now == 10 * SECOND and table.concat(run:look("trace"), "\n") == play(begin "together", {}, 10 * SECOND + 1, forever), T.now)

  -- the same length whole and in parts, for 4 hours
  local apart = 0
  for _, speed in ipairs { 137, 91.3, 171.7 } do
    local long = moment.flicks(60 / speed)
    for _, parts in ipairs { 2, 3, 5, 7, 16 } do
      local a, ar, b, br, part = 0, 0, 0, 0, moment.flicks(60 / speed / parts)
      for _ = 1, 4 * 60 * speed do
        a, ar = moment.later(a, ar, long)
        for _ = 1, parts do b, br = moment.later(b, br, part) end
        apart = math.max(apart, math.abs(a - b))
      end
    end
  end
  H.check("time: 4 hours in one length and in parts", apart <= 1, apart .. " flicks apart")
  local function due_together(name, count)                            -- what is due with each "one" is done at the same moment
    local one, t = H.fresh(7, me)
    local clocks = {}
    assert(one:start(P[name]))
    setmetatable(one:look("trace"), { __newindex = function(r, k, v)
      rawset(r, k, v)
      local what = v:match("%a+")
      clocks[what] = clocks[what] or {}; clocks[what][t.clock] = true
    end })
    for _ = 1, count do one:step() end
    local n, apart_at = 0, nil
    for clock in pairs(clocks.one) do n = n + 1; for _, at in pairs(clocks) do if not at[clock] then apart_at = clock end end end
    H.check("time: due at one moment, " .. name, n > 30 and not apart_at, ("%d times, and at %s they come apart"):format(n, tostring(apart_at)))
  end
  due_together("together", 3600)
  due_together("half", 3)

  -- a day, by hand: 1/1000 s is 705,600 flicks, 1/10 s 70,560,000 and 1/3 s 235,200,000
  for _, c in ipairs { { 0.1, 864000, 70560000 }, { 1 / 3, 259200, 235200000 } } do
    local at, rest, right = 0, 0, true
    for n = 1, c[2] do at, rest = moment.later(at, rest, moment.flicks(c[1])); right = right and at == n * c[3] end
    H.check(("time: every %.4f s for a day"):format(c[1]), right and at == 86400 * SECOND, at)
  end
  local ms, rest = 0, 0                                              -- the first and the last hundred thousand of its 86,400,000
  for n = 1, 100000 do ms, rest = moment.later(ms, rest, moment.flicks(0.001)); if ms ~= n * 705600 then ms = -1 end end
  local late, over = 86300000 * 705600, 0
  for _ = 1, 100000 do late, over = moment.later(late, over, moment.flicks(0.001)) end
  H.check("time: every 1ms for a day", ms == 100 * SECOND and rest == 0 and late == 86400 * SECOND and over == 0, ms .. " " .. late)

  local function with_step(what, name, step, count, want)
    local one = H.fresh(7, me, { step = step })
    assert(one:start(P[name])); for _ = 1, count do one:step() end
    local got = table.concat(one:look("trace"), ", ")
    H.check("time: " .. what, got == want, ("gives `%s` and should give `%s`"):format(got, want))
  end
  local there = ("%.0f there 100"):format(2 * SECOND)
  with_step("a `while` goes round once in each step", "steps", SECOND / 1000, 2100, ("%.0f rounds 1000, "):format(SECOND) .. there)
  with_step("and what takes 2 s arrives at the same moment with 1/60 s", "steps", STEP, 130, ("%.0f rounds 60, "):format(SECOND) .. there)
  local day = 100 * 86400 * SECOND
  with_step("one sample, 100 days on", "days", 86400 * SECOND, 101, ("%.0f day, %.0f sample, %.0f sample"):format(day, day + SAMPLE, day + 2 * SAMPLE))
  with_step("the shortest wait goes on", "tiny", STEP, 1, "5 on")
  for _, name in ipairs { "send_at", "go_to" } do
    local fine, why = pcall(run[name], run, 10, "nudge")
    H.check(("time: `%s` a time that is over is the host's mistake"):format(name), not fine and why:find("This program is at 7056000001 already, so nothing can go on or happen at 10.", 1, true) ~= nil, tostring(why))
  end
end
return { every_way = every_way, app = app, small = { [me] = P }, main = main }
