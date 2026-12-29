-- By chance: a value that an app gives the program is the same as a typed one (tests/saved.lua has the rows by hand). Programs are put together out of small pieces, always the same ones.
-- Each is there twice: with its first values typed, and with others typed, also `random 50` and `nothing`, and these given. Both have to tell the same at each step,
-- but for remarks about lines, and so has an app without `saves` that gets the typed ones. Twice another program takes over in the middle, or one that is refused. The lines whose
-- value was given are others there each time, for else one of the two has the same line as before and the other hasn't.
-- And a game that is saved, loaded, and then goes on with other programs, against the same one that never ended: `against`. There are lamps in it, one with a card, whose first lines
-- are others in the next program too, or gone.
-- And games that are saved at a step by chance: what each row has in `now`, or in `waits` as long as its line hasn't had its turn, by the numbers of the things. A new run begins with
-- that, and right after its first moment all is what was saved, but for what the first lines go on to change. That is saved again a while later, and begun a third time.
local me = "tests/saved_all"
local PROGRAMS, GAMES, SCENES = 130, 100, 100                                     -- some 5 s on Lua 5.1 and 10 s on LuaJIT, by themselves (M4 Pro, 2026-12-28). With twice as many a part took more than its 60 s in all.sh
local STEPS, LAMPS = 24, 5
local host = {}
local function brings(saves)
  return { name = "saved_all", kit = 4, goes_on = true, saves = saves, uses = { "library" }, setup = function(app)
    app.setting { name = "x", kind = "number", start = 0, from = 0, help = "Where. At the left edge it is another name, and may be less." }
    app.setting { name = "light", kind = "number", start = 0, from = 0, to = 1000, help = "How bright." }
    app.setting { name = "sky", kind = "number", start = 1, whole = true, help = "One for all." }
    app.puts(function(name) return name == "lamp" end)
    app.on("start", function() if host.start then host.start(app) end end)
    app.on("replaced", function() if host.replaced then host.replaced(app) end end)
    app.on("new", function(t, from) if host.new then host.new(app, t, from) end end)
    app.event { name = "act", takes = { { "what", "any" } }, run = function(fn) fn(app) end }
    app.word { name = "takeaway", help = "Takes itself away.", run = function(t) app.remove(t) end }
  end }
end
local NO_SAVES = me .. " without"

