-- The check of what a word gets, before the function of its app runs. Each is put together once, when the app loads, so
-- a call only does what is needed: a word that takes nothing or one value of any kind has no check at all.
-- Here is also every message about such a value, all from the description. The person's value is wrong: `T.fail`, on
-- their line. The app is wrong: `T.broken`, and who wrote the app gets the rest.
-- Takes the runtime. Gives `word` and `setting`, which take what describe.lua gave back.
return function(need)
local letters, describe, through = need("letters"), need("kit/describe"), need("limits").through
local lower, near, mean, KINDS, has = letters.lower, letters.near, letters.mean, describe.KINDS, describe.has
local unpack, slack = table.unpack or unpack, need("maths").slack

return function(T)
local what, text, kind_of, meant, floor = T.what, T.text, T.kind_of, T.meant, math.floor

-- ---------------------------------------------------------------- is it of that kind?
-- What `T.kind_of` calls a value that may stand for one of these. All others are called as they are here
local CALLED = { ["list"] = { "list", "nothing" },                   -- a list with nothing in it is `nothing`
  ["new thing"] = { "thing" }, ["file"] = { "text" }, ["taught word"] = { "text" } }
-- a value of any kind may stand for these
local WHATEVER = { ["shown"] = true, ["any"] = true, ["name"] = true, ["live"] = true }
local TEXTS = { "text", "file" }                                     -- where a number counts as its text
local function of_app(v) return type(v) == "table" and getmetatable(v) == nil end
-- a name of the app stands for its own name, `down`, whoever brought that one, and a number for how it is written
local function name_of(v)
  if type(v) == "string" then return lower(v) end
  return type(v) == "number" and text(v) or of_app(v) and v.name or nil
end
local function name_test(t)                                          -- t: with its `choices` and `signs`, if any
  local choices = t.choices and letters.set(table.concat(t.choices, " "))
  return function(v)
    local name = name_of(v)
    if name == nil or not choices or choices[name] then return name ~= nil end
    return t.signs == true and name ~= "" and letters.character(name, 1) == name
  end
end
-- One way a value may be right: { as, is, right, odd, turn }. as: how it may be called (missing: in any way). is: what
-- it has to be besides. right: does it go that far? Gives the value to go on with, or nil. odd: gives the first item
-- that has no place in such a list, or nil and the list to go on with. turn: gives what `run` gets for it. All but `as`
-- are missing where there is nothing to do.
local function way_of(kind, t)
  if kind == "name" then return { is = name_test(t) } elseif WHATEVER[kind] then return {} end
  local r = { as = {} }
  for _, called in ipairs(CALLED[kind] or { kind }) do r.as[called] = true end
  -- `bring it` gives a thing, where the name of one is wanted: so it is taken for one, and told
  if kind == "new thing" then r.right = function(v) return T.is_kind(v) and v or nil end end
  return r
end
local function fits(way, v) return (not way.as or way.as[kind_of(v)] or false) and (not way.is or way.is(v)) end
local function goes(way, v)                                           -- is it right? And the value to go on with
  if not fits(way, v) then return false end
  if not way.right then return true, v end
  local r = way.right(v)
  return r ~= nil, r
