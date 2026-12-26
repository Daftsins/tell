-- run:replace with every program of the repo that starts, in the middle of it, with keys, clicks and answers by a chance that always begins alike.
--   beside: one run is left alone, and the other gets a new program again and again: itself, itself with a note above and a new thing that does
--     nothing, or one where all begins anew and then divides by 0. After each step both have told the same, and show the same
--   anew: at one of 4 moments all of it begins anew. Then nothing is there more often than before or at a start, and nothing goes wrong that
--     doesn't go wrong in it by itself
--   reached: programs put together by chance out of small pieces that work something out at the beginning (PIECES), at the left edge or in a thing.
--     Something else changes these values, and then another line is a new one, twice. It is taken, the first lines tell the same as at a start and
--     come to their end, each value is then what the rule says, and no thing in one is gone
-- All begins anew when each block says that it is another one: `same` in a copy of what the compiler made. No program of the sound: that is one thing.
local STEPS, EVERY, MOMENTS = 240, 23, { 1, 30, 121, 240 }
local LEAST = 118                                                    -- programs that start, counted 2026-12-25. Fewer means that it isn't looking
local ABOVE = "-- up\n\n"
local BESIDE = "\nzzthing\n  zzn = 1\n  if zzn > 5\n    zzn = 2\n"
local BREAKS = "\nzzthing\n  zzn = 1\n  if zzn / 0 > 1\n    zzn = 2\n"
-- Where an app puts all things (`app.puts`), a new one doesn't begin by itself, so its lines can't be wrong. There the left edge is
local EDGE_BREAKS = "\nzzn = 1\nif zzn / 0 > 1\n  zzn = 2\n"
-- the program with that behind it, and the line that is wrong
local function broken(H, app, source)
  local all = source .. (H.vocabulary(app).puts and EDGE_BREAKS or BREAKS)
  return all, select(2, all:match("^(.*)if zzn"):gsub("\n", "")) + 1
end
local KEYS = { "left", "right", "up", "down", "space", "enter", "a" }

