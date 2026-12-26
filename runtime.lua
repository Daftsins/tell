-- Tell while it runs: values, the clock, things and words. It knows no app and no compiler: T.run takes what the
-- compiler made. Runs on Lua 5.1 to 5.5, LuaJIT and Luau. Every call gives a fresh one.
-- Names are all lower case, so what Tell keeps on a thing for itself has a capital: `Kind`, `Rules`, `Gone`.
local unpack = table.unpack or unpack
return function(need)
local letters, limits, parts, moment = need("letters"), need("limits"), need("parts"), need("moment")
local patience, sources = need("patience"), need("sources")
local lower, PART, floor = letters.lower, letters.PART, math.floor
return function()
-- All that apps bring. kit.lua fills it, and says what stands in it. Here its words are done, and its settings and
-- units are asked
local vocabulary = { apps = {}, words = {}, values = {}, sorts = {}, settings = {}, units = {}, hints = {},
  given_hints = {},
  events = {}, tells = {}, offers = {} }
local words, settings, units = vocabulary.words, {}, vocabulary.units
local T = { vocabulary = vocabulary,
  settings = settings,                             -- all, also those that only their app knows: no program sees them
  names = {},                                      -- `red` and the like: what the compiler made asks for them here
  kinds = {}, things = {}, tasks = {},
  -- Time is in flicks from the program's beginning (moment.lua), all whole numbers. clock: the moment that is being
  -- done. now: the step it belongs to, the first one at or after it. TICK: how long a step is; 1/60 s is what most
  -- screens have.
  SECOND = moment.SECOND, clock = 0, now = 0, TICK = moment.SECOND / 60,
  -- What whoever runs it may exchange before it begins (host.lua), with TICK. maths: the functions of maths.lua
  patience = patience.by_clock(os.clock), maths = {},
  began = 0,                                       -- the time of whoever runs it when it began. Its own begins at 0
  host = { calendar = os.time },                   -- files: in the shape of files.lua, if there are any
  hear = function() end,                           -- hear(name, ...): gets all that is told to whoever runs it
  -- Can a new program take over here while the rest goes on (replace.lua)? Only if each app says so. If not, nothing is
  -- kept for it. memories: what apps keep, see `app.memory` in kit/surface.lua
  replaces = false, memories = {} }
local maths = T.maths
local places = need("where")(T)                                     -- which line of the program is it?
for name, fn in pairs(need("maths")) do maths[name] = fn end

-- ---------------------------------------------------------------- values while it runs
-- What a value of Tell's own is stands in its metatable, `kind`: said once, so asking is quick.
local Time, List, Named, Kind, Thing = { kind = "time" }, { kind = "list" }, { kind = "named" }, { kind = "thing" },
  { kind = "thing" }
local Moment = { kind = "moment" }                                   -- { at, rest }: for an app, which only hands it on
T.nothing = setmetatable({}, { kind = "nothing", __tostring = function() return "nothing" end })
T.everyone = setmetatable({}, { kind = "thing", __tostring = function() return "everyone" end })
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
local SAME, NEAREST = need("maths").slack(1), need("maths").slack(math.huge)
local function plus(a, b)
  local d = a + b
  if d > NEAREST or d < -NEAREST or d == 0 then return d end         -- nearly always: this is on the hottest path
  local size = SAME * math.max(math.abs(a), math.abs(b))
  return (d > size or d < -size or d ~= d) and d or 0.0
end
T.plus = plus
-- A time is a table of amounts by the name of their unit, `s` for seconds. An amount in a unit of the app stays one, so
-- it follows whatever the app counts it by, also later.
local function seconds(t)
  local s = t.s or 0
  for _, u in ipairs(units) do if t[u.name] then s = plus(s, t[u.name] * u.seconds()) end end
  return s
end
local function flicks(t) return moment.flicks(seconds(t)) end
function T.seconds(t)                                                -- of a time, or of a moment: since the beginning
  if getmetatable(t) == Moment then return moment.seconds(t.at, t.rest) end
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
-- what a calculation has done since somebody last looked at the clock: rounds, and items copied
local work = 0
-- `unpack` can't take more than some 8000
local function copy(l) work = work + #l / ITEMS; local r = {} for i = 1, #l do r[i] = l[i] end return r end
function T.is_list(v) return getmetatable(v) == List end
function T.is_thing(v) return getmetatable(v) == Thing end
function T.is_kind(v) return getmetatable(v) == Kind end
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
-- A setting may be worked out as long as a thing has no value of its own for it (`work_out`). And what a part has may
-- move along with its outer thing (`moves_along`). It is kept as it was given, beside what the outer one had then, so
-- it stays exact as long as that one stands still.
-- This runs whenever a field isn't in its place, some ten thousand times a frame with 500 things. So the rare ways
-- through it cost the usual ones no more than one question: `Rare` says that it is a part (then it has `Own`) or that
-- its lines began anew (`Stays`). What every thing is asked for (`Outer`, `Gone`) is there from the start.
local current                                                        -- the task that runs now
-- stands for the task when the program is asked something outside any
local OUTSIDE = {}
local function along(v, now, was)                                    -- v, when `was` was what the outer thing had
  if now ~= was and type(now) == "number" and type(was) == "number" and type(v) == "number" then
    return v + (now - was)
  end
  return v
end

-- ---------------------------------------------------------------- a setting that is in the host (`get` and `set`)
-- A thing never has a value of it in its place, so each reading asks the host and each writing tells it. The program
-- itself is no thing: there `x` is a name of the person's own, and only what is `whole` is in the host.
-- What a program gives that isn't taken yet stands aside: thing -> name -> { t, s, v }, and all of them in the order of
-- their first writing. Whoever asks meanwhile finds that. It is only there while `T.quietly` does something
local aside
local UNKNOWN = {}                                                   -- nobody can say what it is: it counts as changed
local mistake_kind, NOT_YET, equal, remark
local in_order = {}                                                  -- the names of all settings, so all Luas go alike
local HOSTS = setmetatable({}, { __mode = "k" })                     -- mistakes of a `get` or `set`: they were told
local function in_host(t, s) return s.get and not t.Gone and (s.whole or false) == (t == T.main) end
local function host_broken(s, detail)                                -- a text, or a mistake that goes on as it is
  if detail == NOT_YET or HOSTS[detail] then error(detail, 0) end
  local bad = T.mistake("told", T.broken(s.name, ("%s, setting `%s`: %s"):format(s.app, s.name, detail)))
  HOSTS[bad] = true
  error(bad, 0)
end
-- A `get` may ask for others of these, like the place of the outer thing. More than so many inside each other are one
-- that asks for itself: chosen 2026-12-26, a quarter of what the Lua that takes the least can do (see NESTED_MOST)
local INNER, inner = 50, 0
-- Does its `get` or `set`. It is asked in tests too, so it can't wait, and it isn't the word that is being done. Gives
-- yes and what came back, or no and what is wrong
local function by_host(s, what, t, v)
  if inner >= INNER then return false, ("`%s` asks for itself, again and again."):format(what) end
  local at = current or OUTSIDE
  local testing, app, typed = at.testing, at.app, at.typed
  at.testing, at.app, at.typed, inner = s[what], s, nil, inner + 1
  local ok, r = pcall(s[what], t, v)
  inner = inner - 1
  at.testing, at.app, at.typed = testing, app, typed
  if ok or r == NOT_YET or HOSTS[r] then return ok, r end
  limits.through(ok, r)
  return false, ("`%s` says: %s"):format(what, tostring(r))
end
local function look_there(t, k, s)                                   -- the same for a value. nil: the host has none
  local e = aside and aside.by[t]
  e = e and e[k]
  if e then return true, T.copy(e.v) end
  local fine, v = by_host(s, "get", t)
  if not fine or v == nil then return fine, v end
  local ok, r = pcall(s.fits, v)
  if not ok then limits.through(ok, r) end
  if ok and type(r) == "number" and r - r ~= 0 then ok, r = false, "It has to be a number with an end." end
  if ok then return true, T.copy(r) end
  return false, ("`get` gave %s. %s"):format(T.what(v), tostring(r))
end
local function from_host(t, k, s)
  local ok, v = look_there(t, k, s)
  if ok then return v end
  host_broken(s, v)
end
local function tell_host(t, s, v)
  local ok, bad = by_host(s, "set", t, v)
  if not ok then host_broken(s, bad) end
end
-- What a line gives is checked already, but not what an app gives. v: nil if the host is to have none again
local function to_host(t, k, s, v)
  if v ~= nil then v = T.copy(s.fits(v)) end
  if not aside then return tell_host(t, s, v) end
  local by = aside.by[t] or {}
  aside.by[t] = by
  if not by[k] then by[k] = { t = t, s = s }; table.insert(aside.list, by[k]) end
  by[k].v = v
end
local function first_of(t, s)                                        -- as long as nobody gave it any
  if s.work_out then return s.work_out(t) end
  return T.copy(s.start)
end
function T.host_value(t, k, s)                                       -- `read` in kit.lua
  local v
  if in_host(t, s) then v = from_host(t, k, s) end
  if v == nil then return first_of(t, s) end
  return v
end
-- From now on it stands aside. Gives a function that ends that, and says what was given
local function stand_aside()
  local before, mine = aside, { by = {}, list = {} }
  aside = mine
  return function() aside = before; return mine.list end
end
-- The program is taken: now the host gets it, in the order in which it came
local function hand_over(list)
  for _, e in ipairs(list) do if not e.t.Gone then
    local ok, bad = limits.through(pcall(tell_host, e.t, e.s, e.v))
    if not ok then T.problem(bad) end
  end end
end

-- ---------------------------------------------------------------- a value as it is kept
-- And what the outer one had then. For Tell's own looking around, so a `get` that is wrong gives UNKNOWN here: it is
-- told where a line asks. Of one that is worked out nothing, as long as nobody gave it any
local function value_of(t, k)
  local s = settings[k]
  if s and in_host(t, s) then
    local ok, v = look_there(t, k, s)
    if not ok then return UNKNOWN end
    if v == nil and not s.work_out then return first_of(t, s) end
    return v
  end
  if t.Own and t.Own[k] ~= nil then return t.Own[k], t.Then[k] end
  return rawget(t, k)
end
local function keep(t, k, v, outer)                                  -- the host is only told what is another one
  local s = settings[k]
  if s and in_host(t, s) then
    local now = value_of(t, k)
    if v == UNKNOWN or v == nil and now == nil or v ~= nil and now ~= nil and equal(now, v) then return end
    local ok, bad = limits.through(pcall(to_host, t, k, s, v))
    if not ok then T.problem(bad) end
    return
  end
  if outer ~= nil then t.Own[k], t.Then[k] = v, outer else rawset(t, k, v) end
end
-- Is such a thing deeper in it than straight in a list? is(thing): one of these? level: how deep v lies, 0 for a value
local function deeper(v, is, level)
  if T.is_thing(v) then return level > 1 and is(v) end
  local named = T.is_named(v)
  for _, x in pairs(named and v.by or T.is_list(v) and v or {}) do
    if deeper(x, is, named and 2 or level + 1) then return true end
  end
  return false
