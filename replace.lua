-- A new program takes over while the old one runs: what nobody changed goes on, in the middle of a wait too, and what
-- somebody reached stays. If a mistake shows in its first moment, everything is put back. Only what left Tell
-- meanwhile stays: a file that was written, a number by chance that was taken.
-- It is done in the running one and not aside: only there the values are those that it will find.
-- Takes the runtime, and of `inside` `kept`, `equal`, `still_remarked`, what own.lua gives, what runtime.lua gives at
-- its end (the clock, `safe`, `kill`, `known`, `first_lines`), and `cards` of cards.lua, once that is there.
-- Gives `take_out`, and adds T.quietly and T.replace to the runtime.
-- Keeps the kinds that are gone, behind T.kinds (`keep_kinds`), and gives many fields of `kept` another value.
--
-- Why no coroutine has to be copied: this comes between two moments, and in the trial only tasks go on that began in
-- it. The old ones stand in their waits. All else is tables: each is noted with what is in it, and filled again if need
-- be, the same table, so whoever holds it still holds it.
return function()
local unpack = table.unpack or unpack
local FAR = math.huge
local function copy(l) local r = {} for i = 1, #l do r[i] = l[i] end return r end

-- The kinds that the program doesn't have any more. T.kinds finds them too: first those that a line that goes on may
-- ask for, or that have things which may come back (cards.lua), and then all that somebody still holds in a value.
-- Gives both as a list, or an empty one before the first replacement
local function kinds_gone(T)
  local first = getmetatable(T.kinds)
  if not first then return {} end
  return { first.__index, getmetatable(first.__index).__index }
end
local WEAK = { __mode = "v" }
local function keep_kinds(kinds, held) return setmetatable(kinds, { __index = setmetatable(held, WEAK) }) end

