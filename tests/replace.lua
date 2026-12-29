-- run:replace: what nobody changed goes on, what somebody reached stays, and a wrong program changes nothing. Small programs, each with what is
-- printed and when, worked out by hand. `<taken>` or `<line: text>` stands where the second one came. Every program of the repo: tests/replace_all.lua
local me = "tests/replace"
local unpack = table.unpack or unpack
-- An app that counts in three ways, one that knows of replacing and one that doesn't. kit, goes_on: as it says
local function brings(kit, goes_on)
  return { name = "replace", kit = kit, goes_on = goes_on, uses = { "library", "keys" }, setup = function(app)
    local count, kept, started = 0, goes_on and app.memory() or {}, 0
    kept.count, kept.deep = 0, { list = {}, weak = setmetatable({}, { __mode = "k" }) }
    local function say(...) app.tell("print", table.concat({ ... }, " ")) end
    app.on("start", function() started = started + 1 end)
    app.word { name = "strike", help = "Counts.", run = function(thing)
      count, kept.count = count + 1, kept.count + 1
      kept.deep.list[#kept.deep.list + 1] = kept.count
      kept.deep.weak[thing] = (kept.deep.weak[thing] or 0) + 1
      say("strike", kept.count, #kept.deep.list, kept.deep.weak[thing])
    end }
    app.word { name = "own_count", help = "The one in a local.", gives = "number", run = function() return count end }
    app.word { name = "bring", help = "Brings a thing.", example = "bring cat", takes = { { "what", "new thing" } }, run = function(thing, what) return app.new(what, thing) end }
    app.word { name = "drop", help = "Takes itself away.", run = function(thing) app.remove(thing) end }
    app.word { name = "where", help = "Where its text stands.", example = 'where "a"', takes = { { "what", "text" } }, takes_time = true, run = function()
      local p = app.place("what"); say("where", p and p.line or "-", p and p.from or "-"); app.wait(app.time(0.5, "s")) end }
    app.word { name = "both", help = "Two for one line.", example = "both", run = function(thing) say("given", tostring(app.given(thing, "loud"))) end }
    app.word { name = "tagged", help = "Did anybody give it?", run = function(thing) say("tagged", tostring(app.given(thing, "tags"))) end }
    app.setting { name = "loud", kind = "number", start = 1, help = "How loud." }
    app.setting { name = "tags", kind = "list", start = app.list { "a" }, help = "Some texts." }
    app.setting { name = "far", kind = "number", start = 0, moves_along = true, help = "How far away." }
    app.setting { name = "farther", kind = "number", follows = { "far" }, start = function(t) return t.far + 1 end, help = "One more." }
    app.on("new", function(new) if app.outer(new) then new.far = app.outer(new).far + 10 end end)
    app.event { name = "arrive", run = function() for _, t in ipairs(app.things()) do if app.text(t) == "nest" then app.new(t.egg, t) end end end }
    app.event { name = "mood", takes = { { "what", "text" } }, lasts = true, run = function(what) kept.mood = what end }
    app.word { name = "mood", help = "The last one.", gives = "text", run = function() return kept.mood or "none" end }
    app.tells { name = "asks_for", takes = { { "what", "text" } } }
    app.word { name = "loudly", help = "Says what it hears.", run = function() kept.loudly = true end }
    if kit < 3 then app.tells { name = "replaced", takes = { { "what", "text" } } } end
    if not goes_on then return end
    local function name(t) return t == app.program() and "the program" or app.text(t) end
    app.on("anew", function(t) if kept.loudly then say("anew", name(t)) end end)
    app.on("gone", function(t) if kept.loudly then say("gone", name(t)) end end)
    app.on("replaced", function() if kept.loudly then say("replaced", kept.count) end end)
  end }
end

-- { what, app, the first program, the second (a text to put `from` in the first by, or all of it), seconds before, after, what is told }
local function but(source, ...)
  local pairs_of = { ... }
  for i = 1, #pairs_of, 2 do
    local n
    source, n = source:gsub(pairs_of[i], pairs_of[i + 1])
    assert(n > 0, pairs_of[i])
  end
  return source
end
local COUNT = 'score = 0\nshown = 0\nwhen shown > 5\n  print "never"\ncat\n  n = 0\n  every 1s\n    n += 1\n    score += 1\n    print "cat" n score\n'
local BAG = 'bag = nothing\nbag += "apple"\nbag += "pear"\ncat\n  wait 1s\n  bag += "sword"\n  every 1s\n    print bag\n'
local COINS = 'coin\n  hits = 0\n  make spark\nspark\n  size = 1\nrepeat 3\n  make coin\nwhen key a\n  print "a" coin.count spark.count\n'
local X = 'coin\n  x = 600\n  color = yellow\n  wait 1s\n  x = 100\n  every 1s\n    print "{x} {color}"\n'
local CAR = 'car\n  x = 100\n  wheel\n    turns = 0\n    every 1s\n      turns += 1\n      print "wheel" turns x\n  every 1s\n    x += 10\n    print "car" x\n'
local OFF = 'cat\n  n = 0\n  every 1s\n    n += 1\n    print "cat" n\ndog\n  every 1s\n    print "dog"\n'
local HOLDS = 'best = nothing\ncat\n  wait 1s\n  each coin\n    best = it\n    wait 2s\n    print "still" it.worth\ncoin\n  worth = 5\nwhen key a\n  print "best" best.worth\n'
local LATE = 'wait 1s\nlevel = 2\nwhen key a\n  print "a"\ncat\n  wait 1100ms\n  level += 5\n  repeat\n    wait 1s\n    print "cat" level\n'
local TOLD = 'wait 0s\ntell simon flash 1\nsimon\n  n = 0\n  teach flash k\n    n += k\n    print "flash" n\n'
local SLIP = 'cat\n  n = 2\n  repeat\n    wait 1s\n    n -= 1\n    if n < 0\n      print 1 / 0\n'
local TRUE = 'score = 0\nspeed = 1\nwhen score > 1\n  speed += 1\n  make boss\n  print "speed" speed boss.count\nboss\n  size = 9\ncoin\n  repeat 2\n    wait 1s\n    score += 1\n'
local LOOP = 'n = 0\nrepeat while n < 5\n  n += 1\n  make dot\nprint "dots" dot.count\ndot\n  size = 1\nwhen key a\n  n = 2\nwhen key b\n  print "n" n\n'
local MOOD = 'mood = 1\ncat\n  wait 1s\n  print "cat"\n  when mood > 5\n    print "high"\n'
local LIST = 'bag = "a", "b"\ncat\n  bag.1 = "z"\n  every 1s\n    print bag\n'
local NAME = 'coin\n  wait 3s\n  name = "gold"\n  shown = 1\n  print shown\ncat\n  print coin.name\n'
local EVENT = 'cat\n  when key a\n    print "old"\n'
local TICKS = 'cat\n  every 1s\n    print "cat"\n'
local NEST = 'nest\n  egg = duck\n  repeat 2\n    bring duck\nduck\n  size = 1\nwhen key a\n  print "ducks" duck.count\n'
local PARTS = 'house\n  far = 5\n  door\n    n = 0\n    every 1s\n      far += 1\n      print "door" far farther\n  every 1s\n    far += 100\n'
local HALL = 'house\n  far = 5\n  door\n    far = 50\n    when key a\n      print "far" far\n  every 1s\n    far += 100\n'
local FIVE = 'mood = 1\ncat\n  when mood is 5\n    print "five"\n    print 1 / 0\n'
local LONG = 'n = 0\nrepeat 20000\n  n += 1\nprint "n" n\n'
local GIVEN = 'n = 1\ncat\n  if n < 5\n    hp = 3\n  size = 1\n  if size > 5\n    print size\nevery 0.4s\n  if n < 50\n    print cat.hp\n    wait 9s\n'
local HOUSE = 'wait 1s\nlevel = 2\nhouse\n  print "house" level\n  door\n    print "door"\n'
local SIMON = 'best = nothing\nsimon\n  n = 0\n  m = 1\n  teach flash\n    n += 1\ncat\n  each simon\n    best = it\n  repeat\n    wait 1s\n    tell best flash\n    print "flash" best.n "m" best.m\n'
local SIMON_THEN = 'best = nothing\nwait 5s\nmore = 1\nsimon\n  n = 0\n  m = 2\n  if best is 5\n    print more\n  teach flash\n    n += 1\ncat\n  each simon\n    best = it\n  repeat\n    wait 1s\n    tell best flash\n    print "flash" best.n "m" best.m\n'
local GIVES_IT = 'best = nothing\nsimon\n  n = 0\ncat\n  each simon\n    best = it\n  repeat\n    wait 1s\n    best.n = 5\n    print "n" best.n\n'
local WHEEL = 'car\n  wheel\n    m = 1\n  every 1s\n    print "wheel" wheel.m\n'
local NAMED = 'coin\n  name = "gold"\n'
local IT_NAME = 'coin\n  wait 3s\n  name = "gold"\n  shown = 1\n  print shown\ncat\n  each coin\n    print it.name\n'
local DONE = 'n = 0\ndone = no\nrepeat while not done\n  n += 1\n  if n > 5\n    done = yes\nprint "dots" n\nwhen key a\n  n = 2\nwhen key b\n  print n done\n'
local STOP = 'n = 0\nrepeat\n  n += 1\n  if n is 5\n    stop\nprint "end" n\nwhen key a\n  n = 9\nwhen key b\n  print n\n'
local MODE = 'mode = "menu"\nif mode is "menu"\n  title = "hello"\n  print "menu"\nprint "x"\nwhen key a\n  mode = "play"\n  title = "go"\nwhen key b\n  print mode title\n'
local TRIES = 'tries = 0\nif tries < 3\n  lives = 5\nprint "go" lives\nwhen key a\n  tries = 9\n  lives = 2\nwhen key b\n  print tries lives\n'
local FOES = 'foes = nothing\nrepeat 3\n  make foe\n    foes += me\nprint "x"\nfoe\n  hp = 1\nwhen key a\n  foes -= foes.1\nwhen key b\n  print foes.count foe.count\n  each foes\n    it.hp += 1\n  each foe\n    print it.hp\n'
local PRICES = 'prices = nothing\nprices."all" = nothing\nrepeat 2\n  make foe\n    prices."all" += me\n    prices."one" = me\nprint "x"\nfoe\n  hp = 1\nwhen key a\n  prices."two" = 7\nwhen key b\n  print prices."all".count foe.count prices."one".hp prices."two"\n'
local BASKET = 'basket = nothing\nmake foe\nprint "x"\nfoe\n  hp = 1\nwhen key a\n  each foe\n    basket += it\n  basket += "sword"\nwhen key b\n  print basket foe.count\n'
local NEST_OF = 'foes = nothing\nnest\n  size = 1\n  repeat 3\n    make foe\n      foes += me\nfoe\n  hp = 1\nwhen key a\n  foes += "stone"\nwhen key b\n  print foes foe.count\n'
local SPEED = 'far = 0\nspeed = 5\nrepeat while far < 20\n  far += speed\nprint "x"\nwhen key a\n  speed = 0\nwhen key b\n  print far speed\n'
local WORDS = 'n = 0\nstop_at = 0\nteach fall k\n  if k > stop_at\n    n += 1\n    fall (k - 1)\nfall 5\nprint "x"\nwhen key a\n  stop_at = -1000000\nwhen key b\n  print n\n'
local ROW = 'row = 0\nrepeat 3\n  make coin\n    x = row * 100\n  row += 1\nprint "x"\ncoin\n  size = 1\nwhen key b\n  each coin\n    print it.x\n'
local WALK = 'cat\n  x = 0\n  repeat while x is not 50\n    x += 10\n  print "at" x\n  when key a\n    x = 75\n  when key b\n    print x\n'
local BORN = 'cat\n  repeat while x is not 500\n    x += 10\n  print "at" x\n  when key a\n    x = 505\n  when key b\n    print x\n'
local RESET = 'score = 0\nteach reset\n  score = 0\nprint "x" score\nwhen key a\n  score = 7\nwhen key b\n  print score\n  reset\n  print score\n'
local SUM = 'score = 0\nscore += 10\nprint "x"\nwhen key a\n  score += 5\nwhen key b\n  print score\n'
local CLOCK = 't = 0\nrepeat\n  t += 1\n  print t\n  wait 1s\n'
local HERS = 'cat\n  lives = 9\n  lives -= 1\n  print "x"\n  wait 9s\n  lives += 1\n  when lives < 5\n    print "low"\n  when key a\n    lives = 2\n'
local GRID = 'grid = nothing\nrepeat 3\n  row = nothing\n  repeat 3\n    make tile\n      row += me\n  grid += row\nwhen key a\n  grid.1.2 = nothing\nwhen key b\n  print grid.count tile.count\ntile\n  hp = 1\n'
local TEAMS = 'teams = nothing\neach ("red", "blue") name\n  team = name, 0\n  make foe\n    team += me\n    owner = name\n  teams += team\nwhen key a\n  teams = teams.2, teams.1\nwhen key b\n  each teams t\n    print t.1 "has" t.3.owner\nfoe\n  hp = 1\n  owner = "none"\n'
local LAMP = 'lamp\n  size = 40\n  repeat\n    wait 1s\n    color = red\n    print "red" color\n    wait 1s\n    color = green\nwhen key b\n  print "seen" lamp.color\n'
local PLACED = 'teach place\n  x = 100\ncoin\n  color = yellow\n  place\n  print "x" x\n  when key a\n    x = 777\n  when key b\n    print "b" x\n'
local CASES = {
  -- what goes on, and what begins anew
  { "itself", "games", COUNT, COUNT, 2.5, 2, "cat 1 1 | cat 2 2 | <taken> | cat 3 3 | cat 4 4" },
  { "a note, empty lines and spaces", "games", COUNT, { "cat\n", "-- up\n\ncat  -- here\n\n" }, 2.5, 2, "cat 1 1 | cat 2 2 | <taken> | cat 3 3 | cat 4 4" },
  { "a line is wrong", "games", COUNT, { "$", "prnt 5\n" }, 2.5, 1, "cat 1 1 | cat 2 2 | <11: There is no word `prnt`. Did you mean `print`?> | cat 3 3" },
  { "turned off", "games", OFF, { "\ndog", "\n-dog" }, 1.5, 2, "cat 1 | dog | <taken> | cat 2 | cat 3" },
  { "turned on", "games", but(OFF, "\ndog", "\n-dog"), OFF, 1.5, 2, "cat 1 | <taken> | cat 2 | dog | cat 3" },
  { "taken out, and back again", "games", OFF, { "dog.*", "" }, 1.5, 1.2, "cat 1 | dog | <taken> | cat 2 | <taken> | cat 3 | dog", back = true },
  { "a taught word is another one", "library", 'teach hop\n  print "hop"\ncat\n  every 1s\n    hop\n', { '"hop"', '"HOP"' }, 1.5, 1, "hop | <taken> | HOP" },
  { "in the middle of a taught word", "library", 'teach walk\n  repeat 3\n    wait 1s\n    print "old"\n  print 1 / 0\ncat\n  walk\n', { '"old"', '"new"' }, 1.5, 3, "old | <taken> | old | old | ! line 7: Nothing can be divided by 0." },

  -- what stays
  { "the left edge changes, the score stays", "games", COUNT, { "never", "nie" }, 2.5, 1, "cat 1 1 | cat 2 2 | <taken> | cat 3 3" },
  { "another score counts", "games", COUNT, { "score = 0", "score = 10" }, 2.5, 1, "cat 1 1 | cat 2 2 | <taken> | cat 3 11" },
  { "the thing changes, its value stays", "games", COUNT, { '"cat"', '"CAT"' }, 2.5, 1.2, "cat 1 1 | cat 2 2 | <taken> | CAT 3 3" },
  { "a list isn't filled twice", "games", BAG, { "^", 'k = 3\nprint "left" k\n' }, 2.5, 1, "apple, pear, sword | apple, pear, sword | <taken> | left 3 | apple, pear, sword" },
  { "a list, and the left edge prints it", "games", BAG, { "cat\n", 'print "left" bag\ncat\n' }, 2.5, 1, "apple, pear, sword | apple, pear, sword | <taken> | left apple, pear | apple, pear, sword" },
  { "a line that fills it is another", "games", BAG, { "pear", "plum" }, 2.5, 1, "apple, pear, sword | apple, pear, sword | <taken> | apple, plum" },
  { "a clock goes on", "games", 't = 0\nprint "go"\nrepeat\n  wait 1s\n  t += 1\n  print t\n', { '"go"', '"GO"' }, 2.5, 1.2, "go | 1 | 2 | <taken> | GO | 3" },
  { "what is filled after a wait is filled once more", "games", 'bag = nothing\nwait 1s\nbag += "apple"\nprint bag\n', { "print bag", 'print "bag" bag' }, 1.5, 1.2, "apple | <taken> | bag apple, apple" },
  { "in the middle of filling it, the first ones come twice", "games", 'bag = nothing\nwait 1s\nbag += "apple"\nwait 5s\nbag += "pear"\nprint "x" bag\n', { '"x"', '"y"' }, 2.5, 7, "<taken> | y apple, apple, pear" },
  { "in the middle of a row, the next one stands where the counter had got to", "games", 'row = 0\nrepeat 3\n  make coin\n    x = row * 100\n  row += 1\n  wait 1s\nprint "x"\ncoin\n  size = 1\nwhen key b\n  each coin\n    print it.x\n', { '"x"', '"y"' }, 1.5, 4, "<taken> | y | 0 | 200 | 300", after = "b" },
  { "a loop at the beginning counts with it", "games", LOOP, { '"dots"', '"DOTS"' }, 0.5, 0.5, "dots 5 | <taken> | DOTS 5 | n 2", before = "a", after = "b" },
  { "a loop that another name ends", "games", DONE, { '"dots"', '"DOTS"' }, 0.5, 0.5, "dots 6 | <taken> | DOTS 6 | 2 yes", before = "a", after = "b" },
  { "and nobody changed anything", "games", DONE, { '"dots"', '"DOTS"' }, 0.5, 0.5, "dots 6 | <taken> | DOTS 6 | 6 yes", after = "b" },
  -- such a loop takes a step for each round, so from the second one on it goes by what was reached. 9 is past 5 already, and with `is` it never stops
  { "a loop with a `stop`", "games", but(STOP, "is 5", "> 4"), { '"end"', '"END"' }, 0.5, 0.5, "end 5 | <taken> | END 10 | 10", before = "a", after = "b" },
  { "and nobody changed anything there", "games", but(STOP, "is 5", "> 4"), { '"end"', '"END"' }, 0.5, 0.5, "end 5 | <taken> | END 6 | 6", after = "b" },
  { "and one that was over and asks with `is` goes on past it", "games", STOP, { '"end"', '"END"' }, 0.5, 0.5, "end 5 | <taken> | 35", after = "b" },
  { "but in the middle of it, it comes to its end", "games", but(STOP, "is 5", "is 40"), { '"end"', '"END"' }, 0.5, 0.5, "<taken> | END 40 | 40", after = "b" },
  { "a loop goes by what was reached: it ends", "games", SPEED, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 20 0", before = "a", after = "b" },
  { "a word that does itself ends", "games", WORDS, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 5", before = "a", after = "b" },
  { "a thing's loop, and it was put elsewhere", "games", WALK, { '"at"', '"AT"' }, 0.5, 0.5, "at 50 | <taken> | AT 50 | 75", before = "a", after = "b" },
  { "and one that counts from where every thing begins", "games", BORN, { '"at"', '"AT"' }, 0.5, 0.5, "at 500 | <taken> | AT 500 | 505", before = "a", after = "b" },
  { "a setting that is worked out from another", me, 'cat\n  repeat 2\n    farther += 1\n  print "x" farther\nwhen key a\n  each cat\n    it.farther = 9\n', { "x", "y" }, 0.5, 0.5, "x 3 | <taken> | y 3", before = "a" },
  { "and one that was made at another place", "games", 'cat\n  x = 100\n  y = 100\n  make coin\ncoin\n  repeat while x is not 150\n    x += 10\n  print "at" x\n  when key a\n    x = 105\n  when key b\n    print x\n', { '"at"', '"AT"' }, 0.5, 0.5, "at 150 | <taken> | AT 150 | 105", before = "a", after = "b" },
  { "a value under an `if` that isn't so any more", "games", MODE, { '"x"', '"y"' }, 0.5, 0.5, "menu | x | <taken> | menu | y | play go", before = "a", after = "b" },
  { "and it is asked for in the lines", "games", TRIES, { '"go"', '"GO"' }, 0.5, 0.5, "go 5 | <taken> | GO 5 | 9 2", before = "a", after = "b" },
  { "a list of things that are made again", "games", FOES, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 3 3 | 2 | 2 | 2", before = "a", after = "b" },
  { "in values with a name, and in a list in them: they begin anew", "games", PRICES, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 2 2 1 nothing", before = "a", after = "b" },
  { "a list keeps what is no thing that went", "games", BASKET, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | sword 1", before = "a", after = "b" },
  { "a list of one that goes on, and another makes the things in it", "games", NEST_OF, { "size = 1", "size = 2" }, 0.5, 0.5, "<taken> | stone, foe, foe, foe 3", before = "a", after = "b" },
  { "things placed by a counter stand where they stood", "games", ROW, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 0 | 100 | 200", after = "b" },
  { "a word that isn't done changes nothing for the lines", "games", RESET, { '"x"', '"y"' }, 0.5, 0.5, "x 0 | <taken> | y 0 | 7 | 0", before = "a", after = "b" },
  { "a sum that begins with two lines", "games", SUM, { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | <taken> | x | 20", before = "a", after = "b", back = true, between = "a" },
  { "a clock that counts before it waits", "library", CLOCK, { "^", "m = 1\n" }, 2.5, 1.2, "1 | 2 | 3 | <taken> | 1 | 4" },
  { "twice in a row", "library", CLOCK, { "^", "m = 1\n" }, 2.5, 1.2, "1 | 2 | 3 | <taken> | 1 | <taken> | 1 | 4", back = true },
  { "a `when` of its own begins before the value is worked out", "games", HERS, { '"x"', '"y"' }, 0.5, 0.5, "x | low | <taken> | y | low", before = "a" },
  { "a `when` that is true does its lines again", "games", TRUE, { '"speed"', '"SPEED"' }, 2.5, 1, "speed 2 1 | <taken> | SPEED 3 1" },
  { "a place that was reached", "games", X, { "yellow", "red" }, 2.5, 2, "100 yellow | 100 yellow | <taken> | 100 red" },
  { "another first place", "games", X, { "600", "500" }, 2.5, 0.5, "100 yellow | 100 yellow | <taken> | at 500", look = "x" },
  { "no first place any more", "games", X, { "  x = 600\n", "" }, 2.5, 0.5, "100 yellow | 100 yellow | <taken> | at 380", look = "x" },
  { "the kind isn't a thing of it", "games", 'mine = lamp\nlamp\n  b = 3\npen\n  repeat 2\n    make lamp\ncat\n  wait 1s\n  each lamp\n    mine = it\nwhen key a\n  print "a"\nwhen key b\n  print mine.b\n', { '"a"', '"A"' }, 1.5, 0.5, "<taken> | 3", after = "b" },
  { "nobody changed a list with a thing in it: it is as at a start", "games", 'bag = nothing\nmake coin\n  bag += me\nbag += "apple"\nprint "x"\ncoin\n  size = 1\nwhen key b\n  print bag\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | coin, apple", after = "b" },
  -- things deeper in it: nobody can say which new one belongs where, so it is what the first lines give (third review)
  { "lists in a list with things begin anew", "games", 'rows = nothing\nrepeat 2\n  row = nothing\n  make coin\n    row += me\n  row += "end"\n  rows += row\nprint "x"\ncoin\n  size = 1\nwhen key a\n  rows += "stone"\nwhen key b\n  print rows\n', { '"x"', '"y"' },
    0.5, 0.5, "x | <taken> | y | (coin, end), (coin, end)", before = "a", after = "b" },
  { "also if somebody emptied it", "games", 'rows = nothing\nrepeat 2\n  make coin\n    rows += (me, 5)\nprint "x"\ncoin\n  size = 1\nwhen key a\n  rows = nothing\nwhen key b\n  print rows\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | (coin, 5), (coin, 5)", before = "a", after = "b" },
  { "lists in a list without things stay", "games", 'rows = (1, 2), (3, 4)\nmake coin\nprint "x"\ncoin\n  size = 1\nwhen key a\n  rows += "stone"\nwhen key b\n  print rows\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | (1, 2), (3, 4), stone", before = "a", after = "b" },
  { "a grid of tiles", "games", GRID, { "$", "more = 1\nwhen more > 5\n  more = 2\n" }, 0.5, 0.5, "<taken> | 3 9 | <taken> | 3 9", before = "a", after = "b", back = true, between = "b" },
  { "teams that changed places", "games", TEAMS, { "$", "more = 1\nwhen more > 5\n  more = 2\n" }, 0.5, 0.5, "<taken> | red has red | blue has blue", before = "a", after = "b" },
  { "a lamp that changes its color", "games", LAMP, { "40", "50" }, 2.5, 1.5, "red red | <taken> | red red | seen red", after = "b" },
  { "a place that comes after a wait, and another by it", "games", 'coin\n  wait 1s\n  x += 10\n  y = x\n  print "x" x y\n  when key a\n    x = 100\n    y = 7\n', { '"x"', '"y"' }, 1.5, 1.5, "x 390 390 | <taken> | y 110 110", before = "a" },
  { "a value that is first given after a wait is given again", "library", 'wait 1s\nmode = "menu"\nprint "x" mode\nwait 1s\nif mode is "menu"\n  mode = "play"\nprint mode\n', { '"x"', '"y"' }, 2.5, 2.2, "x menu | play | <taken> | y menu | play" },
  { "a word at the left edge gives a place, and is another", "games", PLACED, { "x = 100", "x = 200", "yellow", "red" }, 0.5, 0.5, "x 100 | <taken> | x 200 | b 200", before = "a", after = "b" },
  { "and is the same", "games", PLACED, { "yellow", "red" }, 0.5, 0.5, "x 100 | <taken> | x 100 | b 777", before = "a", after = "b" },
  { "and is told to somebody else", "games", (PLACED:gsub("  place\n", "  x = 50 * 2\n  tell pen place\n") .. "pen\n  size = 5\n"), { "x = 100", "x = 200", "yellow", "red" }, 0.5, 0.5, "x 100 | <taken> | x 100 | b 777", before = "a", after = "b" },
  { "one that was emptied gets the new ones", "games", 'foes = nothing\nrepeat 2\n  make foe\n    foes += me\nprint "x"\nfoe\n  hp = 1\nwhen key a\n  foes = nothing\nwhen key b\n  print foes\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | foe, foe", before = "a", after = "b" },
  { "one thing by its name is the new one", "games", 'best = nothing\nmake foe\n  best = me\nprint "x"\nfoe\n  hp = 1\nwhen key a\n  best.hp = 5\nwhen key b\n  print best.hp foe.count\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | 1 1", before = "a", after = "b" },
  { "one that goes on and was taken out isn't put in again", "games", 'cats = nothing\neach cat\n  cats += it\nprint "x"\ncat\n  size = 1\nwhen key a\n  cats = "none"\nwhen key b\n  print cats\n', { '"x"', '"y"' }, 0.5, 0.5, "x | <taken> | y | none", before = "a", after = "b" },
  { "a step that comes after a wait isn't lost", "games", 'cat\n  repeat\n    wait 1s\n    x += 10\n    print "x" x\n', { '"x"', '"y"' }, 2.5, 2.2, "x 390 | x 400 | <taken> | y 410 | y 420" },
  { "a value is asked for after the wait, before these lines give it again", "library", 'when level is 9\n  print "nine"\nn = 0\nevery 1s\n  n += 1\n  if n is 1\n    level = 9\nwait 2s\nprint "x" level\nlevel = 5\nwait 9s\n', { '"x"', '"y"' }, 2.5, 2.2, "nine | x 9 | <taken> | y 5" },
  { "a value that a word gives", "library", 'teach set\n  n = 0\nset\nrepeat while n is not 5\n  n += 1\nprint "x" n\nif n > 9\n  n = 1\ncat\n  wait 1s\n  n += 2\n  wait 2s\n  print n\n', { '"x"', '"y"' }, 1.5, 2, "x 5 | <taken> | y 5 | 7" },
  { "a list changed in place", "games", LIST, { "$", 'dog\n  size = 1\nprint "x"\n' }, 1.5, 1, "z, b | <taken> | x | z, b" },

  -- lines have made it
  { "three coins stay three", "games", COINS, { '"a"', '"b"' }, 1, 0.5, "a 3 3 | <taken> | b 3 3", before = "a", after = "a" },
  { "another coin, and what it made", "games", COINS, { "hits = 0", "hits = 1" }, 1, 0.5, "a 3 3 | <taken> | a 3 3", before = "a", after = "a" },
  { "only the sparks", "games", COINS, { "size = 1", "size = 2" }, 1, 0.5, "a 3 3 | <taken> | a 3 3", before = "a", after = "a" },
  { "what an event brought stays", me, NEST, { "repeat 2", "repeat 1" }, 0.5, 0.5, "ducks 3 | <taken> | ducks 2", before = "a", after = "a", event = "arrive" },
  { "one that an event brought stays when only a line brings the others now", me, 'nest\n  egg = duck\nduck\n  size = 1\nwhen key a\n  print "ducks" duck.count\n', { "$", "when key b\n  bring duck\n" }, 0.5, 0.5,
    "ducks 2 | <taken> | ducks 1", before = "a", after = "a", event = "arrive" },
  { "made by a rule", "games", 'every 1s\n  make spark\nspark\n  wait 9s\n  remove\nwhen key a\n  print "s" spark.count\n', { '"s"', '"S"' }, 3.5, 1.2, "<taken> | S 1", after = "a" },
  { "made by a part of a thing that goes", "games", 'pen\n  n = 1\n  make house\n  print n\nhouse\n  door\n    make bug\n    wait 9s\nbug\n  size = 1\nwhen key a\n  print "bugs" bug.count\n', { "n = 1", "n = 2" }, 0.5, 0.5,
    "1 | bugs 1 | <taken> | 2 | bugs 1", before = "a", after = "a" },
  { "a coin that was there is brought by a line now", "games", "coin\n  size = 1\nwhen key a\n  print coin.count\n", { "$", "when key b\n  make coin\n" }, 0.5, 0.5, "1 | <taken> | 0", before = "a", after = "a" },
  { "and the other way round", "games", "coin\n  size = 1\nrepeat 2\n  make coin\nwhen key a\n  print coin.count\n", { "repeat 2\n  make coin\n", "" }, 0.5, 0.5, "2 | <taken> | 1", before = "a", after = "a" },

  -- a value that comes only after a wait
  { "others change it meanwhile, and then it is given again", "library", 'wait 1s\nlevel = 2\nprint "a"\ncat\n  every 1s\n    level += 1\n    print level\n', { '"a"', '"b"' }, 3.5, 1.7, "a | 3 | 4 | <taken> | 5 | b | 3" },
  { "its own `when` waits for it again", "library", 'wait 1s\nlevel = 2\nprint "a"\nwhen level > 1\n  print "high"\n', { '"a"', '"b"' }, 1.5, 1.2, "a | high | <taken> | b | high" },
  { "a place that comes after a wait", "games", 'coin\n  wait 1s\n  x = 600\n  when key a\n    x = 100\n  when key b\n    print "b"\n', { '"b"', '"B"' }, 1.5, 1.5, "<taken> | at 600", before = "a", look = "x" },
  { "it isn't given again, and its lines are over", "library", GIVEN, { "n = 1", "n = 9", "size = 1", "size = 2" }, 0.5, 1, "3 | <taken> | ! line 10: `cat.hp` has no value yet. If it may be missing, begin with `hp = nothing` in `cat`." },
  { "or go on, but can't give it any more", "library", GIVEN .. "\n", { "n = 1", "n = 9", "size = 1", "size = 2\n  wait 9s" }, 0.5, 1, "3 | <taken> | ! line 11: `cat.hp` has no value yet. If it may be missing, begin with `hp = nothing` in `cat`." },

  -- parts
  { "a part that moved, and its outer one since then", "games", 'car\n  x = 100\n  wheel\n    print "a"\n    wait 0.5s\n    x += 3\n  every 1s\n    x += 10\n    print x wheel.x\n', { '"a"', '"b"' }, 1.7, 1.5, "a | 110 113 | <taken> | b | 120 123 | 130 136" },
  { "the car changes, its wheel goes on", "games", CAR, { '"car"', '"CAR"' }, 2.5, 1.2, "car 110 | wheel 1 110 | car 120 | wheel 2 120 | <taken> | wheel 3 120 | CAR 130" },
  { "the wheel changes", "games", CAR, { '"wheel"', '"WHEEL"' }, 2.5, 1.2, "car 110 | wheel 1 110 | car 120 | wheel 2 120 | <taken> | car 130 | WHEEL 3 130" },
  { "a new part", "games", CAR, { "$", '  lamp\n    print "lamp" x\n' }, 2.5, 1, "car 110 | wheel 1 110 | car 120 | wheel 2 120 | <taken> | lamp 120 | car 130 | wheel 3 130" },
  { "a part is taken out", "games", CAR, { "  wheel.-(  every 1s\n    x)", "  every 1s\n    x" }, 2.5, 1, "car 110 | wheel 1 110 | car 120 | wheel 2 120 | <taken> | car 130" },
  { "a part stands where its outer thing is", me, PARTS, { '"door"', '"DOOR"' }, 2.5, 1.2, "door 116 117 | door 217 218 | <taken> | DOOR 318 319" },
  { "a part goes back to where it was put", me, HALL, { "    far = 50\n", "" }, 1.5, 0.2, "far 150 | <taken> | far 115", before = "a", after = "a" },

  { "a part waits with its outer thing", "library", HOUSE, { "level = 2", "level = 2\nmore = 3", '"house" level', '"HOUSE" more', '"door"', '"DOOR"' }, 1.5, 1.2, "house 2 | door | <taken> | HOUSE 3 | DOOR" },

  -- who holds it, who waits for it. SIMON begins anew only when `more` is given, but for one who tells or asks him
  { "it is told by who holds it", "library", SIMON, SIMON_THEN, 1.5, 1.1, "flash 1 m 1 | <taken> | flash 2 m 2" },
  { "a part is asked for", "library", WHEEL, { "m = 1", "m = 2\n    if m > 5\n      print more", "^", "wait 5s\nmore = 1\n" }, 1.5, 1.1, "wheel 1 | <taken> | wheel 2" },
  { "it is asked for a value by who holds it", "library", but(SIMON, "tell best flash", "x = 1"), but(SIMON_THEN, "tell best flash", "x = 1"), 1.5, 1.1, "flash 0 m 1 | <taken> | flash 0 m 2" },
  { "it is given a value by who holds it", "library", GIVES_IT, { "n = 0", "n = 1\n  m = more", "^", "wait 5s\nmore = 1\n" }, 1.5, 1.1, "n 5 | <taken> | ! line 6: `more` has no value yet. If it may be missing, begin with `more = nothing`. | n 5" },
  { "a coin waits, and somebody is in the middle of waiting for its name", "library", IT_NAME, { "^", "wait 1s\nmore = 2\n", "shown = 1", "shown = more" }, 1.5, 4.2, "<taken> | 2 | gold" },
  { "a coin waits, and so does who waits for its name", "library", NAME, { "^", "wait 1s\nmore = 2\n", "shown = 1", "shown = more" }, 1.5, 4.2, "<taken> | 2 | gold" },
  { "a new dog asks for its name", "library", NAMED, { "^", "wait 1s\nmore = 2\n", '"gold"\n', '"silver"\n  shown = more\n  print shown\n', "$", "dog\n  print \"dog\" coin.name\n" }, 0.5, 1.2, "<taken> | 2 | dog silver" },
  { "a taught word that is gone isn't done any more", "library", 'cat\n  size = 1\n  teach hop\n    print "cat" size\ndog\n  teach hop\n    print "dog"\nevery 1s\n  tell everyone hop\n', { "  teach hop\n    print \"cat\" size\n", "  print size\n" }, 1.5, 1,
    "cat 1 | dog | <taken> | 1 | dog" },
  { "a value and an `it` hold a thing that begins anew", "games", HOLDS, { "worth = 5", "worth = 6" }, 1.5, 2, "best 5 | <taken> | still 6 | best 6", before = "a", after = "a" },
  { "no hole for the others", "games", LATE, { '"a"', '"b"' }, 2.5, 3, "<taken> | cat 7 | cat 2 | cat 2" },
  { "the cat asks for a value that comes later", "games", LATE, { "level = 2\n", "level = 2\nmore = 7\n", "print \"cat\" level", 'print "cat" more' }, 2.5, 3.5, "<taken> | cat 7" },
  { "told at once, and it begins anew too", "games", TOLD, { "k\n    n", "k\n    m = 1\n    n", "0s", "0ms" }, 0.5, 0.5, "flash 1 | <taken> | flash 2" },
  { "the coin begins anew while somebody waits for its name", "games", NAME, { "shown = 1", "shown = 2" }, 1.5, 4, "<taken> | 2 | gold" },
  { "a question waits", "library", 'name = ask "who"\nprint "hello" name\ncat\n  n = 0\n  every 1s\n    n += 1\n    print n\n', { "print n\n", "print n * 10\n" }, 1.5, 1.2, "ask who | 1 | <taken> | answered | hello Bob | 20", answer = "Bob" },
  { "a question that nobody asks any more", "library", 'x = ask "old"\nprint x\n', 'x = ask "new"\nprint x\n', 0.5, 0.5, "ask old | <taken> | answered | ask new | answered | Bob", answer = "Bob" },
  { "a key that was pressed before", "games", EVENT, { "old", "new" }, 0.5, 0.5, "<taken> | new", now = "a" },
  { "where a text stands", me, 'cat\n  repeat\n    where "a"\n', { "^", "\n\n" }, 0.8, 0.5, "where 3 12 | where 3 12 | <taken> | where 5 12" },

  -- what is wrong only shows in the first moment
  { "a value that is 0 by now, in the lines that give it", "games", 'level = 3\ncat\n  wait 1s\n  level -= 3\n', { "cat\n", "print 10 / level\ncat\n" }, 2, 1, "<taken> | 3.33333333333" },
  { "and in a new thing", "games", 'level = 3\ncat\n  wait 1s\n  level -= 3\n', { "$", "dog\n  print 10 / level\n" }, 2, 1, "<6: Nothing can be divided by 0.>" },
  { "one that isn't 0 any more, in the lines that give it", "games", 'count = 0\nsum = 0\ncat\n  repeat 4\n    count += 1\n    sum += 10\n', { "cat\n", 'print "mean" (sum / count)\ncat\n' }, 0.5, 0.5, "<3: Nothing can be divided by 0.>" },
  { "and in a new thing", "games", 'count = 0\nsum = 0\ncat\n  repeat 4\n    count += 1\n    sum += 10\n', { "$", 'dog\n  print "mean" (sum / count)\n' }, 0.5, 0.5, "<taken> | mean 10" },
  { "at the left edge", "games", COUNT, { "$", "print 5 / 0\n" }, 2.5, 1, "cat 1 1 | cat 2 2 | <11: Nothing can be divided by 0.> | cat 3 3" },
  { "in a thing", "games", COUNT, { "  n = 0\n", "  n = 0\n  print 5 / n\n" }, 0.5, 1, "<7: Nothing can be divided by 0.> | cat 1 1" },
  { "in a `when` that is true at once", "games", MOOD, { "$", "when mood is 1\n  print 1 / 0\n" }, 1.5, 1, "cat | <8: Nothing can be divided by 0.>" },
  { "in a `try` it is none", "games", MOOD, { "$", 'try\n  print 1 / 0\nelse\n  print "saved"\n' }, 1.5, 1, "cat | <taken> | saved" },
  { "it breaks the test of one that goes on", "games", MOOD, { "mood = 1", 'mood = "x"' }, 1.5, 1, 'cat | <5: Can\'t compare the text "x" with the number 5 using `>`.>' },
  { "what is told to a thing first", "games", LIST, { "$", 'bag.2 = "q"\nbag += "w"\nprint 1 / 0\n' }, 1.5, 1, "z, b | <8: Nothing can be divided by 0.> | z, b" },
  { "a `when` goes round in circles", "library", TICKS, { "^", "n = 0\nwhen n is 0\n  n = 1\nwhen n is 1\n  n = 0\n" }, 1.5, 1, "cat | <4: This `when` happens again and again and no time goes by. Put a `wait` in it.> | cat" },
  { "a mistake that the old one told already", "library", 'cat\n  x = 1 / 0\n', { "1 / 0", "2 / 0" }, 0.5, 0.5, "! line 2: Nothing can be divided by 0. | <2: Nothing can be divided by 0.>" },
  { "a `when` of one that goes on is only asked, and does its lines at its next moment", "library", FIVE, { "mood = 1", "mood = 5" }, 0.5, 0.5, "<taken> | five | ! line 5: Nothing can be divided by 0." },
  { "what is due at this very moment stays due", "library", TICKS, { "^", "x = 1 / 0\n" }, 1, 0.5, "<1: Nothing can be divided by 0.> | cat" },
  { "and is done once if it is taken", "library", TICKS, { "^", "x = 1\n" }, 1, 0.5, "<taken> | cat" },
  { "a mistake of one that goes on is none of the new one", "library", but(MOOD, "mood = 1", 'mood = "x"'), { "$", 'print "fine"\n' }, 1.5, 0.5, '! line 5: Can\'t compare the text "x" with the number 5 using `>`. | cat | <taken> | fine' },
  { "a long calculation is told later", "library", TICKS, { "^", 'n = 0\nrepeat 20000\n  n += 1\nprint n\nprint 1 / 0\n' }, 1.5, 1, "cat | <taken> | 20000 | ! line 5: Nothing can be divided by 0. | cat", slow = true },
  { "one that never waits goes on beside the rest", "library", TICKS, { "^", "n = 0\nrepeat\n  n += 1\n" }, 1.5, 1, "cat | <taken> | cat" },

  { "what uses a value of a long calculation waits for its end", "library", TICKS, { "^", 'n = 0\nrepeat 20000\n  n += 1\ndog\n  print "dog" n\n' }, 1.5, 1, "cat | <taken> | dog 20000 | cat", slow = true },
  { "in the middle of a long calculation: it begins again", "library", LONG, { '"n"', '"N"' }, 0.1, 1, "<taken> | N 20000", slow = true },
  { "a thing that brought another without an end is put right", "games", 'make cat\ncat\n  make cat\n', "x = 1\nmake cat\ncat\n  size = 1\n  print \"fine\"\n", 0.1, 0.1,
    "! line 3: Each new `cat` brought another, more than 150 deep, so no more of them come. For many of them, use `repeat` or `every`. | <taken> | fine" },

  -- the line of a mistake
  { "the text moved", "games", SLIP, { "^", "k = 1\n\n" }, 1.5, 2, "<taken> | ! line 9: Nothing can be divided by 0." },
  { "it moved around it", "games", "dog\n  size = 1\n" .. SLIP, { "size = 1\n", "size = 1\n  y = 2\n\n" }, 1.5, 2, "<taken> | ! line 11: Nothing can be divided by 0." },
}

-- { what, a program, what is pressed before a new one comes, what that tells from then on, the new one (else "Z" is "ZZ"), what is pressed then }.
-- What a person expects of each, written down on 2026-12-25 by the second review
local AS_AT_A_START = {
  { "loop by a value from a reached one",'speed = 5\ngap = speed * 2\nx = 0\nrepeat while x < 100\n  x += gap\nprint "Z" x\nwhen key a\n  speed = 0',"a","ZZ 100" },
  { "taught word in the loop",'speed = 5\nx = 0\nteach onward\n  x += speed\nrepeat while x < 100\n  onward\nprint "Z" x\nwhen key a\n  speed = 0',"a","ZZ 100" },
  { "stop",'speed = 5\nx = 0\nrepeat\n  x += speed\n  if x > 100\n    stop\nprint "Z" x\nwhen key a\n  speed = 0',"a","ZZ 105" },
  { "goal",'n = 0\ngoal = 5\nrepeat\n  n += 1\n  if n is goal\n    stop\nprint "Z" n\nwhen key a\n  goal = 0',"a","" },
  { "flag",'n = 0\ndone = no\nrepeat while not done\n  n += 1\n  if n > 5\n    done = yes\nprint "Z" n\nwhen key a\n  n = 2\nwhen key b\n  print n',"a","ZZ 6 2",nil,"b" },
  { "list after a wait",'foes = nothing\nprint "Z"\nwait 0.2s\nrepeat 3\n  make foe\n    foes += me\nwhen key v\n  print foes\nfoe\n  hp = 1',"","ZZ foe, foe, foe",nil,"v" },
  { "coin in a bag, then a sword",'bag = "apple", "pear"\nmake coin\n  bag += me\nprint "Z"\nwhen key a\n  bag += "sword"\nwhen key b\n  print bag\ncoin\n  size = 5',"a","ZZ apple, pear, sword, coin",nil,"b" },
  { "apple pear sword",'bag = nothing\nbag += "apple"\nbag += "pear"\nprint "Z"\nwhen key a\n  bag += "sword"\nwhen key b\n  print bag',"a","ZZ apple, pear, sword",nil,"b" },
  { "title under an if",'mode = "menu"\nif mode is "menu"\n  title = "hello"\nwhen key a\n  mode = "play"\n  title = "go"\nwhen key b\n  print mode title\nprint "Z"',"a","ZZ play go",nil,"b" },
  { "lives under an if",'tries = 0\nif tries < 3\n  lives = 5\nprint "Z" lives\nwhen key a\n  tries = 9\n  lives = 1\nwhen key b\n  print tries lives',"a","ZZ 5 9 1",nil,"b" },
  { "coins by a counter",'i = 0\nrepeat 3\n  make coin\n    x = i * 100\n  i += 1\nprint "Z"\nwhen key a\n  i = 50\nwhen key b\n  each coin\n    print it.x\n  print i\ncoin\n  size = 5',"a","ZZ 0 100 200 50",nil,"b" },
  { "read a list that got shorter",'notes = "c", "e", "g"\ni = 0\nrepeat 3\n  i += 1\n  print notes.(i)\nprint "Z"\nwhen key a\n  notes -= "c"\nwhen key b\n  print notes',"a","c e g ZZ e, g",nil,"b" },
  { "section stays",'section = "intro"\nwhen key a\n  section = "drop"\nwhen key b\n  print section\nprint "Z"',"a","ZZ drop",nil,"b" },
  { "gap follows speed",'speed = 120\ngap = 60 / speed\nwhen key b\n  print gap\nprint "Z"',"","Z 1",'speed = 60\ngap = 60 / speed\nwhen key b\n  print gap\nprint "Z"',"b" },
  { "a thing's own",'cat\n  x = 100\n  hits = 0\n  print "Z"\n  when key a\n    hits += 1\n    x += 50\n  when key b\n    print hits x',"aa","ZZ 2 200",nil,"b" },
  { "score line edited",'score = 0\nwhen key a\n  score += 1\nwhen key b\n  print score',"aa","10",'score = 10\nwhen key a\n  score += 1\nwhen key b\n  print score',"b" },
}
-- nothing after `goal`: written down was `ZZ 5`. From its second round on the loop goes by the `goal = 0` that was reached (KIT.md), so it goes on
local function other_z(c) return c[5] or (c[2]:gsub('"Z"', '"ZZ"')) end

local function second(c) return type(c[4]) == "string" and c[4] or but(c[3], unpack(c[4])) end
-- a run, a function that gives what it told since, and one that replaces its program and notes how that went
local function open(H, app, options)
  local out = {}
  local run, T, hears = H.fresh(7, app, options)
  local function note(text) out[#out + 1] = text end
  function hears.problem(line, text) note(("! line %s: %s"):format(tostring(line), text)) end
  function hears.print(text) note(text) end
  function hears.ask(text) note("ask " .. text) end
  function hears.answered() note("answered") end
  local function replace(source)
    local at, ok, line, text = #out, run:replace(source)
    table.insert(out, at + 1, ok and "<taken>" or ("<%s: %s>"):format(tostring(line), tostring(text)))
    return ok
  end
  return run, function() local r = table.concat(out, " | "); out = {}; return r end, replace, T
end
local function on(run, seconds) run:go_to(run:reached() + seconds * run.SECOND) end
local function tap(run, key) run:send("down", key); run:send("up", key); run:step(); run:step() end
local function plays(H, is)
  for _, c in ipairs(CASES) do H.try("replace: " .. c[1], function()
    local run, said, replace, T = open(H, c[2], c.slow and { patience = H.module("patience").by_rounds(1000, 1e6) })
    local ok, line, why = run:start(c[3])
    if not ok then error(("line %d: %s"):format(line, why), 0) end
    on(run, c[5])
    if c.event then run:send(c.event); run:step() end
    if c.before then tap(run, c.before) end
    if c.now then run:send("down", c.now) end
    replace(second(c))
    if c.back then on(run, 1); if c.between then tap(run, c.between) end; replace(c[3]) end
    if c.answer then run:send("answer", c.answer) end
    on(run, c[6])
    if c.after then tap(run, c.after) end
    local got = said() .. (c.look and " | at " .. T.text(T.kinds.coin.all[1][c.look]) or "")
    is(c[1], got, c[7])
  end) end
  for _, c in ipairs(AS_AT_A_START) do H.try("replace: as at a start, " .. c[1], function()
    local run, said, replace = open(H, "games")
    assert(run:start(c[2])); on(run, 1)
    for key in c[3]:gmatch("%S") do tap(run, key) end
    replace(other_z(c)); on(run, 2)
    for key in (c[6] or ""):gmatch("%S") do tap(run, key) end
    is("as at a start, " .. c[1], said():match("<taken>[ |]*(.*)$"):gsub(" | ", " "), c[4])
  end) end
end


-- ---------------------------------------------------------------- the moment itself
local P = {
  steps = 'n = 0\nm = 0\nwhile yes\n  n += 1\nrepeat\n  m += 1\nwhen key a\n  print n m',
  steps_after = 'cat\n  n = 0\n  m = 0\n  while yes\n    n += 1\n  when key a\n    print n m\n  repeat\n    m += 1',
  counts = 'strike\nstrike\ncat\n  strike\nwhen key a\n  strike\nprint own_count',
  counts_then = 'strike\nstrike\ncat\n  strike\nwhen key a\n  strike\nprint "own" own_count',
  counts_breaks = 'strike\ncat\n  strike\n  strike\nprint own_count\nx = 1 / 0',
  hears = 'loudly\ncat\n  size = 1\ndog\n  size = 1\nbird\n  size = 1\nrepeat 2\n  bring egg\negg\n  drop\nworm\n  size = 1',
  hears_then = 'loudly\nprint "first"\ncat\n  size = 2\ndog\n  size = 1\nworm\n  size = 1',
  mood = 'print mood\ncat\n  size = 1', mood_then = 'print "now" mood\ncat\n  size = 1',
  dice = 'x = 1\ncat\n  every 1s\n    print (random 1000)', dice_breaks = 'x = 1\nprint (random 1000)\nx = 1 / 0\ncat\n  every 1s\n    print (random 1000)',
  sorts = 'n = 5\ncat\n  y = 5', sorts_breaks = 'n = 5\ncat\n  y = 5\nn = 10 / 2\ncat.y = 10 / 2\nprint 1 / 0',
  files = 'print "a"\nwrite "a.txt" "b"\nx = 1 / 0',
  snake = 'make bug\nbug\n  wait 0.1s\n  make bug\n  remove', quick = 'x = 1\nwhen x is 1\n  print "quick"', quick_then = 'x = 1\ny = 1\nwhen x is y\n  print "quick"',
  given = 'cat\n  loud = 5\n  both\nwhen key a\n  each cat\n    it.loud = 7', given_then = 'cat\n  loud = 5\n  both\n  print loud\nwhen key a\n  each cat\n    it.loud = 7',
  tagged = 'cat\n  tagged\nwhen key a\n  tell cat tagged', tagged_then = 'cat\n  tagged\n  size = 1\nwhen key a\n  tell cat tagged',
  tags = 'cat\n  tags += "b"\n  when key a\n    tags += "c"\n  when key b\n    print tags',
  tags_then = 'cat\n  tags += "b"\n  print tags\n  when key a\n    tags += "c"\n  when key b\n    print tags',
  tags_other = 'cat\n  tags += "d"\n  when key a\n    tags += "c"\n  when key b\n    print tags',
  -- the gate of the lamp holds until `level` is given; meanwhile somebody asks for it
  waits = 'cat\n  every 1s\n    print "cat"', waits_then = 'wait 1s\nlevel = 5\ncat\n  every 1s\n    print "cat"\n  lamp\n    print "lamp" level',
  waits_again = 'wait 1s\nlevel = 5\ncat\n  every 1s\n    print "cat"\n  lamp\n    print "lamp" level level',
  hops = 'dog\n  teach hop\n    print "dog"\nevery 0.4s\n  tell everyone hop\n  wait 9s', hops_not = 'cat\n  teach hop\n    print "dog?"\nn = 1\nwhen n > 5\n  print n',
  hops_other = 'cat\n  teach hop\n    print "cat"\ndog\n  size = 1\nevery 0.4s\n  tell everyone hop\n  wait 9s',
  level = 'wait 1s\nlevel = 2\nwhen key a\n  level = 9', level_then = 'wait 1s\nlevel = 3\nwhen key a\n  level = 9',
  level_again = 'wait 1s\nlevel = 3\nprint "level" level\nwhen key a\n  level = 9',
  cut = 'n = 0\nevery 1s / 7\n  n += 1\n  print "every" n (random 100)\nwhen key a\n  print "a" n\ncat\n  m = 0\n  while yes\n    m += 1\n  every 1s / 3\n    print "cat" m',
  cut_then = 'teach far\n  i = 0\n  repeat 9000\n    i += 1\n  give i\nn = 0\nevery 1s / 7\n  n += 1\n  print "every" n (random 100)\nwhen key a\n  print "b" n\nprint "far" (far)\ncat\n  m = 0\n  while yes\n    m += 1\n  every 1s / 3\n    print "cat" m\ndog\n  wait 0.31s\n  print "dog" (random 100)',
  many = 'repeat 3\n  bring coin\ncoin\n  n = 0\n  when key a\n    n += 1\n  when key b\n    print n', many_then = 'repeat 3\n  bring coin\ncoin\n  n = 0\n  when key a\n    n += 1\n  when key b\n    print "n" n',
  big = 'row = numbers 1 1000\nbag = nothing\nrepeat 1001\n  bag += row\nprint bag.count',
  big_then = 'row = numbers 1 1000\nbag = nothing\nrepeat 1001\n  bag += row\nprint "rows" bag.count',
  in_place = 'bag = 1, 2, 3\nbag.1 = 9\nwhen key a\n  bag.1 = 8\nwhen key b\n  print bag',
  in_place_then = 'bag = 1, 2, 3\nbag.1 = 9\nprint bag\nwhen key a\n  bag.1 = 8\nwhen key b\n  print bag',
}
for i = 1, 3 do P["moved" .. i] = ("\n"):rep(i * i) .. SLIP end
local USES = 'use "tools"\ncat\n  every 1s\n    print "cat" (double 4)\n'
local WITH = { USES, USES .. "-- again\n",
  { ["tools.tell"] = 'teach double n\n  give n * 2\nhelper\n  h = 0\n  every 1s\n    h += 1\n    print "helper" h\n    if h > 3\n      print 1 / 0\n' },
  { ["tools.tell"] = '-- one more\nteach double n\n  give n * 3\nhelper\n  h = 0\n  every 1s\n    h += 1\n    print "helper" h\n    if h > 3\n      print 1 / 0\n' } }
local function moments(H, is)
  -- just before a step, just on it, and a flick after: each of them goes round once in each step from then on, never without an end
  for _, more in ipairs { -2, -1, 0, 1, 2 } do for _, name in ipairs { "steps", "steps_after" } do
    local run, said, replace = open(H, "games")
    run:start(name == "steps" and "x = 1" or P.steps)
    run:go_to(10 * 11760000 + more)
    replace(P[name])
    run:go_to(20 * 11760000 + 5); run:send("down", "a"); run:go_to(21 * 11760000 + 5)
    local n, m = said():match("^<taken> | (%d+) (%d+)$")
    n, m = tonumber(n), tonumber(m)
    -- the first look is at once, and then steps 11 to 20 or 10 to 20, and the 21st may be before the key or behind it
    H.check(("replace: a step, %d flicks away, %s"):format(more, name), n and n >= 11 and n <= 13 and m >= 11 and m <= 13, tostring(n) .. " " .. tostring(m))
  end end
  local run, said, replace = open(H, "games")
  run:start(SLIP); on(run, 0.5)
  for i = 1, 3 do replace(P["moved" .. i]); on(run, 0.5) end
  on(run, 1.5); is("the line, moved three times", said(), "<taken> | <taken> | <taken> | ! line 16: Nothing can be divided by 0.")

  -- made ready, and both files have one name: whose line is it? Here both could be meant
  local ready = {}
  run, said, replace = open(H, "games")
  for i = 1, 2 do ready[i] = H.ready("games", P["moved" .. i]) end
  run:start(ready[1]); on(run, 0.5); replace(ready[2]); on(run, 3)
  local got = said()
  H.check("replace: one name for two", got == "<taken> | ! line nil: Nothing can be divided by 0." or got == "<taken> | ! line 11: Nothing can be divided by 0.", got)

  run, said, replace = open(H, "library")
  run:start(H.ready("library", WITH[1], WITH[3])); on(run, 1.5); replace(H.ready("library", WITH[2], WITH[4])); on(run, 3)
  got = said():gsub("line nil", "line 1"):gsub("In `tools`, line %d+: ", "")
  is("a file that is used", got, "helper 1 | cat 8 | <taken> | helper 2 | cat 12 | helper 3 | cat 12 | helper 4 | ! line 1: Nothing can be divided by 0. | cat 12")

  -- a thing that brings the next one and goes, again and again: who made whom is no longer than it has to be
  local _, T
  run, _, _, T = open(H, "games"); run:start(P.snake); on(run, 3)
  local n, bug = 0, T.kinds.bug.all[1]
  while bug and bug.Since.maker do n, bug = n + 1, bug.Since.maker end
  H.check("replace: no chain of makers", n > 0 and n <= 3, n)
  -- a thousand programs, and no time goes by
  run, said, replace = open(H, "library"); run:start(TICKS); on(run, 0.5)
  local two = { H.ready("library", P.quick), H.ready("library", P.quick_then) }
  for i = 1, 1100 do run:replace(two[i % 2 + 1]) end
  on(run, 0.2); is("a thousand in one moment", select(2, said():gsub("quick", "")) .. said(), "1100")

  -- however a host cuts time, the same comes out: replaced between two steps, just on one, and while a long calculation goes on
  local STEP, SAMPLE, random, what_was = 11760000, H.module("moment").SECOND / 48000, nil, nil
  local function begin()
    random = H.seeded(5)
    local r, what = open(H, "games", { patience = H.module("patience").by_rounds(5000, 200000), chance = function(...) return random(...) end })
    r.hears.print = function(text) what_was[#what_was + 1] = ("%.0f %s"):format(r:reached(), text) end
    what_was = {}
    r:start(P.cut)
    return r, function() return table.concat(what_was, "\n") .. what() end
  end
  local function key(send) send("down", "a"); send("up", "a") end
  local function save(name) return function(r) assert(r:replace(P[name])) end end
  local events = { { 700 * SAMPLE, key }, { 9000 * SAMPLE, stop = save "cut_then" }, { 9001 * SAMPLE, key }, { 31 * STEP, key }, { 40 * STEP, stop = save "cut" }, { 41 * STEP + 1, stop = save "cut_then" }, { 100123 * SAMPLE, key } }
  local seen = H.module("tests/time").every_way(H, "programs in the place of others", begin, events, 4 * H.module("moment").SECOND)
  H.check("replace: enough happens in these", select(2, seen:gsub("\n", "")) > 30 and seen:find("far 9000", 1, true) ~= nil, seen:sub(1, 600))

  local function chance() local n = 0; return function() n = n + 1; return n end end
  run, said, replace = open(H, "library", { chance = chance() })
  run:start(P.dice); on(run, 1.5); replace(P.dice_breaks); on(run, 1)
  is("chance that a refused one asked for is used up", said(), "1 | <3: Nothing can be divided by 0.> | 3")
  local wrote = {}
  run, said, replace = open(H, "library", { files = { write = function(name, text) wrote[#wrote + 1] = name .. " " .. text; return true end, read = function() end } })
  run:start("x = 1"); replace(P.files); is("and a file stays written, and nothing is said", said() .. table.concat(wrote), "<3: Nothing can be divided by 0.>a.txt b")
end

-- ---------------------------------------------------------------- values, again
local function values(H, is)
  local function both(name, first, then_, keys, want)
    local run, said, replace = open(H, me)
    local ok, line, why = run:start(P[first])
    if not ok then error(("line %d: %s"):format(line, why), 0) end
    for key in keys:gmatch("%S+") do if key == "replace" then replace(P[then_]) else tap(run, key) end end
    is(name, said(), want)
  end
  both("a setting is for its lines what they give", "given", "given_then", "a replace", "given true | <taken> | given true | 5")
  both("a list that nobody gave isn't given", "tagged", "tagged_then", "a replace a", "tagged false | tagged false | <taken> | tagged false | tagged false")
  both("a list setting isn't filled twice", "tags", "tags_then", "a replace b", "<taken> | a, b | a, b, c")
  both("and is as it was at first if its line is another", "tags", "tags_other", "a replace b", "<taken> | a, d")
  both("twice in a row", "tags", "tags_then", "a replace a replace b", "<taken> | a, b | <taken> | a, b, c, c")
  both("each copy has its own", "many", "many_then", "a a replace b", "<taken> | n 2 | n 2 | n 2")
  both("a list whose first lines change it in its place", "in_place", "in_place_then", "a replace b", "<taken> | 9, 2, 3 | 8, 2, 3")
  both("a list with a million items is too big for a copy, and that is no mistake", "big", "big_then", "replace", "1001 | <taken> | rows 1001")
  -- the second one changes the line of a value, and the third comes before that line had its turn
  local run, said, replace = open(H, "games")
  run:start(P.level); on(run, 1.5); tap(run, "a"); replace(P.level_then); on(run, 0.5); replace(P.level_again); on(run, 1.2)
  is("two changes, and the value comes after them", said(), "<taken> | <taken> | level 3")
  run, said, replace = open(H, "library")
  run:start(P.waits); on(run, 1.5); replace(P.waits_then); on(run, 1.2)
  is("a new part waits for what it needs", said(), "cat | <taken> | cat | lamp 5")
  run:start(P.waits); on(run, 0.5); replace(P.waits_then); on(run, 0.5); replace(P.waits_again); on(run, 1.2)
  is("and is changed while it waits", said(), "<taken> | <taken> | cat | lamp 5 5 | cat")
  run:start(P.hops); on(run, 0.5); replace(P.hops_not); on(run, 1); replace(P.hops_other); on(run, 1)
  is("a thing that comes back has forgotten its old words", said(), "dog | <taken> | <taken> | cat | cat")
  -- 5 and 5.0 are equal, and what is shown of them is the same. On a Lua with one sort of number there is nothing to see
  local sort = math.type or function() return "integer" end
  run, said, replace = open(H, "library")
  run:start(P.sorts); replace(P.sorts_breaks)
  local cat = run.T.things[2]
  is("a refused one leaves each number of the sort it was", ("%s: n %s %s, y %s %s"):format(said(), run.T.main.n, sort(run.T.main.n), cat.y, sort(cat.y)),
    "<6: Nothing can be divided by 0.>: n 5 integer, y 5 integer")
end

-- ---------------------------------------------------------------- apps
local function other(H, app, hears)                                  -- a run with that one in the place of the suite's own
  return H.module("host").open({ apps = { me }, hears = hears }, function(path) return path == me .. "/words" and app or H.file("apps/" .. path) end,
    function(T, source) return H.make(T, source, {}) end)
end
local function apps(H, is)
  local run, said, replace = open(H, me)
  run:start(P.counts); tap(run, "a"); is("it counts", said(), "strike 1 1 1 | strike 2 2 2 | 2 | strike 3 3 1 | strike 4 4 3")
  replace(P.counts_breaks); tap(run, "a"); is("refused: its memory is as it was, and a local isn't", said(), "<6: Nothing can be divided by 0.> | strike 5 5 4")
  replace(P.counts_then); is("taken: it goes on", said(), "<taken> | strike 6 6 5 | strike 7 7 6 | own 10")

  run, said, replace = open(H, me)
  run.hears.replaced = function() run.hears.print("(replaced)") end
  run.hears.begins = function() run.hears.print("(begins)") end
  run:start(P.hears); is("one goes", said(), "(begins) | gone egg | gone egg")
  replace(P.hears_then)
  is("what it hears", said(), "<taken> | (replaced) | replaced 0 | gone bird | anew the program | anew cat | first")

  run, said, replace = open(H, me)
  run:start(P.mood); run:send("mood", "calm"); run:step(); replace(P.mood_then); is("what lasts is still so", said(), "none | <taken> | now calm")
  run:start(P.mood); is("and for one that begins", said(), "calm")

  -- one that knows nothing of it: all begins anew, as with `reload`
  for _, kit in ipairs { 1, 2, 3 } do
    local out = {}
    local function note(what) return function(...) out[#out + 1] = what .. table.concat({ ... }, " ") end end
    local old = other(H, brings(kit), { print = note "", begins = note "(begins)", replaced = note "(its own)", problem = note "! " })
    local function told() local r = table.concat(out, " | "); out = {}; return r end
    old:start(P.counts); old:step(); is("kit " .. kit .. ", it starts", told(), "(begins) | strike 1 1 1 | strike 2 2 2 | 2 | strike 3 3 1")
    local ok, line, text = old:replace(P.counts_breaks); tap(old, "a")
    is("kit " .. kit .. ", a wrong one changes nothing", ("%s %s %s / %s"):format(tostring(ok), tostring(line), tostring(text), told()), "nil 6 Nothing can be divided by 0. / strike 4 4 3")
    ok = old:replace(P.counts); is("kit " .. kit .. ", a right one begins anew", tostring(ok) .. " " .. told(), "true (begins) | strike 1 1 1 | strike 2 2 2 | 2 | strike 3 3 1")
  end
  local fine, why = pcall(other, H, brings(2, true), {})
  is("`goes_on` needs kit 3", tostring(fine) .. " " .. tostring(why), "false replace: `goes_on` came with kit 3, so it needs `kit = 3`.")
end

-- ---------------------------------------------------------------- the host
local function host(H, is)
  local run, said, replace, T = open(H, "library")
  replace(TICKS); on(run, 1.5); is("there is none yet, so it begins", said(), "<taken> | cat")
  run:stop(); replace(TICKS); on(run, 1.5); is("and after `stop`", said(), "<taken> | cat")
  H.check("replace: that is another runtime", run.T ~= T, "it is the same")
  T = run.T; replace(TICKS); H.check("replace: and else it is the same", run.T == T, "it is another one"); said()
  local bad
  run.hears.print = function() local fine, why = pcall(run.replace, run, TICKS); bad = tostring(fine) .. " " .. tostring(why):gsub("^.-:%d+: ", "") end
  on(run, 1.5); is("in the middle of something", bad, "false `replace` can't be done while the program is in the middle of something.")

  local told = {}
  local sound = H.open("sound", { hears = { sound = function() told[#told + 1] = "sound" end, begins = function() told[#told + 1] = "begins" end, replaced = function() told[#told + 1] = "replaced" end } })
  sound:start(P.quiet); sound:replace(P.loud); sound:replace("x = 1"); sound:replace("x = 2"); sound:replace(P.quiet)
  is("a sound is one thing", table.concat(told, " "), "begins sound begins sound begins replaced begins sound")

  -- what the host's own function throws comes out once it is done, and the new one is there
  run, said, replace = open(H, "library"); run:start(TICKS)
  run.hears.replaced = function() error("mine", 0) end
  run.hears.replaced = function() run:send("answer", "x") end
  run:replace(P.asks_a); run:step(); run:step(); is("sent while it hears that", said(), "ask a | answered | x")
  run.hears.replaced = function() error("mine", 0) end
  local fine, why = pcall(run.replace, run, MOOD); is("the host throws", tostring(fine) .. " " .. tostring(why), "false mine")
  on(run, 1.5); is("and it is taken", said(), "cat")
end

-- What is gone from a program is forgotten, but not while somebody may still ask for it
local OTHERS = {}
for i = 1, 30 do OTHERS[i] = ("thing%d\n  n = %d\n  part\n    size = 1\n  print n\nprint %d"):format(i, i, i) end
local function gone(H, is)
  local run, _, replace, T = open(H, "library")
  local all = setmetatable({}, { __mode = "k" })
  run:start(OTHERS[1])
  for i = 1, #OTHERS do
    replace(OTHERS[i]); run:step()
    all[T.kinds["thing" .. i]] = true
  end
  local there, held = 0, 0
  for _ in next, getmetatable(T.kinds).__index do there = there + 1 end
  is("kinds with other names, and none is kept", there, 0)
  if type(jit) == "table" then jit.flush() end                       -- what it has compiled holds some of them
  local collects = pcall(collectgarbage, "collect")
  if collects then collectgarbage("collect") end
  for _ in pairs(all) do held = held + 1 end
  -- the last one, and maybe the one before it on the stack of this test
  H.check("replace: and nobody holds them", not collects or held <= 3, held)
  -- one that is gone and comes back is the same for who kept it in a value
  local said
  run, said, replace = open(H, me)
  run:start(P.keeps); tap(run, "a"); replace(P.keeps_not); tap(run, "b"); replace(P.keeps_again); tap(run, "b")
  is("a value that is a kind", said(), "a 1 | <taken> | b no | <taken> | b yes")
end

local function main(H)
  local function is(name, got, want) H.check("replace: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  plays(H, is)
  for name, fn in pairs { moments = moments, values = values, apps = apps, host = host, gone = gone } do H.try("replace: " .. name, function() fn(H, is) end) end
end
P.keeps = 'which = nothing\nwhen key a\n  which = cat\n  print "a" which.count\nwhen key b\n  print "b" (which is cat)\ncat\n  n = 1'
P.keeps_not = 'which = nothing\nwhen key b\n  print "b" (which is nothing)'
P.keeps_again = P.keeps
P.asks_a = 'x = ask "a"\nprint x'
P.quiet, P.loud = "every sample\n  sound = 0", "every sample\n  sound *= 2"
local small = {}
local function has(app, name, source) small[app] = small[app] or {}; small[app][name] = source end
for i, c in ipairs(CASES) do has(c[2], "case " .. i, c[3]); has(c[2], "case " .. i .. ", then", second(c)) end
for i, c in ipairs(AS_AT_A_START) do has("games", "as at a start " .. i, c[2]); has("games", "as at a start " .. i .. ", then", other_z(c)) end
for name, source in pairs(P) do for _, app in ipairs { "library", "games", me, "sound" } do
  if app == "sound" and (name == "quiet" or name == "loud") or app == "games" and (name:find("^moved") or name:find("^steps") or name:find("^level") or name:find("^cut") or name == "snake") or app == me and not (name == "quiet" or name == "loud") then has(app, name, source) end
end end
has("games", "x", "x = 1")
for _, name in ipairs { "quick", "quick_then", "dice", "dice_breaks", "files", "sorts", "sorts_breaks", "waits", "waits_then", "waits_again", "hops", "hops_not", "hops_other" } do has("library", name, P[name]) end
for i, source in ipairs(OTHERS) do has("library", "other " .. i, source) end
has("library", "asks_a", P.asks_a)
has("library", "x", "x = 1"); has("library", "ticks", TICKS); has("library", "mood", MOOD); has("sound", "x", "x = 1"); has("sound", "x2", "x = 2")
return { ready = { { "library", WITH[1], WITH[3] }, { "library", WITH[2], WITH[4] } }, app = brings(3, true), small = small, main = main, long = "longest" }