-- ---------------------------------------------------------------- typed, or on the card
-- hop, cat: these lines are in it, so no `hop` in a `hop`, and a thing gives only what the program has
local NUMBERS = { "a", "b", "c" }
local function maker(random)
  local function pick(...) local t = { ... } return t[random(1, #t)] end
  local line
  local function lines(indent, count, deep, at) local r = {} for i = 1, count do r[i] = line(indent, deep, at) end return table.concat(r) end
  local function number() return pick("a", "b", "c", "2", "5", "a + b", "c * 2", "sky") end
  function line(indent, deep, at)
    local which, body = random(1, deep > 2 and 7 or 12), nil
    local function under(count) return lines(indent .. "  ", random(1, count), deep + 1, at) end
    if which == 1 then body = 'print "{a} {b} {c} {t} {w} {bag} {x} {sky}"\n'
    elseif which == 2 then body = pick("a", "b", "c") .. " += " .. random(1, 3) .. "\n"
    elseif which == 3 then body = "wait " .. pick("0.02s", "0.05s", "0.1s") .. "\n"
    elseif at == "cat" and which < 7 then body = "c += 1\n"
    elseif which == 4 then body = "w = " .. pick("yes", "no") .. "\n"
    elseif which == 5 then body = 't = "' .. pick("k", "l", "m") .. '"\n'
    elseif which == 6 then body = "bag += " .. number() .. "\n"
    elseif which == 7 then body = pick("x += 1", "sky += 1", "x = 3") .. "\n"
    elseif which == 8 then body = "if " .. pick("w", "not w", 't is "k"', number() .. " > " .. number(), "bag has 2", "x > 4") .. "\n" .. under(3)
    elseif which == 9 then body = "repeat " .. random(1, 4) .. "\n" .. under(2)
    elseif which == 10 then body = "try\n" .. under(2) .. indent .. "else\n" .. under(1)
    elseif which == 11 then body = (at == "hop" and "" or "hop\n" .. indent) .. "c += 1\n"
    else body = "while a < " .. random(1, 6) .. "\n" .. indent .. "  a += 1\n" .. under(2) end
    return indent .. body
  end
  return pick, lines
end
-- One pair: { typed, carded, card }. Both are lists of three programs, the first and those that take over
local function pair(H, i)
  local random = H.seeded(7919 * i)                                  -- a prime, so that no two begin alike
  local pick, lines = maker(random)
  local function value(name)                                         -- how it is typed, and what that is
    if name == "t" then local v = pick("k", "l", "m") return '"' .. v .. '"', v
    elseif name == "w" then local v = pick(true, false) return v and "yes" or "no", v
    elseif name == "bag" then local v, z = random(1, 3), random(1, 9) return v .. ", " .. z, { v, z } end
    local v = random(-3, 9) return tostring(v), v
  end
  local names, typed, carded, card, on = { "a", "b", "c", "t", "w", "bag", "x", "sky" }, {}, {}, {}, 0
  for k = #names, 2, -1 do local j = random(1, k); names[k], names[j] = names[j], names[k] end
  for k, name in ipairs(names) do
    local text, v = value(name)
    typed[k], carded[k] = name .. " = " .. text, name .. " = " .. text
    if on < 6 and (random(1, 3) > 1 or #names - k < 3 - on) then     -- 3 to 6 of them
      card[name], on = v, on + 1
      carded[k] = name .. " = " .. (random(1, 4) == 1 and pick("random 50", "nothing") or (value(name)))
      if name == "sky" and carded[k]:find("nothing") then carded[k] = "sky = 2" end      -- it is always a number
    end
  end
  local between = {}
  for k = 1, #names do between[k] = random(1, 5) == 1 and pick("wait 0.02s", 'print "so far"', "early = 1\nprint early") or "" end
  local function rest()
    return "teach hop\n" .. lines("  ", random(1, 3), 1, "hop")
      .. (pick(1, 2) == 1 and "when " .. pick("a > 3", "w", 't is "l"', "b is c", "a > 3 and not w", "sky > 4") .. "\n" .. lines("  ", random(1, 3), 1) or "")
      .. (pick(1, 2) == 1 and "every " .. pick("0.03s", "0.1s") .. "\n" .. lines("  ", random(1, 3), 1) or "") .. lines("", random(1, 5), 1)
      .. "cat\n  m = a\n" .. (pick(1, 2) == 1 and '  when a > 4\n    print "cat {a}"\n' or "") .. '  print "cat {m} {b}"\n' .. lines("  ", random(1, 3), 1, "cat")
  end
  -- A value that nobody typed so far, for the lines that differ between the two
  local function fresh(name, round)
    if name == "t" then return '"r' .. round .. '"' elseif name == "w" then return round .. " < " .. random(2, 3) elseif name == "bag" then return round .. "0, 1" end
    return tostring(round * 100 + random(0, 5))
  end
  local function whole(head, last)
    local r = {}
    for k, l in ipairs(head) do r[#r + 1] = l; if between[k] ~= "" then r[#r + 1] = between[k] end end
    return table.concat(r, "\n") .. "\n" .. last
  end
  local r, last = { typed = {}, carded = {}, card = card }, rest()
  for round = 1, 3 do
    if round > 1 and random(1, 3) > 1 then last = rest() end
    local breaks = round > 1 and random(1, 4) == 1 and "print 1 / 0\n" or ""
    if round > 1 then for k, name in ipairs(names) do if card[name] ~= nil then typed[k] = name .. " = " .. fresh(name, round); carded[k] = typed[k] end end end
    r.typed[round], r.carded[round] = whole(typed, breaks .. last), whole(carded, breaks .. last)
  end
  return r
end
-- All that is told, step by step
local function play(H, app, programs, card)
  local out, begins, asked = {}, true, 0
  function host.start(a)
    local on = {}
    for k, v in pairs(card or {}) do on[k] = type(v) == "table" and a.list { v[1], v[2] } or v end
    if card then local ok, why = a.give(a.program(), on); if not ok or why then out[#out + 1] = "the card: " .. tostring(why) end end
  end
  local run = H.fresh(7, app, { chance = function(low) asked = asked + 1 return low or 0.5 end })
  local hears = run.hears
  function hears.print(text) out[#out + 1] = text end
  function hears.problem(line, text) out[#out + 1] = ("! %s %s"):format(tostring(line), text) end
  function hears.remark(line, text) if not begins then out[#out + 1] = ("? %s %s"):format(tostring(line), text) end end
  local function takes(how, source)
    begins = true
    local ok, line, text = run[how](run, source)
    begins = false
    out[#out + 1] = ok and "<taken>" or ("<%s: %s>"):format(tostring(line), text)
    return ok
  end
  if not takes("start", programs[1]) then host.start = nil return nil, out[#out] end
  local refused = 0
  for round = 1, #programs do
    if round > 1 and not takes("replace", programs[round]) then refused = refused + 1 end
    for step = 1, STEPS do run:step(); out[#out + 1] = tostring(step) end
  end
  host.start = nil
  return table.concat(out, "\n"), refused, asked
end
local function differs(a, b)                                         -- the first line in which they do
  if a == b then return nil end
  local of_b, before = (b .. "\n"):gmatch("(.-)\n"), ""
  for line in (a .. "\n"):gmatch("(.-)\n") do
    local other = of_b()
    if line ~= other then return ("`%s` and `%s`, behind `%s`"):format(line, tostring(other), before) end
    before = line
  end
  return "the second goes on"
end
local function try(H, p)                                             -- gives what differs, whether it doesn't start, how many were refused
  local typed, refused, chance = play(H, me, p.typed)
  if not typed then return nil, true, 0 end
  local carded, why, asked = play(H, me, p.carded, p.card)
  local plain = play(H, NO_SAVES, p.typed)
  local wrong = not carded and "on the card it doesn't start: " .. why or differs(typed, carded)
  local without = not plain and "without `saves` it doesn't start" or differs(typed, plain)
  if wrong or without then return (wrong and "typed, and on the card: " .. wrong or "with `saves`, and without: " .. without) .. " in\n" .. p.typed[1] .. "=====\n" .. p.carded[1], false, 0 end
  return chance + asked > 0 and "chance was asked for a value that is on the card" or nil, false, refused
end

-- ---------------------------------------------------------------- saved and loaded, against one that never ended
-- A game goes on by what the host tells it alone, so no wait is lost by the save. Each program has the same names, each with a line of its own, which may be another one in the next
-- program, or gone. What a line works out, like `random 100`, isn't here: whoever never ended gets it anew with another program, and a loaded one keeps what it had (tests/saved.lua).
local TURNS = { a = { "a += 1", "a += b", "a = 40" }, b = { "b += 2", "b = a" }, title = { "title += \"z\"", "title = \"end\"" }, open = { "open = not open", "open = yes" }, bag = { "bag += a", "bag = nothing", "bag -= 1" },
  best = { "best = a", "best = nothing" }, x = { "x += 3", "x = b" }, sky = { "sky += 1", "sky = 2" } }
local TYPED = { a = { "0", "5", "9" }, b = { "1", "2" }, title = { "\"hall\"", "\"cellar\"" }, open = { "no", "yes" }, bag = { "1, 2", "nothing", "\"map\"" }, best = { "nothing", "4" }, x = { "0", "7" }, sky = { "1", "3" } }
local ORDER = { "a", "b", "title", "open", "bag", "best", "x", "sky" }
local LAMP_TURNS = { n = { "n += 1", "n = 60" }, tag = { "tag += \"z\"", "tag = nothing" }, light = { "light += 1", "light = 70" }, mate = { "mate = me", "mate = nothing" } }
local LAMP_TYPED = { n = { "1", "2" }, tag = { "\"a\"", "\"b\"", "nothing" }, light = { "3", "4" }, mate = { "nothing", "5" } }
local LAMP_ORDER, CARD = { "n", "tag", "light", "mate" }, { n = 50, light = 20 }
local function lamp_lines(random, typed, first)                      -- those of one program. typed: what stood there before, and stands there now
  if not first and random(1, 8) == 1 then return "" end
  local head, turn = {}, { "bulb.k += 1" }
  for _, name in ipairs(LAMP_ORDER) do
    if first or random(1, 3) == 1 then typed[name] = LAMP_TYPED[name][random(1, #LAMP_TYPED[name])] end
    if first or random(1, 6) > 1 then
      head[#head + 1] = name .. " = " .. typed[name]
      if random(1, 2) == 1 then turn[#turn + 1] = LAMP_TURNS[name][random(1, #LAMP_TURNS[name])] end
    end
  end
  if first or random(1, 3) == 1 then typed.k = tostring(random(1, 3)) end
  return ("lamp\n  %s\n  teach on\n    %s\n  bulb\n    k = %s\n"):format(table.concat(head, "\n  "), table.concat(turn, "\n    "), typed.k)
end
local function scenes(H, i)                                          -- four programs, how many turns in each, and behind which of them it is saved
  local random = H.seeded(15485863 * i)
  local typed, gone, r, of_lamps = {}, {}, { turns = {} }, {}
  for _, name in ipairs(ORDER) do typed[name] = TYPED[name][random(1, #TYPED[name])] end
  for scene = 1, 4 do
    local head, turn = {}, {}
    for _, name in ipairs(ORDER) do
      if scene > 1 and random(1, 3) == 1 then typed[name] = TYPED[name][random(1, #TYPED[name])] end
      -- not one that others ask for
      gone[name] = scene > 1 and (name == "title" or name == "best" or name == "bag") and random(1, 4) == 1
      if not gone[name] then
        head[#head + 1] = name .. " = " .. typed[name]
        if random(1, 5) == 1 then head[#head + 1] = 'print "so far"' end
        if random(1, 2) == 1 then turn[#turn + 1] = TURNS[name][random(1, #TURNS[name])] end
      end
    end
    r[scene] = table.concat(head, "\n") .. '\nplace = "' .. scene .. '"\nprint place\nteach turn\n  print "turn"' .. (#turn > 0 and "\n  " or "") .. table.concat(turn, "\n  ") .. "\ncat\n  n = 1\n  teach on\n    turn\n    n += 1\n    print n\n"
      .. lamp_lines(random, of_lamps, scene == 1) .. (random(1, 4) == 1 and scene > 1 and "print 1 / 0\n" or "")
    r.turns[scene] = random(0, 4)
  end
  r.saved = random(1, 3)
  return r
end

-- Pieces of a game, each with the values that it changes in the first moment already: these aren't compared then. #n is a number by chance
local HEAD = { "score = #n", "secret = random 100", "won = no", "picked = nothing", "bag = 1, 2", "best = nothing", "sky = 3", "x = 5", 'title = "a"', "lamps = nothing" }
local LEFT = { { "every 0.03s\n  score += 1" }, { "every 0.05s\n  bag += score" }, { "when score > 6 and not won\n  won = yes", "won" }, { "when score > 9\n  best = score", "best" },
  { "when key_now\n  picked = nothing\nkey_now = no\nprint key_now" }, { "wait 0.05s\nx += 2" }, { "every 0.04s\n  sky += 1\n  x += 1" }, { "score += 1", "score" }, { "wait 0.1s\nlate = 7\nprint late" },
  { "every 0.06s\n  if picked is not nothing\n    picked.n += 1" }, { "if won\n  print \"won before\"" }, { "every 0.05s\n  title += \"b\"" }, { "when score > 4\n  each lamp\n    it.n += 1", "lamp.n" } }
local LAMP = { { "every 0.04s\n  n += 1" }, { "when n > 12\n  takeaway" }, { "wait 0.08s\nlight = 9" }, { "wait 0.03s\nmate = nothing" }, { "every 0.05s\n  if mate is not nothing\n    mate.m += 1" }, { "every 0.03s\n  light += 1" },
  { "m += 1", "lamp.m" }, { "teach blink\n  n += 1" }, { "bulb\n  k = #n\n  every 0.05s\n    k += 1" }, { "every 0.07s\n  tag = score" } }
local function game(H, i)                                            -- its text, the values that aren't compared, and a chance of its own
  local random, loose = H.seeded(104729 * i), {}
  local function some(first, from, odds)
    local r = {}
    for k, x in ipairs(first) do r[k] = x end
    for _, x in ipairs(from) do if random(1, 100) <= odds then
      r[#r + 1] = x[1]
      if x[2] then loose[x[2]] = true end
    end end
    return (table.concat(r, "\n"):gsub("#n", function() return tostring(random(1, 9)) end))
  end
  local lamp = some({ "n = #n", "m = 1", "mate = nothing", "tag = 0", "light = 2" }, LAMP, 35)
  return some(HEAD, LEFT, 40) .. "\nprint score secret won picked bag best sky x title lamps\nlamp\n  " .. lamp:gsub("\n", "\n  ") .. "\n  print n m mate tag light\n", loose, random
end
-- What a game was when it was saved: main, of the program, and all, by the numbers of the things: { gone, held, on: name -> a value as plain data }
local function plain(app, v, list)
  local kind = app.kind(v)
  if v == app.nothing then return { is = "nothing" } end
  if kind == "thing" then for n, t in pairs(list) do if t == v then return { is = "thing", n = n } end end end
  if kind == "list" then local r = { is = "list" }; for k, x in ipairs(v) do r[k] = plain(app, x, list) end return r end
  return { is = kind, v = v }
end
local function values_of(app, what, list)
  local r = {}
  for _, row in ipairs(assert(app.card(what))) do
    local v = row.now
    if v == nil then v = row.waits end
    if v ~= nil then r[row.name] = plain(app, v, list) end
  end
  return r
end
local function text_of(p, saved)                                     -- saved: a thing that is gone is `nothing` for whoever holds it, and in no list
  if not p then return "-" elseif p.is == "nothing" then return p.is elseif p.is == "thing" then return saved.all[p.n].gone and "nothing" or "#" .. p.n
  elseif p.is ~= "list" then return type(p.v) == "number" and ("%.14g"):format(p.v) or p.is .. " " .. tostring(p.v) end
  local r = {}
  for _, x in ipairs(p) do if not (x.is == "thing" and saved.all[x.n].gone) then r[#r + 1] = text_of(x, saved) end end
  return "[" .. table.concat(r, " ") .. "]"
end
local function given(app, p, list)
  if p.is == "nothing" then return app.nothing elseif p.is == "thing" then return list[p.n] or app.nothing elseif p.is ~= "list" then return p.v end
  local r = {}
  for _, x in ipairs(p) do if x.is ~= "thing" or list[x.n] then r[#r + 1] = given(app, x, list) end end
  return app.list(r)
end
local function saved_now(app, list, wrong)
  for i, row in ipairs(app.card(app.program())) do                   -- the lines of HEAD all had their turn
    if i <= #HEAD and row.now ~= app.program()[row.name] then wrong(("`now` of `%s` isn't what it is"):format(row.name)) end end
  local r = { main = values_of(app, app.program(), list), all = {} }
  for n = 1, LAMPS do
    local t = list[n]
    r.all[n] = t and not app.gone(t) and { on = values_of(app, t, list), held = app.held(t) } or { gone = true }
  end
  return r
end
local function begin(H, source, saved, random, wrong)                -- gives the run and its list: number -> thing
  local list = {}
  -- some that were held are held again, before their first line, so all of it is still only on the card
  function host.new(app, t, n) if type(n) == "number" and saved.all[n].held and random(1, 2) == 1 then app.hold(t) end end
  function host.start(app)
    for n, x in ipairs(saved.all) do if not x.gone then list[n] = app.put("lamp", nil, n) end end
    local function card(on) local r = {} for name, p in pairs(on) do r[name] = given(app, p, list) end return r end
    for n, x in ipairs(saved.all) do if not x.gone then
      local ok, why = app.give(list[n], card(x.on)); if not ok or why then wrong("lamp " .. n .. ": " .. why) end end end
    local ok, why = app.give(app.program(), card(saved.main)); if not ok or why then wrong("the program: " .. why) end
  end
  local run = H.fresh(random(1, 1000), me, { hears = { print = function() end, remark = function() end } })
  run.hears.problem = function(line, text) wrong(("line %s: %s"):format(tostring(line), text)) end
  local ok, line, text = run:start(source)
  if not ok then wrong(("line %s: %s"):format(tostring(line), text)) end
  return run, list
end
local function round_trip(H, i, seen)                                -- gives what is wrong, or nothing
  local source, loose, random = game(H, i)
  local bad
  local function wrong(text) bad = bad or text .. " in\n" .. source end
  local function thing(n) return { is = "thing", n = n } end
  local saved = { main = { picked = thing(random(1, LAMPS)), lamps = { is = "list", thing(1), thing(2), thing(3) } }, all = {} }
  for n = 1, LAMPS do saved.all[n] = { on = { n = { is = "number", v = random(1, 9) }, mate = thing(random(1, LAMPS)) } } end
  local run, list = begin(H, source, saved, random, wrong)
  for load = 1, 2 do
    if bad then return bad end
    local steps = random(0, STEPS)
    for step = 0, steps do
      if step > 0 then run:step() end
      if random(1, 8) == 1 then run:send("act", function(app)
        local t = list[random(1, LAMPS)]
        if not t or app.gone(t) then return end
        local which = random(1, 5)
        -- not one that hasn't begun: who waits for its `n` would be told that it never comes, as tests/cards.lua has it
        if which == 1 and app.card(t)[1].now ~= nil then app.remove(t) elseif which == 2 then app.let_go(t) elseif which == 3 then app.change(t, { n = random(1, 9), light = 4 }) else app.hold(t) end
      end); run:step() end
    end
    run:send("act", function(app)
      saved = saved_now(app, list, wrong)
      for _, x in ipairs(saved.all) do if x.gone then seen.gone = seen.gone + 1 elseif x.held then seen.held = seen.held + 1 end end
    end); run:step(); run:stop()
    run, list = begin(H, source, saved, random, wrong)
    run:send("act", function(app)
      local again = saved_now(app, list, wrong)
      local function compare(what, was, is, prefix, held)
        local names = {}
        for name in pairs(was) do names[name] = true end
        for name in pairs(is) do names[name] = true end
        for name in pairs(names) do if not loose[prefix .. name] then
          seen.values = seen.values + 1
          local a, b = text_of(was[name], saved), text_of(is[name], saved)
          -- one that was held before its first line had no value of its own, and now it has the typed one
          if a ~= b and not (a == "-" and held) then wrong(("%s, `%s` was %s and is %s, load %d"):format(what, name, a, b, load)) end
        end end
      end
      compare("the program", saved.main, again.main, "")
      local there = 0
      for n, x in ipairs(saved.all) do
        -- one that was held while its `when n > 12` was true does that now, as any `when` that is true after loading
        local goes = not x.gone and source:find("takeaway", 1, true) and (loose["lamp.n"] or x.on.n.v > 12)
        if goes and again.all[n].gone then x.gone = true
        elseif (x.gone or false) ~= (again.all[n].gone or false) then wrong("lamp " .. n .. " is there, or gone, the other way round")
        elseif not x.gone then there = there + 1; compare("lamp " .. n, x.on, again.all[n].on, "lamp.", x.held) end
      end
      if #app.things("lamp") ~= there then wrong(("there are %d lamps, and not %d"):format(#app.things("lamp"), there)) end
    end)
    run:step()
  end
  run:stop()
  host.start, host.new = nil, nil
  return bad
end

-- s: `scenes`. Gives what differs between the one that never ended and the one that was loaded
local function against(H, s)
  local function open()
    local told, app = {}, nil
    local run = H.fresh(7, me, { hears = { print = function(text) told[#told + 1] = text end, remark = function() end, problem = function(line, text) told[#told + 1] = tostring(line) .. text end } })
    local function look(fn) run:send("act", function(a) app = a; fn(a) end); run:step(); return app end
    return run, look, told
  end
  -- two lamps, and the first has a card. One that isn't in a program is put as soon as there is one with lamps
  local function puts(app, list) for n = 1, 2 do list[n] = list[n] or app.put("lamp", n == 1 and CARD or nil, n) end end
  local lamps, others = {}, {}
  function host.start(app) puts(app, lamps) end
  local one, look = open()
  assert(one:start(s[1]))
  local two, look_two
  local function turns(look_at, n) for _ = 1, n do look_at(function(app)
    app.let(app.thing("cat"), "on")
    for _, lamp in ipairs(app.things("lamp")) do assert(app.let(lamp, "on")) end
  end) end end
  local function replaced(run, list, source)
    function host.replaced(app) puts(app, list) end
    local ok = run:replace(source)
    host.replaced = nil
    run:step()                                                       -- one that was put just now begins
    return ok
  end
  local function text(look_at, list)
    local r, ALL = {}, { all = { {}, {} } }
    look_at(function(app) for n = 0, 2 do
      local what = n == 0 and app.program() or list[n]
      for _, row in ipairs(what and not app.gone(what) and app.card(what) or {}) do
        r[#r + 1] = n .. " " .. row.name .. " " .. text_of(plain(app, row.now == nil and row.waits or row.now, list), ALL)
      end
    end end)
    return table.concat(r, ", ")
  end
  for scene = 1, 4 do
    if scene > 1 then
      local ok = replaced(one, lamps, s[scene])
      if two and replaced(two, others, s[scene]) ~= ok then return "only one of them is refused" end
    end
    turns(look, s.turns[scene]); if two then turns(look_two, s.turns[scene]) end
    if scene == s.saved then
      local saved, running
      look(function(app)
        saved = { [0] = values_of(app, app.program(), lamps) }
        for n, lamp in ipairs(lamps) do saved[n] = not app.gone(lamp) and values_of(app, lamp, lamps) or nil end
      end)
      for k = scene, 1, -1 do if not s[k]:find("1 / 0", 1, true) then running = running or s[k] end end      -- the last one that was taken
      two, look_two = open()
      function host.start(app)
        puts(app, others)
        for n, values in pairs(saved) do
          local on = {}
          for name, p in pairs(values) do on[name] = given(app, p, others) end
          local ok, why = app.give(n == 0 and app.program() or others[n], on)
          assert(ok and not why, why)
        end
      end
      local ok, line, why = two:start(running)
      host.start = nil
      if not ok then return ("line %s: %s"):format(tostring(line), why) end
    end
    if two then
      local a, b = text(look, lamps), text(look_two, others)
      if a ~= b then return ("program %d, saved in %d: never ended `%s`, loaded `%s`"):format(scene, s.saved, a, b) end
    end
  end
end

local function main(H)
  local refused, not_started, seen = 0, 0, { gone = 0, held = 0, values = 0 }
  for i = 1, PROGRAMS do H.try("saved by chance: " .. i, function()
    local wrong, no, n = try(H, pair(H, i))
    refused, not_started = refused + n, not_started + (no and 1 or 0)
    H.check("saved by chance: " .. i, not wrong, wrong)
  end) end
  H.check("saved by chance: nearly all can be read", not_started < PROGRAMS / 10, not_started)
  H.check("saved by chance: enough are refused in between", refused > PROGRAMS / 5, refused)
  for i = 1, GAMES do H.try("saved at any moment: " .. i, function() local wrong = round_trip(H, i, seen); H.check("saved at any moment: " .. i, not wrong, wrong) end) end
  for i = 1, SCENES do H.try("saved and never ended: " .. i, function()
    local s = scenes(H, i)
    local wrong = against(H, s)
    H.check("saved and never ended: " .. i, not wrong, wrong and wrong .. " in\n" .. table.concat(s, "=====\n", 1, 4))
  end) end
  host.start, host.new = nil, nil
  H.check("saved at any moment: some were gone, some held", seen.gone > GAMES / 5 and seen.held > GAMES / 5 and seen.values > GAMES * 10, ("%d %d %d"):format(seen.gone, seen.held, seen.values))
end
local function small(H)
  local both, without = {}, {}
  for i = 1, PROGRAMS do
    local p = pair(H, i)
    for round = 1, 3 do both[("%d, %d"):format(i, round)], both[("%d, %d, on the card"):format(i, round)], without[("%d, %d"):format(i, round)] = p.typed[round], p.carded[round], p.typed[round] end
  end
  for i = 1, SCENES do for k, source in ipairs(scenes(H, i)) do both[("scene %d, %d"):format(i, k)] = source end end
  for i = 1, GAMES do both["game " .. i] = (game(H, i)) end
  return { [me] = both, [NO_SAVES] = without }
end
return { app = brings(true), apps = { without = brings(nil) }, small = small, main = main, long = "slips", slips = main }      -- in that part there is time left, as for tests/cut