-- { the first lines, what a key does to them, what a value is afterwards if it isn't what it was before: name -> how that text becomes another
-- one, a text, or START: what it is at the end of a start }. `#` is a number. waits: time goes by in it, so all values that are first given behind
-- it are given again. edge: only at the left edge, since what stands under `make foe` in a cat is the foe's.
-- What lines do after a wait they do to what was reached, and a loop with `stop` takes a step for each round. With `is` such a loop may go past
-- its end: tests/replace.lua has that
local START = {}
local function plus(n) return function(text) return tostring(tonumber(text) + n) end end
local function more(what) return function(text) return text .. ", " .. what end end
local FOES = "foes# = nothing\nrepeat 3\n  make foe\n    foes# += me\nprint \"foes\" foes#"
local PIECES = {
  { "n# = 0\ndone# = no\nrepeat while not done#\n  n# += 1\n  if n# > 5\n    done# = yes\nprint n# done#", "n# = 2" },
  { "n# = 0\ndone# = no\nrepeat while not done#\n  n# += 1\n  if n# is 5\n    done# = yes\nprint n#", "n# = 70\ndone# = no" },
  { "n# = 0\nrepeat\n  n# += 1\n  if n# > 5\n    stop", "n# = 9", { n = plus(1) }, waits = true },
  { "n# = 0\nrepeat\n  n# += 1\n  wait 0.02s\n  if n# > 5\n    stop", "n# = 9", waits = true },
  { "n# = 0\ngoal# = 5\nrepeat\n  n# += 1\n  if n# > goal#\n    stop", "goal# = 0", { n = plus(1) }, waits = true },
  { "n# = 0\nrepeat while n# < 5\n  wait 0.02s\n  n# += 1", "n# = 9", { n = plus(1) }, waits = true },
  { "n# = 0\nrepeat 4\n  wait 0.02s\n  n# += 2", "n# = -3", { n = plus(8) }, waits = true },
  { "far# = 0\nspeed# = 5\nrepeat while far# < 20\n  far# += speed#\nprint far# speed#", "speed# = 0" },
  { "speed# = 5\ngap# = speed# * 2\nfar# = 0\nrepeat while far# < 100\n  far# += gap#\nprint far# gap#", "speed# = 0\ngap# = 0" },
  { "speed# = 5\nfar# = 0\nteach onward#\n  far# += speed#\nrepeat while far# < 100\n  onward#\nprint far#", "speed# = 0" },
  { "n# = 7\nteach begin#\n  n# = 0\nbegin#\nrepeat while n# is not 5\n  n# += 1\nprint n#", "n# = 9" },
  { "far# = 9\nwhile# = 1\nrepeat while far# is not 0\n  far# -= while#\nprint far#", "while# = 7\nfar# = 1000" },
  { "n# = 0\nrepeat while n# is not 4\n  n# += 1\n  if n# > 50\n    wait 0.02s\nprint n#", "n# = 6" },
  { "mode# = \"menu\"\nif mode# is \"menu\"\n  title# = \"hello\"\nprint title#", "mode# = \"play\"\ntitle# = \"go\"" },
  { "tries# = 0\nif tries# < 3\n  lives# = 5\nprint lives#", "tries# = 9\nlives# = 2" },
  { "tries# = 0\nif tries# is 0\n  lives# = 5\nelse\n  lives# = 1\nlives# += 1\nprint lives#", "tries# = 9\nlives# = 2" },
  { "bag# = nothing\nbag# += \"apple\"\neach numbers 1 3\n  bag# += it\nprint bag#", "bag# += \"sword\"" },
  { "bag# = 1, 2, 3\nrepeat while bag#.count > 1\n  bag# -= bag#.1\nprint bag#", "bag# = nothing" },
  { "bag# = nothing\nwait 0.02s\nbag# += \"apple\"", "bag# += \"sword\"", { bag = more "apple" }, waits = true },
  { "sum# = 100\nsum# += 10\nprint sum#", "sum# += 5" },
  { FOES, "foes# -= foes#.1", { foes = "foe, foe, foe" }, edge = true },
  { FOES, "foes# = nothing", { foes = "foe, foe, foe" }, edge = true },
  { "foes# = nothing\nwait 0.02s\nrepeat 2\n  make foe\n    foes# += me", "foes# -= foes#.1", { foes = "foe, foe" }, edge = true, waits = true },
  { "all# = \"apple\", \"pear\"\nmake foe\n  all# += me\nprint all#", "all# += \"sword\"\nall# -= \"apple\"",
    { all = function(text) return text:gsub(", foe", "") .. ", foe" end }, edge = true },
  { "foes# = nothing\nfoes#.\"all\" = nothing\nrepeat 2\n  make foe\n    foes#.\"all\" += me\n    foes#.\"one\" = me\nprint foes#", "foes#.\"two\" = 2",
    { foes = START }, edge = true },
  { "rows# = nothing\nrepeat 2\n  row# = 1\n  make foe\n    row# = 1, me\n  rows# += row#\nprint rows#", "rows# += \"stone\"", { rows = START }, edge = true },
  { "grid# = nothing\nrepeat 2\n  line# = nothing\n  repeat 2\n    make foe\n      line# += me\n  grid# += line#\nprint grid#", "grid#.1.2 = nothing", { grid = START }, edge = true },
  { "team# = nothing\neach (\"red\", \"blue\") name\n  make foe\n    team# += (name, me)\nprint team#", "team# = team#.2, team#.1", { team = START }, edge = true },
  { "team# = nothing\nmake foe\n  team#.\"red\" = me\nteam#.\"blue\" = 5\nprint team#", "team#.\"blue\" = 7", { team = START }, edge = true },
  { "flat# = (1, 2), (3, 4)\nmake foe\nprint flat#", "flat#.1.2 = 9", edge = true },
  { "wait 0.02s\nlate# = 5\nprint late#", "late# = 9", { late = START }, waits = true },
  { "wait 0.02s\nlate# = nothing\nlate# += \"a\"\nwait 0.02s\nlate# += \"b\"\nprint late#", "late# = \"z\"", { late = START }, waits = true },
  { "wait 0.02s\nlate# = 0\nrepeat while late# is not 5\n  late# += 1\nprint late#", "late# = 7", { late = START }, waits = true },
  { "best# = nothing\nmake foe\n  best# = me\nprint best#", "best#.hp = 5", edge = true },
  { "met# = nothing\nmake foe", "each foe\n  met# += it", { met = "nothing" }, edge = true },
}
-- `where`: the left edge or a cat. Gives the program, and its pieces
local function put_together(random, where)
  local first, then_, chosen, used = {}, {}, {}, {}
  for i = 1, 4 do
    local piece
    repeat piece = PIECES[random(1, #PIECES)] until where == "edge" or not piece.edge
    chosen[i] = piece
    first[i], then_[i] = piece[1]:gsub("#", i), piece[2]:gsub("#", i)
    for name in first[i]:gmatch("(%a+%d) =") do used[#used + 1] = "  print " .. name end      -- else Tell asks what they are for
  end
  local function moved(text) return "  " .. text:gsub("\n", "\n  ") .. "\n" end
  local all = table.concat(first, "\n") .. '\nprint "end"\nwhen key a\n' .. moved(table.concat(then_, "\n")) .. "when key b\n" .. table.concat(used, "\n") .. "\n"
  return (where == "cat" and "cat\n" .. moved(all):gsub("%s+$", "\n") or all) .. "foe\n  hp = 1\n", chosen
end
local MADE = 150                                                     -- of these programs, half of them in a thing
local function made_up(H)                                            -- { name, source, where, pieces }, always the same ones
  local random, r = H.seeded(11), {}
  for i = 1, MADE do
    local where = i % 2 == 0 and "cat" or "edge"
    local source, chosen = put_together(random, where)
    r[i] = { ("made up %d, %s"):format(i, where), source, where, chosen }
  end
  return r
end
local function other_end(source) return (source:gsub('"end"', '"END"')) end

local function programs(H)                                           -- { app, path }
  local r = {}
  for _, path in ipairs(H.files("apps", ".tell")) do if H.app_of(path) ~= "sound" then r[#r + 1] = { H.app_of(path), path } end end
  for _, path in ipairs(H.files("tests/plain", ".tell")) do r[#r + 1] = { "library", path } end
  return r
end
local function small(H)
  local r = {}
  for _, p in ipairs(programs(H)) do
    local source, list = H.source(p[2]), r[p[1]] or {}
    r[p[1]] = list
    list[p[2] .. ", alone"], list[p[2] .. ", more"], list[p[2] .. ", breaks"] = source, ABOVE .. source .. BESIDE, (broken(H, p[1], source))
  end
  for _, m in ipairs(made_up(H)) do
    r.games[m[1]], r.games[m[1] .. ", then"] = m[2], other_end(m[2])
  end
  return r
end
local function all_anew(program, times)                              -- times: so it is another one each time
  local r = {}
  for k, v in pairs(program) do r[k] = v end
  r.blocks = {}
  for name, b in pairs(program.blocks) do
    local block = {}
    for k, v in pairs(b) do block[k] = v end
    block.same = b.same .. " " .. times
    r.blocks[name] = block
  end
  return r
end

local function show(v)
  if type(v) ~= "table" or getmetatable(v) then return tostring(v) end
  local r = {}
  for i, x in ipairs(v) do r[i] = show(x) end
  return v.name and tostring(v.name) or "{" .. table.concat(r, ",") .. "}"
end
-- A run: out, what it told; chance, its state { s }; shift, so many lines came above its program. made: name -> a program, so nothing is compiled twice
local function open(H, app, made)
  local chance, r = { s = 7 }, { out = {}, shift = 0 }
  local options = { patience = H.module("patience").by_rounds(1000, 20000), calendar = function() return 1e9 end, hears = {} }
  function options.chance(a, b)                                      -- Park and Miller, as in harness.lua, but it can be set back
    chance.s = chance.s * 16807 % 2147483647
    local v = chance.s / 2147483647
    if not a then return v end
    if not b then a, b = 1, a end
    return a + math.floor(v * (b - a + 1))
  end
  r.run, r.T = H.open(app, options)
  r.chance = chance
  local function hear(name, change) options.hears[name] = function(...)
    local all = { ... }
    if change then change(all) end
    for i = 1, select("#", ...) do all[i] = show(all[i]) end
    r.out[#r.out + 1] = name .. " " .. table.concat(all, " ")
  end end
  for name in pairs(r.run.tells) do hear(name) end
  hear("bug")
  hear("problem", function(all) all[1] = tonumber(all[1]) and all[1] - r.shift end)
  -- a bell that rings already when a line comes above says where it stood when it began
  hear("rings", function(all) all[2] = 0 end)
  local load = r.run.load
  function r.run.load(run, T, name)
    if made[name] then return made[name] end
    return load(run, T, name)
  end
  return r
end
local function look(r)                                               -- what is seen now goes to what was told
  local run, out = r.run, r.out
  if run.offers.picture then
    local p = run:look("picture")
    for _, t in ipairs(p.things) do if not show(t.who):find("^zz") then
      out[#out + 1] = ("%s %.9g %.9g %.9g %s"):format(t.shape, t.x, t.y, t.width, t.text) end end
    for _, s in ipairs(p.says) do out[#out + 1] = "say " .. s.text end
    out[#out + 1] = show(p.shows)
  elseif run.offers.lines then
    for _, l in ipairs(run:look("lines")) do if not show(l):find("zzthing", 1, true) then out[#out + 1] = show(l) end end
  end
end
local function input(run, random)
  local what, events = random(1, 40), run.events
  local key = KEYS[random(1, #KEYS)]
  if what <= 7 and events.down then run:send(what % 2 == 0 and "down" or "up", key)
  elseif what == 8 and events.click then run:send("click", random(1, 800), random(1, 600))
  elseif what == 9 and events.answer then run:send("answer", tostring(random(1, 20)))
  elseif what == 10 and events.press then run:send("press", random(1, 5)) end
end

local function beside(H, app, source, made, line)                    -- gives the first thing that differs, and how many came
  local a, b = open(H, app, made), open(H, app, made)
  local random_a, random_b = H.seeded(#source + 3), H.seeded(#source + 3)
  a.run:start("alone"); b.run:start("alone")
  local times = 0
  -- What an app tells in its moment `replaced` is about the new program, like which keys it asks for. Nobody tells that to the one alone.
  -- All else that is told has to be the same
  local T = b.run.T
  local tells = T.on_replaced
  function T.on_replaced(...)
    local from = #b.out
    tells(...)
    for i = #b.out, from + 1, -1 do b.out[i] = nil end
  end
  local function replace(name, shift)
    times = times + 1
    local was, before = b.chance.s, #b.out
    local wrong = name == "breaks"
    if wrong then made.breaks = all_anew(made.broken, times) else b.shift = shift end
    local ok, at, text = b.run:replace(name)
    if wrong then
      b.chance.s = was                                               -- what it asked for is used up (KIT.md), and here it isn't about that
      if ok or at ~= line or text ~= "Nothing can be divided by 0." then
        return ("the wrong one gives: %s %s %s"):format(tostring(ok), tostring(at), tostring(text)) end
    elseif not ok then return ("it is refused: %s %s"):format(tostring(at), tostring(text)) end
    if #b.out > before then return "it says something: " .. b.out[#b.out] end
  end
  for i = 1, STEPS do
    local wrong
    if i % EVERY == 5 then wrong = replace("breaks") end
    if i % EVERY == 16 then
      if i % 2 == 0 then wrong = replace("alone", 0) else wrong = replace("more", select(2, ABOVE:gsub("\n", ""))) end
    end
    if wrong then return ("step %d: %s"):format(i, wrong), times end
    input(a.run, random_a); input(b.run, random_b)
    a.run:step(); b.run:step()
    look(a); look(b)
    for k = 1, math.max(#a.out, #b.out) do if a.out[k] ~= b.out[k] then
      return ("step %d: `%s` alone, and `%s`"):format(i, tostring(a.out[k]), tostring(b.out[k])), times end end
    a.out, b.out = {}, {}
  end
  return nil, times
end

local function count(r)                                              -- how many there are of each kind, and of shows
  local all = { shows = r.run.offers.shows and #r.run:look("shows") or 0 }
  if not r.run.offers.shows and r.run.offers.lines then for _, l in ipairs(r.run:look("lines")) do if l[1] == "line" then all.shows = all.shows + 1 end end end
  for _, t in ipairs(r.T.things) do if not t.Gone then all[t.Kind.name] = (all[t.Kind.name] or 0) + 1 end end
  return all
end
-- what is wrong with a program by itself, whatever its numbers are
local function mistakes_of(r, into)
  local other
  for _, said in ipairs(r.out) do
    local key = said:gsub("%-?%d[%d.]*", "0")
    if said:find("^bug") or said:find("^problem") and not into[key] then other = other or said end
    if said:find("^problem") then into[key] = true end
  end
  r.out = {}
  return other
end
local function anew(H, app, source, made)
  local function begin()
    local r, random = open(H, app, made), H.seeded(#source + 3)
    r.run:start("alone")
    return r, function(steps) for _ = 1, steps do input(r.run, random); r.run:step() end end
  end
  local alone, go = begin()
  local at_first, known = count(alone), {}
  go(3 * STEPS); mistakes_of(alone, known)
  for _, at in ipairs(MOMENTS) do
    local r, on = begin()
    on(at)
    -- a `when` whose key is down does its lines again, and that is right (KIT.md), so none is
    if r.run.events.up then for _, key in ipairs(KEYS) do r.run:send("up", key) end end
    r.run:step(); r.run:step()
    local before = count(r)
    made.anew = all_anew(made.alone, at)
    local ok, line, text = r.run:replace("anew")
    if not ok then return ("step %d: it is refused: %s %s"):format(at, tostring(line), tostring(text)) end
    for name, n in pairs(count(r)) do if n > math.max(before[name] or 0, at_first[name] or 0) then
      return ("step %d: %d of `%s`, and there were %d, and %d at the start"):format(at, n, name, before[name] or 0, at_first[name] or 0) end end
    on(60)
    local wrong = mistakes_of(r, known)
    if wrong then return ("after step %d: %s"):format(at, wrong) end
  end
end

-- ---------------------------------------------------------------- what was reached
local function has_gone(T, v)                                        -- is a thing in it gone?
  if T.is_thing(v) then return v.Gone end
  for _, x in pairs(T.is_named(v) and v.by or T.is_list(v) and v or {}) do if has_gone(T, x) then return true end end
end
local function reached(H, m, changes)                                -- changes: does something else change the values?
  local out, run, T, hears = {}, H.fresh(7, "games")
  function hears.print(text) out[#out + 1] = text end
  function hears.problem(line, text) out[#out + 1] = ("line %s: %s"):format(tostring(line), text) end
  local function on() for _ = 1, 60 do run:step() end end
  local function values()
    local who, r = m[3] == "cat" and T.kinds.cat.all[1] or T.main, {}
    for name in pairs(who.Kind.has) do r[name] = T.own_value(who, name) end
    return r
  end
  local function shown()
    local r = {}
    for name, v in pairs(values()) do r[name] = T.text(v) end
    return r
  end
  local function told(what) for _, text in ipairs(out) do if text == what then return true end end end
  local fine, at, why = run:start(m[2])
  if not fine then return ("it doesn't start: line %s: %s"):format(tostring(at), tostring(why)) end
  on()
  if not told("end") then return "it doesn't end by itself: " .. table.concat(out, " | ") end
  local at_first, start = table.concat(out, " | "):lower(), shown()
  local waited = 99                                                  -- the first piece in which time goes by
  for i = #m[4], 1, -1 do if m[4][i].waits then waited = i end end
  if changes then run:send("down", "a"); run:send("up", "a"); run:step(); run:step() end
  for _, source in ipairs { other_end(m[2]), m[2] } do
    local before = shown()
    out = {}
    local ok, line, text = run:replace(source)
    if not ok then return ("it is refused: %s %s"):format(tostring(line), tostring(text)) end
    on()
    if not told(source == m[2] and "end" or "END") then return "it doesn't come to its end: " .. table.concat(out, " | ") end
    local says = table.concat(out, " | "):lower()
    if says ~= at_first then return ("it tells `%s`, and `%s` at the start"):format(says, at_first) end
    local after = shown()
    for name, v in pairs(values()) do
      if has_gone(T, v) then return ("a thing in `%s` is gone"):format(name) end
      local which = tonumber(name:match("%d$"))
      local want = which > waited and START or (m[4][which][3] or {})[name:match("^%a+")] or before[name]
      if want == START then want = start[name] end
      if type(want) == "function" then want = want(before[name]) end
      if after[name] ~= want then return ("`%s` was %s, is %s and should be %s"):format(name, before[name], after[name], want) end
    end
  end
end

local function main(H)
  for _, m in ipairs(made_up(H)) do H.try("replace all: " .. m[1], function()
    local wrong = reached(H, m, false) or reached(H, m, true)
    H.check("replace all: " .. m[1], not wrong, wrong and wrong .. " in\n" .. m[2])
  end) end
  local started, came = 0, 0
  for _, p in ipairs(programs(H)) do H.try("replace all: " .. p[2], function()
    local app, source = p[1], H.source(p[2])
    local T, made = H.runtime(app), {}
    made.alone = H.make(T, source, {})
    if not made.alone then return end                                -- it has a slip: tests/known-failures.txt
    made.more, made.broken = H.make(T, ABOVE .. source .. BESIDE, {}), H.make(T, (broken(H, app, source)), {})
    started = started + 1
    local _, line = broken(H, app, source)
    local differs, times = beside(H, app, source, made, line)
    came = came + times
    H.check("replace all: beside, " .. p[2], not differs, differs)
    local wrong = anew(H, app, source, made)
    H.check("replace all: anew, " .. p[2], not wrong, wrong)
  end) end
  H.check("replace all: enough programs", started >= LEAST and came > 20 * started, ("%d programs, %d times a new one"):format(started, came))
end
return { main = main, small = small, long = "longest", programs = programs, all_anew = all_anew, open = open, look = look, input = input, broken = broken }
