-- an `if` straight in the program or in a thing looks only once, right when that begins. Told when that can't be what was meant.
local me = "tests/once"
local app = { name = "once", kit = 1, setup = function(app)
  app.setting { name = "x", kind = "number", start = 400, help = "Where it is." }
  app.setting { name = "hidden", kind = "yes or no", start = false, help = "Can't it be seen?" }
  app.setting { name = "name", kind = "text", start = "", help = "What it is called." }
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, first) outs[#outs + 1] = first end }
  app.word { name = "held", help = "Is that one held down?", example = "held a", takes = { { "which", "name" } },
    gives = "yes or no", changes = "always", run = function() return false end }
  app.word { name = "near", help = "Is somebody there?", gives = "yes or no", changes = "always", run = function() return false end }
  app.word { name = "nap", help = "Waits a little.", takes_time = true, run = function() app.wait(app.time(10, "ms")) end }
  app.word { name = "walk", help = "Goes on by one.", example = "walk 5", takes = { { "far", "any", maybe = true } }, sets = { "x" },
    run = function(who) who.x = who.x + 1 end }
  app.word { name = "bring", help = "Brings a thing.", example = "bring cat", takes = { { "what", "new thing" } },
    run = function(who, kind) return app.new(kind, who) end }
  app.word { name = "some", help = "Gives 3.", gives = "number", run = function() return 3 end }
end }
local LIVE = "This `%s` looks only once, right at the start. To do it each time it happens: `when %s`. To do it for as long as it lasts: `while %s`"
local VALUE = "This `%s` looks only once, right at the start, when %s, so the lines under it never run. To do it the moment that changes: `when %s`. To do it for as long as it's so: `while %s`"
local BOTH = ". Both go straight inside a thing or at the left edge."
local function live(line, test, how, under) return { ("remark line %d: " .. LIVE):format(line, how or "if", test, test) .. (under and BOTH or ""), not under and test or nil } end
local function still(line, test, value, how, under) return { ("remark line %d: " .. VALUE):format(line, how or "if", value, test, test) .. (under and BOTH or ""), not under and test or nil } end
local TOLD = {
  { "in the program", 'if held a\n  out 1', live(1, "held a") },
  { "in a thing", 'cat\n  if held a\n    out 1', live(2, "held a") },
  { "as it was typed", 'Cat\n  If Held a and   Yes\n    out 1', live(2, "Held a and   Yes", "If") },
  { "under another if", 'cat\n  if yes\n    if near\n      out 1', live(3, "near", "if", true) },
  { "under each", 'each (1, 2)\n  if near\n    out 1', live(2, "near", "if", true) },
  { "under tell", 'cat\n  lives = 1\ntell cat\n  if near\n    out lives', live(4, "near", "if", true) },
  { "in an else if", 'if no\n  out 1\nelse if near\n  out 2', live(3, "near", "else if") },
  { "next to and", 'n = 1\nif n is 1 and held a\n  out 1', live(2, "n is 1 and held a") },
  { "turned round", 'if not near\n  out 1', live(1, "not near") },
  { "after a word that takes no time", 'walk\nif near\n  out 1', live(2, "near") },
  { "a line above it that is off", '- wait 1s\nif near\n  out 1', live(2, "near") },
  { "after tell, which takes no time here", 'cat\n  teach purr\n    wait 1s\ntell cat purr\nif near\n  out 1', live(5, "near") },
  { "repeat while", 'repeat while near\n  out 1', { "remark line 1: This `repeat while` can only begin right at the start. To do it whenever it's so: `while near`", "near" } },
  { "a value that is still something else", 'lives = 3\nif lives is 0\n  out 1\nevery 1s\n  lives -= 1', still(2, "lives is 0", "`lives` is still 3") },
  { "less than", 'cat\n  lives = 3\n  if lives < 1\n    out 1\n  when near\n    lives -= 1', still(3, "lives < 1", "`lives` is still 3") },
  { "not", 'going = yes\nif not going\n  out 1\nwhen near\n  going = no', still(2, "not going", "`going` is still yes") },
  { "a yes or no by itself", 'over = no\nif over\n  out 1\nwhen near\n  over = yes', still(2, "over", "`over` is still no") },
  { "a text", 'mood = "Fine"\nif mood is "bad"\n  out 1\nwhen near\n  mood = "bad"', still(2, 'mood is "bad"', '`mood` is still "Fine"') },
  { "a value of the program, asked in a thing", 'score = 0\ncat\n  if score > 9\n    out 1\nwhen near\n  score += 10', still(3, "score > 9", "`score` is still 0") },
  { "two values with or", 'a = 1\nb = 2\nif a is 5 or b is 5\n  out 1\nwhen near\n  a = 5', still(3, "a is 5 or b is 5", "`a` is still 1") },
  { "two values with and", 'a = 1\nb = 2\nif a is 1 and b is 5\n  out 1\nwhen near\n  b = 5', still(3, "a is 1 and b is 5", "`b` is still 2") },
  { "a value everything has", 'cat\n  if x > 700\n    out 1\n  while yes\n    walk', still(2, "x > 700", "`x` is still 400") },
  { "changed from outside", 'cat\n  lives = 3\n  if lives is 0\n    out 1\nwhen near\n  cat.lives -= 1', still(3, "lives is 0", "`lives` is still 3") },
  { "an else if with a value", 'n = 1\nif n is 1\n  out 1\nelse if n is 2\n  out 2\nwhen near\n  n = 2', still(4, "n is 2", "`n` is still 1", "else if") },
}
local QUIET = {
  { "after a wait", 'wait 1s\nif near\n  out 1' },
  { "after a slow word", 'nap\nif near\n  out 1' },
  { "after a word of one's own that waits", 'teach rest\n  wait 1s\nrest\nif near\n  out 1' },
  { "after one that uses one that waits", 'teach rest\n  wait 1s\nteach sleep\n  rest\nsleep\nif near\n  out 1' },
  { "after one that waits, in a text", 'teach rest\n  wait 1s\n  give 1\nout "{rest}"\nif near\n  out 1' },
  { "after an if with a wait in it", 'n = some\nif n is 3\n  wait 1s\nif near\n  out 1' },
  { "under repeat", 'repeat\n  if near\n    out 1' },
  { "under repeat 3", 'repeat 3\n  if near\n    out 1' },
  { "under when", 'when near\n  if near\n    out 1' },
  { "under while", 'while near\n  if near\n    out 1' },
  { "under every", 'every 1s\n  if near\n    out 1' },
  { "under teach", 'teach look\n  if near\n    out 1\nlook' },
  { "under a word that brings a thing", 'cat\n  lives = 1\nbring cat\n  if near\n    out lives' },
  { "a value of the person's own with the name of a live word", 'near = yes\nif near\n  out 1' },
  { "a value from maths", 'lives = 3 * 1\nif lives is 0\n  out 1\nevery 1s\n  lives -= 1' },
  { "a value from an app", 'lives = some\nif lives is 0\n  out 1\nevery 1s\n  lives -= 1' },
  { "a value from two lines", 'lives = 3\nlives = 0\nif lives is 1\n  out 1\nevery 1s\n  lives -= 1' },
  { "a test that is yes", 'lives = 3\nif lives > 0\n  out 1\nevery 1s\n  lives -= 1' },
  { "a value nothing changes", 'debug = no\nif debug\n  out 1' },
  { "changed above by a taught word", 'lives = 3\nteach hurt\n  lives -= 3\nhurt\nif lives is 0\n  out 1' },
  { "changed above by a taught word, as a value", 'lives = 3\nteach hurt\n  lives -= 3\n  give 1\nn = hurt\nif lives is 0\n  out n' },
  { "changed above by a taught word, in a repeat", 'lives = 3\nteach hurt\n  lives -= 3\nrepeat 1\n  hurt\nif lives is 0\n  out 1' },
  { "changed above by a taught word, in an each", 'lives = 3\nteach hurt\n  lives -= 3\neach 1, 2\n  hurt\nif lives is 0\n  out 1' },
  { "changed by the if itself", 'lives = 3\nteach hurt\n  lives -= 3\n  give yes\nif hurt and lives is 0\n  out 1' },
  { "a thing that comes later, and a value of the program", 'score = 0\ncat\n  if score > 9\n    out 1\nwhen near\n  score += 10\n  bring cat' },
  { "a thing that comes later, and a value everything has", 'cat\n  if x > 700\n    out 1\n  while yes\n    walk\nwhen near\n  bring cat' },
  { "after a wait, with a value", 'lives = 3\nwait 1s\nif lives is 0\n  out 1\nevery 100ms\n  lives -= 1' },
  { "not done, at the start", 'done = no\nif not done\n  out 1\nwhen near\n  done = yes' },
  { "and with one that can't be known", 'a = some\nb = 2\nif a is 5 or b is 5\n  out 1\nwhen near\n  b = 5' },
  { "off, with a value", 'lives = 1\n- if lives is 0\n  out 1\nwhen near\n  lives -= 1' },
}
return { app = app, main = function(H)
  local list = {}
  for _, c in ipairs(TOLD) do
    local message, test = c[3][1], c[3][2]
    local fix = test and { "while " .. test } or nil
    if fix and c[1] ~= "repeat while" then fix[2] = "when " .. test end
    list[#list + 1] = { "once: " .. c[1], c[2], message, fix = c[1]:find("else if") and {} or fix, why = "it has to go somewhere else" }
  end
  H.planted(me, list)
  -- one that hangs on the answer says so, and one whose lines can surely never run doesn't
  for _, c in ipairs(TOLD) do
    local _, facts = H.compiler.compile(c[2], H.vocabulary(me))
    local hangs = not c[3][1]:find("is still", 1, true) or nil
    H.check("hangs on the answer: " .. c[1], facts.remarks[1].once == hangs, tostring(facts.remarks[1].once))
  end
  for _, c in ipairs(QUIET) do
    local ok, line, text = H.compiler.compile(c[2], H.vocabulary(me))
    H.check("not told: " .. c[1], ok, not ok and ("line %d: %s"):format(line, text))
  end
end }
