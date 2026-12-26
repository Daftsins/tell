-- What can be done, but maybe wasn't meant so: the program runs, and beside that line stands a remark. For each kind one program with what it says and
-- does, and the exact letters, and beside it one that is nearly the same and gets none. Then who hears a remark, and when. What is refused stands in planted.lua.
local me = "tests/remarks"
local LIB, GAMES, SOUND = "library", "games", "sound"
local ONCE = "This `%s` looks only once, right at the start. To do it each time it happens: `when %s`. To do it for as long as it lasts: `while %s`"
local STILL = "This `%s` looks only once, right at the start, when %s, so the lines under it never run. To do it the moment that changes: `when %s`. To do it for as long as it's so: `while %s`"
local FOREVER = "This line never gets its turn: the `repeat` on line %d goes on forever. Give it a number (`repeat 4`), or use `every` or `while`."
local AGAIN = "`%s` does itself again and again and never finishes. To go on and on, use `repeat`."
local DEEP = "`%s` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`."
local USED = "`%s` gets a value, but nothing ever uses it. Did you mean `%s`?"
local QUOTED, UNQUOTED = 'This is the text "%s", and %s without quotes is a number. Compare it with "%s".', 'This is the number %s, and "%s" in quotes is a text. Leave out the quotes.'
local YES = 'This is the text "%s", and a text needs quotes. Compare it with "%s".'
local FIRST_TIME = "There may be nothing there the first time. To count, say what it starts with: `n = load \"visits\" 0`. For a list: `n = load \"visits\" nothing`"
local NO_VALUE = "`%s` has no value yet. If it may be missing, begin with `%s = nothing`%s."
local function once(test, what) return ONCE:format(what or "if", test, test) end
local BOTH = ". Both go straight inside a thing or at the left edge."
local AT_ONCE = "This `repeat while` can only begin right at the start. To do it whenever it's so: `while %s`"
local function still(value, test, what) return STILL:format(what or "if", value, test, test) end
local function never(line) return FOREVER:format(line) end

