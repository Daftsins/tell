-- A name whose only line is turned off. That line settles nothing: the program begins, and who uses the name reads which line gives it, and that it is
-- off. The same text wherever that is, and never that a word went wrong. If a line that is on may give it too, it is told as any value that isn't there.
local me = "tests/off"
local LIB, GAMES, QUIZ = "library", "games", "quiz"
-- An app with words that take a value and do nothing of their own with it, so no word may get one that isn't there
local app = { name = "off", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  app.word { name = "got", help = "Prints what it got.", example = "got 5", takes = { { "what", "any" }, { "more", "any", maybe = true } },
    run = function(_, what, more) app.tell("print", app.what(what) .. (more ~= nil and " and " .. app.what(more) or "")) end }
  app.word { name = "shown", help = "The same as a text.", example = "x = shown 5", takes = { { "what", "any" } }, gives = "text", run = function(_, what) return app.what(what) end }
  app.word { name = "fold", help = "Does the lines under it.", opens = "Lines go under it.", run = function(me, lines) lines(app.layer(me)) end }
end }

local function off(line, name) return ("`%s` has no value: line %s gives it, and that line is off."):format(name or "low", line) end
local function none(name, of) return ("`%s` has no value yet. If it may be missing, begin with `%s = nothing`%s."):format(of and of .. "." .. name or name, name, of and " in `" .. of .. "`" or "") end
-- { what, app, program, what is told and printed in 2 s: `! 2 text` is a problem on line 2 }
local ROWS = {
  -- where it stands
  { "at the left edge", LIB, "- low = 5\nprint (rounded low)", "! 2 " .. off(1) },
  { "for a word that takes anything", LIB, "- low = 5\nprint low", "! 2 " .. off(1) },
  { "in a thing", LIB, "cat\n  - low = 5\n  print (rounded low)", "! 3 " .. off(2) },
  { "in a part", LIB, "car\n  wheel\n    - low = 5\n    print low", "! 4 " .. off(3) },
  { "in a when", LIB, "when clock.passed > 1\n  - low = 5\n  print low", "! 3 " .. off(2) },
  { "in an every, told once", LIB, "every 500ms\n  - low = 5\n  print low", "! 3 " .. off(2) },
  { "in a word", LIB, "teach f\n  - low = 5\n  print low\nf", "! 3 " .. off(2) },
  { "in a word, for a word", LIB, "teach f\n  - low = 5\n  print (rounded low)\nf", "! 3 " .. off(2) },
  { "in a while in a word", LIB, "teach f\n  - low = 5\n  while clock.passed < 1\n    print low\nf", "! 4 " .. off(2) },
  { "in a repeat", LIB, "teach f\n  repeat 2\n    - low = 5\n    print low\nf", "! 4 " .. off(3) },
  { "in an each", LIB, "teach f\n  each 1, 2\n    - low = 5\n    print low\nf", "! 4 " .. off(3) },
  { "in a thing, asked from outside", LIB, "cat\n  - low = 5\n  x = 1\nprint cat.low", "! 4 " .. off(2) },
  { "in a thing, asked by another", LIB, "cat\n  - low = 5\ndog\n  print cat.low", "! 4 " .. off(2) },
  { "under tell", LIB, "cat\n  print 1\ntell cat\n  - low = 5\n  print low", "1 | ! 5 " .. off(4) },
  { "under a word that opens lines", me, "fold\n  - high = 5\n  print high", "! 3 " .. off(2, "high") },
  { "under an if that is off", LIB, "- if yes\n  low = 5\nprint low", "! 3 " .. off(2) },
  { "the same in a word", LIB, "teach f\n  - if yes\n    low = 5\n  print low\nf", "! 4 " .. off(3) },
  { "under a loop that is off", LIB, "teach f\n  - repeat 3\n    low = 5\n  print low\nf", "! 4 " .. off(3) },
  -- how it is used
  { "+=", LIB, "- low = 5\nlow += 1\nprint 1", "! 2 " .. off(1) },
  { "+= in a word", LIB, "teach f\n  - low = 5\n  low += 1\n  print low\nf", "! 3 " .. off(2) },
  { "-= with what is asked for", LIB, "teach f\n  - low = 5\n  low -= (rounded 1.2)\n  print low\nf", "! 3 " .. off(2) },
  { "+= from outside", LIB, "cat\n  - low = 5\ncat.low += 1", "! 3 " .. off(2) },
  { "in a text", LIB, "teach f\n  - low = 5\n  print \"a {low}\"\nf", "! 3 " .. off(2) },
  { "in a sum", LIB, "teach f\n  - low = 5\n  print 2 * low\nf", "! 3 " .. off(2) },
  { "in a list", LIB, "teach f\n  - low = 5\n  x = 1, low\n  print x\nf", "! 3 " .. off(2) },
  { "is it nothing?", LIB, "teach f\n  - low = 5\n  if low is nothing\n    print 1\nf", "! 3 " .. off(2) },
  { "in a when that waits for it", LIB, "- low = 5\nwhen low > 3\n  print 1", "! 2 " .. off(1) },
  { "in the when of a thing", LIB, "cat\n  - low = 5\n  when low > 3\n    print 1", "! 3 " .. off(2) },
  { "how often", LIB, "- low = 3\nrepeat low\n  print 1", "! 2 " .. off(1) },
  { "each of it", LIB, "teach f\n  - low = 3, 4\n  each low\n    print it\nf", "! 3 " .. off(2) },
  { "how long", LIB, "teach f\n  - low = 1s\n  wait low\nf", "! 3 " .. off(2) },
  { "a part of it", LIB, "teach f\n  - low = 1, 2\n  print low.count\nf", "! 3 " .. off(2) },
  { "a part of it is given", LIB, "teach f\n  - low = 1, 2\n  low.1 = 5\nf", "! 3 " .. off(2) },
  { "a part of it by its name is given", LIB, "teach f\n  - low = nothing\n  low.\"a\" = 5\nf", "! 3 " .. off(2) },
  { "it is told something", LIB, "cat\n  teach go\n    print 1\nteach f\n  - low = cat\n  tell low go\nf", "! 6 " .. off(5) },
  { "for a word of the person's own", LIB, "teach g a\n  print a\nteach f\n  - low = 5\n  g low\nf", "! 5 " .. off(4) },
  { "handed back", LIB, "teach f\n  - low = 5\n  give low\nprint f", "! 3 " .. off(2) },
  { "given on", LIB, "teach f\n  - low = 5\n  high = low\n  print high\nf", "! 3 " .. off(2) },
  { "in a try", LIB, "teach f\n  - low = 5\n  try\n    print low\n  else\n    print it\nf", off(2) },
  { "for a word of an app", me, "teach f\n  - low = 5\n  got low\nf", "! 3 " .. off(2) },
  { "for one that may be left out", me, "teach f\n  - low = 5\n  got 1 low\nf", "! 3 " .. off(2) },
  { "for one that gives something", me, "teach f\n  - low = 5\n  print (shown low)\nf", "! 3 " .. off(2) },
  { "in a quiz", QUIZ, "answer = \"5\"\n- given = 5\nx = right given answer", "! 3 " .. off(2, "given") },
  -- which line
  { "several: the first", LIB, "- low = 5\n- low = 6\nprint low", "! 3 " .. off(1) },
  { "several in a word: the first", LIB, "teach f\n  - low = 5\n  - low = 6\n  print low\nf", "! 4 " .. off(2) },
  { "the same name in two words", LIB, "teach f\n  - low = 5\n  print low\nteach g\n  - low = 6\n  print low\ncat\n  f\ndog\n  g", "! 3 " .. off(2) .. " | ! 6 " .. off(5) },
  { "the same name in two things", LIB, "cat\n  - low = 5\n  print low\ndog\n  low = 6\n  print low", "! 3 " .. off(2) .. " | 6" },
  { "somebody else has one of that name", LIB, "teach f\n  - low = 5\n  print low\nteach g\n  low = 6\n  print low\ncat\n  f\ndog\n  g", "! 3 " .. off(2) .. " | 6" },
  { "given from outside, and that is off too", LIB, "cat\n  - low = 5\n  when low > 3\n    print 1\n- cat.low = 9", "! 3 " .. off(2) },
  -- a line that is on may give it too, so it is told as ever
  { "one that is on, before it", LIB, "teach f\n  low = 1\n  - low = 5\n  print low\nf", "1" },
  { "one that is on, after it", LIB, "teach f\n  - low = 5\n  low = 1\n  print low\nf", "1" },
  { "at the left edge", LIB, "- low = 5\nlow = 1\nprint low", "1" },
  { "one under an if that isn't done", LIB, "teach f\n  - low = 5\n  if no\n    low = 1\n  print low\nf", "! 5 " .. none "low" },
  { "the same at the left edge", LIB, "- low = 5\nif no\n  low = 1\nprint low", "! 4 " .. none "low" },
  { "one further down in a loop", LIB, "teach f\n  repeat 2\n    - low = 5\n    print low\n    low = 1\nf", "! 4 " .. none "low" },
  { "one in a when", LIB, "- low = 5\nwhen clock.passed > 1\n  low = 3\nprint low\nwhen low > 2\n  print \"big\"", "! 4 " .. none "low" .. " | big" },
  { "one in a word", LIB, "- low = 5\nteach f\n  low = 3\nprint low\nf\nprint low", "! 4 " .. none "low" },
  { "one from outside: it is waited for", LIB, "cat\n  - low = 5\nwhen clock.passed > 1\n  each cat c\n    c.low = 3\nprint cat.low", "3" },
  { "one in a while in a word", LIB, "teach f\n  - low = 5\n  while clock.passed < 0.1\n    low = 3\n  print low\nf", "3" },
  -- a word whose `teach` is off, and a thing
  { "a word", LIB, "- teach hop\n  print 1\nhop", "! 3 `hop` is taught on line 1, and that line is off." },
  { "a word that gives something", LIB, "- teach dbl n\n  give n * 2\nprint (dbl 3)", "! 3 `dbl` is taught on line 1, and that line is off." },
  { "a word of a thing, told: the line that tells it", LIB, "cat\n  - teach hop\n    print 1\ntell cat hop\nprint 2", "! 4 `hop` is taught on line 2, and that line is off. | 2" },
  { "a word by its name", LIB, 'cat\n  - teach hop\n    print 1\n  what = "Hop"\n  run what', "! 5 `hop` is taught on line 2, and that line is off." },
  { "a word, and only a line that is off does it", LIB, "- teach hop\n  print 1\n- hop\nprint 2", "2" },
  { "another thing knows it", LIB, "cat\n  - teach hop\n    print 1\ndog\n  teach hop\n    print 2\neach (cat, dog)\n  tell it hop", "! 8 `hop` is taught on line 2, and that line is off. | 2" },
  { "a thing that is told something", LIB, "- cat\n  teach hop\n    print 1\ntell cat hop\nprint 2", "? 4 The lines of `cat` are off, so there is no `cat` to do this. | 2" },
  { "a thing with lines under `tell`", LIB, "- cat\n  x = 1\ntell cat\n  x = 2\nprint 2", "? 3 The lines of `cat` are off, so there is no `cat` to do this. | 2" },
  { "both off", LIB, "- cat\n  teach hop\n    print 1\n- tell cat hop\nprint 2", "2" },
  -- a line that is off uses nothing, ends nothing and gets no remark
  { "the only use is off", LIB, "player1 = 0\nplayer2 = 0\nprint player1\n- print player2", "? 2 `player2` gets a value, but nothing ever uses it. Did you mean `player1`? | 0" },
  { "the only one that does a word", LIB, "teach prnit\n  print 1\n- prnit\nprint 2", "? 1 Nothing ever does or tells `prnit`, so these lines would never run. Did you mean `print`? | 2" },
  { "the slip is off", LIB, "player1 = 0\n- player2 = 0\nprint player1", "0" },
  { "below a loop without an end", LIB, "repeat\n  wait 5s\n- print 1", "" },
  { "a stop that is off ends nothing", LIB, "repeat\n  wait 5s\n  - stop\nprint 1", "? 4 This line never gets its turn: the `repeat` on line 1 goes on forever. Give it a number (`repeat 4`), or use `every` or `while`." },
  { "a value that only a line that is off uses", LIB, "teach go with a\n  print a\n  - print with\n- go 1 2", "? 1 `with` is a value here, and nothing uses it." },
  { "a test that is off", LIB, "- if clock.hour < 0\n  print 1", "" },
  { "a give that is off ends no word", LIB, "teach f\n  - give 1\n  f\n- f", "line 3: `f` does itself again and again and never finishes. To go on and on, use `repeat`." },
  -- a minus in front of a note: who turns a block off puts one in front of each line
  { "a note", LIB, "- -- a note\nprint 1\n-   -- one more", "1" },
  { "a block with notes in it", LIB, "- low = 5\n- -- a note\n- print low\n- if low > 3\n  - -- and one\n  print 2\nprint 1", "1" },
  { "it counts as one", LIB, "if yes\n  - -- later\nprint 1", "? 1 Only a note stands under this `if`, so it does nothing. | 1" },
  { "it is moved in as it likes", LIB, "cat\n  low = 5\n      - -- a note\n - -- another\n  print low", "5" },
  { "with no space behind it", LIB, "- --\n---\n--- a\nprint 1", "1" },
  { "it says what a line may not", LIB, '- -- "a % 5 {\nprint 1', "1" },
  { "one that is off, behind a word", LIB, "- print 5 -- a note\nprint 1", "1" },
  -- and nothing else is new
  { "nobody uses it", LIB, "- low = 5\nprint 1", "1" },
  { "only lines that are off use it", LIB, "teach f\n  - low = 5\n  - print low\n  - x = low\n  print 1\nf", "1" },
  { "lines that are off, all under one", LIB, "- teach f\n  low = 5\n  print low\nprint 1", "1" },
  { "what every thing has is there", GAMES, "cat\n  - size = 5\n  print size", "40" },
}
-- before its line it is still refused, as it was
local STARTS = ": A line starts with a word that does something, and this one starts with `-`."
local REFUSED = { { "a minus alone", "print 1\n-", "line 2" .. STARTS }, { "two of them", "- - print 5", "line 1" .. STARTS }, { "two, and a note", "- - -- a", "line 1" .. STARTS },
  { "only a note under it, at a lower place", "if yes\n- -- a\nprint 1", "line 1: `if` needs lines under it, moved in." },
  { "two words of one name", "- teach hop\n  print 1\nteach hop\n  print 2\nhop", "line 3: `teach hop` is here twice." },
  { "two things of one name", "cat\n  low = 1\n- cat\n  low = 2", "line 3: There are two `cat`. Put their lines together." },
  { "used above it", "teach f\n  print low\n  - low = 5\nf", "line 2: `low` has no value yet. Give it one first: `low = 0`" } }

