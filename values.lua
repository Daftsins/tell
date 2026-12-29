-- What a value is while a program runs: numbers, texts, yes and no, nothing, times, lists, what is kept by names,
-- things and kinds. Also as a text, and copied.
-- Takes the runtime, and of `inside` `kept` and TOO_BIG. The amounts of a time ask the units of the apps.
-- Gives what stands at the end, and adds T.nothing, T.everyone, T.kind_of, T.plus, T.seconds, T.time, T.list, T.named,
-- all `T.is_...` of a value, T.text, T.name, T.what, T.copy_all and T.copy to the runtime.
-- Keeps `kept.good` and `kept.unwell`, what is known of the units that go along. What T.copy and `copy` copy they add
-- to `kept.work`.
return function(need)
local letters, moment, slack = need("letters"), need("moment"), need("maths").slack
local lower, floor = letters.lower, math.floor
return function(T, inside)
local kept, TOO_BIG, maths, units = inside.kept, inside.TOO_BIG, T.maths, T.vocabulary.units
-- What a value of Tell's own is stands in its metatable, `kind`: said once, so asking is quick.
-- Each run has its own, and RUN in them says which run it is: that is how one of another run is known, and never by
-- `kind`, for an app may have a metatable with such a field too
local RUN, HERE = "the run of Tell it is from", {}
local function own(meta) meta[RUN] = HERE; return meta end
local Time, List, Named = own { kind = "time" }, own { kind = "list" }, own { kind = "named" }
local Kind, Thing = own { kind = "thing" }, own { kind = "thing" }
local Moment = own { kind = "moment" }                               -- for an app, which only hands it on (T.moment)
T.nothing = setmetatable({}, own { kind = "nothing", __tostring = function() return "nothing" end })
T.everyone = setmetatable({}, own { kind = "thing", __tostring = function() return "everyone" end })
local KINDS = { ["number"] = "number", ["string"] = "text", ["boolean"] = "yes or no", ["nil"] = "nothing" }
-- Which kind a value is, as kit/describe.lua calls them. Of a value of an app its sort; "any" if it has none
function T.kind_of(v)
  local lua = type(v)
  if lua ~= "table" then return KINDS[lua] or "any" end
  local own = getmetatable(v)
  if own == nil then return v.sort or "any" end
  return own.kind or "any"
end
-- `a + b`, and `a - b` is `a + (-b)`. Two numbers that are the same (`level` in maths.lua) have no difference: 0.1
-- taken ten times from 1 leaves 0, not the last digits a double gets wrong. Both limits are those of `level`, but how
-- near they are is said by their own size, so 0.0000000000005 - 0.0000000000003 stays.
local SAME, NEAREST = slack(1), slack(math.huge)
local function plus(a, b)
  local d = a + b
  if d > NEAREST or d < -NEAREST or d == 0 then return d end         -- nearly always: this is on the hottest path
  local size = SAME * math.max(math.abs(a), math.abs(b))
  return (d > size or d < -size or d ~= d) and d or 0.0
end
T.plus = plus
-- A time is a table of amounts by the name of their unit, `s` for seconds. An amount in a unit of the app stays one, so
-- it follows whatever the app counts it by, also later: each unit is asked for its length each time.
-- One that `goes_along` may stand still, and is endless then. 0 of it is 0 still. An endless one less another is no
-- number, for nobody knows it before the clock goes on: so that has no end either
local function goes_along(t)                                         -- is there anything in it that does?
  for _, u in ipairs(T.vocabulary.along or {}) do if (t[u.name] or 0) ~= 0 then return true end end
  return false
