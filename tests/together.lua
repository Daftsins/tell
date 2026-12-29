-- What stands apart in tests/along, held, later, saved and replace, all at once: waits that go along with a rate, things that are held, lines that an app does later, values that were reached before, rooms and a save, in one app
-- and each with each. Every time here was worked out by hand from the rules on KIT.md: a swing is 60 s / `rate`, so 0.5 s at 120, 1 s at 60 and 0.25 s at 240. Each row comes out the
-- same however the host cuts time, and also for one that only goes from one `run:waiting()` to the next. By chance: `trip`, with a small sum of its own for when each `every` comes.
--   TRIPS=5000 SEED=7 lua tests/host.lua main tests/together      by hand: so many of them, from another beginning of chance
local me = "tests/together"
local unpack = table.unpack or unpack
local huge = math.huge
-- One for all runs, so each begins with `begin`: run, what each room had when somebody left it, and where they are
local host = {}
local app = { name = "together", kit = 4, goes_on = true, saves = true, uses = { "library" }, setup = function(app)
  local kept, trace, state = app.memory(), {}, { program = {}, objects = {} }
  kept.thing, kept.number, kept.off, kept.parts = {}, {}, {}, {}
  local function note(at, ...)
    local r = { ... }
    for i, v in ipairs(r) do r[i] = app.text(v) end
    trace[#trace + 1] = ("%.10g %s"):format(at / host.SECOND, table.concat(r, " "))
  end
  local function say(...) note(host.run:reached(), ...) end          -- where the host is
  app.offers { name = "trace", run = function() return trace end }
  app.offers { name = "say", run = function() return say end }
  app.puts(function(name) return name ~= "cat" end)
  -- the tune
  app.setting { name = "rate", kind = "number", above = 0, start = 120, whole = true, help = "How many swings in a minute." }
  app.unit { name = "swing", shown = "swings", goes_along = true, seconds = function()
    local program = app.program()
    return kept.stopped and huge or 60 / (program and program.rate or 120)
  end }
  app.event { name = "stopped", takes = { { "still", "yes or no" } }, lasts = true, run = function(still) kept.stopped = still end }
  app.event { name = "rate", takes = { { "much", "number" } }, run = function(much) app.program().rate = much end }
  -- what the lines say. A thing that the app put has its number in front
  local function word(d) d.help = "Made up."; app.word(d) end
  word { name = "out", example = "out 1", takes = { { "first", "shown" }, { "values", "shown", many = true, maybe = true } }, run = function(who, first, ...)
    local n = kept.number[app.items(who)[1]]
    note(app.moment().at, (n and n .. ":" or "") .. app.text(first), ...)
  end }
  word { name = "part", example = 'part "a"', takes = { { "name", "text" } }, opens = "part", run = function(who, name, lines) table.insert(kept.parts, { who = who, name = name, lines = lines }) end }
  word { name = "riff", example = "riff", opens = "part", takes_time = true, run = function(who, lines) lines(app.layer(who)) end }
  local function forget(thing) for i = #kept.parts, 1, -1 do if kept.parts[i].who == thing then table.remove(kept.parts, i) end end end
  app.on("gone", forget)
  app.on("anew", function(thing)
    forget(thing)
    if kept.then_rate and thing == app.program() then assert(app.give(thing, { rate = kept.then_rate })) end
  end)
  app.event { name = "in_anew", takes = { { "rate", "number" } }, run = function(rate) kept.then_rate = rate end }
  app.event { name = "play", run = function() for _, p in ipairs(kept.parts) do say(p.name, p.lines(app.layer(p.who)) and "yes" or "nothing") end end }
  -- the things by their number, held, given and saved, as "Saving a program" does it
  local function hold(n) (kept.off[n] and app.hold or app.let_go)(n == 0 and app.program() or kept.thing[n]) end      -- 0: the left edge
  local function told(ok, why) if not ok then say(why) end end
  local function bring()
    local stays = {}
    for _, o in ipairs(state.objects) do stays[o.n] = true end
    for n, thing in pairs(kept.thing) do if not stays[n] then app.remove(thing); kept.thing[n] = nil end end
    for _, o in ipairs(state.objects) do if not kept.thing[o.n] then
      local thing = assert(app.put(o.name, nil, o.n))
      kept.thing[o.n], kept.number[thing], kept.off[o.n], kept.new = thing, o.n, o.off, true
      assert(app.give(thing, o.values or {}))
    end end
    assert(app.give(app.program(), state.program))
  end
  app.on("start", bring)
  app.on("after step", function() if kept.new then kept.new = nil; for n in pairs(kept.thing) do hold(n) end end end)
  app.event { name = "load", takes = { { "state", "any" } }, lasts = true, run = function(new) state = new; if app.program() then bring() end end }
  local function values(what)
    local r = {}
    for _, row in ipairs(app.card(what)) do
      r[row.name] = row.now
      if row.now == nil then r[row.name] = row.waits end
    end
    return r
  end
  app.offers { name = "save", run = function()
    local objects = {}
    for n = 1, 9 do local thing = kept.thing[n]; if thing then objects[#objects + 1] = { n = n, name = app.text(thing), off = kept.off[n], values = values(thing) } end end
    return { program = values(app.program()), objects = objects }
  end }
  app.event { name = "hold", takes = { { "n", "number" } }, run = function(n) kept.off[n] = true; hold(n) end }
  app.event { name = "go", takes = { { "n", "number" } }, run = function(n) kept.off[n] = nil; hold(n) end }
  app.event { name = "reached", takes = { { "n", "number" }, { "name", "text" }, { "value", "number" } }, run = function(n, name, v) told(app.give(kept.thing[n] or app.program(), { [name] = v })) end }
  app.event { name = "let", takes = { { "n", "number" }, { "word", "text" } }, run = function(n, name) told(app.let(kept.thing[n], name)) end }
end }

-- ---------------------------------------------------------------- the rows
local ZERO, STILL = "Nothing can be divided by 0.", "`lamp` is held still, so it doesn't do `%s`."
local TIME = "This takes time, and these lines are all done at one moment. Put it on a line before them, or under a `when` or an `every` of its own."
local function hold(at, n) return { at, "hold", n or 1 } end
local function go(at, n) return { at, "go", n or 1 } end
local function rate(at, much) return { at, "rate", much } end
local function stands(at, still) return { at, "stopped", still } end
local function save(at, source) return { at, replace = source } end
local function give(at, n, name, v) return { at, "reached", n, name, v } end
local WAIT = 'rate = 120\nlamp\n  wait 4swings\n  out "x"'
local EVERY = 'rate = 120\nlamp\n  every 1swing\n    out "b"'
local TURNS = 'rate = 120\nwait 2swings\nrate = 60\nwait 4swings\nout "edge"\nlamp\n  wait 4swings\n  out "lamp"\ndoor\n  wait 4swings\n  out "door"'
local BY_A_CAT = 'rate = 120\nwait 3s\nrate = 120\nlamp\n  wait 4swings\n  out "x"\ncat\n  wait 1s\n  rate = 60'
local RIFF = 'rate = 120\nlamp\n  riff\n    wait 2swings\n    out "in"\n    wait 2swings\n    out "end"\n  out "on"'
local PARTS = 'rate = 120\nlamp\n  n = 0\n  part "a"\n    n += 1\n    out "a" n rate\ndoor\n  k = 0\n  part "d"\n    out "d" 6 / k'
local WAITS_IN_IT = 'lamp\n  part "a"\n    out "a"\n    wait 2swings\n    out "never"\ndoor\n  part "d"\n    out "d"'
local WORD = 'rate = 120\nlamp\n  teach play\n    out "from"\n    wait 2swings\n    out "to"'
local LATE = 'out "edge"\nwait 1s\nrate = 120\nwait 2swings\nout "x"\nlamp\n  wait 5swings\n  out "l"'
local BOTH = 'rate = 120\nwait 4swings\nout "x"\nlamp\n  wait 4swings\n  out "l"'
local ONE = 'rate = 120\nwait 1swing\nout "x"\nlamp\n  wait 8swings\n  out "l"'
local TWO = 'rate = 100\nwait 1swing\nout "y"\nlamp\n  wait 8swings\n  out "l"'
local COUNTS = 'rate = 120\nlamp\n  n = 0\n  part "a"\n    n += 1\n    out "a" n\n  every 1swing\n    n += 1\n    out "n" n'
local EDGE, LAMP = 'rate = 120\nscore = 0\nwait 0.2s\nrepeat\n  wait 4swings\n  score += 1\n  out "peal" score\n', '\nlamp\n  k = 0\n  wait 0.1s\n  repeat\n    wait 3swings\n    k += 1\n    out "lamp" k'
local HALL = EDGE .. 'door\n  n = 1\n  every 1swing\n    n += 1\n    out "hall" n' .. LAMP
local CELLAR = EDGE .. 'door\n  n = 10\n  every 1swing\n    n += 1\n    out "cellar" n' .. LAMP
local OLD = 'rate = 120\nlamp\n  n = 1\n  every 1swing\n    n += 1\n    out "old" n'
local NEW = (OLD:gsub("old", "new"))
local FIVE = (NEW:gsub("n = 1", "n = 5"))
local L1, D2, L3 = { n = 1, name = "lamp" }, { n = 2, name = "door" }, { n = 3, name = "lamp" }
local IN_HALL, IN_CELLAR = { { n = 1, name = "door" }, { n = 9, name = "lamp" } }, { { n = 4, name = "door" } }
-- From one room to the next, as `enter` on the page does it, but each step at a time of its own: first it is empty but for lamp 9, which comes along, then the next
-- program comes, and then its things
local function enter(at, name, source)
  return { at, room = function(run)
    host.rooms[host.here], host.along = {}, {}
    for _, o in ipairs(run:look("save").objects) do table.insert(o.n == 9 and host.along or host.rooms[host.here], o) end
    run:send_at(run:reached(), "load", { program = {}, objects = host.along })
  end }, { at + 0.05, replace = source }, { at + 0.1, room = function(run)
    host.here = name
    local objects = { host.along[1] }
    for _, o in ipairs(host.rooms[name]) do objects[#objects + 1] = o end
    run:send_at(run:reached(), "load", { program = {}, objects = objects })
  end }
end
local function to_and_back(...)                                      -- to the cellar at 2.7 s and back at 4.7 s, and what happens meanwhile, in order
  local all = { ... }
  for _, e in ipairs { { enter(2.7, "cellar", CELLAR) }, { enter(4.7, "hall", HALL) } } do for _, x in ipairs(e) do all[#all + 1] = x end end
  for i, e in ipairs(all) do e.i = i end
  table.sort(all, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a.i < b.i end)
  return unpack(all)
end
-- { what, the program, up to so many seconds, what comes, then what happens: { seconds, event, its values }, { seconds, replace = a program } or { seconds, room = fn(run) } }
-- things: those that the app puts, a lamp 1 if none are said. before: the same events in a run before this one, up to `till`, which is saved then and loaded into this one
local CASES = {
  -- the left edge is held, and the lamp isn't
  { "the left edge held, and half as fast meanwhile", BOTH, 6, "2.5 1:l|4 x", hold(1, 0), rate(1.5, 60), go(2, 0) },
  { "the left edge held and the clock stopped, just where both would end", BOTH, 6, "4 x|4 1:l", hold(2, 0), stands(2, true), go(3, 0), stands(4, false) },
  { "the left edge held, and new lines with another rate", BOTH, 7, "2.5 1:l|5.5 x", hold(0.5, 0), save(1, (BOTH:gsub("120", "60"))), go(1.5, 0) },
  { "the left edge held, new lines, and a rate that was reached", BOTH, 7, "1.75 1:l|2.5 x", hold(0.5, 0), save(1, (BOTH:gsub("120", "60"))), give(1.2, 0, "rate", 240), go(1.5, 0) },
  -- held after 1 of 4 swings. 3 are left, and each takes as long as a swing does by then
  { "held, and half as fast meanwhile", WAIT, 7, "5 1:x", hold(0.5), rate(1, 60), go(2) },
  { "held, and twice as fast meanwhile", WAIT, 4, "2.75 1:x", hold(0.5), rate(1, 240), go(2) },
  { "held, and the clock of the tune stops too and goes on last", WAIT, 8, "6 1:x", hold(0.5), stands(0.7, true), rate(1, 60), go(2), stands(3, false) },
  { "held, and the clock of the tune goes on first", WAIT, 8, "5 1:x", hold(0.5), stands(0.7, true), rate(1, 60), stands(1.5, false), go(2) },
  { "held while the clock of the tune stands still already", WAIT, 8, "5.5 1:x", stands(0.5, true), hold(1), rate(1.2, 60), go(2), stands(2.5, false) },
  { "held twice, and another rate each time", WAIT, 8, "4.75 1:x", hold(0.5), rate(1, 60), go(2), hold(3), rate(3.2, 240), go(4.25) },
  -- half a swing is left of the second one
  { "in an every", EVERY, 5, "0.5 1:b|2.5 1:b|3.5 1:b|4.5 1:b", hold(0.75), rate(1, 60), go(2) },
  -- a line makes it 60 after 1 s. The door has done 2 of its 4 swings then, and the lamp 1. The door is held with 1.5 left
  { "one after the other, and a line changes the rate", TURNS, 7, "4 2:door|5 edge|5.25 1:lamp", hold(0.5), hold(1.5, 2), go(2.25), go(2.5, 2), things = { L1, D2 } },
  -- 3 swings from 2 s on: one at 60, and two at 120
  { "the rate from a thing, and from the left edge", BY_A_CAT, 6, "4 1:x", hold(0.5), go(2) },

  -- lines under a word, right then: 1 of 2 swings is over at 0.5 s. Then half of the next two at 3 s
  { "in lines under a word, in each of two waits", RIFF, 7, "2.5 1:in|5.5 1:end|5.5 1:on", hold(0.5), rate(0.7, 60), go(1.5), hold(3), { 3.3, "play" }, { 3.6, "play" }, go(4) },
  -- and lines done later. The slip in the door is told once, and the lamp plays on. Held it is silent
  { "lines done later, a slip in one, and the other held", PARTS, 3, "0.5 1:a 1 120|0.5 a yes|0.5 !10 " .. ZERO .. "|0.5 d nothing|1 a nothing|1 d nothing|1.5 a nothing|1.5 d nothing|2 1:a 2 60|2 a yes|2 d nothing",
    { 0.5, "play" }, hold(0.7), { 1, "play" }, rate(1.2, 60), { 1.5, "play" }, go(1.7), { 2, "play" }, things = { L1, D2 } },
  { "lines done later, and the one with a slip is held", PARTS, 2, "0.5 1:a 1 120|0.5 a yes|0.5 d nothing|1 1:a 2 120|1 a yes|1 !10 " .. ZERO .. "|1 d nothing|1.5 1:a 3 120|1.5 a yes|1.5 2:d 2|1.5 d yes",
    hold(0.2, 2), { 0.5, "play" }, go(0.7, 2), { 1, "play" }, give(1.2, 2, "k", 3), { 1.5, "play" }, things = { L1, D2 } },
  -- they are all done at one moment, so a `wait` in them is told ("Lines that you do later"), once, and not while it is held
  { "a wait in lines done later", WAITS_IN_IT, 3, "0.5 a nothing|0.5 2:d|0.5 d yes|1 1:a|1 !4 " .. TIME .. "|1 a nothing|1 2:d|1 d yes|1.5 1:a|1.5 a nothing|1.5 2:d|1.5 d yes",
    hold(0.2), { 0.5, "play" }, go(0.7), { 1, "play" }, { 1.5, "play" }, things = { L1, D2 } },
  -- what an event may begin and has a wait in it is a word. 1 of 2 swings is left
  { "a word with a wait, by an event", WORD, 5, "0.5 1:from|1.2 " .. STILL:format("play") .. "|3 1:to", { 0.5, "let", 1, "play" }, hold(1), { 1.2, "let", 1, "play" }, rate(1.3, 60), go(2) },

  -- the rate is given. Its line comes after 1 s: until then a swing is 0.5 s, and 2 of 5 are over
  { "the rate is given before its line", LATE, 6, "0 edge|3 x|4 1:l", give(0.5, 0, "rate", 60) },
  { "the rate is given before its line, to one that is held then", LATE, 6, "0 edge|3 x|5.25 1:l", give(0.5, 0, "rate", 60), hold(0.75), go(1.75) },
  { "the rate is given in the middle of a wait", BOTH, 4, "1.5 x|2.75 1:l", hold(0.5), give(1, 0, "rate", 240), go(2) },
  -- the edge begins anew at 1 s, with a swing of 1 s. The lamp goes on with 6 of 8 swings
  { "the rate is given in `anew`", ONE, 8, "0.5 x|2 y|7 1:l", { 0.7, "in_anew", 60 }, save(1, TWO) },
  { "the rate is given in `anew`, and the program isn't taken", ONE, 8, "0.5 x|1 refused 8 " .. ZERO .. "|4 1:l", { 0.7, "in_anew", 60 }, save(1, TWO .. "\ncat\n  out 1 / 0") },
  { "the rate is given in `anew`, and the lamp is held", ONE, 9, "0.5 x|2 y|8.5 1:l", { 0.7, "in_anew", 60 }, hold(0.75), save(1, TWO), go(2) },
  { "loaded: the first wait has the rate that was reached", ONE, 9, "1 x|8 1:l", before = { rate(1, 60) } },
  { "loaded: the first wait has the rate that was given", ONE, 3, "0.25 x|2 1:l", before = { give(1, 0, "rate", 240) } },
  { "loaded while the clock of the tune stands still, and it goes on", ONE, 5, "2.5 x", before = { rate(1, 60) }, stands(0, true), stands(1.5, false) },

  -- saved at 1.6 s: lamp 1 counted at 0.5 and 1 s and was played at 1.3 s, lamp 3 counted twice. A swing is 1 s from the beginning then, and lamp 3 is held with the first step
  { "saved while one is held, and lines wait to be done later", COUNTS, 3, "0.5 1:a 4|0.5 a yes|0.5 a nothing|1 1:n 5|2 1:n 6|2.483333333 3:n 3|2.7 1:a 7|2.7 a yes|2.7 3:a 4|2.7 a yes",
    { 0.5, "play" }, go(1.5, 3), { 2.7, "play" }, things = { L1, L3 }, before = { hold(1.2, 3), { 1.3, "play" }, rate(1.3, 60) }, till = 1.6 },

  -- from room to room. The peals come 4 swings after each other from 0.2 s on, the lamp's 3 swings from 0.1 s on. A door begins anew when somebody comes in, 0.1 s after they left
  { "from room to room", HALL, 6.25, "0.5 1:hall 2|1 1:hall 3|1.5 1:hall 4|1.6 9:lamp 1|2 1:hall 5|2.2 peal 1|2.5 1:hall 6|3.1 9:lamp 2|3.3 4:cellar 11|3.8 4:cellar 12|4.2 peal 2|4.3 4:cellar 13|4.6 9:lamp 3|5.3 1:hall 7|5.8 1:hall 8|6.1 9:lamp 4|6.2 peal 3",
    things = IN_HALL, to_and_back() },
  -- 60 from 3.2 s on: then 2 swings of the peal are left, 2.8 of the lamp and 0.2 of the door
  { "from room to room, and half as fast in the cellar", HALL, 6.25, "0.5 1:hall 2|1 1:hall 3|1.5 1:hall 4|1.6 9:lamp 1|2 1:hall 5|2.2 peal 1|2.5 1:hall 6|3.1 9:lamp 2|3.4 4:cellar 11|4.4 4:cellar 12|5.2 peal 2|5.8 1:hall 7|6 9:lamp 3",
    things = IN_HALL, to_and_back(rate(3.2, 60)) },
  -- 2.2 swings of the lamp are left at 2 s
  { "from room to room with one that is held", HALL, 6.25, "0.5 1:hall 2|1 1:hall 3|1.5 1:hall 4|1.6 9:lamp 1|2 1:hall 5|2.2 peal 1|2.5 1:hall 6|3.3 4:cellar 11|3.8 4:cellar 12|4.2 peal 2|4.3 4:cellar 13|5.3 1:hall 7|5.8 1:hall 8|6.1 9:lamp 2|6.2 peal 3",
    things = IN_HALL, to_and_back(hold(2, 9), go(5, 9)) },
  -- back at 4.8 s it is held with that very step, so a whole swing is left
  { "from room to room, and one that is held stays behind", HALL, 6.25, "0.5 1:hall 2|1 1:hall 3|1.5 1:hall 4|1.6 9:lamp 1|2 1:hall 5|2.2 peal 1|3.1 9:lamp 2|3.3 4:cellar 11|3.8 4:cellar 12|4.2 peal 2|4.3 4:cellar 13|4.6 9:lamp 3|5.8 1:hall 6|6.1 9:lamp 4|6.2 peal 3",
    things = IN_HALL, to_and_back(hold(2.1), go(5.3)) },
}
-- Held at 0.7 s, with n = 2 and 0.3 s left. Then three things in each order, at 1, 1.4 and 1.75 s: R, its lines are others, G, it is given 20, L, it is let go.
-- same: its line `n = 1` is the same one. other: it is `n = 5` now, so what was reached before R doesn't count any more
for _, o in ipairs {
  { "RGL", same = "2.25 1:new 21|2.75 1:new 22", other = "2.25 1:new 21|2.75 1:new 22" },
  { "RLG", same = "1.9 1:new 21|2.4 1:new 22|2.9 1:new 23", other = "1.9 1:new 21|2.4 1:new 22|2.9 1:new 23" },
  { "GRL", same = "2.25 1:new 21|2.75 1:new 22", other = "2.25 1:new 6|2.75 1:new 7" },
  { "GLR", same = "1.7 1:old 21|2.25 1:new 22|2.75 1:new 23", other = "1.7 1:old 21|2.25 1:new 6|2.75 1:new 7" },
  { "LRG", same = "1.3 1:old 3|1.9 1:new 21|2.4 1:new 22|2.9 1:new 23", other = "1.3 1:old 3|1.9 1:new 21|2.4 1:new 22|2.9 1:new 23" },
  { "LGR", same = "1.3 1:old 3|2.25 1:new 21|2.75 1:new 22", other = "1.3 1:old 3|2.25 1:new 6|2.75 1:new 7" },
} do for _, line in ipairs { "same", "other" } do
  local c = { ("other lines, a value and let go: %s, its first line is %s"):format(o[1], line == "same" and "the same" or "another one"), OLD, 3, "0.5 1:old 2|" .. o[line], hold(0.7) }
  for i, at in ipairs { 1, 1.4, 1.75 } do
    local what = o[1]:sub(i, i)
    c[#c + 1] = what == "R" and save(at, line == "same" and NEW or FIVE) or what == "G" and give(at, 1, "n", 20) or go(at)
  end
  CASES[#CASES + 1] = c
end end

-- ---------------------------------------------------------------- playing them
local function opened(H, source, state, hears_first)                 -- a run with those things and values, and a function that gives its trace
  local run, _, hears = H.fresh(7, me)
  host.run = run
  hears.problem = function(line, text) run:look("say")(("!%s %s"):format(tostring(line or "?"), text)) end
  hears.remark = function(line, text) run:look("say")(("?%s %s"):format(tostring(line or "?"), text)) end
  run:send("load", state)
  if hears_first then hears_first(run) end
  local ok, line, text = run:start(source)
  if not ok then error(("line %s: %s"):format(tostring(line), text), 0) end
  return run, function() return table.concat(run:look("trace"), "|") end
end
local function flicks(at) return math.floor(at * host.SECOND + 0.5) end
local function replaces(run, source)
  local ok, line, text = run:replace(source)
  if not ok then run:look("say")(("refused %s %s"):format(tostring(line), text)) end
end
local function events_of(list, first)                                -- as tests/time.lua takes them
  local r = {}
  for i = first, #list do
    local e = list[i]
    r[#r + 1] = e.replace and { flicks(e[1]), stop = function(run) replaces(run, e.replace) end } or e.room and { flicks(e[1]), stop = e.room }
      or { flicks(e[1]), function(send) send(unpack(e, 2)) end }
  end
  return r
end
local function happens(run, e) if e.stop then e.stop(run) else e[2](function(...) run:send_at(e[1], ...) end) end end
local function begins(H, c)
  return function()
    host.rooms, host.here = { cellar = IN_CELLAR }, "hall"
    local state = { program = {}, objects = c.things or { L1 } }
    if c.before then
      local run = opened(H, c[2], state)
      for _, e in ipairs(events_of(c.before, 1)) do run:go_to(e[1]); happens(run, e) end
      run:go_to(flicks(c.till or 1.5))
      state = run:look("save")
    end
    return opened(H, c[2], state)
  end
end
-- What is due one flick later is done in the same moment ("The clock" in NOTES.md), and what isn't there any more may be the first of the two. So something may come one flick
-- before `run:waiting()` says, and never more
local NEAR = 1
-- A host that sleeps until `run:waiting()`, and only wakes for that and for what it does itself. Gives the trace, and where something came though nothing was due
local function by_waiting(begin, events, till)
  local run, trace = begin()
  local early, k = nil, 1
  while run:reached() < till do
    local now, due, e = run:reached(), run:waiting() or huge, events[k]
    local to = math.min(e and e[1] or till, till)
    if due <= now + NEAR and to > now then run:go_to(now + 1)
    else
      local count = #run:look("trace")
      if math.min(due - NEAR, to) > now then run:go_to(math.min(due - NEAR, to)) end
      if #run:look("trace") > count then early = early or ("%.10g: %s"):format(now / host.SECOND, run:look("trace")[count + 1]) end
      if e and e[1] <= run:reached() then happens(run, e); k = k + 1 end
    end
  end
  return trace(), early
end

-- ---------------------------------------------------------------- by chance
-- A program is a left edge, lamps and doors, each with an `every` in swings that counts. Which one it is stands in a table: rate, lamp and door (how many swings), from (the first
-- value of the lamp's `n`). note: a note on top. wrong: it is refused
local function written(p)
  return (p.note and "-- a note\n" or "") .. ('rate = %d\nrung = 0\nevery 2swings\n  rung += 1\n  out rung\nlamp\n  n = %d\n  every %sswings\n    n += 1\n    out n\ndoor\n  n = 0\n  every %sswings\n    n += 1\n    out n')
    :format(p.rate, p.from, p.lamp, p.door) .. (p.wrong and "\nout 1 / 0" or "")
end
local ALL = {}                                                       -- all of them, for a Lua that can't compile
for _, t in ipairs { 120, 90 } do for _, from in ipairs { 0, 100 } do for _, lamp in ipairs { "1.25", "0.75" } do for _, door in ipairs { "1.5", "2.5" } do
  for _, more in ipairs { "plain", "note", "wrong" } do ALL[#ALL + 1] = { rate = t, from = from, lamp = lamp, door = door, [more] = true } end
end end end end
local NAMES = { "lamp", "lamp", "door", "door" }                     -- number -> what it is. The left edge is 0
-- The sum. All in seconds and swings, and it asks nothing of Tell. Of each: left, how many swings until it counts. n. held: does it stand still? fresh: its new lines haven't begun, for
-- it is held. waits: a value that was given to such a one. settles: when it is held again, after it came back. gone: it isn't there now
local function sums()
  local S = { at = 0, rate = 120, stopped = false, program = nil, all = {}, came = {} }
  function S.swings(i) return i == 0 and 2 or tonumber(S.program[NAMES[i]]) end
  function S.first(i) return NAMES[i] == "lamp" and S.program.from or 0 end
  function S.begin(i) local x = S.all[i]; x.left, x.fresh = S.swings(i), false; if x.waits then x.n, x.waits = x.waits, nil end end
  -- when does the next one come, or stand still again? Gives the time and who
  local function next_one()
    local at, who = huge, nil
    for i = 0, 4 do local x = S.all[i]
      if x and not x.gone then
        if x.settles and x.settles < at then at, who = x.settles, i end
        local due = not (x.held or S.stopped) and S.at + x.left * 60 / S.rate or huge
        if due < at then at, who = due, i end
      end
    end
    return at, who
  end
  local function on(to)
    for i = 0, 4 do local x = S.all[i]; if x and not (x.gone or x.held or S.stopped) then x.left = x.left - (to - S.at) * S.rate / 60 end end
    S.at = to
  end
  function S.go(to)
    while true do
      local at, i = next_one()
      if at >= to then break end
      on(at)
      local x = S.all[i]
      if x.settles == at then x.settles, x.held = nil, true
      else x.n, x.left = x.n + 1, S.swings(i); table.insert(S.came[i], { at, x.n }) end
    end
    on(to)
  end
  -- something at that time would be too near to it, for the sum here isn't in whole flicks
  function S.near(at) local due = next_one(); return math.abs(due - at) < 1e-5 end
  for i = 0, 4 do S.came[i] = {} end
  return S
end
-- It goes on. If the lines of the left edge are new ones, their rate counts from now on, or the one that was given for them
local function goes_on(S, i)
  local x = S.all[i]
  x.held, x.settles = false, nil
  if not x.fresh then return end
  if i == 0 then S.rate, S.waits = S.waits or S.program.rate, nil end
  S.begin(i)
end
local function step_behind(at) return (math.floor(at * 60 + 1e-7) + 1) / 60 end
-- What can happen: fn(S, random, run) does it to both. at: the time in this run
local WHAT = {
  function(S, random, run)                                           -- by the host, or given as a value that was reached. That waits for the lines, if they are to come
    local rate, event = ({ 60, 90, 120, 140, 200, 240 })[random(1, 6)], random(1, 2) == 1
    if S.all[0].fresh and not event then S.waits = rate else S.rate = rate end
    if event then return "rate", rate end
    return "reached", 0, "rate", rate
  end,
  function(S, random) local i = random(0, 4); local x = S.all[i]; if not x.gone then x.held, x.settles = true, nil; return "hold", i end end,
  function(S, random) local i = random(0, 4); if not S.all[i].gone then goes_on(S, i); return "go", i end end,
  function(S, random) S.stopped = not S.stopped; return "stopped", S.stopped end,
  function(S, random) local i, v = random(0, 4), random(200, 900); local x = S.all[i]; if not x.gone then if x.fresh then x.waits = v else x.n = v end return "reached", i, i == 0 and "rung" or "n", v end end,
  function(S, random, run)                                           -- another program. A new first line counts, also for one that is given nothing
    local p, was = ALL[random(1, #ALL)], S.program
    if p.wrong and S.all[0].held then return end                     -- its lines wouldn't begin, so nobody could know yet that it is wrong
    if p.wrong then return run:replace(written(p)) and "taken, and it is wrong" or nil end
    local ok, line, text = run:replace(written(p))
    if not ok then error(("line %s: %s"):format(tostring(line), text), 0) end
    S.program = p
    if p.rate ~= was.rate then
      local edge = S.all[0]
      if edge.held then edge.fresh, edge.left = true, 2 else S.rate = p.rate; S.begin(0) end
    end
    for i = 1, 4 do
      local x, name = S.all[i], NAMES[i]
      if not x.gone and (p[name] ~= was[name] or name == "lamp" and p.from ~= was.from) then
        if name == "lamp" and p.from ~= was.from then x.n = p.from end
        x.fresh, x.left = x.held, S.swings(i)
      end
    end
  end,
}
local function room(S, run, i)                                       -- one goes, or comes back with what it had
  local x, saved = S.all[i], run:look("save")
  if x.gone then
    saved.objects[#saved.objects + 1] = x.gone
    x.n, x.held, x.settles, x.gone = x.gone.values.n, false, x.gone.off and step_behind(S.at) or nil, nil
    S.begin(i)
  else
    for k, o in ipairs(saved.objects) do if o.n == i then x.gone = table.remove(saved.objects, k) break end end
    x.fresh, x.waits = false, nil
  end
  run:send_at(run:reached(), "load", { program = {}, objects = saved.objects })
end
-- One of them, from the beginning of chance `seed`. waiting: the host sleeps up to `run:waiting()`. Gives what is wrong, or nothing
local function trip(H, seed, waiting)
  local random, S = H.seeded(seed * 7919 + 1), sums()
  local shift, runs, run = 0, {}, nil
  S.program = ALL[1]
  while S.program.wrong or S.program == ALL[1] do S.program = ALL[random(2, #ALL)] end
  S.rate = S.program.rate
  for i = 0, 4 do S.all[i] = { n = 0, left = 0, held = false } end
  for i = 0, 4 do S.all[i].n = S.first(i); S.begin(i) end
  local function open(state) run = opened(H, written(S.program), state, function(r) r:send("stopped", S.stopped) end); runs[#runs + 1] = { run = run, shift = shift } end
  local first = {}
  for i, name in ipairs(NAMES) do first[i] = { n = i, name = name } end
  open { program = {}, objects = first }
  local wrong
  local function go(to)
    to = flicks(to)
    while waiting and not wrong and run:reached() < to do
      local now, due, count = run:reached(), run:waiting() or huge, #run:look("trace")
      if due <= now + NEAR then run:go_to(now + 1)
      else
        run:go_to(math.min(due - NEAR, to))
        if #run:look("trace") > count then wrong = ("came before it was due: %s"):format(run:look("trace")[count + 1]) end
      end
    end
    if run:reached() < to then run:go_to(to) end
  end
  for _ = 1, random(6, 14) do
    local at = S.at + random(1, 1500) / 1000 + 0.000377
    S.go(at)
    while S.near(at) do at = at + 0.0007; S.go(at) end
    go(at)
    local which = random(1, 10)
    if which <= 6 then
      local event = { WHAT[which](S, random, run) }
      if event[1] then run:send_at(run:reached(), unpack(event)) end
    elseif which <= 8 then room(S, run, random(1, 4))
    else                                                             -- saved, and loaded into a new run, whose time begins at 0
      local state = run:look("save")
      shift = shift + at
      for i = 0, 4 do for _, c in ipairs(S.came[i]) do if not c.shifted then c[1], c.shifted = c[1] + shift - at, true end end end
      S.at = 0
      for i = 0, 4 do local x = S.all[i]; if not x.gone then
        x.settles = i > 0 and (x.held or x.settles) and 1 / 60 or nil; if i == 0 then goes_on(S, 0) end x.held = false; S.begin(i) end end
      open(state)
    end
  end
  local last = S.at + 2.000777
  S.go(last); go(last)
  for i = 0, 4 do for _, c in ipairs(S.came[i]) do if not c.shifted then c[1] = c[1] + shift end end end
  local got = {}
  for i = 0, 4 do got[i] = {} end
  for _, r in ipairs(runs) do for _, l in ipairs(r.run:look("trace")) do
    local t, i, n = l:match("^(%S+) (%d*):?(%d+)$")
    if not t then return "it told: " .. l end
    if not l:find(":", 1, true) then i, n = "0", l:match("(%d+)$") end
    table.insert(got[tonumber(i)], { tonumber(t) + r.shift, tonumber(n) })
  end end
  for i = 0, 4 do for k = 1, math.max(#got[i], #S.came[i]) do
    local a, b = got[i][k], S.came[i][k]
    if not (a and b) or math.abs(a[1] - b[1]) > 1e-6 or a[2] ~= b[2] then
      return wrong or ("number %d, swing %d: it came at %s and should at %s"):format(i, k, a and ("%.7f with %d"):format(a[1], a[2]) or "no time", b and ("%.7f with %d"):format(b[1], b[2]) or "no time")
    end
  end end
  return wrong, #S.came[0] + #S.came[1] + #S.came[2] + #S.came[3] + #S.came[4]
end

local function main(H)
  host.SECOND = H.module("moment").SECOND
  local every_way = H.module("tests/time").every_way
  local function is(name, got, want) H.check("together: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for _, c in ipairs(CASES) do H.try("together: " .. c[1], function()
    local begin, events, till = begins(H, c), events_of(c, 5), flicks(c[3])
    is(c[1], every_way(H, "together, " .. c[1], begin, events, till), c[4])
    local got, early = by_waiting(begin, events, till)
    is(c[1] .. ", from one thing that is due to the next", got, c[4]); is(c[1] .. ", and nothing comes before it is due", early, nil)
  end) end
  local ask = type(os) == "table" and os.getenv or function() end
  local count, seed, swings, wrong = tonumber(ask("TRIPS") or 300), tonumber(ask("SEED") or 1), 0, nil
  for i = seed, seed + count - 1 do
    local ok, why, n = pcall(trip, H, i, i % 2 == 0)
    if not ok then why = type(why) == "table" and why.text or tostring(why) end
    if why then wrong = ("trip %d (TRIPS=1 SEED=%d): %s"):format(i, i, why) break end
    swings = swings + n
  end
  is("by chance, each swing of each thing", wrong, nil)
  H.check("together: by chance, enough swings", swings > 20 * count, swings)
end
local small = {}
for _, c in ipairs(CASES) do small[#small + 1] = c[2]; for i = 5, #c do if c[i].replace then small[#small + 1] = c[i].replace end end end
for _, p in ipairs(ALL) do small[#small + 1] = written(p) end
return { long = "chance", app = app, small = { [me] = small }, main = main }
