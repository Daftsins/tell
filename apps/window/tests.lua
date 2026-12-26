-- what the tests run for the window: its words, its two pages (CARD.md, WORDS.md) and the first 10 minutes. The player has
-- tests/player.sh, because it needs a process of its own.
local TOOLS = {                                                      -- { name, program, seconds, options, what comes out }
  { "a sum", 'a = ask "First?"\nb = ask "Second?"\nprint a + b', 2, { answers = "12|30" }, "  0.00  asks: First?\n  0.02  screen: \n  0.53  asks: Second?\n  1.05  42" },
  { "a quiz with quotes around the number", 'answer = ask "2 + 3?"\nif answer is "5"\n  print "right"', 1, { answers = "5" }, "  0.00  asks: 2 + 3?\n  0.02  screen: \n? line 2: This is the number 5, and \"5\" in quotes is a text. Leave out the quotes." },
  { "a note in Hz", 'midi = ask "Note?"\nprint (rounded (440 * 2 ^ ((midi - 69) / 12)) 2) (rounded (midi / 12) down)\nprint (rounded 2.1 up) (rounded -0.3 up) (rounded -2.7 down) (rounded 2.71828 3) (root 9)', 1, { answers = "60" }, "  0.00  asks: Note?\n  0.02  screen: \n  0.53  261.63 5\n  0.53  3 0 -3 2.718 3" },
  { "a quiz", 'answer = ask "2 + 2?"\nif answer is 4\n  print "right"\nelse\n  print "wrong"', 1, { answers = "4" }, "  0.00  asks: 2 + 2?\n  0.02  screen: \n  0.53  right" },
  { "things wait for the values they use", 'speed = ask "How fast?"\ngoal = 3\nball\n  x = 100 + speed\n  print x\nwhen speed > goal\n  print "fast"', 1, { answers = "5" }, "  0.00  asks: How fast?\n  0.02  screen: \n  0.53  105\n  0.53  fast" },
  { 'every at the left edge waits for the question', 'gap = ask "How many?"\nevery gap * 100ms\n  print "tick {gap}"', 1, { answers = "2" }, '  0.00  asks: How many?\n  0.02  screen: \n  0.73  tick 2\n  0.93  tick 2' },
  { 'a value given under an if after a question', 'level = ask "Level?"\nif level is "hard"\n  speed = 8\nelse\n  speed = 3\nenemy\n  print 100 * speed', 1, { answers = "hard" }, '  0.00  asks: Level?\n  0.02  screen: \n  0.53  800' },
  { 'a value that is given again by a question', 'speed = 1\nspeed = ask "How fast?"\nball\n  print "pace {speed * 2}"', 1, { answers = "7" }, "  0.00  asks: How fast?\n  0.00  pace 2\n  0.02  screen: " },
  { 'a quiz, and what follows its score', 'score = 0\neach (1, 2) n\n  a = ask "{n} + 1?"\n  if a is n + 1\n    score += 1\nwhen score is 1\n  print "first!"\ncat\n  print "cat"', 2, { answers = "2|3" }, '  0.00  asks: 1 + 1?\n  0.00  cat\n  0.02  screen: \n  0.53  asks: 2 + 1?\n  0.53  first!' },
  { 'a question in a taught word', 'teach setup\n  lives = ask "Lives?"\nlives = 0\nsetup\nplayer\n  print "hp {lives}"', 1, { answers = "4" }, "  0.00  asks: Lives?\n  0.00  hp 0\n  0.02  screen: " },
  { 'a value that comes after a wait and a question', 'print "Welcome!"\nwait 100ms\nn = ask "N?"\ncat\n  print n * 2', 1, { answers = "4" }, '  0.00  Welcome!\n  0.02  screen: \n  0.10  asks: N?\n  0.62  8' },
  { 'a when about the answer, in a round of questions', 'repeat\n  command = ask "What now?"\n  if command is "quit"\n    stop\nwhen command is "look"\n  print "You see a door."', 2, { answers = "look|quit" }, '  0.00  asks: What now?\n  0.02  screen: \n  0.53  asks: What now?\n  0.53  You see a door.' },
  { 'a sum of two questions', 'total = 0\na = ask "a?"\nb = ask "b?"\ntotal = a * b\nbill\n  print "total {total}"', 2, { answers = "3|4" }, "  0.00  asks: a?\n  0.00  total 0\n  0.02  screen: \n  0.53  asks: b?" },
  { 'a menu that is a word doing itself', 'best = 0\nteach menu\n  c = ask "play or quit?"\n  if c is "play"\n    best = ask "Score?"\n    menu\nmenu\nwhen best > 5\n  print "new best!"', 2, { answers = "play|9|quit" }, '  0.00  asks: play or quit?\n  0.02  screen: \n  0.53  asks: Score?\n  1.05  asks: play or quit?\n  1.05  new best!' },
  { "things beside a loop without an end", "n = 0\nrepeat\n  n += 1\n  wait 10s\ncat\n  print \"cat {n}\"\nwhen n > 0\n  print \"when\"", 2, {  }, "  0.00  cat 1\n  0.00  when\n  0.02  screen: " },
  { "things beside a fast loop without an end, in a taught word", "n = 0\nteach play\n  repeat\n    n += 1\nplay\ncat\n  print \"cat {n}\"", 2, {  }, "  0.00  cat 1\n  0.02  screen: " },
  { "a total of questions without an end", "total = 0\nrepeat\n  total += ask \"Price?\"\nshop\n  print \"open {total}\"", 2, { answers = "4" }, "  0.00  asks: Price?\n  0.00  open 0\n  0.02  screen: \n  0.53  asks: Price?" },
  { "commands without an end", "repeat\n  command = ask \"What now?\"\nparrot\n  print command", 2, { answers = "hi" }, "  0.00  asks: What now?\n  0.02  screen: \n  0.53  asks: What now?\n  0.53  hi" },
  { "a value that can't come any more in a loop without an end", "wait 100ms\nif yes is no\n  best = 3\nrepeat\n  wait 10s\nboard\n  teach show_best\n    print best\n  print \"board\"\n  show_best", 2, {  }, "  0.02  screen: \n  0.10  board\n! line 8: `best` has no value yet. If it may be missing, begin with `best = nothing`." },
  { "a thing that uses a thing that waits", "name = ask \"Name?\"\nhero\n  title = \"Sir {name}\"\nboard\n  print hero.title", 2, { answers = "Bob" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  Sir Bob" },
  { "a when about a thing that waits", "n = ask \"How many?\"\nenemy\n  hp = n\nwhen enemy.count is 0\n  print \"you win!\"\nwhen enemy.count is 1\n  print \"one\"", 2, { answers = "5" }, "  0.00  asks: How many?\n  0.02  screen: \n  0.53  one" },
  { "two things that use each other, and one waits", "n = ask \"N?\"\nann\n  a = n\n  teach see\n    print bob.b\nbob\n  b = 2\n  print ann.a", 2, { answers = "5" }, "  0.00  asks: N?\n  0.02  screen: \n  0.53  5" },
  { "tell a thing before its value is there", "tell cat hello\nname = ask \"Name?\"\ncat\n  owner = name\n  teach hello\n    print \"meow\"", 2, { answers = "Bob" }, "! line 4: `name` has no value yet. If it may be missing, begin with `name = nothing`.\n  0.00  meow\n  0.00  asks: Name?\n  0.02  screen: " },
  { "a value that is there isn't waited for, also in a round of questions", "total = 0\nrepeat 2\n  price = ask \"Price?\"\n  total += price\nbill\n  print \"bill {total}\"", 2, { answers = "2|3" }, "  0.00  asks: Price?\n  0.00  bill 0\n  0.02  screen: \n  0.53  asks: Price?" },
  { "a question that goes wrong in a try", "total = 0\nrepeat 2\n  try\n    total += (ask \"Price?\") * 2\n  else\n    print \"no number\"\nshop\n  print \"open {total}\"\nrepeat\n  wait 1s", 2, { answers = "4|x" }, "  0.00  asks: Price?\n  0.00  open 0\n  0.02  screen: \n  0.53  asks: Price?\n  1.05  no number" },
  { "a when sees each round of a repeat", "n = 0\nrepeat\n  n += 1\n  if n is 5\n    stop\nwhen n is 2\n  print \"two\"\ncat\n  print \"cat {n}\"", 2, {  }, "  0.00  cat 1\n  0.02  two\n  0.02  screen: " },
  { "a loop in a try that a mistake ends", "try\n  repeat\n    n = ask \"N?\"\n    print 10 / n\nelse\n  name = \"Bob\"\ncat\n  print \"cat {name}\"", 1, { answers = "0" }, "  0.00  asks: N?\n  0.02  screen: \n  0.53  cat Bob" },
  { "while yes in a taught word has no end", "wait 100ms\nif no\n  best = 3\nteach play\n  while yes\n    wait 1s\nplay\nboard\n  print \"board {best}\"", 1, {  }, "  0.02  screen: \n! line 9: `best` has no value yet. If it may be missing, begin with `best = nothing`." },
  { "questions under while yes", "total = 0\nwhile yes\n  total += ask \"Price?\"\nshop\n  print \"open {total}\"", 1, { answers = "4" }, "  0.00  open 0\n  0.00  asks: Price?\n  0.02  screen: \n  0.53  asks: Price?" },
  { "questions under while yes in a taught word, with brackets", "total = 0\nteach sell\n  while (yes)\n    total += ask \"Price?\"\nsell\nshop\n  print \"open {total}\"", 1, { answers = "4" }, "  0.00  open 0\n  0.00  asks: Price?\n  0.02  screen: \n  0.53  asks: Price?" },
  { "what tells everyone waits for all of them", "name = ask \"Name?\"\nhero\n  title = \"Sir {name}\"\n  teach show_it\n    print title\nboard\n  tell everyone show_it", 1, { answers = "Bob" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  Sir Bob" },
  { "a question in one branch, a loop without an end in the other", "total = 0\nkind = \"b\"\nif kind is \"a\"\n  repeat\n    wait 1s\nelse\n  price = ask \"Price?\"\n  total += price\nbill\n  print \"bill {total}\"", 1, { answers = "5" }, "  0.00  asks: Price?\n  0.00  bill 0\n  0.02  screen: " },
  { "a part of a part waits too", "name = ask \"Name?\"\ncar\n  wheel\n    bolt\n      print \"bolt {name}\"", 1, { answers = "Bob" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  bolt Bob" },
  { "telling a word that uses an answer waits for it", "name = ask \"Who?\"\ncat\n  teach greet\n    print \"hi {name}\"\ndog\n  tell cat greet", 1, { answers = "Ann" }, "  0.00  asks: Who?\n  0.02  screen: \n  0.53  hi Ann" },
  { "make waits for what the new thing uses", "speed = ask \"How fast?\"\nevery 300ms\n  make coin\ncoin\n  print \"speed {speed}\"", 1, { answers = "7" }, "  0.00  asks: How fast?\n  0.02  screen: \n  0.83  speed 7" },
  { "a thing that shows is there during a round that a stop ends", "gold = 0\nrepeat\n  command = ask \"What now?\"\n  if command is \"quit\"\n    stop\n  gold += 10\npurse\n  show \"gold {gold}\"", 2, { answers = "dig|quit" }, "  0.00  asks: What now?\n  0.02  screen: gold 0\n  0.53  asks: What now?\n  0.53  screen: gold 10" },
  { "a thing that can end the round it is in", "secs = 0\nlives = 1\nrepeat\n  secs += deltatime\n  if lives is 0\n    stop\nprint \"over\"\nplayer\n  begun = secs\n  print \"here\"\n  when key space\n    lives -= begun * 0 + 1", 1, { keys = "space@0.5" }, "  0.00  here\n  0.02  screen: \n  0.55  over" },
  { "a living thing beside a quiz of two questions", "score = 0\nrepeat 2\n  a = ask \"2+2?\"\n  score += a\nplayer\n  show \"score {score}\"", 2, { answers = "4|5" }, "  0.00  asks: 2+2?\n  0.02  screen: score 0\n  0.53  asks: 2+2?\n  0.53  screen: score 4\n  1.05  screen: score 9" },
  { "a when that makes a thing during a round", "score = 0\nrepeat\n  c = ask \"cmd?\"\n  if c is \"quit\"\n    stop\n  score += 1\nwhen score is 2\n  make star\nstar\n  print \"star at {score}\"", 2, { answers = "a|b|c" }, "  0.00  asks: cmd?\n  0.02  screen: \n  0.53  asks: cmd?\n  1.05  asks: cmd?\n  1.05  star at 2\n  1.58  asks: cmd?" },
  { "a thing with a repeat of its own during a round", "score = 0\nrepeat\n  c = ask \"cmd?\"\n  if c is \"quit\"\n    stop\n  score += 1\nheart\n  print \"heart\"\n  repeat\n    wait 300ms\n    print \"tick {score}\"", 1, { answers = "a|b" }, "  0.00  asks: cmd?\n  0.00  heart\n  0.02  screen: \n  0.30  tick 0\n  0.53  asks: cmd?\n  0.60  tick 1\n  0.90  tick 1" },
  { "a board beside questions one below the other", "score = 0\na = ask \"2+2?\"\nif a is 4\n  score += 1\nb = ask \"3*3?\"\nif b is 9\n  score += 1\nboard\n  show \"score {score}\"\n  when score is 1\n    print \"one point!\"\n  when score is 2\n    print \"two points!\"", 2, { answers = "4|9" }, "  0.00  asks: 2+2?\n  0.02  screen: score 0\n  0.53  asks: 3*3?\n  0.53  one point!\n  0.53  screen: score 1\n  1.05  two points!\n  1.05  screen: score 2" },
  { "a while with questions in a taught word", "lives = 3\nteach play\n  while lives > 0\n    a = ask \"1+1?\"\n    if a is not 2\n      lives -= 1\nplay\nhearts\n  print \"hearts {lives}\"\n  when lives is 2\n    print \"careful\"", 1, { answers = "1|2" }, "  0.00  hearts 3\n  0.00  asks: 1+1?\n  0.02  screen: \n  0.53  careful\n  0.53  asks: 1+1?" },
  { "a question in the branch that is taken", "saved = no\nif saved\n  name = \"Bob\"\nelse\n  name = ask \"Name?\"\nhero\n  print \"hero {name}\"", 1, { answers = "Ann" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  hero Ann" },
  { "two ifs, and the second one asks", "lucky = 1\nif lucky is 6\n  prize = \"car\"\nif lucky is 1\n  prize = ask \"Which?\"\nboard\n  print prize", 1, { answers = "cup" }, "  0.00  asks: Which?\n  0.02  screen: \n  0.53  cup" },
  { "a try that fails, and asks", "parts = 0\ntry\n  part = 100 / parts\nelse\n  part = ask \"How big?\"\nboard\n  print part * 2", 1, { answers = "4" }, "  0.00  asks: How big?\n  0.02  screen: \n  0.53  8" },
  { "an each with nothing in it, and then a question", "bag = nothing\neach bag\n  best = it\nbest = ask \"Best?\"\nboard\n  print best", 1, { answers = "a" }, "  0.00  asks: Best?\n  0.02  screen: \n  0.53  a" },
  { "a word with a value of the same name", "teach greet name\n  name += \"!\"\n  print name\ngreet \"x\"\nname = ask \"Who?\"\ncat\n  print \"cat {name}\"\ndog\n  greet \"dog\"", 1, { answers = "Ann" }, "  0.00  x!\n  0.00  asks: Who?\n  0.00  dog!\n  0.02  screen: \n  0.53  cat Ann" },
  { "a value that can't come any more, beside a game that goes on", "on = yes\nteach play\n  while on\n    wait 1s\nwait 100ms\nif no\n  best = 3\nplay\nboard\n  print \"board {best}\"", 1, {  }, "  0.02  screen: \n! line 10: `best` has no value yet. If it may be missing, begin with `best = nothing`." },
  { "what uses a thing that is made already", "coin\n  if golden is yes\n    print \"gold\"\nhero\n  every 500ms\n    print coin.count\ngolden = nothing\nrepeat 2\n  make coin\n  wait 700ms\ngolden = yes", 1.6, {  }, "  0.02  screen: \n  0.50  1\n  1.00  2\n  1.50  2" },
  { "a word done by its name gives a value", "old_game = no\nif old_game\n  player_name = \"old\"\nif not old_game\n  run \"setup\"\nteach setup\n  player_name = ask \"name?\"\nsign\n  print \"hello {player_name}\"", 1, { answers = "Bob" }, "  0.00  asks: name?\n  0.02  screen: \n  0.53  hello Bob" },
  { "a word done by its name uses a value", "n = ask \"n?\"\nteach double\n  give n * 2\nbox\n  result = run \"double\"\n  print result", 1, { answers = "4" }, "  0.00  asks: n?\n  0.02  screen: \n  0.53  8" },
  { "what a thing asks for itself is waited for", "dog\n  print \"hi {cat.name}\"\ncat\n  name = ask \"Cat?\"\n  print \"I am {name}\"\nwhen cat.name is \"Tom\"\n  print \"Tom!\"", 1, { answers = "Tom" }, "  0.00  asks: Cat?\n  0.02  screen: \n  0.53  I am Tom\n  0.53  hi Tom\n  0.53  Tom!" },
  { "a thing that goes on for ever, and its first answer", "cat\n  name = ask \"Cat?\"\n  repeat\n    wait 1s\ndog\n  print cat.name", 1, { answers = "Tom" }, "  0.00  asks: Cat?\n  0.02  screen: \n  0.53  Tom" },
  { "things that use each other, and a chain to a question", "ann\n  a = 1\n  print bob.b\nbob\n  b = 2\n  print ann.a\nbird\n  see = dog.owner\n  print \"bird {see}\"\ndog\n  owner = cat.name\ncat\n  name = ask \"Cat?\"", 1, { answers = "Tom" }, "  0.00  1\n  0.00  2\n  0.00  asks: Cat?\n  0.02  screen: \n  0.53  bird Tom" },
  { "a value of a thing that can't come any more", "cat\n  if no\n    name = \"x\"\n  repeat\n    wait 1s\ndog\n  print cat.name", 1, {  }, "! line 7: `cat.name` has no value yet. If it may be missing, begin with `name = nothing` in `cat`.\n  0.02  screen: " },
  { "rules above the thing's own value", "print \"start\"\nplayer\n  when lives is 0\n    print \"game over\"\n  lives = 2\n  repeat 2\n    wait 500ms\n    lives -= 1", 2, {  }, "  0.00  start\n  0.02  screen: \n  1.00  game over" },
  { "two that use each other, and an answer", "name = ask \"Name?\"\nplayer\n  lives = 3\n  print \"level {board.level}\"\nboard\n  level = 1\n  print \"{name} has {player.lives}\"", 1, { answers = "Tom" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  Tom has 3\n  0.53  level 1" },
  { "a value of a thing in the branch that isn't taken", "cat\n  if no\n    name = \"Tom\"\n  else\n    print \"no name\"\n  repeat\n    wait 1s\ndog\n  print \"n {cat.name}\"", 1, {  }, "  0.00  no name\n! line 9: `cat.name` has no value yet. If it may be missing, begin with `name = nothing` in `cat`.\n  0.02  screen: " },
  { "an earlier round gave its value", "cat\n  each (1, 2, 3) n\n    if n > 1\n      print \"before {last}\"\n    last = n", 1, {  }, "  0.00  before 1\n  0.00  before 2\n  0.02  screen: " },
  { "a value that may be missing begins with nothing", "player\n  best = nothing\n  if best is nothing or 5 > best\n    best = 5\n  print best", 1, {  }, "  0.00  5\n  0.02  screen: " },
  { "a line that is off gives nothing", "best = 5\nplayer\n  print best\n  - best = 3", 1, {  }, "  0.00  5\n  0.02  screen: " },
  { "a line of the program waits for what a thing asks", "cat\n  name = ask \"Cat?\"\n  wait 1s\nprint \"the cat is {cat.name}\"\nprint \"end\"", 1, { answers = "abc" }, "  0.00  asks: Cat?\n  0.02  screen: \n  0.55  the cat is abc\n  0.55  end" },
  { "each thing's own answer", "cat\n  name = ask \"Cat?\"\neach cat\n  print it.name", 1, { answers = "abc" }, "  0.00  asks: Cat?\n  0.02  screen: \n  0.55  abc" },
  { "a text typed for a number", "total = 0\ntry\n  total += ask \"Price?\"\nelse\n  print it\nprint total\nt = \"a\"\nt += 5\nprint t \"P: \" + 5", 1, { answers = "abc" }, "  0.00  asks: Price?\n  0.02  screen: \n  0.53  The text \"abc\" can't be added to a number. If there is a number in it, `.number` gives it.\n  0.53  0\n  0.53  a5 P: 5" },
  { "a list in a list", "bag = 3, 1\nbag += 4, 5\nprint bag bag.count\nrows = nothing\nrows += \"Ann\", 12\nprint rows", 1, {  }, "  0.00  3, 1, (4, 5) 3\n  0.00  (Ann, 12)\n  0.02  screen: " },
  { "what every thing has isn't waited for", "lamp\n  wait 1s\n  color = red\nif lamp.color is white\n  print \"white\"\nprint \"go\"", 1, {  }, "  0.00  white\n  0.00  go\n  0.02  screen: " },
  { "a when about a place that changes", "apple\n  repeat\n    move down 200 500ms\n    y = 0\nbasket\n  when apple.y > 450\n    print \"low\"", 0.9, {  }, "  0.02  screen: \n  0.43  low" },
  { "a value of a thing that begins with nothing", "cat\n  name = nothing\n  wait 500ms\n  name = \"Tom\"\ndog\n  if cat.name is nothing\n    print \"not yet\"\n  when cat.name is \"Tom\"\n    print \"now\"", 1, {  }, "  0.00  not yet\n  0.02  screen: \n  0.50  now" },
  { "what changes while a sum waits", "score = 0\ncat\n  wait 1s\n  points = 5\ndog\n  repeat 5\n    wait 100ms\n    score += 1\nscore += cat.points\nprint score", 1.2, {}, "  0.02  screen: \n  1.02  10" },
  { "a value that is off beside a word", "- score = 1\nteach score\n  print 2\nscore", 0.5, {}, "  0.00  2\n  0.02  screen: " },
  { "a word that is off beside a value", "hop = 1\n- teach hop\n  print 2\nprint hop", 0.5, {}, "  0.00  1\n  0.02  screen: " },
  { "a line that stays up to date looks again", "cat\n  name = ask \"Cat?\"\nshow \"the cat is {cat.name}\"", 1, { answers = "Tom" }, "  0.00  asks: Cat?\n  0.02  screen: \n  0.53  screen: the cat is Tom" },
  { "a while about its own answer", "cat\n  speed = ask \"How fast?\"\n  while yes\n    x += speed\n    wait 10s\nwait 1s\nprint cat.x", 1.2, { answers = "5" }, "  0.00  asks: How fast?\n  0.02  screen: \n  1.00  385" },
  { "a when and an every about its own answer", "cat\n  name = ask \"Name?\"\n  every 400ms\n    print \"I am {name}\"\n  when yes\n    print \"hi {name}\"", 1.4, { answers = "Tom" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  hi Tom\n  0.93  I am Tom\n  1.33  I am Tom" },
  { "a thing gives the program's value under an if", "winner = nothing\nann\n  points = 7\n  if points > 5\n    winner = \"ann\"\nwait 100ms\nprint winner", 0.5, {  }, "  0.02  screen: \n  0.10  ann" },
  { "a value in a word that not every way gives", "teach price_of age\n  if age < 6\n    p = 0\n  else if age > 60\n    p = 4\n  give p\nprint (price_of 70)\nprint (price_of 30)", 0.5, {  }, "  0.00  4\n! line 6: `p` has no value yet. If it may be missing, begin with `p = nothing`.\n  0.02  screen: " },
  { "a value that a when may still give", "level = 2\nif level is 1\n  weapon = \"stick\"\nwhen key a\n  weapon = \"sword\"\n  print \"took {weapon}\"\nwhen weapon is \"sword\"\n  print \"got it\"", 1, { keys = "a@0.5" }, "  0.02  screen: \n  0.53  took sword\n  0.53  got it" },
  { "a value that its own rule may still give", "cat\n  if no\n    mood = \"sad\"\n  every 300ms\n    mood = \"glad\"\ndog\n  print cat.mood", 0.5, {  }, "  0.02  screen: \n  0.30  glad" },
  { "lines under tell may give a value later", "cat\n  if no\n    food = \"x\"\n  when food is \"fish\"\n    print \"yum\"\nwait 500ms\ntell cat\n  food = \"fish\"\nwait 100ms", 1, {}, "  0.02  screen: \n  0.50  yum" },
  { "a when that alone gives what it waits for", "if no\n  lives = 3\nwhen lives is 0\n  print \"again\"\n  lives = 3\nprint \"end\"", 0.5, {}, "  0.00  end\n! line 3: `lives` has no value yet. If it may be missing, begin with `lives = nothing`.\n  0.02  screen: " },
  { "a line that is off gives nothing later", "cat\n  if no\n    a = 1\n  every 1s\n    - a = 5\n    print \"e\"\n  when a is 5\n    print \"x\"", 0.5, {}, "! line 7: `cat.a` has no value yet. If it may be missing, begin with `a = nothing` in `cat`.\n  0.02  screen: " },
  { "nothing and a number are no sum", "n = \"abc\".number\ntry\n  print n + 1\nelse\n  print it\nbag = nothing\nbag += 1\nprint bag.count", 0.5, {}, "  0.00  Can't do nothing + the number 1.\n  0.00  1\n  0.02  screen: " },
  { "an item of a list that begins in a word", "teach go n\n  if n > 1\n    bag = 1, 2\n    price = nothing\n  bag.2 = 5\n  price.\"fig\" = 3\n  each bag\n    print it\n  print price\ngo 2\ngo 1", 0.5, {}, "  0.00  1\n  0.00  5\n  0.00  fig 3\n! line 5: `bag` has no value yet. If it may be missing, begin with `bag = nothing`.\n  0.02  screen: " },
  { "a name with spaces", 'name = ask "Name?"\nprint "hi {name}!" name.count', 1, { answers = "Ann B" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  hi Ann B! 5" },
  { "an empty answer", 'name = ask "Name?"\nif name is ""\n  print "nobody"', 1, { answers = "" }, "  0.00  asks: Name?\n  0.02  screen: \n  0.53  nobody" },
  { "no answer", 'name = ask "Name?"\nprint name', 1, {}, "  0.00  asks: Name?\n  0.02  screen: " },
  { "two that ask at once", 'cat\n  a = ask "Cat?"\n  print "cat {a}"\ndog\n  b = ask "Dog?"\n  print "dog {b}"', 2, { answers = "1|2" },
    "  0.00  asks: Cat?\n  0.02  screen: \n  0.53  cat 1\n  0.53  asks: Dog?\n  1.05  dog 2" },
  { "one that asks and is taken away", 'cat\n  a = ask "Cat?"\n  print a\ndog\n  b = ask "Dog?"\n  print b\nwait 200ms\neach cat\n  remove it', 2, { answers = "1|2" },
    "  0.00  asks: Cat?\n  0.02  screen: \n  0.20  asks: Dog?\n  0.72  1" },
  { "a question in lines that are stopped", 'n = 0\nwhile n is 0\n  a = ask "One?"\n  print a\nwait 200ms\nn = 1\nb = ask "Two?"\nprint b', 2, { answers = "1" },
    "  0.00  asks: One?\n  0.02  screen: \n  0.20  asks: Two?\n  0.72  1" },
  { "several values", 'print 1 (rounded 2.7) "a" (2 > 1)\nn = random 1 6\nif n >= 1 and n <= 6 and n is rounded n\n  print "a die"', 0.1, {}, "  0.00  1 3 a yes\n  0.00  a die\n  0.02  screen: " },
  { "the background a thing gave", 'cat\n  background = red\n  print background\ndog\n  print background\nwait 10ms\nprint background', 0.1, {}, "  0.00  red\n  0.00  red\n  0.02  red\n  0.02  screen: " },
  { "a game", 'score = 0\nshow "score {score}"\ncat\n  while key right\n    move right 10\n  when key space\n    say "hop"\n    jump\ncoin\n  x = 500\n  when touches cat\n    score += 1\n    print "got it"\n    remove', 2, { keys = "right@0.5-1,space@1.5" },
    "  0.02  screen: score 0\n  0.67  got it\n  0.67  screen: score 1\n  1.53  cat says: hop" },
  { "restart", 'print "a"\nwait 100ms\nrestart', 1, {}, "  0.00  a\n  0.02  screen: \n  0.10  restart" },
}
-- the programs a Claude wrote that had only the two pages (tests/fresh/): their inputs are those of the
-- tasks. Where the task's input follows what is on the screen (6, 14), it is what that gave with the numbers `random` has here
local presses = {} for i = 0, 120 do presses[#presses + 1] = ("space@%g"):format(8 + i / 10) end
local MORE = {
  ["r1/1_hello"] = { 3, answers = "Tom|York" }, ["r1/2_vowels"] = { 2, answers = "OUR Blue Igloo" }, ["r1/3_prices"] = { 5, answers = "1.50|3|0.75|2.25|0" },
  ["r1/4_password"] = { 2, answers = "elephants" }, ["r1/5_walls"] = { 13, keys = "up@0.5-2,down@2.5-5,left@5.5-8,right@8.5-12" },
  ["r1/6_crossing"] = { 7, keys = "up@0.5,up@0.7,up@0.9,up@1.1,up@1.3,up@1.5,up@2.97,up@3.18,up@3.38,up@3.58,up@5.22,up@5.42,up@5.63,up@5.85" }, ["r1/7_reaction"] = { 7, keys = "space@5.5" },
  ["r1/8_prize"] = { 17, clicks = "200,300@0.5,400,300@3,600,300@5.5,200,300@9,400,300@11.5,600,300@14", keys = "r@8" },
  ["r1/9_leap"] = { 2, answers = "1900" }, ["r1/10_room"] = { 3, answers = "3.5|2" }, ["r1/11_alphabet"] = { 5, answers = "Tom|Tim|Ann|Sue|Eva" },
  ["r1/12_fuel"] = { 4, answers = "120|5.5|1.8" }, ["r1/13_balloon"] = { 21, keys = table.concat(presses, ",") },
  ["r1/14_letters"] = { 20.5, keys = "a@1,x@2,h@3,f@4,s@5,n@6,b@8" }, ["r1/16_lander"] = { 4 },
}
local ANSWERS = { { "12", 12 }, { " 12 ", 12 }, { "-3.5", -3.5 }, { "0", 0 }, { "0.5", 0.5 }, { "007", "007" }, { "-07", "-07" }, { "123456789012345", 123456789012345 }, { "1234567890123456", "1234567890123456" },
  { "", "" }, { "0x10", "0x10" }, { "inf", "inf" }, { "1e5", "1e5" }, { "3 cats", "3 cats" }, { "yes", "yes" }, { "1,000", "1,000" }, { "1,5", 1.5 }, { "-92,25", -92.25 } }
local ONE = 'a = ask "?"\nprint a'
local TIME = "line 1: This takes time, so it can't stand in a test or in a line that stays up to date. Do it first and give what comes back a name."
local WRONG = { { 'when (ask "x?") is 3\n  print 1', TIME }, { 'while (ask "x?") is 3\n  print 1', TIME }, { 'show "{ask 5}"', TIME } }
local USES = { 'when key a\n  show "a"', 'when key a\n  show "b"', 'when key a\n  show "b"\nball\n  x = mouse.x', 'show "a"' }
local PLANTED = {
  { "window: ask without quotes", "ask What is your name", 'line 1: Text needs quotes: `name = ask "What is your name"`', fix = { 'name = ask "What is your name"' } },
  { "window: ask without quotes, with a name", "who = ask What is your name", 'line 1: Text needs quotes: `who = ask "What is your name"`', fix = { 'who = ask "What is your name"' } },
  { "window: ask and nowhere to put it", 'ask "Who?"', 'line 1: `ask` is a value. Use it somewhere, like: `name = ask "Who?"`', fix = { 'name = ask "Who?"' } },
  { "window: ask what?", "name = ask", 'line 1: `ask` needs a value after it. For example: name = ask "What is your name?"', why = "it is an example" },
  { "window: print without quotes", "print hello there", 'line 1: Text needs quotes: `print "hello there"`', fix = { 'print "hello there"' } },
  { "window: print what?", "print", 'line 1: `print` needs a value after it. For example: print "hello"', why = "it is an example" },
  { "window: there is no sound yet", 'sound "a"', "line 1: There is no word `sound`. Tell\'s window makes no sounds.", why = "there is nothing like it" },
}

-- ---------------------------------------------------------------- the pages
local CARD, WORDS, LIBRARY, FIRST = "CARD.md", "apps/window/WORDS.md", "apps/library/WORDS.md", "apps/window/FIRST.md"
-- One page: A4 with edges of 20 mm and text of 10 pt is 257 mm / 4.2 mm lines of 170 mm / 1.75 mm letters
local HIGH, WIDE = 60, 95
-- names that only stand in examples on WORDS.md
local EXAMPLES = "answer score bag cat coin bill part tip star moon a"

local function length(s) return select(2, s:gsub("[^\128-\191]", "")) end
local function rows(s, wide)                                         -- how many lines it takes when it is wrapped
  local n, at = 1, 0
  for w in s:gmatch("%S+") do
    local l = length(w)
    if at > 0 and at + 1 + l > wide then n, at = n + 1, l else at = at + (at > 0 and 1 or 0) + l end
  end
  return n
end
-- a page: its blocks of code (a blank line ends one), what stands in backticks, how high it is, and a line the window can't draw
local function page(source)
  local p, code = { blocks = {}, spans = {}, high = 0 }, nil
  local n = 0
  for l in source:gmatch("(.-)\n") do
    n = n + 1
    local c = l:match("^    (.+)$")
    if c then
      if not code then code = {}; p.blocks[#p.blocks + 1] = code end
      code[#code + 1] = c
      p.high = p.high + 1
      if length(l) > WIDE then p.wrong = n end
    else
      code = nil
      p.high = p.high + (l:find("^%- ") and rows(l:sub(3), WIDE - 2) or rows(l, WIDE))
      if not (l == "" or l:find("^## ?%S") or l:find("^# %S") or l:find("^%- %S") or l:find("^[%a`]")) or l:find("**", 1, true) or l:find("](", 1, true) then p.wrong = n end
      if select(2, l:gsub("`", "")) % 2 == 1 then p.wrong = n end
      for s in l:gmatch("`([^`]*)`") do p.spans[#p.spans + 1] = s end
    end
  end
  for i, b in ipairs(p.blocks) do p.blocks[i] = table.concat(b, "\n") end
  return p
end
local function names_in(code, into)                                  -- every name in it, also those between { and } in a text
  local r = into or {}
  code = code:gsub('"([^"]*)"', function(s) local inside = " " for x in s:gmatch("{([^}]*)}") do inside = inside .. x .. " " end return inside end)
  for w in code:gmatch("[%a_][%w_]*") do r[w:lower()] = true end
  return r
end
local function names_on(p) local r = {} for _, list in ipairs { p.spans, p.blocks } do for _, s in ipairs(list) do names_in(s:gsub("%d+m?s%f[%W]", " "), r) end end return r end
local function sorted(t) local r = {} for w in pairs(t) do r[#r + 1] = w end table.sort(r) return r end
local function brings(T)                                             -- every word, name and value of an app
  local r = {}
  for _, list in ipairs { T.words, T.values, T.settings } do for w in pairs(list) do r[w] = true end end
  return r
end
local function steps_of(source)                                      -- FIRST.md: { title, says, code }
  local r = {}
  for l in source:gmatch("(.-)\n") do
    local n, title = l:match("^## (%d+) · (.+)$")
    if n then r[#r + 1] = { number = tonumber(n), title = title, says = "", code = "" }
    elseif #r > 0 and l:find("^    ") then r[#r].code = r[#r].code .. l:sub(5) .. "\n"
    elseif #r > 0 then r[#r].says = r[#r].says .. l .. "\n" end
  end
  return r
end
local OF_TEXTS = { count = true, first = true, last = true, letters = true, words = true, lines = true, number = true }

local function pages(H)
  local none, window = H.vocabulary("none"), H.vocabulary("window")
  local card, words, shelf = page(H.source(CARD)), page(H.source(WORDS)), page(H.source(LIBRARY))
  for path, p in pairs { [CARD] = card, [WORDS] = words, [LIBRARY] = shelf } do
    H.check(path .. " is one page", p.high <= HIGH, ("%d lines of %d letters, and %d fit"):format(p.high, WIDE, HIGH))
    H.check(path .. " has nothing the window can't draw", not p.wrong, "line " .. tostring(p.wrong))
  end
  local on_card, on_words = names_on(card), names_on(words)
  local bad = {}
  for w in pairs(H.compiler.language) do if not on_card[w] then bad[#bad + 1] = w end end
  H.check("the card has all of Tell's words", #bad == 0, table.concat(bad, " "))
  bad = {}
  for _, app in ipairs { "games", "music", "window" } do
    for w in pairs(brings(H.vocabulary(app))) do if on_card[w] then bad[#bad + 1] = w .. " (" .. app .. ")" end end
  end
  table.sort(bad); H.check("the card has no word of an app", #bad == 0, table.concat(bad, ", "))
  for i, b in ipairs(card.blocks) do
    local ok, line, text = H.compiler.compile(b, none)
    H.check(("the card's example %d"):format(i), ok, ("line %s: %s"):format(tostring(line), tostring(text)))
  end
  H.check("the card has examples", #card.blocks >= 3, #card.blocks)
  local there = brings(window)
  for k in pairs(window.words.key.names) do there[k] = true end
  for _, w in pairs(window.words) do for k in pairs(w.parts or {}) do there[k] = true end end      -- `screen.width`
  local library, on_shelf = H.vocabulary("library"), names_on(shelf)
  local has = brings(library)
  for _, w in pairs(library.words) do for _, list in ipairs { w.parts or {}, w.choices or {} } do for k in pairs(list) do has[k] = true end end end
  bad = {} for _, w in ipairs(sorted(has)) do if not on_shelf[w] then bad[#bad + 1] = w end end
  H.check("the library's page has all of it", #bad == 0, table.concat(bad, " "))
  for w in ("bag score fig name text n price pear apple fruit item names double tools x hop use shopping key txt d ab ell hello ababab b22 a1"):gmatch("%S+") do has[w] = true end
  bad = {} for _, w in ipairs(sorted(on_shelf)) do if not has[w] and not H.compiler.language[w] and not OF_TEXTS[w] and w ~= "stop" and #w > 1 then bad[#bad + 1] = w end end
  H.check("the library's page has nothing it doesn't bring", #bad == 0, table.concat(bad, " "))
  bad = {} for _, w in ipairs(sorted(there)) do if not on_words[w] and not on_shelf[w] then bad[#bad + 1] = w end end
  H.check("WORDS.md has all the window brings", #bad == 0, table.concat(bad, " "))
  for w in EXAMPLES:gmatch("%S+") do there[w] = true end
  bad = {} for _, w in ipairs(sorted(on_words)) do if not there[w] and not H.compiler.language[w] and not OF_TEXTS[w] then bad[#bad + 1] = w end end
  H.check("WORDS.md has nothing the window doesn't bring", #bad == 0, table.concat(bad, " "))
  H.check("WORDS.md ends with a tool and a game", #words.blocks == 2, #words.blocks)
  for i, b in ipairs(words.blocks) do
    local _, n = b:gsub("\n", "")
    H.check(("WORDS.md, program %d is short"):format(i), n + 1 <= 12, n + 1)
    local lines = {}
    local wrong, T, run = H.play("window", b, function(l) lines[#lines + 1] = l end, i == 1 and 2 or 5, { answers = "80|15" })
    local out = table.concat(lines, " / ")
    H.check(("WORDS.md, program %d runs"):format(i), not wrong and (i == 2 or out:find("tip 12, together 92", 1, true)), out)
    if i == 2 then
      run:send("mouse", 100, 100)
      for _ = 1, 120 do run:step() end
      local star = T.live(T.kinds.star)[1]
      H.check("WORDS.md, the star follows the mouse", math.abs(star.x - 80) < 1 and math.abs(star.y - 80) < 1, star.x .. " " .. star.y)
      run:send("mouse", 700, 300)
      local moon, before = T.live(T.kinds.moon)[1], T.main.score
      for _ = 1, 600 do run:send("mouse", moon.x + moon.width / 2, moon.y + moon.height / 2); run:step() end
      H.check("WORDS.md, the star touches the moon", T.main.score > before, T.main.score)
    end
  end
end

-- the first 10 minutes: { step, what its paragraph promises }
local PROMISES = {
  function(p) return p.said[p.T.main] == "hello", "says " .. tostring(p.said[p.T.main]) end,
  function(p) local c = p.one "cat" return p.said[c] == "meow" and c.color == p.T.names.orange, "says " .. tostring(p.said[c]) end,
  false,                                                             -- the mistake on purpose
  function(p)
    local c = p.one "cat"; local from = c.x
    p.hold("right", 0.5); local far = c.x; p.pass(0.5); local rest = c.x; p.hold("left", 0.5)
    return far > from + 50 and rest == far and c.x < far - 50, ("%g %g %g %g"):format(from, far, rest, c.x)
  end,
  function(p)
    local c, top, jumps, down = p.one "cat", 0, 0, true
    p.run:send("down", "space")
    p.pass(2, function() top = math.max(top, 280 - c.y); if down and c.y < 279 then jumps, down = jumps + 1, false elseif c.y > 279.9 then down = true end end)
    return top > 50 and math.abs(c.y - 280) < 0.01 and jumps == 1, ("%g high, %d times"):format(top, jumps)
  end,
  function(p)
    local coin = p.one "coin"; local shown = p.T.shown()
    p.catch(1)
    return shown == "score 0" and p.T.shown() == "score 1" and coin.x ~= 600, p.T.shown() .. " " .. coin.x
  end,
  function(p)
    local coin = p.one "coin"; local places, last = 0, coin.x
    p.pass(6.1, function() if coin.x ~= last then places, last = places + 1, coin.x end end)
    return coin.shape == p.T.names.circle and places == 2, places .. " times"
  end,
  function(p)
    local coin = p.one "coin"; local quiet = not p.said[coin]
    p.pass(3.1); local by_itself = p.said[coin]; p.said[coin] = nil
    local now = p.T.main.score; p.catch(now + 1)
    return quiet and by_itself == "here!" and p.said[coin] == "here!", tostring(by_itself) .. " " .. tostring(p.said[coin])
  end,
  function(p)
    p.catch(4); local early = p.said[p.T.main]; p.catch(5); p.pass(0.05)
    return not early and p.said[p.T.main] == "You win!" and p.T.shown() == "score 5", tostring(early) .. " " .. tostring(p.said[p.T.main])
  end,
}
local IDEAS = { do_it = { "say", "jump", "move" }, remember = { "score" }, react = { "when", "while" }, again = { "every" }, teach = { "teach" } }
local function rules_page(H)                                         -- what they say is tested by tests/rules.lua
  for _, path in ipairs { "RULES.md", "apps/library/EXAMPLES.md" } do
    local p = page(H.source(path))
    H.check(path .. " has nothing the window can't draw", not p.wrong, "line " .. tostring(p.wrong))
  end
end
-- somebody who plays. does(what, source): `start` or `replace`
local function person(H)
  local p, hears = { said = {}, told = {} }, nil                     -- said: thing -> its last text
  p.run, p.T, hears = H.fresh(7, "window")
  local shown = p.T.shown
  hears.say = function(who, text) p.said[who] = text end
  hears.problem = function(line, text) p.told[#p.told + 1] = ("line %s: %s"):format(tostring(line), text) end
  function p.does(what, source)
    p.said = {}
    local ok, line, text = p.run[what](p.run, source)
    p.T = p.run.T; p.T.shown = shown                                 -- one that began from the beginning has insides of its own
    if ok then p.run:step() end
    return ok, line, text
  end
  function p.one(kind) return p.T.live(p.T.kinds[kind])[1] end
  function p.pass(seconds, fn) for _ = 1, math.floor(seconds * 60 + 0.5) do p.run:step(); if fn then fn() end end end
  function p.hold(key, seconds) p.run:send("down", key); p.pass(seconds); p.run:send("up", key) end
  function p.catch(score)                                            -- walks to the coin as a person does, with the arrow keys, for a minute at most
    local cat, coin = p.one "cat", p.one "coin"
    for _ = 1, 3600 do
      if p.T.main.score >= score then break end
      p.run:send("up", "left"); p.run:send("up", "right"); p.run:send("down", coin.x > cat.x and "right" or "left"); p.run:step()
    end
    p.run:send("up", "left"); p.run:send("up", "right")
  end
  return p
end
-- as somebody does it who reads the page: each step is saved while the one before it runs
local function one_after_the_other(H, steps)
  H.try("the first 10 minutes in one run", function()
    local p = person(H)
    for i, s in ipairs(steps) do
      local name = ("the first 10 minutes in one run, step %d"):format(i)
      if i == 3 then
        local cat = p.one "cat"
        local ok, line, text = p.does("replace", s.code)
        p.pass(0.5)
        H.check(name, not ok and line == 2 and text:find("`orange`", 1, true) and p.one "cat" == cat, tostring(line) .. " " .. tostring(text))
        H.check(name .. ", mended", p.does("replace", steps[2].code) and p.one "cat" == cat and p.said[cat] == nil, "it isn't the cat that was there")
      else
        if i == 7 or i == 8 then p.catch(p.T.main.score + 1) elseif i == 9 then p.catch(7) end
        local before = i > 6 and p.T.main.score
        assert(p.does(i == 1 and "start" or "replace", s.code))
        H.check(name .. ", the score stays", not before or before > 0 and p.T.main.score == before, tostring(before) .. " " .. tostring(p.T.main.score))
        if i == 9 then                                               -- more than 5 points: nobody wins any more
          p.catch(8); p.pass(0.5)
          H.check(name .. ", with 7 points", p.said[p.T.main] == nil, tostring(p.said[p.T.main]))
          assert(p.does("start", s.code))                            -- cmd-R
        end
        local fine, note = PROMISES[i](p)
        H.check(name, fine and #p.told == 0, note .. " " .. table.concat(p.told, " | "))
      end
    end
  end)
end
local function first_minutes(H)
  local source = H.source(FIRST)
  local steps = steps_of(source)
  H.check("the first 10 minutes: nine steps", #steps == 9 and #PROMISES == 9, #steps)
  H.check("the first 10 minutes: nothing the window can't draw", not page(source).wrong, "line " .. tostring(page(source).wrong))
  local T = H.vocabulary("window")
  local ours = brings(T); for w in pairs(H.compiler.language) do ours[w] = true end; for k in pairs(T.words.key.names) do ours[k] = true end
  local on_pages, said, before = names_on(page(H.source(CARD))), {}, {}
  for w in pairs(names_on(page(H.source(WORDS)))) do on_pages[w] = true end
  for i, s in ipairs(steps) do
    local name = ("the first 10 minutes, step %d"):format(i)
    H.check(name .. " has its number", s.number == i, s.number)
    H.check(name .. " says what should happen", s.says:find("\nWhat should happen: ", 1, true), "it doesn't")
    for w in pairs(names_on(page(s.says))) do said[w] = true end
    local new, lines = 0, {}
    for l in s.code:gmatch("(.-)\n") do lines[l] = (lines[l] or 0) + 1; if lines[l] > (before[l] or 0) then new = new + 1 end end
    before = lines
    H.check(name .. " adds at most 8 lines", new >= 1 and new <= 8, new)
    local unexplained, missing = {}, {}
    for w in pairs(names_in(s.code)) do if ours[w] then
      if not said[w] then unexplained[#unexplained + 1] = w end
      if not on_pages[w] then missing[#missing + 1] = w end
    end end
    H.check(name .. " explains each word it uses", #unexplained == 0, table.concat(unexplained, " "))
    H.check(name .. " uses only what is on the pages", #missing == 0, table.concat(missing, " "))
    H.try(name, function()
      if i == 3 then
        local ok, line, text = H.compiler.compile(s.code, T)
        H.check(name, not ok and line == 2 and text:find("`orange`", 1, true), tostring(line) .. " " .. tostring(text))
        return
      end
      local p = person(H)
      p.does("start", s.code)
      local fine, note = PROMISES[i](p)
      H.check(name, fine and #p.told == 0, note .. " " .. table.concat(p.told, " | "))
    end)
  end
  one_after_the_other(H, steps)
  local last = names_in(steps[#steps] and steps[#steps].code or "")
  for idea, any in pairs(IDEAS) do
    local yes = false for _, w in ipairs(any) do yes = yes or last[w] end
    H.check("the first 10 minutes use the idea " .. idea, yes, "they don't")
  end
end

return {
  small = function(H)
    local window, none = { one = ONE }, {}
    for _, c in ipairs(TOOLS) do window[c[1]] = c[2] end
    for _, c in ipairs(WRONG) do window[c[1]] = c[1] end
    for i, b in ipairs(page(H.source(WORDS)).blocks) do window["WORDS.md " .. i] = b end
    for i, s in ipairs(steps_of(H.source(FIRST))) do window["FIRST.md " .. i] = s.code end
    for i, source in ipairs(USES) do window["uses " .. i] = source end
    return { window = window, none = none }
  end,
  main = function(H)
    H.module("tests/programs")(H, { "apps/window/tests/written/r1" }, MORE)
    for _, c in ipairs(TOOLS) do
      H.try("window: " .. c[1], function()
        local lines = {}
        H.play("window", c[2], function(l) lines[#lines + 1] = l end, c[3], c[4])
        local got = table.concat(lines, "\n")
        H.check("window: " .. c[1], got == c[5], ("gives `%s` and should give `%s`"):format(got, c[5]))
      end)
    end
    for _, c in ipairs(ANSWERS) do
      local answered = 0
      local run, T = H.fresh(7, "window", { hears = { answered = function() answered = answered + 1 end } })
      run:start(ONE); run:step(); run:send("answer", c[1]); run:send("answer", "again"); run:step()
      H.check(("window: an answer `%s`"):format(c[1]), answered == 1, answered .. " were taken")
      run:step(); run:step()
      H.check(("window: `%s` is a %s"):format(c[1], type(c[2])), T.main.a == c[2], type(T.main.a) .. " " .. tostring(T.main.a))
    end
    for _, c in ipairs(WRONG) do
      local asked = 0
      local run, T, hears = H.fresh(7, "window")
      local told = {}
      hears.ask = function() asked = asked + 1 end
      hears.problem = function(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line), text) end
      run:start(c[1]); for _ = 1, 5 do run:step(); T.shown() end
      H.check("window: " .. c[1]:gsub("\n", " / "), asked == 0 and table.concat(told, " | ") == c[2], asked .. " asked, " .. table.concat(told, " | "))
    end
    local uses = H.replaced("window", USES, 0.1, 0.1, nil, function(run) run:replace(USES[3]) end)
    H.check("window: a program in the place of another says all it asks for", uses == "uses keys | <taken> | uses keys | uses keys | uses mouse", uses)
    uses = H.replaced("window", { USES[1], USES[4] }, 0.1, 0.1)
    H.check("window: and nothing if it asks for nothing any more", uses == "uses keys | <taken>", uses)
    H.planted("window", PLANTED)
    pages(H)
    rules_page(H)
    first_minutes(H)
  end,
}