end
-- How a value is called -> the ways that may be right for it, in their order. Each is worked out once, when the first
-- such value comes, so nothing is asked that is sure by then. as_it_is: the first way takes it, and there is nothing to
-- do.
local function by_kind(ways)
  return setmetatable({}, { __index = function(all, called)
    local r = {}
    for _, way in ipairs(ways) do if not way.as or way.as[called] then r[#r + 1] = way end end
    local a = r[1]
    r.as_it_is = a ~= nil and not (a.is or a.right or a.odd or a.turn)
    all[called] = r
    return r
  end })
end
-- is a value one of these kinds?
local function any_of(kinds)
  local ways = {}
  for i, k in ipairs(kinds) do ways[i] = way_of(k, {}) end
  local all = by_kind(ways)
  return function(v)
    local there = all[kind_of(v)]
    if there.as_it_is then return true end
    for i = 1, #there do if goes(there[i], v) then return true end end
    return false
  end
end

-- ---------------------------------------------------------------- the words for it
local function limits(t)                                             -- "from 0 to 9", "above 0"
  if t.above then return " above " .. text(t.above) .. (t.to and " and up to " .. text(t.to) or "") end
  if t.from and t.to then return (" from %s to %s"):format(text(t.from), text(t.to)) end
  return t.from and " from " .. text(t.from) .. " up" or t.to and " up to " .. text(t.to) or ""
end
local function one_or_more(list, joint)
  if #list < 2 then return list[1] end
  return table.concat(list, ", ", 1, #list - 1) .. " " .. joint .. " " .. list[#list]
end
-- "a whole number from 0 to 9", "a text or a list", "a list of numbers". many: "whole numbers from 0 to 9"
local phrase
function phrase(t, kinds, many)
  local r, on = {}, many and 2 or 1
  for _, k in ipairs(kinds) do
    local said = KINDS[k] and KINDS[k][on] or many and k .. "s" or "a " .. k
    if k == "list" and t.of then said = "a list of " .. phrase(t, t.of, true)
    elseif k == "number" then said = (t.whole and (many and "whole " or "a whole ") or many and "" or "a ")
      .. (many and "numbers" or "number") .. limits(t)
    elseif k == "time" then said = said .. limits(t)
    elseif k == "name" and t.choices then
      local all = {}
      for i, c in ipairs(t.choices) do all[i] = "`" .. c .. "`" end
      if t.signs then all[#all + 1] = "any letter, digit or sign" end
      said = one_or_more(all, "or")
    end
    -- who may give a list may give one with names, and to a person both are lists
    if not (k == "named" and has(kinds, "list")) then r[#r + 1] = said end
  end
  return one_or_more(r, "or")
end
local function wants(t) return phrase(t, t.kinds, false) end
local function example_of(w)                                         -- "For example: rounded 2.7, or: rounded 2.7 down"
  return #w.examples > 0 and "For example: " .. table.concat(w.examples, ", or: ") or nil
end
local function with_example(w, text)                                 -- what comes from outside has none
  local example = example_of(w)
  return example and text .. " " .. example or text
end

-- ---------------------------------------------------------------- one value
-- How far it may go: nothing if there is no end to it. Else a function that gives the value, or nil if it goes too far.
-- What differs from a limit only in its last digits is that limit (maths.lua), and whoever reads it gets the limit
-- itself: twenty times 0.05 is a bit more than 1.
local function inside(t)
  if not (t.from or t.above or t.to or t.whole) then return nil end
  local function size(v) return type(v) == "table" and T.seconds(v) or v end
  local from, to = t.from and size(t.from) or -math.huge, t.to and size(t.to) or math.huge
  local above, whole = t.above and size(t.above), t.whole
  -- further from `above` than this, nothing is level with it. Twice: the slack of the number itself is a bit more
  local near_it = above and above + 2 * slack(math.abs(above))
  return function(v)
    local n, maths = size(v), T.maths
    if n >= from and n <= to and (not above or n > above) and (not whole or n == floor(n)) then
      if above and n <= near_it and maths.level(n, above) then return nil end
      return v
    end
    if t.from and maths.level(n, from) and (not whole or from == floor(from)) then return t.from end
    if t.to and maths.level(n, to) and (not whole or to == floor(to)) then return t.to end
  end
end
-- `sum bag`: is each one in it right? Gives the first that isn't, or nil and the list to go on with. One of its own if
-- an item is another number now: the list of the person stays
local function odd_one(t)
  local is, far = any_of(t.of), inside(t)
  return function(v)
    local own = v
    for i, x in ipairs(T.items(v)) do
      local new = x
      local number = type(x) == "number"
      if number then new = meant(x) end                              -- as a single one: see `meant`
      if far and (number or T.is_time(x)) then new = far(new) end
      if new == nil or not is(x) then return x end
      if new ~= x then
        if own == v then own = T.copy(v) end
        if T.is_named(own) then own.by[own.order[i]] = new else own[i] = new end
      end
    end
    return nil, own
  end
end
local function refuse(w, t, v)
  if #t.kinds == 1 and t.kinds[1] == "number" and not inside(t) then
    T.fail(with_example(w, ("This needs a number, and it is %s."):format(what(v)))) end
  if has(t.kinds, "name") and t.choices and type(v) == "string" then
    local all = {}; for _, c in ipairs(t.choices) do all[c] = true end
    T.fail(("There is no %s called `%s`.%s"):format(w.name, v, mean(near(lower(v), all)))) end
  T.fail(with_example(w, ("`%s` needs %s, and this is %s."):format(w.name, wants(t), what(v))))
end
-- `check` of a value `t` looks at a text. Gives what is wrong, for the person, and the first and last wrong letter in
-- the text if there are any; or nothing. Asked before the program begins (typed_texts.lua), and again while it runs.
-- It gives nothing, or a text and maybe these letters. Anything else is a mistake of the app.
local function looked(w, t, s)
  local ok, said, from, to = through(pcall(t.check, s))
  if ok and said == nil then return nil end
  local why
  if not ok then why = tostring(said)
  elseif type(said) ~= "string" or said == "" then
    why = ("it gives nothing or a text that says what is wrong, and it gave %s."):format(what(said))
  elseif from == nil and to == nil then
    if s == "" then return said end                                  -- there is no letter
    return said, 1, #s
  else
    to = to == nil and from or to
    local function letter(n) return type(n) == "number" and n >= 1 and n <= #s and n == floor(n) end
    if letter(from) and letter(to) and from <= to then return said, floor(from), floor(to) end
    why = ("the first and last wrong letter are whole numbers from 1 to %d, and it gave %s and %s.")
      :format(#s, tostring(from), tostring(to))
  end
  return T.broken(w.name, ("%s, word `%s`, value `%s`, `check` of \"%s\": %s"):format(w.app, w.name, t.name, s, why))
end
-- the same while the program runs. i: which value of the word it is
local function look(w, t, s, i)
  local said, from, to = looked(w, t, s)
  if not said then return end
  local typed = T.typed() or {}
  local first = from and typed[i] and typed[i][1]                    -- where the text begins, if it was typed there
  T.fail_at(said, typed.line, first and first + from - 1, first and first + to - 1)
end
-- For `live`: a function that gives the text of now. The compiler hands over a function, and anybody else, like
-- `app.call`, may give any value
local function up_to_date(v)
  if type(v) == "function" then return function() return text(v()) end end
  return function() return text(v) end
end
local function start_of(t)
  if t.start ~= nil and t.kinds[1] == "live" then return up_to_date(t.start) end
  return t.start
end
-- what `run` gets for it, where that isn't the value itself
local function turns(w, t, kind)
  if kind == "text" and t.check then
    return function(v, _, i) local s = text(v); look(w, t, s, i); return s end
  end
  if kind == "shown" or kind == "text" then return text end
  if kind == "list" then return function(v) return v == T.nothing and T.list {} or v end end
  if kind == "name" then return name_of end
  if kind == "live" then
    return w.later and function(v) return T.for_later(up_to_date(v), kind) end or up_to_date end
  if kind == "file" then
    return function(v)
      if v == "" then T.fail(with_example(w, "Which file?")) end
      return text(v)
    end
  end
  if kind == "taught word" then
    return function(v, me)
      if not T.knows(me, v) then
        T.no_word(me, lower(v), ("There is no word `%s` that was taught here."):format(v)) end
      local function does(...) return T.call(me, lower(v), ...) end
      return w.later and T.for_later(does, kind, me) or does
    end
  end
end
-- a way for each kind it may be, in the order in which they are looked at
local function ways(w, t)
  local r, limit, odd = {}, not t.of and inside(t) or nil, t.of and odd_one(t)
  local kinds = t.kinds
  -- a text written like one of its names is still a text, and gets its `check`, whichever kind the app has first
  if t.check then
    kinds = { "text" }
    for _, k in ipairs(t.kinds) do if k ~= "text" then kinds[#kinds + 1] = k end end
  end
  for i, k in ipairs(kinds) do
    local way = way_of(k, t)
    if k == "number" or k == "time" then way.right = limit end
    if k == "list" or k == "named" then way.odd = odd end
    way.turn = turns(w, t, k)
    way.looks = k == "text" and t.check ~= nil
    r[i] = way
  end
  -- a number counts as its text, where it can't be a number
  for _, k in ipairs(TEXTS) do if has(t.kinds, k) and not has(t.kinds, "number") then
    r[#r + 1] = { as = { number = true }, turn = turns(w, t, k) } end end
  return r
end
-- For a value with a `check`, before the program runs: gives what `looked` says of a text that was typed for it
local function before(w, t)
  local there = by_kind(ways(w, t)).text
  return function(s)
    for _, way in ipairs(there) do if goes(way, s) then
      if way.looks then return looked(w, t, s) end
      return nil
    end end
  end
end
-- Gives what `run` gets for the value, or tells the person. w.exact: a number goes through to the last digit. at: which
-- value of the word it is, if nobody says so with `which`
local function one(w, t, at)
  local start, all, meant = start_of(t), by_kind(ways(w, t)), w.exact and function(v) return v end or meant
  return function(v, me, which)
    if v == nil then return start end
    local called = kind_of(v)
    if called == "number" then v = meant(v) end
    local there = all[called]
    if there.as_it_is then return v end
    for i = 1, #there do local way = there[i]; local ok, r = goes(way, v); if ok then
      local bad; if way.odd then bad, r = way.odd(r) end
      if bad ~= nil then
        T.fail(with_example(w, ("`%s` needs %s, and this list has %s in it.")
          :format(w.name, phrase(t, t.of, true), what(bad)))) end
      if way.turn then return way.turn(r, me, which or at) end
      return r
    end end
    return refuse(w, t, v)
  end
end

-- ---------------------------------------------------------------- all values of a word
local function same(v) return v end
-- "number", "`down`, `up`". Not `nothing`: whoever reads it looks for what to give. And nobody knows the word `live`
local function short(t)
  local r = {}
  for _, k in ipairs(t.kinds) do
    if k ~= "nothing" then
      r[#r + 1] = k == "name" and t.choices and phrase(t, { k }) or k == "live" and "text" or k end end
  return table.concat(r, ", ")
end
-- A value that has the name of one of these is asked for with it: "Move where?"
local ASKS = letters.set "who where when how which"
-- Any order: each value shows by its kind what it is, and goes to the first one that is free and takes that. So a
-- number is a text only where the kinds have both. Gives a function that gives them in the order of `takes`.
local function is_function(v) return type(v) == "function" end
local function any_order(w, checks)
  local n, seen, kinds, all, closer, lacks = #w.takes, {}, {}, {}, {}, {}      -- lacks: what to do if one is left out
  local live = has(w.takes[1].kinds, "live")                         -- only the first can be that
  for i, t in ipairs(w.takes) do
    lacks[i] = { name = t.name, maybe = t.maybe, start = start_of(t) }
    for k, way in ipairs(ways(w, t)) do
      -- its kind is known by then, so many need no closer look
      if way.right or way.odd or way.turn then closer[i] = checks[i] end
      if k <= #t.kinds then all[#all + 1] = { at = i, as = way.as, is = i == 1 and live and is_function or way.is } end
    end
    if not seen[short(t)] then seen[short(t)] = true; kinds[#kinds + 1] = short(t) end
  end
  all = by_kind(all)
  local got = {}                                                     -- used again by each call: nothing waits in here
  local function no_place(v, there)
    if v == nil then return end                                      -- left out by `app.call`, as in one order
    local taken
    for _, way in ipairs(there) do if fits(way, v) then taken = way end end
    if taken then
      local other, more = got[taken.at], w.described.hints and w.described.hints.more
      local said = fits(taken, other) and "`%s` got two of the same kind: %s and %s."
        or "`%s` takes only one of these: %s and %s."
      T.fail(said:format(w.name, text(other), text(v)) .. (more and " " .. more or "")) end
    T.fail(("`%s` can't use %s%s. It takes: %s.%s"):format(w.name, what(v), live and " here" or "",
      table.concat(kinds, ", "), live and " The text comes first." or ""))
  end
  -- The first one that was typed is the text that stays up to date, and the compiler made a function of it. `app.call`
  -- may give any value there: then it is the first one too
  local function first_is_live(...)
    local given, n, at = { ... }, select("#", ...), nil
    for k = 1, n do
      if is_function(given[k]) then return ... end
      if not at and given[k] ~= nil then at = k end
    end
    if at then given[at] = up_to_date(given[at]) end
    return unpack(given, 1, n)
  end
  local function put(v, place)
    local called = kind_of(v)
    if called == "number" then v = meant(v) end
    local there = all[called]
    for i = 1, #there do
      local way = there[i]
      if got[way.at] == nil and (not way.is or way.is(v)) then
        got[way.at] = v
        if place then place.sorted[way.at] = place.typed[place.k] end
        return
      end
    end
    no_place(v, there)
  end
  local function ask_for(t)
    T.fail(("%s %s? %s"):format(w.name:gsub("^%l", string.upper), ASKS[t.name] and t.name or "what", example_of(w)))
  end
  -- typed: where the texts stand, by the order in which they were typed. From here on by that of `takes`
  local function sort(typed, ...)
    local place = typed and { typed = typed, sorted = { line = typed.line } } or nil
    for k = 1, select("#", ...) do
      if place then place.k = k end
      put((select(k, ...)), place)
    end
    if place then T.sorted(place.sorted) end
  end
  local function in_order(me, ...)
    for i = 1, n do got[i] = nil end
    sort(T.typed(), ...)
    for i = 1, n do
      local v, t = got[i], lacks[i]
      if v == nil then
        if not t.maybe then ask_for(t) end
        got[i] = t.start
      elseif closer[i] then got[i] = closer[i](v, me) end
    end
    return unpack(got, 1, n)
  end
  if not live then return in_order end
  return function(me, ...) return in_order(me, first_is_live(...)) end
end
-- The lines under a word that opens some come last, behind all its values. Here they go behind all it takes.
-- Of an app of kit 4 they know when they are done later: `T.for_later`
local function lines_for(w, lines, me) return lines and w.later and T.for_later(lines, "lines", me) or lines end
local function with_lines(w, sorted)
  local function behind(lines, n, v, ...) if n == 0 then return lines end return v, behind(lines, n - 1, ...) end
  return function(n, me, ...)
    local count = select("#", ...)
    local lines = count > 0 and select(count, ...) or nil
    if type(lines) ~= "function" then return sorted(me, ...) end
    local given = { ... }
    return behind(lines_for(w, lines, me), n, sorted(me, unpack(given, 1, count - 1)))
  end
end
-- `run` with the checks of its values before it. given: looks at what comes back, if there is something to look at
local function checked(w, given)
  local run, n, c = w.run, #w.takes, {}
  for i, t in ipairs(w.takes) do
    c[i] = one(w, t, i)
    if w.later and has(t.kinds, "thing") then                        -- in kit 4 a layer stands for its thing
      local as_a_thing = c[i]
      c[i] = function(v, me, which) return as_a_thing(T.thing_of(v), me, which) end
    end
    if t.check then t.looked = before(w, t) end
  end
  local many, opens = n > 0 and w.takes[n].many, w.described.opens
  if n == 0 and not opens then return given and function(me) return given(run(me)) end or run end
  if w.described.any_order then
    local sorted = any_order(w, c)
    if opens then
      local lined = with_lines(w, sorted)
      return function(me, ...) return (given or same)(run(me, lined(n, me, ...))) end
    end
    if not given then return function(me, ...) return run(me, sorted(me, ...)) end end
    return function(me, ...) return given(run(me, sorted(me, ...))) end
  end
  given = given or same
  local a, b, d = c[1], c[2], c[3]
  if n > 3 or many or opens then
    -- one after another. lines: those under it, which a word that opens lines gets after all it takes
    local function each(me, i, left, lines, v, ...)
      if left == 0 then if opens then return lines_for(w, lines, me) end return end
      if v == lines then v = nil end
      return c[math.min(i, n)](v, me, i), each(me, i + 1, left - 1, lines, ...)
    end
    return function(me, ...)
      local count = select("#", ...)
      local lines = opens and count > 0 and select(count, ...) or nil
      if type(lines) ~= "function" then lines = nil end
      return given(run(me, each(me, 1, many and math.max(n - 1, count) or n, lines, ...)))
    end
  end
  if n == 1 then return function(me, x) return given(run(me, a(x, me))) end end
  if n == 2 then return function(me, x, y) return given(run(me, a(x, me), b(y, me))) end end
  return function(me, x, y, z) return given(run(me, a(x, me), b(y, me), d(z, me))) end
end

-- ---------------------------------------------------------------- what comes back
local function broken(w, detail) T.fail(T.broken(w.name, ("%s, word `%s`: %s"):format(w.app, w.name, detail))) end

local function parts_given(w)                                        -- `clock`: is each of its parts there?
  local tests = {}
  for name, kinds in pairs(w.parts) do tests[name] = any_of(kinds) end
  return function(r)
    if not of_app(r) then
      broken(w, ("it has `parts`, so it gives a table with them, and it gave %s."):format(what(r))) end
    for name, is in pairs(tests) do if r[name] == nil or not is(r[name]) then
      broken(w, ("its part `%s` should be %s, and it is %s.")
        :format(name, phrase({}, w.parts[name], false), r[name] == nil and "missing" or what(r[name])))
    end end
    r.name = r.name or w.name
    return r
  end
end
local function result(w)                                             -- nothing if there is nothing to look at
  if w.parts then return parts_given(w) end
  if w.described.finds then                                          -- the thing it is about is `it`. Yes: about none
    return function(r)
      if not r or r == T.nothing then return false end
      if r ~= true then
        if not T.is_thing(r) then
          broken(w, ("it has `finds`, so it gives a thing, and it gave %s."):format(what(r))) end
        T.it = r
      end
      return true
    end
  end
  if not w.gives or w.gives[1] == "any" then return nil end
  local is = any_of(w.gives)
  return function(r)
    if r == nil then r = T.nothing end
    if is(r) then return r end
    broken(w, ("`gives` says %s, and it gave %s."):format(phrase({}, w.gives, false), what(r)))
  end
end

-- ---------------------------------------------------------------- what the kit asks for
-- w.later: its app is of kit 4 or newer, so what it gets out of the program may be done at any time (`T.for_later`)
local function word(w)
  local run, a = checked(w, result(w)), w.takes[1]
  if not (w.later and (w.described.opens or a and (has(a.kinds, "live") or has(a.kinds, "taught word")))) then
    return run end
  return function(...) return T.doing(w.name, run, ...) end
end
-- An event or a `tells`: gives its values as `run` of a word would get them. The compiler has counted those of a word,
-- and nobody has counted these.
local function message(m)
  local takes, name = m.takes, m.name
  local n, given = #takes, function(...) return ... end
  local values = checked({ name = name, takes = takes, examples = m.examples, described = m.described,
    exact = true, run = function(_, ...) return ... end }, given)
  return function(...)
    local count = select("#", ...)
    if count > n and not (n > 0 and takes[n].many) then
      T.fail(("`%s` takes %d values, and it got %d."):format(name, n, count)) end
    for i, t in ipairs(takes) do if not t.maybe and select(i, ...) == nil then
      T.fail(("`%s` needs %s as its `%s`, and it got nothing."):format(name, wants(t), t.name)) end end
    return values(nil, ...)
  end
end
-- A value every thing has keeps its sort. `T.fits` asks this one: gives the value back, or tells the person
local function setting(s)
  local start, all = s.described.start, ways({ name = s.name, examples = {} }, s)
  local maybe, like = start == T.nothing, of_app(start) and ", like " .. text(start) or ""
  return function(v)
    for _, way in ipairs(all) do
      local ok, r = goes(way, v)
      if ok then return r end
    end
    if maybe and v == T.nothing then return v end
    T.fail(("`%s` is always %s%s, and this is %s."):format(s.name, phrase(s, s.kinds, false), like, what(v)))
  end
end
-- would this value do as its `start`? Gives what is wrong with it, for who writes the app, or nil and the value
local function wrong_start(t, v)
  for _, way in ipairs(ways({ examples = {} }, t)) do
    local ok, r = goes(way, v)
    local bad; if ok and way.odd then bad, r = way.odd(r) end
    if ok and bad == nil then return nil, r end
  end
  return ("its `start` doesn't fit. It needs %s, and this is %s."):format(wants(t), what(v))
end
return { word = word, message = message, setting = setting, wrong_start = wrong_start, example_of = example_of,
  phrase = phrase }
end
end
