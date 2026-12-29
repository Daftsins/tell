-- Copies of a thing that an app puts into a program, each with a card: first values of its own. And what an app gives a
-- thing or the program itself once, for it was reached before (`given` of a card). KIT.md, "Many objects" and "Saving a
-- program", says what an app gets, and compiler/card.lua where such a value stands. Here is what isn't on the way of
-- every step; the rest is in runtime.lua (`put`, `until_begun`). replace.lua says when something happens to them
-- as a program is replaced, and what that is stands here (`lose`, `come_back`, `before_anew`, `after_anew`).
-- Takes the runtime, and of `inside` `put`, `let` and `forget_told` of runtime.lua, what own.lua gives, `equal`,
-- `take_out`, and `stops` of `kept.trial`: the kinds and things that are about to begin anew (replace.lua).
-- Gives `cards`, a table of what runtime.lua and replace.lua ask here, and adds T.card and T.cards to the runtime.
-- Keeps `Card` of each thing between two moments, and `lost` of a kind: its things whose lines a program took away.
-- `Card` of a thing, if an app says `puts` or `saves`, and of the program, only with `saves`:
--   on: name -> value, all that is on it. put: did an app put the thing there? from: for `on("new")`, as a function, so
--     nobody looks through what an app hands over
--   had: the names whose line has had its turn, so that what everybody sees comes from there
--   born: the settings as they were before the card (`born_of` in own.lua), nothing as long as it isn't there yet
--   deep, at: how many things put each other, one in the lines of the other, and at which moment
--   given: only with `saves`, what was reached before and is given once, by `app.give`
--     waits: name -> a value that is given when its line has its turn, in place of what is typed there and of what is
--       on the card. Then it is gone from here, and a value like any other that was reached. Of a part that isn't there
--       yet, as `bulb.size`. had: name -> the task (`Lines` of the thing) that had its line. So it is an old one when
--       those lines begin anew
return function(need)
local unpack = table.unpack or unpack
local letters, limits, describe = need("letters"), need("limits"), need("kit/describe")
local sources, field = need("sources"), need("field")
local near, mean, sorted, PART = letters.near, letters.mean, letters.sorted, letters.PART

return function(T, inside)
local settings = T.settings
local KIT = 4                                                        -- of which kit an app is that can give something

-- ---------------------------------------------------------------- what the lines say
local function facts(kind) return T.program.blocks and T.program.blocks[kind.name] or {} end
local function no_cards()
  describe.wrong("a card", "nothing has one here, for no app says `app.puts` in its `setup`.")
end
local function rows_of(kind) return facts(kind).card or no_cards() end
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
-- An app may give the program values before that has begun, so before it is of any kind
local function kind_of(me) return me.Kind or me == T.main and me.Card and T.kinds.Program end
-- kit: that of the app that asks, here and below
local function a_thing(who, me, kit)
  if T.is_thing(me) and kind_of(me) then return end
  describe.wrong(who, "it needs a thing of the program." .. (T.is_kind(me) and kit >= 4
    and (" This is every `%s` there is: go through them with `app.items`."):format(me.shown) or ""))
end
local function is_gone(me)
  if T.main.Gone then return "The program has ended." end
  return me.Gone and ("This `%s` isn't there any more."):format(me.Kind.shown) or nil
end

-- ---------------------------------------------------------------- the values of a card
-- What an app hands over goes into a program, so it has to be one of Tell's own values, or one of the app's. One of
-- another run is refused from kit 4 on: older apps may keep a time over a `start`, and it went on a card
local NOT_OURS = { ["any"] = true, ["moment"] = true }
local function is_value(v, kit)
  if type(v) == "number" then return v - v == 0 end                  -- none without an end
  if v == nil or v == T.main or NOT_OURS[T.kind_of(v)] or kit >= 4 and T.is_elsewhere(v) then return false end
  for _, x in pairs(T.is_named(v) and v.by or T.is_list(v) and v or {}) do
    if not is_value(x, kit) then return false end
  end
  return true
end
local function odd_value(v, kit)
  if v == nil then return "left out" end
  if kit >= 4 and T.is_elsewhere(v) then return "something of another run" end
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
-- The setting that a value of that name (without its part) is for such a thing, or nothing if it is a name of the
-- person's own. One that is `whole` belongs to the program. All others belong to things, so at the left edge their
-- names are free
local function setting_of(kind, name)
  local s = settings[name]
  return s and (s.whole or false) == (kind.name == "Program") and s or nil
