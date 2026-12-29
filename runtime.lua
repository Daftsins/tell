-- Tell while it runs. It knows no app and no compiler: T.run takes what the compiler made. Runs on Lua 5.1 to 5.5,
-- LuaJIT and Luau. Every call gives a fresh one.
-- Here is all that has to know which task runs now (`current`): the clock, the waits, the tests, things and words. The
-- rest stands in files of its own, each with its use, what it takes, gives and keeps on top:
--   where.lua      which line of the program is being done
--   mistakes.lua   a mistake: how it is thrown, its words, told once. And remarks
--   values.lua     what a value is, as a text, and copied
--   sums.lua       what is done with values: counting, comparing
--   own.lua        what a thing has: where a value of it lies, also in the host, and what stays
--   dots.lua       what stands behind a dot: asking for it, changing it
--   moment.lua     moments in whole flicks, as pure sums. maths.lua, limits.lua, patience.lua: of this computer
--   replace.lua    a new program takes over while the old one runs
--   cards.lua      the things that an app puts into a program, each with first values of its own
--   held.lua       a thing that is held still: its clock stands still, and it does nothing
-- `kept` has all that lasts between two moments. `inside` is what these files share: each takes out of it what it needs
-- and puts in what others need, at its top and its end. replace.lua, cards.lua and held.lua ask it where they use
-- something.
-- The parts below, from top to bottom: what may begin; a task; a wait; a long calculation; running a task; tests; a
-- moment and its rounds; what the host does; kinds and things; who uses a thing; words; tell; a program begins and
-- ends; for a new program that takes over, and for cards.
-- Names are all lower case, so what Tell keeps on a thing for itself has a capital: `Kind`, `Rules`, `Gone`.
local unpack = table.unpack or unpack
return function(need)
local letters, limits, moment = need("letters"), need("limits"), need("moment")
local patience, sources = need("patience"), need("sources")
local lower, PART, floor = letters.lower, letters.PART, math.floor
local min, max, FAR = math.min, math.max, math.huge                  -- FAR: of `wake`, see "a task"
-- Each task and each wait goes through these, and a global table is looked up each time
local create, resume, yield, status = coroutine.create, coroutine.resume, coroutine.yield, coroutine.status
return function()
-- All that lasts between two moments, but for what stands in `T`. A program that is refused gets every field of `kept`
-- back (replace.lua), so what is new and lasts goes in here and nowhere else, where it belongs. Its fields are given
-- other values all the time, so nobody holds one in a local over a wait. A local of these files is a function, never
-- changes, or is empty between two moments
local kept = {}
local inside = { kept = kept }
-- All that apps bring. kit.lua fills it, and says what stands in it. Here its words are done, and its settings and
-- units are asked
local vocabulary = { apps = {}, words = {}, values = {}, sorts = {}, settings = {}, units = {}, hints = {},
  given_hints = {},
  events = {}, tells = {}, offers = {} }
local words, settings = vocabulary.words, {}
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
for name, fn in pairs(need("maths")) do T.maths[name] = fn end
-- stands for the task when the program is asked something outside any
local OUTSIDE = {}                                                   -- always the same table
kept.outside = OUTSIDE
local places = need("where")(T, inside)                              -- which line of the program is it?
inside.places = places
need("mistakes")(T, inside)
local mistake_kind, throw, problem, own_words = inside.mistake_kind, inside.throw, inside.problem, inside.own_words
local NOT_YET, AGAIN = inside.NOT_YET, inside.AGAIN
need("values")(T, inside)
local Kind, Moment = inside.Kind, inside.Moment
local seconds, flicks, copy, what = inside.seconds, inside.flicks, inside.copy, inside.what
local goes_along, length_of = inside.goes_along, inside.length_of
need("sums")(T, inside)

-- The task that runs now. Between two moments it is nothing, so it doesn't have to be in `kept`, and as a field there a
-- frame took 1 to 3 % longer (measured 2026-12-26). The other files ask T.task(), or are given a function from here
local current
-- for all that has none: nobody changes it
local NONE = {}
-- The things whose `new` some app hasn't heard yet. What else is to be told of one comes behind that (`arrives`). Of
-- one that goes before it, apps of kit 4 hear nothing. Empty between two moments
local unheard = {}
-- Every thing begins inside the lines that brought it, so a thing that brings another like itself goes deeper each
-- time. The least any Lua takes is 195, one inside the other (Lua 5.5, measured 2026-12-23).
local NESTED_MOST = 150
local function its_first(t) return current ~= nil and current.begins == t end      -- do its first lines ask, or give?
-- For own.lua, but here because it asks for `current` some hundred times a step: a call more for that takes 4 % longer
-- (Lua 5.4, a program that does nothing else, measured 2026-12-27).
-- HOSTS: mistakes of a `get` or `set` that were told. One only counts while it is on its way out, so this is nothing
-- between two moments
local HOSTS = setmetatable({}, { __mode = "k" })
-- A `get` may ask for others of these, like the place of the outer thing. More than so many inside each other are one
-- that asks for itself: chosen 2026-12-26, a quarter of what the Lua that takes the least can do (see NESTED_MOST).
-- inner: how many it is right now, so 0 between two moments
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
inside.its_first, inside.HOSTS, inside.by_host = its_first, HOSTS, by_host
need("own")(T, inside)
local value_of, has, gave, in_host = inside.value_of, inside.has, inside.gave, inside.in_host
local new_thing, start_of, settle = inside.new_thing, inside.start_of, inside.settle
local born_of, last_values = inside.born_of, inside.last_values
need("held")(T, inside)
local held = inside.held

-- ---------------------------------------------------------------- what may begin
-- A thing, `when` and `every` begin as soon as each value they use has been given once; compiler/begins.lua says which
-- those are, in a gate: a list of `x` (of the left edge), `=x` (its own), `@cat` (a thing) and `.cat.name` (its value)
local function whole_family(kind) while kind.outer do kind = T.kinds[kind.outer] end return kind end
-- the program's own lines; do the others go on already; and the things that haven't begun
kept.opening, kept.started, kept.unbegun = nil, false, {}
-- the program's first lines haven't come to a wait yet, and they are in a long calculation
kept.at_first, kept.calculates = nil, nil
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
local function can_begin(names, who, seen, me)                             -- me: whose rule it is
  if not names or not kept.opening then return true end
  local over, ever, yes = kept.opening.dead, kept.opening.goes_on, true
  for _, v in ipairs(names) do
    if kept.calculates and v:sub(1, 1) ~= "=" then return false end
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
        -- nobody waits here for one that is held, or a whole thing would for one line in its middle, and nobody knew
        if not t.Gone and not t.HeldStill and not has(t, value)
          and (t.Kind.Later[value] or not t.Never[value] and t.Lines and not t.Lines.dead) then
          yes = false
          return
        end
      end
    end
    if first.begun and (not first.idle or held.only_held(first.idle)) or seen[first] then return end
    -- that one begins first
    if value and not first.waits and not (who and reaches(first, who, {})) then yes = false return end
    seen[first] = true
    yes = can_begin(first.gate, who or first, seen)
  end)
  return yes
end
-- A value that was never given isn't in its place, so asking for it ends here (Thing.__index in own.lua). A test of a
-- rule or a line that stays up to date looks again later, as long as it can still come. Everything else is told: what
-- waits has waited before this.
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
  local lines = t == T.main and kept.opening or rawget(t, "Lines")
  -- without any lines yet: an app put it there, and it hasn't begun
  if not current and (kind.Later[key] or kind.idle and not lines or lines and not lines.dead and not t.Never[key]
    and not (lines.goes_on and not lines.goes_on[key])) then
    -- what an app does later (T.for_later) isn't asked again, but for a text
    if not OUTSIDE.later or OUTSIDE.later.how == "live" then
      if t.HeldStill then held.remark_waits(t) end
      error(NOT_YET, 0)
    end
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
function T.goes_on(gives)
  local task = current
  if not task then return end
  gives = task.trying and ANY or gives
  while task do task.goes_on = gives; task = task.on and task.parent end      -- lines that a thing is told: see `on`
end