local EVERY = "low = 5\nhigh = 1\ncat\n  every 1s\n    print \"cat\" high\nwhen clock.passed > 1.5\n  print low\n"
local IN_WORD = "teach f\n  low = 5\n  print low\nevery 1s\n  f\n"
local MOVED = "- print 1\ncat\n  - low = 5\n  wait 1.5s\n  print low\n"
-- { what, the first, the second, what comes in 1.2 s of the first, the second and 2 s more }
local REPLACED = {
  { "a note is one also with a minus", EVERY, "- -- a note\n" .. EVERY:gsub("  every", "  - -- a note\n  every"), "cat 1 | <taken> | 5 | cat 1 | cat 1" },
  { "turned off", EVERY, "- " .. EVERY, "cat 1 | <taken> | ! 7 " .. off(1) .. " | cat 1 | cat 1" },
  { "and on again", "- " .. EVERY, EVERY, "cat 1 | <taken> | 5 | cat 1 | cat 1" },
  { "turned off in a word", IN_WORD, IN_WORD:gsub("  low", "  - low"), "5 | <taken> | ! 3 " .. off(2) },
  { "and on again there", IN_WORD:gsub("  low", "  - low"), IN_WORD, "! 3 " .. off(2) .. " | <taken> | 5" },
  { "the lines that use it stay, and stand somewhere else by now", MOVED, "- print 0\n" .. MOVED, "<taken> | ! 6 " .. off(4) },
}

