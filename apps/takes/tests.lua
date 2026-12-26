-- what the tests run for lines and buttons: the program beside them with presses at set steps, and slips. Worked out by hand.
local PROGRAM = "apps/takes/program.tell"
local P = {
  shown = 'show "all"\none\n  show "of one"\ntwo\n  wait 0s', shown_then = 'm = 1\nshow "all"\none\n  n = m\n  show "of one"\ntwo\n  wait 0s\nthree\n  wait 0s',
  any = 'n = 0\nshow "{n}"\nwhen pressed\n  n += 1\na\n  wait 0s\nb\n  wait 0s',
  names = 'loud\n  wait 0s\nquiet\n  label = 5\n  off = yes\n  when pressed\n    show "never"',
  goes = 'one\n  label = "one"\ntwo\n  label = "two"\n  when pressed\n    label = "2"',
  label = 'next\n  label = yes', word = 'next\n  when presed\n    wait 1s', text = 'shw "a"', none = "show", bare = "show take",
  value = 'next\n  title = "a"', gray = 'next\n  disabled = yes', print = 'print "a"', once = 'next\n  if pressed\n    label = "a"',
  number = 'next\n  off = 1', click = 'next\n  when clicked\n    label = "a"',
}
-- slips: the messages are the ones Tell gives for its own words
local ONCE = "This `if` looks only once, right at the start. To do it each time it happens: `when pressed`. To do it for as long as it lasts: `while pressed`"
local PLANTED = {
  { "takes: label with a wrong sort", P.label, "line 2: `label` is always a text, and this is yes.", why = "Tell can't know which text" },
  { "takes: a slip in pressed", P.word, "line 2: There is no `presed` to wait for. Did you mean `pressed`? For a new word: `teach presed`", why = "the right name is in it" },
  { "takes: a slip in show", P.text, "line 1: There is no word `shw`. Did you mean `show`?", why = "the right name is in it" },
  { "takes: show without a text", P.none, 'line 1: `show` needs a value after it. For example: show "take {take}"', why = "Tell can't know which text" },
  { "takes: show without quotes", P.bare, 'line 1: There is no `take` here. If it\'s text, it needs quotes: `show "take"`', fix = { 'show "take"' } },
  { "takes: another name for label", P.value, 'remark line 2: `title` changes nothing here. Write `label`, like: `label = "next take"`', fix = { 'label = "next take"' } },
  { "takes: another name for off", P.gray, "remark line 2: `disabled` changes nothing here. To make it gray: `off = yes`", fix = { "off = yes" } },
  { "takes: print, which nobody would see", P.print, 'line 1: There is no word `print`. Write `show`, like: `show "hello"`', fix = { 'show "hello"' } },
  { "takes: if pressed", P.once, "remark line 2: " .. ONCE, fix = { "when pressed", "while pressed" } },
  { "takes: off with a number", P.number, "line 2: `off` is always yes or no, and this is the number 1.", why = "Tell can't know which" },
  { "takes: clicked", P.click, "line 2: There is no `clicked` here. Write `pressed`, like: `when pressed`", fix = { "when pressed" } },
}
return {
  small = { takes = P },
  examples = { pressed = "next\n  HERE", show = "take = 1\nHERE" },
  main = function(H)
    local function open(source)                                      -- gives press(N, ...), all in one step, and seen(): what the lines are now
      local run, _, hears = H.fresh(7, "takes")
      hears.problem = function(line, text) error(("line %s: %s"):format(tostring(line), text), 0) end
      local ok, line, text = run:start(source)
      if not ok then hears.problem(line, text) end
      run:step()
      -- a step with them, and one without: nobody presses twice in a sixtieth of a second
      local function press(...) for _, n in ipairs { ... } do run:send("press", n) end run:step(); run:step() end
      return press, function()
        local r = {}
        for i, l in ipairs(run:look("lines")) do r[i] = table.concat(l, " ") end
        return table.concat(r, " | ")
      end
    end
    local function is(name, got, want) H.check("takes: " .. name, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end

    H.try(H.name(PROGRAM), function()                                -- its name is what tests/break.sh looks for
      local press, seen = open(H.source(PROGRAM))
      H.check(H.name(PROGRAM), seen():find("next take", 1, true) ~= nil, seen())
      local function should(name, take, good, keep)
        is(name, seen(), ("line take %d | line good takes: %s | button 1 on next take | button 2 %s good one | button 3 on start again"):format(take, good, keep)) end
      should("at the start", 1, "nothing", "on")
      press(2); should("the first one is good", 1, "1", "off")
      press(2); should("the same take isn't put on it twice", 1, "1", "off")
      press(1); should("the second take", 2, "1", "on")
      press(1); press(2); should("3 takes, 2 good", 3, "1, 3", "off")
      press(3); should("from the start again", 1, "nothing", "on")
    end)
    H.try("takes: any button", function()
      local press, seen = open(P.any)
      press(1); press(2); press(1, 2)                                -- two in one step are one: `when` looks once in a step
      is("any button, at the left edge", seen(), "line 3 | button 1 on a | button 2 on b")
      press(3); is("a button that isn't there", seen(), "line 3 | button 1 on a | button 2 on b")
    end)
    H.try("takes: names", function()
      local press, seen = open(P.names)
      press(2); is("without a label its name, and an off one does nothing", seen(), "button 1 on loud | button 2 off 5")
    end)
    H.try("takes: places", function()
      local press, seen = open(P.goes)
      press(2); is("a new label, and it keeps its number", seen(), "button 1 on one | button 2 on 2")
    end)
    H.try("takes: a program in the place of another", function()
      local got, run = H.replaced("takes", { P.shown, P.shown_then }, 0.1, 0.1)
      for _, l in ipairs(run:look("lines")) do got = got .. " | " .. table.concat(l, " ") end
      is("nothing is there twice, and buttons keep their numbers", got, "<taken> | line all | line of one | button 1 on one | button 2 on two | button 3 on three")
    end)
    H.planted("takes", PLANTED)
  end,
}
