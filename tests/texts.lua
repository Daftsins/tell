-- Where the text stands that a word of an app got (`app.place`), and the look at such texts before the program begins (`check`).
-- Each place is proven: the letters it names are cut out of the line as it was typed, and have to be the text. All worked out by hand.
local me = "tests/texts"
local strict = false                                                 -- then there is no bell `g` either, as in a newer app
local asked = {}                                                     -- each text a `check` was asked about, since somebody looked
local BELLS = "There is no bell `%s`."
local function bells(text)                                           -- letters a to g with a space between them
  asked[#asked + 1] = text
  for i, bell in text:gmatch("()(%S+)") do if not bell:find("^[a-g]$") or strict and bell == "g" then return BELLS:format(bell), i, i + #bell - 1 end end
end
-- a `check` for each answer it may give, right or wrong
local ANSWERS = {
  first = function(text) if text:find("x") then return "there is an x.", (text:find("x")) end end,      -- a small letter begins it
  whole = function(text) if text ~= "a" then return "Only a." end end,
  floats = function(text) if text == "xy" then return "Both.", 1.0, 2.0 end end,
  throws = function() local x; return x.y end, fails = function(app) return function() app.fail("not so.") end end,
  number = function() return 5 end, no = function() return false end, empty = function() return "" end,
  far = function(text) return "Far.", 1, #text + 1 end, before = function() return "Before.", 0 end, turned = function() return "Turned.", 2, 1 end,
  half = function() return "Half.", 1.5 end, late = function() return "Late.", nil, 1 end, letter = function() return "A letter.", "1" end,
}
local app = { name = "texts", kit = 3, uses = { "library" }, setup = function(app)
  local seen, live = {}, nil
  app.offers { name = "seen", run = function() local r = seen; seen = {}; return r end }
  local function note(text, name, which) seen[#seen + 1] = { text = text, place = app.place(name, which) } end
  local function word(d) d.help = "Made up."; app.word(d) end
  local WHAT = { { "what", "text" } }
  word { name = "play", example = 'play "a"', takes = WHAT, run = function(_, what) note(what, "what") end }
  word { name = "bright", example = 'play (bright "a")', gives = "text", takes = WHAT, run = function(_, what) note(what, "what"); return what .. "!" end }
  word { name = "rings", example = 'if rings "a"', gives = "yes or no", takes = WHAT, run = function(_, what) note(what, "what"); return true end }
  word { name = "sing", example = 'sing 1 "a" "b"', takes = { { "times", "number" }, { "what", "text", many = true } },
    run = function(_, times, ...) for i, what in ipairs { ... } do note(what, "what", i) end note(times, "times"); note("none", "what", 9); note("none", "what", 0) end }
  word { name = "say", example = 'say "a" 1 "b"', takes = { { "what", "text" }, { "loud", "number", start = 1 }, { "how", "text", maybe = true } },
    run = function(_, what, loud, how) note(what, "what"); note(loud, "loud"); note(how or "none", "how"); note("none", "what", 2) end }
  word { name = "blend", example = 'blend 5 "a" "b"', any_order = true, takes = { { "one", "text" }, { "much", "number", start = 1 }, { "two", "text", maybe = true } },
    run = function(_, one, much, two) note(one, "one"); note(much, "much"); note(two or "none", "two") end }
  word { name = "head", example = 'head "a"', opens = "head", takes = { { "what", "text", maybe = true } },
    run = function(self, what, lines) note(what or "none", "what"); lines(app.layer(self)); note(what or "none", "what") end }
  word { name = "slow", example = 'slow "a"', takes = WHAT, takes_time = true,
    run = function(_, what) note(what, "what"); app.wait(app.time(0.1, "s")); note(what, "what") end }
  word { name = "asks", example = 'asks (rings "a") "b"', takes = { { "fine", "yes or no" }, { "what", "text" } }, run = function(_, _, what) note(what, "what") end }
  word { name = "turn", example = 'turn left', takes = { { "way", "name", choices = { "left", "right" } } }, run = function(_, way) note(way, "way") end }
  word { name = "banner", example = 'banner "a"', takes = { { "what", "live" } }, run = function(_, what) live = what; note(what(), "what"); app.peek(what); note(what(), "what") end }
  word { name = "peeks", example = 'if peeks "a"', gives = "yes or no", takes = WHAT,
    run = function(_, what) app.peek(function() return app.call("bright", app.program(), "b") end); note(what, "what"); return true end }
  word { name = "all", example = 'all "a"', takes = { { "what", "list" } }, run = function(_, what) note("list", "what") end }
  word { name = "inner", example = 'inner "a"', takes = WHAT, run = function(self, what) app.call("play", self, what); app.call("chime", self, "a"); note(what, "what") end }
  word { name = "inner_wrong", example = 'inner_wrong "x"', takes = WHAT, run = function(self) app.call("chime", self, "x") end }
  word { name = "does", example = 'does "jump"', takes = { { "what", "taught word" } }, run = function(_, what) note("jump", "what"); what(); note("jump", "what") end }
  word { name = "slip", example = 'slip "a"', takes = WHAT, run = function(_, what) note(what, "waht") end }
  word { name = "hears", run = function() app.tell("print", "heard") end }
  app.event { name = "knock", run = function() note("event", "what") end }
  app.on("new", function() note("new", "what") end)
  word { name = "bring", example = "bring cat", takes = { { "what", "new thing" }, { "how", "text", maybe = true } }, run = function(self, kind, how) app.new(kind, self); note(how or "none", "how") end }

  word { name = "chime", example = 'chime "c e g"', takes = { { "what", "text", check = bells } }, run = function(_, what) note(what, "what") end }
  word { name = "chimed", example = 'x = chimed "c"', gives = "text", takes = { { "what", "text", check = bells } }, run = function(_, what) return what end }
  word { name = "strum", example = 'strum 5 "c"', any_order = true, takes = { { "much", "number" }, { "what", "text", check = bells } }, run = function(_, _, what) note(what, "what") end }
  word { name = "round", example = 'round 2 "c" "d"', takes = { { "times", "number" }, { "what", "text", check = bells, many = true } }, run = function() end }
  word { name = "either", example = 'either 5', takes = { { "what", "number text", check = bells } }, run = function() end }
  word { name = "named", example = 'named tower', takes = { { "what", "name text", choices = { "tower" }, check = bells } }, run = function(_, what) note(what, "what") end }
  for name, check in pairs(ANSWERS) do
    word { name = "answers_" .. name, example = "answers_" .. name .. ' "a"', takes = { { "what", "text", check = name == "fails" and check(app) or check } }, run = function() end }
  end
end }

-- ---------------------------------------------------------------- where they stand
local TAB, BOM = "\t", "\239\187\191"
-- { what, the program, what the app saw: the text and `line from-to`, `line` alone, or `-` for no place; so many of them count, for a test asks
-- again and again }. A thing begins when it is asked for, so `new` may come late
local PLACES = {
  { "one", 'play "abc"', "abc 1 7-9" },
  { "an empty one", 'play ""', " 1 7-6" },
  { "in a thing", 'cat\n  play "ab"', "new -, new -, ab 2 9-10" },
  { "under a when", 'n = 1\nwhen n is 1\n  play "ab"', "new -, ab 3 9-10" },
  { "in a taught word", 'teach go\n  play "ab"\ngo\ngo', "new -, ab 2 9-10, ab 2 9-10" },
  { "moved in by tabs", 'if yes\n' .. TAB .. 'if yes\n' .. TAB .. TAB .. 'play "ab"', "new -, ab 3 9-10" },
  { "a tab and spaces", 'if yes\n  if yes\n' .. TAB .. '  play "ab"', "new -, ab 3 10-11" },
  { "tabs between, and in it", 'play' .. TAB .. '"a' .. TAB .. 'b"', "new -, a\tb 1 7-9" },
  { "the mark at the beginning", BOM .. 'play "ab"\nplay "c"', "new -, ab 1 10-11, c 2 7-7" },
  { "two marks", BOM .. '-- a\n' .. TAB .. 'play "ab"', "new -, ab 2 8-9" },
  { "\\r\\n", 'play "ab"\r\nif yes\r\n' .. TAB .. 'play "c"\r\n', "new -, ab 1 7-8, c 3 8-8" },
  { "letters of two bytes", 'say "é" 1 "üb"', "new -, é 1 6-7, 1 -, üb 1 13-15, none -" },
  { "a name of two bytes before it", 'é = "a"\nif é is "a"\n  play "ü"', "new -, ü 3 9-10" },
  { "two equal ones in one line", 'say "ab" 1 "ab"', "new -, ab 1 6-7, 1 -, ab 1 13-14, none -" },
  { "in any order", 'blend 5 "a" "b"\nblend "a" 5\nblend "a" "b" 5', "new -, a 1 10-10, 5 -, b 1 14-14, a 2 8-8, 5 -, none -, a 3 8-8, 5 -, b 3 12-12" },
  { "in any order, one of them not typed there", 'x = "x"\nblend x 5 "b"\nblend 5 "b" x', "new -, x -, 5 -, b 2 12-12, b 3 10-10, 5 -, x -" },
  { "many", 'x = "x"\nsing 2 "a" x "b" "c"', "new -, a 2 9-9, x -, b 2 15-15, c 2 19-19, 2 -, none -, none -" },
  { "left out", 'say "a"\nhead\n  play "b"', "new -, a 1 6-6, 1 -, none -, none -, none -, b 3 9-9, none -" },
  { "in brackets", 'play ("ab")\nplay (("c"))', "new -, ab 1 8-9, c 2 9-9" },
  { "in the { } of another", 'play "é{bright "ab"} c"', "new -, ab 1 18-19, éab! c 1" },
  { "with { }", 'n = 5\nplay "a{n}b"\nplay "{n}"\nplay "{"', "new -, a5b 2, 5 3, { 4 7-7" },
  { "a word that gives something", 'x = bright "ab"\nif rings "cd"\n  y = 1, (bright "ef")\nz = (bright "g"), 2', "new -, ab 1 13-14, cd 2 11-12, ef 3 19-20, g 4 14-14" },
  { "in a test", 'when rings "ab"\n  stop_here = 1', "new -, ab 1 13-14", 2 },
  { "tell", 'cat\n  x = 1\ntell cat play "ab"\ntell cat\n  play "cd"', "new -, new -, ab 3 16-17, cd 5 9-10" },
  { "tell what waits", 'cat\n  x = 1\ntell cat slow "ab"\nplay "c"', "new -, new -, ab 3 16-17, c 4 7-7, ab 3 16-17" },
  { "a word that opens lines", 'x = "d"\nhead "ab"\n  play "c"\n  play x', "new -, ab 2 7-8, c 3 9-9, d -, ab 2 7-8" },
  { "a word that waits, and another task between", 'cat\n  wait 50ms\n  slow "cat"\nslow "ab"\nplay "c"', "new -, ab 4 7-8, new -, cat 3 9-11, ab 4 7-8, c 5 7-7, cat 3 9-11" },
  { "a word in a word", 'play (bright "a")\nasks (rings "ab") "cd"', "new -, a 1 15-15, a! -, ab 2 14-15, cd 2 20-21" },
  { "after a mistake inside a `try`", 'head "ab"\n  try\n    play "c" + (1 / 0)\n    play "d"\n  else\n    play "e"\nhead "f"\n  try\n    slip "g"\n  else\n    x = 1',
    "new -, ab 1 7-8, e 6 11-11, ab 1 7-8, f 7 7-7, f 7 7-7" },
  { "a name, a sum, a part, a list", 'x = "a"\nplay x\nplay "a" + "b"\nplay ("a", "b").1\nall ("a", "b")\nplay 5', "new -, a -, ab -, a -, list -, 5 -" },
  { "handed on by a taught word", 'teach go what\n  play what\ngo "a"\nteach gives\n  give "b"\nplay (gives)', "new -, a -, b -" },
  { "a value of app.call", 'inner "ab"', "new -, ab -, a -, ab 1 8-9" },
  { "a taught word by its name", 'teach jump\n  play "a"\ndoes "jump"', "new -, jump 3 7-10, a 2 9-9, jump 3 7-10" },
  { "a new thing, in the middle of it", 'cat\n  play "a"\nbring cat "bc"', "new -, new -, a 2 9-9, bc 3 12-13" },
  { "a name in quotes", 'turn "left"\nturn right', "new -, left 1 7-10, right -" },
  { "a text that stays up to date", 'n = 1\nbanner "ab"\nbanner "{n}"', "new -, ab 2 9-10, ab 2 9-10, 1 3, 1 3" },
  { "asked for something of the program meanwhile", 'when peeks "a"\n  x = 1\nx = peeks "cd"', "new -, b -, cd 3 12-13, b -, a 1 13-13", 5 },
  { "a word that was taught meanwhile", 'cat\n  teach play what\n    print what\n  x = 1\ntell cat play "a"\nplay "b"', "new -, new -, b 6 7-7" },
  { "told everyone", 'cat\n  x = 1\ndog\n  x = 1\neach (cat, dog)\n  tell it play "ab"', "new -, new -, ab 6 17-18, new -, ab 6 17-18" },
  { "a line that is off", '- play "a"\nplay "b"', "new -, b 2 7-7" },
}
local FILES = { ["tools.tell"] = BOM .. 'use "more"\n' .. TAB .. '\nplay "a"\nteach go\n' .. TAB .. 'play "bc"', ["more.tell"] = BOM .. 'play "é"' }
local WITH_FILES = {
  { "a file of `use`", 'use "tools"\ngo\nplay "d"', "é more 1 10-11, a tools 3 7-7, bc tools 5 8-9, d 3 7-7" },
  { "the mark before a `use`", BOM .. 'use "tools"\nplay "d"', "é more 1 10-11, a tools 3 7-7, d 2 7-7" },
}

local function lines_of(source)
  local r = {}
  for l in (source .. "\n"):gmatch("(.-)\r?\n") do r[#r + 1] = l end
  return r
end
local function shown(seen, source, files, no_new, most)                    -- what the app saw, as above, and each place is cut out of the line as it was typed
  local r = {}
  for i, x in ipairs(seen) do if i <= (most or i) then
    local p, s = x.place, tostring(x.text)
    if type(x.text) == "number" then s = ("%d"):format(x.text) end
    if not p then s = s .. " -"
    else
      local cut = p.from and lines_of(p.file and files[p.file .. ".tell"] or source)[p.line]:sub(p.from, p.to)
      s = s .. (p.file and " " .. p.file or "") .. " " .. p.line .. (p.from and (" %d-%d"):format(p.from, p.to) or "")
      if cut and cut ~= x.text then s = s .. " but there stands `" .. cut .. "`" end
    end
    if not (no_new and x.text == "new") then r[#r + 1] = s end
  end end
  return table.concat(r, ", ")
end
local function played(H, program)
  local run, _, hears = H.fresh(7, me)
  local told = {}
  function hears.problem(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line), text) end
  function hears.bug() end
  local ok, line, text = run:start(program)
  if not ok then return {}, ("line %s: %s"):format(tostring(line), text) end
  for _ = 1, 20 do run:step() end
  return run:look("seen"), table.concat(told, " | ")
end
local function places(H, is)
  for _, c in ipairs(PLACES) do H.try("texts: " .. c[1], function()
    -- the program is a thing too, and it is the first one
    local want = c[3]:find("^new %-, ") and c[3] or "new -, " .. c[3]
    if c[1] == "in a thing" then want = c[3] end
    local seen, told = played(H, c[2])
    is(c[1], shown(seen, c[2], nil, false, c[4]) .. told, want)
    seen, told = played(H, H.ready(me, c[2]))
    is(c[1] .. ", made ready", shown(seen, c[2], nil, false, c[4]) .. told, want)
  end) end
  for _, c in ipairs(WITH_FILES) do H.try("texts: " .. c[1], function()
    local seen, told = played(H, H.ready(me, c[2], FILES))
    is(c[1], shown(seen, c[2], FILES, true) .. told, c[3])
  end) end
end
local P = {
  event = 'x = 1', slip = 'play "a"\nslip "b"\nplay "c"', again = 'play "ab"',
  many = 'print "first"\nchime "c x e yy"\nchime "x"',
}
local function other_places(H, is)
  local run = H.fresh(7, me)
  run:start(P.event); run:send("knock"); run:step()
  is("an event", shown(run:look("seen"), P.event), "new -, event -")
  local seen, bugs = nil, {}
  local r, _, hears = H.fresh(7, me)
  function hears.bug(text) bugs[#bugs + 1] = text:match("^[^\n]*") end
  function hears.problem(line, text) bugs[#bugs + 1] = line .. " " .. text end
  r:start(P.slip); seen = r:look("seen")
  is("a name the word doesn't take", table.concat(bugs, " | "),
    "texts, word `slip`: texts, word `slip`, `app.place`: there is no value `waht`. Did you mean `what`? | 2 Something went wrong in `slip` itself. It isn't your mistake.")
  is("and what came before it", shown(seen, P.slip), "new -, a 1 7-7")
  -- the app gets a table of its own each time
  run = H.fresh(7, me); run:start(P.again); local first = run:look("seen")[2].place; first.from = 99
  run:start(P.again); is("a table of its own", run:look("seen")[2].place.from, 7)
end

-- ---------------------------------------------------------------- the look before the program begins
-- { what, the program, what is told: line, text, from, to }. Nothing of the program may run
local WRONG = {
  { "straight in the program", 'print "a"\nchime "c x e"', "2 There is no bell `x`. 10 10" },
  { "under a when that never happens", 'n = 1\nwhen n > 5\n  chime "c e yy"', "3 There is no bell `yy`. 14 15" },
  { "in a word nobody does", 'teach go\n' .. TAB .. 'chime "x"\nprint 1', "2 There is no bell `x`. 9 9" },
  { "on a line that is off", 'print 1\n- chime "x"', "2 There is no bell `x`. 10 10" },
  { "two of them, the first is told", 'when 1 > 2\n  chime "c"\n  chime "y" \nchime "x"', "3 There is no bell `y`. 10 10" },
  { "two in one line", 'round 2 "c" "y" "x"', "1 There is no bell `y`. 14 14" },
  { "in a word that gives something", 'x = 1\nif x > 2\n  print "{chimed "x"}"', "3 There is no bell `x`. 19 19" },
  { "tell", 'cat\n  x = 1\n  when x > 5\n    tell cat chime "x"', "4 There is no bell `x`. 21 21" },
  { "in any order", 'strum "x" 5', "1 There is no bell `x`. 8 8" }, { "in any order, behind", 'strum 5 "x"', "1 There is no bell `x`. 10 10" },
  { "in brackets", 'chime ("x")', "1 There is no bell `x`. 9 9" },
  { "a letter of two bytes, and one before it", 'chime "é"\nx = 1', "1 There is no bell `é`. 8 9" },
  { "the mark at the beginning", BOM .. 'chime "x"', "1 There is no bell `x`. 11 11" },
  { "beside a name", 'named "x"', "1 There is no bell `x`. 8 8" },
  { "beside a number", 'either "x"', "1 There is no bell `x`. 9 9" },
  { "beside a name", 'named "x"', "1 There is no bell `x`. 8 8" }, { "one that is written like the name", 'named "tower"', "1 There is no bell `tower`. 8 12" },
  { "only the first letter is said", 'answers_first "ab x"', "1 There is an x. 19 19" },
  { "no letter is said", 'answers_whole "abc"', "1 Only a. 16 18" }, { "no letter is said, and there is none", 'answers_whole ""', "1 Only a." },
  { "numbers with a point", 'answers_floats "xy"', "1 Both. 17 18" },
  { "a mistake of Tell's own further down goes first", 'chime "x"\nprnt 1', "2 There is no word `prnt`. Did you mean `print`?" },
}
local MINE = "Something went wrong in `answers_%s` itself. It isn't your mistake."
local GAVE = "it gives nothing or a text that says what is wrong, and it gave %s."
local OUT = "the first and last wrong letter are whole numbers from 1 to 2, and it gave %s and %s."
local BROKEN = { { "throws" }, { "fails", "Not so." }, { "number", GAVE:format("the number 5") }, { "no", GAVE:format("no") }, { "empty", GAVE:format('the text ""') },
  { "far", OUT:format("1", "3") }, { "before", OUT:format("0", "0") }, { "turned", OUT:format("2", "1") }, { "half", OUT:format("1.5", "1.5") },
  { "late", OUT:format("nil", "1") }, { "letter", OUT:format("1", "1") } }
-- { what, the program, what is told while it runs }
local RUNS = {
  { "with { }", 'print "a"\nn = "x"\nchime "c {n}"\nprint "b"', "print a | 3 There is no bell `x`." },
  { "from a name", 'print "a"\nn = "x"\nchime n', "print a | 3 There is no bell `x`." },
  { "in any order, from a name", 'n = "x"\nstrum n 5', "2 There is no bell `x`." },
  { "one typed beside it", 'n = "x"\nround 2 "c" n "d"', "2 There is no bell `x`." },
  { "a number counts as its text", 'chime 5', "1 There is no bell `5`." },
  { "a number where one may be", 'either 5\nprint "on"', "print on" },
  { "told a thing", 'cat\n  x = 1\nn = "x"\ntell cat chime "{n}"', "4 There is no bell `x`." },
  { "a try gets it", 'n = "x"\ntry\n  chime n\nelse\n  print it', "print There is no bell `x`." },
  { "a word of app.call", 'inner_wrong "x"', "1 There is no bell `x`." },
  { "in a test", 'n = "x"\nwhen chimed n is "c"\n  print 1', "2 There is no bell `x`." },
  { "a right one", 'chime "c e"\nstrum 5 "a"\nround 1 "c" "d e"\nnamed tower\nnamed "c e"\nprint "on"', "print on" },
  { "nothing in it", 'chime ""\nprint "on"', "print on" },
}
local BREAKS = 'n = "a"\nanswers_no "{n}"\nprint "never"'
local OLD, NEW = 'n = 0\nevery 100ms\n  n += 1\n  print "old {n}"', 'print "new"\nn = 1\nwhen n > 5\n  chime "c x"'
local LATE = 'print "new"\nn = "x"\nchime n'

-- a run that notes all it hears
local function listens(H)
  local said = {}
  local run, _, hears = H.fresh(7, me)
  function hears.print(text) said[#said + 1] = "print " .. text end
  function hears.bug(text) said[#said + 1] = "bug " .. text:match("^[^\n]*") end
  function hears.problem(...)
    local r = { ... }
    for i = 1, #r do r[i] = tostring(r[i]) end
    said[#said + 1] = table.concat(r, " ")
  end
  return run, function() local r = table.concat(said, " | "); said = {}; return r end
end
local function answer(ok, ...)                                       -- what `start` and the like give, as in WRONG
  if ok then return "it is taken" end
  local r = { ... }
  for i = 1, #r do r[i] = type(r[i]) == "number" and ("%d"):format(r[i]) or tostring(r[i]) end
  return table.concat(r, " ")
end
local function tell_of(H, runtime)                                   -- all of Tell with this app
  return H.file("inside")(function(name)
    if name == "apps/texts/words" then return app elseif name == "runtime" and runtime then return runtime end
    return H.file(name)
  end)
end
local function before(H, is)
  for _, c in ipairs(WRONG) do H.try("texts: " .. c[1], function()
    local run, said = listens(H)
    is("told before, " .. c[1], answer(run:start(c[2])) .. " / " .. said(), c[3] .. " / ")
  end) end
  for _, c in ipairs(RUNS) do H.try("texts: " .. c[1], function()
    local run, said = listens(H)
    local ok = answer(run:start(c[2])); for _ = 1, 3 do run:step() end
    is("told while it runs, " .. c[1], ok .. " / " .. said(), "it is taken / " .. c[3])
  end) end
  for _, c in ipairs(BROKEN) do H.try("texts: " .. c[1], function()
    local run, said = listens(H)
    is("an app that answers wrongly, " .. c[1], answer(run:start(("print 1\nanswers_%s \"ab\""):format(c[1]))), "2 " .. MINE:format(c[1]))
    local bug, detail = said(), ("bug texts, word `answers_%s`, value `what`, `check` of \"ab\": "):format(c[1])
    if c[2] then is("and who wrote it hears why, " .. c[1], bug, detail .. c[2])
    else H.check("texts: and who wrote it hears why, " .. c[1], bug:sub(1, #detail) == detail and bug:find("attempt to index", 1, true), bug) end
  end) end
  local run, said = listens(H)
  is("one that answers wrongly while it runs", answer(run:start(BREAKS)) .. " / " .. said(),
    "it is taken / bug texts, word `answers_no`, value `what`, `check` of \"a\": " .. GAVE:format("no") .. " | 2 " .. MINE:format("no"))
  run, said = listens(H)
  run:start(OLD); for _ = 1, 7 do run:step() end
  is("reload", answer(run:reload(NEW)), "4 There is no bell `x`. 12 12")
  is("reload, and one that is told in its first moment", answer(run:reload(LATE)), "3 There is no bell `x`.")
  for _ = 1, 6 do run:step() end
  is("and the old one goes on", said(), "print old 1 | print old 2")
end
-- A program that was made ready before the app got stricter: only then a text typed right there is told while it runs
local STRICT = { { "in a line", 'print "a"\nif yes\n\tchime "c g"', "print a | 3 There is no bell `g`. 11 11" }, { "told a thing", 'cat\n  x = 1\ntell cat chime "g"', "3 There is no bell `g`. 17 17" },
  { "in any order", 'strum 5 "c g"', "1 There is no bell `g`. 12 12" }, { "a later one of many", 'round 2 "c" "d" "g"', "1 There is no bell `g`. 18 18" },
  { "a try gets the text", 'try\n  chime "g"\nelse\n  print it', "print There is no bell `g`." } }
local STRICT_FILES = { ["bells.tell"] = 'teach go\n  chime "g"' }
local STRICTER = 'use "bells"\nprint 1\ngo'
local function stricter(H, is)
  for _, c in ipairs(STRICT) do
    local program = H.ready(me, c[2])
    local run, said = listens(H)
    strict = true
    local ok, why = pcall(run.start, run, program)
    strict = false
    is("the app got stricter, " .. c[1], (ok and "" or tostring(why)) .. said(), c[3])
  end
  local program, run, said = H.ready(me, STRICTER, STRICT_FILES), listens(H)
  strict = true; local ok, why = pcall(run.start, run, program); strict = false
  is("the app got stricter, in a file of use", (ok and "" or tostring(why)) .. said(), "print 1 | 1 In `bells`, line 2: There is no bell `g`.")
  run = listens(H); run:start(OLD); program = H.ready(me, STRICT[1][2])
  strict = true; local r = answer(run:reload(program)); strict = false
  is("the app got stricter, with reload", r, "3 There is no bell `g`. 11 11")
end
local function from_outside(H, is)                                   -- by all ways a program comes in
  local tell = tell_of(H)
  local function files(all) return { read = function(name) return all[name] end } end
  local with = { apps = { "texts" } }
  for _, how in ipairs { "compile", "ready" } do
    is(how, answer(tell[how](with, P.many)), "2 There is no bell `x`. 10 10")
    is(how .. ", in a file of use", answer(tell[how]({ apps = { "texts" }, files = files { ["bells.tell"] = 'teach go\n  chime "x"' } }, 'print 1\nuse "bells"\ngo')),
      "2 In `bells`, line 2: There is no bell `x`.")
    is(how .. ", behind a file of use", answer(tell[how]({ apps = { "texts" }, files = files { ["bells.tell"] = 'teach go\n  chime "c"' } }, BOM .. 'use "bells"\ngo\nchime "x"')),
      "3 There is no bell `x`. 8 8")
  end
  local run = tell.open(with)
  is("start of a run", answer(run:start(P.many)), "2 There is no bell `x`. 10 10")
  asked = {}
  local fits = tell.typing(with)
  H.check("texts: the list while somebody types is there", #fits(P.many .. "\nch", #P.many + 3).list > 0, "it is empty")
  is("and it asks no `check`", #asked, 0)
  tell.ready(with, P.many)
  is("each is asked once, up to the first wrong one", table.concat(asked, "/"), "c x e yy")
end
-- Without `debug` nobody knows which line it is, but for the place of the text
local function without_debug(H, is)
  local file, was, said = H.file("runtime"), nil, {}
  local program = H.ready(me, 'n = "x"\nprint 1\nchime "{n}"')
  if H.load then was = _G.debug; _G.debug = nil
  else was = getfenv(file); local real = was; setfenv(file, setmetatable({}, { __index = function(_, k) if k ~= "debug" then return real[k] end end })) end
  local ok, why = pcall(function()
    local tell = tell_of(H)
    local run = tell.open { apps = { "texts" }, hears = { print = function() end, problem = function(...) said = { answer(nil, ...) } end } }
    run:start(program)
  end)
  if H.load then _G.debug = was else setfenv(file, was) end
  is("without `debug` the line is that of the place", tostring(ok and said[1] or why), "3 There is no bell `x`.")
end

local function main(H)
  local function is(name, got, want) H.check("texts: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for name, fn in pairs { places = places, ["other places"] = other_places, before = before, stricter = stricter, ["from outside"] = from_outside, ["without debug"] = without_debug } do
    H.try("texts: " .. name, function() fn(H, is) end) end
end
local small, ready = { old = OLD, new = NEW, late = LATE, breaks = BREAKS, no_debug = 'n = "x"\nprint 1\nchime "{n}"' }, {}
for name, source in pairs(P) do small[name] = source end
for what, list in pairs { places = PLACES, wrong = WRONG, runs = RUNS, strict = STRICT } do for i, c in ipairs(list) do small[what .. i] = c[2] end end
for _, c in ipairs(BROKEN) do small["answers " .. c[1]] = ("print 1\nanswers_%s \"ab\""):format(c[1]) end
for i, c in ipairs(WITH_FILES) do ready[i] = { me, c[2], FILES } end
ready[#ready + 1] = { me, STRICTER, STRICT_FILES }
return { app = app, main = main, small = { [me] = small }, ready = ready }
