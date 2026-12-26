-- what the tests run for the falling game: the two words, and the program beside them with a basket that stands still and one that
-- follows. Worked out by hand.
local PROGRAM = "apps/catch/program.tell"
local FALLS = "stone\n  y = -300\n  while yes\n    fall 4\nwait 10s"
local P = {
  -- the second stone falls twice as fast, from where the first one is by then
  drops = "stone\n  y = 0\n  while yes\n    fall 4", drops_then = "gravity = 2\nstone\n  y = 0\n  while yes\n    fall 4\n    n = 1",
  falls = FALLS, twice = "gravity = 2\n" .. FALLS, never = "gravity = 0\n" .. FALLS,
  -- `screen` is the games' word, so this also says that `fall` knows how high their screen is
  edge = "stone\n  y = screen.height + 40\n  wait 1s\n  fall 1\n  wait 1s\n  fall 1\nwait 10s",
  seen = 'n = 0\nshow "{n}"\nstone\n  y = 0\n  while yes\n    fall 5000\n  when y > 600\n    n += 1\nwait 10s',
  below = "gravity = -1", less = "gravity = 1\ngravity -= 2", text = 'gravity = "a"', slip = "gravty = 2",
  back = "stone\n  fall -4", time = "stone\n  fall 4s", bare = "stone\n  fall", two = "stone\n  fall 4 5", value = "stone\n  x = fall 4",
  word = "stone\n  flal 4", near = "stone\n  fal 4", print = "print 4", ask = 'x = ask "a"',
}
local NAMED = "the right name is in it"
local PLANTED = {
  { "catch: gravity as a text", P.text, 'line 1: `gravity` is always a number, and this is the text "a".', why = "Tell can't know which number" },
  { "catch: a slip in gravity", P.slip, "remark line 1: `gravty` gets a value, but nothing ever uses it. Did you mean `gravity`?", why = NAMED },
  { "catch: a slip in fall", P.word, "line 2: There is no word `flal`. Did you mean `fall`?", why = NAMED },
  { "catch: a slip that is as near to two words", P.near, "line 2: There is no word `fal`. Did you mean `fail` or `fall`?", why = "both names are in it" },
  { "catch: fall without a number", P.bare, "line 2: `fall` needs a value after it. For example: fall 4", fix = { "fall 4" } },
  { "catch: fall with two", P.two, "line 2: `fall` takes one value, and this line gives it 2.", why = "Tell can't know which one" },
  { "catch: fall as a value", P.value, "line 2: `fall` does something, it isn't a value. Put it on its own line.", why = "Tell can't know what was meant" },
  { "catch: print, which nobody would see", P.print, 'line 1: There is no word `print`. Write `show`, like: `show "score {score}"`', why = NAMED },
  { "catch: ask, which has no box", P.ask, "line 1: There is no `ask` here. There is no box to type in here. Ask for a key: `when key space`", why = "it says what there is" },
}
local TOLD = {                                                       -- while it runs
  { "gravity below 0", P.below, "line 1: `gravity` is always a number from 0 up, and this is the number -1." },
  { "gravity that goes below 0", P.less, "line 2: `gravity` is always a number from 0 up, and this is the number -1." },
  { "fall up", P.back, "line 2: `fall` needs a number from 0 up, and this is the number -4. For example: fall 4" },
  { "fall with a time", P.time, "line 2: `fall` needs a number from 0 up, and this is the time 4s. For example: fall 4" },
}
return {
  small = { catch = P },
  examples = { fall = "stone\n  HERE" },
  main = function(H)
    local SECOND = H.module("moment").SECOND
    local function open(source, a_second, seed)                      -- a_second: how many steps it has. Gives the run, its insides and go(seconds)
      local run, T, hears = H.fresh(seed or 7, "catch", { step = SECOND / a_second })
      hears.problem = function(line, text) error(("line %s: %s"):format(tostring(line), text), 0) end
      local ok, line, text = run:start(source)
      if not ok then hears.problem(line, text) end
      return run, T, function(seconds) for _ = 1, seconds * a_second do run:step() end end
    end
    local function is(name, got, want) H.check("catch: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
    local function a_second_of(source, a_second)                     -- how far it falls in one
      local _, T, go = open(source, a_second)
      go(0.5)
      local stone = T.kinds.stone.all[1]
      local from = stone.y
      go(1)
      return math.floor((stone.y - from) * 1e6 + 0.5) / 1e6
    end
    for _, c in ipairs { { "falls", 240 }, { "twice", 480 }, { "never", 0 } } do for _, a_second in ipairs { 60, 120 } do      -- 4 in each of 60
      H.try("catch: " .. c[1] .. a_second, function() is(("%s, %d steps a second"):format(c[1], a_second), a_second_of(P[c[1]], a_second), c[2]) end)
    end end
    H.try("catch: below the screen", function()
      local _, T, go = open(P.edge, 60)
      go(1.5); is("just below the screen it is still there", #T.kinds.stone.all, 1)
      go(1); is("the next time it is taken away", #T.kinds.stone.all, 0)
    end)
    H.try("catch: a program in the place of another", function()
      local _, _, T = H.replaced("catch", { P.drops, P.drops_then }, 0.5, 0.5)
      local all, y = T.kinds.stone.all, nil
      y = all[1] and all[1].y or 0                                   -- 4 a step for 30 steps, then 8 for 30
      H.check("catch: what falls does it once, and goes on from there", #all == 1 and math.abs(y - 360) <= 12, #all .. " " .. y)
    end)
    H.try("catch: seen", function()
      local _, T, go = open(P.seen, 60)
      go(1); is("a `when` sees it below the screen, however fast", T.shown() .. " " .. #T.kinds.stone.all, "1 0")
    end)

    local function sign(run)                                         -- what stands in the middle
      for _, t in ipairs(run:look("picture").things) do if t.text ~= "" then return t.text end end
      return "none"
    end
    H.try(H.name(PROGRAM), function()                                -- its name is what tests/break.sh looks for
      local run, T, go = open(H.source(PROGRAM), 60)
      go(5); H.check(H.name(PROGRAM), sign(run) == "click or press space to play" and #T.kinds.fruit.all == 0, "it doesn't wait for a click")
    end)

    -- the game. follow: what is done before each step, with where the lowest fruit is
    local function play(seed, most, follow)
      local run, T, go = open(H.source(PROGRAM), 60, seed)
      go(1); run:send("click", 400, 300)
      for step = 1, most * 60 do
        local low
        for _, t in ipairs(run:look("picture").things) do if t.shape == "circle" and t.y < 560 and (not low or t.y > low.y) then low = t end end
        if follow and low then follow(run, T.kinds.basket.all[1], low.x) end
        run:step()
        if T.main.lives == 0 then run:step(); return run, T, go, step / 60 end
      end
      return run, T, go
    end
    local function mouse(run, _, x) run:send("mouse", x, 300) end
    local held
    local function keys(run, basket, x)                              -- as a person: one arrow at a time, and none when it is there
      local middle = basket.x + basket.width / 2
      local want = x < middle - 20 and "left" or x > middle + 20 and "right" or nil
      if want == held then return end
      if held then run:send("up", held) end
      if want then run:send("down", want) end
      held = want
    end
    for seed = 1, 5 do H.try("catch: played " .. seed, function()
      local run, T, go, over = play(seed, 60)
      H.check("catch: a basket that stands still loses, by chance " .. seed, over ~= nil, "it still has " .. T.main.lives)
      if seed == 1 then
        go(3); is("nothing goes on after the end", ("%d %d"):format(T.main.lives, #T.kinds.fruit.all), "0 0")
        is("it says how to play again", sign(run), ("%d"):format(T.main.score) .. " caught. click or press space to play again")
        T.main.score = 9
        run:send("down", "space"); go(0.1); is("space begins again", ("%d %d %d"):format(T.main.score, T.main.lives, #T.kinds.fruit.all), "0 3 1")
        is("and the sign is gone", sign(run), "none")
      end
      for name, follow in pairs { mouse = mouse, keys = keys } do
        held = nil
        local _, played = play(seed, 20, follow)
        H.check(("catch: one that follows by %s scores, by chance %d"):format(name, seed), played.main.score >= 15 and played.main.lives > 0,
          ("%s caught, %s lives"):format(played.main.score, played.main.lives))
      end
    end) end

    H.try("catch: at once", function()
      local run, T = open(H.source(PROGRAM), 60)
      run:step(); run:send("click", 400, 300); run:step(); run:step()
      local basket = T.kinds.basket.all[1]
      run:send("mouse", 200, 300); run:step(); is("the basket is at the mouse one step later", basket.x + basket.width / 2, 200)
      run:send("down", "right"); run:step(); is("and it moves one step after a key goes down", basket.x + basket.width / 2 > 200, true)
      run:send("up", "right")
      local hops = false
      while T.main.score == 0 do run:send("mouse", T.kinds.fruit.all[1].x, 300); run:step() end
      for _ = 1, 10 do run:step(); hops = hops or basket.y < 540 end
      is("it hops when it caught one", hops, true)
      for _ = 1, 10 do run:step() end
      is("and is back where it was", math.abs(basket.y - 540) < 1e-6, true)
    end)
    H.planted("catch", PLANTED)
    for _, c in ipairs(TOLD) do H.try("catch: " .. c[1], function()
      local _, told = H.small("catch", c[2], 5)
      is(c[1], told, c[3])
    end) end
  end,
}