-- { what, app, program, what is told and printed in 2 s, "" for nothing: `2 1-7 text` is a remark about these letters of line 2, `! 2 text` a problem }
local ROWS = {
  { "the first one", LIB, "player1 = 0\nplayer2 = 0\nprint player1", "2 1-7 " .. USED:format("player2", "player1") .. " | 0" },
  { "a value nobody uses, moved in with a tab", LIB, "cat\n\tlives = 3\n\tlivse = 5\n\tprint lives", "3 2-6 " .. USED:format("livse", "lives") .. " | 3" },
  { "a value nobody uses, in a word", LIB, "teach f\n  total = 1\n  toatl = 3\n  print total\nf", "3 3-7 " .. USED:format("toatl", "total") .. " | 1" },
  { "a value nobody uses, of two bytes", LIB, "größe = 1\ngröß = 2\nprint größe", "2 1-6 " .. USED:format("größ", "größe") .. " | 1" },
  { "the mark some editors put at the beginning", LIB, "\239\187\191scroe = 1\nscore = 2\nprint score", "1 4-8 " .. USED:format("scroe", "score") .. " | 2" },
  { "a hint", GAMES, "cat\n  visible = no\n  print 1", "2 3-9 `visible` changes nothing here. To hide it: `hidden = yes` | 1" },
  { "a word nobody does", LIB, "teach prnit\n  print 1\nprint 2", "1 7-11 Nothing ever does or tells `prnit`, so these lines would never run. Did you mean `print`? | 2" },
  { "a thing that only it brings", GAMES, "coin\n  when no\n    make coin\nprint 1", "1 1-4 Only `coin` itself brings a `coin`, so there is never a first one. | 1" },
  { "two that only bring each other", GAMES, "cat\n  make dog\ndog\n  make cat\nprint 1", "1 1-3 A `cat` only comes from a `dog`, and there is never a first `dog`. | 3 1-3 A `dog` only comes from a `cat`, and there is never a first `cat`. | 1" },
  { "a word that the program itself does", GAMES, "teach tube\n  color = green\ntube\nprint 1", "1 7-10 The program itself does `tube`, and the program isn't a thing, so `color` changes nothing. To bring a thing: write `tube` here, without `teach`, and `make tube` on line 3. | 1" },
  { "lines that never run at first", LIB, "level = 1\nif level > 1\n  print \"on\"\nwhen clock.passed > 1\n  level += 1\n  print level", "2 1-12 " .. still("`level` is still 1", "level > 1") .. " | 2" },
  { "the same in an else if", LIB, "n = 1\nif n is 1\n  print 1\nelse if n is 2\n  print 2\nwhen clock.passed > 1\n  n = 2", "4 6-14 " .. still("`n` is still 1", "n is 2", "else if") .. " | 1" },
  { "the same, and on", LIB, "level = 2\nif level > 1\n  print \"on\"\nwhen clock.passed > 1\n  level += 1\n  print level", "on | 3" },
  { "lines that don't wait for a while", LIB, 'playing = yes\nwhile playing\n  a = ask "go on?"\n  playing = no\nprint playing',
    "2 1-13 The lines after this `while` don't wait for it, so line 5 comes first. To finish it before they go on, write `repeat while playing` | yes | ask go on?" },
  -- these ask something that changes by itself: told when the answer was no, for then somebody wonders why nothing happens
  { "an if that asks what changes, and said yes", LIB, 'if clock.hour < 25\n  print "good morning"', "good morning" },
  { "and said no", LIB, 'if clock.hour < 0\n  print "good morning"\nprint 1', "1 1-17 " .. once("clock.hour < 0") .. " | 1" },
  { "and said no, with an else", LIB, 'if clock.hour < 0\n  print 1\nelse\n  print 2', "2" },
  { "said no, with an else that is turned off", LIB, 'if clock.hour < 0\n  print 1\n- else\n  print 2\nprint 3', "1 1-17 " .. once("clock.hour < 0") .. " | 3" },
  { "said no, and an else if below it said yes", LIB, 'if clock.hour < 0\n  print 1\nelse if yes\n  print 2', "2" },
  { "both said no", GAMES, 'if key left\n  print 1\nelse if key right\n  print 2\nprint 3', "1 1-11 " .. once("key left") .. " | 3 6-17 " .. once("key right", "else if") .. " | 3" },
  { "both said no, and the else has only a note", GAMES, 'if key left\n  print 1\nelse if key right\n  print 2\nelse\n  -- nothing is held\nprint 3', "5 1-4 Only a note stands under this `else`, so it does nothing. | 3" },
  { "both said no, with one that is off between", GAMES, 'if key left\n  print 1\n- else if yes\n  print 5\nelse if key right\n  print 2\nprint 3', "1 1-11 " .. once("key left") .. " | 5 6-17 " .. once("key right", "else if") .. " | 3" },
  { "at first, with an else", LIB, 'level = 1\nif level > 1\n  print "on"\nelse\n  print "off"\nwhen clock.passed > 1\n  level += 1\n  print level', "off | 2" },
  { "the same after a wait", LIB, 'wait 1s\nif clock.hour < 25\n  print "good morning"', "good morning" },
  { "an else if that asks what changes", GAMES, "if no\n  print 1\nelse if key left\n  print 2\nelse\n  print 3", "3" },
  { "an else if that said yes", LIB, "if no\n  print 1\nelse if clock.hour < 25\n  print 2", "2" },
  { "an else if that didn't get its turn", GAMES, "if yes\n  print 1\nelse if key left\n  print 2", "1" },
  { "one in lines that didn't get their turn", GAMES, "if no\n  if key left\n    print 1\nprint 2", "2" },
  { "one that is turned off", GAMES, "- if key left\n  print 1\nprint 2", "2" },
  { "yes, and then no, and no again", LIB, "each 2, 1, 1\n  if clock.hour < it * 30 - 31\n    print it", "2 | 2 3-30 " .. once("clock.hour < it * 30 - 31") .. BOTH },
  { "in many copies", GAMES, "repeat 3\n  make cat\ncat\n  if key left\n    print 1\n  print 2", "4 3-13 " .. once("key left") .. " | 2 | 2 | 2" },
  { "about another thing, and no", GAMES, "cat\n  if touches dog\n    print it.n\n  else\n    print 1\ndog\n  x = 700\n  n = 5", "1" },
  { "about another thing, and yes", GAMES, "cat\n  if touches dog\n    print it.n\ndog\n  n = 5", "5" },
  { "with a value it waits for", LIB, "if cat.n > 5 and clock.hour < 25\n  print 1\nprint 2\ncat\n  wait 1s\n  n = 5", "1 1-32 " .. once("cat.n > 5 and clock.hour < 25") .. " | 2" },
  { "with another remark on the same line", LIB, 'a = "5"\nif a is 5 or clock.hour < 0\n  print 1', "2 " .. QUOTED:format(5, 5, 5) .. " | 2 1-27 " .. once("a is 5 or clock.hour < 0") },
  { "that goes wrong", LIB, "if clock.hour / 0 > 1\n  print 1", "! 1 Nothing can be divided by 0." },
  { "a repeat while that asks what changes, and said yes first", LIB, "repeat while clock.passed < 1\n  wait 600ms\n  print 1\nprint 2", "1 | 1 | 2" },
  { "and said no at once", LIB, "repeat while clock.passed > 1\n  wait 600ms\n  print 1\nprint 2", "1 1-29 " .. AT_ONCE:format("clock.passed > 1") .. " | 2" },
  { "and one with a stop in it", LIB, "repeat while clock.hour < 25\n  print 1\n  stop\nprint 2", "1 | 2" },
  { "and one that is asked anew for each", LIB, "each 2, 1\n  repeat while clock.hour < it * 30 - 31\n    print it\n    stop\n  print 0", "2 | 0 | 2 3-40 " .. AT_ONCE:format("clock.hour < it * 30 - 31") .. ". It goes straight inside a thing or at the left edge. | 0" },
  { "below a loop that never ends", LIB, 'n = 0\nrepeat\n  n += 1\n  print n\n  wait 900ms\n  - if n is 2\n    stop\nprint "out"', "8 1-11 " .. never(2) .. " | 1 | 2 | 3" },
  { "with its stop", LIB, 'n = 0\nrepeat\n  n += 1\n  print n\n  wait 900ms\n  if n is 2\n    stop\nprint "out"', "1 | 2 | out" },
  { "below a while yes in a word", LIB, "teach f\n  while yes\n    wait 1s\n  print 1\nf", "4 3-9 This line never gets its turn: the `while` on line 2 goes on forever. Give it a test that ends, or put this line above it." },
  { "a value that only a line below such a loop gives", LIB, "repeat\n  wait 1s\nx = 5\nprint x\nwhen x > 3\n  print x", "3 1-5 " .. never(1) .. " | ! 5 " .. NO_VALUE:format("x", "x", "") },
  { "the same in a thing, and nobody waits for it", LIB, 'cat\n  repeat\n    wait 1s\n  n = 5\nprint "a"\nprint cat.n', "4 3-7 " .. never(2) .. " | a | ! 6 " .. NO_VALUE:format("cat.n", "n", " in `cat`") },
  { "the same deeper in", LIB, 'cat\n  if yes\n    repeat\n      wait 1s\n    n = 5\n  when n > 1\n    print n\nprint "a"', "5 5-9 " .. never(3) .. " | a | ! 6 " .. NO_VALUE:format("cat.n", "n", " in `cat`") },
  { "given in the loop too", LIB, 'cat\n  repeat\n    wait 1s\n    n = 4\n  n = 5\nprint cat.n', "5 3-7 " .. never(2) .. " | 4" },
  { "and by a rule", LIB, "cat\n  repeat\n    wait 1s\n  n = 5\n  when clock.passed > 1.5\n    n = 6\nprint cat.n", "4 3-7 " .. never(2) .. " | 6" },
  { "with, as a value", LIB, "teach jump with height\n  print height\nprint 1", "1 12-15 Leave out `with`: `teach jump height` | 1" },
  { "with, where the line put right would break another", LIB, "teach jump with height\n  print height\njump 1 5", "1 12-15 `with` is a value here, and nothing uses it. | 5" },
  { "with, used", LIB, "teach jump with height\n  print with height\njump 1 5", "1 5" },
  { "a word that does itself, and time goes by", LIB, 'teach tick\n  print "tick"\n  wait 900ms\n  tick\ntick', "4 3-6 " .. AGAIN:format("tick") .. " | tick | tick | tick" },
  { "a thousand times", LIB, "teach tick n\n  wait 1ms\n  tick n + 1\ntick 1", "3 3-6 " .. AGAIN:format("tick") .. " | ! 3 " .. DEEP:format("tick") },
  { "it asks somebody", LIB, 'teach again n\n  print n\n  again (ask "n?")\nagain 1', "3 3-7 " .. AGAIN:format("again") .. " | 1 | ask n?" },
  { "a word that gets too little, and time goes by", LIB, "teach f n\n  wait 100ms\n  if n > 5\n    give (f n - 1)\n  give n\nprint (f 3)", "4 11-11 Here `f` gets only `n`. Put brackets around all it should get: `give (f (n - 1))` | 3" },
  { "els", LIB, "if no\n  print 1\nels\n  print 2", "3 1-3 `els` is a thing here. Did you mean `else`? | 2" },
  { "els, with a value of its own", LIB, "if no\n  print 1\nels\n  n = 2\n  print n", "2" },
  { "els in a thing", LIB, "cat\n  if no\n    print 1\n  els\n    print 2", "4 3-5 `els` is a thing here. Did you mean `else`? | 2" },
  { "loop", LIB, "Loop\n  print 1", "1 1-4 `Loop` is a thing here, so its lines run once. Write `repeat`. | 1" },
  { "end", LIB, "end\n  print 1", "1 1-3 `end` is a thing here, so its lines run once. No `end` needed. Moving the lines in is enough. | 1" },
  { "loop, used", LIB, "loop\n  print 1\nprint loop.count", "1 | 1" },
  { "turned off", LIB, "- loop\n  print 1\nprint 2", "2" },
  { "x = x", GAMES, "x = 5\ncat\n  x = x\n  print 1", "3 3-7 Inside `cat`, `x` is its own already, so this changes nothing. To use the one at the left edge, give that one another name. | 1" },
  { "x = x at the left edge", GAMES, "x = 5\nx = x\nprint x", "5" },
  { "counting what was kept", LIB, 'n = load "visits"\nn += 1\nprint n', "1 5-17 " .. FIRST_TIME .. " | 1" },
  { "counting it from 0", LIB, 'n = load "visits" 0\nn += 1\nprint n', "1" },
  { "each for every", LIB, "each 2 seconds\n  print 1", "1 1-14 To do it again and again, write `every`: `every 2s` | 1" },
  { "each for every, where no every can stand", LIB, "teach f\n  each 3 s\n    print 1\nf", "2 3-10 To do it again and again, write `every`. `every` stands on its own, next to the `when`s, not inside one. Inside, use `repeat` and `wait`. | 1" },
  { "each, and it is used", LIB, "each 3 s\n  print s", "3" },
  { "a value between two texts", LIB, 'n = 3\nprint "a"n"b"', '2 7-13 A value goes in a text between { and }: `print "a{n}b"` | a 3 b' },
  { "with a space", LIB, 'n = 3\nprint "a"n "b"', "a 3 b" },
  { "two numbers with a comma", LIB, "x = random 1, 6\nprint x", "1 5-15 No commas needed: `x = random 1 6` | 1, 6" },
  { "in brackets", LIB, "x = (random 1), 6\nprint x", "1, 6" },
  { "two numbers with a minus", LIB, "print (random 1 - 6)", "1 8-19 Write both numbers with a space: `print (random 1 6)` | -5" },
  { "a text and a number", LIB, 'a = "5"\nif a is 5\n  print "no"\nprint (a is not 5)', "2 " .. QUOTED:format(5, 5, 5) .. " | 4 " .. QUOTED:format(5, 5, 5) .. " | yes" },
  { "another text and a number", LIB, 'a = "6"\nprint (a is 5)', "no" },
  { "a number and a text, in a test that is asked again and again", LIB, 'a = 5\nwhen a is "5"\n  print 1\nprint 2', "2 | 2 " .. UNQUOTED:format(5, 5) },
  { "the text yes", LIB, 'a = "Yes"\nrepeat 3\n  print (a is yes)', "3 " .. YES:format("Yes", "Yes") .. " | no | no | no" },
  { "two tests side by side: nobody multiplies them", LIB, "print (1 < 2)(3 < 2)", "yes no" },
  { "a text and a bracket", LIB, 'print "a"(2)', "a 2" },
  { "several with one that can't be done", LIB, 'n = 3\nprint "a"n"b"\nrepeat 1\n  each 3 s\n    print "x"\nz = random 1, 6', '2 7-13 A value goes in a text between { and }: `print "a{n}b"` | 4 3-10 To do it again and again, write `every`. `every` stands on its own, next to the `when`s, not inside one. Inside, use `repeat` and `wait`. | 6 5-15 No commas needed: `z = random 1 6` | a 3 b | x' },
  { "a line put right that would make another one wrong", LIB, "teach go with a\n  print a\ngo 1 2\nteach hop with b\n  print b", "1 10-13 `with` is a value here, and nothing uses it. | 4 11-14 Leave out `with`: `teach hop b` | 2" },
  { "in a try nothing went wrong", LIB, 'a = "no"\ntry\n  print (a is no)\nelse\n  print it', "3 " .. YES:format("no", "no") .. " | no" },
  { "several on one line, and the same once", LIB, "teach go with a using b\n  print a b\ngo 1 2 3 4", "1 10-13 `with` is a value here, and nothing uses it. | 1 17-21 `using` is a value here, and nothing uses it. | 2 4" },
}
-- a sound: what is told. What comes out of the first is on SOUND.md
local SOUNDS = {
  { "a memory that gets nothing", "tape = memory 1s\nevery sample\n  - tape += sound\n  sound = ago tape 1ms", "1 1-4 Nothing is ever put into `tape`. Write a line under `every sample`, like: `tape += sound`" },
  { "a knob nobody uses", "gain = knob 50% 0% 100%\ngian = 2\nevery sample\n  sound = sound * gain", "2 1-4 " .. USED:format("gian", "gain") },
  { "a memory that is turned off gets none", "- tape = memory 1s\nevery sample\n  sound = 0", "" },
  { "refused, so there is no remark", "gain = 1\ngian = 2\nevery sample\n  wait 1s\n  sound = gain", "line 4: `wait` isn't possible in a sound" },
  { "els in a sound", "els\n  print 1\nevery sample\n  sound = 0", "line 1: There is no `els`. Did you mean `else`?" },
}
-- Surely wrong, though a part of it alone would only get a remark: { what, program, message }
local REFUSED = {
  { "a remark, and a mistake further down", "player1 = 0\nplayer2 = 0\nprint playr1", "line 3: There is no `playr1` here. Did you mean `player1`?" },
  { "a word that does itself, and the wait comes after", "teach f\n  f\n  wait 1s\nf", "line 2: " .. AGAIN:format("f") },
  { "and its loop waits after it", "teach f n\n  repeat 2\n    if n > 5\n      give (f n - 1)\n    wait 1s\n  give n\nprint (f 3)", "line 4: Here `f` gets only `n`. Put brackets around all it should get: `give (f (n - 1))`" },
  { "els twice", "els\n  print 1\nels\n  print 2", "line 3: There is no `els`. Did you mean `else`?" },
  { "els:", "if no\n  print 1\nels:\n  print 2", "line 3: There is no `els`. Did you mean `else`?" },
  { "els below a try", "try\n  print 1\nels\n  print it", "line 3: There is no `els`. Did you mean `else`?" },
  { "els, and lines that belong to an if", "n = 1\nif n is 2\n  n = 3\nels\n  n = 4\nprint n", "line 4: There is no `els`. Did you mean `else`?" },
  { "end, and once more alone", "end\n  print 1\nend", "line 1: `end` isn't Tell. No `end` needed. Moving the lines in is enough." },
  { "a word of that name", "teach loop\n  print 1\nloop\n  print 2", "line 3: `loop` isn't Tell. Write `repeat`." },
  { "a value between two texts, for a word that takes one", 'n = 1\nx = upper "a"n"b"', 'line 2: A value goes in a text between { and }: `x = upper "a{n}b"`' },
  { "a value right before a bracket, where one value goes", "n = 5\nx = n(n + 1)", "line 2: To multiply, write `*`: `x = n * (n + 1)`" },
  { "the same in a test", "n = 5\nif 2(n) > 3\n  print 1", "line 2: To multiply, write `*`: `if 2 * (n) > 3`" },
  { "a word before one stays that", "teach f a\n  print a\nf(5)", "line 3: No brackets needed: `f 5`" },
  { "only the other reading of a quote behind a { is right", 'n = 5\nprint "{count = " n "}"', 'line 2: Between { and } here is a value with a text in it. To end the text at that quote, write a space behind the {: `print "{ count = " n "}"`' },
  { "and the other way round", 'name = "Ann"\nprint "{ name is "Ann" }"', 'line 2: The text ends at this quote, so the { in it is only a sign. To put a value there, write `print "{name is "Ann" }"`' },
  { "two values for a word with one more", "teach greet with who\n  print who\ngreet 1", "line 3: `greet` needs 2 values after it, because line 1 says: `teach greet with who`. There `with` is a value too." },
}

