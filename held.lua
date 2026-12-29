-- A thing, or the left edge, that is held still (`app.hold`): its clock stands still, it does none of its lines, and
-- nothing else notices.
-- Let go, it goes on from where it was, as if no time had gone by for it. NOTES.md, "A thing that is held still", says
-- why it is done so.
-- Nobody asks on the way of a step whether something is held. A held thing has no `Rules`, and each of its tasks has
-- FAR as `wake`, so nothing is due. What runtime.lua does itself is where such lines stop, and who begins without them.
-- Takes the runtime, and of `inside` `remark`; `there`, `wake_at`, `move_along`, `step_from` and `has_come` of
-- runtime.lua and `cards` of cards.lua when it needs them, for they come later.
-- Gives what stands at the end, and adds T.held, for an app, and T.at_of to the runtime.
-- Keeps these fields of a thing between two moments, there from the start (`new_thing` in own.lua). With a capital in
-- the middle, so no app can have a setting called so, whatever its kit:
--   HeldItself: yes if somebody holds the thing itself, and not only the one it is a part of
--   HeldStill: no, or { since = the moment it is held from, rules = its `Rules` until then }
--   HeldFor: how long it was held in all, in flicks, without the time since `HeldStill.since`
-- `still` of its tasks: { left, exact }. left: how much time was left up to `wake`. exact: it goes on at that very
--   moment, and not with a step
-- `moved` of its tasks: how long each was held in all
-- `round` of its tasks: { due, wake }, for what goes on with the picture. It was due then, and waits up to `wake`, the
--   step behind it. If it is held again meanwhile only what was left up to `due` is left, or one that is held at each
--   step would never go on
-- And `kept.tasks_by`, the tasks of each thing, see `tasks_of`.
return function()
local FAR = math.huge
return function(T, inside)
local kept = inside.kept

-- ---------------------------------------------------------------- a clock of its own
local function stood_of(me)                                          -- up to now. For one that is gone time goes on
  local still = me.HeldStill
  return still and not me.Gone and me.HeldFor + inside.there() - still.since or me.HeldFor
end
-- Where an app's moment is by now: a line of a thing took it (`of`), and it was held for `stood` until then. What was
-- added since is how far the moment has moved
local function at_of(m) return m.of and m.at + stood_of(m.of) - m.stood or m.at end

-- ---------------------------------------------------------------- its tasks
-- Whose lines a task does: those that somebody told a thing are done by that one's task, but they stand still with the
-- thing (`told_lines` in runtime.lua). One of `app.let` is nobody's: it stands at the left edge and waits for a thing
local NOBODY = { HeldStill = false, HeldFor = 0 }
local function whose(t) return t.on or t.lets == nil and t.me or NOBODY end
-- The one that t waited for is done, or stands still. If t is held itself, it goes on as soon as it is let go
local function wakes(t)
  if t.still then t.still.left, t.still.exact = 0, true else inside.wake_at(t, T.clock) end
end
local function stand(t)                                              -- its thing is held, and its lines don't run now
  local wake, since = t.wake, whose(t).HeldStill.since
  if t.round and t.round.wake == wake then wake = t.round.due end
  t.still = { left = wake - since, exact = wake == t.sleeps or not t.started or wake <= since }
  t.wake = FAR
  local waiter = t.waiter
  if waiter then t.waiter = nil; wakes(waiter) end
end
-- It was held for so long: gap. All moments that its lines have taken move by that
local function goes_on(t, now, gap)
  local still, way, wait = t.still, t.goes, t.waits
  t.still, t.moved = nil, (t.moved or 0) + gap                       -- its `time` is set anew when it runs
  if t.sleeps then t.sleeps = t.sleeps + gap end
  -- A `while` in it that ended, and its lines haven't noticed yet: they go on from where that one was
  for _, loop in ipairs(t.loops or {}) do if loop.dead then loop.time = loop.time + gap end end
  while way do way.from, way.till, way = way.from + gap, way.till + gap, way.outer end
  while wait do inside.move_along(t, wait, now, gap); wait = wait.outer end
  -- `move_along` has set its `wake`; or it waits for another task, or for its gate
  if t.waits and t.waits.sleeps or still.left == FAR then return end
  local wake = now + still.left
  if gap > 0 and not still.exact then
    t.round = { due = wake, wake = inside.step_from(wake) }
    wake = t.round.wake
  end
  inside.wake_at(t, wake)
