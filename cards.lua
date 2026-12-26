-- Copies of a thing that an app puts into a program, each with a card: first values of its own. KIT.md, "Many objects",
-- says what an app gets, and compiler/card.lua where a value of a card stands. Here is what isn't on the way of every
-- step; the rest is in runtime.lua (`put`, `until_begun`), and what happens to them when a program is replaced in
-- replace.lua.
-- Takes the runtime, and `inside`, what that hands over of its own. Adds T.card and T.cards to it.
-- `Card` of a thing, if an app says `puts`:
--   on: name -> value, all that is on it. put: did an app put the thing there? from: for `on("new")`, as a function, so
--     nobody looks through what an app hands over
--   had: the names whose line has had its turn, so that what everybody sees comes from there
--   born: the settings as they were before the card (`born_of` in runtime.lua), nothing as long as it isn't there yet
--   deep, at: how many things put each other, one in the lines of the other, and at which moment
return function(need)
local unpack = table.unpack or unpack
local letters, limits, describe = need("letters"), need("limits"), need("kit/describe")
local sources, field = need("sources"), need("field")
local near, mean, sorted, PART = letters.near, letters.mean, letters.sorted, letters.PART

return function(T, inside)
local settings = T.settings

-- ---------------------------------------------------------------- what the lines say
local function facts(kind) return T.program.blocks and T.program.blocks[kind.name] or {} end
local function rows_of(kind)
  return facts(kind).card
    or describe.wrong("a card", "nothing has one here, for no app says `app.puts` in its `setup`.")
end
local function row_of(kind, name)
  for _, x in ipairs(facts(kind).card or {}) do if x.name == name then return x end end
end
local function none(name)                                            -- no thing at the left edge is called so
  local all = {}
  for k, kind in next, T.kinds do if k ~= "Program" and not kind.outer and not kind.off then all[k] = true end end
  return ("There is no thing `%s` in this program.%s"):format(name, mean(near(name, all)))
end
-- `lamp`, or `lamp.bulb` for a part: its kind, or nil and a text. Only of the program that runs now
local function kind_called(who, name)
  if type(name) ~= "string" then describe.wrong(who, "it needs the name of a thing, as a text.") end
  if not T.kinds.Program then return nil, "There is no program yet." end
  local inner
  for part in name:gmatch("[^.]+") do inner = inner and part .. PART .. inner or part end
  local kind = rawget(T.kinds, inner or name)
  if not kind or kind.off or kind.name == "Program" then return nil, none(name) end
  return kind
end
local function a_thing(who, me)
  if not T.is_thing(me) or not me.Kind then describe.wrong(who, "it needs a thing of the program.") end
end
local function is_gone(me)
  if T.main.Gone then return "The program has ended." end
  return me.Gone and ("This `%s` isn't there any more."):format(me.Kind.shown) or nil
end

-- ---------------------------------------------------------------- the values of a card
-- What an app hands over goes into a program, so it has to be one of Tell's own values, or one of the app's
local NOT_OURS = { ["any"] = true, ["moment"] = true }
local function is_value(v)
  if type(v) == "number" then return v - v == 0 end                  -- none without an end
  if v == nil or v == T.main or NOT_OURS[T.kind_of(v)] then return false end
  for _, x in pairs(T.is_named(v) and v.by or T.is_list(v) and v or {}) do if not is_value(x) then return false end end
  return true
end
local function odd_value(v)
  if v == nil then return "left out" end
  return type(v) == "number" and "a number without an end" or "a " .. type(v) .. " of Lua"
end
local function outer_name(name) return name:match("^(.*)%.[^.]*$") end      -- `bulb` of `bulb.size`
-- What of a card is that of the part called so
local function cut_out(on, shown)
  local r = {}
  for name, v in pairs(on) do
    local part, rest = name:match("^([^.]*)%.(.*)$")
    if part == shown then r[rest] = v end
  end
  return r
end
local function kind_of_part(kind, path)                              -- of `bulb` in a lamp, if it has one
  for part in (path or ""):gmatch("[^.]+") do
    kind = kind and rawget(T.kinds, part .. PART .. kind.name)
  end
  return kind
end
-- names: those that have no line in the thing now
local function no_line(kind, names, there)
  if #names > 1 then
    return ("No line straight in `%s` gives these a value: `%s`."):format(kind.shown, table.concat(names, "`, `")) end
  local all = {}
  for k in pairs(there) do all[k] = true end
  for k, s in pairs(T.vocabulary.settings) do if not s.whole then all[k] = true end end
  return ("No line straight in `%s` gives `%s` a value.%s"):format(kind.shown, names[1], mean(near(names[1], all)))
