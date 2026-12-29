-- An app gives the program itself and its things values that were reached before (`app.give`), if it says `saves = true` (kit 4), so that a game goes on as it was saved: what the
-- compiler says about first values then, and all that the app can do. Small programs, and what comes out worked out by hand from one rule: such a value is given once, in the place of the typed one if that line hasn't had its turn, and
-- from then on all is as though the program had never stopped. By chance: tests/saved_all.lua
local me = "tests/saved"
-- What a row wants of the app, one for all runs. start, new, anew, gone: what is done at `start` and in `on("new")`, `on("anew")`, `on("gone")`. app: the one of the run
local host = {}
-- saves, puts: does it say so? broken: more fields
local function brings(kit, saves, puts, more)
  local d = { name = "saved", kit = kit, goes_on = true, saves = saves or nil, uses = { "library" }, setup = function(app)
    local kept = app.memory()
    host.app = app
    app.value { name = "red", sort = "color" }; host.blue = app.value { name = "blue", sort = "color" }
    app.setting { name = "x", kind = "number", start = 0, from = 0, to = 100, help = "Where." }
    app.setting { name = "light", kind = "number", start = 0, from = 0, to = 10, help = "How bright." }
    app.setting { name = "sky", kind = "number", start = 1, from = 0, to = 10, whole = true, help = "One for all." }
    app.setting { name = "wind", kind = "number", start = 2, whole = true, help = "One for all, and the host has it.", get = function() return host.wind end, set = function(_, v) host.wind = v end }
    app.setting { name = "far", kind = "number", start = 0, moves_along = true, help = "How far." }
    if puts then app.puts(function(name) return name == "lamp" or name == "door" end) end
    app.on("start", function() if host.start then host.start(app, kept) end end)
    app.on("new", function(t) if host.new then host.new(app, t) end end)
    app.on("anew", function(t) if host.anew then host.anew(app, t) end end)
    app.on("gone", function(t) if host.gone then host.gone(app, t) end end)
    app.event { name = "act", takes = { { "what", "any" } }, run = function(fn) fn(app, kept) end }
    app.word { name = "slowly", help = "Gives it a while later.", example = "n = slowly 5", takes = { { "n", "number" } }, gives = "number", takes_time = true, run = function(_, n) app.wait(app.time(1, "s")) return n end }
    app.word { name = "hatch", help = "Brings one and gives it.", example = "hatch cat", takes = { { "what", "new thing" } }, gives = "thing", run = function(who, what) return app.new(what, who) end }
    app.word { name = "make", help = "Brings one.", example = "make cat", takes = { { "what", "new thing" } }, run = function(who, what) app.new(what, who) end }
  end }
  for k, v in pairs(more or {}) do d[k] = v end
  return d
end
-- The five there are. `both` is what a game has, and a quiz that saves its points has no things
local BOTH, SAVES, PUTS, OLD, NONE = me, me .. " saves", me .. " puts", me .. " old", me .. " none"
local apps = { saves = brings(4, true), puts = brings(4, false, true), old = brings(3, false, true), none = brings(4) }

-- ---------------------------------------------------------------- playing one
local function told(app, ok, why, names)
  app.tell("print", tostring(ok) .. ": " .. tostring(why) .. (names and " [" .. table.concat(names, " ") .. "]" or ""))
end
local function change(app, values) told(app, app.give(app.program(), values)) end
local function give(app, thing, values) told(app, app.give(thing, values)) end
local function gives(values) return function(app) change(app, values) end end
local function plainly(app, v) return v == nil and "-" or app.text(v) end
local function rows_of(app, what)
  local r, why = app.card(what)
  if not r then return why end
  -- in the middle what is on the card or what waits for its line, with a + if they are two
  for i, x in ipairs(r) do
    local card, waits = plainly(app, x.card), plainly(app, x.waits)
    local before = card == "-" and waits or waits == "-" and card or card == waits and card or card .. "+" .. waits
    r[i] = ("%s %s %d %s/%s/%s"):format(x.name, x.kind or "?", x.line, plainly(app, x.start), before, plainly(app, x.now))
  end
  return table.concat(r, ", ")