end
-- Going through all tasks for each of 500 things took 15 ms, and this 1.2 ms (Lua 5.4, measured 2026-12-28). T.tasks
-- only grows until a step, and then it is another table. count: so many of them are in here
local function tasks_of(me)
  local by = kept.tasks_by
  if not by or by.all ~= T.tasks then
    by = { all = T.tasks, count = 0, of = {} }
    kept.tasks_by = by
  end
  for i = by.count + 1, #T.tasks do
    local t = T.tasks[i]
    local me = whose(t)
    by.of[me] = by.of[me] or {}
    table.insert(by.of[me], t)
  end
  by.count = #T.tasks
  return by.of[me] or {}
end

-- ---------------------------------------------------------------- holding, and letting go
-- First all of it, and then the app hears: so if somebody stops it there, no part is left out. An app that lets it go
-- while it hears isn't told any more what was so before, and of one that it takes away only that it is gone. If it
-- hasn't heard of its `new`, that comes first (`arrives` in runtime.lua)
local function tell_app(all, yes)
  for _, me in ipairs(all) do
    if T.on_held and inside.has_come(me) and not me.Gone and (me.HeldStill ~= false) == yes then T.on_held(me, yes) end
  end
end
local function stop(me, all)
  if me.HeldStill then return end                                    -- a part that was held by itself, and all in it
  me.HeldStill = { since = inside.there(), rules = me.Rules }
  me.Rules = false
  -- the others run right now, one in the other. `run` does it as soon as they are back
  for _, t in ipairs(tasks_of(me)) do if not t.dead and coroutine.status(t.co) == "suspended" then stand(t) end end
  all[#all + 1] = me
  for _, part in ipairs(T.parts_of(me)) do stop(part, all) end
end
local function start(me, all)
  if not me.HeldStill or me.HeldItself or me.Outer and me.Outer.HeldStill then return end
  local still, now = me.HeldStill, inside.there()
  me.HeldFor, me.HeldStill, me.Rules = stood_of(me), false, still.rules
  for _, t in ipairs(tasks_of(me)) do if t.still and not t.dead then goes_on(t, now, now - still.since) end end
  all[#all + 1] = me
  for _, part in ipairs(T.parts_of(me)) do start(part, all) end
end
local function hold(me) local all = {}; stop(me, all); tell_app(all, true) end

-- Do all of these stand still? Then nobody waits for them to begin. One that is gone has to go out of that list first
local function only_held(idle)
  for _, t in ipairs(idle) do if not t.HeldStill or t.Gone then return false end end
  return true
end
local function called(me) return me == T.main and "The left edge" or "`" .. T.text(me) .. "`" end
-- a line needs a value of it, and that can't come. After a new program its lines haven't begun again
local function remark_waits(me)
  local lines = rawget(me, "Lines")
  inside.remark(("%s is held still%s, so this line waits until it goes on.")
    :format(called(me), lines and lines.co and "" or " and hasn't begun"))
end

-- ---------------------------------------------------------------- what an app gets
-- The program stands for its own lines at the left edge, also before it has begun
local function need(who, me) if me == nil or me ~= T.main then inside.cards.need_thing(who, me) end end
local function why_not(who, me)
  need(who, me)
  -- the lines of a lost one may come back, and then it is still held
  if me == T.main or not inside.cards.is_lost(me) then return inside.cards.is_gone(me) end
end
T.held = {
  hold = function(me)
    local why = why_not("app.hold", me)
    if why then return nil, why end
    me.HeldItself = true
    hold(me)
    return true
  end,
  let_go = function(me)
    local why, all = why_not("app.let_go", me), {}
    if why then return nil, why end
    me.HeldItself = false
    start(me, all)
    tell_app(all, false)
    return true
  end,
  held = function(me)
    need("app.held", me)
    return me.HeldStill ~= false and (not me.Gone or inside.cards.is_lost(me))
  end }
T.at_of = at_of
inside.held = { stood_of = stood_of, at_of = at_of, wakes = wakes, stand = stand, hold = hold,
  whose = whose, only_held = only_held, remark_waits = remark_waits,
  called = called }
end
end
