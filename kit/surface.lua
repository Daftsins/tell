-- `app`: all that an app can use, and nothing of the runtime behind it. Asking it for something it hasn't got is told,
-- with the name that was meant. A thing, a list and a time go through as they are.
-- Takes the runtime, and `add`, which kit.lua hands over: add.word(d) and the others that take a description, add.on,
-- add.tell, add.look, add.call and add.puts.
return function(need)
local describe, version, sources = need("kit/describe"), need("version"), need("sources")
local moment = need("moment")

return function(T)

local function time(n, unit)                                         -- `time(2, "s")`, or `time { s = 2 }`: its amounts
  if type(n) ~= "table" then return T.time(n, unit) end
  local all = T.time(0, "s")
  for name, amount in pairs(n) do all = T.math(all, "+", T.time(amount, name)) end
  return all
end
-- something that goes on for a while: fn gets how far along it is, from 0 to 1
local function during(length, fn)
  if T.goes_along(length) then                                       -- its end may be another one meanwhile
    local w = T.begin_along(length)
    while T.now < w.till do fn(math.max(0, moment.far(w, T.now, w.till))); T.frame() end
    fn(1); T.end_along(w)
    return
  end
  local way = T.begin_way(length)
  while T.now < way.till do fn(math.max(0, (T.now - way.from) / (way.till - way.from))); T.frame() end
  fn(1); T.end_way(way)
end
-- before a word waits for something: gives a function that says whether anybody still waits for it
local function waiting()
  T.has_time()
  local task = T.task()
  return function() return not task.dead end