-- ---------------------------------------------------------------- noting everything, and putting it back
-- The fields of the runtime itself that are put back. What is new and lasts goes into `kept` (runtime.lua), not here
local FIELDS = { "kinds", "order", "things", "tasks", "program", "clock", "now", "it", "main", "memories" }
-- Gives a function that puts it back. What never changes isn't looked through: what apps bring, the host's own, and the
-- programs themselves
local function note_all(T, inside)
  local kept, fields, was, list = inside.kept, {}, {}, {}
  local closed = { [T] = true, [T.vocabulary] = true, [T.maths] = true, [T.host] = true, [T.names] = true,
    [T.patience] = true, [T.nothing] = true, [T.everyone] = true }
  for _, v in pairs(T.names) do closed[v] = true end
  for _, p in ipairs(kept.programs) do closed[p.program] = true end
  local function add(t)
    if type(t) == "table" and not closed[t] and not was[t] then was[t] = {}; list[#list + 1] = t end
  end
  for _, k in ipairs(FIELDS) do fields[k] = T[k]; add(T[k]) end
  for _, all in ipairs(kinds_gone(T)) do add(all) end                -- one may come back
  add(kept)
  local i = 1
  while list[i] do                                                   -- it grows meanwhile
    local own = was[list[i]]
    for k, v in next, list[i] do own[k] = v; add(k); add(v) end
    i = i + 1
  end
  return function()
    for t, own in pairs(was) do
      for k in next, t do if own[k] == nil then rawset(t, k, nil) end end
      for k, v in pairs(own) do rawset(t, k, v) end                  -- all of it: `~=` can't tell 5 from 5.0
    end
    for _, k in ipairs(FIELDS) do T[k] = fields[k] end
  end
end

-- ---------------------------------------------------------------- what stays
-- Takes things that go out of a list, and of lists in it. A value that is one itself stays that, as after `remove`:
-- whoever compares it finds `nothing`
local function take_out(T, v, gone)
  if T.is_named(v) then
    for i = #v.order, 1, -1 do
      local k = v.order[i]
      if gone[v.by[k]] then v.by[k] = nil; table.remove(v.order, i) else take_out(T, v.by[k], gone) end
    end
  elseif T.is_list(v) then
    for i = #v, 1, -1 do if gone[v[i]] then table.remove(v, i) else take_out(T, v[i], gone) end end
  end
end
local function lists_in_host(T, inside, t, fn)                       -- fn(name): of each that this thing has there
  for _, k in ipairs(inside.kept.in_order) do if inside.in_host(t, T.settings[k]) then
    for _, kind in ipairs(T.settings[k].kinds) do if kind == "list" then fn(k) break end end
  end end
end
local function take_out_everywhere(T, inside, gone, anew)            -- but from what begins anew: see `values_of`
  for _, t in ipairs(T.things) do if not t.Gone and not anew[t] then
    lists_in_host(T, inside, t, function(k)
      local v = inside.value_of(t, k)
      take_out(T, v, gone); inside.keep(t, k, v)
    end)
    for _, v in next, t do take_out(T, v, gone) end
    for _, v in pairs(t.Since.first) do take_out(T, v, gone) end
    for _, e in pairs(t.Stays or {}) do take_out(T, e.v, gone) end
  end end
end
-- A value stays if somebody reached it, so it is another one than its first lines gave, and those lines are the same.
-- Until they are done with it, it is in `Stays` (see there in own.lua), also one that doesn't stay: the others
-- still see it. old, new: what is known of its block (T.run). had: the values its lines gave before. gone: things that
-- go with this program. A value doesn't stay if it is one of them, or has one deeper in it than straight in a list.
-- there: the things that go on
local function values_of(T, inside, t, old, new, had, gone, there)
  local settings, kind, since, before, stays = T.settings, t.Kind, t.Since, t.Stays, {}
  local first = since.first
  local function goes(x) return gone[x] end
  local function reached(k, e, v)
    if v == nil or old.gives[k] ~= new.gives[k] or gone[v] or inside.deeper(v, goes, 0) then return false end
    if v == inside.UNKNOWN then return true end                      -- a `get` that is wrong: nobody touches it
    take_out(T, v, gone); take_out(T, first[k], gone)
    if e then return e.stay end                                      -- it was asked already, and is still to be given
    -- its lines haven't come to a wait since they gave it
    if since.new[k] or settings[k] and first[k] == nil then return false end
    return first[k] == nil or not inside.equal(v, first[k])
  end
  local function one(k)
    local e, setting, begins, born = before and before[k], settings[k], new.begins[k], since.born[k]
    local v, outer = inside.value_of(t, k)
    local host = setting ~= nil and inside.in_host(t, setting)
    if e and not host then v, outer = e.v, e.outer end
    local stay = reached(k, e, v)
    if not stay then first[k] = nil end
    if v == nil then return end
    if t.Own then t.Own[k], t.Then[k] = nil, nil end
    rawset(t, k, nil)
    local start, beside                                              -- as a new thing has it
    if born then start, beside = T.copy(born.v), born.outer
    elseif setting and not setting.work_out then start = inside.start_of(setting) end
    if stay and host then
      inside.keep(t, k, v)                                           -- without what goes
      stays[k] = { host = true, given = start, stay = true, there = there }
    elseif stay and (setting or begins) then
      stays[k] = { v = v, outer = outer, given = start, beside = beside, stay = true, there = there }
    -- the new lines of a held one begin when it goes on, and up to then all others see what it had (`begin_held`). Not
    -- so what is in the host: its `set` may be what lets the thing go, and would wait for that
    elseif setting and t.HeldStill and not host then
      stays[k] = { v = v, outer = outer, given = start, beside = beside }
    elseif setting then inside.keep(t, k, start, beside)
    elseif begins then stays[k] = { v = v }
    elseif stay then rawset(t, k, v) end
  end
  for _, k in ipairs(inside.kept.in_order) do one(k) end
  for k in pairs(had) do if not settings[k] then
    if kind.has[k] then one(k) else rawset(t, k, nil); first[k] = nil end
  end end
  since.new, since.settled, t.Stays = {}, false, next(stays) ~= nil and stays
  t.Rare = t.Own ~= false or t.Stays ~= false
end

-- ---------------------------------------------------------------- which things begin anew, and which go
-- before: name -> how that kind was in the old program. anew: thing -> yes. A thing goes if there is none of its kind
-- any more, or only a line brings it now and none has. And with it, or with one that begins anew, goes what its lines
-- made
local function who_goes(T, before, anew)
  local gone, left, made = {}, {}, {}
  local function goes(t) if not gone[t] then gone[t] = true; left[#left + 1] = t end end
  for _, t in ipairs(T.things) do                                    -- a maker may be gone, and its own maker is there
    local maker = t.Since.maker
    while maker do
      local linked = made[maker]
      made[maker] = linked or {}
      table.insert(made[maker], t)
      if linked then break end
      t, maker = maker, maker.Since.maker
    end
  end
  for _, t in ipairs(T.things) do
    local kind = t.Kind
    local over = rawget(T.kinds, kind.name) == nil or kind.off and t.Card and t.Card.put
    if not t.Gone and (over or kind.brought and not before[kind.name].brought and t.Since.alone) then goes(t) end
  end
  for t in pairs(anew) do for _, x in ipairs(made[t] or {}) do goes(x) end end
  while #left > 0 do
    local t = table.remove(left)
    for _, x in ipairs(made[t] or {}) do goes(x) end
    for _, x in ipairs(T.parts_of(t)) do goes(x) end
  end
  return gone
end
-- A part that is new in the program, or that a line doesn't have to bring any more, comes to each outer thing there is
local function new_parts(T, kind)
  local outer = T.kinds[kind.outer]
  for _, t in ipairs(outer.all) do
    if not t.Gone and #(t.Parts[kind.name] or {}) == 0 then
      t.Parts[kind.name] = nil
      kind.idle = kind.idle or {}
      table.insert(kind.idle, t)
    end
  end
end

-- ---------------------------------------------------------------- the new program
-- Its kinds, each in the table it had. Gives how they were: name -> { has, brought }, and none if it is new
local function put_together(T, program)
  local before, there = {}, {}
  -- one that is gone is still known: an old line may ask for it, and one day it may come back
  for _, all in ipairs(kinds_gone(T)) do for name, kind in next, all do there[name] = kind end end
  for name, kind in next, T.kinds do there[name], before[name] = kind, { has = kind.has, brought = kind.brought } end
  T.kinds, T.order = setmetatable({}, { __index = keep_kinds(there, {}) }), {}
  T.program = program
  program.run(T, T.main)
  return before
end
-- What begins anew stops, and forgets what doesn't stay. The left edge goes on by itself (`take_over`), and all others
-- wait in `idle` of their kind until they may begin, as at a start, or somebody asks for them
local function stop(T, inside, old, before, anew, gone)
  for _, name in ipairs(T.on_anew and T.order or {}) do              -- while what an app's words do still goes on
    local kind = T.kinds[name]
    local all = before[name] and anew[kind] and kind.all or {}
    local there = copy(all)                                          -- for the app may take any of them out of the list
    for _, t in ipairs(there) do if not t.Gone then T.on_anew(t) end end
    local i = #there + 1                                             -- what it put behind them hears it too
    while all[i] do T.on_anew(all[i]); i = i + 1 end
  end
  for _, t in ipairs(T.tasks) do if anew[t.me] and not t.dead and not t.lets then inside.kill(t) end end
  local there = {}
  for _, t in ipairs(T.things) do there[t] = true end
  for _, name in ipairs(T.order) do
    local kind, was = T.kinds[name], before[name]
    if was and anew[kind] then
      for w in next, kind.words do kind.words[w] = nil end
      local idle = {}                                                -- one that gets such a part still does
      for _, t in ipairs(kind.idle or {}) do if t.Kind ~= kind then idle[#idle + 1] = t end end
      for _, t in ipairs(kind.all) do
        t.Rules, t.Never = false, {}
        if rawget(t, "Lines") then t.Lines = { kids = {} } end       -- they may still give something
        if t.HeldStill then t.HeldStill.rules = false end
        inside.cards.before_anew(t)
        values_of(T, inside, t, old.blocks[name], T.program.blocks[name], was.has, gone, there)
        inside.cards.after_anew(t)
        if t ~= T.main then idle[#idle + 1] = t end
      end
      kind.idle = idle[1] and idle or nil
    end
  end
  inside.kept.trial.stops = nil
end
-- remarked: what was remarked about the old one while it ran. Gives those that still hold
local function take_over(T, inside, program, remarked)
  local old = T.program
  local before, anew = put_together(T, program), {}                  -- anew: kinds and things
  local again = inside.still_remarked(remarked, old)
  for _, name in ipairs(T.order) do
    local kind, was = T.kinds[name], old.blocks[name]
    if before[name] and was.same ~= program.blocks[name].same then
      anew[kind] = true
      for _, t in ipairs(kind.all) do anew[t] = true end
    end
  end
  inside.kept.trial.stops = anew                                     -- until `stop` is done, for cards.lua
  local things = {}
  for t in pairs(anew) do if T.is_thing(t) then things[t] = true end end
  local gone = who_goes(T, before, things)
  for _, t in ipairs(copy(T.things)) do if gone[t] and not t.Gone then
    T.remove(t)
    if t.Card and t.Card.put then inside.cards.lose(t) end
  end end
  if next(gone) then take_out_everywhere(T, inside, gone, anew) end
  stop(T, inside, old, before, anew, gone)
  local kept = inside.kept                                           -- after `stop`, which still finds the old ones
  kept.unbegun = {}
  for i, name in ipairs(T.order) do
    local kind, was = T.kinds[name], before[name]
    local comes = not was or was.brought and not kind.brought        -- it begins by itself now
    if comes then kind.begun = #kind.all > 0 end
    if not was then for w in next, kind.words do kind.words[w] = nil end end      -- those that its old lines taught
    if comes and kind.outer and not kind.brought then new_parts(T, kind) end
    kept.unbegun[i] = kind
  end
  if anew[T.main] then kept.at_first, kept.calculates = true, false end
  for t in pairs(things) do kept.trial.fresh[t] = true end
  inside.cards.come_back()
  if anew[T.main] then inside.first_lines(T.main) end
  inside.this_moment()
  return again
end
-- A kind that is gone is kept while a line of one of these may ask for it
local function let_kinds_go(T, programs)
  local asked_for, held = {}, {}
  for _, all in ipairs(kinds_gone(T)) do for name, kind in next, all do if rawget(T.kinds, name) == nil then
    local asked = kind.lost and kind.lost[1] ~= nil
    for _, p in ipairs(programs) do asked = asked or p.program.blocks[name] ~= nil end
    (asked and asked_for or held)[name] = kind
  end end end
  getmetatable(T.kinds).__index = keep_kinds(asked_for, held)
end
-- It is taken: the old tasks go on, and only programs whose lines may still run are kept
local function settle_down(T, inside)
  local kept, used, programs = inside.kept, { [T.program] = true }, {}
  kept.trial, kept.due = nil, FAR
  for _, t in ipairs(T.tasks) do if not t.dead then kept.due = math.min(kept.due, t.wake) end end
  for _, t in ipairs(T.things) do if not t.Gone and t.Since.program then used[t.Since.program] = true end end
  for _, name in ipairs(T.order) do local from = T.kinds[name].from; if from then used[from] = true end end
  for _, p in ipairs(kept.programs) do if used[p.program] then programs[#programs + 1] = p end end
  kept.programs = programs
  let_kinds_go(T, programs)
end

return function(T, inside)
  function inside.take_out(v, gone) take_out(T, v, gone) end
  -- Does fn, and what is told meanwhile waits, and what the host would get. Only a bug goes out at once: who wrote the
  -- app wants to know. Gives the first mistake as a list, if there was one. And for a program that is taken a function
  -- that hands the host what it gets, and one that tells all the rest, first what went wrong with that
  function T.quietly(fn)
    local hear, waits, wrong, late = T.hear, {}, nil, {}
    local given = inside.stand_aside()
    function T.hear(name, ...)
      if name == "bug" then hear(name, ...)
      elseif name == "problem" then wrong = wrong or { n = select("#", ...), ... }
      else waits[#waits + 1] = { n = select("#", ...), name = name, ... } end
    end
    local ok, bad = pcall(fn)
    T.hear = hear
    local list = given()
    if not ok then error(bad, 0) end                                 -- somebody stopped it (limits.lua)
    local function hand_over()
      function T.hear(name, ...)
        if name == "bug" then hear(name, ...) else late[#late + 1] = { n = select("#", ...), name = name, ... } end
      end
      inside.hand_over(list)
      T.hear = hear
    end
    local function tell_rest()
      for _, all in ipairs { late, waits } do for _, k in ipairs(all) do hear(k.name, unpack(k, 1, k.n)) end end
    end
    return wrong, hand_over, tell_rest
  end
  -- Gives yes; or nothing and the first mistake: its line, its text, and its letters. Only between two moments, only if
  -- `T.replaces`, and both programs have `blocks` and are no sound
  function T.replace(program)
    local back, again = note_all(T, inside), nil
    local ok, wrong, hand_over, tell_rest = pcall(T.quietly, function()
      local kept = inside.kept
      local remarked = kept.remarked
      T.clock = inside.there()
      kept.trial, kept.due, kept.told, kept.told_at, kept.told_tasks = { fresh = {} }, FAR, {}, nil, {}
      kept.too_long = setmetatable({}, { __mode = "k" })             -- so lines without an end are tried again too
      kept.remarked = { places = {}, had = {}, said_no = {} }        -- they are about lines, and these are new
      kept.from, kept.rounds, kept.said = -FAR, 0, false
      kept.programs = copy(kept.programs)
      table.insert(kept.programs, inside.known(program))
      inside.safe(function() again = take_over(T, inside, program, remarked) end)
    end)
    if not ok then back(); error(wrong, 0) end
    if wrong then
      back()
      return nil, unpack(wrong, 1, wrong.n)
    end
    settle_down(T, inside)
    hand_over()
    T.hear("replaced")
    T.tell_remarks(program, again)
    if T.on_replaced then T.on_replaced() end
    tell_rest()
    return true
  end
end
end