local small = { [LIB] = {}, [GAMES] = {}, [QUIZ] = {}, [me] = {} }
for i, c in ipairs(ROWS) do small[c[2]]["row " .. i] = c[3] end
for i, c in ipairs(REPLACED) do small[LIB]["first " .. i], small[LIB]["then " .. i] = c[2], c[3] end

local function hearing(H, name)
  local got = {}
  local run, _, hears = H.fresh(7, name)
  function hears.problem(line, text) got[#got + 1] = ("! %s %s"):format(tostring(line), text) end
  function hears.remark(line, text) got[#got + 1] = ("? %s %s"):format(tostring(line), text) end
  function hears.print(text) got[#got + 1] = text end
  return run, got
end
return { app = app, small = small, main = function(H)
  local function is(name, got, want) H.check("off: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for i, c in ipairs(ROWS) do H.try("off: " .. i .. " " .. c[1], function()
    local run, got = hearing(H, c[2])
    local ok, line, text = run:start(c[3])
    if ok then run:go_to(2 * run.SECOND) end
    is(i .. " " .. c[1], ok and table.concat(got, " | ") or ("line %d: %s"):format(line, text), c[4])
  end) end
  for _, c in ipairs(REFUSED) do is(c[1], H.verdict(H.compiler.compile(c[2], H.vocabulary(LIB))), c[3]) end
  for _, c in ipairs(REPLACED) do H.try("off, replaced: " .. c[1], function()
    local run, got = hearing(H, LIB)
    assert(run:start(c[2])); run:go_to(1.2 * run.SECOND)
    local ok, line, text = run:replace(c[3])
    got[#got + 1] = ok and "<taken>" or ("<%d: %s>"):format(line, text)
    run:go_to(3.2 * run.SECOND)
    is("replaced: " .. c[1], table.concat(got, " | "), c[4])
  end) end
  -- made ready ahead it says the same
  local run, got = hearing(H, LIB)
  run:start(H.ready(LIB, ROWS[1][3])); is("made ready", table.concat(got, " | "), ROWS[1][4])
  -- a line of another file goes by its own number, and is called with its file from elsewhere
  if H.load then
    local FILES = { tools = "\ncat\n  - low = 5\n  when clock.passed > 1\n    print low\n" }
    local all = {}
    local tools = H.file("inside")(H.file).open { apps = { LIB }, files = { read = function(name) return FILES[name:match("^%a+")] end },
      hears = { print = function() end, problem = function(line, text) all[#all + 1] = tostring(line) .. " " .. text end } }
    assert(tools:start('use "tools"\nprint cat.low')); tools:go_to(2 * tools.SECOND)
    is("a line of another file", table.concat(all, " | "), "2 " .. off("2 of `tools`"):gsub("line 2 of", "line 3 of") .. " | 1 In `tools`, line 5: " .. off(3))
  else is("a line of another file", 1, 1) end
end }