end
local function shows(app) app.tell("print", rows_of(app, app.program())) end
-- c: { its name, the app, the program, what `start` does, then by turns: seconds to go on, or `act`, a function of the app; a program in its place; { "reload" or "start", one }; { an answer } }
local function played(H, c)
  local out, run = {}, nil
  local function say(text) out[#out + 1] = text end
  host.start, host.new, host.wind, host.anew, host.gone = c[4], c.new, 5, c.anew, c.gone
  run = H.fresh(7, c[2], { patience = c.tick and H.ticking(c.tick), chance = function(a) say("<chance>") return a or 0.5 end })
  local hears = run.hears
  hears.print = say
  function hears.ask(text) say("ask " .. text) end
  function hears.problem(line, text) say(("! line %s: %s"):format(tostring(line), text)) end
  function hears.remark(line, text) say(("? line %s: %s"):format(tostring(line), text)) end
  local function begins(how, source)
    local at, ok, line, text = #out, run[how](run, source)
    table.insert(out, at + 1, ok and "<taken>" or ("<%s: %s>"):format(tostring(line), tostring(text)))
  end
  local ok, line, text = run:start(c[3])
  if not ok then return ("line %s: %s"):format(tostring(line), text) end
  for i = 5, #c do
    local s = c[i]
    if type(s) == "number" then run:go_to(run:reached() + s * run.SECOND)
    elseif type(s) == "function" then run:send("act", s); run:step()
    elseif type(s) == "string" then begins("replace", s)
    elseif s.answer then run:send("answer", s.answer); run:step()
    else begins(s[1], s[2]) end
  end
  host.start, host.new, host.anew, host.gone = nil, nil, nil, nil
  return table.concat(out, " | ")
end

-- ---------------------------------------------------------------- where a value stands
local EACH = 'score = 0\ntitle = "a"\nopen = no\nbag = 1, 2\nbest = 5\npaint = red\nprint score title open bag best paint\n'
local PICKS = 'picked = nothing\nall = nothing\nif picked is nothing\n  print "nobody"\nprint all.count\nlamp\n  light = 1\n  every 1s\n    print picked.light\n'
local USES = 'cat\n  n = score\n  print "cat" n\nwhen score > 5\n  print "when" score\nwait 0.2s\nscore = 0\nscore += 2\nprint score\n'
local STREET = 'picked = nothing\nwait 0.1s\ntell picked blink\nprint picked.light\nlamp\n  light = 1\n  n = 0\n  teach blink\n    n += 1\n    print "blink" n\n'
local SKY = 'sky = 3\nprint sky\ncat\n  print "cat" sky\n'
local LATE = 'score = 1\nwait 1s\nx = 5\ngold = 5\nprint score x gold\n'
local WON = 'score = 2\nwon = no\nif won\n  print "before"\nwhen score > 2 and not won\n  won = yes\n  print "You win!"\n'
local COUNT = "score = 0\nlives = 3\nevery 1s\n  score += 1\n  print score lives\n"
local function but(source, a, b) local r, n = source:gsub(a, b); assert(n > 0, a); return r end
local FIVE, REFUSED, GOLD = but(COUNT, "lives = 3", "lives = 5"), but(COUNT, "score = 0", "score = 1") .. "print 1 / 0\n", COUNT .. 'gold = 1\nprint "gold" gold\n'
local NO_LIVES = "score = 0\nevery 1s\n  score += 1\n  print score\n"
local ROOM = 'score = 0\nroom = 1\nprint "room" room score\nlamp\n  light = 1\n  print "lamp" light\n'
local OTHER_ROOM = 'score = 0\nroom = 1\nprint "room" room score\ndoor\n  n = 1\n  print "door" n score\n'
local HELD = 'score = 0\npicked = nothing\nevery 1s\n  score += 1\n  print "score" score\nlamp\n  light = 1\n  wait 0.4s\n  light = 2\n  print "lamp" light\n'
local ROWS = 'score = 0\nsecret = random 100\nsky = 3\nx = 5\npicked = nothing\nwhen score > 1\n  late = 1\n  print late secret x picked\nif sky > 5\n  deep = 1\nlamp\n  light = 1\n'
local function a_lamp(card, values)                                  -- a lamp with that card, picked by the program
  return function(app, kept)
    kept.lamp = app.put("lamp", card)
    values = values or {}; values.picked = kept.lamp
    change(app, values)
  end
end
local function hold(app, kept) app.hold(kept.lamp) end
local function let_go(app, kept) app.let_go(kept.lamp) end
local function no_line(name) return ("true: No line at the left edge gives `%s` a value. [%s]"):format(name, name) end
local function lamp(card, values)                                    -- a lamp with that card, and with these values that it had reached
  return function(app, kept)
    kept.lamp = app.put("lamp", card)
    if values then give(app, kept.lamp, values) end
  end
end
local function lights(app, kept) app.tell("print", rows_of(app, kept.lamp)) end
local function waits(app, kept)
  local r = app.card(kept.lamp)
  for i, x in ipairs(r) do r[i] = x.name .. " " .. plainly(app, x.waits) end
  app.tell("print", table.concat(r, ", "))
end
local function changes(app) told(app, app.change(app.program(), { score = 7 })) end
local LIT, DIM = "lamp\n  light = 1\n  every 1s\n    light += 1\n    print light\n", "lamp\n  wait 1s\n  light = 1\n  print light\n"
local BULB = "lamp\n  light = 1\n  bulb\n    size = 2\n    every 1s\n      size += 1\n      print size\n"
-- gives these values as soon as the app hears it of the program, or of a thing called so
local function to_program(values) return function(app, t) if t == app.program() then change(app, values) end end end
local function to_lamp(name, values)
  return function(app, t) if (t == app.program() and "Program" or app.text(t)) == name then give(app, app.thing("lamp"), values) end end
end
local function wind(app) told(app, host.wind) end
local LOOKS, LOOKS_NEW = "lamp\n  print x\n  every 1s\n    print x\n", "lamp\n  print x 1\n  every 1s\n    print x\n"
local OK = "true: nil"
local BULBS, SLIPS = "lamp\n  bulb\n    size = 1\n    print light size\n", "n = 0\nm = 0\ncat\n  z = 0\n  every 0.5s\n    print 1 / z\n"
local MATE = "mate = nothing\nbag = 3\nprint mate.count bag.first.count\nlamp\n  light = 1\n"
local function mates(count)                                          -- so many lamps, and `lamp` as a value, before the first line
  return function(app)
    for _ = 1, count do app.put("lamp") end
    told(app, app.give(app.program(), { mate = app.called("lamp"), bag = app.list { app.called("lamp"), 3 } }))
  end
end
local NEVER_RUNS = "This `if` looks only once, right at the start, when `won` is still no, so the lines under it never run. To do it the moment that changes: `when won`. To do it for as long as it's so: `while won`"
local CASES = {
  { "a value of each kind", SAVES, EACH, function(app) change(app, { score = 7, title = "b", open = true, bag = app.list { 3, "x" }, best = app.nothing, paint = host.blue }) end, want = OK .. " | 7 b yes 3, x nothing blue" },
  { "nothing on it", SAVES, EACH, false, want = "0 a no 1, 2 5 red" },
  { "a value of another kind than the typed one", SAVES, "title = 5\nif title\n  print title\n", gives { title = true }, want = OK .. " | yes" },
  { "and without `saves` nobody may give one", PUTS, "title = 5\nif title\n  print title\n", false, want = "line 2: A test is a yes or no, and `title` is a number. Compare it with something, like: is, >, <" },
  { "a thing that was put", BOTH, PICKS, function(app) local a, b = app.put("lamp", { light = 4 }), app.put("lamp"); change(app, { picked = a, all = app.list { a, b } }) end, 1.1, want = OK .. " | 2 | 4 | 4" },
  { "one that is gone by then", BOTH, PICKS, function(app) local a, b = app.put("lamp", { light = 4 }), app.put("lamp"); app.remove(a); change(app, { picked = a, all = app.list { a, b } }) end, want = OK .. " | nobody | 1" },
  { "one that is picked is told and asked", BOTH, STREET, a_lamp({ light = 6 }), 0.2, want = OK .. " | blink 1 | 6" },
  { "before anybody uses it", SAVES, USES, gives { score = 7 }, 0.3, want = OK .. " | 9 | cat 9 | when 9" },
  { "and what is typed there does the same", SAVES, but(USES, "score = 0", "score = 7"), false, 0.3, want = "9 | cat 9 | when 9" },
  { "it isn't by chance", SAVES, "secret = random 100\nprint secret\n", gives { secret = 88 }, want = OK .. " | 88" },
  { "by chance, if it isn't on it", SAVES, "secret = random 100\nprint secret\n", gives {}, want = OK .. " | <chance> | 1" },
  { "nobody is asked", SAVES, 'name = ask "Who?"\nprint name\n', gives { name = "Tom" }, want = OK .. " | Tom" },
  { "the card changes while somebody is asked", SAVES, 'name = ask "Who?"\nprint name\n', false, 0.1, gives { name = "Tom" }, { answer = "Bob" }, want = "ask Who? | " .. OK .. " | Tom" },
  { "a line that takes time", SAVES, "n = slowly 5\nprint n\n", false, 0.5, gives { n = 6 }, 1, want = OK .. " | 6" },
  { "a line that takes time, and it is on it", SAVES, "n = slowly 5\nprint n\n", gives { n = 6 }, want = OK .. " | 6" },
  { "in `new` of the program", SAVES, "score = 0\nprint score\n", false, new = function(app, t) if t == app.program() then change(app, { score = 7 }) end end, want = OK .. " | 7" },
  -- a setting
  { "a name that things have as a setting is the person's own", SAVES, "x = 5\nprint x\ncat\n  print \"cat\" x\n", gives { x = 2000 }, want = OK .. " | 2000 | cat 0" },
  { "and it may be anything", SAVES, "x = 5\nprint x\n", gives { x = "far" }, want = OK .. " | far" },
  { "a setting that is whole", SAVES, SKY, gives { sky = 7 }, want = OK .. " | 7 | cat 7" },
  { "one that is whole, and wrong", SAVES, SKY, gives { sky = 20 }, want = "nil: `sky` is always a number from 0 to 10, and this is the number 20. [sky] | 3 | cat 3" },
  { "one that is whole, without a line", SAVES, "print sky\n", gives { sky = 7 }, "print sky\nprint \"new\"\n", function(app) told(app, app.program().sky) end, want = OK .. " | 7 | <taken> | 1 | new | 7: nil" },
  { "one that is whole and in the host", SAVES, "wind = 3\nprint wind\n", gives { wind = 9 }, shows, want = OK .. " | 9 | wind number 1 3/-/9" },
  { "one that is whole and in the host, without a line", SAVES, "print wind\n", gives { wind = 9 }, want = OK .. " | 9" },
  { "one that is whole, on the card of a thing", BOTH, 'print "go"\nlamp\n  light = 1\n', function(app) told(app, app.put("lamp", { sky = 5 })) end, want = "nil: There is only one `sky`, for the whole program, so it can't be on a card. [sky] | go" },
  -- what can't be on it
  { "a name without a line", SAVES, "score = 0\nprint score\n", gives { scroe = 7 }, want = "true: No line at the left edge gives `scroe` a value. Did you mean `score`? [scroe] | 0" },
  { "names without a line", SAVES, "score = 0\nprint score\n", gives { a = 1, b = 2, ["lamp.light"] = 3, score = 4, x = 5 }, want = "true: No line at the left edge gives these a value: `a`, `b`, `lamp.light`, `x`. [a b lamp.light x] | 4" },
  { "one that begins in a `when`", SAVES, "score = 9\nwhen score > 5\n  late = 1\n  print late\n", gives { late = 7 }, want = no_line "late" .. " | 1" },
  { "a table of Lua", SAVES, "score = 0\nprint score\n", gives { score = {} }, want = "nil: `score` can't be a table of Lua. It needs one of Tell's values. [score] | 0" },
  { "a number without an end", SAVES, "score = 0\nlives = 3\nprint score lives\n", gives { score = 0 / 0, lives = 2 }, want = "nil: `score` can't be a number without an end. It needs one of Tell's values. [score] | 0 3" },
  { "the program itself", SAVES, "score = 0\nprint score\n", function(app) change(app, { score = app.program() }) end, want = "nil: `score` can't be a table of Lua. It needs one of Tell's values. [score] | 0" },
  -- the rows
  { "the rows, before and after", BOTH, ROWS, function(app, kept) shows(app); a_lamp(nil, { score = 1, secret = 88, x = 7 })(app, kept); shows(app) end, shows,
    want = "score number 1 0/-/-, secret ? 2 -/-/-, sky number 3 3/-/-, x number 4 5/-/-, picked ? 5 nothing/-/- | " .. OK .. " | score number 1 0/1/-, secret ? 2 -/88/-, sky number 3 3/-/-, x number 4 5/7/-, picked ? 5 nothing/lamp/-"
      .. " | score number 1 0/-/1, secret ? 2 -/-/88, sky number 3 3/-/3, x number 4 5/-/7, picked ? 5 nothing/-/lamp" },
  { "a value that its line hasn't given yet is none", SAVES, LATE, gives { gold = 9 }, 0.5, shows, 1, shows,
    want = OK .. " | score number 1 1/-/1, x number 3 5/-/-, gold number 4 5/9/- | 1 5 9 | score number 1 1/-/1, x number 3 5/-/5, gold number 4 5/-/9" },
  { "nor is one that the app gave a thing in `new`", BOTH, "lamp\n  n = 1\n  wait 1s\n  light = 5\n  print light\n", function(app, kept) kept.lamp = app.put("lamp") end, 0.5, function(app, kept) app.tell("print", rows_of(app, kept.lamp) .. ", " .. kept.lamp.light) end, 1,
    function(app, kept) app.tell("print", rows_of(app, kept.lamp)) end, new = function(app, t) if app.text(t) == "lamp" then t.light = 3 end end, want = "n number 2 1/-/1, light number 4 5/-/-, 3 | 5 | n number 2 1/-/1, light number 4 5/-/5" },
  -- while it runs
  { "changed while it runs", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, gives { score = 7, lives = 9 }, 1, want = OK .. " | 8 2 | " .. OK .. " | 8 9" },
  { "what isn't named stays as it is", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, gives {}, 1, gives { lives = 4 }, 1, want = OK .. " | 8 2 | " .. OK .. " | 9 2 | " .. OK .. " | 10 4" },
  { "the same save into the game that runs", SAVES, COUNT, gives { score = 7, lives = 2 }, 2.5, gives { score = 7, lives = 2 }, 1, want = OK .. " | 8 2 | 9 2 | " .. OK .. " | 8 2" },
  { "one by one, and a wrong one harms no other", SAVES, EACH, function(app) change(app, { score = 7 }); change(app, { title = {} }); change(app, { best = 1 }); change(app, { score = 8 }) end, want = OK .. " | nil: `title` can't be a table of Lua. It needs one of Tell's values. [title] | " .. OK .. " | " .. OK .. " | 8 a no 1, 2 1 red" },
  { "changed before its line had its turn", SAVES, LATE, false, 0.5, gives { x = 8, gold = 9 }, 1, want = OK .. " | 1 8 9" },
  -- another program
  { "what was reached stays", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, COUNT .. "print \"new\"\n", 1.1, want = OK .. " | 8 2 | <taken> | new | 9 2" },
  { "a line is another one: what is typed now counts", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, FIVE, 1.1, want = OK .. " | 8 2 | <taken> | 9 5" },
  { "a line is another one, and it was reached", SAVES, COUNT, gives { score = 7 }, 2.5, but(COUNT, "score = 0", "score = 100"), 1.1, want = OK .. " | 8 3 | 9 3 | <taken> | 101 3" },
  { "from room to room, and the title is another", SAVES, 'title = "hall"\nprint title\n', gives { title = "hall" }, 'title = "cellar"\nprint title\n', 'title = "hall"\nprint title "again"\n', want = OK .. " | hall | <taken> | cellar | <taken> | hall again" },
  { "what was given stays, also if its line works it out", SAVES, "secret = random 100\nprint secret\n", gives { secret = 88 }, "secret = random 100\nprint secret 1\n", shows, want = OK .. " | 88 | <taken> | <chance> | 1 1 | secret ? 1 -/-/88" },
  { "a value that waits for a line behind a `wait`, and the lines begin anew", SAVES, LATE, gives { gold = 9 }, 0.5, LATE .. "print 1\n", 0.5, shows, 0.7, shows,
    want = OK .. " | <taken> | score number 1 1/-/1, x number 3 5/-/-, gold number 4 5/9/- | 1 5 9 | 1 | score number 1 1/-/1, x number 3 5/-/5, gold number 4 5/-/9" },
  { "somebody saves in the middle of a long calculation, and the line comes behind it", SAVES, "score = 0\nprint score\n", gives { score = 7 }, "k = 0\nrepeat 3000\n  k += 1\nscore = 0\nprint score\n", shows, 1, shows, tick = 0.06,
    want = OK .. " | 7 | <taken> | k number 1 0/-/999, score number 4 0/-/7 | 0 | k number 1 0/-/3000, score number 4 0/-/7" },
  { "and a value is given in the middle of it", SAVES, "score = 0\nprint score\n", gives { score = 7 }, "k = 0\nrepeat 9000\n  k += 1\nscore = 0\nprint score\n", function(app) change(app, { score = 40 }); shows(app) end, 1, shows, tick = 0.06,
    want = OK .. " | 7 | <taken> | " .. OK .. " | k number 1 0/-/999, score number 4 0/40/- | 40 | k number 1 0/-/9000, score number 4 0/-/40" },
  { "a refused program puts back what waited", SAVES, LATE, gives { gold = 9 }, 0.5, but(LATE, "wait 1s\n", "") .. "print 1 / 0\n", shows, 0.6, want = OK .. " | <5: Nothing can be divided by 0.> | score number 1 1/-/1, x number 3 5/-/-, gold number 4 5/9/- | 1 5 9" },
  { "one that was reached, and its line behind a `wait` comes anew and gives it another", SAVES, LATE, false, 1.5, function(app) app.program().gold = 30 end, LATE .. "print 1\n", 0.2, shows, gives { gold = 40 }, shows, 1, shows,
    want = "1 5 5 | <taken> | score number 1 1/-/1, x number 3 5/-/-, gold number 4 5/-/- | " .. OK .. " | score number 1 1/-/1, x number 3 5/-/-, gold number 4 5/40/- | 1 5 40 | 1 | score number 1 1/-/1, x number 3 5/-/5, gold number 4 5/-/40" },
  { "a line is another one, and it isn't on the card", SAVES, COUNT, false, 1.5, FIVE, 1.1, want = "1 3 | <taken> | 2 5" },
  { "a line is another one, and then a value is given", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, FIVE, gives { score = 7 }, 1.1, want = OK .. " | 8 2 | <taken> | " .. OK .. " | 8 5" },
  { "refused", SAVES, COUNT, gives { score = 7, lives = 2 }, 1.5, REFUSED, 1, want = OK .. " | 8 2 | <6: Nothing can be divided by 0.> | 9 2" },
  { "a new line whose value waits on it", SAVES, COUNT, gives { gold = 50 }, 1.5, GOLD, want = no_line "gold" .. " | 1 3 | <taken> | gold 50" },
  { "its line goes and comes back", SAVES, COUNT, gives { lives = 2 }, 1.5, NO_LIVES, 1.1, COUNT, 1.1, want = OK .. " | 1 2 | <taken> | 2 | <taken> | 3 3" },
  { "from room to room", BOTH, ROOM, function(app) app.put("lamp", { light = 5 }); change(app, { score = 7 }) end, OTHER_ROOM, function(app) app.put("door", { n = 3 }) end, ROOM,
    -- nobody changed the lines of the left edge, so they aren't done again, and the lamp that was put comes back
    want = OK .. " | room 1 7 | lamp 5 | <taken> | door 3 7 | <taken> | lamp 5" },
  { "`reload` and `start` begin with what `start` gives", SAVES, COUNT, gives { score = 7 }, 2.5, { "reload", COUNT }, 1.1, { "start", FIVE }, 1.1, want = OK .. " | 8 3 | 9 3 | <taken> | " .. OK .. " | 8 3 | <taken> | " .. OK .. " | 8 5" },
  -- together with a thing that is held
  { "a held thing is on it", BOTH, HELD, a_lamp({ light = 5 }), 0.2, hold, 1, function(app, kept) change(app, { score = 20, picked = kept.lamp }); shows(app); app.tell("print", app.text(app.held(app.program().picked))) end, let_go, 0.5,
    want = OK .. " | score 1 | " .. OK .. " | score number 1 0/-/20, picked ? 2 nothing/-/lamp | yes | lamp 2" },
  { "one that is held before its first line", BOTH, HELD, a_lamp({ light = 5 }), 0.2, function(app, kept) app.tell("print", rows_of(app, kept.lamp)) end, let_go, 0.5, new = function(app, t) if app.text(t) == "lamp" then app.hold(t) end end,
    want = OK .. " | light number 7 1/5/- | lamp 2" },
  { "the program itself is held at `start`, and given a value", SAVES, "score = 0\nprint score\nscore = 1\n", function(app) told(app, app.hold(app.program())); change(app, { score = 7 }) end, 0.1, shows, function(app) app.let_go(app.program()) end, shows, want = "true: nil | " .. OK .. " | score number 1 0/7/- | 7 | score number 1 0/-/1" },
  { "the program is held, and given a value", SAVES, "score = 0\nwait 1s\nprint score\n", false, function(app) app.hold(app.program()) end, gives { score = 7 }, 2, shows, function(app) app.let_go(app.program()) end, 1, want = OK .. " | score number 1 0/-/7 | 7" },
  { "the program is held, and other lines come", SAVES, "score = 0\nwait 1s\n", false, function(app) app.hold(app.program()) end, "score = 0\nprint score\n", gives { score = 7 }, 1, function(app) app.let_go(app.program()) end, want = "<taken> | " .. OK .. " | 7" },
  -- a part hears of itself before its lines, and what is given to it then goes before its card
  { "given to a part in `new`, and it has a card", BOTH, BULBS, lamp({ ["bulb.light"] = 3, ["bulb.size"] = 3 }), new = function(app, t) if app.text(t) == "bulb" then app.give(app.outer(t), { ["bulb.light"] = 7, ["bulb.size"] = 7 }) end end, want = "7 7" },
  { "given to a thing in `new`, and it has a card", BOTH, "lamp\n  size = 1\n  print light size\n", lamp { light = 3, size = 3 }, new = function(app, t) if app.text(t) == "lamp" then app.give(t, { light = 7, size = 7 }) end end, want = "7 7" },
  -- what was told is told again if something is another value now, as with a card
  { "given what it has already, nothing is told again", SAVES, SLIPS, false, 0.6, gives { n = 5 }, 0.5, gives { n = 5 }, 0.5, gives { n = 5, m = 0 }, 0.5, gives { n = 5, m = 1 }, 0.5, gives { n = 6, m = 1 }, 0.5,
    want = "! line 6: Nothing can be divided by 0. | " .. OK .. " | ! line 6: Nothing can be divided by 0. | " .. OK .. " | " .. OK .. " | " .. OK .. " | ! line 6: Nothing can be divided by 0." .. " | " .. OK .. " | ! line 6: Nothing can be divided by 0." },
  { "given what waits for its line already", SAVES, SLIPS .. "wait 9s\nlast = 1\n", false, 0.6, gives { last = 5 }, 0.5, gives { last = 5 }, 0.5, want = "! line 6: Nothing can be divided by 0. | " .. OK .. " | ! line 6: Nothing can be divided by 0. | " .. OK },
  -- `lamp` alone is each lamp there is, whenever somebody asks. That is a value, and it is saved by how it is called
  { "a name, and there is no lamp", BOTH, MATE, mates(0), want = "true: nil | 0 0" },
  { "a name, and there is one lamp", BOTH, MATE, mates(1), want = "true: nil | 1 1" },
  { "a name, and there are two lamps", BOTH, MATE, mates(2), function(app) app.tell("print", app.name(app.program().mate) .. " " .. app.name(app.program().bag[1])) end, want = "true: nil | 2 2 | lamp lamp" },
  { "a name, and the lamps come later", BOTH, MATE, mates(0), function(app) app.put("lamp") end, function(app) app.tell("print", app.of(app.program().mate, "count")) end, want = "true: nil | 0 0 | 1" },
  { "how names are called", BOTH, BULBS, function(app)
    for _, name in ipairs { "lamp", "lamp.bulb", "everyone" } do local v = app.called(name); app.tell("print", app.kind(v) .. " " .. app.name(v) .. " " .. app.text(v) .. " " .. app.text(app.same(v, app.called(name)))) end
    told(app, app.called("lanp")); told(app, app.called("Program"))
    app.tell("print", tostring(app.name(5)) .. " " .. tostring(app.name("lamp")) .. " " .. tostring(app.name(app.put("lamp"))) .. " " .. tostring(app.name(app.program())) .. " " .. tostring(app.name(app.nothing)) .. " " .. tostring(app.name(nil))) end,
    want = "thing lamp lamp yes | thing lamp.bulb bulb yes | thing everyone everyone yes | nil: There is no thing `lanp` in this program. Did you mean `lamp`? | nil: There is no thing `Program` in this program. | nil nil nil nil nil nil | 0 1" },
  -- `mine` is each bulb of each lamp. `l.bulb` is the two of that lamp, and nobody could say of which one they are
  { "the name of a part", BOTH, "lamp\n  mine = bulb\n  bulb\n    size = 1\n", lamp(), function(app, kept) app.put("lamp"); app.tell("print", app.of(kept.lamp.mine, "count") .. " " .. app.name(kept.lamp.mine)) end, want = "2 lamp.bulb" },
  { "all bulbs of one lamp are no name", BOTH, "mine = nothing\nlamp\n  make bulb\n  make bulb\n  bulb\n    size = 1\nwait 0.1s\neach lamp l\n  mine = l.bulb\n", lamp(), 0.2, function(app) local v = app.program().mine; app.tell("print", app.of(v, "count") .. " " .. tostring(app.name(v))) end, want = "2 nil" },
  { "a name whose lines are gone", BOTH, "mate = lamp\nlamp\n  light = 1\n", false, "mate = nothing\n", function(app, kept) told(app, app.called("lamp")) end, want = "<taken> | nil: There is no thing `lamp` in this program." },
  -- what the page "Saving a program" says, sentence by sentence
  { "what begins under a line isn't in it", SAVES, "a = 1\nif a is 1\n  b = 1\nrepeat 1\n  c = 1\nwhen a is 1\n  d = 1\nprint a b c\n", false, shows, want = "1 1 1 | a number 1 1/-/1" },
  { "every line below the first `name =` is done again", SAVES, 'score = 0\nbag = "map"\nprice = nothing\nscore += 10\nbag += "key"\nprice."apple" = 5\nprint score "/" bag "/" price\n', function(app) change(app, { score = 30, bag = app.list { "map", "key" }, price = app.named({ "apple" }, { apple = 9 }) }) end,
    want = OK .. " | 40 / map, key, key / apple 5" },
  { "a thing with a name isn't made again", BOTH, "best = hatch lamp\nprint \"best\" best.light\nlamp\n  light = 1\n", function(app) local t = app.put("lamp", { light = 4 }); change(app, { best = t }) end, function(app) told(app, #app.things("lamp")) end, want = OK .. " | best 4 | 1: nil" },
  { "one without a name is", BOTH, "make lamp\nlamp\n  light = 1\n", function(app) app.put("lamp", { light = 4 }) end, function(app) told(app, #app.things("lamp")) end, want = "2: nil" },
  { "or it asks first", BOTH, "planted = no\nif not planted\n  make lamp\n  planted = yes\nlamp\n  light = 1\n", function(app) app.put("lamp", { light = 4 }); change(app, { planted = true }) end, function(app) told(app, #app.things("lamp")) end, want = OK .. " | 1: nil" },
  { "a `when` that is true does its lines again", SAVES, 'score = 0\npaid = no\nwhen score > 5\n  print "again"\nwhen score > 5 and not paid\n  paid = yes\n  print "paid"\n', gives { score = 7, paid = true }, 0.1, want = OK .. " | again" },
  { "a wait and an `every` begin anew", SAVES, 'n = 0\nevery 2s\n  n += 1\n  print n\nwait 1s\nprint "waited"\n', gives { n = 3 }, 1.9, want = OK .. " | waited" },
  { "a question that was open is asked again", SAVES, 'n = 1\nname = ask "Who?"\nprint name n\n', false, 0.5, { "start", 'n = 1\nname = ask "Who?"\nprint name n\n' }, { answer = "Tom" }, want = "ask Who? | <taken> | ask Who? | Tom 1" },
  { "a thing that comes by itself isn't there at `start`", SAVES, "picked = nothing\nprint picked\ncat\n  n = 1\n", function(app) told(app, app.thing("cat")) end, function(app, kept) change(app, { picked = app.thing("cat") }); shows(app) end, want = "nil: There is no `cat` right now. | nothing | " .. OK .. " | picked ? 1 nothing/-/cat" },
  { "a part isn't there at `start`", BOTH, "picked = nothing\nprint picked\nlamp\n  light = 1\n  door\n    n = 1\n", function(app) local t = app.put("lamp"); told(app, #app.parts(t)); told(app, app.thing("lamp.door")) end, want = "0: nil | nil: There is no `lamp.door` right now. | nothing" },
  { "the kind isn't a value that an app can make, but it can hand on the one it got", SAVES, "many = cat\nother = nothing\ncat\n  n = 1\n", false, function(app) change(app, { other = app.program().many }); shows(app) end, want = OK .. " | many thing 1 -/-/cat, other ? 2 nothing/-/cat" },
  { "a setting without a line has no row", SAVES, "print sky\n", gives { sky = 7 }, shows, want = OK .. " | 7 | " },
  { "a name whose line is gone comes back each time", SAVES, "score = 0\n", gives { gold = 5 }, shows, gives { gold = 5 }, "gold = 1\nprint gold\n", want = no_line "gold" .. " | score number 1 0/-/0 | " .. no_line "gold" .. " | <taken> | 5" },
  { "somebody changed the typed line since: `typed` says it", SAVES, "lives = 5\nprint lives\n", function(app) for _, row in ipairs(app.card(app.program())) do if row.typed == "3" then change(app, { lives = 1 }) end end end, want = "5" },
  { "held when it was saved: held again behind `change`, and who asks for its values waits", BOTH, 'picked = nothing\nprint "go"\nprint picked.n\nlamp\n  n = 1\n  print "lamp" n\n', function(app, kept) a_lamp({ n = 4 })(app, kept); app.hold(kept.lamp) end, 0.5, let_go, 0.5,
    want = OK .. " | go | ? line 3: `lamp` is held still and hasn't begun, so this line waits until it goes on. | lamp 4 | 4" },
  { "a value that a `when` gave before its line isn't in it", SAVES, "score = 9\nwhen score > 5\n  gold = 3\nwait 1s\ngold = 5\nprint gold\n", false, 0.5, shows, 1, shows, want = "score number 1 9/-/9, gold number 5 5/-/- | 5 | score number 1 9/-/9, gold number 5 5/-/5" },
  -- the same for a thing, and a card is something else: that is what somebody set in an editor
  { "a lamp goes on, and then its line is another", BOTH, LIT, lamp(nil, { light = 4 }), 1.5, but(LIT, "light = 1", "light = 7"), 1.1, want = OK .. " | 5 | <taken> | 8" },
  { "a lamp goes on, and then another line of it is", BOTH, LIT, lamp(nil, { light = 4 }), 1.5, LIT .. '  print "new"\n', 1.1, want = OK .. " | 5 | <taken> | new | 6" },
  { "a card and a given value: the given one, and the card waits below it", BOTH, LIT, lamp({ light = 3 }, { light = 4 }), 1.5, lights, but(LIT, "light = 1", "light = 7"), 1.1, lights, want = OK .. " | 5 | light number 2 1/3/5 | <taken> | 4 | light number 2 7/3/4" },
  { "while it runs, and its line had its turn", BOTH, LIT, lamp(nil), 1.5, function(app, kept) give(app, kept.lamp, { light = 6 }); lights(app, kept) end, 1, want = "2 | " .. OK .. " | light number 2 1/-/6 | 7" },
  { "and with a card, that stays what it is", BOTH, LIT, lamp { light = 3 }, 1.5, function(app, kept) give(app, kept.lamp, { light = 6 }); lights(app, kept) end, 1, function(app, kept) told(app, app.change(kept.lamp, { light = 9 })) end, 1, want = "4 | " .. OK .. " | light number 2 1/3/6 | 7 | " .. OK .. " | 10" },
  { "its line comes later, and until then it waits", BOTH, DIM, lamp({ light = 3 }, { light = 4 }), 0.5, lights, 1, lights, want = OK .. " | light number 3 1/3+4/- | 4 | light number 3 1/3/4" },
  { "a program that is refused leaves it waiting", BOTH, DIM, lamp(nil, { light = 4 }), 0.5, DIM:gsub("  wait 1s\n", "") .. "  print 1 / 0\n", lights, 0.6, want = OK .. " | <4: Nothing can be divided by 0.> | light number 3 1/4/- | 4" },
  { "its lines go and come back, and it still waits", BOTH, DIM, lamp(nil, { light = 4 }), 0.5, "print 5\n", 1, DIM, 0.5, lights, 0.6, want = OK .. " | <taken> | 5 | <taken> | light number 3 1/4/- | 4" },
  { "a line that takes time, in a lamp", BOTH, "lamp\n  n = slowly 5\n  print n\n", lamp(nil), 0.5, function(app, kept) give(app, kept.lamp, { n = 6 }) end, 1, want = OK .. " | 6" },
  { "a line that takes time, in a lamp, and it was given before", BOTH, "lamp\n  n = slowly 5\n  print n\n", lamp(nil, { n = 6 }), want = OK .. " | 6" },
  { "a setting without a line", BOTH, 'lamp\n  print x\n', lamp(nil, { x = 40 }), "lamp\n  print x 1\n  every 1s\n    print x\n", 1.1, "lamp\n  x = 5\n  print x\n",
    want = OK .. " | 40 | <taken> | 0 1 | 40 | <taken> | 5" },                              -- its first lines see what a new one has, as with `sky` at the left edge
  { "a setting that waits for its line, and then it has none", SAVES, "wait 1s\nsky = 3\nprint sky\n", gives { sky = 7 }, 0.5, "print sky\n", want = OK .. " | <taken> | 7" },
  { "and one of a thing", BOTH, "lamp\n  wait 1s\n  x = 5\n", lamp(nil, { x = 40 }), 0.5, "lamp\n  print x\n", want = OK .. " | <taken> | 40" },
  { "a thing gets a value of another kind than the typed one", SAVES, "cat\n  title = 5\n  if title\n    print title\n", false, new = function(app, t) if app.text(t) == "cat" then give(app, t, { title = true }) end end, want = OK .. " | yes" },
  { "what a save takes as long as there is no `now`", BOTH, "lamp\n  wait 1s\n  light = 1\n  n = 1\n  bulb\n    size = 2\n  if n > 5\n    make bulb\n    wait 1s\n    make wick\n  wick\n    n = 1\n", function(app, kept) lamp({ light = 3, n = 8, ["bulb.size"] = 6, ["wick.n"] = 9 }, { light = 4 })(app, kept); waits(app, kept) end, 0.5, waits, 1, waits, 1, waits,
    -- behind its wait it makes a bulb, and as its own comes only when those lines are done, that is the only one so far. Then they are two
    want = OK .. " | light 4, n 8, bulb.size 6, wick.n 9 | light 4, n 8, bulb.size 6, wick.n 9 | light -, n -, bulb.size -, wick.n 9 | light -, n -, bulb.size -, wick.n -" },
  { "held in `new`: before its first line only what has no line is there", BOTH, "lamp\n  light = 1\n  print light x\n", lamp(nil, { light = 4, x = 40 }), 0.1, function(app, kept) app.tell("print", kept.lamp.light .. " " .. kept.lamp.x); lights(app, kept); app.let_go(kept.lamp) end, new = function(app, t) if app.text(t) == "lamp" then app.hold(t) end end,
    want = OK .. " | 0 40 | light number 2 1/4/- | 4 40" },
  { "a value that is another thing", BOTH, "lamp\n  friend = nothing\n  wait 0.1s\n  print friend.light\n  light = 1\n", function(app) local a, b = app.put("lamp", { light = 8 }), app.put("lamp"); give(app, b, { friend = a }); give(app, a, { friend = b, light = 9 }) end, 0.2, want = OK .. " | " .. OK .. " | 0 | 9" },
  { "of a part, before it is there and after", BOTH, BULB, lamp(nil, { ["bulb.size"] = 5 }), 1.5, function(app, kept) lights(app, kept); give(app, kept.lamp, { ["bulb.size"] = 8 }); told(app, app.give(app.parts(kept.lamp)[1], { size = 1 })) end, 1,
    want = OK .. " | 6 | light number 2 1/-/1, bulb.size number 4 2/-/6 | " .. OK .. " | nil: This `bulb` is a part, so its values are given to the `lamp` it is in. | 9" },
  { "of a part that moves along", BOTH, "lamp\n  far = 10\n  print far\n  bulb\n    far = 3\n    print \"bulb\" far\n  wait 1s\n  far += 1\n  print bulb.far\n", lamp(nil, { far = 50, ["bulb.far"] = 43 }), 1.1, want = OK .. " | 50 | bulb 43 | 44" },
  { "of a part, and its line comes later", BOTH, "lamp\n  bulb\n    wait 1s\n    size = 2\n    print size\n", lamp(nil, { ["bulb.size"] = 5 }), 0.5, lights, 1, lights, want = OK .. " | bulb.size number 4 2/5/- | 5 | bulb.size number 4 2/-/5" },
  { "a thing of the program, by an app without `puts`", SAVES, "cat\n  n = 1\n  every 1s\n    n += 1\n    print n\n", false, 0.1, function(app) give(app, app.thing("cat"), { n = 5 }); app.tell("print", rows_of(app, app.thing("cat"))) end, 1, want = OK .. " | n number 2 1/-/5 | 6" },
  { "and in `new`, before its first line", SAVES, "cat\n  n = 1\n  print n\n", false, new = function(app, t) if app.text(t) == "cat" then give(app, t, { n = 5 }) end end, want = OK .. " | 5" },
  { "names without a line, and one that is whole", BOTH, "lamp\n  light = 1\n  print light\n", function(app, kept) lamp(nil, { lihgt = 5 })(app, kept); give(app, kept.lamp, { sky = 5 }); give(app, kept.lamp, { light = 50 }) end,
    want = "true: No line straight in `lamp` gives `lihgt` a value. Did you mean `light`? [lihgt] | nil: There is only one `sky`, for the whole program, so it can't be given to a thing. [sky] | nil: `light` is always a number from 0 to 10, and this is the number 50. [light] | 1" },
  -- given in `on("anew")`: none of the new lines has had its turn, so it waits for them, as at a start
  { "in `anew`: its line is another one", SAVES, COUNT, false, 1.5, FIVE, 1.1, anew = to_program { lives = 9 }, want = "1 3 | <taken> | " .. OK .. " | 2 9" },
  { "in `anew`: its line is the same", SAVES, COUNT, false, 1.5, COUNT .. 'print "new"\n', 1.1, anew = to_program { score = 7 }, want = "1 3 | <taken> | " .. OK .. " | new | 8 3" },
  { "in `anew`: only the new lines have that name", SAVES, COUNT, false, 1.5, GOLD, anew = to_program { gold = 5 }, want = "1 3 | <taken> | " .. OK .. " | gold 5" },
  { "in `anew`: the new lines don't have it any more, and later they do", SAVES, COUNT, false, 1.5, NO_LIVES, 1.1, COUNT, 1.1, anew = to_program { lives = 9 }, want = "1 3 | <taken> | " .. no_line "lives" .. " | 2 | <taken> | " .. OK .. " | 3 9" },
  { "in `anew`: its line comes behind a `wait`", SAVES, LATE, false, 1.5, but(LATE, "gold = 5", "gold = 6"), 0.5, shows, 0.7, anew = to_program { gold = 9 },
    want = "1 5 5 | <taken> | " .. OK .. " | score number 1 1/-/1, x number 3 5/-/-, gold number 4 6/9/- | 1 5 9" },
  { "in `anew`: the program isn't taken", SAVES, COUNT, false, 1.5, REFUSED, 1.1, anew = to_program { score = 50, lives = 9 }, want = "1 3 | <6: Nothing can be divided by 0.> | 2 3" },
  { "in `anew`: a thing, and its line is another one", BOTH, LIT, lamp(nil), 1.5, but(LIT, "light = 1", "light = 7"), 1.1, anew = to_lamp("lamp", { light = 4 }), want = "2 | <taken> | " .. OK .. " | 5" },
  { "in `anew` of the program, to a thing that begins anew too", BOTH, "score = 0\n" .. LIT, lamp(nil), 1.5, "score = 1\n" .. but(LIT, "light = 1", "light = 7"), 1.1, anew = to_lamp("Program", { light = 4 }), want = "2 | <taken> | " .. OK .. " | 5" },
  { "in `anew` of the program, to a thing that goes on", BOTH, "score = 0\n" .. LIT, lamp(nil), 1.5, "score = 1\n" .. LIT, 0.6, anew = to_lamp("Program", { light = 4 }), want = "2 | <taken> | " .. OK .. " | 5" },
  { "in `gone` of another, to a thing that begins anew", BOTH, LIT .. "cat\n  n = 1\n", lamp(nil), 1.5, but(LIT, "light = 1", "light = 7"), 1.1, gone = to_lamp("cat", { light = 4 }),
    want = "2 | <taken> | " .. OK .. " | 5" },
  { "in `anew`: a part that begins anew", BOTH, BULB, lamp(nil), 1.5, but(BULB, "size = 2", "size = 6"), 1.1, anew = to_lamp("bulb", { ["bulb.size"] = 5 }), want = "3 | <taken> | " .. OK .. " | 6" },
  { "in `anew`: a part, and both begin anew", BOTH, BULB, lamp(nil), 1.5, but(but(BULB, "size = 2", "size = 6"), "light = 1", "light = 2"), 1.1, anew = to_lamp("lamp", { ["bulb.size"] = 5 }), want = "3 | <taken> | " .. OK .. " | 6" },
  { "in `anew`: a part that goes on in the middle of its wait", BOTH, BULB, lamp(nil), 1.5, but(BULB, "light = 1", "light = 2"), 0.6, anew = to_lamp("lamp", { ["bulb.size"] = 8 }), want = "3 | <taken> | " .. OK .. " | 9" },
  { "in `anew`: a setting without a line, that was given before", BOTH, LOOKS, lamp(nil, { x = 30 }), 1.1, LOOKS_NEW, 1.1, anew = to_lamp("lamp", { x = 40 }), want = OK .. " | 30 | 30 | <taken> | " .. OK .. " | 40 1 | 40" },
  { "in `anew`: a setting whose line goes", BOTH, "lamp\n  x = 5\n  print x\n", lamp(nil), 0.1, LOOKS_NEW, 1.1, anew = to_lamp("lamp", { x = 40 }), want = "5 | <taken> | " .. OK .. " | 40 1 | 40" },
  { "in `anew`: a setting in the host", SAVES, "wind = 3\nprint wind\n", false, "wind = 4\nprint wind\n", wind, anew = to_program { wind = 9 }, want = "3 | <taken> | " .. OK .. " | 9 | 9: nil" },
  { "in `anew`: a setting in the host without a line", SAVES, "print wind\n", false, "print wind 1\n", wind, anew = to_program { wind = 9 }, want = "5 | <taken> | " .. OK .. " | 9 1 | 9: nil" },
  { "in `anew`: a setting in the host, and the program isn't taken", SAVES, "wind = 3\nprint wind\n", false, "wind = 4\nprint 1 / 0\n", wind, anew = to_program { wind = 9 }, want = "3 | <2: Nothing can be divided by 0.> | 3: nil" },
  { "held, then other lines, then given, and let go", BOTH, LOOKS, lamp(nil, { x = 30 }), hold, LOOKS_NEW, function(app, kept) give(app, kept.lamp, { x = 40 }) end, let_go, 1.1, want = OK .. " | 30 | <taken> | " .. OK .. " | 40 1 | 40" },
  { "one that is gone", BOTH, LIT, function(app, kept) lamp(nil)(app, kept); app.remove(kept.lamp); give(app, kept.lamp, { light = 5 }) end, want = "nil: This `lamp` isn't there any more." },
  { "`start` begins with the card alone", BOTH, LIT, function(app, kept) lamp({ light = 3 }, not host.again and { light = 4 } or nil)(app, kept); host.again = true end, 1.1, { "start", LIT }, 1.1, want = OK .. " | 5 | <taken> | 4" },
  -- the program itself has no card
  { "without `saves`", PUTS, "score = 0\nprint score\n", false, changes, shows, want = "0 | nil: The program itself has no card. Change its lines, or give it values with `app.give`. | score number 1 0/-/0" },
  { "with `saves`", BOTH, "score = 0\nprint score\n", changes, changes, shows, want = "nil: The program itself has no card. Change its lines, or give it values with `app.give`. | 0 | nil: The program itself has no card. Change its lines, or give it values with `app.give`. | score number 1 0/-/0" },
  { "kit 3", OLD, "score = 0\nprint score\n", false, changes, shows, want = "0 | nil: The program itself has no card. Change its lines. | score number 1 0/-/0" },
  { "neither", NONE, "score = 0\nprint score\n", false, changes, want = "0 | nil: The program itself has no card. Change its lines, or give it values with `app.give`." },
  -- what looks only once
  { "an `if` that looks only once", SAVES, WON, false, want = "" },
  { "an `if` that looks only once, and it was won before", SAVES, WON, gives { won = true, score = 3 }, want = OK .. " | before" },
  { "an `if` that looks only once, without `saves`", PUTS, WON, false, want = "? line 3: " .. NEVER_RUNS },
}

-- ---------------------------------------------------------------- what the compiler says
local THERE = 'visits = load "visits"\nvisits += 1\nprint visits\n'
local MAYBE = "There may be nothing there the first time. To count, say what it starts with: `visits = load \"visits\" 0`. For a list: `visits = load \"visits\" nothing`"
local IN_CAT = 'won = no\ncat\n  if won\n    print "never"\nwhen key_down\n  won = yes\nkey_down = no\nprint key_down\n'
local SKY_ONCE = "sky = 3\nif sky > 5\n  print \"never\"\nwhen sky > 2\n  sky += 1\n"
local SURE = {                                                       -- { a program, how many remarks with `saves` and without, a piece of the text }
  { "an `if` at the left edge", WON, 0, 1, "looks only once" }, { "an `if` in a thing", IN_CAT, 0, 1, "looks only once" }, { "a setting that is whole", SKY_ONCE, 0, 1, "looks only once" },
  { "a file that may not be there", THERE, 0, 1, MAYBE }, { "a file that may not be there, in a thing", (THERE:gsub("([^\n]+)", "  %1"):gsub("^", "cat\n")), 0, 1, MAYBE },
  { "a value of a thing", 'cat\n  won = no\n  if won\n    print "never"\n  when me.x > 5\n    won = yes\n', 0, 1, "looks only once" },
  { "a setting of a thing without a line", 'cat\n  if light > 5\n    print "never"\n  when x > 5\n    light = 9\n', 0, 1, "looks only once" },
}
local function compiled(H, is)
  local function facts(app, source) local _, f, why = H.compiler.compile(source, H.vocabulary(app)); return why and { remarks = {}, why = why } or f end
  for _, c in ipairs(SURE) do for i, app in ipairs { SAVES, NONE } do
    local f = facts(app, c[2])
    is(("%s, %s"):format(c[1], i == 1 and "with it" or "without"), f.why or #f.remarks, c[2 + i])
    if f.remarks[1] then is(c[1] .. ", the text", f.remarks[1].text:find(c[5], 1, true) ~= nil or f.remarks[1].text, true) end
  end end
  local function data(v) return type(v) == "number" and ("%g"):format(v) or tostring(v) end
  local function names(app)
    local f, r = facts(app, ROWS), {}
    for _, x in ipairs(f.cards and f.cards.Program or {}) do r[#r + 1] = ("%s %s %s"):format(x.name, tostring(x.typed), data(x.start)) end
    return f.cards and table.concat(r, ", ") .. (f.cards.lamp and " and lamp" or "") or "none"
  end
  local THEM = "score 0 0, secret nil nil, sky 3 3, x 5 5, picked nothing nil"
  is("the rows of `tell.compile`, saves and puts", names(BOTH), THEM .. " and lamp"); is("the rows of `tell.compile`, only saves", names(SAVES), THEM .. " and lamp")
  is("the rows of `tell.compile`, only puts", names(PUTS), THEM .. " and lamp"); is("the rows of `tell.compile`, neither", names(NONE), "none")
  -- the Lua is another one only for who says so, and only on such lines
  local function lua(app, source) return (H.compiler.compile(source, H.vocabulary(app))) end
  local function marks(app) return select(2, lua(app, ROWS):gsub("T%.given%(", "")) + select(2, lua(app, ROWS):gsub("T%.card%(", "")) end
  is("marks with both", marks(BOTH), 6); is("marks with saves", marks(SAVES), 6); is("marks with puts", marks(PUTS), 1); is("marks in kit 3", marks(OLD), 1); is("marks with neither", marks(NONE), 0)
end

-- ---------------------------------------------------------------- who writes the app
local function makers(H, is)
  local function opened(d)
    local ok, why = pcall(H.module("host").open, { apps = { "saved" }, hears = {} }, function(path) return path == "saved/words" and d or H.file("apps/" .. path) end, function() end)
    return ok and "fine" or tostring(why)
  end
  is("in kit 3", opened(brings(3, true)), "saved: `saves` came with kit 4, so it needs `kit = 4`."); is("in kit 4", opened(brings(4, true)), "fine")
  is("no yes", opened(brings(4, "yes")), "saved: `saves` has to be true, and it is a text.")
  is("`goes_on` as before", opened(brings(2, false, false, { goes_on = true })), "saved: `goes_on` came with kit 3, so it needs `kit = 3`.")
  -- nothing has a card then, but rows and values that were reached
  host.start, host.new = nil, nil
  local run = H.fresh(7, SAVES, { hears = { print = function() end } })
  assert(run:start("score = 0\nprint score\ncat\n  n = 1\n  print n\n")); run:step()
  local app, why = host.app, nil
  local cat, NO_CARD = app.things("cat")[1], "a card: nothing has one here, for no app says `app.puts` in its `setup`."
  why = select(2, pcall(app.change, cat, { n = 2 })); is("a thing has none", why, NO_CARD)
  is("a thing has rows", rows_of(app, "cat"), "n number 4 1/-/-")
  is("what is taught", #app.taught("Program"), 0)
  is("no table", select(2, pcall(app.give, app.program(), 5)), "app.give: it needs a table of values, like { score = 7 }.")
  is("a name that is no text", select(2, app.give(app.program(), { 5 })), "The names of values are texts, and this is the number 1.")
  is("no thing", select(2, pcall(app.give, 5, {})), "app.give: it needs a thing of the program.")
  run:stop(); is("after the end", select(2, app.give(app.program(), { score = 5 })), "The program has ended.")
  -- a thing, a list and a time of another run are values nobody knows here
  host.start = function(a) host.lamp = a.put("lamp") end
  run = H.fresh(7, BOTH, { hears = { print = function() end } }); assert(run:start(ROOM))
  local old, before = host.lamp, host.app
  assert(run:start(ROOM)); app = host.app
  local function no(name) return ("`%s` can't be something of another run. It needs one of Tell's values."):format(name) end
  is("the program gets a thing of another run", select(2, app.give(app.program(), { room = old })), no "room"); is("a list with one", select(2, app.give(app.program(), { room = app.list { old } })), "`room` can't be a table of Lua. It needs one of Tell's values.")
  is("a list of another run", select(2, app.give(app.program(), { room = before.list { 1 } })), no "room"); is("a time of another run", select(2, app.give(app.program(), { room = before.time(1, "s") })), no "room")
  is("`nothing` of another run", select(2, app.give(app.program(), { room = before.nothing })), no "room")
  is("a card gets one", select(2, app.change(host.lamp, { light = old })), no "light"); is("`put` gets one", select(2, app.put("lamp", { light = old })), no "light")
  is("is one of another run gone?", tostring(app.gone(old)) .. " " .. tostring(app.gone(host.lamp)), "true false")
  run = H.fresh(7, BOTH, { hears = { print = function() end } }); assert(run:start("lamp\n  teach say v\n    print v\n")); is("a word gets one", select(2, host.app.let(host.lamp, "say", old)), "Value 1 for `say` can't be something of another run. It needs one of Tell's values.")
  -- without `saves` it is told what is missing
  local said
  host.start = function(a) said = tostring(select(2, pcall(function() return a.give(a.program(), { score = 7 }) end))) end
  local SAYS = "app.give: only an app that says `saves = true` gives values that were reached before."
  for name, text in pairs { [PUTS] = SAYS, [NONE] = SAYS, [OLD] = "saved: `app.give` came with kit 4, so it needs `kit = 4`." } do
    H.fresh(7, name, { hears = { print = function() end } }):start("score = 0\nprint score\n"); is("at `start` without `saves`, " .. name, said, text) end
  -- made ready ahead: `saves` is in the mark of the app, for the lines are other ones
  local OTHER = "The words of `saved` aren't the ones this program was made ready for. It has to be made ready again from its text."
  for _, c in ipairs { { SAVES, SAVES, "true 7" }, { SAVES, NONE, "nil " .. OTHER }, { NONE, SAVES, "nil " .. OTHER }, { BOTH, PUTS, "nil " .. OTHER }, { PUTS, BOTH, "nil " .. OTHER } } do
    local said = {}
    run = H.fresh(7, c[2], { hears = { print = function(text) said[#said + 1] = text end } })
    host.start = function(a) if c[2] ~= NONE and c[2] ~= PUTS then a.give(a.program(), { score = 7 }) end end
    local ok, _, text = run:start(H.ready(c[1], "score = 0\nprint score\n"))
    is(("made ready with %s, for %s"):format(c[1], c[2]), tostring(ok) .. " " .. tostring(text or said[1]), c[3])
  end
  host.start = nil
end

-- ---------------------------------------------------------------- a value as a text, and back
-- For the page, "Saving a program": how an app reads each sort of value, in Lua that `load` takes. number(thing): which one it is in the save, or nothing. What can't be in a save is an
-- error with its name, never left out
local function pack(app, v, number)
  local kind, r = app.kind(v), {}
  if kind == "number" then return ("%.17g"):format(v) elseif kind == "text" then return ("%q"):format(v) elseif kind == "yes or no" then return tostring(v) end
  if v == app.nothing then return "{ is = 'nothing' }" end
  if kind == "time" then for unit, n in pairs(v) do r[#r + 1] = ("[%q] = %.17g"):format(unit, n) end
  elseif kind == "list" then for i, x in ipairs(v) do r[i] = pack(app, x, number) end
  -- `price."apple" = 5`: `order` has the names as they came, `by` the values
  elseif kind == "named" then for i, name in ipairs(v.order) do r[i] = ("{ %q, %s }"):format(name, pack(app, v.by[name], number)) end
  elseif app.name(v) then return ("{ is = 'name', %q }"):format(app.name(v))
  elseif kind == "thing" and number(v) then r[1] = tostring(number(v))
  elseif kind == "color" then r[1] = ("%q"):format(v.name)             -- and so for each sort that the app brings
  else error("This can't be saved: " .. app.what(v), 0) end
  return ("{ is = %q, %s }"):format(kind, table.concat(r, ", "))
end
local BACK = {}
local function unpacked(app, p, things, colors)                      -- p: what `load` made of the text
  if type(p) ~= "table" then return p end
  return BACK[p.is](app, p, things, colors)
end
function BACK.nothing(app) return app.nothing end
function BACK.time(app, p) p.is = nil; return app.time(p) end
function BACK.thing(app, p, things) return things[p[1]] or app.nothing end      -- one that was gone
function BACK.name(app, p) return app.called(p[1]) or app.nothing end
function BACK.color(_, p, _, colors) return colors[p[1]] end
function BACK.list(app, p, ...) for i, x in ipairs(p) do p[i] = unpacked(app, x, ...) end p.is = nil; return app.list(p) end
function BACK.named(app, p, ...)
  local order, by = {}, {}
  for i, x in ipairs(p) do order[i], by[x[1]] = x[1], unpacked(app, x[2], ...) end
  return app.named(order, by)
end
local MANY_CATS = "many = cat\nlamp\n  light = 1\ncat\n  n = 1\n"
local function packs(H, is)
  host.start = function(app) host.lamps = { app.put("lamp"), app.put("lamp") } end
  local run = H.fresh(7, BOTH, { hears = { print = function() end } })
  assert(run:start(MANY_CATS)); host.start = nil
  local app, lamps, random = host.app, host.lamps, H.seeded(5)
  local function number(t) return t == lamps[1] and 1 or t == lamps[2] and 2 or nil end
  local function value(deep)
    local which = random(1, deep > 3 and 7 or 9)
    if which == 1 then return random(-99, 99) elseif which == 2 then return random() / 3 elseif which == 3 then return ({ "", "a\nb", '"', "\\", "\0\r\t" })[random(1, 5)]
    elseif which == 4 then return random(1, 2) == 1 elseif which == 5 then return ({ app.nothing, host.blue, app.called("lamp"), app.called("everyone") })[random(1, 4)] elseif which == 6 then return lamps[random(1, 2)]
    elseif which == 7 then return app.time { s = random(-9, 9) / 7 } end
    local r, order = {}, {}
    for i = 1, random(0, 4) do r[i], order[i] = value(deep + 1), "k " .. i end
    if which == 8 then return app.list(r) end
    local by = {}
    for i, name in ipairs(order) do by[name] = r[i] end
    return app.named(order, by)
  end
  local wrong
  for i = 1, 500 do
    local v = value(1)
    local text = pack(app, v, number)
    local back = H.load and unpacked(app, H.load("return " .. text)(), lamps, { blue = host.blue }) or v      -- Luau can't load a text
    if not app.same(v, back) or app.kind(v) ~= app.kind(back) or pack(app, back, number) ~= text then wrong = wrong or i .. ": " .. text .. " came back as " .. pack(app, back, number) end
  end
  is("500 values by chance, as a text and back", wrong, nil)
  is("what can't be saved is told", select(2, pcall(pack, app, app.list { 1, app.things("cat")[1] }, number)), "This can't be saved: cat")
end

local function main(H)
  local function is(name, got, want) H.check("saved: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for _, c in ipairs(CASES) do H.try("saved: " .. c[1], function() is(c[1], played(H, c), c.want) end) end
  H.try("saved: the compiler", function() compiled(H, is) end)
  H.try("saved: a value as a text", function() packs(H, is) end)
  H.try("saved: who writes the app", function() makers(H, is) end)
end
local small = {}
local function add(app, source) small[app] = small[app] or {}; table.insert(small[app], source) end
for _, c in ipairs(CASES) do for i = 3, #c do
  local s = c[i]
  if type(s) == "string" then add(c[2], s) elseif type(s) == "table" and s[2] then add(c[2], s[2]) end
end end
add(SAVES, "score = 0\nprint score\ncat\n  n = 1\n  print n\n")
add(BOTH, MANY_CATS)
add(BOTH, "lamp\n  teach say v\n    print v\n")
for _, app in ipairs { BOTH, SAVES, PUTS, OLD, NONE } do add(app, "score = 0\nprint score\n") end
return { app = brings(4, true, true), apps = apps, small = small, main = main }