end
-- names: those that have no line in the thing now
local function no_line(kind, names, there)
  local where = kind.name == "Program" and "at the left edge" or ("straight in `%s`"):format(kind.shown)
  if #names > 1 then
    return ("No line %s gives these a value: `%s`."):format(where, table.concat(names, "`, `")) end
  local all = {}
  for k in pairs(there) do all[k] = true end
  for k in pairs(T.vocabulary.settings) do if setting_of(kind, k) then all[k] = true end end
  return ("No line %s gives `%s` a value.%s"):format(where, names[1], mean(near(names[1], all)))
end
-- Gives the values as they are kept. A name without a line stays on the card, as it does when a new program takes its
-- line away, and has its value when there is one: then a text comes behind it, and the list of such names. Or gives
-- nil, what is wrong with the first value that can't be on a card, and its name in a list
local function checked(who, kind, values, kit)
  local once = who == "app.give"                                     -- then it is no card
  if values ~= nil and (type(values) ~= "table" or getmetatable(values)) then
    describe.wrong(who, once and "it needs a table of values, like { score = 7 }."
      or "the values of a card are a table, like { brightness = 7 }.") end
  local there, names, r, waits = {}, {}, {}, {}
  for _, x in ipairs(rows_of(kind)) do there[x.name] = true end
  for name in pairs(values or {}) do
    if type(name) ~= "string" then
      return nil, ("The names %s are texts, and this is %s."):format(once and "of values" or "on a card",
        T.what(name)), { name } end
    names[#names + 1] = name
  end
  table.sort(names)
  for _, name in ipairs(names) do
    local v, last = values[name], name:match("[^.]*$")
    local setting = setting_of(kind, last)
    if not setting and settings[last] and settings[last].whole then
      return nil, ("There is only one `%s`, for the whole program, so it can't be %s."):format(last,
        once and "given to a thing" or "on a card"), { name }
    end
    if not there[name] and not (setting and kind_of_part(kind, outer_name(name))) then waits[#waits + 1] = name end
    if not is_value(v, kit) then
      return nil, ("`%s` can't be %s. It needs one of Tell's values."):format(name, odd_value(v, kit)), { name } end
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
  if since then since.new[name], since.first[name] = nil, inside.UNKNOWN end
end
-- In the first lines of a thing or of the left edge, where a value is given: is there one that was given before, or on
-- the card? Then it has it now. Both: the first of them, for it was reached later than what the card says. That stays
-- there for the next time. later: this line takes time, so its turn isn't over, and it asks once more
function T.card(me, name, later)
  local card = me.Card
  if not card then return false end
  local given, v = card.given, nil
  if given then
    v = given.waits[name]
    if v ~= nil or not later then given.had[name] = me.Lines end
  end
  card.had[name] = true
  if v ~= nil then
    given.waits[name] = nil
    me[name] = as_given(v)                                           -- for its own first lines
    give(me, name, as_given(v), beside(me, name))                    -- and as reached
    return true
  end
  v = card.on[name]
  if v == nil then return false end
  me[name] = as_given(v)
  return true
end
local function had_turn(me, name)
  local had = me.Card.given.had[name]
  return had ~= nil and had == me.Lines
end
-- What waited for these parts of a thing, for they are there by now
local function hand_on(me, parts)
  local waits, done = me.Card.given.waits, {}
  for _, p in ipairs(parts) do for name, v in pairs(cut_out(waits, p.Kind.shown)) do
    p.Card.given.waits[name] = v
    done[#done + 1] = p.Kind.shown .. "." .. name
  end end
  for _, name in ipairs(done) do waits[name] = nil end
end
-- An app hears that lines go or begin anew (`stop` in replace.lua): is it so for this one? Then none of its new lines
-- has had its turn, and all that is given waits until they begin
local function about_to_begin(me)
  local trial = inside.kept.trial
  return trial and trial.stops and trial.stops[kind_of(me)] or false
end
-- What needn't wait for its line: that had its turn, or it is a setting without one. The outer thing first, for its
-- parts move along. begins: its lines come right behind this
local function give_now(me, begins)
  if not me.Card.born then return end                                -- it is still to come, and then this comes again
  local waits, kind, lines = me.Card.given.waits, kind_of(me), rawget(me, "Lines")
  for _, name in ipairs(about_to_begin(me) and {} or sorted(waits)) do
    if had_turn(me, name) or setting_of(kind, name) and not row_of(kind, name) then
      local v = waits[name]
      waits[name] = nil
      -- lines that are still to come find it there, as at a start, and not what they would begin with (`Stays`)
      if me.Stays and (begins or lines and not lines.co) then me.Stays[name] = nil end
      give(me, name, as_given(v), beside(me, name))
    end
  end
  hand_on(me, T.parts_of(me))
  for _, p in ipairs(T.parts_of(me)) do give_now(p) end
end
-- A setting on the card that no line gives was there before the first line, as if the app had given it in `on("new")`
local function without_line(me, name) return settings[name] and not row_of(me.Kind, name) end
-- What a thing has before its lines, for the day when they begin anew: `born` as in own.lua, with the card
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
  local outer = kind.outer and T.is_thing(from) and from.Card
  if not on and outer then on = cut_out(outer.on, kind.shown) end
  return { on = on or {}, had = {}, born = false, put = false,
    given = T.vocabulary.saves and { waits = {}, had = {} } or nil }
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
local function put(kit, name, values, from)
  local kind, text = kind_called("app.put", name)
  if not kind then return nil, text end
  if T.main.Gone then return nil, is_gone(T.main) end
  if kind.outer then
    return nil, ("`%s` is a part, so it comes with the `%s` it is in."):format(name, T.kinds[kind.outer].shown) end
  if not kind.put then
    describe.wrong("app.put", ("`%s` begins by itself. `app.puts` has to say yes for it."):format(name)) end
  local on, why, names = checked("app.put", kind, values, kit)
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
-- What `lamp` is in a line where it stands for each lamp there is, and how such a value is called. All bulbs of one
-- lamp are no name: nobody can say which lamp
local function called(name)
  if name == "everyone" then return T.everyone end
  return kind_called("app.called", name)
end
local function name_of(v)
  if v == T.everyone then return "everyone" end
  if not T.is_kind(v) or T.kinds[v.name] ~= v then return nil end
  local path = {}
  for part in v.name:gsub(PART, "."):gmatch("[^.]+") do table.insert(path, 1, part) end
  return table.concat(path, ".")
end
-- With `saves` a row has no `now` before its line had its turn. That line will give it the typed value, whatever it is
-- until then, and so it does after loading
local function before_its_line(me, name)
  local given, e = me.Card and me.Card.given, me.Stays and me.Stays[name]
  return given and (given.waits[name] ~= nil or not (had_turn(me, name) or e and e.stay)) or false
end
-- `bulb.size` of a lamp: that part of it and `size`, if it is the only one. All else: the thing itself. Or nothing, and
-- yes if such a part never came so far
local function whose(me, name)
  local part, rest = name:match("^([^.]*)%.(.*)$")
  if not part then return me, name end
  local all = me.Parts and me.Parts[part .. PART .. kind_of(me).name]
  if all and #all == 1 then return whose(all[1], rest) end
  return nil, all == nil
end
local function now(me, name)                                         -- what it has there. A part has to be the only one
  me, name = whose(me, name)
  if not me or me.Card and not me.Card.born or before_its_line(me, name) then return nil end
  if not (settings[name] or inside.has(me, name)) then return nil end
  -- a `get` may be wrong, and that was told
  local ok, v = limits.through(pcall(function() return me[name] end))
  if ok then return v end
end
-- What its line will give in place of the typed one, as long as that hasn't had its turn: what was given, or else what
-- is on the card. A part may not be there yet. has: is there a value already?
local function waiting(me, name, has)
  local part, own = whose(me, name)
  local v = me.Card.given.waits[name]
  if v == nil and part then v = part.Card.given.waits[own] end
  if v == nil and not has and (part or own) then v = me.Card.on[name] end      -- of several nobody knows which
  return v
end
-- Gone, or about to go: while an app hears `gone` or `anew` of others, the program that takes over is there already
local function goes(me)
  local blocks, kind = T.program.blocks, kind_of(me)
  return is_gone(me) or blocks and not blocks[kind.name]
    and ("This `%s` goes too, for the program has none any more."):format(kind.shown) or nil
end
-- `lamp`, `lamp.bulb`, `Program` or a thing: its kind, and the thing if it is one. Or nil, nothing and a text
local function asked(who, what)
  local me, kind, text = T.is_thing(what) and what or nil, nil, nil
  if me and not kind_of(me) then return nil, nil, "The program hasn't begun yet." end
  if me then kind, text = kind_of(me), me ~= T.main and goes(me) or nil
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
      if me.Card and me ~= T.main then r[i].card = T.copy(me.Card.on[x.name]) end
      r[i].now = now(me, x.name)
      if me.Card and me.Card.given then r[i].waits = T.copy(waiting(me, x.name, r[i].now ~= nil)) end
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
-- What a part has is on the card of the thing it is in, so it goes there too
local function no_part(kind, says)
  return kind.outer and ("This `%s` is a part, so its values %s the `%s` it is in."):format(kind.shown, says,
    T.kinds[kind.outer].shown) or nil
end
-- What isn't named stays as it is, for this is no card: these values were reached
local function give_once(me, values)
  if not T.vocabulary.saves then
    describe.wrong("app.give", "only an app that says `saves = true` gives values that were reached before.") end
  a_thing("app.give", me, KIT)
  local kind = kind_of(me)
  local why_not = goes(me) or no_part(kind, "are given to")
  if why_not then return nil, why_not end
  local new, why, names = checked("app.give", kind, values, KIT)
  if not new then return nil, why, names end
  local other = false                                                -- than it has, or than what waits for its line
  for name, v in pairs(new) do
    local was = now(me, name)
    if was == nil then was = waiting(me, name, true) end
    other = other or was == nil or not inside.equal(was, v)
  end
  if other then inside.forget_told() end
  for name, v in pairs(new) do me.Card.given.waits[name] = v end
  give_now(me)
  return true, why, names
end
local function change_card(kit, me, values)
  if me ~= nil and me == T.main and (kind_of(me) or kit >= 4) then
    return nil, "The program itself has no card. Change its lines"
      .. (kit >= 4 and ", or give it values with `app.give`." or ".") end
  a_thing("app.change", me, kit)
  local kind = me.Kind
  local why_not = goes(me) or no_part(kind, "are on the card of")
  if why_not then return nil, why_not end
  if not T.vocabulary.puts then no_cards() end
  local on, why, names = checked("app.change", kind, values, kit)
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
local function let(kit, me, word, ...)
  a_thing("app.let", me, kit)
  if type(word) ~= "string" then describe.wrong("app.let", "it needs the name of a word, as a text.") end
  if not T.main.Kind then return nil, "The program hasn't begun yet." end
  if is_gone(me) then return nil, is_gone(me) end
  local n = select("#", ...)
  local why = no_such_word(me, word, n)
  if why then return nil, why end
  if me.HeldStill then
    return nil, ("%s is held still, so it doesn't do `%s`."):format(inside.held.called(me), word) end
  for i = 1, n do
    local v = (select(i, ...))
    if not is_value(v, kit) then
      return nil, ("Value %d for `%s` can't be %s. It needs one of Tell's values.")
        :format(i, word, odd_value(v, kit)) end
  end
  inside.let(me, function() return no_such_word(me, word, n) end, word, ...)
  return true
end
-- put, change and let take the kit of the app first
T.cards = { put = put, thing = thing, things = things, card = card, change = change_card, let = let,
  taught = taught, give = give_once, called = called, name = name_of }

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
  local kind, was, by_itself, stood = me.Kind, me.Card, me.HeldItself, me.HeldFor
  local still = me.HeldStill and { since = inside.there(), rules = false }
  for k in next, me do rawset(me, k, nil) end
  for k, v in pairs(inside.new_thing()) do rawset(me, k, v) end
  me.HeldItself, me.HeldStill, me.HeldFor = by_itself, still, stood  -- held.lua
  me.Card = blank(kind, nil, was.on)
  me.Card.put, me.Card.from = true, was.from
  if was.given then me.Card.given.waits = was.given.waits end        -- its lines never came, so it still waits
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
  is_gone = is_gone, need_thing = function(who, me) a_thing(who, me, KIT) end,
  arrive = arrive, lose = lose,
  -- It is there, or its lines begin, for the first time or anew: what needn't wait for a line is given
  begins = function(me)
    if not me.Card.given then return end
    if me.Outer then hand_on(me.Outer, { me }) end
    give_now(me, true)
  end,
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