-- ---------------------------------------------------------------- a task: every running set of lines is one
-- `time` and `rest`: its moment, how far its lines are. `wake`: when it goes on, whole flicks as `time`
-- FAR as `wake`: it waits for something else than the time
-- When the next task is due, or before that: one that was killed may still be counted. So nobody has to ask all of them
-- to know that nothing is. Whoever changes `wake` says so here.
kept.due = FAR
-- The first moment of a new program, as long as nobody knows whether it is right (replace.lua). Only tasks that began
-- in it go on then. fresh: the things that began in it. stops: the kinds and things that are about to begin anew, while
-- the apps hear of it
kept.trial = nil
local function wake_at(t, at) t.wake = at; if at < kept.due then kept.due = at end end
-- All fields of a task, who sets each, and who clears it. Without a word about that it stays until the task is gone:
--   me, fn, co: whose lines, as a function, and their coroutine. T.send gives another fn, for its line in `endless`
--   time, rest: where its lines are. `run`, `sleep`, `frame`, `end_along`, T.end_way, T.during, `all_begin` set them
--   wake: when it goes on. Always through `wake_at`, or `kept.due` misses it, but for FAR and a waiter in `run`.
--     `spawn`, `sleep` and `turn` do the same by themselves: they are done so often that the call shows
--   waits: the wait it is in, if a unit in it goes along, see `new_along`. T.wait and app.during set and clear it, and
--     T.try puts back what was. `look_at_lengths` changes what is in it, and `wake` with it
--   kids, parent: the tasks that end with it, and the one it ends with
--   sleeps: the moment that its lines waited for last, `sleep` and `turn`. If that is `wake`, they wait for it now
--   goes: the app.during it is in: { from, till, rest, outer = the one around it }, T.begin_way. T.end_way ends it, and
--     T.try puts back what was
--   still: its thing is held, and so much was left, see held.lua. `stand` in there sets it, `goes_on` clears it
--   moved: how long it was held in all, for T.mark. `goes_on` adds to it
--   round: it went on with a step after that, see there. It only counts while `wake` is the one in it
--   tight: it is in a taught word that a word of an app does, and that one takes no time, `in_tight`. T.try puts back
--     what was
--   dead: it is over, `kill` or `run`. broken: by a mistake. wrong: that one, if `catch`, for T.during to throw again
--   started, fresh: it ran once, `run`; or it is due at this moment still, `send`, until `run` begins it
--   trial: `kept.trial` when it began. begins: the thing whose first lines these are (`first_lines`), or are a part of
--   breath: it only lets others go first, so whoever waits for it still does. `breath` and `wait_for` set and clear it
--   waiter: the one that waits for it, `wait_for`, until `run` or `kill` wakes it. awaits: the one it waits for,
--     only in `until_begun` and `until_given`, to find two that wait for each other
--   testing: the test it is in, `look`, or a `get` or `set`, `by_host`; both put back what was
--   last: at one moment it goes after all others, a `while` or an `every`. They set and clear it with each round
--   loops: the `while`s that these lines wait for, T.during and T.try. whiles: how many in each other
--   catch: its mistake goes to the `else` of a `try`. trying: it is in one; T.try sets it and puts it back
--   tries: in how many. within: the coroutine of the innermost. inside: how many tasks run it right now, `run`
--   goes_on: what a loop without an end can still give, T.goes_on
--   deep, word: how many taught words are in each other, and the last; app, typed: the word of an app, and where its
--     texts stand. T.call sets them and puts back all but `word`. OUTSIDE has these four too, and `outside` clears them
--   doing: the words of an app of kit 4 that are being done and got a function of the person, T.doing. OUTSIDE has it
--     too, and `later` only it: which sort of function is done there, `aside`
--   tolds: how many told each other, `send`, until a real wait (`run`). word_name: the word that was told
--   on: lines that a thing was told (`told_lines`): that thing. `me` is the one who told them, and `parent` its task,
--     which waits. Once that one goes on they are a task of `on` itself, and this is nothing. found: with `wrong`, what
--     went wrong in there and where. T.try and `run` take it
--   rule: the `when` that started it, `check`. lets: it is of `let` and nobody's lines, whatever `me` says. As long as
--     it is yes, until its thing has begun, no new program ends it
-- it: what its test found, if it has one. told: whoever calls this sets `on` or `lets`
local function spawn(me, fn, parent, it, told)
  local time, rest = T.clock, 0
  if current then time = current.time; rest = current.rest end
  -- begins: the thing whose first lines these are, or are a part of
  local t = { me = me, time = time, rest = rest, wake = time, kids = {}, fn = fn, trial = kept.trial,
    begins = current and current.begins == me and me or nil }
  if time < kept.due then kept.due = time end
  t.co = create(function() fn(me, it) end)
  if parent then parent.kids[#parent.kids + 1] = t; t.parent = parent end
  local tasks = T.tasks
  tasks[#tasks + 1] = t                                              -- so they stand in the order in which they began
  if me.HeldStill and not told then held.stand(t) end                -- held, and its lines weren't stopped yet
  return t
end
local function kill(t)
  t.dead = true
  if t.waiter then held.wakes(t.waiter); t.waiter = nil end
  for _, k in ipairs(t.kids) do if not k.dead then kill(k) end end
end
-- for an app that waits for something: `dead` when nobody waits any more
function T.task() return current end

-- ---------------------------------------------------------------- a wait
-- The lines of a task stand still in one of three ways: until a moment (`sleep`: a `wait`, an `every`, app.wait_until),
-- until the next step (`frame`: also `app.during` in kit/surface.lua, which works out its end by itself), or until
-- another task is done (`wait_for`). They go on in `run`
local function sleep(at, rest)                                       -- and then these lines are exactly there
  local task = current
  task.wake = at; task.sleeps = at; if at < kept.due then kept.due = at end
  yield()
  -- one that was held meanwhile is there later (held.lua)
  task.time = task.sleeps; task.rest = rest
end
local function turn()                                                -- everything else due at this moment goes first
  local task = current
  local at, rest = task.time, task.rest
  task.wake = at; task.sleeps = at; if at < kept.due then kept.due = at end
  yield()
  task.time = task.sleeps; task.rest = rest
end
-- the next step, for what goes on with the picture
kept.step = 0                                                        -- which one `T.now` is, from 0
local function step_at(n) return moment.whole(n * T.TICK) end
-- The next one after this moment. A new program may take over just where a step falls that is still to come, and that
-- one is this moment. A flick more is still the same, see `do_moment`
local function next_frame()
  local n = kept.step + 1
  if step_at(n) <= T.clock + 1 then n = n + 1 end
  return step_at(n)
end
-- The first one at that moment or after it, for what was held and goes on with the picture. A flick is nothing here
local function step_from(at)
  local n = floor(at / T.TICK)
  while step_at(n) < at - 1 do n = n + 1 end
  return step_at(n)
end
local function frame() wake_at(current, next_frame()); yield(); current.time, current.rest = T.now, 0 end
local function wait_for(t)                                           -- until it is done, or waits by itself
  while (t.fresh or t.breath) and not t.dead and not t.still do
    t.waiter, current.wake, current.breath = current, FAR, true
    yield()
    current.breath = nil
  end
end
-- can the lines that run now wait?
local function has_place()
  return current and not current.testing and coroutine.running() == (current.within or current.co)
end
-- Behind a word that may have held who does it: here its lines stand still, if they can. If not, they do with the next
-- word or wait. In a word of an app that takes no time they can't, also further out (`tight`). app: the one around it
local function rest_here(app)
  if not current or not held.whose(current).HeldStill or current.tight or not has_place() then return end
  if not app or app.takes_time or app.opens then turn() end
end
-- A test is asked again and again, and so is a live line: what takes time can't stand in one. Outside any task there is
-- no time to take, and a test inside one has `testing`, the test itself.
local TAKES_TIME = "This takes time, so it can't stand in a test or in a line that stays up to date. "
  .. "Do it first and give what comes back a name."
-- The lines under a word of an app, done later (T.for_later): they are no test
local AT_ONCE = "This takes time, and these lines are all done at one moment. "
  .. "Put it on a line before them, or under a `when` or an `every` of its own."
-- A `repeat` without a number there: it is the one that has to change
local EACH_ROUND = "`repeat` without a number takes time, and these lines are all done at one moment. "
  .. "Say how often, like `repeat 4`."
local function has_time(for_ever)
  if current and not current.testing then return end
  local later = not current and OUTSIDE.later
  -- a text is told where it stands, and not where that `repeat` is
  if for_ever and later and later.how ~= "live" then throw("takes time", EACH_ROUND) end
  throw("takes time", later and later.how == "lines" and AT_ONCE or TAKES_TIME)
end
function T.has_time() has_time() end                                 -- for a word that does something before it waits
function T.frame() has_time(); frame() end
-- A wait in which a unit goes along (`goes_along` in kit/describe.lua) lies on its task, for its end may be another one
-- before it is there. It has what moment.lua says, and
--   time: as it was given. lengths: of each unit in it, name -> seconds. One that doesn't go along keeps what it had
--   till, over: its end. sleeps: `wake` is that end
--   outer: the one around it, for what goes on in an app.during may wait too
-- kept.lengths: name of a unit that goes along -> what is known of it, if a wait has used it. Nothing before the first
--   length: the last one that it gave. A no: a wait has found another, so all of them have to be looked through, also
--     if it is the old one again by then
--   by: a task that waits in it, as far as somebody has looked. Without one nobody asks the unit
kept.lengths = nil
-- It takes the length that holds when its line is done. After something that goes on with the picture that is the next
-- step, though the lines are where it ended: so up to one step of the wait may be over by then, in that same length
local function new_along(d, sleeps)
  local w = { time = d, lengths = {}, share = 1, at = current.time, rest = current.rest, sleeps = sleeps,
    outer = current.waits }
  kept.lengths = kept.lengths or {}
  for _, u in ipairs(vocabulary.units) do if (d[u.name] or 0) ~= 0 then
    local n = u.goes_along and length_of(u) or u.seconds()
    w.lengths[u.name] = n
    if u.goes_along then
      local known = kept.lengths[u.name]
      if not known then known = {}; kept.lengths[u.name] = known end
      if known.length ~= n then known.length = false end
      known.by = known.by or current
    end
  end end
  w.length = flicks(d, w.lengths)
  return w
end
local function put_end(t, w)
  w.till, w.over = moment.ends(w)
  if w.sleeps then wake_at(t, w.till) end
end
local function end_along(w) current.waits, current.time, current.rest = w.outer, w.till, w.over end
local function wait_along(d)
  local w = new_along(d, true)
  if w.length < 0 then T.fail(("Wait can't go back in time, and this is %s."):format(T.text(d))) end
  current.waits = w
  put_end(current, w); yield()
  end_along(w)
end
function T.goes_along(d) return vocabulary.along ~= nil and goes_along(d) end
-- for app.during: its task wakes at each step anyway
function T.begin_along(d)
  has_time()
  local w = new_along(d, false)
  if w.length < 0 then w.length = 0 end
  current.waits = w
  put_end(current, w)
  return w
end
T.end_along = end_along
local function waits_in(t, name)                                      -- does it live, and wait in that unit?
  local w = not t.dead and t.waits
  while w do
    if w.lengths[name] then return true end
    w = w.outer
  end
  return false
end
local function is_used(known, name)                                  -- mostly by the same one as at the last look
  if not known.by or waits_in(known.by, name) then return known.by ~= nil end
  known.by = nil
  for _, t in ipairs(T.tasks) do if waits_in(t, name) then known.by = t return true end end
  return false
end
-- The clock has come to `now`, and some units have another length: changed, name -> seconds. What is over isn't
-- touched, also an app.during that sees it only with the next step. One flick more or less is the same moment
local function anew_along(t, w, changed, now)
  local other = false
  for name, n in pairs(changed) do other = other or w.lengths[name] and w.lengths[name] ~= n end
  if not other or w.till < now - 1 then return end
  local share, lengths = moment.left(w, now), {}
  for name, n in pairs(w.lengths) do lengths[name] = changed[name] or n end
  local length = flicks(w.time, lengths)
  -- `4s - 1swing` while the clock stands still: nothing ends then, this neither
  length = length == -FAR and FAR or max(0, length)
  -- one that ends right now does, but not in a clock that stands still: that was stopped first
  if w.till <= now + 1 and length ~= FAR then return end
  w.lengths = lengths
  if length == w.length then return end
  w.length = length
  -- one that begins with this moment, or a flick later, is all there still
  if w.at < now then w.share, w.at, w.rest = share, now, 0 end
  put_end(t, w)
end
-- Its thing was held for so long: gap. The share that was left still is, in the lengths that hold now
local function move_along(t, w, now, gap)
  w.at, w.till = w.at + gap, w.till + gap
  if w.sleeps then wake_at(t, w.till) end
  local changed = {}
  for _, u in ipairs(vocabulary.along) do if w.lengths[u.name] then
    local n, known = length_of(u), kept.lengths[u.name]
    if known.length ~= n then known.length = false end
    changed[u.name] = n
  end end
  anew_along(t, w, changed, now)
end
function T.wait(d)
  has_time()
  if not T.is_time(d) then T.fail(("Wait needs a time, like 2s, and this is %s."):format(what(d))) end
  if vocabulary.along and goes_along(d) then return wait_along(d) end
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
-- An app's moments: made here, and never changed. of, stood: the thing whose line took it, and how long that was held
-- until then. If it is held after that, the moment is so much later (`at_of` in held.lua)
function T.moment()                                                  -- where the lines are that run now
  if not current then return setmetatable({ at = T.now, rest = 0 }, Moment) end
  local me = held.whose(current)
  return setmetatable({ at = current.time, rest = current.rest, of = me, stood = held.stood_of(me) }, Moment)
end
function T.later(from, length)                                       -- the moment a time after that one
  local at, rest = moment.later(from.at, from.rest, flicks(length))
  return setmetatable({ at = at, rest = rest, of = from.of, stood = from.stood }, Moment)
end
function T.wait_until(till) has_time(); sleep(held.at_of(till), till.rest) end
-- An app.during of a length that stays as it is. It lies on its task, for its end is later if it is held meanwhile
function T.begin_way(length)
  local at, rest = T.now, 0
  if current then at, rest = current.time, current.rest end
  local way = { from = at }
  way.till, way.rest = moment.later(at, rest, flicks(length))
  if current then way.outer = current.goes; current.goes = way end
  return way
end
-- its lines took until then
function T.end_way(way) current.goes, current.time, current.rest = way.outer, way.till, way.rest end
-- For a loop: where its lines are before a round, and one step after it if no time went by in it
-- That time is its own: if it was held in this round, all its moments are later (`moved`), but this one lies in a loop
function T.mark()
  local task = current
  if not task or task.testing then has_time(true) end
  if task.moved then return task.time - task.moved end
  return task.time
end
function T.breathe(t0)
  local task = current
  if task.time <= t0 or task.moved and task.time - task.moved <= t0 then T.frame() end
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
  current.loops = current.loops or {}; table.insert(current.loops, t)
  local function done()
    for i = #current.loops, 1, -1 do if current.loops[i] == t then table.remove(current.loops, i) end end
  end
  while not t.dead do
    T.frame()
    if not t.dead and not look(cond) then done() kill(t) return end
  end
  done()
  if t.wrong then error(t.wrong[1], 0) end
  current.time, current.rest = t.time, t.rest
end
-- each `every` that waits for its gate, until `all_begin` finds that open: its task, and the gate
kept.gated = {}
function T.wait_for_gate(task, gate) kept.gated[#kept.gated + 1] = { task = task, gate = gate } end
function T.rule_every(me, time, fn, gate)                                  -- time: a function, asked before each round
  local t = spawn(me, function()
    while true do
      T.wait(time()); spawn(me, fn)
      -- its lines go first: they may change the time
      current.last = true; turn(); current.last = nil
    end
  end)
  if not kept.started or not can_begin(gate, nil, nil, me) then t.wake = FAR; T.wait_for_gate(t, gate) end
end

-- ---------------------------------------------------------------- a long calculation lets everything else breathe
-- the others get their turn, but who began these lines still waits for them
local function breath() local task = current; task.breath = true; frame(); task.breath = nil end
-- what a calculation has done since somebody last looked at the clock: rounds, and items copied
kept.work = 0
kept.began = nil                                                     -- when it began, as T.patience counts
function T.long()
  local done = kept.work + 1                                         -- a local, for each round of a loop comes by here
  kept.work = done
  if done < 1000 then return end
  local patient = T.patience
  patient.worked(done)
  kept.work = 0
  local says = patient.ask(kept.began, current and coroutine.running() == (current.within or current.co))
  if says == "give way" then
    local it = T.it                                                  -- others ask in between
    breath()
    T.it, kept.began = it, patient.now()
  elseif says == "give up" then
    throw("too much", ("This has been going round for %s without an end."):format(patient.most))
  end
end

-- ---------------------------------------------------------------- running a task: a wait ends, a mistake is caught
-- where it is told: the test is what has to change, not the word it uses
local function test_line(bad, test) if mistake_kind(bad) == "takes time" then return places.begins(test) end end
local function goes_wrong(t, err)                                     -- and somebody else has to know: `catch`
  -- who told these lines goes on right here, in `run`, and not when it is due again
  local w = t.on and t.waiter
  if w then t.waiter = nil end
  kill(t)
  if w then t.waiter = w end
  t.broken, t.wrong = true, { err }
  if t.on and not (t.found and t.found[1] == err) then t.found = { err, places.where(err, t.co) } end
end
local function run(t)
  local before = current
  -- after a real wait it isn't in the ones that told it any more
  if not before and t.started and not t.breath then t.tolds = 0 end
  t.started = true; t.fresh = nil
  -- in how many others it runs right now. After a wait it isn't in the one that began it any more
  t.inside = before and (before.inside or 0) + (before.tries or 0) + 1 or 1
  current = t
  if t.wake > t.time then t.time, t.rest = t.wake, 0 end
  local was, done = kept.began, kept.work
  kept.began = T.patience.now(); kept.work = 0
  local ok, err = resume(t.co)
  current = before
  -- for the lines it runs in, this was all one calculation
  if before then kept.began, kept.work = was, done + kept.work end
  if not ok and t.catch then
    goes_wrong(t, err)
  -- the lines it started end with it
  elseif not ok then
    kill(t); t.broken = true
    limits.through(ok, err)
    local found = places.where(err, t.co)
    -- a word of an app, and here is the one who told it
    if t.found and t.found[1] == err then found = t.found[2] end
    if not found.line and before then found.line = places.line_in() end
    problem(err, found, t, t.testing and test_line(err, t.testing))
  end
  if status(t.co) == "dead" then t.dead = true end
  local me = t.me
  -- first of all: nobody waits for one that is held
  if me.HeldStill and not t.dead and not t.on and t.lets == nil then held.stand(t) end
  if me.Since and me.Lines == t and not t.breath then settle(me) end
  local w = t.waiter
  if not w then return end
  -- lines that a thing was told stand still with that thing. Who told them waits for them, so there is a `w`
  if t.on and t.on.HeldStill and not t.dead then held.stand(t) return end
  -- who began it goes on right away, and then who began that one: no time goes by
  if t.dead or not t.breath then
    t.waiter = nil
    if w.still then return held.wakes(w) end
    w.wake, w.time, w.rest = t.time, t.time, t.rest
    if not w.dead then run(w) end
  end
end
-- The lines of a `try`: gives back yes and what they gave, or no and what went wrong, in Tell's words. They run in a
-- coroutine of their own, because Lua 5.1 can't wait inside a pcall; when they wait, this waits.
function T.try(fn)
  local at, co = current or OUTSIDE, create(fn)
  local within, tried, deep, word, testing = at.within, at.trying, at.deep, at.word, at.testing
  local app, typed, doing, waits, goes, tight = at.app, at.typed, at.doing, at.waits, at.goes, at.tight
  local loops, tries, goes_on = #(at.loops or {}), at.tries or 0, at.goes_on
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
    ok, a, b = resume(co)
    at.within = within
    if status(co) == "dead" then break end
    yield()
  end
  at.trying, at.tries = tried, tries
  if ok then return true, a, b end
  at.goes_on = goes_on
  -- the lines of a `while` in it stop too
  for i = #(at.loops or {}), loops + 1, -1 do kill(at.loops[i]); at.loops[i] = nil end
  -- a limit of the computer isn't for an `else`: what it did so far would be half
  if mistake_kind(a) == "too much" then error(a, 0) end
  limits.through(ok, a)
  local found = at.found and at.found[1] == a and at.found[2]
  a = mistake_kind(a) and a.text or own_words(tostring(a), at, found or places.where(a, co))
  -- what was being done when it went wrong isn't any more
  at.deep, at.word, at.testing, at.app, at.typed, at.doing = deep, word, testing, app, typed, doing
  at.waits, at.goes, at.tight = waits, goes, tight
  return false, a
end

-- ---------------------------------------------------------------- tests
-- `look`, above, asks one inside of a task. `ask` does it outside of any, for each `when` and `while` at every step
-- forgets the word that was done last outside any task
local function outside() OUTSIDE.deep, OUTSIDE.word, OUTSIDE.app, OUTSIDE.typed = 0, nil, nil, nil end
-- one function for all tests: every thing asks several at each look
local asked_at
local function keep_place(bad) if bad ~= NOT_YET then asked_at = places.where(bad) end return bad end
-- A test outside any task: no breath, and a mistake comes back as the third: what it is and where. In LuaJIT there
-- is no room left to look when a word of an app did itself without an end: then it is the line where the test begins
local function ask(cond)
  if OUTSIDE.word or OUTSIDE.app then outside() end                  -- each word puts one of them there
  T.it = nil
  local ok, v = xpcall(cond, keep_place)
  if ok then return v, T.it == nil and T.nothing or T.it end
  limits.through(ok, v)
  OUTSIDE.typed, OUTSIDE.doing = nil, nil                            -- the word whose place it was isn't done any more
  if v == NOT_YET then return false end
  local found = asked_at or { line = places.begins(cond) }
  asked_at = nil
  return false, nil, { v, found }
end
kept.peeked = setmetatable({}, { __mode = "k" })                     -- the functions that had their mistake told
kept.too_long = setmetatable({}, { __mode = "k" })                   -- those of T.for_later without an end
-- What an app has out of the program is done here outside any task, as if nobody had asked: with patience of its own,
-- and what goes wrong is told right here, but not if `quiet`. later: what T.for_later knows about it. Gives yes and
-- what fn gives, or no and what went wrong
local function aside(fn, quiet, later)
  local it, before, found = T.it, current, nil
  local was, done, app, typed, outer = kept.began, kept.work, OUTSIDE.app, OUTSIDE.typed, OUTSIDE.later
  local deep, word, doing = OUTSIDE.deep, OUTSIDE.word, OUTSIDE.doing
  current, kept.began, kept.work = nil, T.patience.now(), 0
  outside()
  OUTSIDE.app, OUTSIDE.later = later and later.word, later
  local ok, v = xpcall(fn, function(bad)
    if bad == NOT_YET or quiet then return bad end
    -- what takes time in a text is told where the text stands, for that has to change
    found = places.where(bad, nil, before == nil and mistake_kind(bad) == "takes time"
      and (not later or later.how == "live"))
    -- a taught word that is gone by now: none of its lines is being done, and a line further out isn't about it
    if later and later.how == "taught word" and OUTSIDE.deep == 0 then found.line = nil end
    return bad
  end)
  if not ok and v ~= NOT_YET and not quiet and not limits.stopped(v) then
    if not later then kept.peeked[fn] = true end
    problem(v, found or { line = places.begins(later and later.fn or fn) }) end
  current, T.it, kept.began, kept.work = before, it, was, done
  OUTSIDE.doing, OUTSIDE.later = doing, outer
  if later then OUTSIDE.deep, OUTSIDE.word = deep, word end
  if later or typed ~= nil then OUTSIDE.app, OUTSIDE.typed = app, typed end    -- a word that a test does goes on
  return ok, v
end
-- for an app: what a function from the program gives right now, asked outside any task
function T.peek(fn)
  local ok, v = limits.through(aside(fn, kept.peeked[fn]))
  if ok then return v end
end
-- Does a word of an app that gets functions out of the program, see T.for_later. As long as it is done it stands in
-- `doing` of the task: { app = that word, outer = the one around it, clock = outside a task the moment }. What goes
-- wrong leaves it there: a `try` puts back what was, a task is over, and outside of them it is old with the next moment
local function done_by(at, outer, ...) at.doing = outer; return ... end
function T.doing(name, run, ...)
  local at, outer = current or OUTSIDE, nil
  if at.doing and (current or at.doing.clock == T.clock) then outer = at.doing end
  at.doing = { app = words[name], outer = outer, clock = not current and T.clock or nil }
  return done_by(at, outer, run(...))
end
local function still_done(doing)
  local d = (current or OUTSIDE).doing
  while d and d ~= doing do d = d.outer end
  return d ~= nil and (current ~= nil or d.clock == T.clock)
end
function T.nobody_does() if not current then OUTSIDE.doing = nil end end      -- a mistake that an app's moment caught
-- What an app of kit 4 gets for the person's lines, a text that stays up to date or a taught word. While its own word
-- is being done, what goes wrong in there goes out through it, to the task. At any other time, from an event or another
-- word, there may be no task, or one that has nothing to do with it: so it is told right here, and the app goes on.
-- how: the kind of the value, or "lines". Those give yes if all of them were done. me: the thing whose word got them,
-- if they aren't done while it is held. A text that stays up to date is only looked at, so that has none
local laters = 0                                                     -- in how many it is right now, so 0 in between
local ITSELF = "These lines do themselves again and again, one inside the other, and that is too deep."
function T.for_later(fn, how, me)
  local doing = (current or OUTSIDE).doing
  local later = { fn = fn, how = how, word = doing and doing.app }
  local function all_of(...)
    if how ~= "lines" then return fn(...) end
    fn(...); return true
  end
  return function(...)
    if still_done(doing) then return all_of(...) end
    if me and me.HeldStill then return nil, ("%s is held still."):format(held.called(me)) end
    if kept.too_long[fn] then return nil end
    -- as deep as a `get` may be. It ends all of them, or each would try the next one
    if laters >= INNER then throw("too much", ITSELF) end
    local args, n = { ... }, select("#", ...)
    laters = laters + 1
    local ok, v = aside(function() return all_of(unpack(args, 1, n)) end, false, later)
    laters = laters - 1
    limits.through(ok, v)                                            -- not before it is counted down
    if ok then return v end
    -- it would take as long again each time. The next program tries them again (T.replace), and so does another card
    if mistake_kind(v) == "too much" then kept.too_long[fn] = true end
    if laters > 0 and mistake_kind(v) == "too much" and v.text == ITSELF then error(v, 0) end
    return nil
  end
end
-- before the test of an `if`, and after it: what it found
function T.look_anew() T.it = nil; return true end
function T.found(before) if T.it ~= nil then return T.it end return before == nil and T.nothing or before end
local function add_rule(me, r)                                        -- `Rules` is no as long as it has none
  me.Rules = me.Rules or {}
  r.asks = r.cond
  table.insert(me.Rules, r)
end
function T.rule_when(me, cond, fn, gate) add_rule(me, { cond = cond, fn = fn, gate = gate }) end
function T.rule_while(me, cond, fn, gate) add_rule(me, { cond = cond, fn = fn, lasts = true, gate = gate }) end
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
    if me.Rules and not me.Gone then if kept.trial.fresh[me] then check(me) else only_ask(me) end end
  end
end
local function check_all()
  -- patience begins here, not with the last task that ran
  kept.began, kept.work = T.patience.now(), 0
  -- Those that a test brings are looked at the next time. The list itself is another one only after a step
  local things = T.things
  if kept.trial then return check_in_trial(things) end
  for i = 1, #things do
    local me = things[i]
    if me.Rules and not me.Gone then check(me) end
  end
end

-- ---------------------------------------------------------------- a moment and its rounds
local begin                                                          -- of a kind. It needs the things, and they this
local function begins_later(kind)
  for _, k in ipairs(kept.unbegun) do if k == kind then return end end
  kept.unbegun[#kept.unbegun + 1] = kind
end
local function all_begin()
  -- that isn't a wait, so what uses their values isn't due yet
  local opening = kept.opening
  kept.calculates = kept.at_first and not opening.dead and opening.breath and not opening.goes_on
  kept.at_first = kept.calculates
  kept.started = true
  local more
  repeat                                                             -- one that begins may be what another waits for
    more = false
    local all = kept.unbegun
    kept.unbegun = {}                                                -- what an app puts there meanwhile goes in too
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
  until not more or not kept.unbegun[1]
  for i = #kept.gated, 1, -1 do
    local h = kept.gated[i]
    if h.task.dead or not h.task.still and can_begin(h.gate, nil, nil, h.task.me) then
      h.task.time, h.task.rest = T.clock, 0
      wake_at(h.task, T.clock)
      table.remove(kept.gated, i)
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
local look_at_lengths                                                -- of units, see "what the host does"
-- How time goes on. `reached`: all before it is done, and nothing can happen there any more. next_step: when the next
-- work of a step is due: at `T.now`, or one later if that is done. happened: { at, fn }, in their order, what comes
-- from outside. sent: what came without a time. from, rounds, said: since when it goes round and no time goes by, how
-- often, and was that told. Whoever runs it may send something before the program begins: `begins` is told before that
kept.happened, kept.sent = {}, {}
local function begin_time()
  T.now, T.clock, kept.due, kept.step, kept.next_step = 0, 0, FAR, 0, step_at(1)
  kept.reached, kept.from, kept.rounds, kept.said, kept.lengths = 0, -FAR, 0, false, nil
  kept.good, kept.unwell = {}, {}
end
begin_time()
-- Lines that a thing was told come when those of who told them would, and not with their own place in T.tasks.
-- kept.in_lines: somebody waits for such lines
kept.in_lines = nil
local function in_places(ready)
  local some = false
  for _, t in ipairs(ready) do some = some or t.on ~= nil end
  if not some then return end
  local at, place = {}, {}
  for i, t in ipairs(T.tasks) do at[t] = i end
  for i, t in ipairs(ready) do
    local first = t
    while first.on do first = first.parent end
    place[t] = (at[first] or at[t]) + i / (#ready + 1)
  end
  table.sort(ready, function(a, b) return place[a] < place[b] end)
end
-- One round of what is due up to then. At one moment `when`, `every` and the rest go first, then each `while`
local function round(till)
  local ready, last, first, soon = {}, {}, FAR, FAR
  for _, t in ipairs(T.tasks) do if not t.dead and (not kept.trial or t.trial == kept.trial) then
    local wake = t.wake
    if wake > till then soon = min(soon, wake)
    else
      first = min(first, wake)
      if t.last then last[#last + 1] = t else ready[#ready + 1] = t end
    end
  end end
  if kept.in_lines then in_places(ready); in_places(last) end
  if #ready == 0 then ready, last = last, ready end
  if #last > 0 then soon = first end                                 -- they come in the next round
  kept.due = soon
  if #ready == 0 then return end                                     -- what was due was killed
  if first - kept.from < NEAR then kept.rounds = kept.rounds + 1
  else kept.from, kept.rounds, kept.said = first, 0, false end
  if kept.rounds > ROUNDS then kept.said = endless(ready, kept.said) or kept.said end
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
  local a = kept.happened[1]
  return min(kept.due, kept.next_step, a and a.at or FAR)
end
-- All of one moment, in this order: what was sent, what happened from outside just then, one look at the tests, what is
-- due, and the work of the step if one falls there. All that comes before what is due may stop a clock, and then no
-- wait in it ends: so the lengths are looked at right there, and behind `before step` too (`T.stepped`). Two lengths
-- that are the same, reached in two ways, may round to both sides: so what is due one flick later is due now.
local function do_moment(at)
  if at > T.now then
    kept.step, T.now = kept.step + 1, kept.next_step
    if T.before_step then kept.before = at; T.before_step(); kept.before = nil end
  end
  if at > T.clock then T.clock = at end
  if kept.sent[1] then
    local now = kept.sent
    kept.sent = {}
    for _, fn in ipairs(now) do fn(T) end
    if kept.lengths then look_at_lengths() end
  end
  local a, is_step = kept.happened[1], at == kept.next_step
  local looks = is_step
  while a and a.at <= at do
    table.remove(kept.happened, 1)
    a.fn(T)
    if kept.lengths then look_at_lengths() end
    a, looks = kept.happened[1], true
  end
  if looks then all_begin() end
  local till = at + 1
  while kept.due <= till do round(till) end
  if not is_step then return end
  T.tasks, T.things = living(T.tasks, "dead"), living(T.things, "Gone")
  kept.next_step = step_at(kept.step + 1)
  if T.after_step then T.after_step() end
end

-- ---------------------------------------------------------------- what the host does
-- Where the texts of a call stand: `T.call_at` says it so to T.call, for a call hands on once
local place_of = false
-- Somebody stopped it, wherever it was just then: nothing is being done any more. All that is empty or 0 between two
-- moments is that again, and what was due just then still is, if the host goes on
local function nothing_is_done()
  current, inner, laters, asked_at, place_of, kept.due = nil, 0, 0, nil, false, T.clock
  unheard = {}
  -- `do_moment` gives T.now and this one new values, one after the other
  kept.step = floor(T.now / T.TICK + 0.5)
  -- lines that had come to their end, and nobody had noted it yet
  for _, t in ipairs(T.tasks) do if not t.dead and status(t.co) == "dead" then kill(t) end end
  for k in pairs(OUTSIDE) do OUTSIDE[k] = nil end
  kept.before = nil
end
-- what still goes wrong is told too, never thrown at the host
local function safe(fn)
  local found
  local ok, err = xpcall(fn, function(bad) found = places.where(bad); return bad end)
  if ok then return end
  if limits.stopped(err) then nothing_is_done(); error(err, 0) end
  problem(err, found, current); current = nil
end
-- How a host goes on. All times here are its own, in flicks, taken to the nearest whole one: for sample n
-- `n * T.SECOND / rate`, always from the count. It may cut time as it likes, the same comes out.
-- where it is; in the middle of a piece the moment that is done
local function there() return max(kept.reached, T.clock) end
-- The moment that comes, while the apps hear that a step begins, and nothing in between
kept.before = nil
-- The same for who holds: before a step it is the moment that comes, for all up to that one is done. By `there` it
-- would hang on how the host cuts time
local function now_there() return max(there(), kept.before or 0) end
-- Has a unit another length than when it was last asked? Then what is left of each wait in it is worked out anew, from
-- where the host is. That is asked after each moment and when the host goes on, so before anything else can happen, and
-- however time is cut nothing is late. An app doesn't have to say it: it may be a line of the person that changed it.
-- A unit that gives no length is asked on, and until it does again the last one holds (`length_of` in values.lua)
function look_at_lengths()
  if current or kept.trial then return end                           -- the host asks in the middle of a moment
  local lengths, changed = kept.lengths, nil
  for _, u in ipairs(vocabulary.along) do
    local known = lengths[u.name]
    if known and is_used(known, u.name) then
      local n = length_of(u)
      if n ~= known.length then changed = changed or {}; changed[u.name] = n end
    end
  end
  if not changed then return end
  local now = now_there()
  for _, t in ipairs(T.tasks) do
    local w = not t.dead and not t.still and t.waits                 -- `move_along` does it for one that is held
    while w do anew_along(t, w, changed, now); w = w.outer end
  end
  -- at the end: if somebody stops it halfway, the next look does the rest
  for name, n in pairs(changed) do lengths[name].length = n end
end
function T.stepped() if kept.lengths then look_at_lengths() end end    -- `on("before step")` is done (kit.lua)
local function do_before(time) while true do
  local at = coming()
  if at >= time then return end
  do_moment(at)
  if kept.lengths then look_at_lengths() end
end end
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
  if kept.lengths then look_at_lengths() end
  if coming() < time then safe(function() do_before(time) end) end
  kept.reached = time
end
function T.step() T.go_to(T.began + kept.next_step + 1) end          -- goes on to just after the next step
-- fn(T): what happens then, from outside, and all tests are looked at right then. Without a time it is there when the
-- program goes on, and whatever comes first finds it: so what was clicked is where it was seen.
function T.happens(time, fn)
  if not time then kept.sent[#kept.sent + 1] = fn return end
  time = not_back(time)
  local i = #kept.happened
  while i > 0 and kept.happened[i].at > time do i = i - 1 end
  table.insert(kept.happened, i + 1, { at = time, fn = fn })
end
function T.reached() return T.began + there() end
function T.ahead()                                                   -- what was to happen and hasn't: { at, fn }
  local r = {}
  for i, fn in ipairs(kept.sent) do r[i] = { fn = fn } end
  for _, a in ipairs(kept.happened) do r[#r + 1] = { at = T.began + a.at, fn = a.fn } end
  return r
end
-- When something is due next, or nil if nothing can happen any more. A `when` that asks something from outside is
-- looked at with each step, and so is a clock that stands still while something waits: it may go on at any time. `due`
-- won't do: a task that was killed may still be counted there.
function T.waiting()
  if kept.lengths then look_at_lengths() end
  local soon = kept.happened[1] and kept.happened[1].at or FAR
  if kept.sent[1] or T.program and T.program.outside then soon = min(soon, kept.next_step) end
  for _, t in ipairs(T.tasks) do if not t.dead then
    -- a clock that stands still, or a thing that is held: that may change at any time
    local stopped = t.still or t.wake == FAR and t.waits and t.waits.sleeps
    soon = min(soon, stopped and kept.next_step or t.wake)
  end end
  -- a thing that was put there and may begin now
  for _, kind in ipairs(kept.unbegun) do
    if kind.idle and can_begin(kind.gate, kind) then
      soon = min(soon, kept.next_step)
    end
  end
  return soon < FAR and T.began + soon or nil
end

-- ---------------------------------------------------------------- kinds and things
local cards                                                          -- what cards.lua does for these lines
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
  if kept.trial then kept.trial.fresh[me] = true end
end
-- One that is held, or is a part of such a one, begins when it is let go, as if an app had put it there just then
local function begins_held(me)
  local kind = me.Kind
  held.hold(me)
  if me == T.main then kept.opening = { kids = {} } end              -- its lines may still give what others wait for
  kind.idle = kind.idle or {}
  for _, t in ipairs(kind.idle) do if t == me then return end end
  table.insert(kind.idle, me)
  begins_later(kind)
end
-- Its rules, and then its own lines from the top. Its first values are there straight away
local function first_lines(me)
  local kind = me.Kind
  if me.HeldStill or me.Outer and me.Outer.HeldStill then return begins_held(me) end
  if me.Stays then inside.begin_held(me) end
  kind.from = T.program                                              -- the one its words are from
  if me.Since then me.Since.program = T.program end
  kind.rules(me, kind)
  local task = spawn(me, function() kind.lines(me, kind) end)
  me.Lines, task.begins = task, me
  if me == T.main then kept.opening = task end
  if me.Card then cards.begins(me) end
  local was, done = kept.began, kept.work
  run(task)
  -- `run` begins the patience anew where there is no task. For lines that an app does later it is still the same one
  if not current and OUTSIDE.later then kept.began, kept.work = was, done + kept.work end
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
  unheard[me] = true
  if T.on_new then T.on_new(me, from) end
  unheard[me] = nil
  if me.Gone and T.on_gone then T.on_gone(me, "late") end
  if not me.Gone and me.HeldStill and T.on_held then T.on_held(me, true) end
  if me.Card then cards.arrive(me) end
  if T.replaces then since_now(me, alone) end
  if me.Card then cards.begins(me) end                               -- it was reached, so it isn't what it begins with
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
  for _, me in ipairs(all or NONE) do
    if not me.Gone then arrives(me, me.Card.from()) end
    unheard[me] = nil
  end
end
-- from: for the app, in T.on_new. alone: no line brings it, it is just there
local function new(kind, from, alone)
  not_endless(kind, current and (current.inside or 0) + (current.tries or 0) + 1 or 1)
  -- also one that a line makes: from now on there was one
  kind.begun = true
  local me = kind.name == "Program" and T.main or new_thing()
  set_up(me, kind, from)
  if (T.vocabulary.puts or T.vocabulary.saves) and me ~= T.main then me.Card = cards.blank(kind, from) end
  arrives(me, from, alone)
  is_there(me)
  if me == T.main then
    table.insert(T.things, 1, table.remove(T.things))                -- it is the first one
    all_arrive()
  end
  first_lines(me)
  return me
end
function T.new(kind, from) return new(kind, from) end
-- An app puts one there (cards.lua). Its lines begin with those of all others that haven't, in `all_begin`: at this
-- moment, if all that they need is there
local function put(me, kind)
  local card, maker, at = me.Card, current and current.begins, current and current.time or T.clock
  -- one whose first lines put the next, and no time goes by, would never end
  local deep = maker and maker.Card and maker.Card.at == at and maker.Card.deep + 1 or 0
  if maker then not_endless(kind, deep) end
  card.deep, card.at = deep, at
  set_up(me, kind)
  if early then early[#early + 1] = me; unheard[me] = true else arrives(me, card.from()) end
  is_there(me)
  kind.begun = true
  kind.idle = kind.idle or {}
  table.insert(kind.idle, me)
  begins_later(kind)
end
function T.remove(me)
  local was, lost = me.Gone, me.Kind.lost
  local came = true
  for _, t in ipairs(early or NONE) do came = came and t ~= me end
  if came and not was then last_values(me) end
  me.HeldFor = held.stood_of(me)                                     -- from now on nothing of it stands still
  me.Gone = true
  -- one that waits for its lines to come back (cards.lua) doesn't any more
  for i, t in ipairs(was and lost or NONE) do if t == me then table.remove(lost, i) break end end
  -- one that never came doesn't go
  for i, t in ipairs(early or NONE) do if t == me then table.remove(early, i); was = true break end end
  for _, t in ipairs(T.parts_of(me)) do T.remove(t) end              -- its parts go with it
  local mine = me.Outer and me.Outer.Parts[me.Kind.name]
  for i, t in ipairs(mine or {}) do if t == me then table.remove(mine, i) break end end
  for i, t in ipairs(me.Kind.all) do if t == me then table.remove(me.Kind.all, i) break end end
  for _, t in ipairs(T.tasks) do if t.me == me or t.still and t.on == me then kill(t) end end
  if not was and T.on_gone then T.on_gone(me, unheard[me] and "early") end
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

-- ---------------------------------------------------------------- who uses a thing waits until it has begun
-- `idle` of a kind: its things whose lines haven't begun, since an app put them there (`put`) or they are new, and
-- outer things that get such a part (replace.lua)
function begin(kind)
  if kind.outer then                                                 -- a part comes with the thing it is in
    local family = whole_family(kind)
    begin(family)
    if family.idle and not held.only_held(family.idle) then return end
  end
  local idle = kind.idle
  if kind.begun and (not idle or held.only_held(idle)) then return end      -- those that are held stay in `idle`
  -- only asked about
  if kind.gate and (not current or current.testing) and not can_begin(kind.gate, kind) then return end
  kind.idle = nil
  for _, t in ipairs(idle or NONE) do
    if t.Kind ~= kind then T.own_part(t, kind.name) elseif not t.Gone then
      first_lines(t)
      if t == T.main then                                            -- it was held until now: as in `all_begin`
        kept.at_first = not kept.opening.dead and kept.opening.breath and not kept.opening.goes_on
        kept.calculates = kept.at_first
      end
    end
  end
  if not kind.waits and not kind.begun and kind.name ~= "Program" then kind.begun = true; new(kind, nil, true) end
end
function T.live(kind)                                               -- each kind keeps its own list, so asking is quick
  begin(kind)
  local r = {}
  for _, t in ipairs(kind.all) do if not t.Gone then r[#r + 1] = t end end
  return r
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
-- word of an app that takes no time nothing can wait. For one that is held everybody waits, for somebody lets it go.
-- its_own: the lines that ask belong to it, so they wait while it is held, also if it has begun
local function until_begun(t, its_own)
  local kind, me, app = t.Kind, current, current and current.app
  while me and not t.Gone and (its_own and t.HeldStill or kind.idle and not rawget(t, "Lines")
    and (t.HeldStill or not can_begin(kind.gate, kind))) do
    if app and not (app.takes_time or app.opens) then return end
    if t.HeldStill then held.remark_waits(t) elseif waits_for(kept.opening, me, {}) then break end
    local it = T.it
    me.awaits = not t.HeldStill and kept.opening or nil
    frame()
    me.awaits = nil
    T.it = it
  end
  if kind.idle and not t.Gone then begin(kind) end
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
-- Lines that a thing is told are done in the middle of those of who tells them, who waits for them. They stand still
-- with the thing, and who told them doesn't: so each of the two may go on while the other is held, and they are a task
-- of their own, `t`. All else is as if they weren't: they count as lines of who tells them, they come when these would
-- (`in_places`), and what goes wrong goes wrong there. Once who told them goes on they are the thing's own, as with
-- `tell cat hop`. That is only for apps that may hold something. And not deeper than `run` goes, or where nothing can
-- wait: there both stand still, or none
local function not_its_kid(t)
  local kids = t.parent.kids
  for i = #kids, 1, -1 do if kids[i] == t then table.remove(kids, i) return end end
end
local function on_their_own(t)
  not_its_kid(t)
  t.me, t.on, t.parent, t.catch, t.trying, t.begins = t.on, nil, nil, nil, nil, nil
  kept.tasks_by = nil                                                -- held.lua knows them by whose they are
end
local AS_IT_IS = { "tight", "trying", "deep", "word", "app", "typed", "doing", "tolds", "whiles", "goes_on" }
local function told_lines(on, fn)
  local mine = current
  local t = spawn(mine.me, function() fn(on) end, mine, nil, true)
  t.on, t.catch, t.started = on, true, true
  for _, k in ipairs(AS_IT_IS) do t[k] = mine[k] end
  t.inside = (mine.inside or 0) + (mine.tries or 0) + 1
  -- what `run` does, but with the patience of these lines
  current = t
  local ok, err = resume(t.co)
  current = mine
  if not ok then goes_wrong(t, err) end
  if status(t.co) == "dead" then t.dead = true end
  if on.HeldStill and not t.dead then held.stand(t) end
  if t.dead then
    mine.time, mine.rest = t.time, t.rest
    -- most are done at once, and a hundred thousand of them in one moment would take 170 MB until the next step
    if T.tasks[#T.tasks] == t then T.tasks[#T.tasks], kept.tasks_by = nil, nil end
  else kept.in_lines = true end
  while not t.dead and not t.still do
    t.waiter, mine.wake, mine.breath = mine, FAR, t.breath
    yield()
    mine.breath = nil
  end
  if not t.dead then on_their_own(t)
  else
    not_its_kid(t)
    mine.word = t.word
    if t.wrong then
      -- it went wrong here, in the middle of what was being done there
      for _, k in ipairs(AS_IT_IS) do mine[k] = t[k] end
      mine.testing, mine.found = t.testing, t.found
      error(t.wrong[1], 0)
    end
  end
  if held.whose(mine).HeldStill then rest_here(mine.app) end
end
-- Lines under a line that brings a thing, like `hatch cat` or `mine = hatch cat`, aren't told: they give it its first
-- values, so they wait for one that is held. That is known where the line is read (`T.about_new`, compiler/lines.lua)
local function about(who, fn, new)
  for _, me in ipairs(T.is_thing(who) and { who } or T.items(who)) do
    local thing = T.is_thing(me)
    if thing and me.HeldStill and not me.Gone and not new then
      inside.remark(("`%s` is held still, so it doesn't do these lines."):format(T.text(me)))
    else
      if thing and (me.Kind.idle or new and me.HeldStill) then until_begun(me, new) end
      if thing and T.holds and has_place() and me ~= held.whose(current)
        and (current.inside or 0) + (current.tries or 0) < NESTED_MOST - 10 then told_lines(me, fn) else fn(me) end
    end
  end
end
function T.about(who, fn) about(who, fn, false) end
function T.about_new(who, fn) about(who, fn, true) end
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
    if t.HeldStill then held.remark_waits(t) end
    me.awaits = lines; T.frame(); me.awaits = nil
  end
end
inside.until_begun, inside.until_given = until_begun, until_given
need("dots")(T, inside)

-- ---------------------------------------------------------------- words
-- Where an app of kit 4 asks for a thing, a layer stands for the one it is about. LAYER: which one, in its metatable
local LAYER = {}
function T.thing_of(v)
  local meta = type(v) == "table" and getmetatable(v)
  return type(meta) == "table" and rawget(meta, LAYER) or v
end
-- What the lines under a word like `loop` are about, for as long as they run: it has what they give it, and all else it
-- asks the thing. every(length): is it the turn of an `every` among them? told: its app is of kit 4, so `tell me hop`
-- goes there, and in older ones it is a mistake
function T.layer(me, every, told)
  return setmetatable({}, inside.own { __index = me, __tostring = function() return T.text(me) end, every = every,
    [LAYER] = T.thing_of(me), told = told })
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
function T.knows(me, name) return me.Kind.words[lower(name)] ~= nil end      -- was it taught here?
-- How deep taught words may be in each other: half of the least any Lua takes, 2045 on LuaJIT with eight values
-- (measured 2026-12-23)
local DEEP = 1000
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
local function in_tight(own, me, ...)                                -- see `rest_here`
  local task = current
  local was = task.tight
  task.tight = true
  local r = own(me, ...)
  task.tight = was
  return r
end
-- I do it: my lines wait until it is done. Always gives one value back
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
    at.deep = deep; at.word = name; at.app = nil
    local r
    if app and current and not (app.takes_time or app.opens) then r = in_tight(own, me, ...) else r = own(me, ...) end
    at.deep = deep - 1; at.app = app
    if r == nil then return T.nothing end return r
  end
  local w = words[name]
  -- the second: a built program, run without its app
  if not w then T.no_word(me, name, ("There is no word `%s` here."):format(name)) end
  if w.under and T.is_thing(me) then T.fail(w.goes_under) end
  local app, before, time = at.app, at.typed, at.time                -- what is being done, for when it goes wrong
  at.app = w; at.typed = typed
  local r = w.run(me, ...)
  at.app = app; at.typed = before
  if at.time ~= time and not w.takes_time and not w.opens then       -- lines under it may take a breath
    T.fail(T.broken(name, ("%s, word `%s`: it let time go by, so it needs `takes_time = true`"):format(w.app, name)))
  end
  if me.HeldStill then rest_here(app) end
  if r == nil then return T.nothing end return r
end
function T.call_at(me, name, place, ...)
  place_of = place
  return T.call(me, name, ...)
end

-- ---------------------------------------------------------------- tell
-- Someone else does it, at once, as far as it goes without waiting: the next line sees what it did. After a `wait` in
-- it, it goes on by itself, beside this one. It is a task of its own, so a mistake in it stops only its own lines.
-- how many may be told at one moment by some that were told: 500 things 200 times
local TOLD = 1e5
kept.told_at, kept.told_count, kept.told_tasks = nil, 0, {}
local NOBODY_HEARS = "These lines are all done at one moment, outside of all others, so nobody can be told something "
  .. "in them. Put the `tell` under a `when` or an `every` of its own."
local function send(who, typed, name, ...)
  if not current or current.testing then
    if not current and OUTSIDE.later and OUTSIDE.later.how == "lines" then T.fail(NOBODY_HEARS) end
    T.fail("A test is asked again and again, and so is a line that stays up to date, "
      .. "so nobody can be told something in it. Put the `tell` under a line of its own.") end
  local args, n, everyone = { ... }, select("#", ...), who == T.everyone
  local function go(me)
    if me.HeldStill and not me.Gone then
      if everyone then return end
      return inside.remark(("`%s` is held still, so it doesn't do `%s`."):format(T.text(me), name))
    end
    if me.Kind.idle then until_begun(me) end                         -- out of a list
    if me.Gone then return end                                       -- the one before it may have taken it away
    local mine = current
    if kept.told_at ~= mine.time then kept.told_at, kept.told_count, kept.told_tasks = mine.time, 0, {} end
    local tolds = mine.tolds or 0
    if tolds > 0 then kept.told_count = kept.told_count + 1 end      -- a plain loop is `T.long`'s to stop
    if kept.told_count > TOLD then                                   -- two that tell everyone double each time
      -- and all that came of it so far, or each would begin the same again
      for _, t in ipairs(kept.told_tasks) do kill(t) end
      kept.told_tasks = {}
      throw("too much", ("`%s` starts again and again and no time goes by. Put a `wait` in it."):format(name))
    end
    local own = me.Kind.words[name]
    if tolds >= DEEP then throw("too much", AGAIN:format(name)) end
    local t = spawn(me, function(m) T.call_at(m, name, typed, unpack(args, 1, n)) end)
    t.tolds = tolds + 1
    if own then t.fn = own; t.word_name = name end
    local it = T.it
    -- ten are left for what the last one makes or tries
    if (mine.inside or 0) + (mine.tries or 0) < NESTED_MOST - 10 then run(t) else t.fresh = true end
    if mine.me.HeldStill or mine.on then rest_here(mine.app) end
    -- too many in each other, so it is run outside of them; or a long calculation: it isn't done yet
    if t.fresh or t.breath then wait_for(t) end
    T.it = it
    if not t.dead then kept.told_tasks[#kept.told_tasks + 1] = t end
  end
  if everyone then
    for _, me in ipairs(T.items(who)) do if me.Kind.words[name] then go(me) end end
  else
    -- `go` waits for one that hasn't begun, but not if it is held
    for _, me in ipairs(T.is_thing(who) and { who } or T.items(who)) do
      -- `me` under a word that opens lines
      if T.thing_of(me) ~= me and getmetatable(me).told then me = T.thing_of(me) end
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
-- another one: wrong() looks once more, and gives a text if it can't be done. If it was held meanwhile, the word comes
-- when it goes on
local function let(me, wrong, name, ...)
  local args, n = { ... }, select("#", ...)
  -- told here, it is on the line of the app's word
  if current and (current.tolds or 0) >= DEEP then throw("too much", AGAIN:format(name)) end
  local t = spawn(T.main, function()                                 -- nobody's, so it goes on while that is held
    while cards.is_lost(me) or not me.Gone and (me.HeldStill or me.Kind.idle and not rawget(me, "Lines")
      and not can_begin(me.Kind.gate, me.Kind)) do frame() end
    if T.holds then current.lets = false else current.lets = nil end      -- without it nobody holds the left edge
    if me.Kind.idle then until_begun(me) end
    local why = not me.Gone and wrong()
    if why then T.fail(why) end
    T.send(me, name, unpack(args, 1, n))
  end, nil, nil, true)
  t.lets = true
  t.tolds = current and current.tolds                                -- a circle through an app is one too
  -- too deep: it comes at this moment still, see `send`
  if not current or (current.inside or 0) + (current.tries or 0) < NESTED_MOST - 10 then run(t) end
end
function T.send(who, name, ...) return send(who, false, name, ...) end
function T.send_at(who, name, place, ...) return send(who, place, name, ...) end

-- ---------------------------------------------------------------- a program begins and ends
-- program: what the compiler made, as data, and what is known about it. Only the first two have to be there.
--   run; map: where Tell's lines are, counted from the line where `run` begins
--   blocks: `Program` and each thing by its name, for whoever replaces it (replace.lua), and to say where a text stands
--     same: a sum of its Lua, without what only says how it goes with the others. at: the lines of the program it has
--     gives, begins: about its values, see `given` in compiler/begins.lua. The first has sums of that Lua
--     words: each word that is taught in it -> how many values it takes
--     card: with which values it begins, if an app says `puts` or `saves` (compiler/card.lua). taught: its words then,
--       each with the names of its values. off: its lines are turned off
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
  T.program, kept.in_order = program, letters.sorted(settings)
  begin_time()
  kept.told, kept.remarked, kept.trial = {}, { places = {}, had = {}, said_no = {} }, nil
  kept.programs = { places.known(program) }
  local G = new_thing(); T.main = G
  G.Parts, unheard = {}, { [G] = true }                               -- an app may hold it before it has begun
  safe(function()
    program.run(T, G)
    kept.opening, kept.started, kept.gated, early = nil, false, {}, {}
    kept.unbegun = {}; for i, name in ipairs(T.order) do kept.unbegun[i] = T.kinds[name] end
    kept.at_first, kept.calculates = true, false
    -- its things are known by now, so an app may put some there
    -- and give the program values that were reached before (cards.lua)
    if T.vocabulary.saves then G.Card = cards.blank(T.kinds.Program) end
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
  T.things, T.tasks, kept.happened, kept.sent, kept.due = {}, {}, {}, {}, FAR
  kept.lengths, kept.tasks_by = nil, nil
end

-- ---------------------------------------------------------------- for a new program that takes over, and for cards
-- A changed card is like a changed program: what was told before says nothing any more, and is told again if it
-- happens again. While a new program is tried nothing of that is needed, for it begins with nothing told
local function forget_told()
  if kept.trial then return end
  kept.told = {}
  kept.peeked, kept.too_long = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
  for _, t in ipairs(T.things) do
    local rules = t.Rules or t.HeldStill and t.HeldStill.rules or NONE
    for _, r in ipairs(rules) do r.told, r.too_long, r.asks = nil, nil, r.cond end
  end
  T.hear("changed")
end
local function this_moment()                                         -- what is due now, and what comes of it
  all_begin()
  while kept.due <= T.clock + 1 do round(T.clock + 1) end
end
for name, own in pairs { forget_told = forget_told, there = now_there, safe = safe, kill = kill,
  known = places.known, this_moment = this_moment, first_lines = first_lines,
  put = put, let = let, has_come = function(me) return not unheard[me] end,
  wake_at = wake_at, move_along = move_along, step_from = step_from } do inside[name] = own end
need("replace")(T, inside)
need("cards")(T, inside)
cards = inside.cards
return T
end
end
