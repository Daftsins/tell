-- mistakes while a program runs: each is told once, with its line, in Tell's words, and nothing hangs or throws.
-- What is told before a program starts stands in planted.lua.
local me = "tests/mistakes"
local app = { name = "mistakes", kit = 1, setup = function(app)
  local plain = app.value { name = "plain", sort = "look" }
  app.value { name = "round", sort = "look" }
  app.setting { name = "x", kind = "number", start = 400, help = "Where it is." }
  app.setting { name = "name", kind = "text", start = "", help = "What it is called." }
  app.setting { name = "hidden", kind = "yes or no", start = false, help = "Can't it be seen?" }
  app.setting { name = "look", kind = "look", start = plain, help = "How it looks." }
  local lines = {}
  app.offers { name = "lines", run = function() return lines end }
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, ...) outs[#outs + 1] = table.concat({ ... }, " ") end }
  -- always shows what is so right now
  app.word { name = "sign", help = "Keeps a text up to date.", example = 'sign "{x}"', takes = { { "what", "live" } },
    run = function(_, fn) lines[#lines + 1] = fn end }
  app.on("after step", function() for _, fn in ipairs(lines) do app.peek(fn) end end)
  app.word { name = "bring", help = "Brings a thing.", example = "bring cat", takes = { { "what", "new thing" } },
    run = function(who, kind) return app.new(kind, who) end }
  app.word { name = "fold", help = "Holds lines.", opens = "fold",
    run = function(who, lines) if lines then lines(setmetatable({}, { __index = who })) end end }
  -- two with a mistake of their own
  app.word { name = "broken", help = "Breaks.", example = "broken 5", takes = { { "what", "any" } }, gives = "any",
    run = function(_, v) return v.x.y end }
  app.word { name = "empty", help = "Breaks.", run = function() local a; return a.x end }
  app.word { name = "huge", help = "Gives a long text.", gives = "text", run = function() return ("x"):rep(9000) end }
  -- as an app that asks something
  app.word { name = "fetch", help = "Gives it back a step later.", example = "fetch 3", takes = { { "what", "any" } },
    gives = "any", takes_time = true,
    run = function(_, v) app.waiting(); outs[#outs + 1] = "fetching"; app.frame(); return v end }
  -- the person's mistake, found that many functions of the app further in; and one that never finds its end
  app.word { name = "dig", help = "Digs.", example = "dig 3", takes = { { "deep", "number" } }, gives = "number",
    run = function(_, n) local function down(i) if i == 0 then app.fail("Nothing is down here.") end return 1 + down(i - 1) end return down(n) end }
  app.word { name = "sink", help = "Breaks.", gives = "number", run = function() local function down() return 1 + down() end return down() end }
  app.word { name = "nap", help = "Waits.", run = function() app.wait(app.time(10, "ms")) end }      -- it should say `takes_time`
end }
local AGAIN = "`f` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`."
local ZERO = "Nothing can be divided by 0."
local TIME = "This takes time, so it can't stand in a test or in a line that stays up to date. Do it first and give what comes back a name."
local LATER = "teach f\n  wait 10ms\n  give 1\n"
local MANY = "all = nothing\nrepeat 12000\n  all += 1\n"
local GOES = 'cat\n  teach go\n    out "cat"\n'
-- { name, program, what it says, what is told, steps, how far the processor's clock goes each time somebody asks }
local RUNS = {
  -- times
  { "every follows its value", 'n = 0\npace = 200ms\nevery pace\n  n += 1\n  out n\n  pace = 400ms', "1 2", "", 50 },
  { "every 0s", 'every 0s\n  out 1\nout 2', "2", "line 1: Every needs a time above 0s, and this is 0s." },
  { "every, back in time", 'every 1s - 3s\n  out 1', "", "line 1: Every needs a time above 0s, and this is -2s." },
  { "every, with a text", 'pace = "a"\nevery pace\n  out 1', "", "line 2: Every needs a time, like: every 2s" },
  { "every, that becomes 0s", 'pace = 100ms\nevery pace\n  out 1\n  pace = 0s', "1", "line 2: Every needs a time above 0s, and this is 0s." },
  { "wait, back in time", 'out 1\nwait -1s\nout 2', "1", "line 2: Wait can't go back in time, and this is -1s." },
  { "wait for a text", 'pause = "a"\nwait pause', "", 'line 2: Wait needs a time, like 2s, and this is the text "a".' },
  -- without an end
  { "two things that tell each other", 'cat\n  teach ping\n    tell dog pong\ndog\n  teach pong\n    tell cat ping\ntell cat ping\nout 1\nwait 100ms\nout 2', "1 2", "line 6: `ping` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`." },
  { "two whens that change one value", 'n = 0\nwhen n is 0\n  n = 1\nwhen n is 1\n  n = 0\nwait 100ms\nout 2', "2", "line 4: This `when` happens again and again and no time goes by. Put a `wait` in it." },
  { "a word that does itself, under an if", 'teach f n\n  if n > 0\n    f n + 1\nf 1\nout 2', "", "line 3: " .. AGAIN },
  { "a word that uses itself in maths", 'teach f n\n  if n > 0\n    give 1 + (f n)\n  give 0\nx = 1\nout (f x)', "", "line 3: " .. AGAIN },
  { "a word that uses itself in a text", 'teach f n\n  if n > 0\n    give "{f n}!"\n  give 0\nx = 1\nout "{f x}"', "", "line 3: " .. AGAIN },
  { "two words that use each other", 'teach f\n  g\nteach g\n  if yes\n    f\nf', "", "line 5: " .. AGAIN },
  -- what ends one may stand in another word, or be a mistake that an `else` waits for
  { "a word that ends by a mistake in another one", 'n = 0\nteach check\n  if n > 5\n    n = 1 / 0\nteach dig_on\n  n += 1\n  check\n  dig_on\ntry\n  dig_on\nelse\n  out it n', "Nothing can be divided by 0. 6", "" },
  { "a word that ends by a mistake of its own", 'n = 3\nteach down\n  n -= 1\n  out 6 / n\n  down\ntry\n  down\nelse\n  out it', "3 6 Nothing can be divided by 0.", "" },
  { "a word with the same values, that another one ends", 'left = 3\nteach check\n  left -= 1\n  if left < 0\n    left = 1 / 0\nteach f n\n  check\n  if n > 0\n    give (f n - 1)\n  give 1\ntry\n  out (f 2)\nelse\n  out it left', "Nothing can be divided by 0. -1", "" },
  { "a value from the round before", 'teach walk\n  first = yes\n  each (1, 4, 9) n\n    if not first\n      out n - last\n    last = n\n    first = no\nwalk', "3 5", "" },
  { "a value to change from the round before", 'when 1 is 1\n  k = 0\n  repeat 3\n    k += 1\n    if k > 1\n      n += 1\n      out n\n    else\n      n = 10', "11 12", "" },
  { "one that isn't there in the first round", 'every 10ms\n  each (1, 2) n\n    out last\n    last = n', "", "line 3: `last` has no value yet. If it may be missing, begin with `last = nothing`.", 3 },
  { "a line that gives itself its value, in a loop", 'teach f\n  repeat 2\n    n = n + 1\nf', "", "line 3: `n` has no value yet. Give it one first: `n = 0`" },
  { "in a `while`, whose names begin anew each round", 'teach f\n  k = 0\n  while k < 2\n    k += 1\n    out last\n    last = 5\nf', "", "line 5: `last` has no value yet. Give it one first: `last = 0`" },
  { "a word that uses itself and ends", 'teach f n\n  if n > 0\n    give 1 + (f (n - 1))\n  give 0\nout (f 900)', "900", "" },
  { "a word that tells itself and waits", 'n = 0\ncat\n  teach purr\n    n += 1\n    wait 100ms\n    tell cat purr\ntell cat purr\nwait 450ms\nout n', "5", "" },
  { "things that bring each other", 'cat\n  bring dog\ndog\n  bring cat\nbring cat\nout 1', "1", "line 2: Each new `dog` brought another, more than 150 deep, so no more of them come. For many of them, use `repeat` or `every`." },
  { "a test that never ends", 'teach f\n  n = 0\n  repeat while n >= 0\n    n += 1\n  give n > 0\nout 1\nwhen f\n  out 2', "1", "line 3: This has been going round for 5 seconds without an end.", 2, 0.06 },
  -- what takes time, in a test. The line is the one with the test
  { "a word with a wait, in a when", LATER .. 'when f is 1\n  out 1\nout 2', "2", "line 4: " .. TIME },
  { "a word with a wait, in a while", LATER .. 'while f is 1\n  out 1\nout 2', "2", "line 4: " .. TIME },
  { "a word with a wait, in a while in other lines", LATER .. 'repeat 1\n  out 2\n  while f is 1\n    out 1', "2", "line 6: " .. TIME },
  { "a word with a wait, in a live line", LATER .. 'out 2\nsign "{f}"', "2", "line 5: " .. TIME },
  { "a word in a word with a wait, in a when", LATER .. 'teach g\n  give f + 1\nwhen g is 2\n  out 1\nout 2', "2", "line 6: " .. TIME },
  { "a word with a while, in a when", 'n = 0\nteach f\n  while n < 3\n    n += 1\n  give 1\nwhen f is 1\n  out 1\nwait 100ms\nout n', "0", "line 6: " .. TIME },
  { "a word with a repeat that goes on, in a when", 'n = 0\nteach f\n  repeat\n    n += 1\n    if n > 5\n      give 1\nwhen f is 1\n  out 1\nout 2', "2", "line 7: " .. TIME },
  { "an app's word that takes time, in a when", 'when (fetch 3) is 3\n  out 1\nout 2', "2", "line 1: " .. TIME },
  { "the same in a while", 'while (fetch 3) is 3\n  out 1\nout 2', "2", "line 1: " .. TIME },
  { "the same in a while in other lines", 'repeat 1\n  while (fetch 3) is 3\n    out 1\nout 2', "", "line 2: " .. TIME },
  { "the same in a live line", 'sign "{fetch 3}"\nout 2', "2", "line 1: " .. TIME },
  { "done first, with a name", LATER .. 'x = f\nwhen x is 1\n  out x + (fetch 3)', "fetching 4", "" },
  { "in an if it is asked once", LATER .. 'if f is 1 and (fetch 3) is 3\n  out 2', "fetching 2", "" },
  -- once, and nothing goes on with a mistake
  { "the lines of a while", 'x = "a"\nwhile yes\n  out 1\n  y = x * 2', "1", 'line 4: Can\'t do the text "a" * the number 2. A text can\'t be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`' },
  { "the lines of a while in a repeat", 'x = "a"\nrepeat 1\n  while yes\n    out 1\n    y = x * 2', "1", 'line 5: Can\'t do the text "a" * the number 2. A text can\'t be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`' },
  { "the lines of an every", 'x = "a"\nevery 100ms\n  out 1\n  y = x * 2', "1 1 1 1", 'line 4: Can\'t do the text "a" * the number 2. A text can\'t be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`', 27 },
  { "a test that is a number", 'all = "a", 5\nx = all.1\nwhen x\n  out 1', "", 'line 3: A test is a yes or no, and this is the text "a". Compare it with something, like: is, >, <' },
  { "a test that is a number, in a while", 'all = "a", 5\nx = all.1\nwhile x\n  out 1', "", 'line 3: A test is a yes or no, and this is the text "a". Compare it with something, like: is, >, <' },
  { "a live line", 'x = 0\nsign "{5 / x}"\nwait 100ms\nx = 5', "", "line 2: " .. ZERO },
  -- values
  { "minus a time", 'x = 2s\nout -x (-2s)', "-2s -2s", "" },
  { "minus a text", 'x = "a"\ny = -x', "", 'line 2: Can\'t take the minus of the text "a".' },
  { "a number by 0", 'x = 5 / 0', "", "line 1: " .. ZERO },
  { "a time by 0", 'x = 2s / 0', "", "line 1: " .. ZERO },
  { "a time by 0s", 'x = 2s / 0s', "", "line 1: " .. ZERO },
  { "divided by 0 later", 'x = 5\nx /= 0', "", "line 2: " .. ZERO },
  { "a word that gives nothing back", 'teach f\n  if no\n    give 1\nx = f, 2\nout x.count (f) x', "2 nothing nothing, 2", "" },
  { "told by someone who doesn't know how many values", 'cat\n  teach go n\n    out "cat {n}"\ndog\n  teach go\n    out "dog"\neach (cat, dog)\n  tell it go', "cat nothing dog", "" },
  { "a list of 12000", MANY .. 'more = all + 1\nout all.count more.count', "12000 12001", "" },
  { "12000 things", 'n = 0\ncat\n  n += 1\nrepeat 12000\n  bring cat\neach cat\n  n += 1\nout n cat.count', "24000 12000", "" },
  { "a list of 1000 in one line", 'x = ' .. ("1, "):rep(999) .. '1\nout x.count', "1000", "" },
  { "nothing has no name", 'x = nothing\nout x.age', nil, "line 2: Nothing here has a `age`." },
  { "a text has nothing to change", 'cat\n  lives = 1\nx = "a"\nx.lives = 1', "", 'line 4: The text "a" has no `lives` to change.' },
  { "a thing that isn't there yet", 'cat\n  lives = 1\nout cat.lives\nbring cat', "", "line 3: There is no `cat` right now." },
  { "which of two", 'cat\n  lives = 1\nbring cat\nbring cat\nout cat.lives', "", "line 5: There are 2 `cat`s. Which one? Use `each cat`, or `it`." },
  { "nothing has no value", 'cat\n  lives = 1\nfound = nothing\nout found.lives', "", "line 4: `found` is nothing, so it has no `lives`." },
  { "nothing has nothing to change", 'cat\n  lives = 1\nfound = nothing\nfound.lives = 1', "", "line 4: `found` is nothing, so it has no `lives` to change." },
  { "nothing has nothing to add to", 'cat\n  lives = 1\nfound = nothing\nfound.lives += 1', "", "line 4: `found` is nothing, so it has no `lives` to change." },
  { "nothing in a thing", 'cat\n  lives = 1\ndog\n  prey = nothing\nwait 10ms\nout dog.prey.lives', "", "line 6: `dog.prey` is nothing, so it has no `lives`." },
  { "nothing in a thing, to change", 'cat\n  lives = 1\ndog\n  prey = nothing\nwait 10ms\ndog.prey.lives = 5', "", "line 6: `dog.prey` is nothing, so it has no `lives` to change." },
  { "nothing in its own lines", 'cat\n  lives = 1\ndog\n  prey = nothing\n  me.prey.lives = 5', "", "line 5: `me.prey` is nothing, so it has no `lives` to change." },
  { "nothing in a part", 'cat\n  lives = 1\ndog\n  tail\n    prey = nothing\nwait 10ms\nout dog.tail.prey.lives', "", "line 7: `tail.prey` is nothing, so it has no `lives`." },
  { "nothing that begins in a when", 'cat\n  lives = 1\nwhen 1 is 1\n  found = nothing\n  out found.lives', "", "line 5: `found` is nothing, so it has no `lives`." },
  { "nothing in a value of a word", 'cat\n  lives = 1\nteach f who\n  out who.lives\nf nothing', "", "line 4: `who` is nothing, so it has no `lives`." },
  { "nothing in a test", 'cat\n  lives = 1\ndog\n  prey = nothing\n  when prey.lives > 3\n    out 1', "", "line 5: `prey` is nothing, so it has no `lives`." },
  { "nothing in a text and in a sum", 'cat\n  lives = 1\nfound = nothing\ntry\n  out "{found.lives}"\nelse\n  out it\nout 1 + found.lives', "`found` is nothing, so it has no `lives`.", "line 8: `found` is nothing, so it has no `lives`." },
  { "nothing that `it` is", 'cat\n  lives = 1\nwhen 1 is 1\n  out it.lives', "", "line 4: `it` is nothing, so it has no `lives`." },
  { "nothing, and something kept in it", 'cat\n  bag = nothing\nfound = nothing\nfound.bag."a" = 1', "", "line 4: `found` is nothing, so it has no `bag`." },
  { "nothing further in, and something kept in it", 'cat\n  bag = nothing\ndog\n  prey = nothing\nwait 10ms\ndog.prey.bag."a" = 1', "", "line 6: `dog.prey` is nothing, so it has no `bag`." },
  { "nothing without a name", 'cat\n  lives = 1\nbag = nothing\nout bag.1.lives', "", "line 4: This is nothing, so it has no `lives`." },
  { "nothing without a name, in brackets", 'cat\n  lives = 1\nbag = nothing\nout (bag).lives', "", "line 4: This is nothing, so it has no `lives`." },
  { "nothing without a name, to change", 'cat\n  lives = 1\nbag = nothing\nbag.1.lives = 5', "", "line 4: Nothing has no `lives` to change." },
  { "the parts of nothing", 'found = nothing\nout found.count found.first found.1', "0 nothing nothing", "" },
  -- `tell` with nothing in the name: quiet, as in Tell 1.1, for here no app says `puts`. With one it is told: tests/cards.lua
  { "telling nothing", GOES .. 'prey = nothing\ntell prey go\nout 2', "2", "" },
  { "telling nothing, in a thing", GOES .. 'dog\n  prey = nothing\n  tell prey go\n  out 2', "2", "" },
  { "telling nothing, in a word", GOES .. 'dog\n  prey = nothing\n  teach hunt\n    tell prey go\n  hunt\nout 2', "2", "" },
  { "telling nothing, in a when", GOES .. 'when 1 is 1\n  prey = nothing\n  tell prey go', "", "" },
  { "telling nothing, and it goes on", GOES .. 'prey = nothing\ntry\n  tell prey go\nelse\n  out it', "", "" },
  { "telling nothing, and what gives it is turned off", GOES .. 'prey = nothing\n- prey = cat\ntell prey go', "", "" },
  { "telling nothing, and a line changes a value of it", GOES .. 'dog\n  prey = nothing\n  teach hunt\n    prey.lives = 5\n  tell prey go\ncat2\n  lives = 1', "", "" },
  { "a line that is off gave it", "- score = 5\nout score", "", "line 2: `score` has no value: line 1 gives it, and that line is off." },
  { "the same in a word, and the others go on", "teach double\n  - score = 5\n  out 2 * score\ncat\n  double\nout 1", "1", "line 3: `score` has no value: line 2 gives it, and that line is off." },
  { "a list that things join", GOES .. '  team += me\nteam = nothing\ntell team go\nout 2', "2", "" },
  { "a `when` gives it", GOES .. 'n = 0\nprey = nothing\nwhen n is 1\n  prey = cat\n  tell prey go\ntell prey go\nout 2\nn = 1', "2 cat", "" },
  { "another thing gives it", GOES .. '  dog.prey = me\ndog\n  prey = nothing\n  tell prey go\n  out 2', "2", "" },
  { "lines under a `tell` give it", GOES .. 'dog\n  prey = nothing\n  when 1 is 1\n    tell prey go\n    out 2\nwait 50ms\ntell dog\n  prey = cat', "2", "" },
  { "an item of it is given", GOES .. 'prey = nothing\ntell prey go\neach cat c\n  prey.1 = c\ntell prey go', "cat", "" },
  { "it is given by a text", GOES .. 'dog\n  prey = nothing\n  tell prey go\n  out 2\nwait 10ms\ndog."Prey" = cat', "2", "" },
  { "it may be given by a name that is worked out", GOES .. 'which = "prey"\ndog\n  prey = nothing\n  tell prey go\n  out 2\nwait 10ms\ndog.(which) = cat', "2", "" },
  { "the same in a text", GOES .. 'which = "prey"\ndog\n  prey = nothing\n  tell prey go\n  out 2\nwait 10ms\ndog."{which}" = cat', "2", "" },
  { "a list that got empty", GOES .. 'team = nothing\nteam += cat\nteam -= cat\ntell team go\nout 2', "2", "" },
  { "a list of nothing", GOES .. 'team = nothing, 1\nteam -= 1\nteam -= nothing\ntell team go\nout 2', "2", "" },
  { "nothing as a value of a word", GOES .. 'teach call who\n  tell who go\n  out 2\ncall nothing', "2", "" },
  { "nothing handed out by each", GOES .. 'each (nothing, cat) who\n  tell who go', "cat", "" },
  { "nothing in a value that isn't a name", GOES .. 'prey = nothing\ntell (prey) go\nout 2', "2", "" },
  { "a number has no value", 'cat\n  lives = 1\nfound = 5\nout found.lives', "", "line 4: The number 5 has no `lives`." },
  { "looking inside a number", 'bag = 5\nif bag has 5\n  out 1', "", "line 2: `has` looks inside a list, and this is the number 5." },
  { "telling a number", 'cat\n  teach go\n    out 1\neach (5, 6)\n  tell it go', "", "line 5: Only things can be told something, and this is the number 5." },
  { "every under a line that can't have it", 'fold\n  every 1s\n    out 1', "", "line 2: `every` can't go under this line." },
  -- right programs that look like a mistake: a guess about what was meant once refused them
  { "yes typed, and asked without quotes", 'answer = "Yes"\nif answer is yes\n  out 1', "", 'remark line 2: This is the text "Yes", and a text needs quotes. Compare it with "Yes".' },
  { "another text, compared with no", 'found = "Bob"\nif found is no\n  out 1\nout 2', "2", "" },
  { "found by a text", 'cost = nothing\ncost."apple" = 5\ncost."Pear" = 3\nwhat = "fig"\ncost.(what) = 9\ncost."apple" += 1\nout cost\nout cost."apple"\nout cost.(what)\nout cost."none"\nout cost.count\nout cost.names\nif cost has "fig" and not (cost has "Fig")\n  cost -= "fig"\nother = cost\nother."apple" = 100\nall = 0\neach cost\n  all += it\nout all\nif cost is other\n  out "same"\ncost -= "apple"\ncost -= "Pear"\nif cost is nothing\n  out "empty"',
    "apple 6, Pear 3, fig 9 6 9 nothing 3 apple, Pear, fig 9 empty", "" },
  { "one inside the other", 'box = nothing\nbox."a" = nothing\nin = nothing\nin."b" = 1\nbox."a" = in\nbox."a"."b" += 1\nout box."a"."b"\nout in."b"', "2 1", "" },
  { "a thing's own, found by a text", 'cat\n  ages = nothing\n  ages."Tom" = 3\nout cat.ages."Tom"', "3", "" },
  { "adding without a name", 'cost = nothing\ncost."a" = 1\ncost += 5', "", "line 3: What goes in here needs a name, like: `prices.\"apple\" = 5`" },
  { "a name in a list", 'bag = 3, 4\nbag."x" = 1\nout bag', "", "line 2: This is a list, so its items go by number, like `.1`, and not by \"x\"." },
  { "changing how many there are", 'cost = nothing\ncost."a" = 1\ncost.count = 5', "", "line 3: `count` can't be changed. It follows what is in here." },
  { "one that keeps growing", 'cost = nothing\nrepeat 30\n  cost."a" = cost\n  cost."b" = cost', "", "line 3: This got too big for the computer. Something keeps growing." },
  { "leaving a repeat", 'n = 0\nrepeat\n  n += 1\n  if n is 3\n    stop\nout n\neach 5, 6, 7\n  repeat 2\n    stop\n  if it is 7\n    stop\n  out it', "3 5 6", "" },
  { "nothing to leave", 'when 1 is 1\n  stop', "", "line 2: `stop` leaves the `repeat` or `each` it is in, and there is none around this line." },
  { "break", 'repeat 3\n  break', "", "line 2: `break` isn't Tell. Write `stop`." },
  { "try", 'try\n  out 5 / 0\nelse\n  out it\ntry\n  out 1\n  wait 100ms\n  out 2\nelse\n  out "no"\nout 3', "Nothing can be divided by 0. 1 2 3", "" },
  { "try, stop and give", 'each 1, 2, 3 n\n  try\n    if n is 2\n      stop\n    out n\n  else\n    out "no"\nteach half n\n  try\n    if n is 0\n      give "none"\n    give 10 / n\n  else\n    give "bad"\nout (half 2)\nout (half 0)\nout (half "a")', "1 5 none bad", "" },
  { "try in try", 'try\n  try\n    out 5 / 0\n  else\n    out "in"\n    out 5 / 0\nelse\n  out "outer"\ntry\n  n = 0\n  while n < 3\n    n += 1\n    wait 50ms\n    if n is 2\n      out "a" / 2\nelse\n  out "while"', "in outer while", "" },
  { "what goes wrong in the else", 'try\n  out 5 / 0\nelse\n  out 1\n  out 6 / 0', "1", "line 5: Nothing can be divided by 0." },
  { "try without else", 'try\n  out 1\nout 2', "", "line 1: `try` needs an `else` after it, with what to do when it goes wrong." },
  { "try at the end", 'try\n  out 1', "", "line 1: `try` needs an `else` after it, with what to do when it goes wrong." },
  { "try on one line", 'try out 1', "", "line 1: `try` stands alone on its line. What to try goes under it, moved in." },
  { "try and else if", 'try\n  out 1\nelse if 1 is 1\n  out 2', "", "line 3: After `try` comes a plain `else`. What went wrong is `it` there." },
  { "try turned off", '- try\n  out 1\n- else\n  out 2\nout 3\nif 1 is 1\n  out 4\n- else\n  out 5\n- if 1 is 1\n  out 6\n- else\n  out 7', "3 4", "" },
  { "catch", 'try\n  out 1\ncatch\n  out 2', "", "line 3: `catch` isn't Tell. Write `else`, right under the lines of the `try`." },
  { "the signs of maths", 'a = 2\nif a ≥ 2 and a≤2\n  out "yes ≥"\nif a ≥ 3\n  out "no"', "yes ≥", "" },
  { "a value called me", 'me = 5', "", 'line 1: `me` is one of Tell\'s own words. Pick another name.' },
  { "me as a word", 'teach me\n  out 1\nout 2', "", 'line 1: `me` is one of Tell\'s own words. Pick another name for the word.' },
  { "a value called stop", 'stop = 5', "", 'line 1: `stop` is one of Tell\'s own words. Pick another name.' },
  { "stop as a word", 'teach stop\n  out 1\nout 2', "", 'line 1: `stop` is one of Tell\'s own words. Pick another name for the word.' },
  { "stop with a value", 'repeat 2\n  stop 5', "", 'line 2: `stop` stands alone. It leaves the `repeat` or `each` it is in.' },
  { "stop as a value", 'x = stop\nout x', "", 'line 1: `stop` is in a strange place.' },
  { "me for one of a list", 'bag = 1, 2\neach bag me\n  out me', "", 'line 2: `me` is one of Tell\'s own words. Pick another name.' },
  { "me for a value of a word", 'teach f me\n  out me\nf 1', "", 'line 1: `me` is one of Tell\'s own words. Pick another name.' },
  { "me as a thing", 'me\n  x = 5', "", "line 1: `me` is one of Tell's own words. Pick another name for the thing." },
  { "use inside other lines", 'if 1 is 1\n  use "tools"', "", 'line 2: `use` stands at the left edge, with the name of a program in quotes, like: `use "tools"`' },
  { "powers", 'out 2 ^ 3\nout 2 ^ 3 ^ 2\nout -2 ^ 2\nout 2 * 3 ^ 2\nout 2 ^ -1\nx = 3\nout x ^ 2 + 1\nif x is 9 ^ 0.5\n  out "{x^2}"\nx ^= 3\nout x', "8 512 -4 18 0.5 10 9 27", "" },
  { "a power of nothing", 'x = 0\nout x ^ -1', "", "line 2: Nothing can be divided by 0." },
  { "half a power below 0", 'x = -8\nout x ^ 0.5', "", "line 2: -8 is below 0, so it only has whole powers, and this one is 0.5." },
  { "a power of a text", 'x = "a"\nout x ^ 2', "", "line 2: `^` is for two numbers, and this has the text \"a\"." },
  { "two stars", 'out 2 ** 3', "", "line 1: `**` isn't Tell. For a power, write `^`: `2 ^ 3`" },
  { "me at the left edge", 'out me', "", "line 1: `me` is the thing whose lines these are, and at the left edge there is none." },
  { "me, a thing and a name", 'last = nothing\ncard\n  n = 7\n  teach pick\n    last = me\ntell card pick\nwait 100ms\nout last.n\nif last is card\n  out 1', "7 1", "" },
  { "teach left out", 'rows = 4\nlength\n\nlength\n  long = rows * 2\n  out long', "", "line 2: `length` is a thing, so it does nothing here. To bring one, write `bring length`. If it's something to do, write `teach length` on line 4." },
  { "teach left out, and values", 'rows = 4\nlength rows\n\nlength\n  long = rows * 2\n  out long', "", "line 2: `length` is a thing, so it does nothing here. If it's something to do, write `teach length` on line 4." },
  { "teach left out, and tell tried", 'rows = 4\ntell length\n\nlength\n  long = rows * 2\n  out long', "", "line 2: Tell `length` to do what? `length` is a thing. If it's something to do, write `teach length` on line 4." },
  { "a number, compared with its text", 'answer = 5\nif answer is "5"\n  out 1', "", 'remark line 2: This is the number 5, and "5" in quotes is a text. Leave out the quotes.' },
  { "the same with is not", 'answer = 5\nif answer is not "5"\n  out 1', "1", 'remark line 2: This is the number 5, and "5" in quotes is a text. Leave out the quotes.' },
  { "a text, compared with its number", 'answer = "5"\nif answer is 5\n  out 1', "", 'remark line 2: This is the text "5", and 5 without quotes is a number. Compare it with "5".' },
  { "numbers and texts that aren't each other's", 'code = "007"\nif code is not 7\n  out 1\nn = 4\nif n is not "5"\n  out 2\nbag = 5, "5"\nbag -= "5"\nout bag.count\nif n is 5 - 1\n  out 3', "1 2 1 3", "" },
  { "yes in a list, with quotes", 'bag = no, "yes"\nif bag has "yes"\n  out 1\nbag -= "yes"\nout bag.count', "1 1", "" },
  { "a yes that isn't the text yet", 'ready = no\nif ready is not "yes"\n  out 1', "1", "" },
  { "a tell in a test", 'n = 0\ncat\n  teach get\n    n += 1\nteach f\n  tell cat get\n  give no\nwhen f\n  out 1\nout 2', "2", "line 6: A test is asked again and again, and so is a line that stays up to date, so nobody can be told something in it. Put the `tell` under a line of its own." },
  { "a value called contains", 'box\n  contains = 1, 2\nif box.contains has 2\n  out "yes"', "yes", "" },
  { "a value called equals", 'box\n  equals = 5\nif box.equals > 2\n  out "yes"', "yes", "" },
  { "a name after each that is a unit", 'each 1, 2, 3 day\n  out day', "1 2 3", "" },
  { "a value called until", 'until = 3\nrepeat until - 1\n  out 1', "1 1", "" },
  { "a value called until, after wait", 'until = 100ms\nwait until - 50ms\nout 1', "1", "" },
  { "a word that uses itself and ends by a value outside it", 'left = 3\nteach steps size\n  left -= size\n  if left > 0\n    give steps size + 1\n  give 1\nout (steps 1)', "3", "" },
  { "a list has no such value", 'cat\n  lives = 1\nx = 1, 2\nout x.lives', "", "line 4: A list has no `lives`. It has `count`, `first` and `last`, and each item goes by its number." },
  { "too big to count with", 'x = 10\nrepeat 400\n  x = x * 10', "", "line 3: This number got too big to count with." },
  { "a value everything has, changed to another sort", 'cat\n  word = "a"\n  x = word', "", 'line 3: `x` is always a number, and this is the text "a".' },
  { "the same from outside", 'cat\n  lives = 1\nword = "a"\ncat.x = word', "", 'line 4: `x` is always a number, and this is the text "a".' },
  { "the same, a text", 'cat\n  word = 2s\n  name = word', "", "line 3: `name` is always a text, and this is the time 2s." },
  { "the same, yes or no", 'cat\n  word = 1\n  hidden = word', "", "line 3: `hidden` is always yes or no, and this is the number 1." },
  { "the same, an app's own", 'cat\n  word = 1\n  look = word', "", "line 3: `look` is always a look, like plain, and this is the number 1." },
  { "a value of the program with that name can be anything", 'x = "a"\nout x', "a", "" },
  { "a number in the place of a text", 'cat\n  name = 5\n  out name', "5", "" },
  -- never Lua's words
  { "a text that doubles", 'x = "a"\nrepeat 100\n  x = "{x}{x}"', "", "line 3: This got too big for the computer. Something keeps growing." },
  { "a list that doubles", 'x = 1, 2\nrepeat 100\n  x += x\nout 1', "", "line 3: This got too big for the computer. Something keeps growing." },
  { "a number that is another one each time", 'x = 1\nevery 100ms\n  x += 1\n  if x < "a"\n    out 1', "", 'line 4: Can\'t compare the number 2 with the text "a" using `<`.' },
}
-- So many words in each other, and so many functions of an app, that the traceback of no Lua has them all: it shortens a long one, and the line of
-- the program is in the middle. `w30` does `w29`, and so on; line 2 is the one of `w1`, and what comes behind them begins on line 61.
local function words(what) local r = { "teach w1\n  " .. what } for i = 2, 30 do r[i] = ("teach w%d\n  give w%d"):format(i, i - 1) end return table.concat(r, "\n") .. "\n" end
local NUMBER = "This needs a number, and it is the text \"x\". For example: dig 3"
local DOWN, SUNK = "Nothing is down here.", "Something went wrong in `%s` itself. It isn't your mistake."
for _, c in ipairs {
  { "in a line", words "give dig 40" .. "out w30", "line 2: " .. DOWN },
  { "in a when", words "give dig 40" .. "when w30 is 1\n  out 1", "line 2: " .. DOWN },
  { "in a while", words "give dig 40" .. "while w30 is 1\n  out 1", "line 2: " .. DOWN },
  { "in a while in other lines", words "give dig 40" .. "repeat 1\n  while w30 is 1\n    out 1", "line 2: " .. DOWN },
  { "in the lines of a when", words "give dig 40" .. "when 1 is 1\n  out w30", "line 2: " .. DOWN },
  { "in an every", words "give dig 40" .. "every 20ms\n  out w30", "line 2: " .. DOWN },
  { "in the time of an every", words "give dig 40" .. "every w30\n  out 1", "line 2: " .. DOWN },
  { "in a thing", words "give dig 40" .. "cat\n  out w30", "line 2: " .. DOWN },
  { "in a word that is told", words "give dig 40" .. "cat\n  teach go\n    out w30\ntell cat go", "line 2: " .. DOWN },
  { "in a live line", words "give dig 40" .. 'sign "{w30}"', "line 2: " .. DOWN },
  { "in the test of an if", words "give dig 40" .. "if w30 is 1\n  out 1", "line 2: " .. DOWN },
  { "in a try, and then not in one", words "give dig 40" .. "try\n  out w30\nelse\n  out it\nout w30", "line 2: " .. DOWN, DOWN },
  { "in several", words "give dig 40" .. "when w30 is 1\n  out 1\nwhen (dig 40) is 1\n  out 1\ncat\n  when (dig 50) is 1\n    out 1", "line 2: " .. DOWN .. " | line 63: " .. DOWN .. " | line 66: " .. DOWN },
  { "in two whens at the left edge", 'a = "x"\nwhen (dig a) > 5\n  out 5\n\nwhen (dig a) > 6\n  out 6', ("line 2: %s | line 5: %s"):format(NUMBER, NUMBER) },
  { "in a test, an item of nothing", words "give found.lives" .. "cat\n  lives = 1\nfound = nothing\nwhen w30 is 1\n  out 1", "line 2: `found` is nothing, so it has no `lives`." },
  { "a word that breaks", words "give (broken 5)" .. "when w30 is 1\n  out 1", "line 2: " .. SUNK:format("broken") },
  { "takes time, and the line of the test is told", words "wait 1s\n  give 1" .. "when w30 is 1\n  out 1", "line 62: " .. TIME },
  { "takes time, and the live line is told", words "wait 1s\n  give 1" .. 'sign "{w30}"', "line 62: " .. TIME },
  { "a word that never comes back, in a line", "out 1\nx = sink\nout x", "line 2: " .. SUNK:format("sink"), "1" },
  { "a word that never comes back, in a when", "out 1\nwhen sink > 1\n  out 2", "line 2: " .. SUNK:format("sink"), "1" },
} do RUNS[#RUNS + 1] = { "far down, " .. c[1], c[2], c[4] or "", c[3], 4, bug = true } end
local function main(H)
  for _, c in ipairs(RUNS) do
    local name = "mistakes: " .. c[1]
    H.try(name, function()
      local T, told = H.small(me, c[2], c[5] or 30, c[6] or 0.0001, c.bug and function() end or nil)
      local got = table.concat(T.look("outs"), " ")
      H.check(name, told == c[4] and (not c[3] or got == c[3]), ("says `%s`, tells `%s`; it should be `%s`, `%s`"):format(got, told, tostring(c[3]), c[4]))
    end)
  end
  -- more in one place than Lua can take, each Lua in its own words. Only where a program is loaded from its text.
  local steps = {} for i = 0, 250 do steps[i + 1] = ("  "):rep(i) .. "repeat 1" end
  for name, c in pairs { ["3000 times or"] = { 2, "a = 1\nif a is 1" .. (" or a is 1"):rep(3000) .. "\n  out 1" }, ["600 values in a text"] = { 2, 'a = 1\nout "' .. ("{a}"):rep(600) .. '"' },
    ["250 lines, each under the other"] = { nil, table.concat(steps, "\n") .. "\n" .. ("  "):rep(251) .. "out 1" } } do
    H.try("mistakes: " .. name, function()
      local line, text = c[1], H.compiler.TOO_MUCH
      if H.load then local _; _, line, text = H.fresh(7, me):start(c[2]) end
      H.check("mistakes: " .. name, text == H.compiler.TOO_MUCH and (not c[1] or line == c[1]), ("line %s: %s"):format(tostring(line), tostring(text)))
    end)
  end
  H.try("mistakes: a live line works again", function()
    local T, _, run = H.small(me, RUNS.live, 1)
    local before = T.peek(T.look("lines")[1])
    for _ = 1, 10 do run:step() end
    H.check("mistakes: a live line works again", before == nil and T.peek(T.look("lines")[1]) == "1", tostring(before))
  end)
  -- what Lua says when Tell itself or an app is wrong goes to who made it, never to the person
  -- want: what the person reads. maker: what who wrote it reads, or how that begins
  local function bug(name, source, want, maker, wrong)
    H.try("mistakes: " .. name, function()
      local run, T, hears = H.fresh(7, me)
      local told, said = {}, nil
      hears.problem = function(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
      hears.bug = function(detail) said = tostring(detail) end
      if wrong then wrong(T) end
      run:start(source); run:step()
      H.check("mistakes: " .. name, table.concat(told, " | ") == want and tostring(said):find(maker, 1, true) ~= nil, table.concat(told, " | ") .. " / " .. tostring(said))
    end)
  end
  bug("a fault of Tell", RUNS.copy, "line 1: Tell itself went wrong here. It isn't your mistake.", "something odd", function(T) T.copy = function() error("attempt to do something odd") end end)
  bug("a word that takes time without saying so", RUNS.nap, "line 1: Something went wrong in `nap` itself. It isn't your mistake.", "mistakes, word `nap`: it let time go by, so it needs `takes_time = true`")
  bug("an app's word that breaks on a value", RUNS.breaks, "line 2: Something went wrong in `broken` itself. It isn't your mistake.", "mistakes, word `broken`: ")
  bug("an app's word that breaks without one", RUNS.empty, "line 1: Something went wrong in `empty` itself. It isn't your mistake.", "mistakes, word `empty`: ")
end
RUNS.live = 'x = 0\nsign "{5 / x}"\nwait 100ms\nx = 5'
RUNS.copy, RUNS.nap, RUNS.breaks, RUNS.empty = 'x = 5 + 1\nout x', 'nap', 'out 1\nx = broken 5\nout x', 'empty'
local small = { copy = RUNS.copy, nap = RUNS.nap, live = RUNS.live, breaks = RUNS.breaks, empty = RUNS.empty }
for _, c in ipairs(RUNS) do small[c[1]] = c[2] end
return { long = "long", app = app, small = { [me] = small }, main = main }
