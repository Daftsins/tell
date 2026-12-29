-- A mistake: how it is thrown, its words, its line, and that each is told only once. And what is only remarked.
-- Takes the runtime, and of `inside` `kept`, its table `outside`, and `places`, what where.lua gives.
-- Gives what stands at the end, and adds T.mistake, T.fail and its like, T.fault, T.broken, T.problem, T.said_no and
-- T.tell_remarks to the runtime.
-- Keeps `told` and `remarked` between two moments.
--
-- The way of a mistake: `throw` or T.fail throws it, or Lua itself. It is caught where a task goes on (`run` in
-- runtime.lua), where a test is asked (`ask`), by a `try` (T.try), which goes on with its text, or by
-- `safe`, if nobody else did. What an app asks of the program outside any task goes through `aside` (T.peek and
-- T.for_later), so the app never sees it. All but a `try` look for its line right there, as long as Lua still knows it
-- (`where` in where.lua), and hand both to `problem`. That finds the words, and T.hear tells them to whoever runs the
-- program. A `while` in a `try` is a task of its own: `run` only notes its mistake, and T.during throws it again.
return function(need)
local limits, sources = need("limits"), need("sources")
return function(T, inside)
local kept, places, OUTSIDE = inside.kept, inside.places, inside.kept.outside
-- What goes wrong is thrown as one of these: kind and text. What Lua itself throws is a text.
--   "told"         by Tell or an app
--   "own words"    in the person's own, just as they are
--   "too much"     for the computer: no `else` of a `try` gets it, what was done so far would be half
--   "not yet"      a value that may still come. Whoever asked asks again later
--   "takes time"   where nothing can take time: the test has to change, not the word it uses
local Mistake = {}
Mistake.__tostring = function(m) return m.text end
function T.mistake(kind, text) return setmetatable({ kind = kind, text = text }, Mistake) end
local function mistake_kind(bad) return getmetatable(bad) == Mistake and bad.kind or nil end
local function throw(kind, text) error(T.mistake(kind, text), 0) end
function T.fail_with(s) throw("own words", s) end
function T.fail(s) throw("told", (s:gsub("^%l", string.upper))) end
-- About a text that was typed: its line, and the first and last wrong letter there. Any of them may be missing
function T.fail_at(s, line, from, to)
  local m = T.mistake("told", (s:gsub("^%l", string.upper)))
  m.line, m.from, m.to = line, from, to
  error(m, 0)
end
-- A value that may still come, see T.missing in runtime.lua
local NOT_YET = T.mistake("not yet", "This has no value yet.")       -- one for all: it is thrown often
local TOO_BIG = "This got too big for the computer. Something keeps growing."

-- the same thing on the same line is told once, also when only its numbers or texts differ. Where there are no
-- lines (see where.lua): the same of the same thing. me: that one, if no task says it
kept.told = {}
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
-- found: see `where` in where.lua. Gives its key in `kept.told`, for whoever has to say when it is over
local function problem(message, found, at, line, me)
  local from, to, typed = nil, nil, nil
  if mistake_kind(message) then from, to, typed = message.from, message.to, message.line end
  if mistake_kind(message) then message = message.text:gsub("^%l", string.upper)
  else message = own_words(tostring(message), at or OUTSIDE, found) end
  line = from and typed or line or found and found.line or typed
  local kind = not kept.programs[#kept.programs].line and (at and at.me or me or T.main).Kind
  local where = line or kind and kind.name
  -- `x` may be another number each time
  local key = tostring(where) .. "\0" .. message:gsub('"[^"]*"', '""'):gsub("%-?%d[%d.]*", "0")
  if kept.told[key] then return key end
  kept.told[key] = true
  T.hear("problem", sources.place(T.program.parts or {}, line, message, from, to))
  return key
end
-- What was remarked while this program ran, for each line only once:
--   places: source -> line of it -> the text. Where there are no lines (see where.lua) nothing
--   had: the lines of the program that had theirs, or the texts
--   said_no: the lines of the program whose `if` or `repeat while` said no, see `T.said_no`
kept.remarked = nil
local function first_time(all, key)
  local was = all[key]
  all[key] = true
  return not was
end
-- Something can be done, but maybe wasn't meant, and that shows only now. It is asked often, also in tests, so it only
-- looks where it is, and makes no trace. A line that is no longer in the program gets none
local function remark(text)
  local level, line, source, at = 2, nil, places.place_at(2)
  while source do
    local seen = kept.remarked.places[source] or {}
    kept.remarked.places[source] = seen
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
  if first_time(kept.remarked.had, line or text) then
    T.hear("remark", sources.place(T.program.parts or {}, line, text)) end
end
-- An `if` or `repeat while` that looks only once, right at the start, at something that changes by itself, said no, and
-- no `else` did its lines. So somebody may wonder why nothing happens. place: one of `places` with that line. Gives no
function T.said_no(place)
  if first_time(kept.remarked.said_no, place.line) then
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
      kept.remarked.places[source] = kept.remarked.places[source] or {}
      kept.remarked.places[source][at] = text
      if first_time(kept.remarked.had, said.line) then
        add(said.line, sources.place(program.parts or {}, said.line, text)) end
    end
  end end
  for line in pairs(before.said_no) do
    local now = places.moved_to(old, line)
    local m = now and program.once and program.once[now]
    if now then kept.remarked.said_no[now] = true end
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
function T.problem(message, found) problem(message, found, T.task()) end
inside.mistake_kind, inside.throw, inside.problem, inside.own_words = mistake_kind, throw, problem, own_words
inside.remark, inside.still_remarked = remark, still_remarked
inside.NOT_YET, inside.TOO_BIG, inside.AGAIN = NOT_YET, TOO_BIG, AGAIN
end
end
