-- what once went differently from one Lua to another, or from one run to the next. Small programs, all kept in this table.
local COUNTED = "teach counted\n  i = 0\n  repeat 20000\n    i += 1\n  give i is 20000\n"     -- long enough to take a breath in the middle
local P = {
  every_first = 'left = 3\nn = 0\nshow "{left} {n}"\nevery 500ms\n  if left > 0\n    left -= 1\nwhile left > 1\n  n += 1\n  wait 1s',
  when_first = 'left = 3\ndone = no\nn = 0\nshow "{left} {n}"\nwhen left is 1\n  done = yes\nevery 500ms\n  if left > 0\n    left -= 1\nwhile not done\n  n += 1\n  wait 1s',
  nothing_no = 'a = nothing\nb = no\nn = 0\nshow "{n}"\nif a is no\n  n += 1\nif no is a\n  n += 1\nif b is nothing\n  n += 1\nif nothing is b\n  n += 1\nif a is nothing\n  n += 10',
  signs = 'a = ","\nb = ".", "(", ")", "<", "=", "-", "+"\nn = 0\nshow "{n} {b.count} {b}"\nif a is ","\n  n += 1\nif "<" is "<"\n  n += 1\nif b has "("\n  n += 1\nif "is" is not "not"\n  n += 1',
  capitals = 'word = "Anna"\nshow "{word has \"an\"} {word has \"An\"} {word has \"nn\"}"',
  signs_apart = 'two "a" ","\ntwo "a" "."\ntwo "." 5\ntwo "(" ")"\ntwo "=" "-"',
  factorial = 'i = 0\nf = 1\nrepeat 25\n  i += 1\n  f = f * i\nshow "{f} {7 / 7}"',
  while_in_thing = COUNTED .. 'lamp\n  n = 0\n  show "{n}"\n  while counted and n < 3\n    n += 1',
  while_in_repeat = COUNTED .. 'n = 0\nrounds = 0\nshow "{rounds}"\nrepeat 2\n  n = 0\n  while counted and n < 3\n    n += 1\n  rounds += 1',
  slow_when = COUNTED .. 'n = 0\nshow "{n}"\nwhen counted\n  n += 1',
  endless = 'teach endless\n  i = 0\n  repeat while i >= 0\n    i += 1\n  give i > 0\nn = 0\nwhen endless\n  n += 1\nshow "{n}"',
  second_look = 'x = 5\nn = 0\nshow "{n}"\nrepeat 1\n  while x > 3\n    wait 100ms\n    n += 1\nevery 250ms\n  x = "a"',
  children = 'x = 5\nn = 0\nshow "{n}"\nrepeat 1\n  while x > 3\n    while yes\n      n += 1\n      wait 100ms\nevery 250ms\n  x = "a"',
  line_when = 'n = 0\nx = "a"\n\n\nwhen x > 3\n  n = 1\nshow "{n}"',
  line_while = 'n = 0\nx = "a"\nshow "{n}"\nrepeat 2\n  n += 1\n  while x > 3\n    n += 1',
  line_while_thing = 'cat\n  mood = "a"\n  while mood > 3\n    mood = "b"',
  it_stays = COUNTED .. 'found = nothing\nshow "{found}"\ndog\n  n = 1\ncat\n  while finds dog and counted\n    found = it\nbird\n  n = 0\n  while counted\n    n += 1',
  it_nothing = 'n = 1\nfound = 1\nshow "{found}"\nwhen n is 1\n  found = it',
  line_give = 'x = "a"\nteach high\n  y = x\n  give y > 3\nif high\n  x = "b"',
  values = 'goto = 1\nbreak = 2\nin = 3\nglobal = 4\ngoto += 1\nbreak += 1\nin += 1\nglobal += 1\nshow "{goto} {break} {in} {global}"',
  every_value = 'and2 = 0\ndo = 1\nelseif = 1\nend = 1\nfalse = 1\nfor = 1\nfunction = 1\nlocal = 1\nnil = 1\nreturn = 1\nthen = 1\ntrue = 1\nuntil = 1\nshow "{do + elseif + end + for + function + local + nil + return + then + until}"',
  thing = 'until\n  goto = 2\n  goto += 1\nuntil.goto += 1\nshow "{until.goto} {until.count}"',
  two_values = 'score = 0\nscroe = 1\nlives = 3\nshow "{score} {lives}"\nlivse = 2',
  value_and_word = 'score = 0\nlives = 3\nteach shwo\n  score = 1\nlivse = 2\nshow "{score} {lives}"',
  -- what is the same has no difference, and what is small keeps its own
  down_to_0 = 'n = 1\nrepeat 10\n  n -= 0.1\nm = 3\nrepeat 30\n  m -= 0.1\nshow "{n} {m} {n is 0}"',
  up_to_0 = 'n = -1\nrepeat 10\n  n += 0.1\nm = 1\nrepeat 10\n  m += -0.1\nk = 1\nrepeat 10\n  k = -0.1 + k\nshow "{n} {m} {k}"',
  in_one_line = 'show "{0.3 - 0.1 - 0.2} {0.1 + 0.2 - 0.3} {-0.3 + 0.1 + 0.2}"',
  time_to_0 = 't = 1s\nrepeat 10\n  t -= 0.1s\nu = -1s\nrepeat 10\n  u += 0.1s\nshow "{t} {u} {t is 0s}"',
  mixed_to_0 = 't = 3drops - 0.3s\nshow "{t}"',
  by_what_is_0 = 'n = 1\nrepeat 10\n  n -= 0.1\nshow "{n}"\nx = 1 / n',
  by_a_time_of_0 = 't = 1s\nrepeat 10\n  t -= 0.1s\nshow "{t}"\nx = 1s / t',
  small_stays = 'a = 0.0000000000005 - 0.0000000000003\nb = 1.00000000001 - 1 > 0\nc = 0.0000000000005s - 0.0000000000003s\nd = 0.0000000000000001 + 0\nshow "{a} {b} {c} {d}"',
  big_stays = 'a = 9007199254740992 - 9007199254740991\nb = 4000000000000.5 - 4000000000000\nshow "{a} {b}"',
  two_things = 'cat\n  teach purr\n    x = 1\n  teach purr\n    x = 2\ndog\n  teach bark\n    x = 1\n  teach bark\n    x = 2',
}
-- two stand-ins for what an app brings: a word that keeps a text up to date, and a test that finds something (`it`)
local app = { name = "differences", kit = 1, setup = function(app)
  local lines = {}
  app.offers { name = "shows", run = function() local r = {} for i, fn in ipairs(lines) do r[i] = app.peek(fn) or "" end return r end }
  app.unit { name = "drop", shown = "drops", seconds = function() return 0.1 end }
  app.word { name = "show", help = "Keeps a text up to date.", example = 'show "{n}"', takes = { { "what", "live" } },
    run = function(_, fn) lines[#lines + 1] = fn end }
  app.word { name = "two", help = "Shows two values.", example = "two 1 2", takes = { { "one", "shown" }, { "other", "shown" } },
    run = function(_, a, b) lines[#lines + 1] = function() return a .. "~" .. b end end }
  app.word { name = "finds", help = "Is there one?", example = "finds cat", takes = { { "what", "thing" } }, finds = true,
    run = function(_, kind) return app.items(kind)[1] end }
end }
local function main(H)
  -- plays P[name]; the processor's clock goes up `tick` seconds each time somebody asks. Gives the screen and the problems.
  local function play(name, steps, tick)
    local run, T, hears = H.fresh(7, "tests/differences", { patience = H.ticking(tick) })
    local problems = {}
    hears.problem = function(line, text) problems[#problems + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
    hears.remark = function(line, text) problems[#problems + 1] = ("remark line %d: %s"):format(line, text) end
    local ok, line, text = run:start(P[name])
    if not ok then return "", ("line %d: %s"):format(line, text) end
    for _ = 1, steps do run:step() end
    return T.shown(), table.concat(problems, " | ")
  end
  local function expect(what, name, steps, tick, screen, problems)
    what = "differences: " .. what
    H.try(what, function()
      local s, p = play(name, steps, tick)
      H.check(what, s == screen and p == (problems or ""), ("shows `%s`, problems `%s`; it should be `%s`, `%s`"):format(s, p, screen, problems or ""))
    end)
  end
  local BREATH = 0.06                                                -- more than the 0.05 s after which a calculation takes a breath
  local FIVE = "This has been going round for 5 seconds without an end."
  local TEXT = 'Can\'t compare the text "a" with the number 3 using `>`.'

  expect("whole numbers don't wrap round", "factorial", 1, nil, "15511210043330986055303168 1")
  local ZERO = "Nothing can be divided by 0."
  expect("what is the same has no difference, down", "down_to_0", 1, nil, "0 0 yes")
  expect("what is the same has no difference, up", "up_to_0", 1, nil, "0 0 0")
  expect("what is the same has no difference, in one line", "in_one_line", 1, nil, "0 0 0")
  expect("what is the same has no difference, times", "time_to_0", 1, nil, "0s 0s yes")
  expect("what is the same has no difference, a time in two units", "mixed_to_0", 1, nil, "0s")
  expect("nothing can be divided by what is 0", "by_what_is_0", 1, nil, "0", "line 5: " .. ZERO)
  expect("nor by a time that is 0", "by_a_time_of_0", 1, nil, "0s", "line 5: " .. ZERO)
  expect("small numbers keep their difference", "small_stays", 1, nil, "0.0000000000002 yes 0.0000000000002s 0.0000000000000001")
  expect("big numbers keep their difference", "big_stays", 1, nil, "1 0.5")
  expect("a slow test of a while in a thing", "while_in_thing", 200, BREATH, "3")
  expect("a slow test of a while in a repeat", "while_in_repeat", 400, BREATH, "2")
  expect("a slow test of a when", "slow_when", 200, BREATH, "1")
  expect("what a slow test is about", "it_stays", 100, BREATH, "dog")
  expect("`it` of a test that is about nothing", "it_nothing", 1, nil, "nothing")
  expect("an endless test is told", "endless", 2, BREATH, "0", "line 3: " .. FIVE)
  expect("a mistake in a later look is told", "second_look", 60, nil, "2", "line 5: " .. TEXT)
  expect("a mistake ends the lines it started", "children", 120, nil, "3", "line 5: " .. TEXT)
  expect("the line of a mistake in when", "line_when", 2, nil, "0", "line 5: " .. TEXT)
  expect("the line of a mistake in while", "line_while", 2, nil, "1", "line 6: " .. TEXT)
  expect("the line of a mistake in a while of a thing", "line_while_thing", 2, nil, "", "line 3: " .. TEXT)
  expect("the line of a mistake in give", "line_give", 2, nil, "", "line 4: " .. TEXT)
  expect("at one moment, `every` goes before a `while` looks again", "every_first", 130, nil, "0 1")
  expect("at one moment, `when` goes before a `while` looks again", "when_first", 130, nil, "0 1")
  expect("nothing isn't no, both ways round", "nothing_no", 1, nil, "10")
  expect("a text that looks like a sign is a text", "signs", 1, nil, "4 7 ., (, ), <, =, -, +")
  expect("`has` in a text looks at capitals", "capitals", 1, nil, "no yes yes")
  expect("two texts that look like signs", "signs_apart", 1, nil, "a~, | a~. | .~5 | (~) | =~-")
  expect("values named with Lua's words", "values", 1, nil, "2 3 4 5")
  expect("all of Lua's words as values", "every_value", 1, nil, "10")
  expect("a thing named with Lua's word", "thing", 1, nil, "4 1")
  expect("two slips in values", "two_values", 1, nil, "0 3", "remark line 2: `scroe` gets a value, but nothing ever uses it. Did you mean `score`? | remark line 5: `livse` gets a value, but nothing ever uses it. Did you mean `lives`?")
  expect("a slip in a word and one in a value", "value_and_word", 1, nil, "0 3", "remark line 3: Nothing ever does or tells `shwo`, so these lines would never run. Did you mean `show`? | remark line 5: `livse` gets a value, but nothing ever uses it. Did you mean `lives`?")
  expect("the first of two things with a mistake", "two_things", 1, nil, "", "line 4: `teach purr` is here twice.")
end
return { long = "longest", app = app, small = { ["tests/differences"] = P }, main = main }
