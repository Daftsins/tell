-- what the tests run for the scene: its program with events, what the offer `lines` says then, and slips. Worked out by hand.
local PROGRAM = "apps/scene/program.tell"
local P = {
  two = 'lamp\n  light = 2\n  n = 1\n  when n is 7\n    text = "seven"',
  places = 'lamp\n  when x > 150\n    text = "far"\n  teach home\n    x = 9\n  bulb\n    teach pull\n      y += 5\n  teach pull_it\n    tell bulb pull',
  odd = 'door\n  a = nothing\n  b = 2s\n  c = nothing\n  d = light / 2\n  e = 1, 2\n  f = lamp\n  teach off\n    c.light = 1\nlamp\n  light = 1',
  values = 'teach say_it a b c d\n  text = "{a}|{b}|{c}|{d is nothing}"\ndoor\n  light = 1',
  tree = 'tree\n  text = "green"\nlamp\n  light = 3', own_x = "lamp\n  x = 33\n  light = 1",
  bright = "lamp\n  brightness = 5", title = 'lamp\n  title = "a"', print = 'print "a"', make = "make lamp", ask = 'lamp\n  name = ask "?"',
  light = 'lamp\n  light = "on"', text = "lamp\n  text = yes", key = "door\n  teach open with\n    if with is gold\n      light = 1", held = "door\n  teach open\n    my_lamp.light = 1",
}
P.stone = P.tree .. '\nstone\n  text = "grey"'
-- the program of the app with other lines: name -> what is there, what comes in its place, and more such pairs
local CHANGED = {
  brighter = { "light = 1\n  flicker", "light = 2\n  flicker" }, wrong = { "speed = 1", "speed = 1 1" }, lanp = { "\nlamp", "\nlanp" },
  blinks = { "flicker = no", "flicker = yes\n  teach blink\n    light = 2" }, blinks_new = { "flicker = no", "flicker = yes", "light = 10 %- light", "light = 9 - light" },
  no_key = { '  key = "gold"\n', "", "is key", 'is "gold"' }, no_flicker = { "  flicker = no\n", "", "if flicker", "if no" }, new_line = { "flicker = no", 'flicker = no\n  text = "new"' },
}
local function programs(H)
  for name, all in pairs(CHANGED) do
    local n
    P[name] = H.source(PROGRAM)
    for i = 1, #all, 2 do P[name], n = P[name]:gsub(all[i], all[i + 1]); assert(n > 0, all[i] .. " isn't in the program") end
  end
  return { scene = P }
