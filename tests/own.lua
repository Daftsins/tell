-- inside a thing its own value comes first, whatever the left edge has: the ones every thing has, and the ones its lines give.
local me = "tests/own"
local app = { name = "own", kit = 1, setup = function(app)
  app.setting { name = "x", kind = "number", start = 0, help = "Where it is." }
  app.setting { name = "word", kind = "text", start = "", help = "What it says." }
  app.setting { name = "sky", kind = "number", start = 1, whole = true, help = "One for the whole program." }
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, ...) outs[#outs + 1] = table.concat({ ... }, " ") end }
  app.word { name = "fold", help = "Its lines change what it opened, and nothing else.", opens = "fold",
    run = function(who, lines) lines(setmetatable({}, { __index = who })) end }
end }
-- { name, program, what it says }. The left edge always has an `x` of 100 too.
local RUNS = {
  { "read", 'x = 100\nball\n  out x', "0" },
  { "set", 'x = 100\nball\n  every 100ms\n    x = 7\nwait 150ms\nout x ball.x', "100 7" },
  { "changed", 'x = 100\nball\n  every 100ms\n    x += 5\nwait 250ms\nout x ball.x', "100 10" },
  { "in a text", 'x = 100\nball\n  out "at {x + 1}"', "at 1" },
  { "in a when", 'x = 100\nball\n  when x > 9\n    out "there {x}"\n  every 100ms\n    x += 5', "there 10" },
  { "in a while", 'x = 100\nball\n  while x < 10\n    x += 5\nwait 200ms\nout x ball.x', "100 10" },
  { "in a word the thing was taught", 'x = 100\nball\n  teach roll n\n    x += n\n    give x\n  out (roll 3) (roll 4)', "3 7" },
  { "under tell", 'x = 100\nball\n  lives = 1\ntell ball\n  x += 5\n  out x lives\nwait 10ms\nout x ball.x', "5 1 | 100 5" },
  { "under each, in a thing", 'x = 100\nball\n  each 1, 2\n    x += it\n  out x', "3" },
  { "a text", 'word = "program"\nball\n  when x is 0\n    word = "mine"\n    out word\nwait 10ms\nout word ball.word', "mine | program mine" },
  { "one its own lines gave", 'best = 100\nball\n  score = 1\n  when score is 1\n    score += 1\n    out score\nwait 10ms\nout best ball.score', "2 | 100 2" },
  { "a name after teach still wins", 'x = 100\nball\n  teach roll x\n    x += 1\n    out x\n  roll 50\n  out x', "51 | 0" },
  { "a name after each still wins", 'x = 100\nball\n  each (8, 9) x\n    out x\n  out x', "8 | 9 | 0" },
  { "the left edge means the program's", 'x = 100\nball\n  lives = 1\nx += 1\nwhen x is 101\n  x += 1\n  out x', "102" },
  { "from outside", 'x = 100\nball\n  lives = 1\nwait 10ms\nball.x += x\nout x ball.x', "100 100" },
  { "a word taught at the left edge means the program's", 'x = 100\nteach more\n  x += 1\n  out x\nball\n  more\n  out x', "101 | 0" },
  { "the program's own, that things don't have", 'score = 100\nball\n  when x is 0\n    score += 1\nwait 10ms\nout score', "101" },
  { "one there is only one of", 'sky = 5\nball\n  when sky is 5\n    sky += 1\n    out sky\nwait 10ms\nout sky', "6 | 6" },
  { "one there is only one of, given in a thing", 'ball\n  sky = 5\n  out sky\ncube\n  out sky\nwait 10ms\nout sky', "5 | 5 | 5" },
  { "one there is only one of, that nobody gave", 'ball\n  out sky\nout sky', "1 | 1" },
  { "under a word that opens lines", 'ball\n  fold\n    x = 99\n    out x\n    x += 1\n    out "{x}"\n  out x', "99 | 100 | 0" },
  { "under a word that opens lines, in a thing that gives it too", 'ball\n  x = 1\n  fold\n    x = 99\n    out x\n  out x', "99 | 1" },
  { "a value of the thing, under a word that opens lines", 'ball\n  lives = 3\n  fold\n    lives -= 1\n    out lives\n  out lives', "2 | 2" },
  { "one there is only one of, under a word that opens lines", 'ball\n  fold\n    sky = 7\n  out sky', "7" },
  { "a name of a word, under a word that opens lines", 'ball\n  teach roll x\n    fold\n      x += 1\n      out x\n  roll 4', "5" },
  { "with `me`, a value that comes later", 'ball\n  every 100ms\n    out me.lives\n  wait 250ms\n  lives = 5', "5 | 5" },
  { "with `me`, in a word of the thing", 'ball\n  teach say_it\n    out me.lives\n  every 100ms\n    say_it\n  wait 250ms\n  lives = 5', "5 | 5" },
  { "with `me`, a part and what it has", 'ball\n  wheel\n    size = 1\n  me.wheel.size += 4\n  out me.wheel.size me.wheel.count me.x', "5 1 0" },
  { "with `me`, under a word that opens lines", 'ball\n  fold\n    x = 9\n    out me.x\n  out x', "9 | 0" },
  { "a text of its own", 'ball\n  word = "a"\n  when x is 0\n    out "{word}!"', "a!" },
}
local ONCE = "remark line 3: This `if` looks only once, right at the start, when `x` is still 0, so the lines under it never run. To do it the moment that changes: `when x > 50`. To do it for as long as it's so: `while x > 50`"
local function nothing(name) return ("Inside `ball`, `%s` is its own already, so this changes nothing. To use the one at the left edge, give that one another name."):format(name) end
local PLANTED = {
  { "own: an if about its own value", 'x = 100\nball\n  if x > 50\n    out 1\n  every 1s\n    x += 5', ONCE, fix = { "when x > 50", "while x > 50" } },
  { "own: an if, and only the program's changes", 'x = 100\nball\n  if x is 0\n    out 1\nevery 1s\n  x += 5', "no mistake", why = "it is right" },
  { "own: x = x in a when", 'x = 100\nball\n  when x is 0\n    x = x', "remark line 4: " .. nothing "x", why = "the name is the person's to pick" },
  { "own: x = x straight in the thing", 'x = 100\nball\n  x = x', "remark line 3: " .. nothing "x", why = "the name is the person's to pick" },
  { "own: a value the program has too", 'Score = 100\nball\n  Score = 5', "line 3: The program has a `Score` already, on line 1. Pick another name for the one of `ball`.", why = "the name is the person's to pick" },
  { "own: x = x * 2 does something", 'x = 100\nball\n  when x is 0\n    x = x * 2', "no mistake", why = "it is right" },
  { "own: a name after teach", 'x = 100\nball\n  teach roll x\n    x = x\n    out x\n  roll 1', "no mistake", why = "both are that name" },
  { "own: at the left edge", 'x = 100\nwhen x is 100\n  x = x', "no mistake", why = "not in a thing" },
  { "own: the wrong sort", 'x = "a"\nball\n  when word is ""\n    x = "b"', 'line 4: `x` is always a number, and this is the text "b".', why = "Tell can't know which number" },
}
local small = {}
for _, c in ipairs(RUNS) do small[c[1]] = c[2] end
return { app = app, small = { [me] = small },
  main = function(H)
    for _, c in ipairs(RUNS) do
      H.try("own: " .. c[1], function()
        local T, told = H.small(me, c[2], 30)
        local got = table.concat(T.look("outs"), " | ")
        H.check("own: " .. c[1], got == c[3] and told == "", ("says `%s` and should say `%s`, problems `%s`"):format(got, c[3], told))
      end)
    end
    H.planted(me, PLANTED)
  end }
