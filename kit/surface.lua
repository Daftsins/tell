-- `app`: all that an app can use, and nothing of the runtime behind it. Asking it for something it hasn't got is told,
-- with the name that was meant. A thing, a list and a time go through as they are.
-- Takes the runtime, and `add`, which kit.lua hands over: add.word(d) and the others that take a description, add.on,
-- add.tell, add.look, add.call and add.puts.
return function(need)
local describe, version, sources = need("kit/describe"), need("version"), need("sources")
local letters = need("letters")

return function(T)

local function time(n, unit)                                         -- `time(2, "s")`, or `time { s = 2 }`: its amounts
  if type(n) ~= "table" then return T.time(n, unit) end
  local all = T.time(0, "s")
  for name, amount in pairs(n) do all = T.math(all, "+", T.time(amount, name)) end
  return all
end
-- something that goes on for a while: fn gets how far along it is, from 0 to 1
local function during(length, fn)
  local from = T.moment()
  local till = T.later(from, length)
  while T.now < till.at do fn(math.max(0, (T.now - from.at) / (till.at - from.at))); T.frame() end
  fn(1); T.set_moment(till)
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
-- many-th of a value with `many`. An empty one ends before it begins. A new table each time: the app may change it
local function place(name, which)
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
  if not text then return nil end
  local line, file, from, to = sources.letters(T.program.parts or {}, typed.line, text[1], text[2])
  return { line = line, file = file, from = from, to = to }
end

local USES = {
  kind = T.kind_of, text = T.text, what = T.what, same = T.same, copy = T.copy, list = T.list, named = T.named,
  nothing = T.nothing, time = time, seconds = T.seconds, of = T.part, items = T.items,
  version = version,                                                 -- which Tell this is: version.lua
  plus = T.plus,                                                     -- as `+` does it: what is meant as 0 is 0
  maths = T.maths,                                                   -- the sums of maths.lua, and chance
  place = place,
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
  taught = T.cards.taught,
  -- When something is due, as a value to hand on: `app.later(app.moment(), length)`. It adds up exactly, however often;
  -- seconds don't. `app.seconds` gives those, to look at. now, step: in seconds too, to look at and for `deltatime`
  moment = T.moment, later = T.later, wait_until = T.wait_until,
  passed = function(moment) return moment.at <= T.now end,           -- is it over, in what is shown now?
  -- A table for what words change. If a program that replaces another isn't taken, all in it is again as it was
  memory = function()
    local m = {}
    T.memories[#T.memories + 1] = m
    return m
  end,
  layer = T.layer,                                                   -- what lines under a word like `loop` are about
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

local OF_3 = letters.set "place memory put thing card change let taught"
-- name: the app. file(path): another file of its folder. kit: the one it says
return function(name, add, file, kit)
  local app = { host = host, file = file }
  for _, all in ipairs { USES, add } do for k, v in pairs(all) do app[k] = v end end
  local function came_with_3(what) describe.came_with(name, ("`app.%s`"):format(what), 3) end
  if kit < 3 then app.things = function(of)
    if of ~= nil then came_with_3("things(name)") end
    return things()
  end end
  return setmetatable({}, { __index = function(_, k)
    if kit < 3 and OF_3[k] then came_with_3(k) end
    if app[k] == nil then describe.none(name, "part of `app` called", tostring(k), app) end
    return app[k]
  end, __newindex = function(_, k)
    describe.wrong(name, ("`app.%s` can't be given a value. Keep it in a `local`."):format(tostring(k)))
  end })
end
end
end
