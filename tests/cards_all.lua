-- By chance: a value on a card is the same as a typed one. Programs are put together out of small pieces, always the same ones. In the first of two there
-- is one `lamp`, and the app puts 2 to 5 of them, each with values on its card; in the second each has a name of its own (`lampa`, `lampb`), and the same
-- values are typed there. A door holds the second one. Both have to tell the same at each moment, and go through the same programs: twice another one
-- takes over in the middle, or one that is refused. The words are those of the games and of an app beside them (one setting that moves along, one that
-- is worked out from it, a list), so the lamps are moved and brought by a real app.
--   changed: at the end the app changes the card of the second one, and in the other program somebody outside gives these values
--   ready: some of them made ready ahead, on the first way only
-- And the other way round: 500 of a thing with cards by chance. Their lines change, are gone and come back, and each still has its card.
-- And whole cards by chance on three levels of parts, one after another, against the one rule of `app.change`: it sets what is another value than on the card
-- before, the outer thing first, and all else goes as if a line had changed the thing. The rule is worked out here by itself (`rule_of`).
local me = "tests/cards_all"
local PROGRAMS = 170                                                 -- as many as run in 10 s on Lua 5.1, by themselves (M4 Pro, 2026-12-26)
local STEPS, NAMES = 24, { "lampa", "lampb", "lampc", "lampd", "lampe" }
local MANY = 500
local app = { name = "cards_all", kit = 3, goes_on = true, uses = { "games" }, setup = function(app)
  local scene
  app.setting { name = "far", kind = "number", start = 0, moves_along = true, help = "How far." }
  app.setting { name = "farther", kind = "number", follows = { "far" }, start = function(t) return t.far + 1 end, help = "One more." }
  app.setting { name = "tags", kind = "list", start = app.list { "t" }, help = "Some." }
  app.puts(function(name) return name:find("^lamp") ~= nil or name:find("^door") ~= nil or name == "lanp" end)
  app.on("start", function() if scene then scene(app) end end)
  app.event { name = "scene", takes = { { "what", "any" } }, lasts = true, run = function(fn) scene = fn end }
  app.event { name = "act", takes = { { "what", "any" } }, run = function(fn) fn(app) end }
end }

-- ---------------------------------------------------------------- the pieces
-- In the lines of a lamp. #n is what is typed for n. `mate` is another lamp, or the same. Its values are asked for only after a wait: who asks for one
-- lamp lets all begin that are due, and with a name for each only that one, so in the first moment they would find another one half done. And where the
-- door comes first and does that, the lamps go in another order from then on, so there no lamp asks another at all. The last lines never run: in the program with typed
-- values a line gives a `mate`, and so one has to here, or `tell mate` with nothing in it would be told in only one of the two
local HEAD = { "n = #n", "m = #m", "far = #far", "tags = #tags", "mate = #mate", "bag = nothing", "if no\n  mate = me" }
local FIRST = { "print \"first\" n m x", "n += 2", "wait 0.05s", "m += n", "if n > 4\n  print \"more\" n\n  m += 1", "repeat 3\n  n += 1\n  wait 0.03s", "repeat 3\n  bag += n", "print bag tags",
  "k = n * m\nprint k", "wait 0.02s\nn = 3", "x += n", "if m is 2\n  n = 1", "color = red", "print far farther", "farther += 1", "tags += \"u\"", "repeat while n < 9\n  n += 2", "wait 0.02s\nprint \"mate\" mate.n",
  "bag += mate\nprint bag.count", "try\n  print (n / (m - 2))\nelse\n  print \"none\"", "size = n + 1\nprint width", "teach_it", "go_on 2" }
local RULES = { "when n > 6\n  print \"big\" n\n  m = 0", "every 0.06s\n  m += 1\n  print \"m\" m", "when x > 40\n  print \"wide\" x\n  x = 0", "while m > 5\n  m -= 1\n  print \"less\" m",
  "bulb\n  k = #k\n  far = #bulb\n  print \"bulb\" k far\n  when k > 5\n    print \"hot\" k far", "bulb\n  k = #k\n  print \"bulb\" k farther\n  every 0.07s\n    k += 1\n    print \"k\" k far", "when key a\n  n += 1\n  far += 10\n  print \"key\" n far",
  "when key b\n  tell mate blink 1", "every 0.09s\n  mate.m += 1" }
