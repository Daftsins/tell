-- what the tests run for the quiz: the program people get, with right and wrong answers, its words one by one, and slips. Worked out by hand.
local PROGRAM = "apps/quiz/program.tell"
local GREEN, RED, PLAIN = "\27[32m", "\27[31m", "\27[0m"
local P = {
  again = 'print (right 1 1)\nprint (right 1 2)\nwait 50ms\nresults', again_then = 'print (right 2 2)\nwait 50ms\nresults',
  later = 'wait 50ms\nprint (right 1 2)\nprint (right 1 1)', later_then = 'wait 50ms\nprint (right 1 2)\nprint (right 1 1)\nresults',
  answers = 'print (right "a" "A")\nprint (right " Ab  " "ab")\nprint (right 7 "7")\nprint (right "7 " 7)\nprint (right "a b" "ab")\nprint (right "" "a")\nprint (right "É" "é")\nresults',
  points = 'when points is 2\n  print "two"\nx = right 1 1\ny = right 1 2\nz = right 1 1\nprint points x y z\nwait 1ms\npoints = 0\nresults',
  asks = 'a = ask "2+3"\nx = right a "5"\nb = ask "3+3"\ny = right b "6"\nif x is y\n  wait 1ms\nresults\n',
  own = 'answers = 0\nif right "a" "a"\n  answers += 1\nresults\nprint answers', own_list = 'answers = nothing\nif right 1 1\n  answers += "a"\nprint answers\nresults',
  pause = 'wait 1pause\nprint clock.passed\nwait 2pauses\nprint clock.passed',
  colors = 'print (right 1 1)\nprint (right 1 2)\nresults',
  word = 'x = rihgt 1 2\nprint x', less = 'x = right 1\nprint x', alone = 'given = 1\nright given 7', kind = 'x = right yes 7\nprint x',
  setting = 'points = "many"', value = 'points = 1\nprint poinst', unit = 'wait 2puases', results = 'reslts', more = 'results 5',
}
for i = 1, 3 do P["saved" .. i] = ("m = %d\nif m > 99\n  print m\n"):format(i) .. P.asks end
-- slips: the messages are the ones Tell gives for its own words
local PLANTED = {
  { "a slip in right", P.word, "line 1: There is no `rihgt` here. Did you mean `right`?", why = "it names the word that was meant" },
  { "right with one value", P.less, 'line 1: `right` needs a value after it. For example: right "a" "A"', why = "Tell can't know which answer" },
  { "right on its own line", P.alone, "line 2: `right` is a value. Use it somewhere, like: `x = right given 7`", fix = { "x = right given 7\nprint x" } },
  { "points with a wrong sort", P.setting, 'line 1: `points` is always a number, and this is the text "many".', why = "Tell can't know how many" },
  { "a slip in points", P.value, "line 2: There is no `poinst` here. Did you mean `points`?", why = "it names the value that was meant" },
  { "a slip in pauses", P.unit, "line 1: There is no unit `puases` here. Tell knows only `s`, `ms`, `pauses` and `%`.", why = "it names the unit" },
  { "a slip in results", P.results, "line 1: There is no word `reslts`. Did you mean `results`? If it is a thing, put its lines under it, moved in.", why = "it names the word that was meant" },
  { "results with a value", P.more, "line 1: `results` takes no values, and this line gives it 1.", why = "it says how many" },
}
return {
  small = { quiz = P },
  examples = { around = 'given = "a"\nHERE' },
  main = function(H)
    local function play(source, answers)
      local lines = {}
      H.play("quiz", source, function(l) lines[#lines + 1] = (l:gsub("^%s*[%d.]+  ", "")) end, 10, { answers = answers })
      return table.concat(lines, "\n")
    end
    local function is(name, got, want) H.check("quiz: " .. name, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end
    local FIFTH, FOURTH, THIRD = "asks: How many semitones are in a fifth?", "asks: Which note is a fourth above A?", "asks: How many semitones are in a minor third?"
    local ABOVE, OCTAVE = "asks: Which note is a fifth above D?", "asks: How many semitones are in an octave?"
    local got = play(H.source(PROGRAM), "7| d |4|A|")                -- three right, two wrong. Its name is what tests/break.sh looks for
    H.check(H.name(PROGRAM), got == table.concat({ FIFTH, "Right!", FOURTH, "Right!", THIRD, "No, it's 3.", ABOVE, "Right!", OCTAVE, "No, it's 12.", "3 of 5" }, "\n"), got)
    is("all right", play(H.source(PROGRAM), "7|D|3|a|12"):match("[^\n]*$"), "5 of 5")
    is("capitals, spaces, numbers and texts", play(P.answers), "Right!\nyes\nRight!\nyes\nRight!\nyes\nRight!\nyes\nNo, it's ab.\nno\nNo, it's a.\nno\nRight!\nyes\n5 of 7")
    is("a program can read and change the points", play(P.points), "Right!\nNo, it's 2.\nRight!\n2 yes no yes\ntwo\n0 of 3")
    is("answers that the first lines gave begin anew with them", (H.replaced("quiz", { P.again, P.again_then }, 0.1, 0.1)),
      "print Right! | print yes | print No, it's 2. | print no | print 1 of 2 | <taken> | print Right! | print yes | print 1 of 1")
    is("and later ones are kept, with the points", (H.replaced("quiz", { P.later, P.later_then }, 0.1, 0.1)),
      "print No, it's 2. | print no | print Right! | print yes | <taken> | print No, it's 2. | print no | print Right! | print yes | print 2 of 4")
    -- `|` is a save, all else an answer. Each save asks from the beginning again, and what was answered before still counts
    local function saves(all)
      local last, saved = nil, 0
      local run = H.fresh(7, "quiz", { hears = { print = function(text) last = text end } })
      assert(run:start(P.asks))
      for what in all:gmatch("%S+") do
        if what == "|" then saved = saved + 1; assert(run:replace(P["saved" .. saved])) else run:send("answer", what) end
        for _ = 1, 3 do run:step() end
      end
      return last
    end
    is("saves and answers", saves("5 6"), "2 of 2")
    is("a save, an answer and a save", saves("| 5 | 5 6"), "3 of 3")
    is("an answer, two saves in a row", saves("5 | | 5 6"), "3 of 3")
    is("an answer before each save", saves("5 | 4 | 5 6"), "3 of 4")
    -- how many answers there were knows only the app: a program may have a value of its own by that name
    is("a program counts its own answers", play(P.own), "Right!\n1 of 1\n1")
    is("also in a list", play(P.own_list), "Right!\na\n1 of 1")
    is("a pause is 0.8 s", play(P.pause), "0.8\n2.4")
    is("a wrong sort, while it runs", play(P.kind), '! line 1: `right` needs a text, and this is yes. For example: right "a" "A"')

    local function told(...)                                         -- what the terminal gets, after these values of `colors`
      local out = {}
      local run = H.fresh(7, "quiz", { hears = { print = function(text) out[#out + 1] = text end } })
      for i = 1, select("#", ...) do run:send("colors", (select(i, ...))) end
      run:start(P.colors); run:start(P.colors)                       -- the second one is told too
      return table.concat(out, "\n")
    end
    local plain = "Right!\nyes\nNo, it's 2.\nno\n1 of 2"
    local shown = GREEN .. "Right!" .. PLAIN .. "\nyes\n" .. RED .. "No, it's 2." .. PLAIN .. "\nno\n1 of 2"
    is("no colors, if nobody says so", told(), plain .. "\n" .. plain)
    is("colors, also for the next program", told(true), shown .. "\n" .. shown)
    is("colors turned off", told(true, false), plain .. "\n" .. plain)
    H.planted("quiz", PLANTED)
  end,
}
