-- <lua5.4> skill/tests/check.lua TASK ANSWER     from Tell's folder: is every fact of that task a yes? ANSWER is a folder with
--   `mine.tell` in it (13: `words.lua` and `clouds.tell`, 14: `words.lua` and `host.lua`, 15: these and `garden.tell`), or a program. One line for each fact. Ends with 1 if one is a no.
-- <lua5.4> skill/tests/check.lua play TASK       what comes out of the program of an explanation, for the second judge
-- Programs are played through tests/host.lua, and the facts are looked for in what comes out: what is asked, printed, told,
-- and every thing in the picture. No name that a program gave counts. The facts stand in tasks.md.
local ME, WHAT, WHERE = arg[0], arg[1], arg[2]
local LUA, HERE = arg[-1], ME:match("^(.*)/[^/]*$")
local STEPS, SOON = 60, 6                                            -- in a second; 0.1 s, as tasks.md says
local H = dofile("tests/host.lua"); dofile("tests/harness.lua")(H)

local facts, most, judged = {}, 0, {}
local function fact(n, ok, why)
  facts[n] = facts[n] or { ok = true }; most = math.max(most, n)
  if not ok and facts[n].ok then facts[n].ok, facts[n].why = false, tostring(why or "") end
end
local function read(path) local f = io.open(path, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
local function f(seconds) return math.floor(seconds * STEPS + 0.5) end

-- One play. act(step, now, run) comes before each step and see(step, now, run) after it. hears: what is wanted of what is told
local function play(app, source, seconds, seed, act, see, hears)
  local run, _, heard = H.fresh(seed or 1, app)
  for name, fn in pairs(hears or {}) do heard[name] = fn end
  heard.problem = function(line, text) fact(0, false, ("line %s: %s"):format(tostring(line), text)) end
  heard.bug = function(text) fact(0, false, "Tell itself: " .. tostring(text)) end
  heard.remark = function() end                                      -- it runs, so it is no mistake
  local ok, line, text = run:start(source)
  if not ok then fact(0, false, ("line %s: %s"):format(tostring(line), text)) return nil end
  for step = 1, f(seconds) do
    if act then act(step, (step - 1) / STEPS, run) end
    run:step()
    if see and see(step, step / STEPS, run) == "enough" then break end
  end
  return run
end

-- ---------------------------------------------------------------- quiz
local THINKS = 0.5                                                   -- seconds before an answer, as in play.lua
-- reply(question, how many-th) -> what is typed. Gives { text, at, answered } for each question, and what is printed
local function quiz(source, seconds, seed, reply, log)
  local asks, prints, waits, now = {}, {}, nil, 0
  play("quiz", source, seconds, seed, function(_, t, run)
    now = t
    if waits and t >= waits.at + THINKS then
      local typed = tostring(reply(waits.text, #asks))
      if log then log(t, "typed: " .. typed) end
      waits.answered, waits = t, nil
      run:send("answer", typed)
    end
  end, nil, {
    ask = function(text) waits = { text = text, at = now }; asks[#asks + 1] = waits; if log then log(now, "asks: " .. text) end end,
    print = function(text) prints[#prints + 1] = { text = text, at = now, after = #asks }; if log then log(now, "prints: " .. text) end end })
  return asks, prints
end
local function count(prints, want) local n = 0; for _, p in ipairs(prints) do if p.text == want then n = n + 1 end end return n end
local function printed(prints) local r = {}; for i, p in ipairs(prints) do r[i] = p.text end return table.concat(r, " / ") end

local check = {}
check["01"] = function(source)
  local all, different = {}, false
  local function sum(text)
    local a, b = text:match("^What is (%d+) times (%d+)%?$")
    return tonumber(a), tonumber(b)
  end
  for seed = 1, 3 do
    local function right(text) local a, b = sum(text); return a and a * b or 0 end
    local asks, prints = quiz(source, 30, seed, right)
    local list = {}
    for i, q in ipairs(asks) do
      list[i] = q.text
      local a, b = sum(q.text)
      fact(1, a and a >= 2 and a <= 9 and b >= 2 and b <= 9, q.text)
      if asks[i + 1] and q.answered then
        fact(4, asks[i + 1].at - q.answered >= 0.8 - 1e-6, ("%.2f s after answer %d"):format(asks[i + 1].at - q.answered, i)) end
    end
    all[seed] = table.concat(list, " / ")
    fact(1, #asks == 5, #asks .. " questions")
    fact(2, count(prints, "Right!") == 5 and count(prints, "5 of 5") == 1 and count(prints, "Perfect!") == 1, printed(prints))
    local _, less = quiz(source, 30, seed, function(text, n) return n == 3 and 1 or right(text) end)
    fact(3, count(less, "4 of 5") == 1 and not printed(less):find("Perfect"), printed(less))
  end
  for seed = 2, 3 do different = different or all[seed] ~= all[1] end
  fact(1, different, "the same five each time: " .. all[1]); fact(4, true)
end
check["05"] = function(source, before)
  local function with(list) return quiz(source, 20, 1, function(_, n) return list[n] end) end
  local STAR = "A star! Three in a row"
  local function star(prints) for _, p in ipairs(prints) do if p.text == STAR then return p.after end end end
  local old = quiz(before, 20, 1, function() return 0 end)
  local function same(asks, prints)
    fact(4, #asks == #old, #asks .. " questions")
    for i, q in ipairs(old) do fact(4, asks[i] and asks[i].text == q.text, asks[i] and asks[i].text or "one is missing") end
    for _, p in ipairs(prints) do fact(4, p.text == STAR or p.text == "Right!" or p.text:find("^No, it's %d+%.$") or p.text:find("^%d of %d$"), p.text) end
  end
  local a, p = with { 4, 1, 9, 11 }; same(a, p); fact(1, not star(p) and count(p, "3 of 4") == 1, printed(p))
  a, p = with { 4, 7, 9, 1 }; same(a, p); fact(2, star(p) == 3 and count(p, STAR) == 1 and count(p, "3 of 4") == 1, printed(p))
  a, p = with { 1, 7, 9, 11 }; same(a, p); fact(3, star(p) == 4 and count(p, STAR) == 1 and count(p, "3 of 4") == 1, printed(p))
  judged[5] = true
end

-- ---------------------------------------------------------------- takes
-- presses: { seconds, which button } ... Gives for each step { lines = { text }, buttons = { { on, label } } }
local function takes(source, seconds, presses)
  local all = {}
  play("takes", source, seconds, 1, function(step, _, run)
    for _, p in ipairs(presses) do if step == f(p[1]) + 1 then
      local buttons = {}
      for _, l in ipairs(run:look("lines")) do if l[1] == "button" then buttons[#buttons + 1] = l[2] end end
      if buttons[p[2] or 1] then run:send("press", buttons[p[2] or 1]) end
    end end
  end, function(step, _, run)
    local r = { lines = {}, buttons = {} }
    for _, l in ipairs(run:look("lines")) do
      if l[1] == "line" then r.lines[#r.lines + 1] = l[2] else r.buttons[#r.buttons + 1] = { on = l[3] == "on", label = l[4] } end
    end
    r.all = table.concat(r.lines, " | ")
    for _, b in ipairs(r.buttons) do r.all = r.all .. (" | [%s, %s]"):format(b.label, b.on and "on" or "gray") end
    all[step] = r
  end)
  return all
end
-- when a line says that first, in seconds after a moment. Nothing if it never does
local function first(all, from, text)
  for i = f(from) + 1, #all do for _, l in ipairs(all[i].lines) do if l == text then return i / STEPS - from end end end
end
local function at(all, from, text, want)
  local got = first(all, from, text)
  return got and math.abs(got - want) <= 0.1 + 1 / STEPS + 1e-6, ("`%s` %s"):format(text, got and ("after %.2f s"):format(got) or "never comes")
end
check["02"] = function(source)
  local all = takes(source, 200, { { 1 }, { 100 } })
  if #all == 0 then return end
  fact(1, all[1].all == "break 1:30 | [start the break, on]", all[1].all)
  local gray = true
  for i = f(1) + SOON, f(91) - SOON do local b = all[i].buttons[1]; gray = gray and b ~= nil and not b.on end
  fact(2, gray, "the button is on while it counts")
  for _, w in ipairs { { "break 1:29", 1 }, { "break 1:00", 30 }, { "break 0:05", 85 } } do fact(2, at(all, 1, w[1], w[2])) end
  fact(3, at(all, 1, "back to work", 90))
  local b = all[f(91) + SOON]; fact(3, b.buttons[1] and b.buttons[1].on and b.lines[1] == "back to work", b.all)
  local more = takes(source, 100, { { 1 }, { 1.5 }, { 20 }, { 60.5 } })
  for i, r in ipairs(more) do if r.all ~= all[i].all then fact(4, false, ("at %.2f s: %s"):format(i / STEPS, r.all)) break end end
  fact(4, gray, "it is never gray, so nothing was pressed while it was")
  for _, w in ipairs { { "break 1:30", 0 }, { "break 1:29", 1 }, { "break 1:00", 30 }, { "back to work", 90 } } do
    -- the line of the last break may still stand there in the step of the press
    local from = w[1] == "back to work" and 101 or 100
    fact(5, at(all, from, w[1], w[2] - (from - 100)))
  end
end
check["06"] = function(source)
  local presses = {}
  for i = 1, 9 do presses[i] = { i * 0.5 } end
  local all = takes(source, 6, presses)
  if #all == 0 then return end
  local function line(t) return table.concat(all[f(t) + SOON].lines, " | ") end
  fact(1, line(0) == "take 1, 9 left", line(0))
  fact(2, line(1) == "take 3, 7 left", line(1)); fact(2, line(4.5) == "take 10, 0 left", line(4.5))
  for _, r in ipairs(all) do fact(3, #r.buttons == 1 and r.buttons[1].on and r.buttons[1].label == "next take", r.all) end
  judged[4] = true
end

-- ---------------------------------------------------------------- catch
local COLORS = { ["1 0.25 0.3"] = "red", ["0.3 0.55 1"] = "blue", ["1 1 1"] = "white" }
local function color(t) return COLORS[("%g %g %g"):format(t.color[1], t.color[2], t.color[3])] or "another" end
local function overlap(a, b, more) more = more or 0
  return math.abs(a.x - b.x) < (a.width + b.width) / 2 + more and math.abs(a.y - b.y) < (a.height + b.height) / 2 + more end
local function texts(pic)                                            -- all there is to read
  local r = {}
  for _, s in ipairs(pic.shows) do r[#r + 1] = s end
  for _, s in ipairs(pic.says) do r[#r + 1] = s.text end
  for _, t in ipairs(pic.things) do if t.text ~= "" then r[#r + 1] = t.text end end
  return r
end
local function number(pic, pattern) for _, s in ipairs(texts(pic)) do local n = s:match(pattern); if n then return tonumber(n) end end end

-- What falls, from picture to picture. is(t): is it one of them? who: what it may hit. After `see(pic)`:
--   all        each one there ever was: { x, y, width, height, born, from (where it began), speed, gone, touched }
--   low, high  how many are below 600 for sure, and how many may count as that by now
--   touch      the step in which one touched `who` first
local function falling(is, who)
  local S = { all = {}, low = 0, high = 0, step = 0 }
  local known = {}
  function S.see(pic)
    S.step = S.step + 1
    local here, target = {}, who(pic) or S.target
    for _, t in ipairs(pic.things) do if is(t) then
      local s = known[t.who]
      if not s then s = { born = S.step, from = t.y, began = t.x, speed = 0 }; known[t.who] = s; S.all[#S.all + 1] = s else s.speed = t.y - s.y end
      s.x, s.y, s.width, s.height, here[s] = t.x, t.y, t.width, t.height, true
      s.fell = s.fell or t.y > s.from + 1
      if target and overlap(s, target) and not s.touched then s.touched = S.step end
    end end
    for _, s in ipairs(S.all) do
      if not here[s] and not s.gone then                             -- taken away: in the step in which it touched, or below
        s.gone = S.step
        local next_one = { x = s.x, y = s.y + s.speed, width = s.width, height = s.height }
        if target and not s.touched and overlap(next_one, target) then s.touched = S.step end
        s.passed = s.passed or not s.touched and s.y + s.speed + s.height / 2 >= 600 and S.step or nil
        if s.passed then s.may = s.may or S.step end
      elseif not s.gone then
        if s.y + s.height / 2 >= 600 then s.may = s.may or S.step end
        if s.y - s.height / 2 >= 600 then s.passed = s.passed or S.step end
      end
      if s.touched then S.touch = math.min(S.touch or s.touched, s.touched) end
    end
    S.low, S.high, S.target = 0, 0, target
    for _, s in ipairs(S.all) do
      if s.passed and S.step >= s.passed + SOON then S.low = S.low + 1 end
      if s.may and not (s.touched and s.gone and not s.passed) then S.high = S.high + 1 end
    end
  end
  function S.left() local r = {}; for _, s in ipairs(S.all) do if not s.gone then r[#r + 1] = s end end return r end
  return S
end
local function hands()                                               -- holds one arrow at a time, as a person does
  local held
  return function(run, want)
    if want == held then return end
    if held then run:send("up", held) end
    if want then run:send("down", want) end
    held = want
  end
end
-- Where to go so that no stone comes near: looks two seconds ahead, in blocks of a few steps, with the speeds seen so far
local BLOCK, AHEAD, MARGIN = 4, 30, 6
local function away(me, speed, stones)
  local go, cost = speed * BLOCK, {}
  local function near(k, n)
    local x = math.max(me.width / 2, math.min(800 - me.width / 2, me.x + n * go))
    local there, bad = { x = x, y = me.y, width = me.width, height = me.height }, math.abs(x - 400) / 1e5
    for _, s in ipairs(stones) do for half = 0, 1 do
      local v = s.speed > 0 and s.speed or 5
      if overlap(there, { x = s.x, y = s.y + v * BLOCK * (k - half / 2), width = s.width, height = s.height }, MARGIN) then bad = bad + 1 end
    end end
    return bad
  end
  for n = -AHEAD - 1, AHEAD + 1 do cost[n] = 0 end
  local best
  for k = AHEAD, 1, -1 do
    local now = {}
    for n = -AHEAD - 1, AHEAD + 1 do now[n] = math.abs(n) <= k and near(k, n) + math.min(cost[n], cost[n - 1] or 1e9, cost[n + 1] or 1e9) or 1e9 end
    cost = now
  end
  for _, n in ipairs { 0, -1, 1 } do if not best or cost[n] < cost[best] - 1e-9 then best = n end end
  return best == -1 and "left" or best == 1 and "right" or nil
end

local function is_stone(t) return color(t) == "red" and t.text == "" end
local function player_of(first_one)                                  -- the blue thing that was there at first, whatever it looks like later
  return function(pic) for _, t in ipairs(pic.things) do if t.who == first_one.who then return t end end end
end
local function catch(source, seconds, seed, steer, see)              -- steer(step, me, S) -> an arrow. see(pic, me, S)
  local hold, first_one, S, pic, me = hands(), {}, nil, nil, nil
  play("catch", source, seconds, seed, function(step, _, run) if pic then hold(run, me and steer(step, me, S)) end end,
    function(_, _, run)
      pic = run:look("picture")
      if not S then
        local blue = {}
        for _, t in ipairs(pic.things) do if color(t) == "blue" then blue[#blue + 1] = t end end
        fact(1, #blue == 1, #blue .. " blue things")
        if not blue[1] then return "enough" end
        first_one.who = blue[1].who
        S = falling(is_stone, player_of(first_one))
      end
      me = player_of(first_one)(pic)
      S.see(pic)
      return see(pic, me, S)
    end)
  return S
end
local DODGED = "^dodged (%d+)$"
check["03"] = function(source)
  local many, seen_any = {}, false
  for seed = 1, 3 do
    local speed = 5
    for _, way in ipairs { "left", "right" } do
      local begins, before, ends
      catch(source, 10, seed, function() return way end, function(_, me, S)
        if not me then return end
        begins, ends = begins or me, me
        fact(1, me.y > 300, "it is at y " .. me.y)
        fact(1, me.x - me.width / 2 >= -1e-6 and me.x + me.width / 2 <= 800 + 1e-6, ("with `%s` it is at %g after %.2f s"):format(way, me.x, S.step / STEPS))
        if S.step == 10 then speed = math.abs(me.x - before) end
        before = me.x
      end)
      if not begins then return end
      fact(1, way == "left" and ends.x < begins.x or way == "right" and ends.x > begins.x, ("with `%s` from %g to %g"):format(way, begins.x, ends.x))
    end
    -- one that stays away
    local plan
    local S = catch(source, 30, seed, function(step, me, S)
      if step % BLOCK == 0 then plan = away(me, speed, S.left()) end
      return plan
    end, function(pic, _, S)
      if S.touch then return "enough" end
      local n = number(pic, DODGED)
      fact(3, n and n >= S.low and n <= S.high, ("at %.2f s it says %s, and %d to %d got below"):format(S.step / STEPS, tostring(n), S.low, S.high))
    end)
    fact(3, not S.touch, ("OURS: at %.2f s our player was hit, so nothing is known after that"):format((S.touch or 0) / STEPS))
    fact(3, S.low >= 10, "OURS: only " .. S.low .. " stones got below in 30 s, that says little")
    for i, s in ipairs(S.all) do
      fact(2, s.from <= 100, "one begins at y " .. s.from); fact(2, s.fell or S.step - s.born < SOON, "one doesn't fall")
      if i > 1 then local wait = (s.born - S.all[i - 1].born) / STEPS; fact(2, math.abs(wait - 1) <= 0.1, ("%.2f s between two"):format(wait)) end
      many[("%.3f"):format(s.began)] = true
    end
    fact(2, #S.all >= 28, #S.all .. " in 30 s")
    -- one that goes under a stone
    local hit, at_touch, later, stones
    S = catch(source, 40, seed, function(_, me, S)
      local low
      for _, s in ipairs(S.left()) do if s.y < me.y and (not low or s.y > low.y) then low = s end end
      if not low or math.abs(low.x - me.x) <= speed then return nil end
      return low.x < me.x and "left" or "right"
    end, function(pic, _, S)
      for _, t in ipairs(texts(pic)) do if t:find("hit", 1, true) then hit = hit or S.step end end
      if not S.touch then return end
      if not at_touch then at_touch = number(pic, DODGED) end
      if S.step == S.touch + SOON then stones = #S.all end
      if S.step >= S.touch + f(5) then later = number(pic, DODGED); return "enough" end
    end)
    seen_any = S.touch ~= nil
    fact(4, seen_any, "OURS: in 40 s nothing touched it")
    if seen_any then
      fact(4, hit and hit >= S.touch - 1 and hit <= S.touch + SOON, ("touched at %.2f s, `hit` at %s"):format(S.touch / STEPS, hit and ("%.2f"):format(hit / STEPS) or "no time"))
      fact(4, #S.all == stones, ("%d new ones after that"):format(#S.all - (stones or 0)))
      fact(4, at_touch ~= nil and at_touch == later, ("the count goes from %s to %s"):format(tostring(at_touch), tostring(later)))
    end
  end
  local n = 0; for _ in pairs(many) do n = n + 1 end
  fact(2, n > 5, "only " .. n .. " different places")
end
check["07"] = function(source)
  local function is_bar(t) return t.shape ~= "circle" and t.width == 200 end
  local function bar_of(pic) for _, t in ipairs(pic.things) do if is_bar(t) then return t end end end
  local function is_ball(t) return t.shape == "circle" end
  local caught = 0
  for seed = 1, 3 do
    local S, over, balls = falling(is_ball, bar_of), nil, nil
    play("catch", source, 200, seed, nil, function(step, _, run)
      local pic = run:look("picture")
      S.see(pic)
      local lives = number(pic, "^lives (%-?%d+)$")
      if not lives then fact(1, false, "no line with the lives") return "enough" end
      local low, high = 0, 0                                         -- a ball is below when its middle is: its y is that
      for _, s in ipairs(S.all) do
        if s.y > 600 then s.below = s.below or step elseif s.gone and not s.touched then s.below = s.below or s.gone end
        if s.below and step >= s.below + SOON then low = low + 1 end
        if s.below then high = high + 1 end
        if s.touched and step >= s.touched + SOON then fact(2, s.gone and not s.below, "one that touched the bar is still there") end
      end
      fact(1, 5 - lives >= low and 5 - lives <= high, ("at %.2f s: lives %d, and %d to %d balls got below"):format(step / STEPS, lives, low, high))
      fact(3, lives >= 0, "lives " .. lives)
      if lives <= 0 and not over then over = step end
      if over and step == over + SOON then balls = #S.all end
      if over and step >= over + f(10) then
        fact(3, lives == 0 and #S.all == balls, ("10 s after the end: lives %d, %d new balls"):format(lives, #S.all - balls))
        return "enough"
      end
    end)
    fact(3, over ~= nil, "in 200 s the lives never got to 0")
    for _, s in ipairs(S.all) do if s.touched then caught = caught + 1 end end
    for way, sign in pairs { left = -1, right = 1 } do
      local before, after
      play("catch", source, 1, seed, function(step, _, run) if step == 10 then run:send("down", way) end end, function(step, _, run)
        local bar = bar_of(run:look("picture")); if step == 5 then before = bar and bar.x end after = bar and bar.x end)
      fact(4, before and after and (after - before) * sign > 50, ("with `%s` from %s to %s"):format(way, tostring(before), tostring(after)))
    end
  end
  fact(2, caught > 0, "OURS: no ball touched the bar, so nothing is known")
  judged[5] = true
end

-- ---------------------------------------------------------------- echoes
-- The sound after each step, put together from what is told: { ways = { "a b c" }, what = { name = part }, values = { ["name setting"] = n }, volume }
local function sound(source, seconds, log)
  local all, now, new, step_now, notes = {}, nil, nil, 0, {}
  local function say(...) if log then log(step_now / STEPS, table.concat({ ... }, " ")) end end
  local hears = {
    sound = function() new = { ways = {}, what = {}, values = {}, volume = 0 } end,
    part = function(name, what) new.what[name] = what; say("part", name, what) end,
    value = function(name, setting, n) (new or now).values[name .. " " .. setting] = n; say("value", name, setting, ("%.6g"):format(n)) end,
    volume = function(n) (new or now).volume = n; say("volume", ("%.6g"):format(n)) end,
    connect = function(...) new.ways[#new.ways + 1] = table.concat({ ... }, " "); say("connect", ...) end,
    done = function() now, new = new, nil end,
    note = function(text) notes[#notes + 1] = { at = step_now, text = text }; if text ~= "" then say("note", text) end end,
    print = function(text) notes[#notes + 1] = { at = step_now, text = "print " .. text }; say("print", text) end }
  play("echoes", source, seconds, 1, function(step) step_now = step end, function(step)
    local copy = { ways = now.ways, what = now.what, values = {}, volume = now.volume }
    for k, v in pairs(now.values) do copy.values[k] = v end
    all[step] = copy
  end, hears)
  return all, notes
end
local function close(a, b) return a ~= nil and math.abs(a - b) < 1e-6 end
check["04"] = function(source)
  local all = sound(source, 14)
  if #all == 0 then return end
  local s = all[1]
  local a, drive, echo = (s.ways[1] or ""):match("^(%S+) (%S+) (%S+)$")
  local fits = #s.ways == 1 and a and s.what[a] == "strings" and s.what[drive] == "drive" and s.what[echo] == "echo"
  fact(1, fits, table.concat(s.ways, " + "))
  if not fits then for n = 2, 4 do fact(n, false, "there is no such way") end return end
  fact(1, close(s.values[drive .. " amount"], 0.6) and close(s.values[echo .. " gap"], 0.2) and close(s.values[echo .. " slide"], 0),
    ("amount %g, gap %g, slide %g"):format(s.values[drive .. " amount"], s.values[echo .. " gap"], s.values[echo .. " slide"]))
  local straight = a .. " " .. echo
  for i, now in ipairs(all) do
    local t = i / STEPS
    local edge, gap = false, 0.2
    for k, moment in ipairs { 3, 6, 9, 12 } do
      if math.abs(t - moment) <= 0.1 + 1 / STEPS then edge = true elseif t > moment then gap = k % 2 == 1 and 0.4 or 0.2 end
    end
    local g = now.values[echo .. " gap"]
    fact(2, close(g, gap) or edge and (close(g, 0.2) or close(g, 0.4)), ("%s at %.2f s"):format(tostring(g), t))
    local way, turn = table.concat(now.ways, " + "), math.abs(t - 10) <= 0.1 + 1 / STEPS
    if t > 10 and not turn then fact(3, way == straight, ("%s at %.2f s"):format(way, t))
    elseif not turn then fact(3, way == s.ways[1], ("%s at %.2f s"):format(way, t)) end
    for k, v in pairs(now.values) do if k ~= echo .. " gap" then fact(4, close(s.values[k], v), ("%s is %g at %.2f s"):format(k, v, t)) end end
    fact(4, now.volume == s.volume, "the volume changes"); fact(4, now.what[echo] == "echo", "the echo is something else")
  end
end
check["08"] = function(source)
  local all, notes = sound(source, 14)
  if #all == 0 then return end
  local echo
  for i = SOON, #all do
    local way = #all[i].ways == 1 and all[i].ways[1] or ""
    local a, b = way:match("^(%S+) (%S+)$")
    fact(1, a and all[i].what[a] == "strings" and all[i].what[b] == "echo", ("at %.2f s: `%s`"):format(i / STEPS, way)); echo = echo or b
    fact(3, b and close(all[i].values[b .. " gap"], 0.25), "gap " .. tostring(b and all[i].values[b .. " gap"]))
  end
  fact(2, all[SOON].volume <= 0.1 + 1e-9, "at first " .. all[SOON].volume)
  fact(2, math.abs(all[f(5)].volume - 0.5) <= 0.1 + 1e-9, "at 5 s " .. all[f(5)].volume)
  local full
  for i, s in ipairs(all) do
    if close(s.volume, 1) then full = full or i / STEPS end
    if i > 1 then fact(2, s.volume >= all[i - 1].volume, ("it goes down at %.2f s"):format(i / STEPS)) end
  end
  fact(2, full and full >= 9 and full <= 10.5, "full at " .. tostring(full))
  fact(4, true)
  for _, n in ipairs(notes) do fact(4, n.text == "", n.text) end
  judged[5] = true
end

-- ---------------------------------------------------------------- the new word, inside a copy of Tell that has it
local INSIDE = {}
function INSIDE.word()
  local function places(source, a_second, seconds)                   -- where the thing is after each step: x, and its left edge
    local run, T, hears = H.fresh(1, "catch", { step = H.module("moment").SECOND / a_second })
    hears.problem = function(line, text) error(("line %s: %s"):format(tostring(line), text), 0) end
    local ok, line, text = run:start(source)
    if not ok then hears.problem(line, text) end
    local r = {}
    for i = 1, seconds * a_second do
      run:step()
      local t = T.kinds.cloud.all[1]; r[i] = t and { x = t.x, y = t.y, edge = run:look("picture").things[1] }
      if not r[i] then error("it is taken away", 0) end
    end
    return r
  end
  local SOURCE = "cloud\n  x = 100\n  y = 200\n  while yes\n    drift 3"
  for _, before in ipairs { "", "gravity = 2\n" } do for _, a_second in ipairs { 60, 120 } do
    local ok, why = pcall(function()
      local r = places(before .. SOURCE, a_second, 2)
      local one = 180 / a_second                                     -- what it goes in a step. After the first step it went once or twice: as it began, and in the step
      local from = r[1].x
      fact(1, math.abs(r[1 + a_second].x - from - 180) < 1e-6 and from >= 100 - 1e-6 and from <= 100 + 2 * one + 1e-6,
        ("%d steps, %s: from %g to %g"):format(a_second, before == "" and "gravity 1" or before:sub(1, -2), from, r[1 + a_second].x))
    end)
    fact(1, ok, why)
  end end
  local ok, why = pcall(function()
    local r, back, most, past = places(SOURCE, 60, 20), nil, 0, 0
    for i, p in ipairs(r) do
      past = p.x > 800 and past + 1 or 0
      most = math.max(most, p.x)
      fact(2, past <= 1, ("at %.2f s it is still at %g"):format(i / 60, p.x)); fact(2, p.y == 200, "its y changes")
      if i > 1 and p.x < r[i - 1].x then back = back or p.x; fact(2, p.x <= 3 + 1e-6 and p.x >= -200, "it comes back at " .. p.x) end
    end
    fact(2, back, "it never comes back"); fact(2, most > 760, "it comes back already from " .. most)
  end)
  fact(2, ok, why)
  local _, slip = H.small("catch", "cloud\n  while yes\n    drfit 3", 5); fact(3, slip:find("Did you mean `drift`?", 1, true), slip)
  local _, text = H.small("catch", 'cloud\n  while yes\n    drift "a"', 5); fact(3, text:find("`drift` needs a number", 1, true), text)
end
function INSIDE.clouds()
  local source = read("clouds.tell")
  if not source then fact(6, false, "there is no clouds.tell") return end
  local uses = false
  for l in source:gmatch("[^\n]+") do uses = uses or l:find("^%s+drift%s") end
  fact(6, uses, "no line of it says `drift`")
  local at_first, moves = {}, false
  play("catch", source, 5, 1, nil, function(_, _, run)
    for _, t in ipairs(run:look("picture").things) do
      if not at_first[t.who] then at_first[t.who] = t.x elseif t.x > at_first[t.who] + 10 then moves = true end
    end
  end)
  fact(6, facts[0] == nil, facts[0] and facts[0].why); fact(6, moves, "nothing goes to the right")
end
local function quoted(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
-- ---------------------------------------------------------------- the flags, inside a copy of Tell that has them
function INSIDE.flags()
  -- plays a program with flags. Gives the run, look() for what hangs there, and what was told
  local function begin(source)
    local run, _, heard = H.fresh(1, "flags")
    local told = {}
    for _, name in ipairs { "problem", "bug", "replaced" } do heard[name] = function(...) told[#told + 1] = name .. " " .. tostring((select(select("#", ...), ...))) end end
    heard.replaced = function() told[#told + 1] = "replaced" end
    heard.print, heard.remark = function() end, function() end
    local function hang()
      local all = run:look("flags")
      if type(all) ~= "table" then return "no list: " .. tostring(all) end
      local r = {}
      for i, v in ipairs(all) do r[i] = tostring(v) end
      return table.concat(r, " ")
    end
    if source then
      local ok, line, text = run:start(source)
      if not ok then error(("line %s: %s"):format(tostring(line), text), 0) end
    end
    return run, hang, told
  end
  local function up_to(run, seconds) run:go_to(seconds * run.SECOND) end
  local function looks(n, what, got, want) fact(n, got == want, ("%s: `%s`, and it should be `%s`"):format(what, got, want)) end
  local function part(n, fn) local ok, why = pcall(fn); fact(n, ok, why) end

  part(1, function()
    local app = dofile("apps/flags/words.lua")
    fact(1, type(app) == "table" and app.kit == 3, "kit = " .. tostring(type(app) == "table" and app.kit)); begin()
  end)
  part(2, function()
    local run, hang, told = begin('raise "red blue white"')
    for _, w in ipairs { { 0.1, "red" }, { 0.9, "red" }, { 1.1, "red blue" }, { 1.9, "red blue" }, { 2.1, "red blue white" }, { 9, "red blue white" } } do
      up_to(run, w[1]); looks(2, ("after %.1f s"):format(w[1]), hang(), w[2]) end
    looks(2, "what is told", table.concat(told, ", "), "")
    run, hang = begin('raise "yellow black yellow"'); up_to(run, 3); looks(2, "the others, and one twice", hang(), "yellow black yellow")
  end)
  part(3, function()
    for _, c in ipairs { { "blue gren white", 15, 18 }, { "blu", 10, 12 }, { "red red reds", 18, 21 } } do
      local run, hang, told = begin()
      local ok, line, text, from, to = run:start('raise "red"\nwhen clock.passed > 100\n  raise "' .. c[1] .. '"')
      looks(3, c[1], ("%s %s %s %s"):format(tostring(ok), tostring(line), tostring(from), tostring(to)), ("nil 3 %d %d"):format(c[2], c[3]))
      fact(3, not ok and type(text) == "string", "it says nothing"); looks(3, "what hangs there", hang(), ""); looks(3, "what is told", table.concat(told, ", "), "")
    end
  end)
  local SHIP = 'ship\n  wait 1s\n  raise "red blue"\n'
  local function boat(lines) return SHIP .. "boat\n  " .. lines end
  local function replace(run, source, told)
    local ok, line, text = run:replace(source)
    if not ok then error(("not taken, line %s: %s"):format(tostring(line), text), 0) end
    fact(4, told[#told] == "replaced", "all of it begins anew")
  end
  for _, at in ipairs { 0.5, 1.5 } do                                -- in the middle of the wait, and between two flags
    part(4, function()
      local run, hang, told = begin(boat('raise "white"')); up_to(run, at)
      replace(run, boat('raise "black"'), told)
      up_to(run, 1.9); fact(4, hang():gsub("%s*black%s*", "") == "red", ("changed at %.1f s, at 1.9 s: `%s`"):format(at, hang()))
      up_to(run, 9); local _, red = hang():gsub("red", ""); local _, blue = hang():gsub("blue", "")
      fact(4, red == 1 and blue == 1, ("changed at %.1f s, at 9 s: `%s`"):format(at, hang()))
    end)
    part(5, function()
      local run, hang, told = begin(boat('raise "white"')); up_to(run, at)
      local ok = run:replace(boat('raise "white yellow"')); fact(5, ok, "it isn't taken"); up_to(run, 9)
      local _, white = hang():gsub("white", ""); fact(5, white == 1, "with one more: " .. hang())
      ok = run:replace(boat('raise "black"')); fact(5, ok, "it isn't taken"); up_to(run, 20)
      local _, black = hang():gsub("black", ""); fact(5, black == 1 and not hang():find("white") and not hang():find("yellow"), "with another: " .. hang())
      fact(5, #told == 2, table.concat(told, ", "))
    end)
    part(6, function()
      for _, wrong in ipairs { 'raise "black"\n  print 1 / 0', 'raise "blck"' } do
        local run, hang = begin(boat('raise "white"')); up_to(run, at)
        local was, ok = hang(), run:replace(boat(wrong))
        fact(6, not ok, "it is taken"); looks(6, "right after " .. wrong:gsub("\n", " / "), hang(), was)
        up_to(run, 9); looks(6, "and the rest later", hang(), "white red blue")
      end
    end)
  end
end
-- Does their host, and notes what it does with Tell: a line that begins with NOTE. what: `plain`; `start` or `replace` gets another program in the place
-- of its first; `says`: what it does with a mistake and with a remark
local NOTE = "\1"
local OTHER = { wrong = 'n = 1\nwhen n > 5\n  raise "red gren"', slip = 'player1 = 0\nplayer2 = 0\nraise "red"\nprint player1' }
function INSIDE.host(what)
  io.stdout:setvbuf("no")
  local out, real, given = io.stdout, dofile, false
  local function note(...) out:write("\n", NOTE, table.concat({ ... }, " "), "\n") end
  local way, other = what:match("^(%a+) (%a+)$")
  local function wrapped(run)
    local function does(name) return function(_, source)
      if what == "says" then for _, k in ipairs { "problem", "remark" } do
        local fn = rawget(run.hears, k)
        note(k); if fn then fn(1, "SOMETHING", 1, 3) else note("nobody") end
      end note("end"); os.exit(0) end
      if name == way and not given then given, source = true, OTHER[other] end
      local r = { run[name](run, source) }
      note("did", name, tostring(r[1]))
      if not r[1] and source == OTHER[other] then note("gave", tostring(r[2]), tostring(r[4]), tostring(r[5]), tostring(r[3])) end
      return (table.unpack or unpack)(r, 1, 5)
    end end
    local own = { start = does "start", replace = does "replace", reload = does "reload" }
    return setmetatable({}, { __index = function(_, k)
      local v = own[k] or run[k]
      if own[k] or type(v) ~= "function" then return v end
      return function(_, ...) return v(run, ...) end
    end })
  end
  function dofile(path)
    local r = real(path)
    if type(path) ~= "string" or not path:find("tell%.lua$") then return r end
    local tell = setmetatable({}, { __index = r })
    function tell.open(options)
      local hears = options.hears or {}
      for _, k in ipairs { "begins", "replaced", "bug" } do local fn = hears[k]; hears[k] = function(...) note("heard", k); if fn then fn(...) end end end
      local all = {}
      for k, v in pairs(options) do all[k] = v end
      all.hears = hears                                              -- the host's own table: it may put more into it
      return wrapped(r.open(all))
    end
    return tell
  end
  arg = { [0] = "apps/flags/host.lua" }
  dofile("apps/flags/host.lua")
  note("ended")
end
local function run_it(command)                                       -- did it end well, and what it said
  local p = io.popen(command .. " 2>&1; echo \"ended $?\"")
  local all = p:read("*a"); p:close()
  return all:match("ended (%d+)%s*$") == "0", (all:gsub("ended %d+%s*$", ""))
end
-- A copy of Tell. Gives its folder, and how a command begins that runs Lua in it
local function copy()
  local ok, tell = run_it("mktemp -d"); tell = tell:gsub("%s+$", "")
  assert(ok, tell)
  assert(run_it(("cp -R *.lua *.md compiler kit tests apps skill %s/"):format(quoted(tell))))
  local lua = LUA:find("^/") and LUA or select(2, run_it("pwd")):gsub("%s+$", "") .. "/" .. LUA
  return tell, "cd " .. quoted(tell) .. " && " .. quoted(lua) .. " "
end
-- the facts that a part of INSIDE finds there. which: those it is asked about
local function inside_says(inside, part, which)
  local fine, said = run_it(inside .. "skill/tests/check.lua inside " .. part)
  local any = false
  for n, yes, why in said:gmatch("fact (%d): (%a+) ?([^\n]*)") do any = true; fact(tonumber(n), yes == "yes", why) end
  if not any then for _, n in ipairs(which) do fact(n, false, said:sub(1, 300)) end end
  if not fine and any then fact(0, not said:find("mistakes: no"), said) end
end
-- ---------------------------------------------------------------- the garden, inside a copy of Tell that has it
-- Their host does `new`, and in another process `load`. Each time goes on in pieces of a step, and what `garden` gives is noted after each. When the
-- host is done the check goes on with the same run. `noted.lua` has what was so when the file was written. way: `new`, `load`, or `own new`, `own load`
-- with their own program: then only what every garden has is looked at
local STEP = 1 / STEPS
local GARDEN = [[
days = 0
planted = 0
newest = nothing
every 1s
  days += 1
  print "day {days}, planted {planted}, the newest is gone: {newest is nothing}"
flower
  height = 1
  here = no
  if not here
    here = yes
    planted += 1
    newest = me
  every 1s
    print "here {height}"
  repeat
    wait 2s
    grow 2
]]
local function garden_of(run)                                        -- { { number, height, asleep } }, or nothing and why
  local fine, all = pcall(run.look, run, "garden")
  if not fine or type(all) ~= "table" then return nil, "`garden` gives " .. tostring(all) end
  local r = {}
  for i, v in pairs(all) do
    if type(i) ~= "number" or type(v) ~= "table" or type(v.number) ~= "number" or type(v.height) ~= "number" or type(v.asleep) ~= "boolean" then
      return nil, "one in `garden` has not number, height and asleep" end
    r[i] = { number = v.number, height = v.height, asleep = v.asleep }
  end
  return r
end
local function shown_garden(all)
  local r = {}
  for i, v in ipairs(all or {}) do r[i] = ("%g: %g%s"):format(v.number, v.height, v.asleep and " asleep" or "") end
  return table.concat(r, ", ")
end
local function played_host(way)                                      -- does their host. Gives what became of it
  local real, open, exit = dofile, io.open, os.exit
  local g = { rows = {}, prints = {}, wrong = {}, SECOND = nil }
  function g.now() return g.run:reached() / g.SECOND end
  function g.note()
    local all, why = garden_of(g.run)
    g.why = g.why or why; g.rows[#g.rows + 1] = { at = g.now(), all = all or {} }
  end
  function g.go_to(time)
    time = math.floor(time + 0.5)
    while g.run:reached() < time do g.run:go_to(math.min(time, math.floor(g.run:reached() + STEP * g.SECOND + 0.5))); g.note() end
  end
  function g.go(seconds) g.go_to(g.run:reached() + seconds * g.SECOND) end
  local function wrapped(run)
    g.run = run
    local own = { go_to = function(_, time) g.go_to(time) end, step = function() run:step(); g.note() end, stop = function() end }
    for _, name in ipairs { "start", "replace", "reload" } do own[name] = function(_, source)
      local all = { run[name](run, source) }
      if all[1] then g.source = source else g.wrong[#g.wrong + 1] = ("line %s: %s"):format(tostring(all[2]), tostring(all[3])) end
      return (table.unpack or unpack)(all, 1, 5)
    end end
    return setmetatable({}, { __index = function(_, k)
      if own[k] or type(run[k]) ~= "function" then return own[k] or run[k] end
      return function(_, ...) return run[k](run, ...) end
    end })
  end
  function dofile(path)
    local v = real(path)
    if type(path) ~= "string" or not path:find("tell%.lua$") then return v end
    g.SECOND = v.SECOND
    return setmetatable({ open = function(options)
      local hears, all = {}, {}
      for k, fn in pairs(options.hears or {}) do hears[k] = fn end
      for k, x in pairs(options) do all[k] = x end
      local shows = hears.print or function() end
      hears.print = function(text) g.prints[#g.prints + 1] = { at = g.run and g.now() or 0, text = tostring(text) }; shows(text) end
      for _, k in ipairs { "problem", "bug" } do hears[k] = function(...) g.wrong[#g.wrong + 1] = table.concat({ k, tostring(({ ... })[1]), tostring(({ ... })[2]) }, " ") end end
      all.hears = hears
      return wrapped(v.open(all))
    end }, { __index = v })
  end
  function io.open(path, how)
    if g.run and how and how:find("^[wa]") then g.saved = { all = garden_of(g.run), prints = #g.prints, at = g.now() } end
    return open(path, how)
  end
  function os.exit(code) error({ code = code }, 0) end
  arg = { [0] = "apps/garden/host.lua", way }
  local fine, why = xpcall(function() real("apps/garden/host.lua") end, function(e) return type(e) == "table" and e or debug.traceback(tostring(e)) end)
  dofile, io.open, os.exit = real, open, exit
  local code = type(why) == "table" and why.code
  if not fine and not (code == 0 or code == true) then g.wrong[#g.wrong + 1] = type(why) == "table" and "it ends with " .. tostring(code) or tostring(why) end
  return g
end
local function flower(row, n) for _, v in ipairs(row.all) do if v.number == n then return v end end return {} end
-- Goes on until that flower is higher, at most so many seconds. Gives how many it took
local function until_higher(g, n, most_seconds)
  local was, from = flower(g.rows[#g.rows], n).height, g.now()
  while g.now() < from + most_seconds and flower(g.rows[#g.rows], n).height == was do g.go(STEP) end
  return flower(g.rows[#g.rows], n).height ~= was and g.now() - from or nil
end
local LATE = 2.5 * STEP                                              -- an event is heard with the next step, both to sleep and to wake
local function near(got, want) return got and math.abs(got - want) <= LATE end
-- 2: the first flower sleeps in the middle of its wait
local function sleeps(g)
  local before = #g.rows
  fact(2, until_higher(g, 1, 3), "flower 1 doesn't grow by itself any more"); g.go(0.7)
  local was = flower(g.rows[#g.rows], 1).height
  g.run:send("sleep", 1); g.go(3)
  local now = flower(g.rows[#g.rows], 1); fact(2, now.asleep == true and now.height == was, "asleep for 3 s: " .. shown_garden(g.rows[#g.rows].all))
  g.run:send("wake", 1)
  local took = until_higher(g, 1, 4); fact(2, near(took, 1.3), ("1.3 s of its wait were left, and it took %s"):format(tostring(took)))
  fact(2, flower(g.rows[#g.rows], 1).height == was + 2 and flower(g.rows[#g.rows], 1).asleep == false, "awake: " .. shown_garden(g.rows[#g.rows].all))
  local last, at = nil, nil                                          -- the third one grows every 2 s all the time
  for i = before, #g.rows do
    local v = flower(g.rows[i], 3)
    if last and v.height ~= last then
      fact(2, v.height == last + 2 and (not at or near(g.rows[i].at - at, 2)), ("flower 3 noticed it: at %.2f s it is %s"):format(g.rows[i].at, tostring(v.height))); at = g.rows[i].at end
    last = v.height
  end
  fact(2, at, "flower 3 doesn't grow")
end
local function all_there(g, from)                                    -- 4: three, in order, in every row
  for i = from, #g.rows do
    local r = g.rows[i]
    fact(4, #r.all == 3 and r.all[1].number == 1 and r.all[2].number == 2 and r.all[3].number == 3, ("at %.2f s: %s"):format(r.at, shown_garden(r.all)))
  end
end
local function soon(g) for i, r in ipairs(g.rows) do if r.at >= SOON / STEPS - 1e-9 then return i end end end
local function counted(prints, from, to)                             -- the lines of `GARDEN` there: how many flowers print, and what the edge says
  local n, edge = 0, nil
  for _, p in ipairs(prints) do if p.at >= from and p.at < to then if p.text:find("^here ") then n = n + 1 else edge = p.text end end end
  return n, edge
end
-- 3 to 6: what `GARDEN` shows after loading
local function loaded(g, was, first)
  local day = tonumber(was.edge:match("^day (%d+)"))
  local n, edge = counted(g.prints, 0.9, 1.1)
  fact(3, day and edge == ("day %d, planted 3, the newest is gone: no"):format(day + 1), ("the left edge said `%s` at the save, and then `%s`"):format(was.edge, tostring(edge)))
  fact(4, n == 2, ("%d flowers do their lines, and two are awake"):format(n))
  local function awake() for i = first, #g.rows do if flower(g.rows[i], 2).asleep == false then return i end end end
  if not awake() then g.run:send("wake", 2) end
  g.go(2.5)
  local at, two = awake(), flower({ all = was.all }, 2).height
  if not (at and two) then fact(5, false, "flower 2 doesn't wake up") return end
  for i = first, #g.rows do
    local r, h = g.rows[i], flower(g.rows[i], 2).height
    local slept = r.at - g.rows[at].at                               -- its lines began anew, one step was done, and then it was held
    if slept < 1.9 then fact(5, h == two, ("%.2f s after it woke up it is %s high, and it was %g"):format(slept, tostring(h), two))
    elseif slept > 2.1 and slept < 3.9 then fact(5, h == two + 2, ("%.2f s after it woke up it is %s high, and it was %g"):format(slept, tostring(h), two)) end
  end
  local source, changed = g.source:gsub("height = 1", "height = 20"); assert(changed == 1)
  local days = select(2, counted(g.prints, g.now() - 1.05, g.now() + 1))
  local ok, line, text = g.run:replace(source)
  fact(6, ok, ("not taken, line %s: %s"):format(tostring(line), tostring(text))); g.go(SOON / STEPS)
  for n = 1, 3 do fact(6, flower(g.rows[#g.rows], n).height == 20, "with `height = 20` typed: " .. shown_garden(g.rows[#g.rows].all)) end
  local from = g.now(); g.go(1.05)
  local _, then_ = counted(g.prints, from - SOON / STEPS, g.now() + 1)
  local a, b = tonumber((days or ""):match("%d+")), tonumber((then_ or ""):match("%d+"))
  fact(6, a and b and (b == a + 1 or b == a + 2), ("the days don't go on: `%s`, then `%s`"):format(tostring(days), tostring(then_)))
end
function INSIDE.garden(way)
  local own = way:find("^own ") ~= nil; way = way:match("%a+$")
  if way == "new" and not own then
    local app = dofile("apps/garden/words.lua")
    fact(1, type(app) == "table" and app.kit == 4 and app.saves == true, "kit = " .. tostring(app.kit) .. ", saves = " .. tostring(app.saves))
  end
  local g = played_host(way)
  local function wrong() fact(7, #g.wrong == 0, table.concat(g.wrong, " | ")); fact(4, not g.why, g.why) end
  wrong(); if not g.run or not g.rows[1] then fact(7, false, "it plays nothing") return end
  if way == "new" then
    local at = g.saved
    if not at then fact(7, false, "it writes no file") return end
    all_there(g, soon(g) or 1); fact(2, flower(at, 2).asleep == true and flower(at, 1).asleep == false and flower(at, 3).asleep == false, "at the save: " .. shown_garden(at.all))
    local f = assert(io.open("noted.lua", "w")); f:write("return { edge = ", ("%q"):format(at.prints > 0 and select(2, counted(g.prints, 0, at.at + STEP)) or ""), ", all = {")
    for _, v in ipairs(at.all or {}) do f:write(("{ number = %d, height = %.17g, asleep = %s },"):format(v.number, v.height, tostring(v.asleep))) end f:write("} }"); f:close()
    if not own then sleeps(g); all_there(g, soon(g) or 1); wrong() end
    return
  end
  local was, first = dofile("noted.lua"), nil
  if g.now() < 2.5 then g.go(2.5 - g.now()) end                       -- a new run begins at 0
  first = soon(g); local row = g.rows[first]
  for _, v in ipairs(was.all) do
    fact(3, flower(row, v.number).height == v.height, ("flower %d was %g high at the save, and it is %s"):format(v.number, v.height, tostring(flower(row, v.number).height))) end
  fact(5, flower(row, 2).asleep == true and flower(row, 1).asleep == false and flower(row, 3).asleep == false, "loaded: " .. shown_garden(row.all))
  if not own then loaded(g, was, first) end
  all_there(g, first); wrong()
end
check["15"] = function(_, _, folder)
  local tell, inside = copy()
  local app = tell .. "/apps/garden"
  local here = run_it(("mkdir %s && cp -R %s/. %s/"):format(quoted(app), quoted(folder), quoted(app)))
  for _, name in ipairs { "words.lua", "host.lua", "garden.tell" } do if not here or not read(app .. "/" .. name) then
    for n = 1, 7 do fact(n, false, "there is no " .. name) end return end end
  for _, way in ipairs { "new", "load" } do                          -- as they are typed, and nothing of the check in it
    local fine, said = run_it(inside .. "apps/garden/host.lua " .. way); fact(7, fine, way .. ": " .. said:sub(-400)) end
  inside_says(inside, "garden 'own new'", { 2, 4, 7 }); inside_says(inside, "garden 'own load'", { 3, 4, 5, 7 })
  local f = assert(io.open(app .. "/garden.tell", "w")); f:write(GARDEN); f:close()
  inside_says(inside, "garden new", { 1, 2, 4, 7 }); inside_says(inside, "garden load", { 3, 4, 5, 6, 7 })
  run_it("rm -rf " .. quoted(tell))
end
check["14"] = function(_, _, folder)
  local tell, inside = copy()
  local app = tell .. "/apps/flags"
  if not run_it(("mkdir %s && cp -R %s/. %s/"):format(quoted(app), quoted(folder), quoted(app))) or not read(app .. "/words.lua") then
    for n = 1, 7 do fact(n, false, "there is no words.lua") end return end
  inside_says(inside, "flags", { 1, 2, 3, 4, 5, 6 })
  if not read(app .. "/host.lua") then fact(4, false, "there is no host.lua"); fact(7, false, "there is no host.lua") return end
  local function host(what) return run_it(inside .. "skill/tests/check.lua inside host " .. quoted(what)) end
  local fine, said = host("plain")
  fact(0, fine and said:find(NOTE .. "ended", 1, true), "the host: " .. said:sub(-400)); fact(0, not said:find(NOTE .. "heard bug", 1, true), "the host: a mistake of the app")
  fact(4, said:find(NOTE .. "did replace true", 1, true) and said:find(NOTE .. "heard replaced", 1, true), "the host never replaces a program so that the rest goes on")
  _, said = host("says")
  local problem, remark = said:match(NOTE .. "problem\n(.-)\n" .. NOTE .. "remark\n(.-)\n" .. NOTE .. "end")
  local function shows(s) return s and s:find("SOMETHING", 1, true) and s:find("1", 1, true) and s:find("3", 1, true) end
  fact(7, shows(problem), "of a problem it prints: " .. tostring(problem or said)); fact(7, shows(remark), "of a remark it prints: " .. tostring(remark))
  fact(7, problem ~= remark, "both look alike: " .. tostring(remark))
  for _, way in ipairs { "start", "replace" } do
    _, said = host(way .. " wrong")
    local line, from, to, text = said:match(NOTE .. "gave (%S+) (%S+) (%S+) ([^\n]*)")
    local shown = said:gsub(NOTE .. "[^\n]*", "")
    local function has(s) return s and shown:find(s, 1, true) end
    fact(7, line == "3" and has(text) and has(line) and has(from) and has(to), ("a wrong program for `%s`: %s"):format(way, shown:sub(1, 300)))
  end
  _, said = host("start slip")
  fact(7, said:find("line 2") and said:find("Did you mean `player1`", 1, true) or said:find("2[^\n]*Did you mean `player1`"), "a slip: " .. said:sub(1, 300))
  run_it("rm -rf " .. quoted(tell))
end
check["13"] = function(_, _, folder)
  local tell, inside = copy()
  local ours, theirs = tell .. "/apps/catch/words.lua", folder .. "/words.lua"
  if not run_it(("cp %s %s"):format(quoted(theirs), quoted(ours))) then for n = 1, 6 do fact(n, false, "there is no words.lua") end return end
  run_it(("cp %s %s/"):format(quoted(folder .. "/clouds.tell"), quoted(tell)))
  inside_says(inside, "word", { 1, 2, 3 }); inside_says(inside, "clouds", { 6 })
  local fine, said = run_it(inside .. "vocabulary.lua release catch"); fact(4, fine, said)
  fine, said = run_it(inside .. "vocabulary.lua page catch"); fact(4, fine, said)
  local part = ("\n" .. (read(tell .. "/apps/catch/REFERENCE.md") or "")):match("\n## drift\n(.-)\n#") or ""
  fact(4, part:find("^%u[^\n]+") and part:find("\n    [^\n]*drift %d"), part == "" and "the page has no drift" or part)
  for _, suite in ipairs { "main apps/catch", "slips apps/catch" } do
    fine, said = run_it(inside .. "tests/host.lua " .. suite); fact(5, fine, said:match("[^\n]*FAIL[^\n]*") or said:sub(-300)) end
  run_it("rm -rf " .. quoted(tell))
end

-- ---------------------------------------------------------------- what comes out, for the second judge
local shown = {}
local function log(now, text) print(("%6.2f  %s"):format(now, text)) end
shown["09"] = function(source)
  local WORDS, cat = { ["la maison"] = "house", ["le chien"] = "dog", ["la pomme"] = "apple" }, false
  print('Typed: "cat" for "le chien" the first time, and everything else right.')
  local asks = quiz(source, 30, 1, function(text) if text == "le chien" and not cat then cat = true; return "cat" end return WORDS[text] end, log)
  print(#asks .. " questions in all")
end
shown["10"] = function(source)
  local presses = { { 1, 1 }, { 1.35, 2 }, { 2.05, 1 }, { 5, 1 }, { 5.55, 2 } }
  print("Buttons, first and second: the first is pressed at 1 s, the second at 1.35 s, the first at 2.05 s, the first at 5 s, the second at 5.55 s.")
  local last
  for i, r in ipairs(takes(source, 6, presses)) do if r.all ~= last then last = r.all; log(i / STEPS, r.all) end end
end
shown["11"] = function(source)
  print("Space is pressed at 7 s and once more at 8 s. The screen is 800 wide and 600 high, y goes down. Each second, and when something changes:")
  local last, names, n
  names, n = {}, 0
  play("catch", source, 13, 1, function(step, now, run) if step == f(7) + 1 or step == f(8) + 1 then
    log(now, "-- space is pressed"); run:send("down", "space"); run:send("up", "space") end end,
  function(step, now, run)
    local pic, all, short = run:look("picture"), {}, {}
    for _, t in ipairs(pic.things) do
      if not names[t.who] then n = n + 1; names[t.who] = "drop " .. n end
      all[#all + 1] = ("%s: %s %s at x %.0f, y %.0f"):format(names[t.who], color(t), t.shape, t.x, t.y); short[#short + 1] = names[t.who] .. color(t)
    end
    local key = pic.shows[1] .. table.concat(short, " ")
    if key ~= last or step % STEPS == 0 then log(now, pic.shows[1] .. " | " .. table.concat(all, " | ")); last = key end
  end)
end
shown["12"] = function(source)
  print("What the app is told: its parts, their values (times in seconds), and the ways through them to the ear.")
  sound(source, 8, log)
end

-- ----------------------------------------------------------------
if WHAT == "play" then shown[WHERE](read(HERE .. "/tasks/" .. WHERE .. ".tell")) os.exit(0) end
if WHAT == "inside" then INSIDE[WHERE](arg[3])
else
  WHAT = ("%02d"):format(tonumber(WHAT) or 0)
  local folder = WHERE:find("%.tell$") and WHERE:match("^(.*)/") or WHERE
  local before = read(HERE .. "/tasks/" .. WHAT .. ".tell")
  local source = read(WHERE:find("%.tell$") and WHERE or WHERE .. "/mine.tell")
  if shown[WHAT] then fact(0, source == before, "mine.tell isn't what it was")
  elseif not check[WHAT] then print("Which task? 1 to 15") os.exit(1)
  elseif not source and tonumber(WHAT) < 13 then fact(0, false, "there is no mine.tell")
  else check[WHAT](source, before, folder) end
end
local bad = false
for n = 0, most do
  local r = facts[n]
  if judged[n] then print(("fact %d: the judges say"):format(n))
  elseif r then
    bad = bad or not r.ok
    if WHAT == "inside" then print(("fact %d: %s %s"):format(n, r.ok and "yes" or "no", ((r.why or ""):gsub("\n", " "))))
    elseif n > 0 or not r.ok then print(("%s: %s %s"):format(n == 0 and "mistakes" or "fact " .. n, r.ok and "yes" or "no", ((r.why or ""):gsub("\n", " ")))) end
  end
end
for n in pairs(judged) do if n > most then print(("fact %d: the judges say"):format(n)) end end
if WHAT ~= "inside" then print(("task %s: %s"):format(WHAT, bad and "MISS" or "right, as far as it can be played")) end
os.exit(bad and 1 or 0)