-- #now: all lamps that the app has put. #new brings one that has no card, and #all has that too
local DOOR = { "every 0.05s\n  my_lamp.n += 1", "when my_lamp.m > 3\n  tell my_lamp blink 2", "print my_lamp.n", "every 0.08s\n  my_lamp.x += 7", "wait 0.03s\nprint my_lamp.m", "my_lamp.n = 9", "when my_lamp.x > 20\n  print \"seen\" my_lamp.x",
  "when key a\n  each #all\n    it.m += 1", "each #now\n  print \"each\" it.n", "make #new", "when key b\n  print my_lamp.far my_lamp.tags my_lamp.farther" }
local ANYWHERE = "teach teach_it\n  print \"taught\" me\nteach go_on k\n  if k > 0\n    print \"on\" k\n    go_on (k - 1)\n"

local function moved(text) return "  " .. text:gsub("\n", "\n  ") end
local function lines_of(name, pieces, typed)                         -- typed: name -> what stands behind the `=`
  local r = { name }
  for i, p in ipairs(pieces) do r[i + 1] = moved(p) end
  return (table.concat(r, "\n"):gsub("#(%a+)", function(k) return tostring(typed[k]) end))
end
-- has_x: has a lamp a line for `x`, and its part one for `far`? The same for all of a pair: else a card has to give it in both programs
local function made_up(random, first, has_x)
  local function one(list) return list[random(1, #list)] end
  local function lamp()
    local p, parts = {}, false
    for i, x in ipairs(HEAD) do p[i] = x end
    local line = has_x and random(0, 2)                              -- before how many others does it stand?
    for i = 0, random(2, 5) do
      if i == line then p[#p + 1] = "print \"x\" x\nx = #x" end
      local x = one(FIRST)
      p[#p + 1] = first and x:find("mate.", 1, true) and "print \"alone\"" or x
    end
    for _, x in ipairs(RULES) do
      local bulb = x:find("^bulb") ~= nil
      local as = not bulb or (x:find("#bulb", 1, true) ~= nil) == has_x
      if random(1, 100) <= 30 and as and not (bulb and parts) and not (first and x:find("mate", 1, true)) then p[#p + 1] = x; parts = parts or bulb end
    end
    p[#p + 1] = "teach blink t\n  n += t\n  print \"blink\" n"
    p[#p + 1] = "when key c\n  print n m x far farther tags bag mate.n"
    return p
  end
  local function door()
    local p = { "my_lamp = #mine" }
    for _, x in ipairs(DOOR) do if random(1, 100) <= 30 then p[#p + 1] = x end end
    p[#p + 1] = "when key c\n  print my_lamp.n"
    return p
  end
  return lamp, door
end
-- One pair: { name, one, others, cards, typed, first, ... }. one, others: the sources, three or four of each; `wrong`: which of them is refused
local function pair(i)
  local s = 7919 * i                                                 -- a prime, so that no two begin alike
  local function random(a, b) s = (s * 16807 + 11) % 2147483647; return a + math.floor(s / 2147483647 * (b - a + 1)) end
  local first, has_x, count = random(1, 2) == 1, random(1, 2) == 1, random(2, 5)
  local lamp, door = made_up(random, first, has_x)
  local typed = { n = random(1, 5), m = random(1, 4), x = random(1, 30), far = random(0, 9), tags = '"v", 0', mate = "nothing", k = random(1, 4), bulb = random(0, 9) }
  local LIKE = { n = 9, m = 9, x = 60, far = 99, k = 9, bulb = 99, tags = 3 }
  local cards = {}                                                   -- of each lamp: name -> what is on its card, as it is typed
  for c = 1, count do
    cards[c] = { mate = random(1, count) }
    for _, k in ipairs { "n", "m", "x", "far", "tags", "k", "bulb" } do
      if random(1, 2) == 1 then cards[c][k] = k == "tags" and ('"%d", 2'):format(random(1, LIKE[k])) or random(1, LIKE[k]) end end
  end
  local pieces, held = lamp(), door()
  local bulb = false                                     -- has a lamp one, at the beginning?
  for _, x in ipairs(pieces) do bulb = bulb or x:find("^bulb") ~= nil end
  for _, card in ipairs(cards) do if not bulb then card.k, card.bulb = nil, nil end end
  local r = { name = ("%d, %d of them"):format(i, count), cards = cards, count = count, first = first, has_x = has_x, one = {}, others = {}, typed = typed }
  for round = 1, 4 do
    local what, breaks = random(1, 3), (round == 2 or round == 3) and random(1, 3) == 1
    if round > 1 and not breaks then if what == 1 then pieces = lamp() elseif what == 2 then held = door() end end
    local own = pieces
    if breaks then own = {}; for k, x in ipairs(pieces) do own[k] = x end; own[#own + 1] = "print 1 / 0" end
    local all, one = {}, { lines_of("lamp", own, typed) }
    for c = 1, count do
      local its = { mate = NAMES[cards[c].mate] }
      for k, v in pairs(typed) do if k ~= "mate" then its[k] = cards[c][k] or v end end
      all[c] = lines_of(NAMES[c], own, its)
    end
    all[count + 1] = lines_of("lampm", own, typed)
    local function finish(kinds, named)
      local d = lines_of("door", held, named)
      if r.first then table.insert(kinds, 1, d) else kinds[#kinds + 1] = d end
      return ANYWHERE .. table.concat(kinds, "\n") .. "\n"
    end
    local names = {}
    for c = 1, count do names[c] = NAMES[c] end
    local now, makes = "(" .. table.concat(names, ", ") .. ")", false
    for _, x in ipairs(held) do makes = makes or x == "make #new" end
    r.one[round] = finish(one, { mine = "nothing", all = "lamp", now = "lamp", new = "lamp" })
    r.others[round] = finish(all, { mine = "lampb", all = makes and now:gsub("%)", ", lampm)") or now, now = now, new = "lampm" })
  end
  return r
end

-- ---------------------------------------------------------------- playing them
local function on_card(app, card, t, one, has_x)                            -- what the app hands over. one: is all of it on the card? Else only what no line may give
  if not one and has_x then return {} end
  local r = { x = card.x, ["bulb.far"] = card.bulb }
  if not one then return r end
  r.n, r.m, r.far, r["bulb.k"], r.mate = card.n, card.m, card.far, card.k, t[card.mate]
  if card.tags then local a, b = card.tags:match('^"(%d+)", (%d+)$'); r.tags = app.list { a, tonumber(b) } end
  return r
end
-- Gives all that was told, moment by moment. In one moment the order may be another (see above), so each is sorted
local function play(H, p, one, get, app)                             -- get(i): the i-th program. app: another one than its own
  local all, now, t = {}, {}, {}
  local run, _, hears = H.fresh(7, app or me)
  local function note(text) now[#now + 1] = text:gsub("lamp[a-em]", "lamp") end
  function hears.print(text) note(text) end
  -- the same one on the same line of a thing is told once, and the others have a line for each lamp
  local known = {}
  function hears.problem(_, text) if not known[text] then known[text] = true; note("! " .. text) end end
  local function moment(name)
    table.sort(now)
    all[#all + 1] = name .. " " .. table.concat(now, " / ")
    now = {}
  end
  run:send("scene", function(app)
    local function door() t.door = assert(app.put("door")) end
    if p.first then door() end
    for c = 1, p.count do t[c] = assert(app.put(one and "lamp" or NAMES[c], on_card(app, p.cards[c], t, one, p.has_x))) end
    if not p.first then door() end
    if not one then return end
    for c = 1, p.count do assert(app.change(t[c], on_card(app, p.cards[c], t, true))) end
    assert(app.change(t.door, { my_lamp = t[2] }))
  end)
  local ok, line, text = run:start(get(1))
  if not ok then return nil, ("line %s: %s in\n%s"):format(tostring(line), text, one and p.one[1] or p.others[1]) end
  local keys, refused = H.seeded(#p.one[1]), 0
  local function press(key) run:send("down", key); run:send("up", key) end
  local function go(steps) for i = 1, steps do
    local key = keys(1, 24)
    if key <= 3 then press(("abc"):sub(key, key)) end
    run:step(); moment(tostring(i))
  end end
  moment("start"); go(STEPS)
  for round = 2, 4 do
    local before = known
    known = {}
    ok, line, text = run:replace(get(round))
    if not ok then known = before end
    moment(ok and "taken" or "refused: " .. text)
    if not ok then refused = refused + 1 end
    go(STEPS)
  end
  -- another card for the second one. Whoever does the same without a card gives what is different
  local new = { n = 70, far = 3, x = 90 }
  run:send("act", function(app)
    local card = on_card(app, p.cards[2], t, one, p.has_x)
    if one then
      card.n, card.far, card.x, card.m = new.n, new.far, new.x, nil
      if not app.thing("lamp.bulb") and #app.things("lamp.bulb") == 0 then card["bulb.k"], card["bulb.far"] = nil, nil end
      return assert(app.change(t[2], card))
    end
    for k, v in pairs(new) do if p.cards[2][k] ~= v then t[2][k] = v end end
    if p.cards[2].m then t[2].m = p.typed.m end
  end)
  press("c"); run:step(); run:step(); moment("changed")
  return table.concat(all, "\n"), refused
end
local function differs(a, b)                                         -- the first moment in which they do
  if a == b then return nil end
  local of_b = (b .. "\n"):gmatch("(.-)\n")
  local before = ""
  for line in (a .. "\n"):gmatch("(.-)\n") do
    local other = of_b()
    if line ~= other then return ("one: `%s`, the others: `%s`, before it: `%s`"):format(line, tostring(other), before) end
    before = line
  end
end
local function try(H, p, ready)
  local a, refused = play(H, p, true, function(i) return p.one[i] end)
  if not a then return "one doesn't start: " .. refused, 0 end
  local b, why = play(H, p, false, function(i) return p.others[i] end)
  if not b then return "the others don't start: " .. why, 0 end
  local wrong = differs(a, b)
  if not wrong and ready then
    wrong = differs(a, (play(H, p, true, function(i) return H.ready(me, p.one[i]) end)))
    wrong = wrong and "made ready: " .. wrong
  end
  return wrong and wrong .. " in\n" .. table.concat(p.one, "\n=====\n") or nil, refused
end

-- ---------------------------------------------------------------- 500 of them
local function lamps(line) return "lamp\n  n = 1\n  far = 5\n  on = no\n  bulb\n    k = 1\n    print k\n" .. line .. "\n  when n < 0\n    print on\n" end
local MANY_LINES = { lamps("  k = 1\n  print k"), lamps("  k = 2\n  print k"), (lamps("  k = 2\n  print k"):gsub("lamp", "lanp")), lamps("  k = 3\n  print k"), lamps("  k = 3\n  print 1 / 0") }
local function many(H)
  local run = H.open(me)
  local random, all, wrong = H.seeded(3), {}, nil
  run:send("scene", function(app) for i = 1, MANY do
    local card = {}
    if random(1, 2) == 1 then card.n = random(1, 99) end
    if random(1, 2) == 1 then card.far = random(1, 99) end
    if random(1, 2) == 1 then card.on = true end
    if random(1, 2) == 1 then card["bulb.k"] = random(1, 99) end
    if random(1, 2) == 1 then card.x = random(1, 99) end
    all[i] = { thing = assert(app.put("lamp", card)), card = card }
  end end)
  local function look(when)
    run:send("act", function(app)
      if #app.things("lamp") ~= MANY then wrong = wrong or ("%s there are %d"):format(when, #app.things("lamp")) end
      for i, x in ipairs(all) do
        local t, card = x.thing, x.card
        local bulb = app.parts(t)[1]
        local ok = not app.gone(t) and t.n == (card.n or 1) and t.far == (card.far or 5) and t.on == (card.on or false) and bulb and bulb.k == (card["bulb.k"] or 1) and (not card.x or t.x == card.x)
        if not ok then wrong = wrong or ("%s number %d isn't what its card says"):format(when, i) end
      end
    end)
    run:step()
  end
  assert(run:start(MANY_LINES[1])); run:step(); look("at the start")
  for i = 2, 5 do
    local ok = run:replace(MANY_LINES[i])
    if ok ~= (i < 5 and true or nil) then wrong = wrong or "it is taken, or not, the other way round: " .. i end
    if i == 3 then run:send("act", function(app) for _, x in ipairs(all) do if not app.gone(x.thing) then wrong = wrong or "one is still there" end end end); run:step()
    else look("after " .. i) end
  end
  return wrong
end

-- ---------------------------------------------------------------- three levels
-- lines: which of the three has a line for `far`, which moves along; `k` doesn't, and all have one. keys: a line changes one of them. Each program is there twice,
-- with another line in the lamp, so that it begins anew in the middle and all stays
local LEVELS, TYPED, CARDS = { "", "bulb.", "bulb.wire." }, { 4, 20, 30 }, 40
local function three(lines, word)
  local function far(i, indent) return lines[i] and indent .. "far = " .. TYPED[i] .. "\n" or "" end
  return "lamp\n" .. far(1, "  ") .. "  k = 1\n  print \"" .. word .. "\"\n  bulb\n" .. far(2, "    ") .. "    k = 2\n    wire\n" .. far(3, "      ") .. "      k = 3\n"
    .. "  when key a\n    far += 5\n  when key b\n    bulb.far += 7\n  when key c\n    bulb.wire.far += 9\n    bulb.k += 1\n"
end
local function lines_by(i) return { i % 2 == 0, math.floor(i / 2) % 2 == 0, math.floor(i / 4) % 2 == 0 } end
-- What the three have by the rule: set(card), and key(level), when a line changes one
local function rule_of(lines, card)
  local far, k, from, r = {}, {}, {}, {}
  local function moved(level, by) for i = level, 3 do far[i] = far[i] + by end end
  for i, at in ipairs(LEVELS) do                                     -- without a line a part begins at 0, wherever the outer one is
    from[i] = far[i - 1] or 0
    far[i], k[i] = card[at .. "far"] or lines[i] and TYPED[i] or 0, card[at .. "k"] or i
  end
  function r.set(new)
    for i, at in ipairs(LEVELS) do
      local a, b = at .. "far", at .. "k"
      if new[a] ~= card[a] then moved(i, (new[a] or lines[i] and TYPED[i] or (far[i - 1] or 0) - from[i]) - far[i]) end
      if new[b] ~= card[b] then k[i] = new[b] or i end
    end
    card = new
  end
  function r.key(level) moved(level, 3 + 2 * level); if level == 3 then k[2] = k[2] + 1 end end
  function r.text() return table.concat(far, " ") .. " / " .. table.concat(k, " ") end
  return r
end
local function levels(H, which)                                      -- gives where it is another way, or nothing
  local lines, run, random, t = lines_by(which), H.open(me), H.seeded(which + 1), nil
  local function a_card()
    local r = {}
    for _, at in ipairs(LEVELS) do
      if random(1, 2) == 1 then r[at .. "far"] = random(0, 9) * 5 end      -- so that it is often what it was, or what is typed
      if random(1, 2) == 1 then r[at .. "k"] = random(1, 3) end
    end
    return r
  end
  local first = a_card()
  local rule = rule_of(lines, first)
  run:send("scene", function(app) t = assert(app.put("lamp", first)) end)
  assert(run:start(three(lines, "a"))); run:step()
  for i = 1, CARDS do
    if i == CARDS / 2 then assert(run:replace(three(lines, "b"))); run:step() end
    if random(1, 2) == 1 then
      local key = random(1, 3)
      run:send("down", ("abc"):sub(key, key)); run:send("up", ("abc"):sub(key, key)); run:step(); run:step(); rule.key(key)
    end
    local new, got = a_card(), nil
    run:send("act", function(app)
      assert(app.change(t, new))
      local bulb = app.parts(t)[1]
      local wire = app.parts(bulb)[1]
      got = ("%d %d %d / %d %d %d"):format(t.far, bulb.far, wire.far, t.k, bulb.k, wire.k)
    end)
    run:step(); rule.set(new)
    if got ~= rule.text() then return ("card %d: `%s`, and by the rule `%s` in\n%s"):format(i, tostring(got), rule.text(), three(lines, "a")) end
  end
end

local function main(H)
  local refused = 0
  for i = 1, PROGRAMS do H.try("cards by chance: " .. i, function()
    local wrong, n = try(H, pair(i), i % 10 == 0)
    refused = refused + n
    H.check("cards by chance: " .. i, not wrong, wrong)
  end) end
  H.check("cards by chance: enough are refused in between", refused > PROGRAMS / 5, refused)
  for i = 0, 7 do H.try("cards by chance: three levels, " .. i, function() local wrong = levels(H, i); H.check("cards by chance: three levels, " .. i, not wrong, wrong) end) end
  H.try("cards by chance: 500", function() local wrong = many(H); H.check("cards by chance: 500 with cards", not wrong, wrong) end)
end
local function small()
  local r = { many_1 = MANY_LINES[1], many_2 = MANY_LINES[2], many_3 = MANY_LINES[3], many_4 = MANY_LINES[4], many_5 = MANY_LINES[5] }
  for i = 0, 7 do r["three levels, " .. i], r["three levels again, " .. i] = three(lines_by(i), "a"), three(lines_by(i), "b") end
  for i = 1, PROGRAMS do
    local p = pair(i)
    for round = 1, 4 do r[("%d, %d"):format(i, round)], r[("%d, %d, the others"):format(i, round)] = p.one[round], p.others[round] end
  end
  return { [me] = r }
end
return { app = app, small = small, main = main, long = "chance", pair = pair, try = try, play = play, differs = differs, PROGRAMS = PROGRAMS }