end
-- How long one of a unit that goes along is now. If it gives no length, the last good one holds, wherever somebody
-- asks: for a wait under way, for one that begins, for a sum. That is told once, and again only if it was well in
-- between.
-- While a new program is tried nothing is told, for that isn't its mistake: whoever asks next does it. Only one that
-- never gave a length goes wrong where it is used, for there is nothing to go on with.
-- kept.good: name of a unit -> the last length that it gave. kept.unwell: name -> the key in `kept.told`, since it was
-- told that it gives none
kept.good, kept.unwell = {}, {}
local function length_of(u)
  local name = u.name
  local n, why = u.look()
  local told = kept.unwell[name]
  if n then
    if told then kept.told[told], kept.unwell[name] = nil, nil end
    kept.good[name] = n
    return n
  end
  if not kept.good[name] then T.fail(T.broken(name, why)) end
  -- a new program begins with nothing told
  if not kept.trial and not (told and kept.told[told]) then
    kept.unwell[name] = inside.problem(T.mistake("told", T.broken(name, why))) end
  return kept.good[name]
end
-- known: name of a unit -> its length, if it isn't to be asked (`new_along` in runtime.lua)
local function seconds(t, known)
  local s = t.s or 0
  for _, u in ipairs(units) do
    local n = t[u.name]
    if n and (n ~= 0 or not u.goes_along) then 
      s = plus(s, n * (known and known[u.name] or u.goes_along and length_of(u) or u.seconds()))
    end
  end
  if s ~= s and goes_along(t) then return math.huge end
  return s
end
local function flicks(t, known) return moment.flicks(seconds(t, known)) end
function T.seconds(t)                                                -- of a time, or of a moment: since the beginning
  if getmetatable(t) == Moment then return moment.seconds(inside.held.at_of(t), t.rest) end
  return seconds(t)
end
local function clean(n)
  if n == math.floor(n) and math.abs(n) < 1e15 then return ("%d"):format(n) end
  if n ~= n or n == math.huge or n == -math.huge or n == math.floor(n) then return ("%.0f"):format(n) end
  -- 12 digits that count, as many as `level` compares: ten times 0.1 is shown as 1, and is 1. Never with an e, which
  -- Tell can't read
  local before = floor(maths.log(math.abs(n)) / maths.log(10)) + 1
  local s = ("%." .. math.max(before < 14 and 2 or 0, math.min(99, 12 - before)) .. "f"):format(n)
  if s:find(".", 1, true) then s = s:gsub("0+$", ""):gsub("%.$", "") end
  return s:find("[1-9]") and s or "0"
end
Time.__tostring = function(t)
  local kinds, name = 0, "s"
  for unit, n in pairs(t) do if n ~= 0 then kinds, name = kinds + 1, unit end end
  if kinds > 1 then return clean(seconds(t)) .. "s" end
  return clean(t[name] or 0) .. (name == "s" and "s" or units[name].shown)
end
function T.time(n, unit)
  if unit == "ms" then n, unit = n / 1000, "s" end
  if unit ~= "s" then
    if not units[unit] then T.fail(("There is no unit `%s` here."):format(T.text(unit))) end
    unit = units[unit].name
  end
  return setmetatable({ [unit] = n }, Time)
end
local function each_amount(t, fn)
  local r = setmetatable({}, Time)
  for unit, n in pairs(t) do r[unit] = fn(n) end
  return r
end
function T.is_time(v) return getmetatable(v) == Time end

function T.list(items) return setmetatable(items, List) end          -- items: a table of its own, one after another
-- copying 6 to 9 items takes as long as one round of an empty `repeat` (Lua 5.1, 5.4 and 5.5, measured 2026-12-23)
local ITEMS = 8
-- `unpack` can't take more than some 8000
local function copy(l) kept.work = kept.work + #l / ITEMS; local r = {} for i = 1, #l do r[i] = l[i] end return r end
function T.is_list(v) return getmetatable(v) == List end
function T.is_thing(v) return getmetatable(v) == Thing end
function T.is_kind(v) return getmetatable(v) == Kind end
-- From which run is it? HERE of that one, or nothing if it is none of Tell's own
local function run_of(v)
  local meta = type(v) == "table" and getmetatable(v)
  return type(meta) == "table" and rawget(meta, RUN) or nil
