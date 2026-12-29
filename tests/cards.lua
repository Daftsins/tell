-- Many of a thing, each with a card: what the compiler says about the values a thing begins with, and all that an app can do with them
-- (`app.puts`, `put`, `thing`, `things`, `card`, `change`, `let`). Small programs, and what comes out worked out by hand from the one rule: a value on
-- a card stands where the typed one would stand. By chance, against typed ones: tests/cards_all.lua
local me = "tests/cards"
local unpack = table.unpack or unpack
-- The host of the settings that are in one: of: thing -> its object, thrown away when the thing goes, so whoever asks for one that is gone breaks. named: those
-- that are there before a program is, by what `from` says. log: all that was written. says: thing or name -> what `get` gives in place of the value
local world
local function in_host(app)
  local function setting(name, kind, more)
    local function of(t) if name == "pull" then return assert(t == app.program() and world) end return world.of[t] end
    local d = { name = name, kind = kind, help = "In the host.", get = function(t)
      if world.says then return world.says(name, t) end
      return of(t)[name]
    end, set = function(t, v)
      if world.breaks then error("the host is full", 0) end
      world.log[#world.log + 1] = name .. " " .. app.text(v == nil and "none" or v)
      of(t)[name] = v
    end }
    for k, v in pairs(more or {}) do d[k] = v end
    app.setting(d)
  end
  setting("spot", "number", { start = 0, from = 0, to = 1000 })
  setting("wide", "number", { follows = { "far" }, start = function(t) return t.far * 2 end })
  setting("marks", "list", { start = app.list { "m" } })
  setting("tint", "color", { start = app.nothing })
  setting("lasting", "time", { start = app.time(1, "s") })
  setting("Body", "number", { start = 3, hidden = true })
  setting("pull", "number", { start = 1, from = 0, whole = true })
  app.setting { name = "edge", kind = "number", follows = { "spot" }, start = function(t) return t.spot + 100 end, help = "Worked out from it." }
  app.setting { name = "loose", kind = "list", start = app.list {}, help = "Tell keeps this one, and it is empty." }
  app.on("new", function(t, from) world.of[t] = type(from) == "string" and world.named[from] or {} end)
  app.on("gone", function(t) world.last[#world.last + 1] = t.spot; world.of[t] = nil end)
  app.word { name = "nudge", help = "An app's own look at it.", run = function(t) t.spot = t.spot + 1; t.Body = t.Body + 1; app.tell("print", ("nudge %d %d"):format(t.spot, t.Body)) end }
  app.word { name = "given_spot", help = "Did anybody give it?", run = function(t) app.tell("print", tostring(app.given(t, "spot"))) end }
  app.word { name = "shove", help = "Gives too much.", run = function(t) t.spot = app.fits("spot", 5000) end }
  app.word { name = "shoved", help = "The same, and doesn't look.", run = function(t) t.spot = 5000 end }
  app.word { name = "waits_in_it", help = "The host may wait.", run = function() world.says = function() app.wait(app.time(1, "s")) end end }
end
-- The app puts every thing but `cat`. What it puts comes from an event that lasts, a function, so each program gets the same scene. goes_on, kit: as it says
-- says: what it gives to `puts`, if that is another. also(app): sees `app`
local function brings(kit, goes_on, says, also)
  return { name = "cards", kit = kit, goes_on = goes_on, uses = { "library", "keys" }, setup = function(app)
    local kept, scene = goes_on and app.memory() or {}, nil
    kept.log = {}
    app.value { name = "red", sort = "color", holds = { deep = 1 } }; app.value { name = "blue", sort = "color", holds = { deep = 2 } }
    app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }
    app.setting { name = "x", kind = "number", start = 0, from = 0, to = 1000, help = "Where." }
    app.setting { name = "color", kind = "color", start = app.value { name = "white", sort = "color" }, help = "Its color." }
    app.setting { name = "tone", kind = "number text", start = 1, help = "Of two kinds." }
    app.setting { name = "label", kind = "text", start = "-", help = "What it says." }
    app.setting { name = "open", kind = "yes or no", start = false, help = "Is it?" }
    app.setting { name = "tags", kind = "list", start = app.list { "t" }, help = "Some." }
    app.setting { name = "far", kind = "number", start = 0, moves_along = true, help = "How far." }
    app.setting { name = "farther", kind = "number", follows = { "far" }, start = function(t) return t.far + 1 end, help = "One more." }
    app.setting { name = "might", kind = "number", start = 1, above = 0, to = 9, help = "More than none." }
    app.setting { name = "gravity", kind = "number", start = 1, whole = true, help = "One for all." }
    app.puts(says or function(name) return name ~= "cat" end)
    app.word { name = "given_tags", help = "Did anybody give it?", run = function(t) app.tell("print", tostring(app.given(t, "tags"))) end }
    app.word { name = "under_it", help = "Does its lines at once.", example = "under_it", opens = "under_it", run = function(t, lines) lines(app.layer(t)) end }
    if also then also(app) end
    if kit > 2 then in_host(app) end
    local function say(...) app.tell("print", table.concat({ ... }, " ")) end
    app.on("start", function() if scene then scene(app) end end)
    app.on("new", function(t, from)
      if t == app.program() then return end
      if kept.loud then say("new", app.text(t), type(from) == "string" and from or nil) end
      if from == "at 9" then t.x = 9 end
    end)
    app.on("gone", function(t) if kept.loud then say("gone", app.text(t)) end end)
    app.on("replaced", function() if kept.again then kept.again(app) end end)
    app.event { name = "scene", takes = { { "what", "any" } }, lasts = true, run = function(fn) scene = fn end }
    app.event { name = "act", takes = { { "what", "any" } }, run = function(fn) fn(app) end }
    app.event { name = "loud", lasts = true, run = function() kept.loud = true end }
    app.event { name = "again", takes = { { "what", "any" } }, run = function(fn) kept.again = fn end }
    app.word { name = "make", help = "Brings one.", example = "make lamp", takes = { { "what", "new thing" } }, run = function(thing, what) return app.new(what, thing) end }
    app.word { name = "create", help = "Brings one and gives it.", example = "create lamp", gives = "thing", takes = { { "what", "new thing" } }, run = function(thing, what) return app.new(what, thing) end }
    app.word { name = "send_for", help = "The same, a while later.", example = "send_for lamp", gives = "thing", takes_time = true, takes = { { "what", "new thing" } },
      run = function(thing, what) app.wait(app.time(0.1, "s")) return app.new(what, thing) end }
    app.word { name = "bring", help = "Puts one there.", example = "bring 3", takes = { { "n", "number" } }, run = function(_, n) assert(app.put("lamp", { n = n })) end }
    app.word { name = "remove", help = "Takes itself away.", run = function(thing) app.remove(thing) end }
    app.word { name = "says_go", help = "Lets its own thing go.", run = function(thing) app.let(thing, "go") end }
    app.word { name = "glow", help = "What the light of a thing is.", example = "glow lamp", takes = { { "who", "thing" } }, run = function(_, who) say("glow", app.text(app.of(who, "n"))) end }
    app.word { name = "bright", help = "Two kinds.", example = "bright 5", takes = { { "n", "number nothing" }, { "of", "color", maybe = true } }, run = function() end }
    app.word { name = "mixed", help = "Any order.", example = "mixed 5 red", any_order = true, takes = { { "n", "number" }, { "of", "color" } }, run = function() end }
    app.word { name = "half", help = "The half.", example = "n = half 4", gives = "number", takes = { { "n", "number" } }, run = function(_, n) return n / 2 end }
    app.word { name = "titled", help = "A text.", example = 'titled "a"', takes = { { "what", "text" } }, run = function() end }
    app.word { name = "look", help = "A text of now.", example = 'look "a"', takes = { { "what", "live" } }, run = function() end }
    app.word { name = "touches", help = "Is it there?", example = "when touches lamp", takes = { { "who", "thing" } }, finds = true, changes = "always", run = function() end }
    app.word { name = "place", help = "Has parts.", gives = "any", parts = { height = "number" }, run = function() return { height = 1 } end }
  end }
end

-- ---------------------------------------------------------------- the rows
-- { what, a program, then for each thing: its name and its rows, each `name kind line` and, if it is typed, `= what is typed` and `: what it is as data` }
local ROWS = {
  { "each kind of a typed value", [[
lamp
  n = 5
  low = -5
  half_of = 50%
  long = 2s
  swung = 2swings
  back = -2s
  name = "a b"
  on = yes
  off = no
  paint = red
  all = 1, "b", red
  one = (3)
  many = everyone
  print n low half_of long swung back name on off paint all one many]],
    "lamp", "n number 2 = 5 : 5, low number 3 = -5 : -5, half_of number 4 = 50% : 0.5, long time 5 = 2s, swung time 6 = 2swings, back time 7 = -2s, name text 8 = \"a b\" : a b, "
      .. "on yes or no 9 = yes : yes, off yes or no 10 = no : no, paint color 11 = red, all list 12 = 1, \"b\", red, one number 13 = (3) : 3, many thing 14 = everyone" },
  { "what has to be worked out", [[
lamp
  size = 4
  half_of = size / 2
  text_of = "is {size}"
  all = 1, size + 1
  door_of = door
  mine = me
  low = -size
  test = size > 3
  given = half 3
  print size half_of text_of all door_of mine low test given
door
  k = 1
  print k]],
    "lamp", "size number 2 = 4 : 4, half_of ? 3, text_of text 4, all list 5, door_of thing 6, mine thing 7, low ? 8, test yes or no 9, given ? 10", "door", "k number 13 = 1 : 1" },
  { "which line", [[
lamp
  if 1 > 2
    early = 1
  n = 1
  n += 1
  n = "two"
  - m = 1
  m = 2
  wait 1s
  late = 3
  repeat 2
    loop = 1
  when n > 5
    ruled = 1
  print n m late loop]],
    "lamp", "n number 4 = 1 : 1, m number 8 = 2 : 2, late number 10 = 3 : 3" },
  { "settings: all that it can be, and none there is only one of", "lamp\n  x = 5\n  tone = \"a\"\n  color = blue\n  gravity = 3\n  label = 5\n",
    "lamp", "x number 2 = 5 : 5, tone number text 3 = \"a\" : a, color color 4 = blue, label text 6 = 5 : 5" },
  { "parts in parts, in the order of the lines", "car\n  a = 1\n  wheel\n    b = 2\n    tire\n      c = 3\n      print c\n    print b\n  d = 4\n  print a d\n",
    "car", "a number 2 = 1 : 1, wheel.b number 4 = 2 : 2, wheel.tire.c number 6 = 3 : 3, d number 9 = 4 : 4" },
  { "the left edge, where the name of a setting is one's own", "x = \"a\"\nn = nothing\ngravity = 2\nprint x (n * 2)\n",
    "Program", "x text 1 = \"a\" : a, n ? 2 = nothing, gravity number 3 = 2 : 2" },
  { "one that is off isn't there", "-lamp\n  n = 1\n  bulb\n    k = 1\n    print k\n  print n\ndoor\n  k = 1\n  print k\n", "door", "k number 8 = 1 : 1" },
  { "a note behind it", "lamp\n  n = 5  -- how light\n  print n\n", "lamp", "n number 2 = 5 : 5" },
}
-- What is told about `v = nothing`, by each way in which it can be used. false: it can't be told
local NOTHING = {
  { "when open\n  v.n = 9", "thing" }, { "when open\n  print v.n", "thing" }, { "when open\n  tell v blink", "thing" }, { "print \"{v.n}\"", "thing" }, { "print v.x", "thing" },
  { "if v.n > 3\n  print 1", "thing" }, { "print (v).n", "thing" }, { "v.other.n = 3", "thing" }, { "print me.v.n", "thing" }, { "when open\n  v.n = 9\n  print v.count", "thing" }, { "glow v", "thing" },
  { "when touches v\n  print 1", "thing" }, { "teach go\n  print v.n\ngo", "thing" }, { "tell v bright 3", "thing" },
  { "print v.count", false }, { "print v.count\nprint v.first", false }, { "print v.words", false }, { "print v.deep", false }, { "print v.height", false },
  { "use_it v", false }, { "print v", false }, { "look \"{v}\"", false }, { "w = v\nw.n = 3", false }, { "each v l\n  print l", false }, { "each v l\n  l.n = 3", false }, { "if v is lamp\n  print 1", false },
  { "v += 5", false }, { "print v + 1", false }, { "print v.1", false }, { "v.\"a\" = 5", false }, { "print (v has 5)", false }, { "print v * 2", false }, { "print v > 3", false }, { "mixed v red", false },
  { "print v.n\nprint v > 3", false }, { "print v.n\nwait v", false }, { "- v.n = 3", false }, { "tell lamp bright v\nprint v.n", false },
  { "tell v blink\nv += me", "list" }, { "tell v blink\nprint v * 2", false }, { "print v.1\nv += 1", "list" },
  { "color = v", "color" }, { "x = v", "number" }, { "tone = v", false }, { "label = v", "text" }, { "label = v\nx = v", "number" }, { "titled v", "text" }, { "bright v", "number" }, { "bright 5 v", "color" },
  { "tell lamp bright v", "number" }, { "print (half v)", "number" }, { "print v ^ 2", "number" }, { "wait v", "time" }, { "repeat v\n  print 1", "number" }, { "print v * 2\nwait v", "time" },
  { "if v\n  print 1", "yes or no" }, { "print 1\nif 1 > 2\n  print 2\nelse if v\n  print 1", "yes or no" }, { "when not v\n  print 1", "yes or no" }, { "repeat while v\n  print 1", "yes or no" },
  -- a name of its own in those lines, and lines about somebody else
  { "teach go v\n  print v.n\ngo lamp\nprint v", false }, { "tell lamp\n  v = 5\n  print v * v\nprint v.n", "thing" },
}
local function of_nothing(lines)
  return "door\n  v = nothing\n  " .. lines:gsub("\n", "\n  ") .. "\nlamp\n  n = 5\n  other = nothing\n  v = 1\n  deep = 1\n  height = 1\n  print n other v deep height\n  teach blink\n    print 1\nteach use_it a\n  print a\n"
end
-- refused without `puts`, for no copy would ever do these lines, and right with it
local NOW_RIGHT = {
  "lamp\n  m = 1\n  if m is 2\n    print \"two\"\n  when x > 5\n    m = 2\n",
  "lamp\n  when x > 5\n    make lamp\n",
  "door\n  my_lamp = nothing\n  if my_lamp is not nothing\n    print \"one\"\n  when x > 3\n    my_lamp = lamp\nlamp\n  n = 1\n",
  "level = 1\nwhen key a\n  level = 2\nlamp\n  if level is 2\n    print \"late\"\n",
}
-- `n` and `x` at the left edge are the person's own, and `gravity` isn't. `lasting` has no limit
local FIELDS = "gravity = 2\nx = 5\nlamp\n  n = 5\n  x = 3\n  paint = red\n  held = nothing\n  color = blue\n  label = \"a\"\n  bulb\n    x = 4\n    might = 2\n  lasting = 2s\n  color = held\n  print n paint bulb.x\nprint x\n"
local FIELDS_WANT = "n, x from 0 to 1000, paint of red+blue+white, held of red+blue+white, color of red+blue+white, label, bulb.x from 0 to 1000, bulb.might above 0 to 9, lasting; gravity, x"
local STILL_WRONG = "level = 1\nif level is 2\n  print 1\nwhen key a\n  level = 2\n"
local function rows_text(list)
  local r = {}
  for i, x in ipairs(list) do
    local start = x.start
    if type(start) == "boolean" then start = start and "yes" or "no" elseif type(start) == "number" then start = ("%.14g"):format(start) end
    r[i] = ("%s %s %d%s%s"):format(x.name, x.kind or "?", x.line, x.typed and " = " .. x.typed or "", start ~= nil and " : " .. start or "")
  end
  return table.concat(r, ", ")
end
local function rows(H, is)
  local function facts(source, app)
    local lua, f, why = H.compiler.compile(source, H.vocabulary(app or me))
    if not lua then return nil, ("line %d: %s"):format(f, why) end
    return f, lua
  end
  local function verdict(source, app) return H.verdict(H.compiler.compile(source, H.vocabulary(app or me))) end
  for _, c in ipairs(ROWS) do H.try("cards: " .. c[1], function()
    local f, why = facts(c[2])
    local got, want, names = {}, {}, {}
    for name in pairs(f and f.cards or {}) do if name ~= "Program" or c[3] == "Program" then names[#names + 1] = name end end
    table.sort(names)
    for i, name in ipairs(names) do got[i] = name .. ": " .. rows_text(f.cards[name]) end
    for i = 3, #c, 2 do want[#want + 1] = c[i] .. ": " .. c[i + 1] end
    table.sort(want)
    is(c[1], f and table.concat(got, " | ") or why, table.concat(want, " | "))
  end) end
  for _, c in ipairs(NOTHING) do H.try("cards: nothing, " .. c[1], function()
    local f, why = facts(of_nothing(c[1]))
    local got = why
    if f then got = f.cards.door[1].kind or false end
    is("nothing, " .. c[1]:gsub("\n", " / "), got, c[2])
  end) end
  for i, source in ipairs(NOW_RIGHT) do
    H.check("cards: a program that is only right with cards, " .. i, verdict(source) == "no mistake" and verdict((source:gsub("x > %d", "key b")), "games") ~= "no mistake", verdict(source))
  end
  is("the left edge is still sure", verdict(STILL_WRONG), "remark line 2: This `if` looks only once, right at the start, when `level` is still 1, so the lines under it never run. "
    .. "To do it the moment that changes: `when level is 2`. To do it for as long as it's so: `while level is 2`")
  -- a card may give another sort than the lines, but not to a value of the program
  local NUMBERS = "lamp\n  n = 3\n  if n\n    print 1\n"
  is("the sort of a value isn't sure", verdict(NUMBERS), "no mistake")
  is("without `puts` it is", verdict(NUMBERS, "library"), "line 3: A test is a yes or no, and `n` is a number. Compare it with something, like: is, >, <")
  is("nor is it unsure at the left edge", verdict("n = 3\nlamp\n  if n\n    print 1\n"), "line 3: A test is a yes or no, and `n` is a number. Compare it with something, like: is, >, <")
  is("nobody knows how often its lines run", verdict("loop\n  print 1\n"), "remark line 1: `loop` is a thing here. Write `repeat`.")
  -- what a field for it needs to know
  local function more(list)
    local r = {}
    for i, x in ipairs(list) do
      r[i] = x.name
      for _, k in ipairs { "from", "above", "to" } do if x[k] ~= nil then r[i] = r[i] .. " " .. k .. " " .. ("%.14g"):format(x[k]) end end
      if x.choices then r[i] = r[i] .. " of " .. table.concat(x.choices, "+") end
    end
    return table.concat(r, ", ")
  end
  if H.load then
    local tell = H.file("inside")(function(name) return name == "apps/fields/words" and brings(3, true) or H.file(name) end)
    local cards = tell.compile({ apps = { "fields" } }, FIELDS).cards
    is("limits, and names to pick from, before it runs", more(cards.lamp) .. "; " .. more(cards.Program), FIELDS_WANT)
  else is("limits, and names to pick from, before it runs", 1, 1) end
  -- the words that were taught
  local TAUGHT = "teach all a b\n  print a b\nlamp\n  n = 1\n  teach blink Often how\n    print Often how n\n  - teach off\n    print 1\n  teach a_go\n    print 1\n  bulb\n    teach shine\n      print 2\ncat\n  k = 1\n"
  local taught = facts(TAUGHT).taught
  local function said(list) local r = {} for i, w in ipairs(list or { { name = "none", takes = {}, line = 0 } }) do r[i] = ("%s(%s) %d"):format(w.name, table.concat(w.takes, " "), w.line) end return table.concat(r, ", ") end
  is("the words a thing was taught", said(taught.lamp) .. "; " .. said(taught["lamp.bulb"]) .. "; " .. said(taught.Program) .. "; " .. said(taught.cat), "blink(often how) 5, a_go() 9; shine() 12; all(a b) 1; ")
  is("not without `puts`", select(1, facts(TAUGHT, "library")).taught, nil)
  -- without `puts` nothing of it is there, but the words are
  local _, lua = facts("lamp\n  n = 1\n  print n\n  teach go a b\n    print a b\n  - teach off\n    print 1\n", "library")
  H.check("cards: no app puts anything", not lua:find("T.card", 1, true) and not lua:find('["card"]', 1, true) and lua:find('["words"] = { ["go"] = 2 }', 1, true) ~= nil, lua)
  _, lua = facts("lamp\n  n = 1\n  n = half n\n  m = ask \"?\"\n  if n > 3\n    k = 1\n  wait 1s\n  x = 5\n  print n m k\nk2 = 1\nprint k2\n")
  local marks = {}
  for name in lua:gmatch('if not T.card%(me, "(%w+)"%)') do marks[#marks + 1] = name end
  is("the lines it can take the place of", table.concat(marks, " "), "n m x")
  is("one that takes time is asked again", select(2, lua:gsub('T.card%(me, "m"%)', "")), 2)
  -- a program made of two files: whose line is it?
  if H.load then
    local tell = H.file("inside")(function(name) return name == "apps/asks/words" and brings(3, true) or H.file(name) end)
    local FILES = { ["tools.tell"] = "\nlamp\n  n = 1\n  print n\n" }
    local program = tell.compile({ apps = { "asks" }, files = { read = function(name) return FILES[name] end } }, 'use "tools"\ndoor\n  k = 1\n  print k\n')
    local a, b = program.cards.lamp[1], program.cards.door[1]
    is("whose line it is", ("%s %d, %s %d"):format(tostring(a.file), a.line, tostring(b.file), b.line), "tools 3, nil 3")
  else is("whose line it is", 1, 1) end
end

-- ---------------------------------------------------------------- put, card, change, let
-- { what, the first program, the scene: fn(app, t) at `start`, or false; then steps: a number (seconds), a function (does it from outside), a text (replaces the
-- program by it), { "start" or "reload", a text }, { key = "a" }; want = what is told }. t.say(...) tells; t keeps what the case wants
local LIGHT = "lamp\n  n = 1\n  print \"lamp\" n\ndoor\n  my_lamp = nothing\n  when key a\n    if my_lamp is nothing\n      print \"none\"\n    else\n      print \"mine\" my_lamp.n\n"
local LATE = "door\n  my_lamp = nothing\n  print \"door\"\n  my_lamp.n += 1\n  print \"door sees\" my_lamp.n\nwait 0.5s\npower = 3\nprint \"power\"\nlamp\n  n = power\n  print \"lamp\" n\n"
local SLOW = "lamp\n  wait 0.3s\n  n = 1\n  x = 100\n  print n x\n  wait 0.3s\n  print n x\n"
local WORDS = "teach all a b\n  print \"all\" a b\nlamp\n  n = 1\n  teach blink k\n    print \"blink\" n k\n    wait 0.1s\n    print \"after\"\n  teach bad\n    print 1 / 0\n  teach swap a\n    print n a\n"
local WAITING = WORDS .. "  print \"on\" power\nwait 0.3s\npower = 2\n"
local BREAKS = "lamp\n  n = 1\n  m = 0\n  when key a\n    print 1 / n\n"
local MOVES = "lamp\n  n = 1\n  far = 10\n  bulb\n    far = 5\n    k = 1\n    print \"bulb\" far k\n  when key a\n    far += 100\n  when key b\n    print far bulb.far bulb.k n\n"
local DEEP = "lamp\n  far = 10\n  bulb\n    far = 20\n    wire\n      far = 30\n"
local TEAM = "door\n  lamps = nothing\n  when key a\n    print lamps\nlamp\n  n = 1\n  print n\n"
local HOLD = "a\n  other = nothing\n  n = 1\n  print \"a\" other.n\nb\n  other = nothing\n  n = 2\n  print \"b\" other.n\n"
local COUNT = "lamp\n  n = 1\n  print n\nprint lamp.count\nwhen key a\n  print \"now\" lamp.count\n"
local READS = "lamp\n  n = power\n  when key b\n    print n\ndoor\n  my_lamp = nothing\n  when key a\n    glow my_lamp\nwait 0.5s\npower = 3\n"
local LOOPS = "door\n  my_lamp = nothing\n  teach dim\n    while my_lamp.n > 3\n      my_lamp.n -= 1\n      wait 0.1s\n  dim\n  print \"dark\" my_lamp.n\nlamp\n  n = power\nwait 0.2s\npower = 5\n"
local ROUND = "door\n  my_lamp = nothing\n  k = my_lamp.n\n  print \"door\" k\nprint \"first\"\nprint door.k\npower = 3\nlamp\n  n = power\n"
local X = "lamp\n  print x\n  when key a\n    x += 5\n  when key b\n    print x\n"
local function but(source, from, to)
  local r, n = source:gsub(from, to)
  assert(n > 0, from)
  return r
end
local function lamps(...)                                            -- a scene of lamps with that `n`
  local all = { ... }
  return function(app, t) for i, n in ipairs(all) do t[i] = assert(app.put("lamp", { n = n })) end end
end
local function picked(app, t) t.door = assert(app.put("door")); t.a = assert(app.put("lamp")); t.b = assert(app.put("lamp", { n = 7 })); t.c = assert(app.put("lamp")); assert(app.change(t.door, { my_lamp = t.b })) end
local function show(app, t, what)                                    -- the rows of a card, as text
  local r = {}
  for i, x in ipairs(assert(app.card(what))) do
    r[i] = ("%s %s %d start %s card %s now %s"):format(x.name, x.kind or "?", x.line, app.text(x.start == nil and "?" or x.start), app.text(x.card == nil and "-" or x.card), app.text(x.now == nil and "-" or x.now))
  end
  t.say(table.concat(r, "; "))
end
local function told(t, ok, why) t.say(tostring(ok) .. (why and ": " .. why or "")) end      -- of what gives yes, or nothing and a text
local MAKES = "door\n  mine = create lamp\n    n += 2\n    print \"under\"\n  print mine.n\n  when key a\n    print mine.n lamp.count\nlamp\n  n = 1\n"
local PICK = "door\n  my_lamp = nothing\n  teach lights\n    my_lamp.n = 9\n  teach reads\n    print my_lamp.n\n  teach tells\n    tell my_lamp blink\nlamp\n  n = 1\n  teach blink\n    print \"blink\" n\n"
local function all_three(app, t) for _, word in ipairs { "lights", "reads", "tells" } do app.let(t.door, word) end end
local function on_card(app, t) t.a = app.put("lamp", { n = 7 }); t.door = app.put("door", { mine = t.a }) end
local CASES = {
  { "a line that makes one and holds it", MAKES, function(app) app.put("door") end, { key = "a" }, want = "under | 3 | 3 1" },
  { "one on the card stands there, and none is made", MAKES, on_card, { key = "a" }, want = "7 | 7 1" },
  { "two doors, and one has it on its card", MAKES, function(app, t) on_card(app, t); app.put("door") end, { key = "a" }, want = "7 | under | 3 | 7 2 | 3 2" },
  { "the card gets one while the line still waits for its own", but(MAKES, "create", "send_for"), function(app, t) t.a = app.put("lamp", { n = 7 }); t.door = app.put("door") end, 0.05, function(app, t) app.change(t.door, { mine = t.a }) end, 0.2, { key = "a" },
    function(app, t) for _, l in ipairs(app.things("lamp")) do t.say(l.n) end end, want = "under | 7 | 7 2 | 7 | 3" },
  { "and only the lines under it wait", but(MAKES, "n %+= 2", "wait 0.1s"), function(app, t) t.a = app.put("lamp", { n = 7 }); t.door = app.put("door") end, 0.05, function(app, t) app.change(t.door, { mine = t.a }); t.say(t.door.mine == t.a) end, 0.2, want = "true | under | 7" },
  { "a slider and a list of names from a row alone", (FIELDS:gsub("  held = nothing\n", ""):gsub("  color = held\n", "")), false, function(app, t)
      for _, x in ipairs(app.card("lamp")) do
        local names = {}
        for i, v in ipairs(x.choices or {}) do names[i] = app.kind(v) .. " " .. v.name end
        t.say(x.name, app.text(x.from or "-"), app.text(x.above or "-"), app.text(x.to or "-"), table.concat(names, " "))
      end
      local a = app.put("lamp")
      for _, x in ipairs(app.card("lamp")) do if x.name == "paint" then assert(app.change(a, { paint = x.choices[2] })) end end
    end, 0.1, want = "5 | n - - -  | x 0 - 1000  | paint - - - color red color blue color white | color - - - color red color blue color white | label - - -  | bulb.x 0 - 1000  | bulb.might - 0 9  | lasting - - -  | 5 blue 4" },
  { "its row", MAKES, on_card, function(app, t) show(app, t, "door"); show(app, t, t.door) end, want = "7 | mine ? 2 start ? card - now - | mine ? 2 start ? card lamp now lamp" },
  { "other lines, and it is still the one on the card", MAKES, on_card, { key = "a" }, but(MAKES, "under", "UNDER"), { key = "a" }, want = "7 | 7 1 | <taken> | 7 | 7 1" },
  { "other lines, and the new one is held", MAKES, function(app) app.put("door") end, { key = "a" }, but(MAKES, "n %+= 2", "n += 5"), { key = "a" }, want = "under | 3 | 3 1 | <taken> | under | 6 | 6 1" },
  { "nothing was picked: all three say what", PICK, function(app, t) t.door = app.put("door"); app.put("lamp") end, all_three,
    want = "! line 4: `my_lamp` is nothing, so it has no `n` to change. | ! line 6: `my_lamp` is nothing, so it has no `n`. | ! line 8: `my_lamp` is nothing, so nobody does `blink`." },
  { "one is picked, and all three work", PICK, function(app, t) t.door = app.put("door"); t.a = app.put("lamp") end, function(app, t) app.change(t.door, { my_lamp = t.a }) end, all_three, want = "9 | blink 9" },
  { "the picked one is taken away: nobody is told", PICK, function(app, t) t.a = app.put("lamp"); t.door = app.put("door", { my_lamp = t.a }) end, function(app, t) app.remove(t.a); app.let(t.door, "tells") end, 0.1, want = "" },
  { "a setting that is nothing: an app may give it", "lamp\n  tell tint blink\n  print 1\ncat\n  teach blink\n    print 2\n", function(app) app.put("lamp") end, want = "1" },
  { "three lamps and a door that holds the second, put before them", LIGHT, picked, { key = "a" }, want = "lamp 1 | lamp 7 | lamp 1 | mine 7" },
  { "two that hold each other", HOLD, function(app, t) t.a = app.put("a"); t.b = app.put("b", { other = t.a }); app.change(t.a, { other = t.b }) end, 0.1, want = "b 1 | a 2" },
  { "the picked one is taken away by the app", LIGHT, picked, { key = "a" }, function(app, t) app.remove(t.b); told(t, app.gone(t.b)) end, { key = "a" }, want = "lamp 1 | lamp 7 | lamp 1 | mine 7 | true | none" },
  { "and by itself", but(LIGHT, 'print "lamp" n', 'print "lamp" n\n  when key b\n    if n is 7\n      remove'), picked, { key = "b" }, function(app, t) told(t, app.gone(t.b)) end, { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | true | none" },
  { "an app that puts none, and one later", COUNT, false, function(app, t) t.a = app.put("lamp", { n = 4 }); t.say("there", #app.things("lamp")) end, { key = "a" }, want = "0 | there 1 | 4 | now 1" },
  { "one in a word, also if its kind stands above", "lamp\n  n = 1\n  print \"lamp\" n\ndoor\n  bring 7\n  print \"door\"\nwhen key a\n  bring 8\n", function(app) app.put("door") end, { key = "a" }, want = "door | lamp 7 | lamp 8" },
  { "one in `replaced`", COUNT, function(app, t) t.first = t.first or app.put("lamp") end, function(_, t) t.run:send("again", function(app) app.put("lamp", { n = 9 }) end) end, 0.1, but(COUNT, "now", "NOW"), 0.1, { key = "a" },
    want = "1 | 1 | <taken> | 1 | 9 | NOW 2" },
  { "put and made", "lamp\n  n = 1\n  print \"lamp\" n\nmake lamp\n  n = 5\neach lamp\n  print it.n\n", lamps(3, 4), 0.1, want = "lamp 1 | lamp 3 | lamp 4 | 3 | 4 | 5" },
  { "none, one and three of a name", COUNT, false, function(app, t)
      told(t, app.thing("lamp")); t.a = app.put("lamp"); t.say(tostring(app.thing("lamp") == t.a)); app.put("lamp"); app.put("lamp"); told(t, app.thing("lamp")); told(t, app.thing("lapm"))
      local none, why = app.things("lapm"); t.say(#none, why); t.say(#app.things("lamp"), #app.things()) end,
    want = "0 | nil: There is no `lamp` right now. | true | nil: There are 3 `lamp`s. | nil: There is no thing `lapm` in this program. Did you mean `lamp`? | 0 There is no thing `lapm` in this program. Did you mean `lamp`? | 3 3 | 1 | 1 | 1" },
  { "a yes on the card, where the lines give a number", "lamp\n  n = 3\n  if n\n    print \"yes\"\n", false, function(app) app.put("lamp", { n = true }) end, want = "yes" },
  { "and none, so it goes wrong while it runs", "lamp\n  n = 3\n  if n\n    print \"yes\"\n", false, function(app) app.put("lamp") end, want = "! line 3: A test is a yes or no, and this is the number 3. Compare it with something, like: is, >, <" },
  { "a card for lines below a loop that never ends", "lamp\n  repeat\n    wait 1s\n  n = 3\n  when n > 1\n    print n\n", false, function(app) app.put("lamp", { n = 9 }) end,
    want = "? line 4: This line never gets its turn: the `repeat` on line 2 goes on forever. Give it a number (`repeat 4`), or use `every` or `while`. | ! line 5: `lamp.n` has no value yet. If it may be missing, begin with `n = nothing` in `lamp`." },
  { "it is there at once, and its lines come with the others", LIGHT, false, function(app, t) app.put("lamp"); t.say(#app.things("lamp"), "there") end, want = "1 there | lamp 1" },
  { "what `from` says goes to `new`, and the card goes over it", X, function(app) app.put("lamp", nil, "at 9"); app.put("lamp", { x = 30 }, "at 9") end, 0.1, want = "9 | 30" },
  { "a value of the app's own setting", "lamp\n  color = red\n  print color label open\n", function(app, t) t.blue = app.named and nil; app.put("lamp", { label = 5, open = true }) end, 0.1, want = "red 5 yes" },

  -- where a value stands
  { "`+=` behind it goes on from the card", "lamp\n  n = 1\n  n += 2\n  n = n * 2\n  print n\n", lamps(5, nil), 0.1, want = "14" },
  { "what is typed there isn't done", "lamp\n  n = half (1 / 0)\n  print n\n", lamps(5), 0.1, want = "5" },
  { "a setting with a line is what every thing has until then", "lamp\n  print x\n  wait 0.1s\n  x = 100\n  print x\n", function(app) app.put("lamp", { x = 7 }) end, 0.3, want = "0 | 7" },
  { "and without one it is there from the start", "lamp\n  print x farther\n", function(app) app.put("lamp", { x = 7, farther = 9 }); app.put("lamp", { far = 4 }) end, 0.1, want = "7 9 | 0 5" },
  { "a list of its own", "lamp\n  bag = nothing\n  bag += \"b\"\n  tags += \"u\"\n  print bag tags\n", function(app) local l = app.list { "a" }; app.put("lamp", { bag = l, tags = l }); app.put("lamp", { bag = l }); l[1] = "z" end, 0.1, want = "a, b a, u | a, b t, u" },
  { "values on the card of a part", MOVES, function(app) app.put("lamp", { ["bulb.k"] = 8, ["bulb.far"] = 6 }); app.put("lamp", { far = 1 }) end, { key = "a" }, { key = "b" }, want = "bulb 6 8 | bulb 5 1 | 110 106 8 1 | 101 105 1 1" },
  { "a setting of a part without a line", "lamp\n  far = 10\n  bulb\n    print \"bulb\" far\n  when key a\n    far += 100\n    print bulb.far\n", function(app) app.put("lamp", { ["bulb.far"] = 6 }) end, { key = "a" }, want = "bulb 6 | 106" },
  { "a part that lines make", "car\n  repeat 2\n    make wheel\n  wheel\n    k = 1\n    print k\n", function(app) app.put("car", { ["wheel.k"] = 5 }) end, 0.1, want = "5 | 5" },

  -- asked for before it began
  { "a lamp waits, and so does who holds it", LATE, function(app, t) t.door = app.put("door"); t.b = app.put("lamp", nil); app.change(t.door, { my_lamp = t.b }) end, 0.2, function(_, t) t.say(("%.1f"):format(t.run:waiting() / t.run.SECOND)) end, 1,
    want = "door | 0.2 | power | lamp 3 | door sees 4" },
  { "one that is given a value first begins before that", but(LATE, "my_lamp.n %+= 1", "my_lamp.n = 9"), function(app, t) t.door = app.put("door"); app.change(t.door, { my_lamp = app.put("lamp") }) end, 1, want = "door | power | lamp 3 | door sees 9" },
  { "told in a list", "door\n  lamps = nothing\n  tell lamps blink\n  print \"told\"\nlamp\n  n = power\n  teach blink\n    print \"blink\" n\nwait 0.2s\npower = 6\n", function(app) local d = app.put("door"); app.change(d, { lamps = app.list { app.put("lamp"), app.put("lamp", { n = 2 }) } }) end, 1, want = "blink 6 | blink 2 | told" },
  { "the one that is waited for goes, and the others still wait", LATE, function(app, t) local d = app.put("door"); t.a = app.put("lamp"); app.put("lamp"); app.change(d, { my_lamp = t.a }) end, 0.2, function(app, t) app.remove(t.a) end, 1,
    want = "door | ! line 4: `lamp.n` has no value yet. If it may be missing, begin with `n = nothing` in `lamp`. | power | lamp 3" },
  { "a test of a loop waits", LOOPS, function(app) local d = app.put("door"); app.change(d, { my_lamp = app.put("lamp") }) end, 2, want = "dark 3" },
  { "a `when` looks again", "door\n  my_lamp = nothing\n  when my_lamp.n > 5\n    print \"sees\" my_lamp.n\nlamp\n  n = power\nwait 0.2s\npower = 6\n", function(app) local d = app.put("door"); app.change(d, { my_lamp = app.put("lamp") }) end, 1, want = "sees 6" },
  { "the program itself doesn't wait for itself", ROUND, function(app) local d = app.put("door"); app.change(d, { my_lamp = app.put("lamp") }) end, 1,
    -- its lines end there, so nobody gives `power`
    want = "first | ! line 6: The program waits for `door.k`, and `door` waits for the program. One of them has to go first. | ! line 9: `power` has no value yet. If it may be missing, begin with `power = nothing`."
      .. " | ! line 3: `lamp.n` has no value yet. If it may be missing, begin with `n = nothing` in `lamp`." },
  { "a word of an app that takes no time", READS, function(app) local d = app.put("door"); app.change(d, { my_lamp = app.put("lamp") }) end, { key = "a" }, 1, { key = "a" }, { key = "b" },
    want = "! line 8: `lamp.n` has no value yet. If it may be missing, begin with `n = nothing` in `lamp`. | glow 3 | 3" },
  { "what can never begin isn't waited for", "lamp\n  n = 1\n  print n level\nk = 1\nif k > 2\n  level = 1\nwhen k is 0\n  level = 5\n", lamps(3), 0.1, function(_, t) told(t, t.run:waiting()) end, function(app) app.program().k = 0 end, 0.1, want = "nil | 3 5" },
  { "one that is put and can begin is due", COUNT, false, 0.1, function(_, t) t.run:send("again", function(app) app.put("lamp"); t.due = true end) end, 0.1, but(COUNT, "now", "NOW"), function(_, t) t.say("in between") end,
    want = "0 | <taken> | 0 | due | in between | 1", due = true },

  -- changed while it runs
  { "before its line had its turn", SLOW, lamps(nil), function(app, t) t.a = app.put("lamp") end, 0.1, function(app, t) app.change(t.a, { n = 5, x = 50 }); t.say(t.a.x) end, 0.3, function(app, t) app.change(t.a, { n = 6 }) end, 0.3,
    function(app, t) app.change(t.a, {}); t.say(t.a.n, t.a.x) end, want = "0 | 5 50 | 6 100 | 1 100" },
  { "a line that is being asked", "lamp\n  n = ask \"?\"\n  print n\n", lamps(nil), function(app, t) t.a = app.put("lamp") end, 0.1, function(app, t) app.change(t.a, { n = 5 }) end, function(_, t) t.run:send("answer", "no") end, 0.1, want = "5" },
  { "it counts as given from outside, and `+=` isn't done again", "lamp\n  n = 1\n  n += 2\n  when key a\n    print n\n", lamps(5), 0.1, function(app, t) app.change(t[1], { n = 9 }) end, { key = "a" }, want = "9" },
  { "nothing different is nothing given", "lamp\n  n = 1\n  when key a\n    n = 50\n  when key b\n    print n\n", lamps(5), { key = "a" }, function(app, t) app.change(t[1], { n = 5 }) end, { key = "b" }, function(app, t) app.change(t[1], { n = 5, x = 1 }) end, { key = "b" }, want = "50 | 50" },
  { "what is worked out stays when it goes off the card", "lamp\n  size = 4\n  n = size / 2\n  when key a\n    print n\n", lamps(5), 0.1, function(app, t) app.change(t[1]) end, { key = "a" }, want = "5" },
  { "a setting without a line goes back to what it was", X, function(app, t) t.a = app.put("lamp", { x = 30, open = true, farther = 7 }, "at 9") end, 0.1, function(app, t) app.change(t.a, {}); t.say(t.a.x, app.text(t.a.open), t.a.farther) end, want = "30 | 9 no 1" },
  { "`no` is a value too", "lamp\n  on = no\n  when key a\n    print on\n", function(app, t) t.a = app.put("lamp", { on = true }) end, 0.1, function(app, t) show(app, t, t.a); app.change(t.a, {}); show(app, t, t.a) end, { key = "a" },
    want = "on yes or no 2 start no card yes now yes | on yes or no 2 start no card - now no | no" },
  { "on the card of a part", MOVES, function(app, t) t.a = app.put("lamp") end, 0.1, function(app, t) told(t, app.change(t.a, { ["bulb.k"] = 4, ["bulb.far"] = 1 })) end, { key = "a" }, { key = "b" }, function(app, t) app.change(t.a) end, { key = "b" },
    want = "bulb 5 1 | true | 110 101 4 1 | 110 5 1 1" },
  { "the outer one and its parts in one card: the outer one first", DEEP, function(app, t) t.a = app.put("lamp") end, function(app, t)
      for _, card in ipairs { { far = 300, ["bulb.far"] = 310 }, { far = 300, ["bulb.far"] = 310, ["bulb.wire.far"] = 5 }, { far = 50, ["bulb.far"] = 310, ["bulb.wire.far"] = 5 }, {}, { far = 50 } } do
        assert(app.change(t.a, card)); local b = app.parts(t.a)[1]; t.say(t.a.far, b.far, app.parts(b)[1].far) end end,
    want = "300 310 320 | 300 310 5 | 50 60 -245 | 10 20 30 | 50 60 70" },
  { "the same where no line gives any of it", "lamp\n  bulb\n    wire\n      k = 1\n", function(app, t) t.a = app.put("lamp") end, function(app, t)
      for _, card in ipairs { { far = 300, ["bulb.far"] = 310 }, { ["bulb.far"] = 7, ["bulb.wire.far"] = 5 }, {} } do
        assert(app.change(t.a, card)); local b = app.parts(t.a)[1]; t.say(t.a.far, b.far, app.parts(b)[1].far) end end,
    want = "300 310 310 | 0 7 5 | 0 0 0" },
  { "a wrong value, and nothing changed", X, function(app, t) t.a = app.put("lamp", { x = 3 }) end, 0.1, function(app, t)
      told(t, app.change(t.a, { x = 2000, open = true })); told(t, app.change(t.a, { x = 0 / 0 })); t.say(t.a.x, app.text(t.a.open)); told(t, app.change(t.a, { gravity = 2 })); told(t, app.change(t.a, { [5] = 2 })) end,
    want = "3 | nil: `x` is always a number from 0 to 1000, and this is the number 2000. | nil: `x` can't be a number without an end. It needs one of Tell's values. | 3 no"
      .. " | nil: There is only one `gravity`, for the whole program, so it can't be on a card. | nil: The names on a card are texts, and this is the number 5." },
  { "names without a line: the rest is done, they are told, and wait", X, function(app, t) t.a = app.put("lamp") end, function(app, t)
      local function all(ok, why, names) t.say(tostring(ok) .. ": " .. tostring(why) .. " " .. (names and table.concat(names, " ") or "-")) end
      all(app.change(t.a, { x = 5, zz = 1 })); t.say(t.a.x); all(app.change(t.a, { x = 5, zz = 1 })); all(app.change(t.a, { x = 6, zz = 1, b = 2, ["bulb.x"] = 7 }))
      all(app.change(t.a, { x = 2000, zz = 1 })); all(app.change(t.a, { x = 7, zz = print })); t.say(t.a.x); all(app.change(t.a, { x = 7 })); all(app.change(t.a, { x = 7, zz = 4, ["bulb.x"] = 7 }))
    end, "lamp\n  zz = 1\n  print zz\n  bulb\n    print x\n", function(app, t) t.say(tostring(select(2, app.change(t.a, { zz = 4, ["bulb.x"] = 7 })))) end,
    want = "0 | true: No line straight in `lamp` gives `zz` a value. zz | 5 | true: No line straight in `lamp` gives `zz` a value. zz | true: No line straight in `lamp` gives these a value: `b`, `bulb.x`, `zz`. b bulb.x zz"
      .. " | nil: `x` is always a number from 0 to 1000, and this is the number 2000. x | nil: `zz` can't be a function of Lua. It needs one of Tell's values. zz | 6 | true: nil - | true: No line straight in `lamp` gives these a value: `bulb.x`, `zz`. bulb.x zz"
      .. " | <taken> | 4 | 7 | nil" },
  { "a line gets another name: the card with the old one still does the rest", "lamp\n  n = 1\n  m = 1\n  when key a\n    print n m\n", function(app, t) t.a = app.put("lamp", { n = 5, m = 6 }) end, "lamp\n  bright = 1\n  m = 1\n  when key a\n    print bright m\n",
      function(app, t) told(t, app.change(t.a, { n = 5, m = 7 })) end, { key = "a" }, "lamp\n  n = 1\n  m = 1\n  when key a\n    print n m\n", { key = "a" }, want = "<taken> | true: No line straight in `lamp` gives `n` a value. | 1 7 | <taken> | 5 7" },
  { "the program, a part and one that is gone", MOVES, function(app, t) t.a = app.put("lamp") end, 0.1, function(app, t) told(t, app.change(app.program(), {})); told(t, app.change(app.thing("lamp.bulb"), {})); app.remove(t.a); told(t, app.change(t.a, {})); told(t, app.let(t.a, "go")); told(t, app.card(t.a)) end,
    want = "bulb 5 1 | nil: The program itself has no card. Change its lines. | nil: This `bulb` is a part, so its values are on the card of the `lamp` it is in. | nil: This `lamp` isn't there any more. | nil: This `lamp` isn't there any more. | nil: This `lamp` isn't there any more." },
  { "the rows of a thing, of a name and of a part", MOVES, function(app, t) t.a = app.put("lamp", { n = 2, ["bulb.k"] = 3 }); show(app, t, t.a) end, function(app, t) show(app, t, t.a); show(app, t, "lamp"); show(app, t, "lamp.bulb"); show(app, t, app.thing("lamp.bulb")) end,
    want = "n number 2 start 1 card 2 now -; far number 3 start 10 card - now -; bulb.far number 5 start 5 card - now -; bulb.k number 6 start 1 card 3 now - | bulb 5 3"
      .. " | n number 2 start 1 card 2 now 2; far number 3 start 10 card - now 10; bulb.far number 5 start 5 card - now 5; bulb.k number 6 start 1 card 3 now 3"
      .. " | n number 2 start 1 card - now -; far number 3 start 10 card - now -; bulb.far number 5 start 5 card - now -; bulb.k number 6 start 1 card - now -"
      .. " | far number 5 start 5 card - now -; k number 6 start 1 card - now - | far number 5 start 5 card - now 5; k number 6 start 1 card 3 now 3" },
  { "what isn't put", LIGHT .. "cat\n  n = 1\n", false, function(app, t)
      told(t, app.put("lamp", { x = app.time(1, "s") })); told(t, app.put("lamp", { n = print })); told(t, app.put("lamp", { n = app.list { 1, {} } })); told(t, app.put("lamp.x")); told(t, app.put("Lamp"))
      told(t, pcall(app.put, "cat")); told(t, pcall(app.put)); told(t, pcall(app.put, "lamp", 5)); told(t, pcall(app.change, nil, {})); told(t, pcall(app.let, "lamp", "go")); t.say(#app.things("lamp"), #app.things("cat")) end,
    want = "nil: `x` is always a number from 0 to 1000, and this is the time 1s. | nil: `n` can't be a function of Lua. It needs one of Tell's values."
      .. " | nil: `n` can't be a table of Lua. It needs one of Tell's values. | nil: There is no thing `lamp.x` in this program. Did you mean `lamp`? | nil: There is no thing `Lamp` in this program. Did you mean `lamp`?"
      .. " | false: app.put: `cat` begins by itself. `app.puts` has to say yes for it. | false: app.put: it needs the name of a thing, as a text. | false: app.put: the values of a card are a table, like { brightness = 7 }."
      .. " | false: app.change: it needs a thing of the program. | false: app.let: it needs a thing of the program. | 0 1" },
  { "one that is put with a name without a line", LIGHT, false, function(app, t) local a, why, names = app.put("lamp", { n = 3, nn = 4 }); t.say(a.Kind.name, why, table.concat(names, " ")) end,
    want = "lamp No line straight in `lamp` gives `nn` a value. nn | lamp 3" },
  { "a part comes with its thing", MOVES, false, function(app, t) told(t, app.put("lamp.bulb")) end, want = "nil: `lamp.bulb` is a part, so it comes with the `lamp` it is in." },

  -- a word is let
  { "its own word, one that waits, and one of the left edge", WORDS, lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "blink", 5)); told(t, app.let(t[1], "all", 1, "b")) end, 0.3, want = "blink 3 5 | true | all 1 b | true | after" },
  { "which words there are", WORDS .. "  bulb\n    teach shine\n      print 2\n", lamps(3), 0.1, function(app, t)
      local function all(what) local rows, why = app.taught(what); for i, w in ipairs(rows or {}) do rows[i] = ("%s(%s) %d"):format(w.name, table.concat(w.takes, " "), w.line) end t.say(rows and table.concat(rows, ", ") or why) end
      all(t[1]); all("lamp"); all("lamp.bulb"); all("Program"); all(app.program()); all("lapm"); app.remove(t[1]); all(t[1]); told(t, pcall(app.taught, 5)) end,
    want = "blink(k) 5, bad() 9, swap(a) 11 | blink(k) 5, bad() 9, swap(a) 11 | shine() 14 | all(a b) 1 | all(a b) 1 | There is no thing `lapm` in this program. Did you mean `lamp`? | This `lamp` isn't there any more. | false: app.taught: it needs the name of a thing, as a text." },
  { "what can't be done", WORDS, lamps(3), 0.1, function(app, t)
      told(t, app.let(t[1], "blnk", 5)); told(t, app.let(t[1], "blink")); told(t, app.let(t[1], "blink", 1, 2)); told(t, app.let(t[1], "all", 1)); told(t, app.let(t[1], "blink", {})); told(t, app.let(t[1], "all", nil, 2)); told(t, app.let(t[1], "print", 1)) end,
    want = "nil: `lamp` knows no word `blnk`. Did you mean `blink`? | nil: `blink` takes one value, and it got 0. | nil: `blink` takes one value, and it got 2. | nil: `all` takes 2 values, and it got 1."
      .. " | nil: Value 1 for `blink` can't be a table of Lua. It needs one of Tell's values. | nil: Value 1 for `all` can't be left out. It needs one of Tell's values. | nil: `lamp` knows no word `print`." },
  { "a word of a part, and one that takes nothing", "lamp\n  n = 1\n  bulb\n    k = 5\n    teach shine\n      print \"shine\" k\n  print n\n", lamps(3), 0.1, function(app, t) told(t, app.let(app.thing("lamp.bulb"), "shine")); told(t, app.let(app.thing("lamp.bulb"), "shine", 1)) end,
    want = "3 | shine 5 | true | nil: `shine` takes no values, and it got 1." },
  { "a mistake in its lines is told as ever", WORDS, lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "bad")) end, 0.1, want = "! line 10: Nothing can be divided by 0. | true" },
  { "a thing that hasn't begun: it waits", WORDS .. "  print \"on\" power\nwait 0.3s\npower = 2\n", lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "blink", 1)) end, 1, want = "true | on 2 | blink 3 1 | after" },
  { "and it is done though the left edge begins anew meanwhile", WAITING, lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "blink", 1)) end, but(WAITING, "power = 2", "power = 4"), 1, want = "true | <taken> | on 4 | blink 3 1 | after" },
  { "also right before it would have begun, and with the new one it begins at once", WAITING, lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "blink", 1)) end, 0.19, but(WAITING, "wait 0.3s\npower = 2", "power = 4"), 1, want = "true | <taken> | on 4 | blink 3 1 | after" },
  { "or its own lines do", WAITING, lamps(3), 0.1, function(app, t) told(t, app.let(t[1], "blink", 1)) end, but(WAITING, '"on"', '"ON"'), 1, want = "true | <taken> | ON 2 | blink 3 1 | after" },
  { "or both, twice", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(but(WAITING, '"on"', '"ON"'), "power = 2", "power = 4"), 0.1, but(WAITING, "power = 2", "power = 5"), 1, want = "<taken> | <taken> | on 5 | blink 3 1 | after" },
  { "a slip in its name meanwhile: it is done when its lines are there again", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(WAITING, "\nlamp", "\nlanp"), 0.1, WAITING, 1, want = "<taken> | <taken> | on 2 | blink 3 1 | after" },
  { "one that is refused meanwhile", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(WAITING, "power = 2", "power = 1 / 0"), but(WAITING, "^", "print 1 / 0\n"), 1, want = "<taken> | <1: Nothing can be divided by 0.> | ! line 15: Nothing can be divided by 0. | ! line 13: `power` has no value yet. If it may be missing, begin with `power = nothing`. | blink 3 1 | after" },
  { "let by a word of the app at the left edge, that begins anew", WAITING .. "", function(app, t) t.a = app.put("lamp", { n = 3 }); t.run:send("act", function() app.let(t.a, "blink", 1) end) end, 0.1, but(WAITING, "power = 2", "power = 4"), 1, want = "<taken> | on 4 | blink 3 1 | after" },
  { "the word isn't taught any more when it begins: that is told", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(WAITING, "teach blink", "teach blank"), 1, want = "<taken> | on 2 | ! line nil: `lamp` knows no word `blink`. Did you mean `blank`?" },
  { "or it takes more values by then", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(WAITING, "blink k", "blink k more"), 1, want = "<taken> | on 2 | ! line nil: `blink` takes 2 values, and it got 1." },
  { "or fewer", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "all", 1, 2) end, but(but(WAITING, "all a b", "all a"), '"all" a b', '"all" a'), 1, want = "<taken> | on 2 | ! line nil: `all` takes one value, and it got 2." },
  { "or it is another one that takes as many", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1) end, but(WAITING, '"blink" n k', '"BLINK" n k'), 1, want = "<taken> | on 2 | BLINK 3 1 | after" },
  { "it is taken away before it begins", WAITING, lamps(3), 0.1, function(app, t) app.let(t[1], "blink", 1); app.remove(t[1]) end, 1, want = "" },
  { "in the moment `start` nothing has begun", WORDS, function(app, t) t.a = app.put("lamp"); told(t, app.let(t.a, "blink", 1)) end, 0.1, want = "nil: The program hasn't begun yet." },
  { "in a word of the app, and a circle", "lamp\n  n = 0\n  teach go\n    n += 1\n    if n < 5\n      says_go\n    print n\n  go\n  teach again\n    says_go\n", lamps(nil), function(app, t) t.a = app.put("lamp") end, 0.1, want = "5 | 5 | 5 | 5 | 5" },
  { "a circle without an end", "lamp\n  n = 0\n  teach go\n    n += 1\n    says_go\n  go\n", false, function(app, t) t.a = app.put("lamp") end, 1,
    want = "! line 5: `go` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`." },

  -- what was told, when a card is changed
  { "told once, and again after a changed card", BREAKS, lamps(0), 0.1, { key = "a" }, function(app, t) app.change(t[1], { n = 0, m = 1 }) end, { key = "a" }, { key = "a" }, function(app, t) app.change(t[1], { n = 1 }) end, { key = "a" }, heard = true,
    want = "! line 5: Nothing can be divided by 0. | <changed> | ! line 5: Nothing can be divided by 0. | <changed> | 1" },
  { "the same card changes nothing, and one that is refused neither", BREAKS, lamps(0), 0.1, { key = "a" }, function(app, t) app.change(t[1], { n = 0 }); told(t, app.change(t[1], { gravity = 1 })) end, { key = "a" }, heard = true,
    want = "! line 5: Nothing can be divided by 0. | nil: There is only one `gravity`, for the whole program, so it can't be on a card." },
  { "a test that is still wrong, and then right", "lamp\n  n = 1\n  when 1 / n > 1\n    print \"on\"\n", lamps(0), 0.1, function(app, t) app.change(t[1], { n = 0, x = 1 }) end, 0.1, function(app, t) app.change(t[1], { n = 0.5 }) end, 0.1, heard = true,
    want = "! line 3: Nothing can be divided by 0. | <changed> | ! line 3: Nothing can be divided by 0. | <changed> | on" },
  { "the card of another one", BREAKS, lamps(0, 1), 0.1, { key = "a" }, function(app, t) app.change(t[2], { n = 2 }) end, { key = "a" }, heard = true, want = "! line 5: Nothing can be divided by 0. | 1 | <changed> | ! line 5: Nothing can be divided by 0. | 0.5" },

  -- one that puts the next, without an end
  { "one whose lines put the next", "lamp\n  n = 1\n  bring (n + 1)\n", lamps(1), 0.1, function(app, t) t.say(#app.things("lamp") < 200) end,
    want = "! line 3: Each new `lamp` brought another, more than 150 deep, so no more of them come. For many of them, use `repeat` or `every`. | true" },
  { "one after another is fine", "lamp\n  n = 1\n  wait 0.01s\n  if n < 200\n    bring (n + 1)\n  else\n    print n\n  remove\n", lamps(1), 5, want = "200" },

  -- replaced
  { "other lines, the same cards", LIGHT, picked, 0.1, but(LIGHT, '"lamp"', '"LAMP"'), 0.1, { key = "a" }, want = "lamp 1 | lamp 7 | lamp 1 | <taken> | LAMP 1 | LAMP 7 | LAMP 1 | mine 7" },
  { "another card, and it stays", LIGHT, picked, function(app, t) app.change(t.b, { n = 3 }) end, 0.1, but(LIGHT, '"lamp"', '"LAMP"'), { key = "a" }, function(app, t) app.change(t.b) end, but(LIGHT, '"lamp"', '"L"'), { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | <taken> | LAMP 1 | LAMP 3 | LAMP 1 | mine 3 | <taken> | L 1 | L 1 | L 1 | mine 1" },
  { "another typed value: only those without one on the card", LIGHT, picked, 0.1, but(LIGHT, "n = 1", "n = 4"), 0.1, want = "lamp 1 | lamp 7 | lamp 1 | <taken> | lamp 4 | lamp 7 | lamp 4" },
  { "what was reached stays, also what is on the card", "lamp\n  n = 1\n  when key a\n    n += 1\n  when key b\n    print n\n", lamps(5, nil), { key = "a" }, "lamp\n  n = 1\n  print \"new\" n\n  when key a\n    n += 1\n  when key b\n    print n\n", { key = "b" }, want = "<taken> | new 5 | 6" },
  { "changed on the card, and then to what it was at first", "lamp\n  n = 1\n  when key a\n    n = 5\n  when key b\n    print n\n", lamps(5), function(app, t) app.change(t[1], { n = 3 }) end, { key = "a" }, "lamp\n  n = 1\n  m = 1\n  when key a\n    n = m\n  when key b\n    print n\n", { key = "b" }, want = "<taken> | 5" },
  { "refused: all is as it was, and the card too", LIGHT, picked, 0.1, but(LIGHT, 'print "lamp" n', "x = 7\n  print 1 / (n - 7)"), function(app, t) show(app, t, t.b); app.change(t.b, {}); t.say(t.b.n) end, { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | <4: Nothing can be divided by 0.> | n number 2 start 1 card 7 now 7 | 1 | mine 1" },
  { "a slip in its name, and right again", LIGHT, picked, 0.1, but(LIGHT, "^lamp", "lanp"), 0.1, { key = "a" }, function(app, t) told(t, app.gone(t.b)); told(t, app.change(t.b, {})) end, LIGHT, 0.1, { key = "a" },
      function(app, t) told(t, app.thing("lamp")); t.say(tostring(t.door.my_lamp == t.b), t.b.n) end,
    want = "new door | new lamp | new lamp | new lamp | lamp 1 | lamp 7 | lamp 1 | <taken> | gone lamp | gone lamp | gone lamp | none | true | nil: This `lamp` isn't there any more. | <taken> | new lamp | new lamp | new lamp"
      .. " | lamp 1 | lamp 7 | lamp 1 | mine 7 | nil: There are 3 `lamp`s. | true 7", loud = true },
  { "its lines turned off, and on again", LIGHT, picked, 0.1, but(LIGHT, "^lamp", "-lamp"), { key = "a" }, function(app, t) told(t, app.put("lamp")) end, LIGHT, { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | <taken> | none | nil: There is no thing `lamp` in this program. | <taken> | lamp 1 | lamp 7 | lamp 1 | mine 7" },
  { "a slip, then one that is refused, and then right", LIGHT, picked, 0.1, but(LIGHT, "^lamp", "lanp"), but(LIGHT, 'print "lamp" n', "print 1 / (n - 7)"), function(app, t) told(t, app.gone(t.b)) end, LIGHT, { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | <taken> | <3: Nothing can be divided by 0.> | true | <taken> | lamp 1 | lamp 7 | lamp 1 | mine 7" },
  { "removed while its lines were gone", LIGHT, picked, 0.1, but(LIGHT, "^lamp", "lanp"), function(app, t) app.remove(t.b) end, LIGHT, { key = "a" }, function(app, t) t.say(#app.things("lamp")) end, want = "lamp 1 | lamp 7 | lamp 1 | <taken> | <taken> | lamp 1 | lamp 1 | none | 2" },
  { "one that removed itself doesn't come back", but(LIGHT, 'print "lamp" n', 'print "lamp" n\n  if n is 7\n    remove'), picked, 0.1, but(LIGHT, "^lamp", "lanp"), LIGHT, { key = "a" }, want = "lamp 1 | lamp 7 | lamp 1 | <taken> | <taken> | lamp 1 | lamp 1 | none" },
  { "what it had reached is over when it comes back", but(MOVES, "print \"bulb\" far k", "print k"), function(app, t) t.a = app.put("lamp", { far = 3, farther = 50 }) end, { key = "a" }, "lamb\n  n = 1\n", but(MOVES, "print \"bulb\" far k", "print k"), { key = "b" },
      function(_, t) t.say(t.a.farther) end, want = "1 | <taken> | <taken> | 1 | 3 5 1 1 | 50" },
  { "a list of them loses them and has them again", TEAM, function(app, t) t.door = app.put("door"); app.change(t.door, { lamps = app.list { app.put("lamp"), app.put("lamp", { n = 2 }) } }) end, { key = "a" }, but(TEAM, "\nlamp", "\nlanp"), { key = "a" }, TEAM, { key = "a" },
    want = "1 | 2 | lamp, lamp | <taken> | nothing | <taken> | 1 | 2 | lamp, lamp" },
  { "but not one that somebody changed", but(TEAM, "print lamps", "print lamps\n    lamps += 5"), function(app, t) t.door = app.put("door"); app.change(t.door, { lamps = app.list { app.put("lamp") } }) end, { key = "a" }, but(but(TEAM, "print lamps", "print lamps\n    lamps += 5"), "\nlamp", "\nlanp"),
      but(TEAM, "print lamps", "print lamps\n    lamps += 5"), { key = "a" }, want = "1 | lamp | <taken> | <taken> | 1 | 5" },
  { "the card is changed while its new lines wait", "lamp\n  n = 1\n  when key a\n    n = 9\n  when key b\n    print n\n", lamps(5), { key = "a" }, "lamp\n  n = 1\n  print \"on\" level\n  when key a\n    n = 9\n  when key b\n    print n\nwait 0.3s\nlevel = 1\n", 0.1,
      function(app, t) app.change(t[1], { n = 3 }); t.say(t[1].n) end, 1, { key = "b" }, want = "<taken> | 3 | on 1 | 3" },
  { "and what was reached is what the card says now, though its lines add to it", "lamp\n  n = 1\n  n += 2\n  when key a\n    n = 9\n  when key b\n    print n\n", lamps(5), { key = "a" }, "lamp\n  n = 1\n  n += 2\n  print \"on\" n level\n  when key a\n    n = 9\n  when key b\n    print n\nwait 0.3s\nlevel = 1\n", 0.1,
      function(app, t) app.change(t[1], { n = 3 }) end, 1, { key = "b" }, want = "<taken> | on 5 1 | 3" },
  { "nobody reached it, so its line comes again and gives what the card says then", "lamp\n  x = 100\n  print x\n", function(app, t) t.a = app.put("lamp") end, 0.1, "lamp\n  x = 100\n  print x level\nwait 0.3s\nlevel = 1\n", 0.1,
      function(app, t) app.change(t.a, { x = 50 }); t.say(t.a.x) end, 1, want = "100 | <taken> | 0 | 50 1" },
  { "one that is put while the program is replaced twice before it began", "lamp\n  n = power\n  print n\nwait 1s\npower = 1\n", lamps(nil), function(app, t) t.a = app.put("lamp", { x = 5 }) end, 0.1, "lamp\n  n = power\n  print \"lamp\" n x\nwait 1s\npower = 1\n", 0.1, "lamp\n  n = power\n  print \"LAMP\" n x\nwait 1s\npower = 1\n", 2,
    want = "<taken> | <taken> | LAMP 1 5" },
  { "a line of a setting comes and goes", X, function(app, t) t.a = app.put("lamp", { x = 30 }) end, 0.1, "lamp\n  print x\n  x = 100\n  print x\n", 0.1, X, want = "30 | <taken> | 0 | 30 | <taken> | 30" },
  { "a thing is put now that came by itself", "cat\n  n = 1\n  print \"cat\" n\n", false, 0.1, "cat\n  n = 2\n  print \"cat\" n\n", want = "cat 1 | <taken> | cat 2" },
  { "`start` and `reload`: the app puts them again", LIGHT, picked, { key = "a" }, { "reload", but(LIGHT, "n = 1", "n = 2") }, { key = "a" }, { "start", LIGHT }, { key = "a" }, { "reload", but(LIGHT, 'print "lamp" n', "print 1 / 0") }, { key = "a" },
    want = "lamp 1 | lamp 7 | lamp 1 | mine 7 | <taken> | lamp 2 | lamp 7 | lamp 2 | mine 7 | <taken> | lamp 1 | lamp 7 | lamp 1 | mine 7 | <3: Nothing can be divided by 0.> | mine 7" },
  { "removed in the moment `start`: it never came", LIGHT, function(app, t) t.a = app.put("lamp"); app.remove(t.a); app.put("lamp", { n = 4 }) end, 0.1, want = "new lamp | lamp 4", loud = true },
}
-- `tell` with nothing in the name: told only if no line may ever give it something. `dog` is put, and `cat` comes by itself
local GOES = "cat\n  teach go\n    print \"cat\"\n"
local TELLS = {
  { "alone", "prey = nothing\ntell prey go\nprint 2", "! line 5: `prey` is nothing, so nobody does `go`." },
  { "in a thing", "dog\n  prey = nothing\n  tell prey go\n  print 2", "! line 6: `prey` is nothing, so nobody does `go`." },
  { "in a word", "dog\n  prey = nothing\n  teach hunt\n    tell prey go\n  hunt\nprint 2", "2 | ! line 7: `prey` is nothing, so nobody does `go`." },
  { "in a when", "when 1 is 1\n  prey = nothing\n  tell prey go", "! line 6: `prey` is nothing, so nobody does `go`." },
  { "and it goes on", "prey = nothing\ntry\n  tell prey go\nelse\n  print it", "`prey` is nothing, so nobody does `go`." },
  { "what gives it is turned off", "prey = nothing\n- prey = cat\ntell prey go", "! line 6: `prey` is nothing, so nobody does `go`." },
  { "a line changes a value of it", "dog\n  prey = nothing\n  teach hunt\n    prey.lives = 5\n  tell prey go\ncat2\n  lives = 1", "! line 8: `prey` is nothing, so nobody does `go`." },
  { "a list that things join", "  team += me\nteam = nothing\ntell team go\nprint 2", "2" },
  { "a `when` gives it", "n = 0\nprey = nothing\nwhen n is 1\n  prey = cat\n  tell prey go\ntell prey go\nprint 2\nn = 1", "2 | cat" },
  { "another thing gives it", "  dog.prey = me\ndog\n  prey = nothing\n  tell prey go\n  print 2", "2" },
  { "lines under a `tell` give it", "dog\n  prey = nothing\n  when 1 is 1\n    tell prey go\n    print 2\nwait 50ms\ntell dog\n  prey = cat", "2" },
  { "an item of it is given", "prey = nothing\ntell prey go\neach cat c\n  prey.1 = c\ntell prey go", "cat" },
  { "it is given by a text", "dog\n  prey = nothing\n  tell prey go\n  print 2\nwait 10ms\ndog.\"Prey\" = cat", "2" },
  { "it may be given by a name that is worked out", "which = \"prey\"\ndog\n  prey = nothing\n  tell prey go\n  print 2\nwait 10ms\ndog.(which) = cat", "2" },
  { "the same in a text", "which = \"prey\"\ndog\n  prey = nothing\n  tell prey go\n  print 2\nwait 10ms\ndog.\"{which}\" = cat", "2" },
  { "a list that got empty", "team = nothing\nteam += cat\nteam -= cat\ntell team go\nprint 2", "2" },
  { "a value of a word", "teach call who\n  tell who go\n  print 2\ncall nothing", "2" },
  { "handed out by each", "each (nothing, cat) who\n  tell who go", "cat" },
  { "a value that isn't a name", "prey = nothing\ntell (prey) go\nprint 2", "2" },
}
for _, c in ipairs(TELLS) do
  CASES[#CASES + 1] = { "telling nothing: " .. c[1], GOES .. c[2] .. "\n", function(app) if #app.things("dog") == 0 then app.put("dog") end end, 0.2, want = c[3] }
end
local HOST = "lamp\n  n = 1\n  when spot > 100\n    print \"far\" spot\n  when key a\n    print spot edge\n  when key b\n    spot += 5\n"
local GIVES = "lamp\n  spot = 100\n  print spot\n  when key a\n    print \"now\" spot\n  when key b\n    spot = 600\n"
local LISTS = "door\n  marks += \"a\"\n  print marks\n  marks.1 = \"n\"\n  me.marks.2 = \"o\"\n  marks -= \"o\"\n  print marks marks.count\n  marks.3 = 5\n"
local PULL = "print pull\nwhen pull > 5\n  print \"heavy\" pull\n  pull = 2\nlamp\n  n = pull\n  print \"lamp\" n\n"
local MANY = "lamp\n  n = 1\n  when key a\n    each lamp\n      print spot n\n    spot = 5\n"
local function one(from, values) return function(app, t) t.a = app.put("lamp", values, from) end end
local function body(t) return world.of[t.a] end
local function log(t) t.say("log " .. table.concat(world.log, ", ")); world.log = {} end
local function logs(_, t) log(t) end
local function moves(to) return function(_, t) body(t).spot = to end end
local function both(...) local all = { ... }; return function(app, t) for _, fn in ipairs(all) do fn(app, t) end end end
local IN_HOST = {
  { "what the host changes is seen at once", HOST, one(), function(_, t) body(t).spot = 40; t.say(t.a.spot, t.a.edge) end, { key = "a" }, moves(101), moves(50), moves(200), want = "40 140 | 40 140 | far 101 | far 200" },
  { "and what a line writes is there", HOST, one(), { key = "b" }, { key = "b" }, function(_, t) t.say(body(t).spot, t.a.spot); log(t) end, want = "10 10 | log spot 5, spot 10" },
  { "as long as `get` gives nothing", "lamp\n  far = 4\n  print spot wide marks tint lasting edge\n  far = 5\n  print wide\n  wide = 3\n  far = 6\n  print wide\n  spot = 1\n", one(), logs, want = "0 8 m nothing 1s 100 | 10 | 3 | log wide 3, spot 1" },
  { "a list that nobody gave, on a card, and not on it any more", "lamp\n  given_tags\n  when key a\n    given_tags\n", one(), function(app, t) app.change(t.a, { tags = app.list { "t" } }) end, { key = "a" }, function(app, t) app.change(t.a, {}) end, { key = "a" }, want = "false | true | false" },
  { "did anybody give it", "lamp\n  given_spot\n  when key a\n    given_spot\n", one(), moves(3), { key = "a" }, want = "false | true" },
  { "what a new thing has there comes before its lines", "lamp\n  print spot\n  spot += 1\n  print spot\n", one("seven"), logs, want = "7 | 8 | log spot 8" },
  { "a wrong value on a line", "lamp\n  spot = 5000\ncat\n  each lamp\n    print \"no\"\ndoor\n  spot = -1 * 5\n", function(app) app.put("lamp"); app.put("door") end, logs,
    want = "! line 2: `spot` is always a number from 0 to 1000, and this is the number 5000. | no | ! line 7: `spot` is always a number from 0 to 1000, and this is the number -5. | log " },
  { "and from a word of the app, if it asks or not", "lamp\n  try\n    shove\n  else\n    print \"no\" it\n  shoved\n", one(), logs,
    want = "no `spot` is always a number from 0 to 1000, and this is the number 5000. | ! line 6: `spot` is always a number from 0 to 1000, and this is the number 5000. | log " },
  { "a wrong value from the host", HOST, one(), moves("nine"), moves(5000), function(_, t) body(t).spot, body(t).wide = 200, 1 / 0; pcall(function() return t.a.wide end) end, { key = "b" },
    want = "BUG cards, setting `spot`: `get` gave the text \"nine\". `spot` is always a number from 0 to 1000, and this is the text \"nine\". | ! line 3: Something went wrong in `spot` itself. It isn't your mistake."
      .. " | BUG cards, setting `spot`: `get` gave the number 5000. `spot` is always a number from 0 to 1000, and this is the number 5000. | BUG cards, setting `wide`: `get` gave the number inf. It has to be a number with an end. | far 200" },
  { "`get` breaks, and the rest goes on", "lamp\n  when key a\n    print spot\n  when key b\n    print \"b\"\n", one(), function() world.says = function() error("no scene", 0) end end, { key = "a" }, { key = "b" }, { key = "a" }, function() world.says = nil end, { key = "a" },
    want = "BUG cards, setting `spot`: `get` says: no scene | ! line 3: Something went wrong in `spot` itself. It isn't your mistake. | b | BUG cards, setting `spot`: `get` says: no scene | 0" },
  { "`set` breaks", "lamp\n  when key a\n    try\n      spot = 5\n    else\n      print it\n    spot = 6\n    print \"never\"\n", one(), function() world.breaks = true end, { key = "a" },
    want = "BUG cards, setting `spot`: `set` says: the host is full | Something went wrong in `spot` itself. It isn't your mistake. | BUG cards, setting `spot`: `set` says: the host is full | ! line 7: Something went wrong in `spot` itself. It isn't your mistake." },
  { "`get` that waits", "lamp\n  when key a\n    waits_in_it\n    print spot\n", one(), { key = "a" }, 2,
    want = "BUG cards, setting `spot`: `get` says: This takes time, so it can't stand in a test or in a line that stays up to date. Do it first and give what comes back a name. | ! line 4: Something went wrong in `spot` itself. It isn't your mistake." },
  { "`get` that asks itself", "lamp\n  when key a\n    print spot\n  when key b\n    print \"b\"\n", one(), function() world.says = function(_, x) return x.spot end end, { key = "a" }, { key = "b" }, want = "BUG cards, setting `spot`: `get` asks for itself, again and again. | ! line 3: Something went wrong in `spot` itself. It isn't your mistake. | b" },
  { "`get` that asks another one of these", "lamp\n  when key a\n    print spot\n", one(), function(_, t) world.says = function(name, x) if name == "spot" then return x.wide + 1 end return 7 end; t.say(t.a.spot) end, { key = "a" }, want = "8 | 8" },
  { "a list that a line changes, also in its place", LISTS, function(app, t) t.a = app.put("door") end, function(_, t) t.say(t.a.marks); log(t) end,
    want = "m, a | n 1 | ! line 8: This list has 1 items, so there is no number 3 to change. | n | log marks m, a, marks n, a, marks n, o, marks n" },
  { "an empty list that Tell keeps, changed in its place", "door\n  loose.1 = 5\n  print loose\n  loose.2 = 6\n  print loose\n", function(app) app.put("door") end, want = "5 | 5, 6" },
  { "what the host has isn't changed behind its back", "door\n  marks.1 = 5\n  print 1 / 0\n", function(app, t) world.marks = app.list { 1, 2 }; world.named.one = { marks = world.marks }; t.a = app.put("door", nil, "one") end,
    function(app, t) t.say(world.marks, "/", t.a.marks); local got = t.a.marks; got[1] = 9; t.say(t.a.marks) end, want = "! line 3: Nothing can be divided by 0. | 1, 2 / 5, 2 | 5, 2" },
  { "a list with a name in it is no list", "door\n  marks = nothing\n  marks.\"a\" = 5\n", function(app) app.put("door") end, logs, want = "! line 3: `marks` is always a list, and this is a 5. | log marks nothing" },
  { "one for the whole program", PULL, one(), function(_, t) world.pull = 9; log(t) end, function(_, t) t.say(world.pull); log(t) end, want = "1 | lamp 1 | log  | heavy 9 | 2 | log pull 2" },
  { "at the left edge its name is one's own", "spot = \"mine\"\nprint spot\nwhen key a\n  spot = 9999\n  print spot\ncat\n  print spot\n  spot = 3\n", false, { key = "a" }, logs, want = "mine | 0 | 9999 | log spot 3" },
  { "`it`, `each`, a name that is worked out, and all of them", "lamp\n  n = 1\nkey_of = \"spot\"\nwhen key a\n  lamp.spot = 7\n  each lamp\n    it.spot += n_of\n    print it.spot it.(key_of) it.\"spot\"\nn_of = 2\n", function(app) app.put("lamp"); app.put("lamp") end, { key = "a" }, logs, want = "9 9 9 | 9 9 9 | log spot 7, spot 7, spot 9, spot 9" },
  { "a part has its own", "lamp\n  spot = 5\n  bulb\n    spot += 1\n    print \"bulb\" spot\n    when spot > 50\n      print \"bulb far\" spot\n  when key a\n    bulb.spot = 60\n", one(), { key = "a" }, function(app, t) t.say(t.a.spot, app.parts(t.a)[1].spot) end, want = "bulb 1 | bulb far 60 | 5 60" },
  { "one that a line makes", "cat\n  spot = 4\n  when key a\n    make dog\n      spot += 20\n    print dog.spot spot\ndog\n  spot = 1\n", false, { key = "a" }, logs, want = "21 4 | log spot 4, spot 1, spot 21" },
  { "one that is gone keeps the last value", "lamp\n  spot = 5\n  bulb\n    spot = 6\n  when key a\n    remove\n", one(), function(app, t) t.bulb = app.parts(t.a)[1]; world.of[t.bulb].spot = 8 end, { key = "a" },
    function(_, t) t.say(t.a.spot, t.a.edge, t.a.marks, t.bulb.spot, t.a.Body, "/", table.concat(world.last, " ")); t.a.spot = 1; t.say(t.a.spot); log(t) end, want = "5 105 m 8 3 / 8 5 | 1 | log spot 5, spot 6" },
  { "`gone` is told what it had when lines still hold it", "door\n  my_lamp = nothing\n  when key a\n    print my_lamp.spot\n    my_lamp.spot += 1\n    print my_lamp.spot (my_lamp is nothing)\nlamp\n  spot = 5\n",
    function(app, t) t.a = app.put("lamp"); t.door = app.put("door", { my_lamp = t.a }) end, function(app, t) app.remove(t.a) end, { key = "a" }, want = "5 | 6 yes" },
  { "an app's own word, and one that is hidden", "lamp\n  spot = 5\n  nudge\n  nudge\n", one(), logs, want = "nudge 6 4 | nudge 7 5 | log spot 5, spot 6, Body 4, spot 7, Body 5" },
  { "a time stays one of its unit, and a color one of the app", "lamp\n  lasting = 2swings\n  tint = red\n  print lasting tint\n  tint = nothing\n  print tint\n", one(), logs, want = "2swings red | nothing | log lasting 2swings, tint red, tint nothing" },
  -- cards
  { "on a card, with a line and without one", "lamp\n  spot = 5\n  print spot\ndoor\n  n = 1\n  print spot n\n", function(app, t) t.a = app.put("lamp", { spot = 30 }); t.door = app.put("door", { spot = 40, pull = nil }) end, logs, want = "30 | 40 1 | log spot 40, spot 30" },
  { "a row of it, and the card is changed", "lamp\n  spot = 5\n  n = 1\n", one(nil, { spot = 30 }), function(app, t) body(t).spot = 31; show(app, t, t.a); app.change(t.a, { spot = 32 }); t.say(t.a.spot); app.change(t.a, {}); t.say(t.a.spot); log(t) end,
    want = "spot number 2 start 5 card 30 now 31; n number 3 start 1 card - now 1 | 32 | 5 | log spot 30, spot 32, spot 5" },
  { "off the card, and no line gives it: the host has what it had at first", "lamp\n  n = 1\n", one("seven", { spot = 30, wide = 9 }), function(app, t) app.change(t.a, {}); t.say(t.a.spot, t.a.wide); log(t) end, want = "7 0 | log spot 30, wide 9, spot 7, wide none" },
  { "a card that asks too much", "lamp\n  n = 1\n", function(app, t) told(t, app.put("lamp", { spot = 5000 })) end, logs, want = "nil: `spot` is always a number from 0 to 1000, and this is the number 5000. | log " },
  { "a row where `get` breaks has no value of now", "lamp\n  spot = 5\n", one(), function(app, t) world.says = function() error("no scene", 0) end; show(app, t, t.a); world.says = nil end, want = "BUG cards, setting `spot`: `get` says: no scene | spot number 2 start 5 card - now -" },
  -- another program
  { "a place that was reached stays, though the first line gives one", GIVES, one(), moves(640), but(GIVES, "print spot", "print \"new\" spot"), { key = "a" }, logs, want = "100 | <taken> | new 100 | now 640 | log spot 100" },
  { "one that a line reached too", GIVES, one(), { key = "b" }, but(GIVES, "print spot", "print \"new\" spot"), { key = "a" }, logs, want = "100 | <taken> | new 100 | now 600 | log spot 100, spot 600" },
  { "another number on the line moves it", GIVES, one(), moves(640), but(GIVES, "= 100", "= 200"), { key = "a" }, logs, want = "100 | <taken> | 200 | now 200 | log spot 100, spot 200" },
  { "the line is taken out: it has what a new thing has", GIVES, one("seven"), moves(640), but(GIVES, "spot = 100\n  ", ""), { key = "a" }, logs, want = "100 | <taken> | 7 | now 7 | log spot 100, spot 7" },
  { "and nobody is told if that is the same", "lamp\n  spot = 7\n  n = 1\n", one("seven"), "lamp\n  n = 1\n", logs, want = "<taken> | log spot 7" },
  { "worked out again when its line is taken out", "lamp\n  far = 4\n  wide = 5\n  print wide\n", one(), "lamp\n  far = 4\n  print wide\n", function(_, t) t.a.far = 6; t.say(t.a.wide); log(t) end, want = "5 | <taken> | 8 | 12 | log wide 5, wide none" },
  { "a program that is refused wrote nothing", GIVES, one(), moves(640), but(GIVES, "= 100", "= 200\n  marks = 1, 2\n  pull = 7\n  print spot marks pull / 0"), { key = "a" }, function(_, t) t.say(body(t).spot, world.pull); log(t) end,
    want = "100 | <5: Nothing can be divided by 0.> | now 640 | 640 nil | log spot 100" },
  { "nor told anybody", GIVES, one(), but(GIVES, "= 100", "= 200\n  print spot\n  spot = 300\n  marks = 1, 2\n  spot += 1\n  pull = 7"), logs, want = "100 | <taken> | 200 | 301 | log spot 100, spot 301, marks 1, 2, pull 7" },
  { "`reload` that is refused", GIVES, one("seven"), moves(640), { "reload", but(GIVES, "print spot", "pull = 3\n  print 1 / 0") }, { key = "a" }, function(_, t) t.say(body(t).spot, world.pull); log(t) end, want = "100 | <4: Nothing can be divided by 0.> | now 640 | 640 nil | log spot 100" },
  { "`reload`, and then it is told", "pull = 3\nlamp\n  spot = 5\n", one(), { "reload", "pull = 4\nprint pull\nlamp\n  spot = 6\n  print spot pull\n" }, function(_, t) t.say(t.a.spot, world.pull); log(t) end, want = "<taken> | 4 | 6 4 | 6 4 | log pull 3, spot 5, pull 4, spot 6" },
  { "the host changes it while the new lines wait", GIVES, one(), moves(640), but(GIVES, "print spot", "print spot level") .. "wait 0.5s\nlevel = 1\n", 0.1, function(_, t) t.say(t.a.spot); body(t).spot = 650 end, 1, { key = "a" }, logs, want = "100 | <taken> | 640 | 100 1 | now 650 | log spot 100" },
  { "a new line that waits first", "lamp\n  wait 0.1s\n  spot = 100\n  n = 1\n", one(), 0.2, moves(640), "lamp\n  wait 0.1s\n  spot = 100\n  n = 2\n", function(_, t) t.say(t.a.spot) end, 0.2, function(_, t) t.say(t.a.spot) end, want = "<taken> | 640 | 100" },
  { "its first lines ask what it follows, not what was reached", "lamp\n  far = 4\n  print wide\n  when key a\n    wide = 50\n  when key b\n    print wide\n", one(), { key = "a" }, "lamp\n  far = 4\n  print \"new\" wide\n  when key a\n    wide = 50\n  when key b\n    print wide\n", { key = "b" }, logs, want = "8 | <taken> | new 8 | 50 | log wide 50" },
  { "a list of things loses those that go", "door\n  n = 1\n  when key b\n    print marks\nlamp\n  n = 1\n", function(app, t) t.a = app.put("door"); t.b = app.put("lamp") end, function(app, t) t.a.marks = app.list { t.b, 5 } end, { key = "b" }, "door\n  n = 1\n  when key b\n    print marks\n", { key = "b" }, function(_, t) t.say(body(t).marks) end, want = "lamp, 5 | <taken> | 5 | 5" },
  { "also if its own lines begin anew", "door\n  n = 1\n  when key b\n    print marks\nlamp\n  n = 1\n", function(app, t) t.a = app.put("door"); t.b = app.put("lamp") end, function(app, t) t.a.marks = app.list { t.b, 5 } end, "door\n  n = 2\n  when key b\n    print marks\n", { key = "b" }, function(_, t) t.say(body(t).marks) end, want = "<taken> | 5 | 5" },
  { "one goes with its lines, and what it wrote doesn't reach a host that has thrown it away", "lamp\n  spot = 5\n", one(), "lamp\n  spot = 9\n  remove\n", function(_, t) t.say(t.a.spot); log(t) end, want = "<taken> | 9 | log spot 5" },
  { "a slip in its name, and right again: a new object with its card", GIVES, one("seven", { spot = 30 }), but(GIVES, "^lamp", "lanp"), function(_, t) t.say(t.a.spot) end, GIVES, { key = "a" }, logs, want = "30 | <taken> | 30 | <taken> | 30 | now 30 | log spot 30, spot 30" },
  { "a host that breaks when the program is taken: all else is told, and then that", GIVES, one(), function() world.breaks = true end, but(GIVES, "= 100", "= 200"), { key = "a" }, want = "100 | <taken> | BUG cards, setting `spot`: `set` says: the host is full | ! line nil: Something went wrong in `spot` itself. It isn't your mistake. | 200 | now 100" },
  { "`get` is wrong while a program is replaced: what is there stays there", GIVES, one(), moves(640), function() world.says = function() error("no scene", 0) end end, but(GIVES, "print spot", "n = 1"), function() world.says = nil end, { key = "a" }, logs, want = "100 | <taken> | now 640 | log spot 100" },
}
local WAITS = {                                                      -- may a host sleep? { a program, does it look at each step }
  { "lamp\n  when spot > 5\n    print 1\n", true }, { "lamp\n  when n > 5\n    print 1\n  n = 1\n", false }, { "lamp\n  when edge > 5\n    print 1\n", true }, { "lamp\n  when x > 5\n    print 1\n", false },
  { "lamp\n  n = 1\n  while spot > 5\n    n += 1\n", true }, { "lamp\n  n = 1\nwhen lamp.spot > 5\n  print 1\n", true }, { "lamp\n  n = 1\nwhen lamp.n > 5\n  print 1\n", false }, { "when pull > 5\n  print 1\n", true },
  { "lamp\n  teach far_off\n    give spot > 5\n  when far_off\n    print 1\n", true }, { "lamp\n  teach far_off\n    give x > 5\n  when far_off\n    print 1\n", false }, { "lamp\n  n = \"spot\"\n  when me.(n) > 5\n    print 1\n", true },
  { "lamp\n  when \"{spot}\" is \"5\"\n    print 1\n", true }, { "spot = 1\nwhen spot > 5\n  print 1\n", false }, { "lamp\n  when me.\"spot\" > 5\n    print 1\n", true }, { "lamp\n  n = 1\n  spot = 5\n  print spot\n", false },
}
-- Never said to run never, for the host may have given another value; and what no host can change is still sure
local STILL_SURE = { { "cat\n  if spot > 5\n    print 1\n  when key a\n    spot = 9\n", true }, { "cat\n  spot = 1\n  if spot > 5\n    print 1\n  when key a\n    spot = 9\n", true }, { "if pull > 5\n  print 1\nwhen key a\n  pull = 9\n", true },
  { "cat\n  if edge > 500\n    print 1\n  when key a\n    spot = 9\n    edge = 5\n", true }, { "spot = 1\nif spot > 5\n  print 1\nwhen key a\n  spot = 9\n", false } }
local function steps_of(c) return unpack(c, 4) end
local function plays(H, is, c, app_fetch)
  local out, t = {}, {}
  world = { of = {}, named = { seven = { spot = 7 } }, log = {}, last = {} }
  local options = { apps = { me }, hears = {}, patience = H.module("patience").by_clock(function() return 0 end) }
  local run = app_fetch and H.module("host").open(options, app_fetch, function(T, source) return H.make(T, source, {}) end) or H.open(me, options)
  t.run = run
  local function say(...)
    local r = { ... }
    for i = 1, select("#", ...) do r[i] = type(r[i]) == "number" and ("%.14g"):format(r[i]) or tostring(r[i]) end
    out[#out + 1] = table.concat(r, " ")
  end
  t.say = say
  local hears = run.hears
  function hears.print(text) say(text) end
  function hears.problem(line, text) say(("! line %s: %s"):format(tostring(line), text)) end
  function hears.remark(line, text) say(("? line %s: %s"):format(tostring(line), text)) end
  function hears.bug(text) say("BUG " .. text:match("^[^\n]*")) end
  if c.heard then function hears.changed() say("<changed>") end end
  if c.loud then run:send("loud") end
  if c[3] then run:send("scene", function(app) c[3](app, t) end) end
  local function begins(how, source)
    local at, ok, line, text = #out, run[how](run, source)
    table.insert(out, at + 1, ok and "<taken>" or ("<%s: %s>"):format(tostring(line), tostring(text)))
    if c.due and run:waiting() then say("due") end
  end
  local ok, line, text = run:start(c[2])
  if not ok then return is(c[1], ("line %s: %s"):format(tostring(line), text), c.want) end
  for _, s in ipairs { steps_of(c) } do
    if type(s) == "number" then run:go_to(run:reached() + s * run.SECOND)
    elseif type(s) == "function" then run:send("act", function(app) s(app, t) end); run:step()
    elseif type(s) == "string" then begins("replace", s)
    elseif s.key then run:send("down", s.key); run:send("up", s.key); run:step(); run:step()
    else begins(s[1], s[2]) end
  end
  is(c[1], table.concat(out, " | "), c.want)
end

-- ---------------------------------------------------------------- things taken away and put while an app hears `anew`
-- What it does with the one it hears of: { name, fn(app, t, no, by), whom it hears of, who is there then }. no: thing -> its number, in the order in which they
-- came. by: number -> thing. Four lamps that an app put, and each begins anew. One that is gone hears nothing, and no other is passed over for it
local LAMP = "lamp\n  n = 1\n"
local IN_ANEW = {
  { "nothing", function() end, "1 2 3 4", "1 2 3 4" },
  { "takes away each", function(app, t) app.remove(t) end, "1 2 3 4", "" },
  { "takes away each second one", function(app, t, no) if no[t] % 2 == 1 then app.remove(t) end end, "1 2 3 4", "2 4" },
  { "takes away the next", function(app, t, no, by) if by[no[t] + 1] then app.remove(by[no[t] + 1]) end end, "1 3", "1 3" },
  { "takes away the one before", function(app, t, no, by) if by[no[t] - 1] then app.remove(by[no[t] - 1]) end end, "1 2 3 4", "4" },
  { "puts one more, and that one hears it too", function(app, t, no) if no[t] == 1 then app.put("lamp") end end, "1 2 3 4 5", "1 2 3 4 5" },
  { "puts one more each time, up to 7", function(app, t, no) if no[t] < 4 then app.put("lamp") end end, "1 2 3 4 5 6 7", "1 2 3 4 5 6 7" },
  { "puts another one in its place", function(app, t) app.remove(t); app.put("lamp") end, "1 2 3 4", "5 6 7 8" },
}
local function in_anew(H, is)
  for _, kit in ipairs { 3, 4 } do for _, c in ipairs(IN_ANEW) do
    local a, no, by, heard, printed = nil, {}, {}, {}, 0
    local app = brings(kit, true, function() return true end, function(app)
      a = app
      app.on("new", function(t) if t ~= app.program() then by[#by + 1] = t; no[t] = #by end end)
      app.on("anew", function(t) heard[#heard + 1] = no[t]; c[2](app, t, no, by) end)
    end)
    local run = H.module("host").open({ apps = { me }, hears = { print = function() printed = printed + 1 end } },
      function(path) return path == me .. "/words" and app or H.file("apps/" .. path) end, function(T, source) return H.make(T, source, {}) end)
    run:start(LAMP); for _ = 1, 4 do a.put("lamp") end; run:step()
    local ok = run:replace(LAMP .. "  print n\n"); run:step()
    local there = {}
    for i, t in ipairs(a.things("lamp")) do there[i] = no[t] end
    is(("kit %d, in `anew`: %s"):format(kit, c[1]), ("%s: %s: %s: %d begin"):format(tostring(ok), table.concat(heard, " "), table.concat(there, " "), printed), ("true: %s: %s: %d begin"):format(c[3], c[4], #there))
  end end
end

-- ---------------------------------------------------------------- `new` comes first, and then `held` and `gone`
-- Two apps hear all of it, `one` and `two`. { name, the kit of both, { start = fn(app, t), new = fn(app, thing, t) }: what `one` does, what `two` hears, and what is there then }
local PAIR = "lamp\n  n = 1\n  bulb\n    n = 1\nbell\n  n = 2\n"
local function when(name, fn) local once = true; return function(app, thing, t) if once and app.text(thing) == name then once = false; fn(app, thing, t) end end end
local ordered = {}                                                   -- one, two: what that app does in its `setup`. puts: what `one` puts
local function in_pair(kit)                                          -- `two` uses `one`, so `one` hears all of it first
  return { name = "one", kit = kit, goes_on = true, saves = kit == 4 or nil, setup = function(app)
    app.puts(function(name) return ordered.puts(name) end)
    if ordered.one then ordered.one(app) end
  end }, { name = "two", kit = kit, goes_on = true, uses = { "library", me .. " one " .. kit }, setup = function(app) if ordered.two then ordered.two(app) end end }
end
local ORDER = {
  -- its bulb comes with its first lines, so not as long as it is held
  { "held at `start`", 4, { start = function(app, t) app.hold(t.a) end }, "new program|new lamp|held lamp yes|new lamp|new bulb|new bell", "bell bulb lamp lamp" },
  { "held at `start`, and let go", 4, { start = function(app, t) app.hold(t.a); app.let_go(t.a) end }, "new program|new lamp|new lamp|new bulb|new bulb|new bell", "bell bulb bulb lamp lamp" },
  { "held at `start`, and taken away", 4, { start = function(app, t) app.hold(t.a); app.remove(t.a) end }, "new program|new lamp|new bulb|new bell", "bell bulb lamp" },
  { "the program held at `start`", 4, { start = function(app) app.hold(app.program()) end }, "new program|held program yes|new lamp|new lamp|new bulb|new bulb|new bell", "bell bulb bulb lamp lamp" },
  { "held in `new`", 4, { new = when("bell", function(app, thing) app.hold(thing) end) }, "new program|new lamp|new lamp|new bulb|new bulb|new bell|held bell yes", "bell bulb bulb lamp lamp" },
  { "held in `new`, and let go", 4, { new = when("bell", function(app, thing) app.hold(thing); app.let_go(thing) end) }, "new program|new lamp|new lamp|new bulb|new bulb|new bell", "bell bulb bulb lamp lamp" },
  { "taken away in `new`", 4, { new = when("bell", function(app, thing) app.remove(thing) end) }, "new program|new lamp|new lamp|new bulb|new bulb|new bell|gone bell", "bulb bulb lamp lamp" },
  { "held and taken away in `new`", 4, { new = when("bell", function(app, thing) app.hold(thing); app.remove(thing) end) }, "new program|new lamp|new lamp|new bulb|new bulb|new bell|gone bell", "bulb bulb lamp lamp" },
  { "another one taken away in `new`", 4, { new = when("lamp", function(app, _, t) app.remove(t.b) end) }, "new program|new lamp|new bulb|new bell", "bell bulb lamp" },
  -- an older app has it as in 1.2: at once, and also of one that never came, for it may have noted what it put there
  { "taken away in `new`", 3, { new = when("bell", function(app, thing) app.remove(thing) end) }, "new program|new lamp|new lamp|new bulb|new bulb|gone bell|new bell", "bulb bulb lamp lamp" },
  { "another one taken away in `new`", 3, { new = when("lamp", function(app, _, t) app.remove(t.b) end) }, "new program|gone lamp|new lamp|new bulb|new bell", "bell bulb lamp" },
}
-- What an app gets in `gone` of another thing that goes too, and what it hears of the program that is taken
local BOTH_GO = { ["`card` of another one"] = "card", ["`change` of another one"] = "change", ["`give` to another one"] = "give" }
local function in_order(H, is)
  local function open(kit, setup)
    local heard = {}
    ordered.one = setup
    function ordered.two(app)
      for _, m in ipairs(kit == 4 and { "new", "held", "gone" } or { "new", "gone" }) do app.on(m, function(t, yes) heard[#heard + 1] = m .. " " .. app.text(t) .. (m == "held" and " " .. app.text(yes) or "") end) end
    end
    return H.fresh(7, me .. " two " .. kit, { hears = { bug = function(text) error(text, 0) end } }), heard
  end
  for _, c in ipairs(ORDER) do
    local a, t = nil, {}
    local run, heard = open(c[2], function(app)
      a = app
      function ordered.puts(name) return name == "lamp" end
      app.on("start", function() t.a, t.b = app.put("lamp"), app.put("lamp"); if c[3].start then c[3].start(app, t) end end)
      app.on("new", function(thing) if c[3].new then c[3].new(app, thing, t) end end)
    end)
    assert(run:start(PAIR)); run:step()
    local there = {}
    for i, x in ipairs(a.things()) do there[i] = a.text(x) end
    table.sort(there)
    is(("kit %d, what comes first: %s"):format(c[2], c[1]), table.concat(heard, "|") .. " / " .. table.concat(there, " "), c[4] .. " / " .. c[5])
  end
  for name, what in pairs(BOTH_GO) do for _, kit in ipairs(what == "give" and { 4 } or { 3, 4 }) do
    local said, t = {}, {}
    local run = open(kit, function(app)
      function ordered.puts() return true end
      app.on("start", function() t.lamp, t.bell = app.put("lamp"), app.put("bell") end)
      app.on("gone", function(thing) if app.text(thing) ~= "bulb" then
        local r, why = app[what](thing == t.lamp and t.bell or t.lamp, {})
        said[#said + 1] = app.text(thing) .. " " .. type(r) .. " " .. tostring(why)
      end end)
    end)
    assert(run:start(PAIR)); run:step()
    local ok, _, text = run:replace("x = 1\n")
    is(("kit %d, in `gone`: %s that goes too"):format(kit, name), tostring(ok) .. " " .. tostring(text) .. " / " .. table.concat(said, " / "),
      "true nil / lamp nil This `bell` goes too, for the program has none any more. / bell nil This `lamp` isn't there any more.")
    said = {}
    assert(run:start(PAIR)); run:step()
    -- one that stays has its rows, those of the new lines
    run:replace("lamp\n  n = 1\n  m = 2\n  bulb\n    n = 1\n")
    is(("kit %d, in `gone`: %s that stays"):format(kit, name), table.concat(said, " / "), "bell " .. (what == "card" and "table" or "boolean") .. " nil")
  end end
  ordered.one, ordered.two = nil, nil
end

-- ---------------------------------------------------------------- who writes the app
local HOPS = "many = lamp\nlamp\n  t = 1\n  teach hop v\n    print \"hop\" v\n"
local UNDER = 'lamp\n  teach hop\n    print "hop"\n  under_it\n    tell me hop\n  print "behind"\n'
local NAMED = 'lamp\n  print "I am {me}"\n  name = "Tom"\n'
local function makers(H, is)
  -- a run, and what it tells. The words are those of the suite's own app, or Luau has no program for it
  local function open(app)
    local told = {}
    local hears = { print = function(text) told[#told + 1] = text end, bug = function(text) told[#told + 1] = text:match("^[^\n]*") end, problem = function(_, text) told[#told + 1] = text end }
    local ok, run = pcall(function() return H.module("host").open({ apps = { me }, hears = hears }, function(path) return path == me .. "/words" and app or H.file("apps/" .. path) end, function(T, source) return H.make(T, source, {}) end) end)
    return run, function() local r = table.concat(told, " | "); told = {}; return r end, ok
  end
  is("kit 2", (open(brings(2))), "cards: `app.puts` came with kit 3, so it needs `kit = 3`.")
  local mine, app
  local function with(fn) mine = nil; return brings(3, true, function(name) return fn(name) end, function(a) mine = a end) end
  is("no function", (open(brings(3, true, "lamp"))), "cards: `app.puts` needs a function that says yes or no for a name.")
  local run, told = open(with(function() return true end))
  is("after `setup`", select(2, pcall(mine.puts, print)), "cards: `app.puts` belongs in `setup`: a program is read by what it says.")
  is("before there is a program", select(2, mine.put("lamp")), "There is no program yet.")
  run:start("x = 1\nlamp\n  y = 1\n"); app = mine
  is("nothing of what isn't there", select(2, app.thing("Program")), "There is no thing `Program` in this program.")
  run:stop(); is("after the end", select(2, app.put("lamp")), "The program has ended.")
  run, told = open(with(function() error("mine", 0) end))
  run:start("x = 1\nlamp\n  y = 1\n"); is("a mistake in `puts`", told(), "cards, `puts`: mine | Something went wrong in `cards` itself. It isn't your mistake.")
  -- an app that nobody asked: a card is told to who wrote it
  local bare
  local T = H.module("host").runtime({ apps = { "bare" } }, function(path) return path == "bare/words" and { name = "bare", kit = 3, setup = function(a) bare = a end } or H.file("apps/" .. path) end)
  T.run(H.program("library", "x = 1"))
  is("without `puts`", select(2, pcall(bare.card, "Program")), "a card: nothing has one here, for no app says `app.puts` in its `setup`.")
  is("and `things` needs none", #bare.things(), 0)

  -- what an app kept from an earlier `start`, and a table with a metatable of its own: for kit 1 to 3 all is as it was in Tell 1.2
  for _, kit in ipairs { 3, 4 } do
    local a
    run, told = open(brings(kit, true, function() return true end, function(app) a = app end))
    local function says(name, old, new, fn)
      local r = { pcall(fn) }
      for i = 1, 3 do r[i] = tostring(r[i]) end
      is(("kit %d, %s"):format(kit, name), table.concat(r, " / ", 2, 3), kit == 3 and old or new)
    end
    run:start(HOPS); local lamp, time = a.put("lamp"), a.time(2, "s"); local list, nothing = a.list { 1 }, a.nothing
    run:start(HOPS); told()
    local function no(name) return ("nil / `%s` can't be something of another run. It needs one of Tell's values."):format(name) end
    says("is it gone", "false / nil", "true / nil", function() return a.gone(lamp) end)
    says("`put` with a time that was kept", "lamp / nil", no "t", function() return a.put("lamp", { t = time }) end)
    says("`put` with a list", "lamp / nil", no "t", function() return a.put("lamp", { t = list }) end)
    says("`put` with `nothing`", "lamp / nil", no "t", function() return a.put("lamp", { t = nothing }) end)
    lamp = a.put("lamp"); run:step()
    says("`change` with a time that was kept", "true / nil", no "t", function() return a.change(lamp, { t = time }) end)
    says("`let` with a time that was kept", "true / nil", "nil / Value 1 for `hop` can't be something of another run. It needs one of Tell's values.", function() return a.let(lamp, "hop", time) end)
    is(("kit %d, what the word got"):format(kit), told(), kit == 3 and "hop 2s" or "")
    local NOTE = setmetatable({ name = "mine" }, { kind = "note" })
    says("a table with a metatable of its own", "true / nil", "true / nil", function() return a.change(lamp, { t = NOTE }) end)
    says("the program has no card", "nil / The program itself has no card. Change its lines.", "nil / The program itself has no card. Change its lines, or give it values with `app.give`.", function() return a.change(a.program(), {}) end)
    says("the program can't be taken away", "nil / nil", "nil / The program itself can't be taken away, only a thing in it.", function() return a.remove(a.program()) end)
    if kit == 3 then run:start(HOPS); lamp = a.put("lamp"); run:step() end      -- in an older one it is gone then, as it was
    says("all of a kind", "app.change: it needs a thing of the program. / nil", "app.change: it needs a thing of the program. This is every `lamp` there is: go through them with `app.items`. / nil", function() return a.change(a.program().many, {}) end)
    run:start(UNDER); a.put("lamp"); run:step()
    is(("kit %d, `tell me hop` under a word that opens lines"):format(kit), told(), kit == 3 and "Only things can be told something, and this is lamp." or "hop | behind")
    run:start(NAMED); a.put("lamp"); run:step()
    is(("kit %d, a thing whose `name` comes later"):format(kit), told(), kit == 3 and "`name` has no value yet. If it may be missing, begin with `name = nothing`." or "I am lamp")
  end

  -- it says something else for the next program: who came alone goes, and who was put stays
  local yes = false
  run, told = open(with(function() return yes end))
  run:start(COUNT); run:step(); is("one comes by itself", told(), "1 | 1"); yes = true
  run:replace((COUNT:gsub("now", "NOW"))); is("it goes, for now the app puts them", told() .. " " .. #mine.things("lamp"), "0 0")
  mine.put("lamp", { n = 5 }); run:step(); yes = false
  run:replace(COUNT); run:step(); is("what was put stays", told() .. " " .. #mine.things("lamp"), "5 | 1 1")
end

local function facts_of(H, source) return H.verdict(H.compiler.compile(source, H.vocabulary(me))) == "no mistake" end
local function main(H)
  local function is(name, got, want) H.check("cards: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  rows(H, is)
  for _, list in ipairs { CASES, IN_HOST } do for _, c in ipairs(list) do H.try("cards: " .. c[1], function() plays(H, is, c) end) end end
  for i, c in ipairs(WAITS) do H.try("cards: may the host sleep, " .. i, function()
    world = { of = {}, named = {}, log = {}, last = {} }
    local run = H.open(me)
    run:send("scene", function(app) if c[1]:find("lamp") then app.put("lamp") end end)
    assert(run:start(c[1])); run:step()
    is("does it look at each step: " .. c[1], run:waiting() ~= nil, c[2])
    local _, f = H.compiler.compile(c[1], H.vocabulary(me)); is("and the compiler says so: " .. c[1], f.outside, c[2])
  end) end
  for _, c in ipairs(STILL_SURE) do is("`if` that looks once: " .. c[1], facts_of(H, c[1]), c[2]) end
  H.try("cards: who writes the app", function() makers(H, is) end)
  H.try("cards: in `anew`", function() in_anew(H, is) end)
  H.try("cards: what comes first", function() in_order(H, is) end)
  -- an app that doesn't go along with `replace`: all but that is the same
  local plain = brings(3, nil)
  local function fetch(path) return path == me .. "/words" and plain or H.file("apps/" .. path) end
  for _, list in ipairs { CASES, IN_HOST } do for _, c in ipairs(list) do
    local replaces = false
    for _, s in ipairs { steps_of(c) } do replaces = replaces or type(s) == "string" end
    if not replaces then H.try("cards: nothing goes on, " .. c[1], function() plays(H, function(_, got, want) is("nothing goes on, " .. c[1], got, want) end, c, fetch) end) end
  end end
end
local small = {}
for name, list in pairs { case = CASES, ["in the host"] = IN_HOST } do for i, c in ipairs(list) do
  local as = name .. " " .. i
  small[as] = c[2]
  for k, s in ipairs { steps_of(c) } do if type(s) == "string" then small[as .. ", " .. k] = s elseif type(s) == "table" and s[2] then small[as .. ", " .. k] = s[2] end end
end end
for i, c in ipairs(WAITS) do small["sleeps " .. i] = c[1] end
small.xy = "x = 1\nlamp\n  y = 1\n"
small.hops, small.under, small.named = HOPS, UNDER, NAMED
small.lamp, small.lamp_new = LAMP, LAMP .. "  print n\n"
local pair = { pair = PAIR, x = "x = 1\n", lamp = "lamp\n  n = 1\n  m = 2\n  bulb\n    n = 1\n" }
local apps = {}
for _, kit in ipairs { 3, 4 } do apps["one " .. kit], apps["two " .. kit] = in_pair(kit) end
return { app = brings(3, true), apps = apps, small = { [me] = small, library = { x = "x = 1" }, [me .. " two 3"] = pair, [me .. " two 4"] = pair }, main = main }
