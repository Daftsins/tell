-- what the tests run for the library: { program, what it prints, or the line and what is told }
local OK = {
  { "in order", 'bag = 3, 1, 10, 2\nprint (sorted bag)\nprint bag\nwords = "Zoe", "čáp", "cihla", "Čert", "dům", "auto", "Adam"\nprint (sorted words)\nprint (reversed bag)\ntimes = 2s, 500ms\nprint (sorted times)', "1, 2, 3, 10 / 3, 1, 10, 2 / Adam, auto, cihla, čáp, Čert, dům, Zoe / 2, 10, 1, 3 / 0.5s, 2s" },
  { "in order, by name", 'p = nothing\np."a" = 3\np."b" = 1\nq = sorted p\nprint q\nq."a" = 9\nprint p\nprint (reversed p)\nprint (sorted nothing) (sum p) (biggest p) (smallest nothing)', "b 1, a 3 / a 3, b 1 / b 1, a 3 / nothing 4 3 nothing" },
  { "a list in brackets", 'print (sum (1, 2, 3))\nx = 5\nprint (sum 5)', "6 / ! line 3: `sum` needs a list of numbers, and this is the number 5. For example: sum bag" },
  { "a sum that is 0", 'n = sum (0.3, -0.1, -0.2)\nprint n\nprint 1 / n', "0 / ! line 3: Nothing can be divided by 0." },
  { "all numbers", 'print (sum (numbers 1 100)) (numbers 3 1) (numbers 2 2)\nn = 0\neach (shuffled (numbers 1 5)) x\n  n += x\nprint n', "5050 nothing 2 / 15" },
  { "letters", 'print (upper "Žluťoučký kůň ÿĺ") (lower "ŽLUŤOUČKÝ KŮŇ ŸĹ")\na = trimmed "  a b "\nprint "[{a}]"\nprint (replaced "a.b.c" "." "%1") (replaced "aaa" "a" "aa") (replaced 505 5 1)', "ŽLUŤOUČKÝ KŮŇ ŸĹ žluťoučký kůň ÿĺ / [a b] / a%1b%1c aaaaaa 101" },
  { "split and joined", 'bag = split "a,b,,c" ","\nprint bag.count (joined bag "-") (joined bag)\nprint (joined nothing ",")', "4 a-b--c abc / " },
  { "round numbers", 'print (sin 90) (cos 90) (sin -30) (cos 180) (sin 720) (rounded (sin 45) 4)\nprint (log 8 2) (log 1000 10) (rounded (log 2 10) 3) (rounded 2.5 up) (rounded -2.5 down) (rounded 2.345 2) (remainder -1 3)', "1 0 -0.5 -1 0 0.7071 / 3 3 0.301 3 -3 2.35 2" },
  { "dates", 'print (date) (date 1) (date "2024-02-28" 1) (date "2023-02-28" 1) (date "2000-03-01" -1)\nprint (days "2026-12-24") (days "2024-01-01" "2025-01-01") (days (date 100))\nprint clock.year clock.month clock.day clock.weekday', "2026-12-23 2026-12-24 2024-02-29 2023-03-01 2000-02-29 / 1 366 100 / 2026 12 23 wednesday" },
  { "keeping", 'print (load "x")\nbox = nothing\nbox."a" = 1.5\nbox."č" = "two", yes, nothing\nbox."t" = 1500ms\nsave "x" box\nback = load "x"\nprint back\nif back is box\n  print "the same"\nsave "n" 1000000\nn = load "n"\nprint n\nsave "e" nothing\nprint (load "e")', "nothing / a 1.5, č (two, yes, nothing), t 1.5s / the same / 1000000 / nothing" },
  { "files", 'print (read "a.txt")\nwrite "a.txt" "one"\nappend "a.txt" "two"\nt = read "a.txt"\nprint t.words\nbag = 1, 2\nwrite "a.txt" bag\nt = read "a.txt"\nprint t.words.2', "nothing / one, two / 2" },
  { "pieces", 'print (piece "čau lidi" 1 3) (piece "hello" -2) (piece "hello" 4 99)\nbag = 5, 6, 7\nprint (piece bag 2)\nprint (position "čau" "u") (position bag 7) (position bag 9) (position "a" "b")\nprint (inserted bag 1 0)\nprint (inserted bag 4 8)\nprint (removed bag -1)\nprint bag', "čau lo lo / 6, 7 / 3 3 nothing nothing / 0, 5, 6, 7 / 5, 6, 7, 8 / 5, 6 / 5, 6, 7" },
  { "letters by number", 'print (repeated "ab" 3) (code "a") (code "č") (letter 269) (letter 97) (letter 128512)\nprint (matches "a1 b22" "%d+")', "ababab 97 269 č a 😀 / 1, 22" },
  { "numbers written another way", 'print (tobase 255 16) (tobase 0 2) (tobase 5 2) (frombase "FF" 16) (frombase "101" 2)\nprint (bitand 6 3) (bitor 6 3) (bitxor 6 3) (shifted 1 4) (shifted 255 -4)\nprint (bitor 4294967296 1)', "ff 0 101 255 5 / 2 7 5 16 15 / 4294967297" },
  { "two digits", 'seconds = 125\nrest = remainder seconds 60\nprint "{(seconds - rest) / 60}:{filled rest 2}"\na = "ča"\nprint "[{filled a 4}]" (filled -5 3) (filled 123 2)', "2:05 / [ča  ] -05 123" },
  { "bytes", 'print (bytes "ač") (frombytes (bytes "ač"))\nwrite "a" "one"\nt = read "a"\nif t is "one"\n  print "the same"\nappend "a" "two"\nprint (bytes (read "a"))', "97, 196, 141 ač / the same / 111, 110, 101, 10, 116, 119, 111" },
  { "try with a file", 'try\n  t = load "odd"\nelse\n  print it\ntry\n  fail "no such player"\nelse\n  print it', 'The file "odd.json" isn\'t one that `save` wrote. To get its text: read "odd.json" / no such player' },
  { "angles", 'print (rounded (tan 45) 5) (tan 0) (angle 0 5) (angle -1 0) (positive -5) (positive 5)', "1 0 90 180 5 5" },
  { "files that go", 'write "a" "1"\nrename "a" "b"\nprint (read "a")\ndelete "b"\nprint (read "b")', "nothing / nothing" },
  { "ending a word early", 'teach f n\n  if n > 1\n    give\n  print n\nf 2\nf 1', "1" },
  { "deltatime", 'print (rounded (1 / deltatime))\nprint (rounded (deltatime * 1000))', "60 / 17" },
  { "a deltatime of your own", 'deltatime = 1 / 50\nprint deltatime', "0.02" },
  { "dt", 'if dt is deltatime\n  print "the same"', "the same" },
  { "delta", 'print 300 * delta', "line 1: There is no `delta` here. Write `deltatime`." },
  { "a dt of your own", 'dt = 3\nprint dt', "3" },
  { "numbers with a comma", 'a = "92,5"\nb = "1,000"\nc = "-0,25"\nprint a.number b.number c.number', "92.5 nothing -0.25" },
  { "names in names", 'box = nothing\nbox."a"."b" = 1\nbox."a"."c" += 2\nk = "q"\nbox.(k).(k) = 7\nprint box\ncat\n  ages = nothing\ncat.ages."Tom" = 3\nprint cat.ages\nlist = nothing\nlist.1 = 4\nlist.2 = 5\nprint list', "a (b 1, c 2), q (q 7) / Tom 3 / 4, 5" },
  { "run with a name that is put together", 'teach level1\n  print "one"\nteach level2\n  print "two"\neach 1, 2 n\n  run "level{n}"\nwhat = "level1"\nrun what', "one / two / one" },
  { "rounded down and up", 'print (rounded 0.29 2 down) (rounded 0.07 2 up) (rounded 1.15 2 down) (rounded 4.35 2 down) (rounded 1.005 2) (rounded 2.0001 up) (rounded -2.7 down)', "0.29 0.07 1.15 4.35 1.01 3 -3" },
  { "a person's own time in a file", 't = nothing\nt."time"."s" = 5\nsave "t" t\nu = load "t"\nprint u."time"."s"\nsave "v" 90s\nprint (load "v")', "5 / 90s" },
  { "a wait after a try that went wrong in a test", 'n = 1\ntry\n  while 10 / n > 1\n    n -= 1\nelse\n  print "wrong"\nwait 100ms\nprint "end"', "wrong / end" },
  { "counting by a name", 'count = nothing\ntext = "the cat the dog"\neach text.words w\n  count.(w) += 1\nprint count\nlist = nothing\nlist."a" = nothing\nlist."a" += 5\nlist."a" += 6\nprint list', "the 2, cat 1, dog 1 / a (5, 6)" },
  { "load with a start", 'n = load "n" 0\nn += 1\nsave "n" n\nprint (load "n" 0)', "1" },
  { "try in a word that does itself", 'teach total n\n  if n is 0\n    give 0\n  try\n    x = n + (total (n - 1))\n  else\n    x = 0\n  give x\nprint (total 100)', "5050" },
  { "the lines of a while whose test went wrong in a try", 'hp = 10\ntarget = 1\nteach poison\n  try\n    while target > 0\n      hp -= 1\n      target = nothing\n      wait 500ms\n      hp -= 100\n  else\n    print "gone"\npoison\nwait 1s\nprint hp', "gone / 9" },
  { "a list stays as it was for who gave it", 'teach f p\n  p.1 = 99\n  print p\nbag = 1, 2\nf bag\nprint bag\nrows = nothing\nrows += bag\nrows += bag\neach rows row\n  row.1 = 0\nprint rows', "99, 2 / 1, 2 / (0, 2), (0, 2)" },
  { "numbers that are the same but for the last digits", 'x = 0\nrepeat 10\n  x += 0.1\nif x is 1 and 1.1 * 3 <= 3.3 and not 1.1 * 3 > 3.3 and 0.1 + 0.2 is 0.3\n  print "same"\ni = 0\nrepeat 30\n  i += 0.1\nbag = 5, 6, 7\nprint (bag.(i))\nif 1 is not 1.001 and 1000000000001 > 1000000000000\n  print "other"', "same / 7 / other" },
  { "else if turned off", 'x = 3\nif x is 1\n  print "a"\n- else if x is 2\n  print "b"\nelse\n  print "c"\nif x is 9\n  print "d"\n- else\n  print "e"\nprint "f"', "c / f" },
  { "fail ends a word that does itself", 'teach down n\n  if n is 0\n    fail "liftoff"\n  print n\n  down (n - 1)\ntry\n  down 2\nelse\n  print it\n  if it is "liftoff"\n    print "same"', "2 / 1 / liftoff / same" },
  { "a is b is yes", 'a = 1\nb = 1\nif a is b is yes\n  print 1\nif a is b is not no\n  print 2', "1 / 2" },
  { "first and last can change", 'bag = 1, 2, 3\nbag.last += 9\nbag.first = 7\nprint bag', "7, 2, 12" },
  { 'a key is worked out once', 'n = 0\nteach nextone\n  n += 1\n  give "k{n}"\nbox = nothing\nbox.(nextone)."a" = 1\nprint box n', "k1 (a 1) 1" },
  { 'two that keep something while they wait', 'got = nothing\nscore = 0\nann\n  got."ann" = 5s\n  teach slow a\n    wait 100ms\n    give a\n  got."ann" = slow 1\n  score += slow 10\nbob\n  teach late a\n    wait 150ms\n    give a\n  got."bob" = late 2\n  score += late 5\nwait 1s\nprint got score', "ann 1, bob 2 15" },
  { 'a while beside a countdown', 'left = 3\nn = 0\nwhile left > 0\n  a = ask "q?"\n  n += 1\nrepeat 3\n  wait 100ms\n  left -= 1\nprint "done" left', "asks: q? / done 0" },
  { 'load, and asked whether there is something', 'n = load "none"\nif n is nothing\n  print "first"\nelse\n  n += 1', "first" },
  { 'many times, and whole numbers that are nearly so', 'c = 0\nrepeat 0.29 * 100\n  c += 1\nt = 0\nrepeat 10\n  t += 0.1\nprint c (numbers 1 (t * 3)) (remainder t 1) (repeated "a" (0.05 * 100))', "29 1, 2, 3 0 aaaaa" },
  { 'deltatime is one step', 'x = 0\nrepeat 3\n  x += 60 * dt\n  wait 100ms\nprint x', "3" },
  { 'told, and done at once', 'bank\n  money = 10\n  teach pay\n    money -= 6\ntell bank pay\nif bank.money >= 6\n  tell bank pay\nprint bank.money', "4" },
  { 'quotes between { and }', 'bag = "a", "b"\np = nothing\np."age" = 30\nprint "Total {joined bag ", "}, {p."age"}!"\nprint "{upper "hi {bag.1}"}" "a {" 5 "b"', "Total a, b, 30! / HI A a { 5 b" },
  { 'counting by a number', 'times = nothing\ntimes.(1) += 1\ntimes.(1) += 1\ntimes.(3) += 1\nprint times times.1', "1 2, 3 1 2" },
  { 'each item can change', 'people = nothing\np = nothing\np."age" = 30\npeople += p\neach people q\n  q."age" += 1\nprint people.1."age"', "31" },
  { 'numbers go up', 'print (numbers 1 0) (numbers 2 4)', "nothing 2, 3, 4" },
  { 'sorted by a value', 'people = nothing\np = nothing\np."name" = "Tom"\np."age" = 30\npeople += p\np."name" = "Ann"\np."age" = 20\npeople += p\neach (sorted people "age") q\n  print q."name"\nrows = (3, "c"), (1, "a")\nprint (sorted rows 1) (smallest ("b", "a")) (biggest (2, 9, 4))', "Ann / Tom / (1, a), (3, c) a 9" },
  { 'a word that is not used yet', 'teach left\n  print 1\nprint "ok"', "ok" },
  { "numbers are shown as they are", 'x = 0\nrepeat 10\n  x += 0.1\nprint 0.001 (rounded 3.10686 3) 0.00001234 x (0.1 + 0.2) (2 ^ 0.5) (999999999999.5) (0 - 0.0001) (2 ^ 70)\nwrite "a" 0.0254\nprint (read "a") 0.25s', "0.001 3.107 0.00001234 1 0.3 1.41421356237 999999999999.5 -0.0001 1180591620717411303424 / 0.0254 0.25s" },
  { 'brackets in texts', 'name = "Bob"\nprint "{" name "}"\nteach box t\n  give "{" + t + "}"\npairs = "(", ")", "{", "}"\nbag = "a", "b"\nprint (box "hi") pairs.count "x {joined bag ", "} {joined (sorted bag) "-"}"', "{ Bob } / {hi} 4 x a, b a-b" },
  { 'a long calculation that is told', 'cat\n  total = 0\n  teach count\n    repeat 300000\n      total += 1\ntell cat count\nprint cat.total', "300000" },
  { 'two that tell each other', 'a\n  teach go n\n    if n > 0\n      tell b go (n - 1)\n    else\n      print "end"\nb\n  teach go n\n    tell a go (n - 1)\ntell a go 20\nprint "on"', "end / on" },
  { 'a told word that waits goes on by itself', 'cat\n  n = 0\n  teach slow\n    n += 1\n    wait 100ms\n    n += 1\ntell cat slow\nprint cat.n\nwait 500ms\nprint cat.n', "1 / 2" },
  { 'a list changed through each in a word', 'rows = nothing\nr = 3, 1\nrows += r\nteach doubled list\n  each list q\n    q.1 *= 2\n  give list\nprint (doubled rows)\nprint rows', "(6, 1) / (3, 1)" },
  { 'remainder of parts', 'print (remainder 1 0.1) (remainder 0.6 0.2) (remainder 7 3) (remainder 0.7 0.2)', "0 0 1 0.1" },
  { 'saved, and then loaded to count', 'save "points" 4\npoints = load "points"\npoints += 1\nprint points', "5" },
  { 'a while with ask, and a line that is meant to come first', 'a = ""\nwhile a is not "quit"\n  a = ask "?"\nprint "Type quit to stop."', "Type quit to stop. / asks: ?" },
  { 'words that aren\'t used yet', 'teach heal\n  print "heal"\nteach deal\n  print "deal"\nteach saved\n  print 1\ndeal', "deal" },
  { 'a value of another thing with the name of a word', 'door\n  teach open\n    wait 1s\nchest\n  open = no\n  gold = 10\n  teach unlock\n    open = yes\n    gold = 0\ntell chest unlock\nprint chest.open chest.gold', "yes 0" },
  { 'run in a told word', 'cat\n  n = 0\n  teach grow\n    n += 1\n  teach act w\n    run w\ntell cat act "grow"\nprint cat.n', "1" },
  { 'things don\'t wait for a wait', 'wait 100ms\nboss = yes\nwhen boss is yes\n  print "boss"\ncat\n  print "cat"', "cat / boss" },
  { 'a calculation in a text', 'price = nothing\nprice."apple" = 3\nbag = "a", "b"\nname = "red"\nprint "Two cost {2 * price."apple"} {5 + (position bag "b")}"\ncss = "body { color: " + name + " }"\nprint css', "? line 6: The text ends at this quote, so the { in it is only a sign. A value stands between { and } in one text, like \"{5 + 1}\". / Two cost 6 7 / body { color: red }" },
  { 'a word beside one like it', 'teach star\n  print 1\nteach start\n  print "go"\nteach angel\n  print 2\nstart', "go" },
  { 'lists that got empty, and names that stay', 'bag = "a", "b"\nbag -= "a"\nbag -= "b"\nprint (random bag)\nprice = nothing\nprice."a" = 1\nprice."b" = 2\nmixed = shuffled price\nprint (removed price 1) mixed."a" (remainder 12345678.9 0.1)', "nothing / b 2 1 0" },
  { 'things begin after a line that waits for them', 'lives = 3\nrepeat while lives > 0\n  wait 100ms\nlives = 9\nprint "again"\nenemy\n  every 100ms\n    if lives < 5\n      lives -= 1', "again" },
  { 'a mistake in the first lines, and the rest', 'n = 1 / 0\nspeed = 4\nevery 1s\n  print "every"\nball\n  print "ball"', "! line 1: Nothing can be divided by 0. / ball / every / every / every" },
  { 'told in a very long row', 'done = 0\ncat\n  teach down k\n    if k is 0\n      fail "end"\n    tell me down (k - 1)\n    done += 1\ntell cat down 700\nprint done', "! line 5: End / 700" },
  { 'brackets around joined texts', 'n = 3\nname = "Bob"\nprint "Points: { 1, " + n + " }"\nprint "f() { return " + name + " }"', "? line 3: The text ends at this quote, so the { in it is only a sign. To put a value there, write `print \"Points: {1, \" + n + \" }\"` / ? line 4: The text ends at this quote, so the { in it is only a sign. A value stands between { and } in one text, like \"{5 + 1}\". / Points: { 1, 3 } / f() { return Bob }" },
  { 'a word with two letters changed that isn\'t used yet', 'teach trial\n  print 1\nteach trail\n  print 2\ntrail', "2" },
  { 'things and rules about a value that comes later', 'print "3 2 1"\nwait 1s\nlives = 3\nplaying = yes\nwhen playing\n  print "go"\nenemy\n  print "enemy {lives}"\ncat\n  print "cat"\n  when lives is 3\n    print "cat sees 3"', "3 2 1 / cat / enemy 3 / go / cat sees 3" },
  { 'a value set back after a question at the end', 'score = 0\nevery 1s\n  score += 1\nwait 2500ms\nprint score\nscore = 0', "2" },
  { 'a test in the first lines that asks a thing', 'limit = 1\nteach play\n  while cat.lives > limit\n    cat.lives -= 1\n    print cat.lives\nplay\nprint "done"\ncat\n  lives = 3 * limit', "2 / 1 / done" },
  { 'things begin beside a long calculation that isn\'t theirs', 'x = 0\neach (numbers 1 2000) n\n  x += 1\ncat\n  print "cat {x}"', "cat 2000" },
  { 'telling each other with a wait goes on', 'hits = 0\nann\n  teach play\n    hits += 1\n    wait 1ms\n    tell bob play\nbob\n  teach play\n    hits += 1\n    wait 1ms\n    tell ann play\ntell ann play\nwait 2500ms\nif hits > 1500\n  print "still on"', "still on" },
  { "rounded in any order", 'print (rounded 2.718 down 2) (rounded 2.718 2 down) (rounded down 2.718)', "2.71 2.71 2" },
  { "one of yes and no by chance", 'bag = no, no\nprint (random bag)', "no" },
  { "a list of names, by place and without order", 'p = nothing\np."a" = 3\np."b" = 1\nprint (sum p) (joined p "-") (inserted p 1 9)', "4 3-1 9, 3, 1" },
  { "a word by its name", 'teach double n\n  give n * 2\nteach hop\n  print "hop"\nrun "hop"\nprint (run "double" 5)\nwhich = "double", "Double"\neach which\n  print (run it 4)', "hop / 10 / 8 / 8" },
}
local TOLD = {
  { 'print (upper yes)', '`upper` needs a text, and this is yes. For example: upper "hello"' },
  { 'print (sorted 5)', '`sorted` needs a list, and this is the number 5. For example: sorted bag, or: sorted people "age"' },
  { 'bag = 5, "a"\nprint (sorted bag)', "This has numbers and texts in it, so it has no order.", 2 },
  { 'bag = yes, no\nprint (sorted bag)', "Only numbers, times and texts have an order, and this is yes.", 2 },
  { 'bag = 5, "a"\nprint (sum bag)', '`sum` needs numbers, and this list has the text "a" in it. For example: sum bag', 2 },
  { 'print (numbers 1 10000000)', "These are more numbers than a list can hold." },
  { 'print (replaced "a" "" "b")', 'Replace what? The second text is empty. For example: replaced "one cat" "cat" "dog"' },
  { 'print (split "abc" "")', "Split by what? The second text is empty. Each letter alone is `.letters`." },
  { 'print (log 0 2)', "Log needs numbers above 0, and the second one can't be 1, like: log 8 2" },
  { 'print (days "2026-02-30")', 'A date is a text like "2026-12-24", and this is the text "2026-02-30".' },
  { 'bag = 5, 6\nprint (removed bag 3)', "There is no place 3 here. There are 2.", 2 },
  { 'bag = 5, 6\nprint (removed bag "a")', '`removed` needs a whole number, and this is the text "a". For example: bag = removed bag 2', 2 },
  { 'print (piece "a" "b")', '`piece` needs a whole number, and this is the text "b". For example: piece "hello" 2 4' },
  { 'print (repeated "a" -1)', '`repeated` needs a whole number from 0 up, and this is the number -1. For example: repeated "ab" 3' },
  { 'print (repeated "ab" 10000000)', "This text gets too long for the computer." },
  { 'print (matches "a" "[")', 'The text "[" isn\'t a pattern. Digits are "%d+", letters "%a+".' },
  { 'print (code "")', 'Whose code? The text is empty. For example: code "a"' },
  { 'print (letter 0)', "`letter` needs a whole number from 1 to 1114111, and this is the number 0. For example: letter 97" },
  { 'print (tan 90)', "There is no tan of 90." },
  { 'delete "a"', 'The file "a" can\'t be deleted. There is no such file.' },
  { 'rename "a" "b"', 'The file "a" can\'t be renamed. There is no such file.' },
  { 'fail "no money left"', "No money left" },
  { 'print (tobase -1 2)', "`tobase` needs a whole number from 0 to 9007199254740992, and this is the number -1. For example: tobase 255 16" },
  { 'print (tobase 5 1)', "`tobase` needs a whole number from 2 to 36, and this is the number 1. For example: tobase 255 16" },
  { 'print (frombase "12" 2)', 'The text "12" isn\'t a number in base 2.' },
  { 'print (frombase "" 2)', 'The text "" isn\'t a number in base 2.' },
  { 'print (shifted 1 0.5)', "`shifted` needs a whole number, and this is the number 0.5. For example: shifted 1 4" },
  { 'print (filled 5 -1)', "`filled` needs a whole number from 0 to 10000000, and this is the number -1. For example: filled 5 2" },
  { 'bag = 1, 256\nprint (frombytes bag)', "`frombytes` needs whole numbers from 0 to 255, and this list has the number 256 in it. For example: frombytes bag", 2 },
  { 'print (date 1.5)', '`date` needs a whole number, and this is the number 1.5. For example: date, or: date 7, or: date "2026-12-24" 7' },
  { 'print (read "")', 'Which file? For example: notes = read "notes.txt"' },
  { 'print (read "locked")', 'The file "locked" can\'t be read. The computer doesn\'t allow it.' },
  { 'write "locked" "a"', 'The file "locked" can\'t be written. The computer doesn\'t allow it.' },
  { 'print (load "odd")', 'The file "odd.json" isn\'t one that `save` wrote. To get its text: read "odd.json"' },
  { 'cat\n  n = 1\nsave "cat" cat', "Only numbers, texts, times, yes, no and lists can be saved, and this is cat.", 3 },
  { 'print (run "hop")', "There is no word `hop` that was taught here." },
  { 'print (random 0)', "Random from 1 to 0? Give it two numbers, like: random 1 6" },
  { 'code = 12345\nprint code.count', 'The number 12345 has no `count`. A text has one, so put it in a text first, like: `code = "{code}"`', 2 },
  { 'teach total n\n  if n is 0\n    give 0\n  try\n    x = n + (total (n - 1))\n  else\n    x = 0\n  give x\nprint (total 300)', "`try` is in itself more than 150 deep here, and that is too much for the computer. Put the `try` around the first `total`, not in it.", 4 },
  { 'teach f\n  while 1 is 1\n    f\nf', "`f` does itself again inside its own `while`, more than 150 deep, and that is too much for the computer. To go on and on, use `repeat`.", 2 },
  { 'fail "two"', "Two", 1 },
  { 'rows = 1, 2\nprint (sorted rows 1)', "`sorted` looks for the number 1 in each one, and the number 1 hasn't got it.", 2 },
  { 'cat\n  teach bad\n    print 1 / 0\ntell cat bad', 'Nothing can be divided by 0.', 3 },
  { 'print (run 5)', '`run` needs the name of a word in quotes, and this is the number 5. For example: run "jump", or: x = run "double" 5' },
  { 'print (position "abc" yes)', "In a text there are only texts to look for, and this is yes." },
  { 'print (shifted 1 60)', "`shifted` gets no further than 9007199254740992, and this would be more." },
  { 'print (root -4)', "-4 is below 0, so it has no root." },
  { 'cat\n  n = 1\np = nothing\np."a" = 1\nprint cat.n p.n', 'What is kept by a name is found with quotes: `."n"`. All the names are `.names`, how many there are is `.count`.', 5 },
}
-- the description knows what each word takes: slips with it, told before the program runs
local PLANTED = {
  { "library: a text without quotes", 'print (upper hello)', 'line 1: There is no `hello` here. If it\'s text, it needs quotes: `print (upper "hello")`', fix = { 'print (upper "hello")' } },
  { "library: two numbers with a comma and no space", 'x = random 1,6\nprint x', "remark line 1: No commas needed: `x = random 1 6`", fix = { "x = random 1 6" } },
  { "library: two bits with a comma", 'x = bitand 6, 3\nprint x', "line 1: No commas needed: `x = bitand 6 3`", fix = { "x = bitand 6 3" } },
  { "library: a number of a list with a comma", 'bag = 4, 9\nx = random bag.1, -6\nprint x', "no mistake", why = "`-6` is two pieces, so nothing is sure" },
  { "library: a list without brackets", 'n = sum 1, 2, 3\nprint n', "line 1: `sum` needs a list. Put brackets around it: `n = sum (1, 2, 3)`", fix = { "n = sum (1, 2, 3)" } },
  { "library: a list without brackets, in brackets", 'print (sum 1, 2, 3)', "line 1: `sum` needs a list. Put brackets around it: `print (sum (1, 2, 3))`", fix = { "print (sum (1, 2, 3))" } },
  { "library: a list and its word without brackets", 'print sum 1, 2, 3', "line 1: `sum` needs a list. Put brackets around it: `print (sum (1, 2, 3))`", fix = { "print (sum (1, 2, 3))" } },
  { "library: a list of names without brackets", 'n = 1\nx = sum n, 2\nprint x', "line 2: `sum` needs a list. Put brackets around it: `x = sum (n, 2)`", fix = { "x = sum (n, 2)" } },
  { "library: a list with another value after it", 'x = joined "a", "b" " + "\nprint x', "line 1: `joined` needs a list. Put brackets around it: `x = joined (\"a\", \"b\") \" + \"`", fix = { 'x = joined ("a", "b") " + "' } },
  { "library: a list that is one, and one more", 'bag = 1, 2\nx = sum bag, 5\nprint x', "no mistake", why = "it is right: 3, 5" },
  { "library: a word from elsewhere for `fail`", 'throw "no"', 'line 1: There is no word `throw`. Write `fail "what went wrong"`.', why = "it is an example" },
  { "library: write into", 'append "hello" into "a.txt"', 'line 1: The name of the file comes first: `append "a.txt" "hello"`', fix = { 'append "a.txt" "hello"' } },
  { "library: two numbers with a comma", 'x = remainder 7, 3\nprint x', "line 1: No commas needed: `x = remainder 7 3`", fix = { "x = remainder 7 3" } },
  { "library: a file and its text turned round", 'n = 1\nsave n to "a"', 'line 2: The name of the file comes first: `save "a" n`', fix = { 'save "a" n' } },
  { "library: a way to round that isn't there", 'print (rounded 2.7 dwon)', "line 1: There is no `dwon` here. Did you mean `down`?", why = "only the name is wrong" },
  { "library: filler words", 'word = "hello"\nprint (piece word from 1 to 3)', "line 2: `piece` only needs its values: `print (piece word 1 3)`", fix = { "print (piece word 1 3)" } },
}
-- whoever runs it may bring only a part of what files.lua has: { what there is, a program, what is told }
local PARTLY = {
  { "read", 'x = read "a"\nwrite "a" x', "2 This program can read files here, but not write them." },
  { "read", 'append "a" "b"', "1 This program can read files here, but not write them." },
  { "read", 'save "a" 5', "1 This program can read files here, but not write them." },
  { "read write", 'delete "a"', "1 This program can read and write files here, but not delete them." },
  { "read write delete", 'write "a" "b"\nrename "a" "b"', "2 This program can read, write and delete files here, but not rename them." },
  { "write", 'x = load "a" 0', "1 This program can write files here, but not read them." },
  { "write", 'append "a" "b"', "1 This program can write files here, but not read them." },
  { "", 'write "a" "b"', "1 There are no files here." },
  { "read write delete rename", 'append "a" "b"\ndelete "a"\nrename "a" "b"', nil },
}
local small = { quiz = 'score = 0\neach (2, 4, 3) n\n  a = ask "{n} + {n}?"\n  if a is n + n\n    print "right"\n    score += 1\n  else\n    print "wrong"\n  wait 300ms\nprint "{score} of 3"', nofiles = 'print (read "a")', rate = 'far = 0\nwhile yes\n  far += 300 * deltatime\nwait 2s\nprint (rounded far)' }
for i, c in ipairs(OK) do small["ok" .. i] = c[2] end
for i, c in ipairs(TOLD) do small["told" .. i] = c[1] end
for i, c in ipairs(PARTLY) do small["partly" .. i] = c[2] end