end
-- A thing whose lines began anew (replace.lua) does its first lines as at a start, and `Stays` has what was reached,
-- for each value until it is in its place again (`settle`):
--   v, outer: what was reached, and what the outer thing had then, if it moves along. All others see that
--   given, beside: the same of what those lines gave, and only they see it. A setting begins as a new thing has it
--   stay: v comes back. If not, it is only there for the others until those lines give another
--   there: the things that were there before those lines
--   host: it is in the host. Then v stands there, and coming back is nothing to do
-- The new things that they put into a list go to the end of v. If such things lie deeper, or are kept by a name, nobody
-- can say where in v each belongs, so the value is what those lines gave
local function hand_back(t, k, e)
  local v, given = e.v, e.given
  if e.host then v = value_of(t, k) end
  local function is_new(x) return not e.there[x] and not x.Gone end
  if deeper(given, is_new, 0) then v = given
  elseif T.is_list(given) and (v == T.nothing or T.is_list(v)) then
    for _, x in ipairs(given) do if T.is_thing(x) and is_new(x) then v = T.put(v, #v + 1, "=", x) end end
  end
  t.Stays[k] = nil
  keep(t, k, v, e.outer)
end
local function its_first(t) return current ~= nil and current.begins == t end      -- do its first lines ask, or give?
local function seen(t, k, e)                                         -- what whoever asks sees of it
  local v, outer = e.v, e.outer
  if its_first(t) then v, outer = e.given, e.beside elseif e.host then return from_host(t, k, settings[k]) end
  if outer then return along(v, t.Outer[k], outer) end
  return v
end
local function rare(t, k)                                            -- of a part, or of one whose lines began anew
  local stays, own = t.Stays, t.Own
  if stays and stays[k] then
    local e = stays[k]
    local v = seen(t, k, e)
    if v ~= nil then return v end
    if e.host then return first_of(t, settings[k]) end
  end
  if own and own[k] ~= nil then return along(own[k], t.Outer[k], t.Then[k]) end
end
Thing.__index = function(t, k)
  if t.Rare then
    local v = rare(t, k)
    if v ~= nil then return v end
  end
  local setting = settings[k]
  if setting then
    local read = setting.read                                        -- it isn't kept here: `read` in kit.lua
    if read then return read(t) end
  end
  local kind = t.Kind
  if kind and kind.has[k] then return T.missing(t, k, kind) end
end
local function new_thing()
  return setmetatable({ Kind = false, Rules = false, Never = {}, Outer = false, Own = false, Gone = false,
    Stays = false, Rare = false, Since = false, Card = false }, Thing)
end
Thing.__newindex = function(t, k, v)
  local setting, stays, since = settings[k], t.Stays, t.Since
  local e = stays and stays[k]
  local first = since and its_first(t)
  if e and e.stay then
    local outer = e.outer and t.Outer[k]
    if first then
      if e.host and v ~= nil then v = setting.fits(v) end
      e.given, e.beside = v, outer
    elseif e.host then to_host(t, k, setting, v) else e.v, e.outer = v, outer end
    return
  end
  if e then stays[k] = nil end
  if first and not setting then since.new[k] = true end
  if setting and in_host(t, setting) then to_host(t, k, setting, v) return end
  local outer = setting and setting.moves_along and rawget(t, "Outer")
  if not outer then rawset(t, k, v) return end
  t.Own[k], t.Then[k] = v, outer[k]
end
-- What doubles each round (`x = "{x}{x}"`, a list added to itself) would fill the computer's memory long before Lua
-- gives up, so it ends here. A text of 10 million letters is more than any book; a list with a million items in it,
-- lists inside lists counted along, takes some 100 MB, and adding them one by one would take a quarter of an hour (a
-- copy each time, ITEMS above).
local LETTERS, MANY = 1e7, 1e6
local TOO_BIG = "This got too big for the computer. Something keeps growing."
function T.text(v)
  if type(v) == "string" and #v > LETTERS then T.fail(TOO_BIG) end
  if type(v) == "number" then return clean(v) elseif v == true then return "yes" elseif v == false then return "no" end
  if type(v) == "table" and v.name and not getmetatable(v) then return v.name end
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
  return (T.is_time(v) and "the time " or T.is_list(v) and #v > 0 and "the list " or "") .. short(T.text(v))
end
-- Every thing begins inside the lines that brought it, so a thing that brings another like itself goes deeper each
-- time. The least any Lua takes is 195, one inside the other (Lua 5.5, measured 2026-12-23).
local NESTED_MOST = 150
-- What goes wrong is thrown as one of these: kind and text. What Lua itself throws is a text.
--   "told"         by Tell or an app
--   "own words"    in the person's own, just as they are
--   "too much"     for the computer: no `else` of a `try` gets it, what was done so far would be half
--   "not yet"      a value that may still come. Whoever asked asks again later
--   "takes time"   where nothing can take time: the test has to change, not the word it uses
local Mistake = {}
Mistake.__tostring = function(m) return m.text end
function T.mistake(kind, text) return setmetatable({ kind = kind, text = text }, Mistake) end
function mistake_kind(bad) return getmetatable(bad) == Mistake and bad.kind or nil end
local function throw(kind, text) error(T.mistake(kind, text), 0) end
function T.fail_with(s) throw("own words", s) end
function T.fail(s) throw("told", (s:gsub("^%l", string.upper))) end
-- About a text that was typed: its line, and the first and last wrong letter there. Any of them may be missing
function T.fail_at(s, line, from, to)
  local m = T.mistake("told", (s:gsub("^%l", string.upper)))
  m.line, m.from, m.to = line, from, to
  error(m, 0)
end
T.what = what

local begin
local function whole_family(kind) while kind.outer do kind = T.kinds[kind.outer] end return kind end
-- the program's own lines; do the others go on already; and the things that haven't begun
local opening, started, unbegun, NONE = nil, false, {}, {}
-- the program's first lines haven't come to a wait yet, and they are in a long calculation
local at_first, calculates
-- Has it that value for everybody but its own first lines? They may have to give it again (`Stays`)
local function has(t, k) return rawget(t, k) ~= nil or t.Stays and t.Stays[k] ~= nil end
function T.own_value(t, k)                                           -- what it was given, not what that comes to
  local e = t.Stays and t.Stays[k]
  if e then return seen(t, k, e) end
  local s = settings[k]
  if s and in_host(t, s) then return from_host(t, k, s) end
  return rawget(t, k)
end
-- the things in it, with the value that is meant if it's one
local function each_used(gate, fn)
  for _, v in ipairs(gate or {}) do
    local mark = v:sub(1, 1)
    if mark == "@" then fn(whole_family(T.kinds[v:sub(2)]))
    elseif mark == "." then
      local name, value = v:match("^%.(.*)%.([^.]*)$")
      fn(whole_family(T.kinds[name]), T.kinds[name], value)
    end
  end
end
local function reaches(kind, goal, seen)                             -- does this one wait for that one too?
  local yes = kind == goal
  seen[kind] = true
  each_used(kind.gate, function(other)
    if not yes and not (other.begun and not other.idle) and not seen[other] then yes = reaches(other, goal, seen) end
  end)
  return yes
end
-- Has each of these been given once? `@cat` is a thing, and it is as far as its own are. In a loop that never ends only
-- what that loop gives can still come, so nothing waits for the rest.
-- Asking begins nothing. who: the thing that wants to begin, if it is one. Two that wait for each other go together,
-- when all that both use is there.
local function gave(t, k)                                            -- did its own first lines give it?
  local e = t.Stays and t.Stays[k]
  return rawget(t, k) ~= nil or e and e.given ~= nil
end
local function can_begin(names, who, seen, me)                             -- me: whose rule it is
  if not names or not opening then return true end
  local over, ever, yes = opening.dead, opening.goes_on, true
  for _, v in ipairs(names) do
    if calculates and v:sub(1, 1) ~= "=" then return false end
    if v:sub(1, 1) == "=" then                                       -- its own
      v = v:sub(2)
      if me and not gave(me, v) and (me.Kind.Later[v] or not (me.Lines and me.Lines.dead) and not me.Never[v]) then
        return false
      end
    elseif not v:find("^[@.]") and not (me == T.main and gave(me, v) or me ~= T.main and has(T.main, v))
      and (T.main.Kind.Later[v] or not over and not T.main.Never[v] and (not ever or ever[v])) then
      return false
    end
  end
  seen = seen or {}; if who then seen[who] = true end
  each_used(names, function(first, kind, value)
    if not yes then return end
    -- `.cat.name`: a value a thing gives itself, also when it asks for it. Its first lines may still go on
    if value then
      for _, t in ipairs(kind.all) do
        if not t.Gone and not has(t, value)
          and (t.Kind.Later[value] or not t.Never[value] and t.Lines and not t.Lines.dead) then
          yes = false
          return
        end
      end
    end
    if first.begun and not first.idle or seen[first] then return end
    -- that one begins first
    if value and not first.waits and not (who and reaches(first, who, {})) then yes = false return end
    seen[first] = true
    yes = can_begin(first.gate, who or first, seen)
  end)
  return yes
end
-- A value that was never given isn't in its place, so asking for it ends here (Thing.__index). A test of a rule or a
-- line that stays up to date looks again later, as long as it can still come. Everything else is told: what waits has
-- waited before this.
NOT_YET = T.mistake("not yet", "This has no value yet.")        -- one for all: it is thrown often
-- of: the thing whose value it is, as the person calls it. off: the line that gives it, if that is turned off, as all
-- that would are
local function no_value(name, of, off)
  if off then
    local own, here = math.huge, places.line_in()                       -- `own`: behind the lines of all other files
    T.fail(("`%s` has no value: %s gives it, and that line is off.")
      :format(name, sources.where(T.program.parts or {}, off, here or own)))
  end
  T.fail(("`%s` has no value yet. If it may be missing, begin with `%s = nothing`%s.")
    :format(of and of .. "." .. name or name, name, of and " in `" .. of .. "`" or ""))
end
function T.missing(t, key, kind)                                     -- kind: whose lines give it
  local lines = t == T.main and opening or rawget(t, "Lines")
  -- without any lines yet: an app put it there, and it hasn't begun
  if not current and (kind.Later[key] or kind.idle and not lines or lines and not lines.dead and not t.Never[key]
    and not (lines.goes_on and not lines.goes_on[key])) then
    error(NOT_YET, 0)
  end
  no_value(key, t ~= T.main and not (current and current.me == t) and kind.shown or nil, kind.unset[key])
end
-- A value that begins in a word or a `when`, when not every way through gives it. place: if only a line that is off
-- would, see `places` at T.run. Of old lines that still go on it may be another one by now
function T.own(v, name, place)
  if v == nil then no_value(name, nil, place and place.off == name and place.line or nil) end
  return v
end
local ANY = setmetatable({}, { __index = function() return true end })
-- What runs now has come to a loop without an end. In a `try` a mistake may still end it, so there anything can come. A
-- test runs outside of any
function T.goes_on(gives) if current then current.goes_on = current.trying and ANY or gives end end
local new, first_lines, frame, cards                                 -- cards: what cards.lua does for the lines here
-- `idle` of a kind: its things whose lines haven't begun, since an app put them there (`put`) or they are new, and
-- outer things that get such a part (replace.lua)
function begin(kind)
  if kind.outer then                                                 -- a part comes with the thing it is in
    local family = whole_family(kind)
    begin(family)
    if family.idle then return end
  end
  local idle = kind.idle
  if kind.begun and not idle then return end
  -- only asked about
  if kind.gate and (not current or current.testing) and not can_begin(kind.gate, kind) then return end
  kind.idle = nil
  for _, t in ipairs(idle or NONE) do
    if t.Kind ~= kind then T.own_part(t, kind.name) elseif not t.Gone then first_lines(t) end end
  if not kind.waits and not kind.begun and kind.name ~= "Program" then kind.begun = true; new(kind, nil, true) end
end
-- Would `task` have to wait for `me`, or for lines that it stands in? seen: tasks that were looked at
local function waits_for(task, me, seen)
  if seen[task] or task.dead then return false end
  seen[task] = true
  local mine = me
  while mine do if mine == task then return true end mine = mine.parent end
  if task.awaits and waits_for(task.awaits, me, seen) then return true end
  for _, k in ipairs(task.kids) do if waits_for(k, me, seen) then return true end end
  return false
end
-- Somebody uses a thing. It begins first, and if an app put it there and what it needs isn't, whoever asks waits: no
-- gate could know which thing a value would hold. But the program's own lines would wait for themselves then, and in a
-- word of an app that takes no time nothing can wait
local function until_begun(t)
  local kind, me, app = t.Kind, current, current and current.app
  while me and kind.idle and not rawget(t, "Lines") and not t.Gone and not can_begin(kind.gate, kind) do
    if app and not (app.takes_time or app.opens) then return end
    if waits_for(opening, me, {}) then break end
    local it = T.it
    me.awaits = opening; frame(); me.awaits = nil
    T.it = it
  end
  if kind.idle and not t.Gone then begin(kind) end
end
function T.live(kind)                                               -- each kind keeps its own list, so asking is quick
  begin(kind)
  local r = {}
  for _, t in ipairs(kind.all) do if not t.Gone then r[#r + 1] = t end end
  return r
end
function T.items(v)
  if v == T.nothing then return {} elseif T.is_kind(v) then return T.live(v) end
  -- the program itself is no thing
  if v == T.everyone then
    for _, name in ipairs(T.order) do begin(T.kinds[name]) end
    local r = {}
    for _, t in ipairs(T.things) do if not t.Gone and t ~= T.main then r[#r + 1] = t end end
    return r
  end
  if T.is_list(v) then return copy(v) end
  if T.is_named(v) then local r = {} for i, k in ipairs(v.order) do r[i] = v.by[k] end return r end
  if T.is_thing(v) and v.Kind.idle then until_begun(v) end
  return { v }
end
local function single(k)
  local l = T.live(k)
  if #l == 0 then T.fail(("There is no `%s` right now."):format(k.shown)) end
  if #l > 1 then T.fail(("There are %d `%s`s. Which one? Use `each %s`, or `it`."):format(#l, k.shown, k.shown)) end
  return l[1]
end
local function all_parts(sort)                                       -- "`count`, `first` and `last`"
  local r = {}
  for name in pairs(sort) do r[#r + 1] = "`" .. name .. "`" end
  table.sort(r)
  return table.concat(r, ", ", 1, #r - 1) .. " and " .. r[#r]
end
-- Who uses `cat.name` waits until the cat has given it, the program's own lines too (the owner, 2026-12-23). Not in a
-- test or a line that stays up to date: those look again.
local function until_given(t, key)
  local me = current
  if not me or me.testing or not t.Kind.has[key] or has(t, key) or settings[key] or me.me == t then return end
  local seen = {}
  while not has(t, key) and not t.Gone do
    local lines = t.Lines                                            -- each time: they may have begun anew
    if not t.Kind.Later[key] and (t.Never[key] or not lines or lines.dead) then return end
    if waits_for(lines, me, seen) then
      local who = me.me == T.main and "The program" or "`" .. me.me.Kind.shown .. "`"
      T.fail(("%s waits for `%s.%s`, and `%s` waits for %s. One of them has to go first.")
        :format(who, t.Kind.shown, key, t.Kind.shown, me.me == T.main and "the program" or who))
    end
    me.awaits = lines; T.frame(); me.awaits = nil
  end
end
-- name: what the person calls it, if it has a name
local function is_nothing(name, key, more)
  T.fail(("%s is nothing, so it has no `%s`%s."):format(name and "`" .. name .. "`" or "This", T.text(key), more or ""))
end
function T.part(v, key, name)
  if T.is_kind(v) then
    -- a thing may have a `count` of its own
    if key == "count" and not (" " .. v.vars .. " "):find(" count ", 1, true) then return #T.live(v) end
    v = single(v)
  end
  if T.is_thing(v) and type(key) == "string" then
    key = lower(key)
    if v.Kind.idle then until_begun(v) end
    until_given(v, key)
    local k = rawget(T.kinds, key .. PART .. v.Kind.name)
    if k and value_of(v, key) == nil then                            -- `it.top`: its own part
      local p = T.own_part(v, k.name)
      if not p then T.fail(("This `%s` has no `%s` right now."):format(v.Kind.shown, key)) end
      return p
    end
  end
  if v == T.nothing then
    -- an item that isn't there, as in Lua (the owner, 2026-12-23)
    if key == "count" then return 0 end
    if type(key) == "number" or key == "first" or key == "last" then return T.nothing end
    is_nothing(name, key)
  end
  if T.is_list(v) then
    if key == "count" then return #v elseif key == "first" then key = 1 elseif key == "last" then key = #v end
    if type(key) ~= "number" then
      T.fail(("A list has no `%s`. It has %s, and each item goes by its number.")
        :format(T.text(key), all_parts(parts.list)))
    end
    local r = v[key]; if r == nil then return T.nothing end return r
  end
  if T.is_named(v) then
    if type(key) == "number" then local x = v.by[T.text(key)]; if x == nil then return T.nothing end return x end
    if key == "count" then return #v.order elseif key == "names" then return T.list(copy(v.order)) end
    T.fail(("What is kept by a name is found with quotes: `.\"%s\"`. All the names are `.names`, "
      .. "how many there are is `.count`."):format(T.text(key)))
  end
  if type(v) == "string" then
    if key == "count" or key == "letters" then
      local l = T.list {} for c in v:gmatch("[%z\1-\127\194-\244][\128-\191]*") do l[#l + 1] = c end
      if key == "count" then return #l end return l
    elseif key == "words" then local l = T.list {} for c in v:gmatch("%S+") do l[#l + 1] = c end return l
    elseif key == "lines" then
      local l = T.list {}
      for c in (v:sub(-1) == "\n" and v or v .. "\n"):gmatch("(.-)\r?\n") do l[#l + 1] = c end
      return l
    -- only what a person calls a number: some Luas read `inf` and `0x10` too
    elseif key == "number" then
      local n = v:match("^%s*(%-?%d+%.?%d*)%s*$") or v:match("^%s*(%-?%.%d+)%s*$")
      -- 92,5 as half of Europe writes it. 1,000 may be a thousand, so that stays a text
      local a, b = v:match("^%s*(%-?%d+),(%d+)%s*$")
      if a and #b ~= 3 then n = a .. "." .. b end
      return n and tonumber(n) or T.nothing
    end
  end
  -- an answer of only digits
  if type(v) == "number" and parts.text[key] and key ~= "number" then
    T.fail(("%s has no `%s`. A text has one, so put it in a text first, like: `code = \"{code}\"`")
      :format(what(v), key)) end
  if type(v) ~= "table" or T.is_time(v) then T.fail(("%s has no `%s`."):format(what(v), T.text(key))) end
  local r = v[key]
  -- the second: a part an app keeps for itself
  if r == nil or type(r) == "table" and not getmetatable(r) and not r.name then
    T.fail(("`%s` has no `%s`."):format(T.text(v), T.text(key)))
  end
  return r
end
-- The lists that things have only because a setting begins so (`start_of`), until a line puts something into one
local as_start = setmetatable({}, { __mode = "k" })
local function changes_in(v) if as_start[v] then as_start[v] = nil end end
local place_in
-- `b.wheel.count`: all wheels of `b`, also if it's one or none
function T.all_of(v, key, name)
  local k = T.is_thing(v) and rawget(T.kinds, key .. PART .. v.Kind.name)
  if k and value_of(v, key) == nil then return (T.own_part(v, k.name, true)) end
  return T.part(v, key, name)
end
function T.at(v, key)                                                -- `prices."apple"`, `prices.(name)`, `bag.(2)`
  if T.is_named(v) then local r = v.by[T.text(key)]; if r == nil then return T.nothing end return r end
  if v == T.nothing and type(key) == "string" and key ~= "count" then return T.nothing end
  return T.part(v, T.is_list(v) and type(key) == "number" and place_in(v, key) or key)
end
-- `box."a".(k)."b" = x`: named: is that key the name of a value of a thing? Gives back what the first one is in now.
-- name: what v is called
function T.put_in(v, keys, named, op, x, name)
  local function go(v, i, name)
    local k = keys[i]
    if i == #keys then return T.put(v, k, op, x) end
    local old
    if named[i] then old = T.part(v, k, name) else old = T.at(v, k) end
    local new = go(old, i + 1, named[i] and (name and name .. "." or "") .. k or nil)
    -- what was read from the host is a copy, so it has to go back
    local s = type(k) == "string" and not T.is_named(v) and settings[lower(k)]
    if new ~= old or s and s.get then if named[i] then T.set(v, k, "=", new) else v = T.put(v, k, "=", new) end end
    return v
  end
  changes_in(v)
  return go(v, 1, name)
end
-- the same, given a value. Gives back what it is in now
function T.put(v, key, op, x)
  -- `times.(3) += 1` counts by the number 3
  if v == T.nothing or T.is_list(v) and #v == 0 then
    v = (type(key) == "string" or op ~= "=") and T.named() or T.list {} end
  if T.is_list(v) and type(key) == "string" then
    T.fail(("This is a list, so its items go by number, like `.1`, and not by \"%s\"."):format(key)) end
  if not T.is_named(v) then T.set(v, key, op, x) return v end
  key = T.text(key)
  local was = T.at(v, key)
  -- `count.(word) += 1` counts from 0; what was given as `nothing` is a list
  if v.by[key] == nil and (op == "+" or op == "-") and type(x) == "number" then was = 0 end
  local new = op == "=" and T.copy(x) or op ~= "=" and T.math(was, op == "+" and "+=" or op, x)
  if v.by[key] == nil then v.order[#v.order + 1] = key end
  v.by[key] = new
  return v
end
-- A value every thing has keeps its sort: what it is at the start is what it stays. The kit knows which that is.
-- Gives the value to keep
function T.fits(key, v)
  local setting = settings[key]
  if not setting then T.fail(("There is no `%s` here."):format(key)) end      -- a built program, run without its app
  return setting.fits(v)
end
-- The program itself may give a name like `x` any value: there it is a name of the person's own
function T.fits_on(t, key, v)
  if t == T.main then return v end
  return T.fits(key, v)
end
-- `bag.first`, `bag.last`, and a number that was counted together from parts
function place_in(l, key)
  if key == "first" then return 1 elseif key == "last" then return math.max(#l, 1) end
  return type(key) == "number" and T.meant(key) or key
end
function T.set(v, key, op, x, name)
  local targets = T.is_kind(v) and T.live(v) or { v }
  for _, t in ipairs(targets) do
    if T.is_named(t) then T.part(t, key) T.fail(("`%s` can't be changed. It follows what is in here."):format(key)) end
    if t == T.nothing and name then is_nothing(name, key, " to change") end
    if not (T.is_thing(t) or T.is_list(t)) then T.fail(("%s has no `%s` to change."):format(what(t), T.text(key))) end
    if T.is_list(t) then key = place_in(t, key); changes_in(t) end
    if T.is_list(t) and (type(key) ~= "number" or key < 1 or key > #t + 1 or key ~= math.floor(key)) then
      T.fail(("This list has %d items, so there is no number %s to change."):format(#t, T.text(key))) end
    local mine = T.is_thing(t)
    if mine and t.Kind.idle then until_begun(t) end
    if mine and type(key) == "string" then key = lower(key) end
    local new = op == "=" and T.copy(x) or op ~= "=" and T.math(T.part(t, key), op == "+" and "+=" or op, x)
    if mine and settings[key] then new = T.fits_on(t, key, new) end
    t[key] = new
  end
end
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
  work = work + count / ITEMS
  return r
end
T.copy = own_copy
-- what a thing has of a setting as long as nobody gave it any. Of a list each gets one of its own
local function start_of(s)
  local v = own_copy(s.start)
  if v ~= s.start then as_start[v] = true end
  return v
end
function T.is_start(v, s)
  return v == s.start or as_start[v] == true and T.same(v, s.start)      -- an app may have put something in
end
local function whole(n)                                              -- past 1.8e308 a number has no digits any more
  if n ~= n or n == math.huge or n == -math.huge then T.fail("This number got too big to count with.") end
  return n
end
function T.minus(v)
  if type(v) == "number" then return -v elseif T.is_time(v) then return each_amount(v, function(n) return -n end) end
  T.fail(("Can't take the minus of %s."):format(what(v)))
end
local function by_zero(n) if n == 0 then T.fail("Nothing can be divided by 0.") end return n end
-- op `+=` is for `total += x`: a text never makes a text of a number (the owner, 2026-12-23). `"Points: " + 5` is
-- another thing: that is a text already
function T.math(a, op, b)
  local ta, tb = type(a), type(b)
  if ta == "number" and tb == "number" then
    -- Lua 5.3 and later wrap whole numbers round; this way all count alike
    a = a + 0.0
    if op == "+" then a = plus(a, b)
    elseif op == "-" then a = plus(a, -b)
    elseif op == "*" then a = a * b
    elseif op == "+=" then a = plus(a, b)
    elseif op == "/" then a = a / by_zero(b)
    else
      if a == 0 and b < 0 then by_zero(a) end
      if a < 0 and b ~= math.floor(b) then
        T.fail(("%s is below 0, so it only has whole powers, and this one is %s."):format(T.text(a), T.text(b))) end
      a = maths.power(a, b)
    end
    if a - a ~= 0 then whole(a) end
    return a
  end
  local adds = op == "+="
  if adds then
    if ta == "number" and tb == "string" then
      T.fail(("%s can't be added to a number. If there is a number in it, `.number` gives it."):format(what(b))) end
    op = "+"
  end
  if op == "^" then T.fail(("`^` is for two numbers, and this has %s."):format(what(ta == "number" and b or a))) end
  if T.is_time(a) and T.is_time(b) then
    if op == "/" then return seconds(a) / by_zero(seconds(b)) end
    local k = op == "+" and 1 or op == "-" and -1
    if k then
      local r = each_amount(a, function(n) return n end)
      for unit, n in pairs(b) do r[unit] = plus(r[unit] or 0, k * n) end
      return r
    end
  end
  if op == "*" and ta == "number" and T.is_time(b) then a, b, tb = b, a, "number" end
  if T.is_time(a) and tb == "number" and (op == "*" or op == "/") then
    local k = op == "*" and b or 1 / by_zero(b); return each_amount(a, function(n) return whole(n * k) end)
  end
  if T.is_named(a) and op == "-" then                                -- by its name
    local r, gone = T.named({}, {}), T.text(b)
    for _, k in ipairs(a.order) do if k ~= gone then r.order[#r.order + 1] = k; r.by[k] = a.by[k] end end
    return r
  end
  if T.is_named(a) and op == "+" then T.fail("What goes in here needs a name, like: `prices.\"apple\" = 5`") end
  -- `n + 1` with nothing in n is no list of one
  if T.is_list(a) or a == T.nothing and (adds or op == "-" or tb ~= "number") then
    local r = T.list(copy(a))
    if op == "+" then r[#r + 1] = T.copy(b); return r end
    if op == "-" then for i, x in ipairs(r) do if T.same(x, b) then table.remove(r, i) break end end return r end
  end
  if op == "+" and (ta == "string" or tb == "string") and ta ~= "table" and tb ~= "table" then
    return T.text(a) .. T.text(b)
  end
  local counts = op ~= "+" and (ta == "string" or tb == "string") and ta ~= "table" and tb ~= "table"
  local hint = ""
  if counts then
    hint = " A text can't be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`"
  elseif ta == "string" or tb == "string" then hint = ' To join texts, put them in one: "{a} {b}"'
  elseif T.is_time(a) or T.is_time(b) then hint = " Give both a unit, like 2s." end
  T.fail(("Can't do %s %s %s.%s"):format(what(a), op, what(b), hint))
end
function T.compare(a, op, b)
  if T.is_time(a) and T.is_time(b) then a, b = seconds(a), seconds(b) end
  if type(a) ~= "number" or type(b) ~= "number" then
    T.fail(("Can't compare %s with %s using `%s`."):format(what(a), what(b), op)) end
  if op == "<" then return a < b and not maths.level(a, b) end
  if op == ">" then return a > b and not maths.level(a, b) end
  if op == "<=" then return a <= b or maths.level(a, b) end
  return a >= b or maths.level(a, b)
end
local function yes_or_no(v) return type(v) == "string" and (lower(v) == "yes" or lower(v) == "no") end
function T.same(a, b)
  if T.is_kind(a) then a, b = b, a end
  if T.is_kind(b) and T.is_thing(a) then return a.Kind == b end
  if T.is_time(a) and T.is_time(b) then a, b = seconds(a), seconds(b) end
  if a == T.nothing or b == T.nothing then
    local o = a; if a == T.nothing then o = b end                    -- not `and … or`: b may be `no`
    return o == T.nothing or (T.is_list(o) and #o == 0) or (T.is_named(o) and #o.order == 0)
      or (T.is_thing(o) and o.Gone == true)
  end
  if T.is_named(a) and T.is_named(b) then
    if #a.order ~= #b.order then return false end
    for _, k in ipairs(a.order) do if b.by[k] == nil or not T.same(a.by[k], b.by[k]) then return false end end
    return true
  end
  if T.is_list(a) and T.is_list(b) then
    if #a ~= #b then return false end
    for i = 1, #a do if not T.same(a[i], b[i]) then return false end end
    return true
  end
  return a == b or type(a) == "number" and type(b) == "number" and maths.level(a, b)
end
-- `if answer is yes`, with `yes` or `no` typed right there. A text is never a yes or no, nor a number: that is an
-- answer, but maybe the quotes weren't meant
function T.same_yes(a, b)
  if yes_or_no(a) and type(b) == "boolean" then
    remark(("This is the text \"%s\", and a text needs quotes. Compare it with \"%s\"."):format(a, a)) end
  return T.same(a, b)
end
-- `if answer is "5"`, with a number or its text typed right there
function T.same_number(a, b)
  if type(a) == "number" and type(b) == "string" and T.text(a) == b then
    remark(("This is the number %s, and \"%s\" in quotes is a text. Leave out the quotes."):format(b, b)) end
  if type(a) == "string" and type(b) == "number" and T.text(b) == a then
    remark(("This is the text \"%s\", and %s without quotes is a number. Compare it with \"%s\"."):format(a, a, a)) end
  return T.same(a, b)
end
function T.has(a, b)
  if type(a) == "string" then return a:find(T.text(b), 1, true) ~= nil end
  if T.is_named(a) then return a.by[T.text(b)] ~= nil end
  if not (T.is_list(a) or a == T.nothing) then
    T.fail(("`has` looks inside a list, and this is %s."):format(what(a))) end
  for _, x in ipairs(a) do if T.same(x, b) then return true end end
  return false
end
function T.test(v)
  if v == true or v == false then return v end
  T.fail(("A test is a yes or no, and this is %s. Compare it with something, like: is, >, <"):format(what(v)))
end
function T.number(v)
  if type(v) ~= "number" then T.fail(("This needs a number, and it is %s."):format(what(v))) end
  return v
end

-- ---------------------------------------------------------------- the clock. Every running set of lines is a task.
-- `time` and `rest`: its moment, how far its lines are. `wake`: when it goes on, whole flicks as `time`
local FAR = math.huge                                                -- it waits for something else than the time
-- When the next task is due, or before that: one that was killed may still be counted. So nobody has to ask all of them
-- to know that nothing is. Whoever changes `wake` says so here.
local due = FAR
-- The first moment of a new program, as long as nobody knows whether it is right (replace.lua). Only tasks that began
-- in it go on then. fresh: the things that began in it
local trial
local function wake_at(t, at) t.wake = at; if at < due then due = at end end
local function spawn(me, fn, parent, ...)
  local args, n = { ... }, select("#", ...)
  local time, rest = T.clock, 0
  if current then time, rest = current.time, current.rest end
  -- begins: the thing whose first lines these are, or are a part of
  local t = { me = me, time = time, rest = rest, kids = {}, fn = fn, trial = trial,
    begins = current and current.begins == me and me or nil }
  wake_at(t, time)
  t.co = coroutine.create(function() fn(me, unpack(args, 1, n)) end)
  if parent then parent.kids[#parent.kids + 1] = t; t.parent = parent end
  T.tasks[#T.tasks + 1] = t                                          -- so they stand in the order in which they began
  return t
end
local function kill(t)
  t.dead = true
  if t.waiter then wake_at(t.waiter, T.clock); t.waiter = nil end
  for _, k in ipairs(t.kids) do if not k.dead then kill(k) end end
end
-- the same thing on the same line is told once, also when only its numbers or texts differ. Where there are no
-- lines (see where.lua): the same of the same thing. me: that one, if no task says it
local told = {}
local AGAIN = "`%s` does itself more than 1000 times, one inside the other, and that is too deep. "
  .. "To do something many times, use `repeat`."
function T.fault(detail) T.hear("bug", detail); return "Tell itself went wrong here. It isn't your mistake." end
-- the same for a word of an app, a unit, or all of an app: gives what the person reads. detail: for who wrote the app
function T.broken(name, detail)
  T.hear("bug", detail)
  return ("Something went wrong in `%s` itself. It isn't your mistake."):format(name)
end
-- a mistake Lua found, in Tell's words. at: the task it happened in, which knows what was being done
local function own_words(message, at, found)
  if limits.no_memory(message) then return TOO_BIG end
  if limits.too_deep(message) and at.word then return AGAIN:format(at.word) end
  local w, trace = at.app, found and found.trace or ""
  if not w then return T.fault(message .. "\n" .. trace) end
  return T.broken(w.name, ("%s, word `%s`: %s\n%s"):format(w.app, w.name, message, trace))
end
local function problem(message, found, at, line, me)             -- found: see `where` in where.lua
  local from, to, typed = nil, nil, nil
  if mistake_kind(message) then from, to, typed = message.from, message.to, message.line end
  if mistake_kind(message) then message = message.text:gsub("^%l", string.upper)
  else message = own_words(tostring(message), at or OUTSIDE, found) end
  line = from and typed or line or found and found.line or typed
  local kind = not places.programs[#places.programs].line and (at and at.me or me or T.main).Kind
  local where = line or kind and kind.name
  -- `x` may be another number each time
  local key = tostring(where) .. "\0" .. message:gsub('"[^"]*"', '""'):gsub("%-?%d[%d.]*", "0")
  if told[key] then return end
  told[key] = true
  T.hear("problem", sources.place(T.program.parts or {}, line, message, from, to))
end
-- What was remarked while this program ran, for each line only once:
--   places: source -> line of it -> the text. Where there are no lines (see where.lua) nothing
--   had: the lines of the program that had theirs, or the texts
--   said_no: the lines of the program whose `if` or `repeat while` said no, see `T.said_no`
local remarked
local function first_time(all, key)
  local was = all[key]
  all[key] = true
  return not was
end
-- Something can be done, but maybe wasn't meant, and that shows only now. It is asked often, also in tests, so it only
-- looks where it is, and makes no trace. A line that is no longer in the program gets none
function remark(text)
  local level, line, source, at = 2, nil, places.place_at(2)
  while source do
    local seen = remarked.places[source] or {}
    remarked.places[source] = seen
    if seen[at] then return end
    local said = places.line_at(source, at)
    if said then
      seen[at], line = text, said.line
      if not line and not said.unsure then return end
      break
    end
    level = level + 1
    source, at = places.place_at(level)
  end
  if first_time(remarked.had, line or text) then
    T.hear("remark", sources.place(T.program.parts or {}, line, text)) end
end
-- An `if` or `repeat while` that looks only once, right at the start, at something that changes by itself, said no, and
-- no `else` did its lines. So somebody may wonder why nothing happens. place: one of `places` with that line. Gives no
function T.said_no(place)
  if first_time(remarked.said_no, place.line) then
    local r = T.program.once and T.program.once[place.line]          -- one that was made ready has none
    if r then T.hear("remark", r.line, r.text, r.from, r.to) end
  end
  return false
end
-- Another program has come, and some lines may be the same and go on: what was remarked about them while they ran is
-- told again, for a host has forgotten it. before: `remarked` until then, in the program `old`. Gives { line, text,
-- from, to } of each, from top to bottom
local function still_remarked(before, old)
  local r, program = {}, T.program
  local function add(at, line, text, from, to)
    r[#r + 1] = { at = at, line = line, text = text, from = from, to = to } end
  for source, seen in pairs(before.places) do for at, text in pairs(seen) do
    local said = places.line_at(source, at)
    if said and said.line then
      remarked.places[source] = remarked.places[source] or {}
      remarked.places[source][at] = text
      if first_time(remarked.had, said.line) then
        add(said.line, sources.place(program.parts or {}, said.line, text)) end
    end
  end end
  for line in pairs(before.said_no) do
    local now = places.moved_to(old, line)
    local m = now and program.once and program.once[now]
    if now then remarked.said_no[now] = true end
    if m then add(now, m.line, m.text, m.from, m.to) end
  end
  table.sort(r, function(a, b) return a.at < b.at or a.at == b.at and a.text < b.text end)
  return r
end
-- Those the compiler found, as soon as the program is there, but for those with `once`: `T.said_no` tells them. One
-- that was made ready has none. again: what `still_remarked` gave
function T.tell_remarks(program, again)
  for _, all in ipairs { program.remarks or {}, again or {} } do
    for _, r in ipairs(all) do if not r.once then T.hear("remark", r.line, r.text, r.from, r.to) end end end
end
-- found: `T.trace()` from where it went wrong
function T.problem(message, found) problem(message, found, current) end

-- A test is asked again and again, and so is a live line: what takes time can't stand in one. Outside any task there is
-- no time to take, and a test inside one has `testing`, the test itself.
local TAKES_TIME = "This takes time, so it can't stand in a test or in a line that stays up to date. "
  .. "Do it first and give what comes back a name."
local function has_time() if not current or current.testing then throw("takes time", TAKES_TIME) end end
-- the test is what has to change, not the word it uses
local function test_line(bad, test) if mistake_kind(bad) == "takes time" then return places.begins(test) end end
T.has_time = has_time                                                -- for a word that does something before it waits
local function sleep(at, rest)                                       -- and then these lines are exactly there
  local task = current
  wake_at(task, at); coroutine.yield()
  task.time, task.rest = at, rest
end
local function turn() sleep(current.time, current.rest) end          -- everything else due at this moment goes first
-- An app's moments: made here, and never changed
function T.moment()                                                  -- where the lines are that run now
  local at, rest = T.now, 0
  if current then at, rest = current.time, current.rest end
  return setmetatable({ at = at, rest = rest }, Moment)
end
function T.later(from, length)                                       -- the moment a time after that one
  local at, rest = moment.later(from.at, from.rest, flicks(length))
  return setmetatable({ at = at, rest = rest }, Moment)
end
function T.wait_until(till) has_time(); sleep(till.at, till.rest) end
function T.set_moment(till) current.time, current.rest = till.at, till.rest end      -- they took until then
-- the next step, for what goes on with the picture
local step = 0                                                       -- which one `T.now` is, from 0
local function step_at(n) return moment.whole(n * T.TICK) end
-- The next one after this moment. A new program may take over just where a step falls that is still to come, and that
-- one is this moment. A flick more is still the same, see `do_moment`
local function next_frame()
  local n = step + 1
  if step_at(n) <= T.clock + 1 then n = n + 1 end
  return step_at(n)
end
function frame() wake_at(current, next_frame()); coroutine.yield(); current.time, current.rest = T.now, 0 end
function T.frame() has_time(); frame() end
function T.wait(d)
  has_time()
  if not T.is_time(d) then T.fail(("Wait needs a time, like 2s, and this is %s."):format(what(d))) end
  local length = flicks(d)
  if length < 0 then T.fail(("Wait can't go back in time, and this is %s."):format(T.text(d))) end
  sleep(moment.later(current.time, current.rest, length))
end
-- the time of an `every`, looked at before each round
function T.pace(d)
  if not T.is_time(d) then T.fail("Every needs a time, like: every 2s") end
  if seconds(d) <= 0 then T.fail(("Every needs a time above 0s, and this is %s."):format(T.text(d))) end
  return d
end
-- for an app that waits for something: `dead` when nobody waits any more
function T.task() return current end

-- the others get their turn, but who began these lines still waits for them
local function breath() local task = current; task.breath = true; frame(); task.breath = nil end
local began                                                          -- a long calculation lets everything else breathe
function T.long()
  work = work + 1
  if work < 1000 then return end
  local patient = T.patience
  patient.worked(work)
  work = 0
  local says = patient.ask(began, current and coroutine.running() == (current.within or current.co))
  if says == "give way" then
    local it = T.it                                                  -- others ask in between
    breath()
    T.it, began = it, patient.now()
  elseif says == "give up" then
    throw("too much", ("This has been going round for %s without an end."):format(patient.most))
  end
end
function T.mark() has_time(); return current.time end
function T.breathe(t0) if current.time <= t0 then T.frame() end end
-- Its first lines wait or are over. What they gave is noted: `replace` holds a value against that, to see whether it
-- changed since. A setting is noted at their first wait, given or not, and any other value at the wait after it was
-- given first: a clock (`t += 1` after a wait) has changed. One that stays keeps its note: the same lines give it.
-- `Since` of a thing has, if programs can be replaced:
--   first: value -> what was noted. new: given and not noted yet. settled: did they come to a wait?
--   born: setting -> { v, outer }, what an app gave it before its lines ran
--   maker: the thing whose lines brought it, or no. alone: it came by itself
--   program: the one its lines are from
local function noted(v)                                              -- a copy, and never a mistake
  if v == nil then return T.nothing end
  local ok, r = limits.through(pcall(T.copy_all, v, 0))
  if ok then return r end
  return UNKNOWN                                                     -- too big for a copy
end
local function settle(t)
  local since, stays = t.Since, t.Stays
  local first = since.first
  if not since.settled then
    since.settled = true
    for k in pairs(settings) do if first[k] == nil then first[k] = noted((value_of(t, k))) end end
  end
  if next(since.new) then
    for k in pairs(since.new) do first[k] = noted(rawget(t, k)) end
    since.new = {}
  end
  for _, k in ipairs(stays and letters.sorted(stays) or NONE) do
    local e = stays[k]
    if e.stay then hand_back(t, k, e) elseif t.Lines.dead or t.Never[k] then stays[k] = nil end
  end
  if stays and next(stays) == nil then t.Stays, t.Rare = false, t.Own ~= false end
end
local run
function run(t)
  local before = current
  -- after a real wait it isn't in the ones that told it any more
  if not before and t.started and not t.breath then t.tolds = 0 end
  t.started, t.fresh = true, nil
  -- in how many others it runs right now. After a wait it isn't in the one that began it any more
  t.inside = before and (before.inside or 0) + (before.tries or 0) + 1 or 1
  current = t
  if t.wake > t.time then t.time, t.rest = t.wake, 0 end
  local was, done = began, work
  began, work = T.patience.now(), 0
  local ok, err = coroutine.resume(t.co)
  current = before
  -- for the lines it runs in, this was all one calculation
  if before then began, work = was, done + work end
  if not ok and t.catch then kill(t); t.broken, t.wrong = true, { err }
  -- the lines it started end with it
  elseif not ok then
    kill(t); t.broken = true
    limits.through(ok, err)
    local found = places.where(err, t.co)
    -- a word of an app, and here is the one who told it
    if not found.line and before then found.line = places.line_in() end
    problem(err, found, t, t.testing and test_line(err, t.testing))
  end
  if coroutine.status(t.co) == "dead" then t.dead = true end
  local me = t.me
  if me.Since and me.Lines == t and not t.breath then settle(me) end
  local w = t.waiter
  -- who began it goes on right away, and then who began that one: no time goes by
  if w and (t.dead or not t.breath) then
    t.waiter = nil
    w.wake, w.time, w.rest = t.time, t.time, t.rest
    if not w.dead then run(w) end
  end
end
-- a test, and what it is about. Inside a task: it may take a breath, which Lua 5.1 can't do inside a pcall, and
-- the task tells its own mistakes
local function look(cond)
  T.it = nil
  local task = current
  if task then task.testing = cond end
  -- T.test is inside it: only the program's own lines have a line to tell
  local v = cond()
  if task then task.testing = nil end
  return v, T.it == nil and T.nothing or T.it
end
-- before the test of an `if`, and after it: what it found
function T.look_anew() T.it = nil; return true end
function T.found(before) if T.it ~= nil then return T.it end return before == nil and T.nothing or before end
-- forgets the word that was done last outside any task
local function outside() OUTSIDE.deep, OUTSIDE.word, OUTSIDE.app, OUTSIDE.typed = 0, nil, nil, nil end
-- one function for all tests: every thing asks several at each look
local asked_at
local function keep_place(bad) if bad ~= NOT_YET then asked_at = places.where(bad) end return bad end
-- the same outside any task: no breath, and a mistake comes back as the third: what it is and where. In LuaJIT there
-- is no room left to look when a word of an app did itself without an end: then it is the line where the test begins
local function ask(cond)
  if OUTSIDE.word or OUTSIDE.app then outside() end                  -- each word puts one of them there
  T.it = nil
  local ok, v = xpcall(cond, keep_place)
  if ok then return v, T.it == nil and T.nothing or T.it end
  limits.through(ok, v)
  OUTSIDE.typed = nil                                                -- the word whose place it was isn't done any more
  if v == NOT_YET then return false end
  local found = asked_at or { line = places.begins(cond) }
  asked_at = nil
  return false, nil, { v, found }
end
local peeked = setmetatable({}, { __mode = "k" })                    -- the functions that had their mistake told
-- for an app: what a function from the program gives right now, asked outside any task
function T.peek(fn)
  local it, before, found = T.it, current, nil
  local was, done, app, typed = began, work, OUTSIDE.app, OUTSIDE.typed
  current, began, work = nil, T.patience.now(), 0
  outside()
  local ok, v = xpcall(fn, function(bad)
    if bad ~= NOT_YET and not peeked[fn] then
      found = places.where(bad, nil, before == nil and mistake_kind(bad) == "takes time") end
    return bad
  end)
  if not ok and v ~= NOT_YET and not peeked[fn] and not limits.stopped(v) then
    peeked[fn] = true
    problem(v, found or { line = places.begins(fn) })
  end
  current, T.it, began, work = before, it, was, done                 -- as if nobody had asked
  limits.through(ok, v)
  if typed ~= nil then OUTSIDE.app, OUTSIDE.typed = app, typed end   -- a word that a test does goes on
  if ok then return v end
end
-- the lines of a `while`, again and again, without losing time
local function going(me, cond, fn)
  return function(_, it)
    while true do
      current.last = nil
      local t0 = T.mark()
      fn(me, it); T.breathe(t0)
      current.last = true; turn()
      local yes, now_it = look(cond)
      if not yes then return end
      it = now_it
    end
  end
end
function T.during(me, cond, fn)
  has_time()
  local yes, it = look(cond)
  if not yes then return end
  local t = spawn(me, going(me, cond, fn), current, it); t.last = true
  -- inside a `try`, what goes wrong in these lines goes to its `else`
  t.catch = current.trying
  t.trying = current.trying
  -- a word that does itself inside its own `while` starts a new task each time, so how deep it is goes along
  t.deep, t.word, t.whiles = current.deep, current.word, (current.whiles or 0) + 1
  if t.whiles > NESTED_MOST then
    kill(t)
    throw("too much", ("`%s` does itself again inside its own `while`, more than %d deep, and that is too much "
      .. "for the computer. To go on and on, use `repeat`."):format(tostring(current.word or "while"), NESTED_MOST))
  end
  current.held = current.held or {}; table.insert(current.held, t)
  local function done()
    for i = #current.held, 1, -1 do if current.held[i] == t then table.remove(current.held, i) end end
  end
  while not t.dead do
    T.frame()
    if not t.dead and not look(cond) then done() kill(t) return end
  end
  done()
  if t.wrong then error(t.wrong[1], 0) end
  current.time, current.rest = t.time, t.rest
end
-- The lines of a `try`: gives back yes and what they gave, or no and what went wrong, in Tell's words. They run in a
-- coroutine of their own, because Lua 5.1 can't wait inside a pcall; when they wait, this waits.
function T.try(fn)
  local at, co = current or OUTSIDE, coroutine.create(fn)
  local within, tried, deep, word, testing = at.within, at.trying, at.deep, at.word, at.testing
  local app, typed = at.app, at.typed
  local held, tries, goes_on = #(at.held or {}), at.tries or 0, at.goes_on
  if (at.inside or 0) + tries >= NESTED_MOST then
    throw("too much", ("`try` is in itself more than %d deep here, and that is too much for the computer. "
      .. "Put the `try` around the first `%s`, not in it."):format(NESTED_MOST, tostring(word or "try")))
  end
  -- each is a coroutine in a coroutine, and Lua takes some 195 of those
  at.tries = tries + 1
  at.trying = true
  local ok, a, b
  while true do
    at.within = co
    ok, a, b = coroutine.resume(co)
    at.within = within
    if coroutine.status(co) == "dead" then break end
    coroutine.yield()
  end
  at.trying, at.tries = tried, tries
  if ok then return true, a, b end
  at.goes_on = goes_on
  -- the lines of a `while` in it stop too
  for i = #(at.held or {}), held + 1, -1 do kill(at.held[i]); at.held[i] = nil end
  -- a limit of the computer isn't for an `else`: what it did so far would be half
  if mistake_kind(a) == "too much" then error(a, 0) end
  limits.through(ok, a)
  a = mistake_kind(a) and a.text or own_words(tostring(a), at, places.where(a, co))
  -- what was being done when it went wrong isn't any more
  at.deep, at.word, at.testing, at.app, at.typed = deep, word, testing, app, typed
  return false, a
end
local function add_rule(me, r)                                        -- `Rules` is no as long as it has none
  me.Rules = me.Rules or {}
  r.asks = r.cond
  table.insert(me.Rules, r)
end
function T.rule_when(me, cond, fn, gate) add_rule(me, { cond = cond, fn = fn, gate = gate }) end
function T.rule_while(me, cond, fn, gate) add_rule(me, { cond = cond, fn = fn, lasts = true, gate = gate }) end
function T.rule_every(me, time, fn, gate)                                  -- time: a function, asked before each round
  local t = spawn(me, function()
    while true do
      T.wait(time()); spawn(me, fn)
      -- its lines go first: they may change the time
      current.last = true; turn(); current.last = nil
    end
  end)
  if not started or not can_begin(gate, nil, nil, me) then t.wake = FAR; T.hold(t, gate) end
end
local function rule_broke(me, r, bad)                                -- its test had a mistake
  -- it would take as long again at each step
  if mistake_kind(bad[1]) == "too much" then r.too_long = true end
  if r.told then return end
  r.told = true
  problem(bad[1], bad[2], nil, test_line(bad[1], r.cond), me)
  -- from now on nobody has to know where it goes wrong, and to find that may take a while
  function r.asks()
    local ok, v = limits.through(pcall(r.cond))
    return ok and v
  end
end
local function check(me)
  local rules = me.Rules
  for i = 1, #rules do
    local r = rules[i]
    -- as soon as it may begin once, it isn't asked again
    if r.gate and can_begin(r.gate, nil, nil, me) then r.gate = nil end
    if not r.gate and not r.too_long then
      local yes, it, bad = ask(r.asks)
      if bad then rule_broke(me, r, bad) end
      if r.stopped then
      elseif r.lasts then
        -- its lines had a mistake, so they aren't started again
        if r.task and r.task.broken then r.stopped, yes = true, false end
        if yes then
          if not r.task or r.task.dead then r.task = spawn(me, going(me, r.cond, r.fn), nil, it); r.task.last = true end
        elseif r.task then kill(r.task); r.task = nil end
      else
        if yes and (not r.was or it ~= r.it) then spawn(me, r.fn, nil, it).rule = r end
        r.was, r.it = yes, it
      end
    end
  end
end
-- In the trial of a new program: does a test of one that goes on break now? Nothing else is done
local function only_ask(me)
  for _, r in ipairs(me.Rules) do if not r.gate and not r.too_long then
    local _, _, bad = ask(r.asks)
    if bad then rule_broke(me, r, bad) end
  end end
end
local function check_in_trial(things)
  for i = 1, #things do
    local me = things[i]
    if me.Rules and not me.Gone then if trial.fresh[me] then check(me) else only_ask(me) end end
  end
end
local function check_all()
  -- patience begins here, not with the last task that ran
  began, work = T.patience.now(), 0
  -- Those that a test brings are looked at the next time. The list itself is another one only after a step
  local things = T.things
  if trial then return check_in_trial(things) end
  for i = 1, #things do
    local me = things[i]
    if me.Rules and not me.Gone then check(me) end
  end
end
local function begins_later(kind)
  for _, k in ipairs(unbegun) do if k == kind then return end end
  unbegun[#unbegun + 1] = kind
end
-- each `every` that hasn't begun: its task, and its gate
local held = {}
function T.hold(task, gate) held[#held + 1] = { task = task, gate = gate } end
local function all_begin()
  -- that isn't a wait, so what uses their values isn't due yet
  calculates = at_first and not opening.dead and opening.breath and not opening.goes_on; at_first = calculates
  started = true
  local more
  repeat                                                             -- one that begins may be what another waits for
    more = false
    local all = unbegun
    unbegun = {}                                                     -- what an app puts there meanwhile goes in too
    for _, kind in ipairs(all) do
      if not kind.begun or kind.idle then
        local begun, idle, yes = kind.begun, kind.idle, can_begin(kind.gate, kind)
        if yes then
          begin(kind)
          more = more or kind.begun ~= begun or kind.idle ~= idle
        end
        if not yes or kind.idle then begins_later(kind) end
      end
    end
  until not more or not unbegun[1]
  for i = #held, 1, -1 do
    local h = held[i]
    if h.task.dead or can_begin(h.gate, nil, nil, h.task.me) then
      h.task.time, h.task.rest = T.clock, 0
      wake_at(h.task, T.clock)
      table.remove(held, i)
    end
  end
  check_all()
end
-- Lines that start each other without time going by would never end. The most rounds any program in apps/ and tests/
-- has in one moment is 4 (measured 2026-12-23). What is this near still counts as the same moment, or `every 0.001ms`
-- would hang too: a thousandth of 1/60 s, chosen 2026-12-23.
local NEAR = moment.SECOND / 60000
local ROUNDS = 1000
-- the lines that were just started end, and nothing starts them again
local function endless(ready, said)
  for _, t in ipairs(ready) do
    -- these were busy already: they go on in the next tick
    if t.started then wake_at(t, next_frame())
    else
      kill(t)
      if t.rule then t.rule.stopped = true end
      if not said and (t.rule or t.word_name) then
        said = true
        local who = t.rule and "This `when` happens again and again"
          or ("`%s` starts again and again"):format(t.word_name)
        problem(T.mistake("told", who .. " and no time goes by. Put a `wait` in it."), nil, t, places.begins(t.fn))
      end
    end
  end
  return said
end
-- How time goes on. `reached`: all before it is done, and nothing can happen there any more. next_step: when the next
-- work of a step is due: at `T.now`, or one later if that is done. happened: { at, fn }, in their order, what comes
-- from outside. sent: what came without a time. from, rounds, said: since when it goes round and no time goes by, how
-- often, and was that told. Whoever runs it may send something before the program begins: `begins` is told before that
local reached, next_step, happened, sent, from, rounds, said = nil, nil, {}, {}, nil, nil, nil
local function begin_time()
  T.now, T.clock, due, step, next_step = 0, 0, FAR, 0, step_at(1)
  reached, from, rounds, said = 0, -FAR, 0, false
end
begin_time()
-- One round of what is due up to then. At one moment `when`, `every` and the rest go first, then each `while`
local function round(till)
  local ready, last, first, soon = {}, {}, FAR, FAR
  for _, t in ipairs(T.tasks) do if not t.dead and (not trial or t.trial == trial) then
    local wake = t.wake
    if wake > till then soon = math.min(soon, wake)
    else
      first = math.min(first, wake)
      if t.last then last[#last + 1] = t else ready[#ready + 1] = t end
    end
  end end
  if #ready == 0 then ready, last = last, ready end
  if #last > 0 then soon = first end                                 -- they come in the next round
  due = soon
  if #ready == 0 then return end                                     -- what was due was killed
  if first - from < NEAR then rounds = rounds + 1 else from, rounds, said = first, 0, false end
  if rounds > ROUNDS then said = endless(ready, said) or said end
  for _, t in ipairs(ready) do if not t.dead and t.wake <= till then run(t) end end
  all_begin()
end
local function living(list, gone)                                    -- those that ended go
  local r = {}
  for _, x in ipairs(list) do if not x[gone] then r[#r + 1] = x end end
  return r
end
-- When something comes next: what is due, what happened, or a step
local function coming()
  local a = happened[1]
  return math.min(due, next_step, a and a.at or FAR)
end
-- All of one moment, in this order: what was sent, what happened from outside just then, one look at the tests, what is
-- due, and the work of the step if one falls there. Two lengths that are the same, reached in two ways, may round to
-- both sides: so what is due one flick later is due now.
local function do_moment(at)
  if at > T.now then
    step, T.now = step + 1, next_step
    if T.before_step then T.before_step() end
  end
  T.clock = math.max(T.clock, at)
  if sent[1] then
    local now = sent
    sent = {}
    for _, fn in ipairs(now) do fn(T) end
  end
  local a, is_step = happened[1], at == next_step
  local looks = is_step
  while a and a.at <= at do
    table.remove(happened, 1)
    a.fn(T)
    a, looks = happened[1], true
  end
  if looks then all_begin() end
  while due <= at + 1 do round(at + 1) end
  if not is_step then return end
  T.tasks, T.things = living(T.tasks, "dead"), living(T.things, "Gone")
  next_step = step_at(step + 1)
  if T.after_step then T.after_step() end
end
-- what still goes wrong is told too, never thrown at the host
local function safe(fn)
  local found
  local ok, err = xpcall(fn, function(bad) found = places.where(bad); return bad end)
  if ok then return end
  -- stopped in the middle: what was due just then still is, if the host goes on
  if limits.stopped(err) then current, due = nil, T.clock; error(err, 0) end
  problem(err, found, current); current = nil
end
local function do_before(time) while true do
  local at = coming()
  if at >= time then return end
  do_moment(at)
end end
-- How a host goes on. All times here are its own, in flicks, taken to the nearest whole one: for sample n
-- `n * T.SECOND / rate`, always from the count. It may cut time as it likes, the same comes out.
local function there() return math.max(reached, T.clock) end        -- in the middle of a piece: the moment that is done
local function not_back(time)
  time = moment.whole(time)
  if time < T.began + there() then
    error(("This program is at %.0f already, so nothing can go on or happen at %.0f.")
      :format(T.began + there(), time), 0)
  end
  return time - T.began
end
-- Does all that is due before that time, and is there then. What is due just there comes with the next piece, so
-- something may still happen there.
function T.go_to(time)
  time = not_back(time)
  if coming() < time then safe(function() do_before(time) end) end
  reached = time
end
function T.step() T.go_to(T.began + next_step + 1) end                  -- goes on to just after the next step
-- fn(T): what happens then, from outside, and all tests are looked at right then. Without a time it is there when the
-- program goes on, and whatever comes first finds it: so what was clicked is where it was seen.
function T.happens(time, fn)
  if not time then sent[#sent + 1] = fn return end
  time = not_back(time)
  local i = #happened
  while i > 0 and happened[i].at > time do i = i - 1 end
  table.insert(happened, i + 1, { at = time, fn = fn })
end
function T.reached() return T.began + there() end
function T.ahead()                                                   -- what was to happen and hasn't: { at, fn }
  local r = {}
  for i, fn in ipairs(sent) do r[i] = { fn = fn } end
  for _, a in ipairs(happened) do r[#r + 1] = { at = T.began + a.at, fn = a.fn } end
  return r
end
-- When something is due next, or nil if nothing can happen any more. A `when` that asks something from outside is
-- looked at with each step. `due` won't do: a task that was killed may still be counted there.
function T.waiting()
  local soon = happened[1] and happened[1].at or FAR
  if sent[1] or T.program and T.program.outside then soon = math.min(soon, next_step) end
  for _, t in ipairs(T.tasks) do if not t.dead then soon = math.min(soon, t.wake) end end
  -- a thing that was put there and may begin now
  for _, kind in ipairs(unbegun) do
    if kind.idle and can_begin(kind.gate, kind) then soon = math.min(soon, next_step) end
  end
  return soon < FAR and T.began + soon or nil
end

-- ---------------------------------------------------------------- things and words
-- What the lines under a word like `loop` are about, for as long as they run: it has what they give it, and all else it
-- asks the thing. every(length): is it the turn of an `every` among them?
function T.layer(me, every)
  return setmetatable({}, { __index = me, __tostring = function() return T.text(me) end, every = every })
end
function T.every_turn(on, length)
  local every = getmetatable(on).every
  if not every then T.fail("`every` can't go under this line.") end
  return every(T.pace(length))
end
function T.make_word(kind, name, fn)
  kind = kind or T.kinds.Program
  kind.words[name] = fn
end
-- outer: the name of the thing it is a part of. later: the values that something else than its first lines may give.
-- In a program that replaces another a thing keeps its table, for whoever holds it
function T.kind(name, waits, vars, rules, lines, outer, gate, later)
  local all, k = T.kinds.Program, T.kinds[name]                      -- each knows the program's words too
  if not k then
    -- shown: what the person calls it
    k = setmetatable({ name = name, words = setmetatable({}, { __index = all and all.words }), all = {},
      shown = name:gsub(PART .. ".*", "") }, Kind)
  end
  local facts = T.program.blocks and T.program.blocks[name] or {}
  -- put: an app puts them there (`T.puts` in kit.lua). off: its lines are turned off, so there is no such thing
  k.off = facts.off or false
  k.put = T.puts ~= nil and not outer and name ~= "Program" and not k.off and T.puts(name)
  waits = waits or k.put
  k.waits, k.vars, k.rules, k.lines, k.outer, k.gate = waits or outer ~= nil, vars, rules, lines, outer, gate
  k.brought, k.parts, k.endless = waits, {}, nil                     -- brought: only by a line
  k.has, k.Later = {}, later or {}
  k.places, k.unset, k.quiet = facts.places, facts.unset or {}, facts.quiet or {}
  for v in vars:gmatch("%S+") do k.has[v] = true end                 -- the values its lines give
  T.kinds[name] = k; T.order[#T.order + 1] = name
  -- a part begins with its outer thing, so that one waits for both
  if outer and gate then
    local o = T.kinds[outer]
    while o do
      local all = {}
      for _, list in ipairs { o.gate or {}, gate } do for _, v in ipairs(list) do all[#all + 1] = v end end
      o.gate, o = all, o.outer and T.kinds[o.outer]
    end
  end
  -- one that a line brings only comes from there
  if outer and not waits then table.insert(T.kinds[outer].parts, name) end
end
-- its own part of that name, which comes now if it isn't there yet
function T.own_part(me, name, count)
  local k = T.kinds[name]
  if not me.Parts[name] and not me.Gone then
    for _, p in ipairs(me.Kind.parts) do if p == name then new(k, me, true) end end
  end
  local all = me.Parts[name]
  if all and #all == 1 and not count then return all[1] end
  -- it had one, and that was taken away
  if all and #all == 0 and not count then return nil, true end
  if not all and k.outer ~= me.Kind.name then return nil end
  -- its own ones, several or none yet, as a kind of their own
  return setmetatable({ name = name, shown = k.shown, waits = true, vars = k.vars, has = k.has, Later = k.Later,
    words = k.words, parts = {}, all = all or {} }, Kind)
end
local NO_PARTS = {}                                                  -- one for all: nobody changes it
function T.parts_of(me)                                              -- all its parts that are there
  if next(me.Parts) == nil then return NO_PARTS end
  local r = {}
  for _, all in pairs(me.Parts) do for _, t in ipairs(all) do r[#r + 1] = t end end
  return r
end
-- the one of that name in its own family, or else all of them
function T.kin(me, name, count)
  local up = me
  while up do
    if up.Kind.name == name and not count then return up end
    local r, gone = T.own_part(up, name, count)
    if gone then T.fail(("This `%s` has no `%s` right now."):format(up.Kind.shown, T.kinds[name].shown)) end
    if r then return r end
    up = up.Outer
  end
  return T.kinds[name]
end
local function wait_for(t)                                           -- until it is done, or waits by itself
  while (t.fresh or t.breath) and not t.dead do
    t.waiter, current.wake, current.breath = current, FAR, true
    coroutine.yield()
    current.breath = nil
  end
end
-- can the lines that run now wait?
local function has_place()
  return current and not current.testing and coroutine.running() == (current.within or current.co)
end
-- What an app gave it before its lines ran: setting -> { v, outer }
local function born_of(me)
  local born = {}
  for k, s in pairs(settings) do
    local v, outer = value_of(me, k)
    if outer ~= nil or v ~= nil and v ~= UNKNOWN and not T.is_start(v, s) then
      born[k] = { v = v, outer = outer } end
  end
  return born
end
-- What it brings with it, for the day when a program is replaced: see `settle`. After on_new, before its lines run. One
-- that an app put there belongs to nobody's lines
local function since_now(me, alone)
  local maker = not alone and not (me.Card and me.Card.put) and current and current.me
  if maker then                                                      -- skips those that are gone, so no chain grows
    local before = maker.Since
    while before.maker and before.maker.Gone do before.maker = before.maker.Since.maker end
  end
  me.Since = { first = {}, new = {}, settled = false, born = born_of(me), maker = maker or false,
    alone = alone or false }
  if trial then trial.fresh[me] = true end
end
-- Its rules, and then its own lines from the top. Its first values are there straight away
function first_lines(me)
  local kind = me.Kind
  kind.from = T.program                                              -- the one its words are from
  if me.Since then me.Since.program = T.program end
  kind.rules(me, kind)
  local task = spawn(me, function() kind.lines(me, kind) end)
  me.Lines, task.begins = task, me
  if me == T.main then opening = task end
  run(task)
  if has_place() then wait_for(task) end      -- also when they take a long calculation
  for _, name in ipairs(kind.parts) do T.own_part(me, name) end         -- and then its parts, so they begin where it is
end
-- deep: how many of them are there inside of each other
local function not_endless(kind, deep)
  if deep <= NESTED_MOST and not kind.endless then return end
  kind.endless = true
  throw("too much", ("Each new `%s` brought another, more than %d deep, so no more of them come. "
    .. "For many of them, use `repeat` or `every`."):format(kind.shown, NESTED_MOST))
end
-- What each has before anybody gives it anything
local function set_up(me, kind, from)
  me.Kind, me.Parts = kind, {}
  if kind.outer and T.is_thing(from) and from.Kind.name == kind.outer then
    me.Outer, me.Own, me.Then, me.Rare = from, {}, {}, true
    from.Parts[kind.name] = from.Parts[kind.name] or {}
    table.insert(from.Parts[kind.name], me)
  end
  for k, s in pairs(settings) do
    if not s.work_out and not in_host(me, s) then me[k] = start_of(s) end
  end
end
-- before its own lines run: they know where it is and may put it elsewhere
local function arrives(me, from, alone)
  if T.on_new then T.on_new(me, from) end
  if me.Card then cards.arrive(me) end
  if T.replaces then since_now(me, alone) end
end
local function is_there(me)
  T.things[#T.things + 1] = me
  me.Kind.all[#me.Kind.all + 1] = me
end
-- The things that an app put there before the program itself was: only then their `on("new")` comes
local early
local function all_arrive()
  local all = early
  early = nil
  for _, me in ipairs(all or NONE) do if not me.Gone then arrives(me, me.Card.from()) end end
end
-- from: for the app, in T.on_new. alone: no line brings it, it is just there
function new(kind, from, alone)
  not_endless(kind, current and (current.inside or 0) + (current.tries or 0) + 1 or 1)
  -- also one that a line makes: from now on there was one
  kind.begun = true
  local me = kind.name == "Program" and T.main or new_thing()
  set_up(me, kind, from)
  if T.vocabulary.puts and me ~= T.main then me.Card = cards.blank(kind, from) end
  arrives(me, from, alone)
  is_there(me)
  if me == T.main then
    table.insert(T.things, 1, table.remove(T.things))                -- it is the first one
    all_arrive()
  end
  first_lines(me)
  return me
end
-- An app puts one there (cards.lua). Its lines begin with those of all others that haven't, in `all_begin`: at this
-- moment, if all that they need is there
local function put(me, kind)
  local card, maker, at = me.Card, current and current.begins, current and current.time or T.clock
  -- one whose first lines put the next, and no time goes by, would never end
  local deep = maker and maker.Card and maker.Card.at == at and maker.Card.deep + 1 or 0
  if maker then not_endless(kind, deep) end
  card.deep, card.at = deep, at
  set_up(me, kind)
  if early then early[#early + 1] = me else arrives(me, card.from()) end
  is_there(me)
  kind.begun = true
  kind.idle = kind.idle or {}
  table.insert(kind.idle, me)
  begins_later(kind)
end
function T.new(kind, from) return new(kind, from) end
-- The host may throw away what it has of one that goes, so that keeps the last value of each
local function last_values(me)
  for k, s in pairs(settings) do if in_host(me, s) then
    local v = value_of(me, k)
    if v ~= UNKNOWN then rawset(me, k, v) end
    if me.Stays then me.Stays[k] = nil end
  end end
end
function T.remove(me)
  local was, lost = me.Gone, me.Kind.lost
  local came = true
  for _, t in ipairs(early or NONE) do came = came and t ~= me end
  if came and not was then last_values(me) end
  me.Gone = true
  -- one that waits for its lines to come back (cards.lua) doesn't any more
  for i, t in ipairs(was and lost or NONE) do if t == me then table.remove(lost, i) break end end
  -- one that never came doesn't go
  for i, t in ipairs(early or NONE) do if t == me then table.remove(early, i); was = true break end end
  for _, t in ipairs(T.parts_of(me)) do T.remove(t) end              -- its parts go with it
  local mine = me.Outer and me.Outer.Parts[me.Kind.name]
  for i, t in ipairs(mine or {}) do if t == me then table.remove(mine, i) break end end
  for i, t in ipairs(me.Kind.all) do if t == me then table.remove(me.Kind.all, i) break end end
  for _, t in ipairs(T.tasks) do if t.me == me then kill(t) end end
  if not was and T.on_gone then T.on_gone(me) end
end
function T.knows(me, name) return me.Kind.words[lower(name)] ~= nil end      -- was it taught here?
-- How deep taught words may be in each other: half of the least any Lua takes, 2045 on LuaJIT with eight values
-- (measured 2026-12-23)
local DEEP = 1000
-- A number that goes into a word, says how often or which one: 28.999999999999996 is meant as 29, see maths.lua
function T.meant(x)
  if x == floor(x) then return x end
  local near = floor(x + 0.5)
  return math.abs(x - near) <= maths.slack(math.abs(x)) and near or x
end
function T.times(n) return T.meant(T.number(n)) end                  -- how often: `repeat 0.29 * 100` is 29 times
-- Where the texts stand that a word of an app got. It belongs to who does that word now, like `app`, and only for the
-- time of its `run`. `typed` of a task: the entry in `places` of its kind, no if none is a text typed there, and
-- nothing where no such word is done
function T.typed() local at = current or OUTSIDE; return at.typed, at.app end
-- the same, each at the place where `run` gets it: the values may come in any order (kit/check.lua)
function T.sorted(typed) (current or OUTSIDE).typed = typed end
-- Does something of an app that isn't the `run` of the word that is done now, so nobody sees the places of that in it
local function seen_again(at, typed, ...) at.typed = typed; return ... end
function T.unseen(fn, ...)
  local at = current or OUTSIDE
  local typed = at.typed
  at.typed = nil
  return seen_again(at, typed, fn(...))
end
-- Nobody taught that word, or the line that does is off. says: what is told if there is no such line
function T.no_word(me, name, says)
  local line
  for _, kind in ipairs { me.Kind, T.kinds.Program } do line = line or kind.quiet[name] end
  if line then
    T.fail(("`%s` is taught on %s, and that line is off."):format(name,
      sources.where(T.program.parts or {}, line, places.line_in() or math.huge)))
  end
  T.fail(says)
end
-- I do it: my lines wait until it is done. Always gives one value back
local place_of = false                                               -- `T.call_at` says it so, for a call hands on once
function T.call(me, name, ...)
  local typed = place_of
  place_of = false
  local own, at = me.Kind.words[name], current or OUTSIDE
  if own then
    -- a word that does itself twice each time takes as long as any loop
    T.long()
    local deep = (at.deep or 0) + 1
    if deep > DEEP then at.word = name; T.fail(AGAIN:format(name)) end
    -- what goes wrong in it isn't the word's of an app that does it by its name
    local app = at.app
    at.deep, at.word, at.app = deep, name, nil
    local r = own(me, ...)
    at.deep, at.app = deep - 1, app
    if r == nil then return T.nothing end return r
  end
  local w = words[name]
  -- the second: a built program, run without its app
  if not w then T.no_word(me, name, ("There is no word `%s` here."):format(name)) end
  if w.under and T.is_thing(me) then T.fail(w.goes_under) end
  local app, before, time = at.app, at.typed, at.time                -- what is being done, for when it goes wrong
  at.app, at.typed = w, typed
  local r = w.run(me, ...)
  at.app, at.typed = app, before
  if at.time ~= time and not w.takes_time and not w.opens then       -- lines under it may take a breath
    T.fail(T.broken(name, ("%s, word `%s`: it let time go by, so it needs `takes_time = true`"):format(w.app, name)))
  end
  if r == nil then return T.nothing end return r
end
function T.call_at(me, name, place, ...)
  place_of = place
  return T.call(me, name, ...)
end
-- Someone else does it, at once, as far as it goes without waiting: the next line sees what it did. After a `wait` in
-- it, it goes on by itself, beside this one. It is a task of its own, so a mistake in it stops only its own lines.
-- how many may be told at one moment by some that were told: 500 things 200 times
local TOLD, told_at, told_count, told_tasks = 1e5, nil, 0, {}
local function send(who, typed, name, ...)
  if not current or current.testing then
    T.fail("A test is asked again and again, and so is a line that stays up to date, "
      .. "so nobody can be told something in it. Put the `tell` under a line of its own.") end
  local args, n = { ... }, select("#", ...)
  local function go(me)
    if me.Kind.idle then until_begun(me) end                         -- out of a list
    if me.Gone then return end                                       -- the one before it may have taken it away
    if told_at ~= current.time then told_at, told_count, told_tasks = current.time, 0, {} end
    local tolds = current.tolds or 0
    if tolds > 0 then told_count = told_count + 1 end                -- a plain loop is `T.long`'s to stop
    if told_count > TOLD then                                        -- two that tell everyone double each time
      -- and all that came of it so far, or each would begin the same again
      for _, t in ipairs(told_tasks) do kill(t) end
      told_tasks = {}
      throw("too much", ("`%s` starts again and again and no time goes by. Put a `wait` in it."):format(name))
    end
    local own = me.Kind.words[name]
    if tolds >= DEEP then throw("too much", AGAIN:format(name)) end
    local t = spawn(me, function(m) T.call_at(m, name, typed, unpack(args, 1, n)) end)
    t.tolds = tolds + 1
    if own then t.fn, t.word_name = own, name end
    local it = T.it
    -- ten are left for what the last one makes or tries
    if (current.inside or 0) + (current.tries or 0) < NESTED_MOST - 10 then run(t) else t.fresh = true end
    -- too many in each other, so it is run outside of them; or a long calculation: it isn't done yet
    wait_for(t)
    T.it = it
    if not t.dead then told_tasks[#told_tasks + 1] = t end
  end
  if who == T.everyone then
    for _, me in ipairs(T.items(who)) do if me.Kind.words[name] then go(me) end end
  else
    for _, me in ipairs(T.items(who)) do
      if not T.is_thing(me) then T.fail(("Only things can be told something, and this is %s."):format(what(me))) end
      go(me)
    end
  end
end
-- Who is told, where only an app can have given that name anything: if it didn't, nobody hears it
function T.picked(who, name, word)
  if who == T.nothing then T.fail(("`%s` is nothing, so nobody does `%s`."):format(name, word)) end
  return who
end
-- For an app (cards.lua), as `tell` does it, but whoever asks for it never waits: its own function may be in the middle
-- of something.
-- A thing that hasn't begun is waited for, also while the left edge begins anew or its own lines are gone: whoever
-- asked was told yes. So its task is one that no new program ends (`lets`, see replace.lua). By then the word may be
-- another one: wrong() looks once more, and gives a text if it can't be done
local function let(me, wrong, name, ...)
  local args, n = { ... }, select("#", ...)
  -- told here, it is on the line of the app's word
  if current and (current.tolds or 0) >= DEEP then throw("too much", AGAIN:format(name)) end
  local t = spawn(T.main, function()
    while cards.is_lost(me) or me.Kind.idle and not rawget(me, "Lines") and not me.Gone
      and not can_begin(me.Kind.gate, me.Kind) do frame() end
    current.lets = nil
    if me.Kind.idle then until_begun(me) end
    local why = not me.Gone and wrong()
    if why then T.fail(why) end
    T.send(me, name, unpack(args, 1, n))
  end)
  t.lets = true
  t.tolds = current and current.tolds                                -- a circle through an app is one too
  -- too deep: it comes at this moment still, see `send`
  if not current or (current.inside or 0) + (current.tries or 0) < NESTED_MOST - 10 then run(t) end
end
function T.send(who, name, ...) return send(who, false, name, ...) end
function T.send_at(who, name, place, ...) return send(who, place, name, ...) end
function T.about(who, fn)
  for _, me in ipairs(T.items(who)) do
    if T.is_thing(me) and me.Kind.idle then until_begun(me) end
    fn(me)
  end
end
-- program: what the compiler made, as data, and what is known about it. Only the first two have to be there.
--   run; map: where Tell's lines are, counted from the line where `run` begins
--   blocks: `Program` and each thing by its name, for whoever replaces it (replace.lua), and to say where a text stands
--     same: a sum of its Lua, without what only says how it goes with the others. at: the lines of the program it has
--     gives, begins: about its values, see `given` in compiler/begins.lua. The first has sums of that Lua
--     words: each word that is taught in it -> how many values it takes
--     card: if an app says `puts`, with which values it begins (compiler/card.lua). taught: its words then, each with
--       the names of its values. off: its lines are turned off
--     places: where texts stand that words of apps get, for each call with one { line, [which value] = { from, to } },
--       or {} if it has { } in it. `T.call_at` and `T.send_at` get theirs. Also where a line that is off gives a name
--       in a word or a `when`, as { line, off = the name }, for `T.own`
--     unset: the values that only lines give that are turned off -> the first such line
--     quiet: the words that are taught on a line that is turned off -> that line
--   remarks: about its lines, see `compile` in compiler.lua, and once: those that hang on a test, by its line. Only who
--     has the compiler has them
--   parts: the files it is made of (sources.lua). words: those of apps in it, as { [name] = true }
--   outside: a `when` in it asks something that changes from outside
--   sound: if it is one, what the compiler made of it (compiler/sound/steps.lua). Only an app asks for that
function T.run(program)
  T.order, T.kinds, T.things, T.tasks, current = {}, {}, {}, {}, nil
  T.program, in_order = program, letters.sorted(settings)
  begin_time()
  told, remarked, trial = {}, { places = {}, had = {}, said_no = {} }, nil
  places.programs = { places.known(program) }
  local G = new_thing(); T.main = G
  safe(function()
    program.run(T, G)
    opening, started, held, early = nil, false, {}, {}
    unbegun = {}; for i, name in ipairs(T.order) do unbegun[i] = T.kinds[name] end
    at_first, calculates = true, false
    -- its things are known by now, so an app may put some there
    if T.on_start then T.on_start() end
    T.new(T.kinds.Program)
    all_begin()
    do_moment(0)
  end)
  return true
end
function T.stop()                                                    -- nothing goes on. A second time does nothing
  if not T.main or T.main.Gone then return end
  last_values(T.main)
  T.main.Gone = true
  if T.on_stop then T.on_stop() end
  T.things, T.tasks, happened, sent, due = {}, {}, {}, {}, FAR
end

-- ---------------------------------------------------------------- for a new program that takes over
-- All that changes in the locals here, handed out and taken back: replace.lua puts everything back if the new program
-- is wrong. A new local that keeps something between two moments belongs in both.
local function take()
  return { opening = opening, started = started, unbegun = unbegun, at_first = at_first, calculates = calculates,
    held = held, told = told, remarked = remarked, peeked = peeked, outside = OUTSIDE, programs = places.programs,
    trial = trial, work = work, began = began, due = due, step = step, next_step = next_step, reached = reached,
    happened = happened, sent = sent, from = from, rounds = rounds, said = said, told_at = told_at,
    told_count = told_count, told_tasks = told_tasks,
    as_start = as_start }
end
local function give(s)
  opening, started, unbegun, at_first, calculates = s.opening, s.started, s.unbegun, s.at_first, s.calculates
  held, told, remarked, peeked, trial = s.held, s.told, s.remarked, s.peeked, s.trial
  places.programs = s.programs
  work, began = s.work, s.began
  due, step, next_step, reached, happened, sent = s.due, s.step, s.next_step, s.reached, s.happened, s.sent
  from, rounds, said, told_at, told_count, told_tasks = s.from, s.rounds, s.said, s.told_at, s.told_count, s.told_tasks
end
-- A changed card is like a changed program: what was told before says nothing any more, and is told again if it
-- happens again. While a new program is tried nothing of that is needed, for it begins with nothing told
local function forget_told()
  if trial then return end
  told, peeked = {}, setmetatable({}, { __mode = "k" })
  for _, t in ipairs(T.things) do
    for _, r in ipairs(t.Rules or NONE) do r.told, r.too_long, r.asks = nil, nil, r.cond end
  end
  T.hear("changed")
end
local function this_moment()                                         -- what is due now, and what comes of it
  all_begin()
  while due <= T.clock + 1 do round(T.clock + 1) end
end
local inside = { forget_told = forget_told, take = take, give = give, there = there, safe = safe, kill = kill,
  known = places.known, still_remarked = still_remarked,
  this_moment = this_moment, first_lines = first_lines, value_of = value_of, keep = keep, deeper = deeper, has = has,
  new_thing = new_thing, born_of = born_of, start_of = start_of,
  put = put, let = let, in_host = in_host, stand_aside = stand_aside,
  hand_over = hand_over, in_order = function() return in_order end, REACHED = UNKNOWN }
need("replace")(T, inside)
equal = inside.equal
need("cards")(T, inside)
cards = inside.cards
return T
end
end