end
-- Gives the values as they are kept. A name without a line stays on the card, as it does when a new program takes its
-- line away, and has its value when there is one: then a text comes behind it, and the list of such names. Or gives
-- nil, what is wrong with the first value that can't be on a card, and its name in a list
local function checked(who, kind, values)
  if values ~= nil and (type(values) ~= "table" or getmetatable(values)) then
    describe.wrong(who, "the values of a card are a table, like { brightness = 7 }.") end
  local there, names, r, waits = {}, {}, {}, {}
  for _, x in ipairs(rows_of(kind)) do there[x.name] = true end
  for name in pairs(values or {}) do
    if type(name) ~= "string" then
      return nil, ("The names on a card are texts, and this is %s."):format(T.what(name)), { name } end
    names[#names + 1] = name
  end
  table.sort(names)
  for _, name in ipairs(names) do
    local v, last = values[name], name:match("[^.]*$")
    local setting = settings[last]
    if setting and setting.whole then
      return nil, ("There is only one `%s`, for the whole program, so it can't be on a card."):format(last), { name }
    end
    if not there[name] and not (setting and kind_of_part(kind, outer_name(name))) then waits[#waits + 1] = name end
    if not is_value(v) then
      return nil, ("`%s` can't be %s. It needs one of Tell's values."):format(name, odd_value(v)), { name } end
    if setting then
      local ok, fitted = limits.through(pcall(T.fits, last, v))
      if not ok then return nil, type(fitted) == "table" and fitted.text or tostring(fitted), { name } end
      v = fitted
    end
    r[name] = T.copy(v)
  end
  if #waits > 0 then return r, no_line(kind, waits, there), waits end
  return r
end

-- ---------------------------------------------------------------- giving them
-- What a program has taken away isn't in a list any more (`take_out` in replace.lua)
local GONE = setmetatable({}, { __index = function(_, x) return T.is_thing(x) and x.Gone or nil end })
local function as_given(v)
  v = T.copy(v)
  inside.take_out(v, GONE)
  return v
end
local function beside(me, name)                                      -- what the outer one has, if it moves along
  if settings[name] and settings[name].moves_along and me.Outer then return me.Outer[name] end
end
-- As anybody outside gives it, also in the middle of the thing's own lines. It counts as reached
local function give(me, name, v, outer)
  local e, since = me.Stays and me.Stays[name], me.Since
  if e and e.stay and not e.host then e.v, e.outer = v, outer
  else
    if e and not e.host then me.Stays[name] = nil end
    if me.Own then me.Own[name], me.Then[name] = nil, nil end
    rawset(me, name, nil)
    inside.keep(me, name, v, outer)
  end
  if since then since.new[name], since.first[name] = nil, inside.REACHED end
end
-- In the first lines of a thing, where a value is given: is there one on the card? Then it has it now
function T.card(me, name)
  local card = me.Card
  if not card then return false end
  card.had[name] = true
  local v = card.on[name]
  if v == nil then return false end
  me[name] = as_given(v)
  return true
end
-- A setting on the card that no line gives was there before the first line, as if the app had given it in `on("new")`
local function without_line(me, name) return settings[name] and not row_of(me.Kind, name) end
-- What a thing has before its lines, for the day when they begin anew: `born` as in runtime.lua, with the card
local function born_with_card(me)
  local card, was, r = me.Card, me.Since.born, {}
  for name, e in pairs(card.born) do r[name] = e end
  for name, v in pairs(card.on) do if without_line(me, name) then
    local e = was[name]
    -- one that moves along was put there beside what the outer one had then
    r[name] = e and inside.equal(e.v, v) and e or { v = v, outer = beside(me, name) }
  end end
  me.Since.born = r
end
local function arrive(me)                                            -- after `on("new")`
  local card = me.Card
  card.born = inside.born_of(me)
  for _, name in ipairs(sorted(card.on)) do
    local v = card.on[name]
    if without_line(me, name) then
      rawset(me, name, nil)
      if inside.in_host(me, settings[name]) then inside.keep(me, name, as_given(v)) else me[name] = as_given(v) end
    end
  end
end
-- For a new thing: its card. from: the one it is a part of, if it is one
local function blank(kind, from, on)
  if not on and kind.outer and T.is_thing(from) and from.Card then on = cut_out(from.Card.on, kind.shown) end
  return { on = on or {}, had = {}, born = false, put = false }
end

local function typed_value(name, row)                                -- nothing if it is worked out, or doesn't fit
  if not row.start then return nil end
  local v = row.start(T)
  if not settings[name] then return v end
  local ok, fitted = limits.through(pcall(T.fits, name, v))
  if ok then return fitted end
end
local function other_card(old, on)
  for _, list in ipairs { old, on } do
    for name in pairs(list) do if not inside.equal(old[name], on[name]) then return true end end
  end
  return false
end
-- What is different from before is given now, but only where its line had its turn. Before that nobody has it from
-- there. All else goes as if a line had given the thing these values: so first the outer one, whose parts move along,
-- and then what a part has on its own
local function change(me, on)
  local card = me.Card
  local old, all = card.on, {}
  card.on = on
  if not card.born then return end                                   -- then there are no parts either
  for _, list in ipairs { old, on } do for name in pairs(list) do all[name] = true end end
  local function one(name, row)
    local v, outer = on[name], beside(me, name)
    if not row then
      local was = card.born[name]
      if v ~= nil then give(me, name, as_given(v), outer)
      elseif was then give(me, name, T.copy(was.v), was.outer)
      -- one that is worked out has no value of its own then
      elseif settings[name].work_out then give(me, name, nil)
      else give(me, name, inside.start_of(settings[name])) end
    elseif card.had[name] and (settings[name] or inside.has(me, name)) then
      if v == nil then v = typed_value(name, row) end
      if v ~= nil then give(me, name, as_given(v), outer) end
    end
  end
  for _, name in ipairs(sorted(all)) do
    local row = row_of(me.Kind, name)
    if (settings[name] or row) and not inside.equal(old[name], on[name]) then one(name, row) end
  end
  if me.Since then born_with_card(me) end
  for _, p in ipairs(T.parts_of(me)) do change(p, cut_out(on, p.Kind.shown)) end
end

-- ---------------------------------------------------------------- what an app gets
local function put(name, values, from)
  local kind, text = kind_called("app.put", name)
  if not kind then return nil, text end
  if T.main.Gone then return nil, is_gone(T.main) end
  if kind.outer then
    return nil, ("`%s` is a part, so it comes with the `%s` it is in."):format(name, T.kinds[kind.outer].shown) end
  if not kind.put then
    describe.wrong("app.put", ("`%s` begins by itself. `app.puts` has to say yes for it."):format(name)) end
  local on, why, names = checked("app.put", kind, values)
  if not on then return nil, why, names end
  local me = inside.new_thing()
  me.Card = blank(kind, from, on)
  me.Card.put, me.Card.from = true, function() return from end
  inside.put(me, kind)
  return me, why, names
end
local function thing(name)
  local kind, text = kind_called("app.thing", name)
  if not kind then return nil, text end
  if #kind.all == 0 then return nil, ("There is no `%s` right now."):format(name) end
  if #kind.all > 1 then return nil, ("There are %d `%s`s."):format(#kind.all, name) end
  return kind.all[1]
end
local function things(name)
  local kind, text = kind_called("app.things", name)
  if not kind then return {}, text end
  local r = {}
  for i, t in ipairs(kind.all) do r[i] = t end
  return r
end
local function now(me, name)                                         -- what it has there. A part has to be the only one
  local part, rest = name:match("^([^.]*)%.(.*)$")
  if part then
    local all = me.Parts[part .. PART .. me.Kind.name]
    if all and #all == 1 then return now(all[1], rest) end
    return nil
  end
  if me.Card and not me.Card.born then return nil end
  if not (settings[name] or inside.has(me, name)) then return nil end
  -- a `get` may be wrong, and that was told
  local ok, v = limits.through(pcall(function() return me[name] end))
  if ok then return v end
end
-- `lamp`, `lamp.bulb`, `Program` or a thing: its kind, and the thing if it is one. Or nil, nothing and a text
local function asked(who, what)
  local me, kind, text = T.is_thing(what) and what or nil, nil, nil
  if me and not me.Kind then return nil, nil, "The program hasn't begun yet." end
  if me then kind, text = me.Kind, me ~= T.main and is_gone(me) or nil
  elseif what == "Program" and T.kinds.Program then kind = T.kinds.Program
  else kind, text = kind_called(who, what) end
  if text then return nil, nil, text end
  return kind, me
end
local function card(what)
  local kind, me, text = asked("app.card", what)
  if not kind then return nil, text end
  local r = {}
  for i, x in ipairs(rows_of(kind)) do
    local line, file = sources.letters(T.program.parts or {}, x.line)
    r[i] = { name = x.name, kind = x.kind, typed = x.typed, line = line, file = file }
    local more = field.of(x, T.vocabulary, kind.name == "Program")
    r[i].from, r[i].above, r[i].to = more.from, more.above, more.to
    for k, value in ipairs(more.choices or {}) do more.choices[k] = T.names[value] end
    r[i].choices = more.choices
    if x.start then r[i].start = x.start(T) end
    if me then
      if me.Card then r[i].card = T.copy(me.Card.on[x.name]) end
      r[i].now = now(me, x.name)
    end
  end
  return r
end
local function taught(what)
  local kind, _, text = asked("app.taught", what)
  if not kind then return nil, text end
  rows_of(kind)                                                      -- for no app without `puts` they are there
  local r = {}
  for i, x in ipairs(facts(kind).taught) do
    local line, file = sources.letters(T.program.parts or {}, x.line)
    r[i] = { name = x.name, takes = { unpack(x.takes) }, line = line, file = file }
  end
  return r
end
local function change_card(me, values)
  a_thing("app.change", me)
  local kind = me.Kind
  if me == T.main then return nil, "The program itself has no card. Change its lines." end
  if is_gone(me) then return nil, is_gone(me) end
  if kind.outer then
    return nil, ("This `%s` is a part, so its values are on the card of the `%s` it is in."):format(kind.shown,
      T.kinds[kind.outer].shown) end
  local on, why, names = checked("app.change", kind, values)
  if not on then return nil, why, names end
  if other_card(me.Card.on, on) then inside.forget_told(); change(me, on) end
  return true, why, names
end
local function how_many(n) return n == 0 and "no values" or n == 1 and "one value" or n .. " values" end
-- Can it do that word with n values? If not, why. A waiting one is asked again when its thing begins (`let` in
-- runtime.lua)
local function no_such_word(me, word, n)
  local own, all = facts(me.Kind).words or {}, facts(T.kinds.Program).words or {}
  local takes = own[word] or all[word]
  if not takes then return ("`%s` knows no word `%s`.%s"):format(T.text(me), word, mean(near(word, own, all))) end
  return n ~= takes and ("`%s` takes %s, and it got %d."):format(word, how_many(takes), n) or nil
end
local function let(me, word, ...)
  a_thing("app.let", me)
  if type(word) ~= "string" then describe.wrong("app.let", "it needs the name of a word, as a text.") end
  if not T.main.Kind then return nil, "The program hasn't begun yet." end
  if is_gone(me) then return nil, is_gone(me) end
  local n = select("#", ...)
  local why = no_such_word(me, word, n)
  if why then return nil, why end
  for i = 1, n do
    local v = (select(i, ...))
    if not is_value(v) then
      return nil, ("Value %d for `%s` can't be %s. It needs one of Tell's values."):format(i, word, odd_value(v)) end
  end
  inside.let(me, function() return no_such_word(me, word, n) end, word, ...)
  return true
end
T.cards = { put = put, thing = thing, things = things, card = card, change = change_card, let = let,
  taught = taught }

-- ---------------------------------------------------------------- when a program is replaced
-- What the app put stays put, also while its lines are gone. When they are there again it begins as at a start, in the
-- table that it was, so whoever held it holds it again
local function lose(me)
  local kind = me.Kind
  kind.lost = kind.lost or {}
  table.insert(kind.lost, me)
end
local function without(list, me)
  for i = #list, 1, -1 do if list[i] == me then table.remove(list, i) end end
end
local function come_back(me)
  local kind, was = me.Kind, me.Card
  for k in next, me do rawset(me, k, nil) end
  for k, v in pairs(inside.new_thing()) do rawset(me, k, v) end
  me.Card = blank(kind, nil, was.on)
  me.Card.put, me.Card.from = true, was.from
  without(T.things, me); without(kind.idle or {}, me)
  inside.put(me, kind)
end
-- Such a one went out of the lists it was in, and stands on their cards still. If nobody changed the list since, it is
-- what the card says again. back: those that came back
local function in_lists_again(back)
  local function is(x) return back[x] end
  for _, t in ipairs(T.things) do
    local since = t.Card and not t.Gone and t.Since or {}
    for name, v in pairs(since.first and t.Card.on or {}) do
      local e = t.Stays and t.Stays[name]
      if not e and inside.deeper(v, is, 1) and since.first[name] ~= nil
        and inside.equal(inside.value_of(t, name), since.first[name]) then
        if settings[name] then inside.keep(t, name, as_given(v)) else rawset(t, name, as_given(v)) end
        since.first[name] = as_given(v)
      end
    end
  end
end
inside.cards = { blank = blank,
  -- did a program take its lines away, and may they come back?
  is_lost = function(me)
    for _, t in ipairs(me.Kind.lost or {}) do if t == me then return true end end
    return false
  end,
  arrive = arrive, lose = lose,
  -- those whose lines are there again
  come_back = function()
    local back = {}
    for _, name in ipairs(T.order) do
      local kind = T.kinds[name]
      for _, t in ipairs(not kind.off and kind.lost or {}) do back[t] = true; come_back(t) end
      if not kind.off then kind.lost = nil end
    end
    if next(back) then in_lists_again(back) end
  end,
  -- Its lines begin anew, and the old ones were done with. stays: what everybody still has from them (`values_of`)
  before_anew = function(me) if me.Card and me.Card.born then born_with_card(me) end end,
  after_anew = function(me)
    for name in pairs(me.Card and me.Card.had or {}) do
      if not (me.Stays and me.Stays[name]) then me.Card.had[name] = nil end end
  end }
end
end