local function disk()                                                -- a stand-in: the tests never touch a real file.
  local all = { ["odd.json"] = "{ what" }
  return { read = function(n) if n == "locked" then return nil, "Permission denied" end return all[n] end,
    write = function(n, s, more) if n == "locked" then return nil, "Permission denied" end all[n] = (more and all[n] or "") .. s; return true end,
    delete = function(n) if not all[n] then return nil, "/a/path: No such file or directory" end all[n] = nil; return true end, rename = function(n, to) if not all[n] then return nil, "/a/path: No such file or directory" end all[to], all[n] = all[n], nil; return true end }
end
local function calendar() return os.time { year = 2026, month = 12, day = 23, hour = 12 } end
local function play(H, source, answers)
  local lines = {}
  H.play("library", source, function(l) lines[#lines + 1] = (l:gsub("^%s*[%d.]+  ", "")) end, 3, { answers = answers }, { files = disk(), calendar = calendar })
  return table.concat(lines, " / ")
end
-- replaced while a question waits: { the program, the one in its place }
small.asks, small.asks_then = 'cat\n  x = ask "old?"\n  print x\ndog\n  y = ask "dog?"\n  print y', 'cat\n  x = ask "new?"\n  print x\ndog\n  y = ask "dog?"\n  print y'
local function main(H)
  for i, c in ipairs(OK) do H.try("library: " .. c[1], function() local got = play(H, small["ok" .. i]); H.check("library: " .. c[1], got == c[3], ("gives `%s` and should give `%s`"):format(got, c[3])) end) end
  for i, c in ipairs(TOLD) do H.try("library: told " .. i, function() local got = play(H, small["told" .. i]); local want = ("! line %d: %s"):format(c[3] or 1, c[2]); H.check("library: told " .. i, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end) end
  H.planted("library", PLANTED)
  for _, rate in ipairs { 30, 60, 144, 1000 } do                     -- the same way in the same time, however many steps a second
    H.try("library: deltatime at " .. rate, function()
      local lines = {}
      H.play("library", small.rate, function(l) lines[#lines + 1] = (l:gsub("^%s*[%d.]+  ", "")) end, 3, {}, { step = H.module("moment").SECOND / rate })
      H.check("library: deltatime at " .. rate, #lines == 1 and math.abs(tonumber(lines[1]) - 600) <= 300 / rate + 5, table.concat(lines, " / "))
    end)
  end
  local function begin()                                             -- a quiz, however its host cuts time
    local run, _, hears = H.fresh(7, "library")
    local got = {}
    hears.print = function(s) got[#got + 1] = ("%.0f %s"):format(run:reached(), s) end
    hears.ask = function(s) got[#got + 1] = ("%.0f asks %s"):format(run:reached(), s) end
    hears.problem = function(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line), text) end
    assert(run:start(small.quiz))
    return run, function() return table.concat(got, "\n") end
  end
  local SECOND = H.module("moment").SECOND
  local function says(answer) return function(send) send("answer", answer) end end
  local got = H.module("tests/time").every_way(H, "a quiz", begin, { { 480 * 14700, says "4" }, { SECOND, says "9" }, { SECOND * 2.4, says "6" } }, 5 * SECOND)
  H.check("library: the quiz was played", got:find("right.*wrong.*right.*2 of 3") ~= nil, got)
  local asked = H.replaced("library", { small.asks, small.asks_then }, 0.5, 1, nil, function(run) for _, a in ipairs { 1, 2 } do run:step(); run:send("answer", a .. ""); run:step() end end)
  H.check("library: a question of lines that began anew isn't asked any more", asked == "ask old? | <taken> | answered | ask dog? | answered | print 1 | ask new? | answered | print 2", asked)
  H.try("library: no files", function()
    local told
    local run = H.fresh(7, "library", { files = false, hears = { problem = function(_, t) told = t end } })
    run:start(small.nofiles); run:step()
    H.check("library: no files", told == "There are no files here.", told)
    local all = { read = function() return "a\n" end, write = function() return true end, delete = function() return true end, rename = function() return true end }
    for i, c in ipairs(PARTLY) do
      local some, got = {}, nil
      for name in c[1]:gmatch("%a+") do some[name] = all[name] end
      run = H.fresh(7, "library", { files = some, hears = { problem = function(line, t) got = got or line .. " " .. t end } })
      run:start(c[2]); run:step()
      H.check("library: files that can only do a part, " .. i, got == c[3], got)
    end
  end)
end
local EXAMPLES = "apps/library/EXAMPLES.md"                           -- a program for each word, read and played as tests/rules.lua does with RULES.md
local function all_words(H)                                          -- asked from the library, so a new word fails until it stands there
  local T, r = H.vocabulary("library"), {}
  for _, list in ipairs { T.words, T.values, T.settings } do for w in pairs(list) do r[w] = true end end
  for _, w in pairs(T.words) do for part in pairs(w.parts or {}) do r[part] = true end end
  return r
end
return {
  examples = { around = 'bag = 1, 2\npeople = nothing\nscore = 5\nx = 0\nHERE', load = "HERE" },
  small = function(H)
    local r = H.module("tests/rules").programs(H, EXAMPLES)
    for name, source in pairs(small) do r.library[name] = source end
    return r
  end,
  main = function(H) main(H); H.module("tests/rules").page(H, "library page", EXAMPLES, all_words(H), "the library's words") end,
}