local function lines_of(l) local r = "" for i = 1, #l do r = r .. l[i] .. (i < #l and "\n" or "") end return r end
-- a run whose host notes all it hears, in its order. more: also `begins`, `replaced` and the like
local function hearing(H, app, more)
  local got = {}
  local run, _, hears = H.fresh(7, app)
  local function note(text) got[#got + 1] = text end
  function hears.remark(line, text, from, to) note(("%s %s%s"):format(tostring(line), from and ("%d-%d "):format(from, to) or "", text)) end
  function hears.problem(line, text) note(("! %s %s"):format(tostring(line), text)) end
  if run.tells.print then function hears.print(text) note(text) end end
  if run.tells.ask then function hears.ask(text) note("ask " .. text) end end
  for _, name in ipairs(more or {}) do hears[name] = function() note("<" .. name .. ">") end end
  return run, function() local r = table.concat(got, " | "); got = {}; return r end
end

-- ---------------------------------------------------------------- another program takes over
local HOST = { "begins", "replaced", "changed" }
local TWO = "player1 = 0\nplayer2 = 0\nprint player1\n"
local SAID = "2 1-7 " .. USED:format("player2", "player1")
local LATE = 'a = "5"\ncat\n  every 500ms\n    if a is 5\n      print "no"\n    print "t"\n'
local STOP = 'cat\n  n = 0\n  repeat\n    n += 1\n    wait 200ms\n    %sif n > %d\n      stop\n  name = "Tom"\n  print name\nevery 500ms\n  print cat.name\n'
local STAYS = "8 3-14 " .. never(3)
-- { what, the first, the second, what is told, with what replace gives between, in 1.2 s and 1.2 s more }
local TAKES_OVER = {
  { "told anew", TWO, TWO .. "print 2\n", "<begins> | " .. SAID .. " | 0 | <replaced> | " .. SAID .. " | 0 | 2 | yes" },
  { "also if nothing was changed", TWO, TWO, "<begins> | " .. SAID .. " | 0 | <replaced> | " .. SAID .. " | yes" },
  { "mended", TWO, "player1 = 0\nprint player1\n", "<begins> | " .. SAID .. " | 0 | <replaced> | 0 | yes" },
  { "one that isn't taken tells none", "print 1", "player1 = 0\nplayer2 = 0\nprint playr1\n", "<begins> | 1 | no 3 There is no `playr1` here. Did you mean `player1`?" },
  { "nor one with a problem in its first moment", 'print 1', 'a = "5"\nplayer1 = 0\nplayer2 = 0\nprint (a is 5)\nprint player1 / 0\n', "<begins> | 1 | no 5 Nothing can be divided by 0." },
  { "one that shows while it runs, on the line where it stands now", LATE, "- print 1\nprint 2\n" .. LATE, "<begins> | 4 " .. QUOTED:format(5, 5, 5) .. " | t | t | <replaced> | 6 " .. QUOTED:format(5, 5, 5) .. " | 2 | yes | t | t" },
  { "of lines that begin anew", 'a = "5"\nif a is 5\n  print 1\ncat\n  print 2\n', 'print 0\na = "5"\nif a is 5\n  print 1\ncat\n  print 3\n',
    "<begins> | 2 " .. QUOTED:format(5, 5, 5) .. " | 2 | <replaced> | 0 | 3 " .. QUOTED:format(5, 5, 5) .. " | 3 | yes" },
  { "of lines that are over and stay as they are", '- print 0\ncat\n  a = "5"\n  if a is 5\n    print 1\nprint 2\n', 'cat\n  a = "5"\n  if a is 5\n    print 1\nprint 3\n',
    "<begins> | 2 | 4 " .. QUOTED:format(5, 5, 5) .. " | <replaced> | 3 " .. QUOTED:format(5, 5, 5) .. " | 3 | yes" },
  { "of lines that are gone", 'cat\n  a = "5"\n  if a is 5\n    print 1\nprint 2\n', 'cat\n  a = "5"\n  print a\nprint 3\n',
    "<begins> | 2 | 3 " .. QUOTED:format(5, 5, 5) .. " | <replaced> | 3 | 5 | yes" },
  { "one in the first moment comes after `replaced`", "print 1", 'a = "5"\nprint (a is 5)', "<begins> | 1 | <replaced> | 2 " .. QUOTED:format(5, 5, 5) .. " | no | yes" },
  { "a stop turned off", STOP:format("", 1), STOP:format("- ", 1), "<begins> | Tom | Tom | <replaced> | " .. STAYS .. " | yes | ! 11 " .. NO_VALUE:format("cat.name", "name", " in `cat`") },
  { "and on again", STOP:format("- ", 1), STOP:format("", 1), "<begins> | " .. STAYS .. " | ! 11 " .. NO_VALUE:format("cat.name", "name", " in `cat`") .. " | <replaced> | yes | Tom | Tom | Tom" },
  { "els becomes else", "if no\n  print 1\nels\n  print 2\n", "if no\n  print 1\nelse\n  print 3\n", "<begins> | 3 1-3 `els` is a thing here. Did you mean `else`? | 2 | <replaced> | 3 | yes" },
}
-- the same with an `if` that said yes or no
local ASKS, NO_HOUR = "cat\n  if clock.hour < %d\n    print 1\nprint %d\n", once("clock.hour < 0")
local WAITS = "if cat.n > 5 and clock.hour < 25\n  print 1\ncat\n  wait 2s\n  n = 5\ndog\n  print %d\n"
local LOOP = "cat\n  repeat while clock.hour < 0\n    print 1\nprint %d\n"
for _, c in ipairs {
  { "an `if` that said no goes on, on the line where it stands now", ASKS:format(0, 2), "\n" .. ASKS:format(0, 3), "<begins> | 2 | 2 3-19 " .. NO_HOUR .. " | <replaced> | 3 3-19 " .. NO_HOUR .. " | 3 | yes" },
  { "one that said yes goes on", ASKS:format(25, 2), "\n" .. ASKS:format(25, 3), "<begins> | 2 | 1 | <replaced> | 3 | yes" },
  { "one that begins anew says no now", ASKS:format(25, 2), ASKS:format(0, 2), "<begins> | 2 | 1 | <replaced> | 2 3-19 " .. NO_HOUR .. " | yes" },
  { "one that begins anew says yes now", ASKS:format(0, 2), ASKS:format(25, 2), "<begins> | 2 | 2 3-19 " .. NO_HOUR .. " | <replaced> | 1 | yes" },
  { "one that says no in a program that is refused", "print 1", ASKS:format(0, 2) .. "print 1 / 0\n", "<begins> | 1 | no 5 Nothing can be divided by 0." },
  { "one that waits for a value meanwhile", WAITS:format(1), "\n" .. WAITS:format(2), "<begins> | 1 | <replaced> | 2 | yes | 2 1-32 " .. once("cat.n > 5 and clock.hour < 25") },
  { "a repeat while that said no goes on", LOOP:format(2), "\n" .. LOOP:format(3), "<begins> | 2 | 2 3-29 " .. AT_ONCE:format("clock.hour < 0") .. " | <replaced> | 3 3-29 " .. AT_ONCE:format("clock.hour < 0") .. " | 3 | yes" },
} do TAKES_OVER[#TAKES_OVER + 1] = c end
local MADE = 'player1 = 0\nplayer2 = 0\na = "5"\nplayer1 += 1\nprint (a is 5)'
local function takes_over(H, is)
  for _, c in ipairs(TAKES_OVER) do H.try("remarks: " .. c[1], function()
    local run, said = hearing(H, LIB, HOST)
    assert(run:start(c[2])); run:go_to(1.2 * run.SECOND)
    local before = said()
    local ok, line, text = run:replace(c[3])
    local after = said()
    local got = before .. (after ~= "" and " | " .. after or "") .. " | " .. (ok and "yes" or ("no %d %s"):format(line, text))
    run:go_to(2.4 * run.SECOND)
    local rest = said()
    is(c[1], got .. (ok and rest ~= "" and " | " .. rest or ""), c[4])
  end) end
  local run, said = hearing(H, LIB, HOST)
  run:start("print 1"); said(); run:reload(TWO); is("with `reload`", said(), "<begins> | " .. SAID .. " | 0")
  run:reload(TWO .. "print 1 / 0"); is("one that `reload` doesn't take", said(), "")
  run:start(TWO); is("with a second `start`", said(), "<begins> | " .. SAID .. " | 0")
  -- a sound is told as any other
  run, said = hearing(H, SOUND, HOST)
  run:start(SOUNDS[1][2]); is("a sound begins", said(), "<begins> | " .. SOUNDS[1][3])
  run:replace(SOUNDS[2][2]); is("and another takes over", said(), "<begins> | " .. SOUNDS[2][3])
  -- one that is refused leaves what was told, and each that goes on tells it again
  run, said = hearing(H, LIB, HOST)
  run:start(ASKS:format(0, 2)); said()
  run:replace(ASKS:format(0, 2) .. "print 1 / 0\n"); is("a refused one tells nothing", said(), "")
  for _, now in ipairs { "\n" .. ASKS:format(0, 3), ASKS:format(0, 2) } do
    run:replace(now); is("told again behind that, as `" .. now:sub(1, 1) .. "`", said(), ("<replaced> | %d 3-19 %s | %s"):format(now:sub(1, 1) == "\n" and 3 or 2, NO_HOUR, now:match("(%d)%s*$")))
  end
  run:start(H.ready(LIB, ASKS:format(0, 2))); is("one that was made ready says no and tells nothing", said(), "<begins> | 2")
  run:replace("\n" .. ASKS:format(0, 3)); is("until its text takes over", said(), "<replaced> | 3 3-19 " .. NO_HOUR .. " | 3")
  -- made ready: whoever starts it hears only what shows while it runs
  run, said = hearing(H, LIB, HOST)
  run:start(H.ready(LIB, MADE)); is("one that was made ready", said(), "<begins> | 5 " .. QUOTED:format(5, 5, 5) .. " | no")
end

local small = { [LIB] = {}, [GAMES] = {}, [SOUND] = {} }
for i, c in ipairs(ROWS) do small[c[2]]["row " .. i] = c[3] end
for i, c in ipairs(TAKES_OVER) do small[LIB]["first " .. i], small[LIB]["then " .. i] = c[2], c[3] end
small[LIB].two, small[LIB].breaks, small[LIB].one = TWO, TWO .. "print 1 / 0", "print 1"
small[LIB].made, small[LIB].refused = MADE, ASKS:format(0, 2) .. "print 1 / 0\n"
small[SOUND].tape, small[SOUND].gian = SOUNDS[1][2], SOUNDS[2][2]

return { small = small, main = function(H)
  local function is(name, got, want) H.check("remarks: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for _, c in ipairs(ROWS) do H.try("remarks: " .. c[1], function()
    local run, said = hearing(H, c[2])
    local ok, line, text = run:start(c[3])
    if ok then run:go_to(2 * run.SECOND) end
    is(c[1], ok and said() or ("line %d: %s"):format(line, text), c[4])
  end) end
  for _, c in ipairs(SOUNDS) do
    local ok, facts, text = H.compiler.compile(c[2], H.vocabulary(SOUND))
    local got = {}
    for i, r in ipairs(ok and facts.remarks or {}) do got[i] = ("%d %d-%d %s"):format(r.line, r.from, r.to, r.text) end
    got = ok and lines_of(got) or ("line %d: %s"):format(facts, text)
    is(c[1], c[3]:find("^line") and got:sub(1, #c[3]) or got, c[3])
  end
  for _, c in ipairs(REFUSED) do is(c[1], H.verdict(H.compiler.compile(c[2], H.vocabulary(LIB))), c[3]) end
  takes_over(H, is)
  -- a line that comes from another file, as a problem is placed: the line that asked for it, and no letters
  if H.load then
    local tell = H.file("inside")(H.file)
    local FILES = { tools = "\nteach f with a\n  print a\ncat\n  livse = 1\n  lives = 2\n  print lives\n" .. "loop\n  print 1" }
    local program = tell.compile({ apps = { LIB }, files = { read = function(name) return FILES[name:match("^%a+")] end } }, 'print 0\nuse "tools"\n' .. TWO)
    local got = {}
    for i, r in ipairs(program.remarks) do got[i] = ("%d %s-%s %s"):format(r.line, tostring(r.from), tostring(r.to), r.text) end
    is("a line of another file", lines_of(got), "2 nil-nil In `tools`, line 2: Leave out `with`: `teach f a`\n2 nil-nil In `tools`, line 8: `loop` is a thing here, so its lines run once. Write `repeat`.\n4 1-7 " .. USED:format("player2", "player1"))
    -- `once`: who only looks through a program can't know how such a test comes out
    local ASKING = "print 0\nuse \"asking\"\nif clock.hour < 0\n  print 1\nif clock.hour < 25\n  print 2\nlow = 5"
    local options = { apps = { LIB }, files = { read = function() return "if clock.hour < 0\n  print 3\nif clock.hour < 25\n  print 4" end }, hears = {} }
    got = {}
    for i, r in ipairs(tell.compile(options, ASKING).remarks) do got[i] = r.line .. " " .. tostring(r.once) end
    is("which of them hang on a test", table.concat(got, " | "), "2 true | 2 true | 3 true | 5 true")
    got = {}
    function options.hears.remark(...) got[#got + 1] = table.concat({ ... }, " ") end
    function options.hears.print() end
    tell.open(options):start(ASKING)
    is("told of a line of another file, and of the program's own", table.concat(got, " | "), "2 In `asking`, line 1: " .. once("clock.hour < 0") .. " | 3 " .. once("clock.hour < 0") .. " 1 17")
    local text, list = tell.ready({ apps = { LIB } }, TWO)
    is("`tell.ready` gives them behind its text", tostring(text:find("nothing ever uses it", 1, true)) .. " " .. #list .. " " .. list[1].text, "nil 1 " .. USED:format("player2", "player1"))
  else for _, name in ipairs { "a line of another file", "which of them hang on a test", "told of a line of another file, and of the program's own" } do is(name, 1, 1) end; is("`tell.ready` gives them behind its text", 1, 1) end
  -- an app of kit 1 or 2 may tell something called `remark`. The host that hears it means that one, so Tell's own is printed
  if H.load then
    local heard, before = {}, print
    local app = { name = "old", kit = 2, setup = function(app)
      app.tells { name = "remark", takes = { { "what", "text" } } }
      app.word { name = "murmur", help = "Tells it.", run = function() app.tell("remark", "psst") end }
    end }
    local function start(hears)
      return H.module("host").open({ apps = { "old" }, hears = hears }, function() return app end, function(T, source) return H.make(T, source, {}, "old") end):start("player1 = 0\nplayer2 = 0\nx = player1\nmurmur")
    end
    print = function(text) heard[#heard + 1] = "printed " .. tostring(text) end
    local fine, why = pcall(function()
      start { remark = function(...) heard[#heard + 1] = table.concat({ ... }, " ") end }
      start {}
    end)
    print = before
    is("an old app's own", (fine and "" or tostring(why)) .. table.concat(heard, " | "), ("printed ? line 2: %s | psst | printed ? line 2: %s"):format(USED:format("player2", "player1"), USED:format("player2", "player1")))
  else is("an old app's own", 1, 1) end
end }