end
function T.is_elsewhere(v) local from = run_of(v); return from ~= nil and from ~= HERE end      -- nobody here knows it
-- a list in a list stands in brackets: `3, 1, (4, 5)`
local function in_other(v)
  local text = T.text(v)
  return (T.is_list(v) and #v > 0 or T.is_named(v) and #v.order > 0) and "(" .. text .. ")" or text
end
local function list_text(l)
  local r = {}
  for i = 1, #l do r[i] = in_other(l[i]) end
  return #r == 0 and "nothing" or table.concat(r, ", ")
end
List.__tostring = list_text
-- Values found by a text, as in `prices."apple"`: `order` has the names as they came, `by` the values.
function T.named(order, by) return setmetatable({ order = order or {}, by = by or {} }, Named) end
function T.is_named(v) return getmetatable(v) == Named end
local function named_text(v)
  local r = {}
  for i, k in ipairs(v.order) do r[i] = k .. " " .. in_other(v.by[k]) end
  return #r == 0 and "nothing" or table.concat(r, ", ")
end
Named.__tostring = named_text
Kind.__tostring = function(k) return k.shown end
Thing.__tostring = function(t) return lower(t.Kind.shown) end
-- What doubles each round (`x = "{x}{x}"`, a list added to itself) would fill the computer's memory long before Lua
-- gives up, so it ends here. A text of 10 million letters is more than any book; a list with a million items in it,
-- lists inside lists counted along, takes some 100 MB, and adding them one by one would take a quarter of an hour (a
-- copy each time, ITEMS above).
local LETTERS, MANY = 1e7, 1e6
function T.text(v)
  if type(v) == "string" and #v > LETTERS then T.fail(TOO_BIG) end
  if type(v) == "number" then return clean(v) elseif v == true then return "yes" elseif v == false then return "no" end
  -- With an app of kit 4 (`T.holds`) nobody asks a thing for a `name` that hasn't come yet. For all others that is a
  -- mistake, as it was
  local meta = type(v) == "table" and getmetatable(v)
  if type(v) == "table" and not (T.holds and meta) and v.name and not meta then return v.name end
  if T.is_named(v) then return named_text(v) end
  -- not through tostring: Lua allows only some 200 of those inside each other
  if T.is_list(v) then return list_text(v) end
  return tostring(v)
end
-- `down` in `rounded 2.7 down`: a name that only that word knows
function T.name(name) return { name = name } end
-- letters: one line on a screen. A message quotes no more than that
local LONG = 80
local function short(s)
  if #s <= LONG then return s end
  local r = {} for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do r[#r + 1] = c; if #r == LONG then break end end
  return table.concat(r) .. "..."
end
local function what(v)
  if type(v) == "number" then return "the number " .. clean(v) end
  if type(v) == "string" then return 'the text "' .. short(v) .. '"' end
  if type(v) == "function" then return "a function" end              -- only an app can hand one over
  return (T.is_time(v) and "the time " or T.is_list(v) and #v > 0 and "the list " or "") .. short(T.text(v))
end
T.what = what
local function copy_all(v, count)
  if T.is_named(v) then
    local r = T.named()
    count = count + #v.order
    if count > MANY then T.fail(TOO_BIG) end
    for i, k in ipairs(v.order) do r.order[i] = k; r.by[k], count = copy_all(v.by[k], count) end
    return r, count
  end
  if getmetatable(v) ~= List then return v, count end
  count = count + #v
  if count > MANY then T.fail(TOO_BIG) end
  local r = {} for i = 1, #v do r[i], count = copy_all(v[i], count) end
  return setmetatable(r, List), count
end
T.copy_all = copy_all
local function own_copy(v)
  if getmetatable(v) ~= List and getmetatable(v) ~= Named then return v end
  local r, count = copy_all(v, 0)
  kept.work = kept.work + count / ITEMS
  return r
end
T.copy = own_copy
inside.Kind, inside.Thing, inside.Moment, inside.own = Kind, Thing, Moment, own
inside.plus, inside.seconds, inside.flicks, inside.each_amount = plus, seconds, flicks, each_amount
inside.goes_along, inside.length_of = goes_along, length_of
inside.copy, inside.what = copy, what
end
end
