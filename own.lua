-- What a thing has: where a value of it lies, also one that is in the host, what stays when its lines begin anew, and
-- what it begins with. When a thing gets its first values says `set_up` in runtime.lua.
-- Takes the runtime, and of `inside` `kept`, `equal`, NOT_YET, Thing, and what has to know the task that runs now:
-- `its_first`, do the first lines of that thing run, and `by_host` with HOSTS, does a `get` or `set`.
-- Gives what stands at the end, and adds T.host_value, T.own_value, T.is_start, T.fits and T.fits_on to the runtime,
-- and to each thing how it is read and written.
-- Keeps `as_start` and `in_order` between two moments.
return function(need)
local letters, limits = need("letters"), need("limits")
return function(T, inside)
local kept, settings, own_copy = inside.kept, T.settings, T.copy
local NOT_YET, equal = inside.NOT_YET, inside.equal
local Thing, its_first, by_host, HOSTS = inside.Thing, inside.its_first, inside.by_host, inside.HOSTS
local NONE = {}
local UNKNOWN = {}                                                   -- nobody can say what it is: it counts as changed
-- The lists that things have only because a setting begins so (`start_of`), until a line puts something into one
local as_start = setmetatable({}, { __mode = "k" })                  -- always the same table
kept.as_start = as_start
kept.in_order = {}                                                   -- the names of all settings, so all Luas go alike

-- ---------------------------------------------------------------- a setting that is in the host (`get` and `set`)
-- A thing never has a value of it in its place, so each reading asks the host and each writing tells it. The program
-- itself is no thing: there `x` is a name of the person's own, and only what is `whole` is in the host.
-- What a program gives that isn't taken yet stands aside: thing -> name -> { t, s, v }, and all of them in the order of
-- their first writing. Whoever asks meanwhile finds that. It is only there while `T.quietly` does something, so it is
-- nothing between two moments
local aside
local function in_host(t, s) return s.get and not t.Gone and (s.whole or false) == (t == T.main) end
local function host_broken(s, detail)                                -- a text, or a mistake that goes on as it is
  if detail == NOT_YET or HOSTS[detail] then error(detail, 0) end
  local bad = T.mistake("told", T.broken(s.name, ("%s, setting `%s`: %s"):format(s.app, s.name, detail)))
  HOSTS[bad] = true
  error(bad, 0)
end
local function look_there(t, k, s)                                   -- gives as `by_host`. nil: the host has none
  local e = aside and aside.by[t]
  e = e and e[k]
  if e then return true, own_copy(e.v) end
  local fine, v = by_host(s, "get", t)
  if not fine or v == nil then return fine, v end
  local ok, r = pcall(s.fits, v)
  if not ok then limits.through(ok, r) end
  if ok and type(r) == "number" and r - r ~= 0 then ok, r = false, "It has to be a number with an end." end
  if ok then return true, own_copy(r) end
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
  if v ~= nil then v = own_copy(s.fits(v)) end
  if not aside then return tell_host(t, s, v) end
  local by = aside.by[t] or {}
  aside.by[t] = by
  if not by[k] then by[k] = { t = t, s = s }; table.insert(aside.list, by[k]) end
  by[k].v = v
end
local function first_of(t, s)                                        -- as long as nobody gave it any
  if s.work_out then return s.work_out(t) end
  return own_copy(s.start)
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

-- ---------------------------------------------------------------- what stays when its lines begin anew
-- A thing whose lines began anew (replace.lua) does its first lines as at a start, and `Stays` has what was reached,
-- for each value until it is in its place again (`settle`):
--   v, outer: what was reached, and what the outer thing had then, if it moves along. All others see that
--   given, beside: the same of what those lines gave, and only they see it. A setting begins as a new thing has it
--   stay: v comes back. If not, it is only there for the others until those lines give another. A setting stands here
--     without it only while the thing is held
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
-- It was held when its lines became others, and now they begin: so its settings are as a new thing has them. See `one`
-- in replace.lua
local function begin_held(t)
  for _, k in ipairs(letters.sorted(t.Stays)) do
    local e = t.Stays[k]
    if settings[k] and not e.stay then t.Stays[k] = nil; keep(t, k, e.given, e.beside) end
  end