end
local function things(name)                                          -- all that are there, without the program itself
  if name ~= nil then return T.cards.things(name) end
  local r = {}
  for _, t in ipairs(T.things) do if t ~= T.main and not t.Gone then r[#r + 1] = t end end
  return r
end
-- did its own lines, or somebody else, give it a value of its own? Else it has what every thing begins with
local function given(t, name)
  local own, setting = T.own_value(t, name), T.settings[name]
  return t.Kind.has[name] == true or own ~= nil and not (setting and T.is_start(own, setting))
end

-- Where the text stands that `run` got for its value `name`, or nothing if none was typed right there. which: the how
-- many-th of a value with `many`. An empty one ends before it begins. A new table each time: the app may change it.
-- noted: for an app of kit 4, so `place_now` finds it again. What it goes by stands behind the table, in its metatable:
-- `text`, the letters as the program has them in `places` (`T.run` in runtime.lua), a table that is there only once,
-- and `blocks` of that program
local function place_of(line, text, noted)
  local own, file, from, to = sources.letters(T.program.parts or {}, line, text[1], text[2])
  local r = { line = own, file = file, from = from, to = to }
  return noted and setmetatable(r, { text = text, blocks = T.program.blocks or {} }) or r
end
local function place(name, which, noted)
  local typed, w = T.typed()
  if typed == nil or not w then return nil end                       -- no word of an app is done here
  local names, at = {}, nil
  for i, t in ipairs(w.takes) do
    names[t.name] = true
    which = which or 1
    if t.name == name and which >= 1 and (t.many or which == 1) then at = i + which - 1 end
  end
  if not names[name] then
    describe.none(("%s, word `%s`, `app.place`"):format(w.app, w.name), "value", tostring(name), names) end
  local text = typed and at and typed[at]
  return text and place_of(typed.line, text, noted) or nil
end
-- name of the block, which of its places, which value
local function found(blocks, text)
  for name, b in pairs(blocks) do for i, p in ipairs(b.places or {}) do for which, x in pairs(p) do
    if x == text then return name, i, which end
  end end end
end
-- The same text in the program that runs now, or nothing if the lines of its block are others, or gone. If they mean
-- the same (`same`), they have the same calls in the same order, so it is the one with that number. Never by how it
-- reads or by its line: both may be there twice
local function place_now(app, p)
  local was = getmetatable(p)
  if type(was) ~= "table" or not (was.text and was.blocks) then
    describe.wrong(app, "`app.place` takes the name of a value, or a place that it gave. This table is none: "
      .. "keep the one it gave, not a copy.") end
  local name, i, which = found(was.blocks, was.text)
  local old, now = was.blocks[name], T.program and T.program.blocks and T.program.blocks[name]
  if not (old and now) or old.same ~= now.same then return nil end
  local there = now.places[i]
  return there and there[which] and place_of(there.line, there[which], true) or nil
end

local USES = {
  kind = T.kind_of, text = T.text, what = T.what, same = T.same, copy = T.copy, list = T.list, named = T.named,
  nothing = T.nothing, time = time, seconds = T.seconds, of = T.part, items = T.items,
  version = version,                                                 -- which Tell this is: version.lua
  plus = T.plus,                                                     -- as `+` does it: what is meant as 0 is 0
  maths = T.maths,                                                   -- the sums of maths.lua, and chance
  fail = T.fail, fail_with = T.fail_with,                            -- in Tell's voice, and in the person's own words
  wait = T.wait, frame = T.frame, during = during, waiting = waiting,
  now = function() return T.now / T.SECOND end, step = function() return T.TICK / T.SECOND end,
  things = things, program = function() return T.main end, outer = function(t) return t.Outer or nil end,
  parts = T.parts_of, gone = function(t) return t.Gone end, given = given,
  -- a value for that setting: gives it back, or tells the person that it doesn't fit. Tell checks what a thing is
  -- given. The program itself may give such a name any value, so an app that reads it there asks this
  fits = T.fits,
  has_parts = function(t) return #t.Kind.parts > 0 end,              -- do its own lines bring any? Gone ones count too
  new = T.new, remove = T.remove, peek = T.peek,
  -- many of a thing, each with a card (cards.lua). `puts` is in kit.lua, for it belongs to one app
  put = T.cards.put, thing = T.cards.thing, card = T.cards.card, change = T.cards.change, let = T.cards.let,
  taught = T.cards.taught, give = T.cards.give,                      -- give: once, what was reached before
  called = T.cards.called, name = T.cards.name,                      -- `lamp` as a value: all there are
  hold = T.held.hold, let_go = T.held.let_go, held = T.held.held,      -- its clock stands still (held.lua)
  -- When something is due, as a value to hand on: `app.later(app.moment(), length)`. It adds up exactly, however often;
  -- seconds don't. `app.seconds` gives those, to look at. now, step: in seconds too, to look at and for `deltatime`
  moment = T.moment, later = T.later, wait_until = T.wait_until,
  passed = function(moment) return T.at_of(moment) <= T.now end,     -- is it over, in what is shown now?
  -- A table for what words change. If a program that replaces another isn't taken, all in it is again as it was
  memory = function()
    local m = {}
    T.memories[#T.memories + 1] = m
    return m
  end,
  layer = T.layer,                                                   -- what lines under a word like `loop` are about.
                                                                     -- It goes by the kit too, see below
  -- is this word of an app in the program that runs? One that was built ahead may not know, then it says no
  uses = function(word) return T.program ~= nil and T.program.words ~= nil and T.program.words[word] == true end,
  -- What the program became if it is a sound, or nothing: `lua`, the text that plays it, and `knobs` (steps.lua in
  -- compiler/sound/ says what is in it). Nothing of such a program is done by the runtime
  sound = function() return T.program and T.program.sound or nil end,
  again = function() T.hear("again") end,                            -- whoever runs the program may begin it again
}

-- What whoever runs Tell brings for all apps, and an app only reads. `files` may be missing.
local BROUGHT = { files = true, calendar = true }                    -- calendar(): the seconds since 1970
local host = setmetatable({}, { __index = function(_, k)
  if not BROUGHT[k] then describe.none("app.host", "part", tostring(k), BROUGHT) end
  return T.host[k]
end, __newindex = function(_, k)
  describe.wrong("app.host", ("`%s` can't be given a value: whoever runs Tell brings it."):format(tostring(k)))
end })

-- what came later than the first kit -> the kit it came with
local SINCE = { place = 3, memory = 3, put = 3, thing = 3, card = 3, change = 3, let = 3, taught = 3,
  hold = 4, let_go = 4, held = 4, give = 4, called = 4, name = 4 }
-- These go by the kit of the app, and take it first (cards.lua): what is refused only from kit 4 on
local BY_KIT = { "put", "change", "let" }
-- Those that take a thing first. In kit 4 a layer (`app.layer`) stands for its thing there
local OF_A_THING = { "items", "outer", "parts", "gone", "given", "has_parts", "remove", "card", "change", "let",
  "give", "hold", "let_go", "held" }
-- name: the app. file(path): another file of its folder. kit: the one it says
return function(name, add, file, kit)
  local all, app = { host = host, file = file }, {}                  -- all there is, and what an app of its kit may use
  function all.place(value, which)                                   -- value: its name, or a place that was noted
    if type(value) ~= "table" then return place(value, which, kit >= 4) end
    if kit < 4 then describe.came_with(name, "`app.place` with a place that it gave", 4) end
    return place_now(name, value)
  end
  for _, more in ipairs { USES, add } do for k, v in pairs(more) do all[k] = v end end
  for k, v in pairs(all) do if kit >= (SINCE[k] or 1) then app[k] = v end end
  local function came_with(what, since) describe.came_with(name, ("`app.%s`"):format(what), since) end
  for _, k in ipairs(BY_KIT) do
    local fn = app[k]
    app[k] = fn and function(...) return fn(kit, ...) end
  end
  function app.layer(me, every) return T.layer(me, every, kit >= 4) end
  if kit >= 4 then
    local gone = app.gone
    function app.gone(t) return T.is_elsewhere(t) or gone(t) end     -- a thing of another run
    function app.remove(t)
      if t ~= nil and t == T.main then return nil, "The program itself can't be taken away, only a thing in it." end
      return T.remove(t)
    end
    for _, k in ipairs(OF_A_THING) do
      local fn = app[k]
      app[k] = function(me, ...) return fn(T.thing_of(me), ...) end
    end
  end
  if kit < 3 then app.things = function(of)
    if of ~= nil then came_with("things(name)", 3) end
    return things()
  end end
  return setmetatable({}, { __index = function(_, k)
    if app[k] == nil then
      if SINCE[k] then came_with(k, SINCE[k]) end
      describe.none(name, "part of `app` called", tostring(k), all)
    end
    return app[k]
  end, __newindex = function(_, k)
    describe.wrong(name, ("`app.%s` can't be given a value. Keep it in a `local`."):format(tostring(k)))
  end })
end
end
end