end
-- slips: the messages are the ones Tell gives for its own words
local PLANTED = {
  { "scene: another name for light", P.bright, "remark line 2: `brightness` changes nothing here. Write `light`, like: `light = 5`", fix = { "light = 5" } },
  { "scene: another name for text", P.title, 'remark line 2: `title` changes nothing here. Write `text`, like: `text = "open"`', fix = { 'text = "open"' } },
  { "scene: print, which nobody would see", P.print, 'line 1: There is no word `print`. Write it over a thing, like: `text = "hello"`', fix = { 'text = "hello"' } },
  { "scene: make", P.make, "line 1: There is no word `make`. Things come and go in the window: `add` and `take away`.", why = "no line does it" },
  { "scene: ask", P.ask, "line 2: There is no `ask` here. There is no box to type in here. Values are set on the card.", why = "no line does it" },
  { "scene: light with a text", P.light, 'line 2: `light` is always a number, and this is the text "on".', why = "Tell can't know which number" },
  { "scene: text with yes", P.text, "line 2: `text` is always a text, and this is yes.", why = "Tell can't know which text" },
  { "scene: a key without quotes", P.key, "line 3: There is no `gold` here. If it's text, it needs quotes: `if with is \"gold\"`", fix = { 'if with is "gold"' } },
  { "scene: a lamp that is never given", P.held, "line 3: There is no `my_lamp` here. Give it a value first, like: `my_lamp = 5`", why = "it goes above, straight in the door" },
}
local DOOR, LAMP, CAT = 1, 3, 6                                      -- LAMP: the second of three. 2 and 4 are the others, 5 the second door
local GOLD = 'unlock "gold"'
return {
  small = programs,
  main = function(H)
    local function is(name, got, want) H.check("scene: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
    -- a room with that program. go(seconds), send(event, ...) and then a step, take(source): saves it. card(N), object(N), value(N, name),
    -- light(): of the three lamps, answer(): as in the lines
    local function open(source)
      local run, _, hears = H.fresh(7, "scene")
      local r = { told = "", run = run }
      function hears.problem(line, text) r.told = r.told .. ("line %s: %s"):format(tostring(line), text) end
      hears.bug = function(text) error(text, 0) end
      local ok, line, text = run:start(source)
      if not ok then error(("line %d: %s"):format(line, text), 0) end
      function r.go(seconds) run:go_to(run:reached() + seconds * run.SECOND) end
      function r.send(...) run:send(...); run:step() end
      function r.take(new) local fine, _, why = run:replace(new); run:step(); return fine or why end
      local function all(what, n)
        local found = {}
        for _, l in ipairs(run:look("lines")) do if l[1] == what and (n == nil or l[2] == n) then found[#found + 1] = l end end
        return found
      end
      local function text_of(l, from) local s = {} for i = from, #l do s[#s + 1] = H.runtime("scene").text(l[i]) end return table.concat(s, " ") end
      function r.card(n) local s = {} for i, l in ipairs(all("row", n)) do s[i] = text_of({ l[3], l[4], l[5], l[8], l[9] }, 1) end return table.concat(s, " | ") end
      function r.limits(n) local s = {} for i, l in ipairs(all("row", n)) do s[i] = text_of({ l[3], l[6], l[7] }, 1) end return table.concat(s, " | ") end
      function r.words(n) local s = {} for i, l in ipairs(all("word", n)) do s[i] = text_of(l, 3) end return table.concat(s, ", ") end
      function r.object(n) local l = all("object", n)[1]; return l and text_of(l, 3) end
      function r.value(n, name) for _, l in ipairs(all("row", n)) do if l[3] == name then return l[9] end end end
      function r.light() local s = {} for i = 2, 4 do local l = all("object", i)[1]; s[#s + 1] = l and text_of({ l[6] }, 1) or "-" end return table.concat(s, " ") end
      function r.answer() local l = all("answer")[1]; return l and text_of(l, 2) end
      function r.count(what) return #all(what) end
      function r.kinds() local s = {} for i, l in ipairs(all("kind")) do s[i] = l[2] end return table.concat(s, " ") end
      r.go(0.05)
      return r
    end
    local FIRST = H.source(PROGRAM)

    H.try(H.name(PROGRAM), function()                                -- its name is what tests/break.sh looks for
      local r = open(FIRST)
      H.check(H.name(PROGRAM), r.told == "" and r.count("object") == 6, r.told)
      is("the card of a lamp", r.card(LAMP), "light number line 0 1 | flicker yes or no line 0 no | x number line 0 200 | y number line 0 70")
      is("the card of a door", r.card(DOOR), "my_lamp thing line 0 nothing | key text line 0 gold | text text line 0 closed | x number line 0 50 | y number line 0 110")
      is("how far a number goes", r.limits(LAMP), "light 0 10 | flicker   | x 0 400 | y 0 300")
      is("the words a door knows", r.words(DOOR) .. "|" .. r.words(LAMP), "unlock with|")
      is("how a door is seen", r.object(DOOR), "on 50 110 0 door 1 closed")
      is("what can be added", r.kinds(), "door lamp cat")

      r.send("card", DOOR, "my_lamp", tostring(LAMP)); r.send("do", DOOR, GOLD)
      is("only the picked lamp gets light, and it began after the door", r.light(), "1 10 1")
      is("only that door opens", r.value(DOOR, "text") .. " " .. r.value(5, "text"), "open closed")
      is("the answer", r.answer(), '1 yes `door 1` does `unlock "gold"`.')
      is("the picked one is on the card", r.card(DOOR):match("^[^|]*"), "my_lamp thing own 3 lamp 2 ")
      r.go(2.1); is("and it closes again", r.light() .. " " .. r.value(DOOR, "text"), "1 1 1 closed")
      r.send("do", DOOR, 'unlock "silver"'); is("a wrong key", r.light() .. " " .. r.value(DOOR, "text"), "1 1 1 wrong key")
      r.send("card", DOOR, "key", "silver"); r.send("do", DOOR, 'unlock "silver"'); is("another key on the card", r.light(), "1 10 1")
      r.send("do", 5, 'unlock "silver"'); is("and the other door has its own", r.value(5, "text"), "wrong key"); r.go(2.1)
      r.send("do", DOOR, 'unlok "gold"'); is("a misspelled word", r.answer(), "1 no `door` knows no word `unlok`. Did you mean `unlock`?")
      r.send("do", DOOR, "unlock gold"); is("a text without quotes", r.answer(), '1 no `gold` is no value. Text needs quotes, like: `unlock "gold"`')
      r.send("do", DOOR, "unlock"); is("a value too few", r.answer(), "1 no `unlock` takes one value, and it got 0.")
      r.send("do", DOOR, "5"); is("no word", r.answer(), '1 no Write a word that its lines teach, like: `unlock "gold"`')
      is("nothing of it is a problem of the program", r.told, "")

      r.send("take", LAMP); r.go(0.05)
      is("a lamp that is taken away: the door holds nothing", r.card(DOOR):match("^[^|]*") .. r.light(), "my_lamp thing own 0 nothing 1 - 1")
      r.send("add", "lamp"); is("one more has a number of its own", r.object(7), "on 200 150 1 lamp 4 ")
      r.send("card", DOOR, "my_lamp", "7"); r.send("card", DOOR, "key", "gold"); r.send("do", DOOR, GOLD); is("and can be picked too", r.object(7), "on 200 150 10 lamp 4 ")
      r.send("card", DOOR, "my_lamp", "nothing"); is("or nothing", r.card(DOOR):match("^[^|]*"), "my_lamp thing own 0 nothing ")
    end)
    H.try("scene: nothing picked", function()
      local r = open(FIRST)
      r.send("do", DOOR, GOLD)
      H.check("scene: with nothing picked it is told on its line", r.told:find("^line 9: ") ~= nil and r.told:find("`light`", 1, true) ~= nil, r.told)
      r.told = ""; r.send("do", DOOR, GOLD); is("once", r.told, "")
      r.send("card", 5, "key", "x"); r.send("do", DOOR, GOLD)
      H.check("scene: and again after a card was changed", r.told:find("^line 9: ") ~= nil, r.told)
      is("and the door stays closed", r.value(DOOR, "text"), "closed")
    end)
    H.try("scene: cards", function()
      local r = open(P.two)
      is("without lines one is there, and off", r.object(DOOR) .. "|" .. r.card(DOOR), "off 50 110 0 door 1 |")
      r.send("card", LAMP, "n", "7"); r.go(0.05)
      is("two with other values do other things", r.object(2) .. "|" .. r.object(LAMP), "on 130 70 2 lamp 1 |on 200 70 2 lamp 2 seven")
      r.send("card", LAMP, "light", "11"); is("too much", r.answer(), "3 no `light` is always a number from 0 to 10, and this is the number 11.")
      r.send("card", LAMP, "light", "x"); is("no number", r.answer(), "3 no `light` can't be `x`. It takes: number.")
      r.send("card", LAMP, "lihgt", "5"); is("no such name", r.answer(), "3 no `lihgt` can't be changed here.")
      is("and it is as it was", r.value(LAMP, "light"), "2")
      r.send("card", LAMP, "light", "5"); is("a right one", tostring(r.answer()) .. r.value(LAMP, "light"), "nil5")
      r.send("card", 99, "light", "5"); r.send("take", 99); r.send("move", 99, 1, 1); is("one that isn't there any more", r.count("object"), 6)
    end)
    H.try("scene: the kinds", function()
      local r = open(P.odd)
      is("what can't be told or isn't worked out", r.card(DOOR), "a  line 0 nothing | b time line 0 2s | c thing line 0 nothing | d  line 0 0 | e list line 0 1, 2 | f thing line 0 lamp | x number line 0 50 | y number line 0 110")
      r.send("card", DOOR, "a", "5"); is("where the kind can't be told", r.answer(), "1 no `a` can't be changed here.")
      r.send("card", DOOR, "b", "5s"); is("a kind that has no field here", r.answer(), "1 no `b` can't be changed here.")
      r.take(P.values); r.send("do", DOOR, 'say_it "a b" 2.5 yes nothing'); is("values of all kinds", r.object(DOOR), "on 50 110 1 door 1 a b|2.5|yes|yes"); is("a word of the left edge is offered to all", r.words(DOOR), "say_it a b c d")
    end)
    H.try("scene: places", function()
      local r = open(P.places)
      is("near", r.object(2), "on 130 70 0 lamp 1 ")
      r.send("move", 2, 180, 20); is("moved from outside, and its lines see it", r.object(2), "on 180 20 0 lamp 1 far")
      r.send("do", 2, "home"); is("its lines move it", r.object(2), "on 9 20 0 lamp 1 far")
      r.send("do", 2, "pull_it"); is("a part is where its object is", r.object(2), "on 9 25 0 lamp 1 far")
      r.send("move", 2, 900, -5); r.send("card", 2, "y", "77"); is("never out of the room", r.object(2), "on 400 77 0 lamp 1 far")
      r.send("add", "lamp"); r.take(P.own_x); is("one that was added while it ran", r.object(7), "on 33 150 1 lamp 4 far"); r.take(P.two)
      is("goes back to its place when the line is gone", r.object(7) .. "|" .. r.object(4), "on 200 150 2 lamp 4 far|on 270 70 2 lamp 3 far")
      is("a line with a place moves all of them", (function() local o = open(P.own_x); return o.object(2) .. "|" .. o.card(4) end)(), "on 33 70 1 lamp 1 |x number line 0 33 | light number line 0 1 | y number line 0 70")
    end)
    H.try("scene: the cat", function()
      local r = open(FIRST)
      local from = r.value(CAT, "x"); r.go(1)
      H.check("scene: the cat walks", r.value(CAT, "x") ~= from and r.object(CAT):match("^on (%S+)") == r.value(CAT, "x"), r.object(CAT))
      for _, x in ipairs { 0, 400, 0.5 } do for _, speed in ipairs { "1", "-1", "7" } do
        r.send("card", CAT, "speed", speed); r.send("move", CAT, x, 230); local at = r.value(CAT, "x"); r.go(1)
        H.check(("scene: it turns around, from %s with %s"):format(x, speed), r.told == "" and r.value(CAT, "x") ~= at, r.told .. r.object(CAT))
      end end
    end)
    -- `every 0.5s` comes at 0.5, 1, 1.5 ... and `light = 10 - light` turns 1 into 9 and 9 into 1. So all three have 9 from 0.5 on, 1 from 1 on, and
    -- so on. Each `send` here takes a step of the picture too, 1/60 s
    H.try("scene: one is held", function()
      local r = open(P.blinks)
      r.go(0.65); is("three that blink, at 0.7", r.light(), "9 9 9")
      r.send("hold", LAMP, true); is("one is held, 0.3 before its next turn", r.object(LAMP), "held 200 70 9 lamp 2 ")
      is("nothing is wrong with that", tostring(r.answer()), "nil")
      r.go(0.4); is("the others go on, at 1.1", r.light(), "1 9 1")
      r.go(0.5); is("and on, at 1.6", r.light() .. " " .. r.object(2):match("^%S+"), "9 9 9 on")
      r.send("card", LAMP, "light", "4"); is("a held one takes a value", r.light() .. " " .. tostring(r.answer()), "9 4 9 nil")
      r.send("move", LAMP, 210, 80); is("and the hand moves it", r.object(LAMP), "held 210 80 4 lamp 2 ")
      r.send("do", LAMP, "blink"); is("a word is answered", r.answer(), "3 no `lamp` is held still, so it doesn't do `blink`.")
      r.send("hold", LAMP, true); is("held once more is held", r.object(LAMP):match("^%S+") .. " " .. tostring(r.answer()), "held nil")
      r.go(0.25); is("at 1.93", r.light(), "9 4 9")
      r.send("hold", LAMP, false); is("let go", r.object(LAMP):match("^%S+"), "on")
      r.go(0.1); is("at 2.05 the others had their turn", r.light(), "1 4 1")
      r.go(0.15); is("at 2.2 it still has some of its 0.3 left", r.light(), "1 4 1")
      r.go(0.15); is("and at 2.35 it had its turn: 10 - 4", r.light(), "1 6 1")
      r.go(0.5); is("from then on each half second", r.light(), "9 4 9")
      is("nothing was told", r.told, "")
    end)
    H.try("scene: held, and other lines", function()
      local r = open(P.blinks)
      r.send("hold", LAMP, true); r.take(P.blinks_new); r.go(0.05)
      is("it is still held", r.object(LAMP):match("^%S+") .. " " .. r.object(2):match("^%S+"), "held on")
      r.take(P.lanp); is("without lines it is off", r.object(LAMP):match("^%S+"), "off")
      r.send("hold", LAMP, false); is("and can't be let go", r.answer(), "3 no The program has no lines for `lamp`.")
      r.take(P.blinks); r.go(0.05); is("its lines are back, and it is held", r.object(LAMP):match("^%S+"), "held")
      r.run:start(P.blinks); r.go(0.05); is("over: nothing is held", r.object(LAMP):match("^%S+"), "on")
      r.send("hold", 99, true); is("one that isn't there", r.count("object") .. r.told, "6")
    end)
    H.try("scene: a door is held in the middle of its word", function()
      local r = open(FIRST)
      r.send("card", DOOR, "my_lamp", tostring(LAMP)); r.send("do", DOOR, GOLD); r.go(1); r.send("hold", DOOR, true); r.go(5)
      is("it stays open", r.value(DOOR, "text") .. " " .. r.light(), "open 1 10 1")
      r.send("hold", DOOR, false); r.go(0.9); is("for the rest of its 2 seconds", r.value(DOOR, "text"), "open")
      r.go(0.2); is("and closes", r.value(DOOR, "text") .. " " .. r.light() .. r.told, "closed 1 1 1")
    end)
    H.try("scene: other lines", function()
      local r = open(FIRST)
      r.send("card", DOOR, "my_lamp", tostring(LAMP)); r.send("card", LAMP, "light", "40"); r.send("card", LAMP, "light", "4"); r.send("do", LAMP, "x"); r.send("move", LAMP, 210, 80)
      r.take(P.brighter)
      is("the lamps have the new value, and one its own", r.light(), "2 4 2")
      is("the card is still there, and the place", r.object(LAMP) .. r.card(DOOR):match("^[^|]*"), "on 210 80 4 lamp 2 my_lamp thing own 3 lamp 2 ")
      is("the answer goes with the old lines", tostring(r.answer()), "nil"); is("a wrong one", tostring(r.take(P.wrong) ~= true) .. r.light(), "true2 4 2")
      r.take(P.lanp); r.go(0.05)
      is("its name misspelled: they are off", r.object(LAMP) .. "|" .. r.card(LAMP) .. "|" .. r.card(DOOR):match("^[^|]*") .. "|" .. r.kinds(), "off 210 80 0 lamp 2 ||my_lamp thing own 0 nothing |door cat lanp")
      r.send("move", LAMP, 220, 80); r.send("do", LAMP, "blink"); is("one that is off hears nothing", r.answer(), "3 no The program has no lines for `lamp`.")
      r.take(FIRST); r.go(0.05)
      is("and right again", r.light() .. "|" .. r.object(LAMP) .. r.card(DOOR):match("^[^|]*"), "1 4 1|on 220 80 4 lamp 2 my_lamp thing own 3 lamp 2 ")
      r.send("do", DOOR, GOLD); is("the door holds the same one", r.light(), "1 10 1")
      is("nothing is there twice", r.count("object") .. " " .. #r.run:look("lines"), "6 37")
      is("nothing was told", r.told, "")

      r.take(P.no_key); r.send("card", DOOR, "text", "hello")
      r.send("card", 5, "key", "x"); is("a line that is gone", r.answer(), "5 no `key` can't be changed here."); r.take(FIRST)
      is("begins as the line says, and the other stays", r.value(5, "key") .. " " .. r.value(DOOR, "text"), "gold hello")
      r.run:start(FIRST); r.go(0.05)
      is("over: the room of the beginning", r.light() .. r.object(LAMP) .. r.card(DOOR):match("^[^|]*") .. tostring(r.answer()), "1 1 1on 200 70 1 lamp 2 my_lamp thing line 0 nothing nil")
    end)
    H.try("scene: a card waits for its line", function()
      local r = open(FIRST)
      r.send("card", LAMP, "flicker", "yes"); r.send("card", LAMP, "light", "3")
      r.take(P.no_flicker); r.send("card", LAMP, "light", "2")
      r.take(FIRST); is("the name is back, and so is its value", r.value(LAMP, "flicker") .. " " .. r.value(LAMP, "light"), "yes 2")
    end)
    H.try("scene: a new thing", function()
      local r = open(P.two)
      r.take(P.tree); is("nothing comes by itself", r.count("object") .. " " .. r.kinds(), "6 lamp tree")
      r.send("add", "tree"); is("added", r.object(7), "on 200 150 0 tree 1 green")
      r.send("add", "stone"); is("one without lines", r.object(8), "off 200 150 0 stone 1 ")
      r.send("do", 8, "roll"); is("hears nothing", r.answer(), "8 no The program has no lines for `stone`.")
      r.take(P.stone); is("until it has some", r.object(8), "on 200 150 0 stone 1 grey")
    end)
    H.try("scene: looked at after the end", function()
      local r = open(FIRST)
      r.run:stop(); is("a thing knows no words any more, and all else is there", r.count("word") .. " " .. r.count("object") .. " " .. r.object(LAMP), "0 6 on 200 70 1 lamp 2 ")
    end)
    H.try("scene: 50 that come and go", function()
      local r = open(FIRST)
      local function kept() local n = 0; for _, m in ipairs(r.run.T.memories) do for _ in pairs(m) do n = n + 1 end end return n end
      local before = kept()
      for i = 7, 56 do r.send("add", "lamp"); r.send("take", i) end
      is("nothing is kept of those that are gone", kept() - before, 0)
    end)
    H.try("scene: 500 more", function()
      local r = open(FIRST)
      for i = 7, 506 do r.run:send("add", "lamp"); r.run:send("card", i, "light", tostring(i % 10)) end
      r.go(0.05); r.take(P.new_line); r.go(0.05)
      local wrong = 0
      for _, l in ipairs(r.run:look("lines")) do
        if l[1] == "object" and l[2] > 6 and not (l[3] == "on" and l[6] == l[2] % 10 and l[8] == "new") then wrong = wrong + 1 end end
      is("all are there, with their cards and the new line", r.count("object") .. " " .. wrong .. r.told, "506 0")
    end)
    H.planted("scene", PLANTED)
  end,
}