end
local function along(v, now, was)                                    -- v, when `was` was what the outer thing had
  if now ~= was and type(now) == "number" and type(was) == "number" and type(v) == "number" then
    return v + (now - was)
  end
  return v
end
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

-- ---------------------------------------------------------------- a thing, and how a value of it is read and written
-- A setting may be worked out as long as a thing has no value of its own for it (`work_out`). And what a part has may
-- move along with its outer thing (`moves_along`). It is kept as it was given, beside what the outer one had then, so
-- it stays exact as long as that one stands still.
-- This runs whenever a field isn't in its place, some ten thousand times a frame with 500 things. So the rare ways
-- through it cost the usual ones no more than one question: `Rare` says that it is a part (then it has `Own`) or that
-- its lines began anew (`Stays`). What every thing is asked for (`Outer`, `Gone`) is there from the start.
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
    Stays = false, Rare = false, Since = false, Card = false,
    HeldItself = false, HeldStill = false, HeldFor = 0 }, Thing)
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
-- Has it that value for everybody but its own first lines? They may have to give it again (`Stays`)
local function has(t, k) return rawget(t, k) ~= nil or t.Stays and t.Stays[k] ~= nil end
function T.own_value(t, k)                                           -- what it was given, not what that comes to
  local e = t.Stays and t.Stays[k]
  if e then return seen(t, k, e) end
  local s = settings[k]
  if s and in_host(t, s) then return from_host(t, k, s) end
  return rawget(t, k)
end
local function gave(t, k)                                            -- did its own first lines give it?
  local e = t.Stays and t.Stays[k]
  return rawget(t, k) ~= nil or e and e.given ~= nil
end

-- ---------------------------------------------------------------- what a setting begins with, and what fits it
-- what a thing has of a setting as long as nobody gave it any. Of a list each gets one of its own
local function start_of(s)
  local v = own_copy(s.start)
  if v ~= s.start then as_start[v] = true end
  return v
end
function T.is_start(v, s)
  return v == s.start or as_start[v] == true and T.same(v, s.start)      -- an app may have put something in
end
local function changes_in(v) if as_start[v] then as_start[v] = nil end end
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

-- ---------------------------------------------------------------- what is noted of its first lines
-- Its first lines wait or are over. What they gave is noted: `replace` holds a value against that, to see whether it
-- changed since. A setting is noted at their first wait, given or not, and any other value at the wait after it was
-- given first: a clock (`t += 1` after a wait) has changed. One that stays keeps its note: the same lines give it.
-- `Since` of a thing has, if programs can be replaced:
--   first: value -> what was noted. new: given and not noted yet. settled: did they come to a wait?
--   born: setting -> { v, outer }, what an app gave it before its lines ran
--   maker: the thing whose lines brought it, or no. alone: it came by itself
--   program: the one its lines are from
-- `Card` stands on top of cards.lua, and `HeldItself`, `HeldStill` and `HeldFor` on top of held.lua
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
-- The host may throw away what it has of one that goes, so that keeps the last value of each
local function last_values(me)
  for k, s in pairs(settings) do if in_host(me, s) then
    local v = value_of(me, k)
    if v ~= UNKNOWN then rawset(me, k, v) end
    if me.Stays then me.Stays[k] = nil end
  end end
end
inside.UNKNOWN, inside.in_host, inside.stand_aside, inside.hand_over = UNKNOWN, in_host, stand_aside, hand_over
inside.value_of, inside.keep, inside.deeper, inside.has, inside.gave = value_of, keep, deeper, has, gave
inside.new_thing, inside.start_of, inside.changes_in = new_thing, start_of, changes_in
inside.settle, inside.born_of, inside.last_values, inside.begin_held = settle, born_of, last_values, begin_held
end
end
