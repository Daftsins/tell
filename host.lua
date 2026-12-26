-- One way to run a program inside something: a window, a terminal, a plugin, a test. It knows no files and no compiler,
-- so it also works for programs that were built ahead, and on Luau. tell.lua adds those.
--   local run = open { apps = { "bells" }, hears = { print = ..., problem = ... } }
--   run:start(source)               yes; or nil, line, text, and nothing began. One that runs already is stopped first.
--                                   Behind the text the first and last wrong letter in that line, if they are known
--                                   source: the text of a program, or one that was made ready (ready.lua), as a table
--   run:step()                      goes on by one step: for what shows pictures
--   run:go_to(time)                 or: does all that is due before that time, moment by moment
--   run:send("press", 5)            something happened, an event of an app. It counts from the next step on
--   run:send_at(time, "press", 5)   or: it happened just then
--   run:reached()                   the time it is at. For a function of `hears`: when what it hears happens
--   run:look("picture")             what an app offers to be read
--   run:reload(source)              yes; or nil, line, text, and the old one goes on as if nothing had been
--   run:replace(source)             the same, but what nobody changed goes on, and what somebody reached stays
--                                   (replace.lua). If an app here doesn't know of that, or for a sound, it is `reload`
--   run:waiting()                   when something is due next, or nil: nothing can happen any more
--   run:stop()                      ends it. A second time does nothing
-- run.events, run.tells and run.offers say what the apps have: name -> an entry with `takes` (kit/describe.lua).
-- run.length: how long a step is. run.SECOND: how long a second is.
--
-- What `open` takes, besides `apps` (kit/describe.lua has each with its sort):
--   hears       functions by the name of what an app `tells`, and of what Tell itself says:
--     problem(line, text)   something went wrong in the program, and the rest of it goes on. Behind these two the first
--                           and last wrong letter in that line, if they are known: bytes from 1, as it was typed
--     bug(detail)           Tell or an app is wrong: for who wrote that one
--     remark(line, text)    a line can be done, but maybe wasn't meant so. The letters come behind, as with a problem.
--                           Right after `begins` or `replaced` all that are known by then. One that shows only while
--                           the program runs comes when it shows, once for each line: also that a test at the start
--                           said no, where maybe a `when` was meant. Each new program tells all of its own
--                           anew, so forget the old ones at `begins` and `replaced`
--     again()               the program wants to begin again. Whoever runs it may do `run:start(source)`
--     begins()              a new program begins, by `start` or `reload`. The last one has nothing more to say
--     replaced()            a new program has taken over by `replace`, and the rest goes on. If all of it begins anew,
--                           `begins` says so instead
--     changed()             an app changed a card (cards.lua): what was told as a problem before says nothing any more,
--                           and is told again only if its lines run again and go wrong again
--     What nobody hears is no mistake; a problem, a remark and a bug are printed then. Who wants to hear everything
--     adds a function for each name in `run.tells` before `start`.
--   step        how long a step is: the rhythm of a `while` without a wait. 1/60 s if nothing is said
--   patience    with a long calculation (patience.lua). By rounds, it is the same on every computer
--   maths, chance    functions in the place of those in maths.lua
--   files, calendar  what the words for files and dates ask: see files.lua; the seconds since 1970
--   folder, name     where the program is and what it is called, for what it `use`s (tell.lua)
--
-- All times are flicks, SECOND of them in one second, counted by the host from its own beginning. A program that begins
-- later changes nothing in that. For sample n: `n * SECOND / rate`, always from the count, so nothing adds up. It may
-- cut time as it likes: the same comes out. `step` and `go_to` may be mixed.
-- Mistakes of the host are thrown: a name nobody has, a wrong value, a time that is over. What a function of `hears`
-- throws comes out of `step`, `go_to`, `start`, `reload`, `replace` or `stop` once that is done.
return function(need)
local moment, describe = need("moment"), need("kit/describe")
local ready = need("ready")
local unpack = table.unpack or unpack
local function pack(...) return { n = select("#", ...), ... } end

-- A runtime with those apps in it and what the host brings. fetch(path): see `open` in kit.lua
local function runtime(options, fetch, hear)
  local T = need("runtime")()
  T.TICK, T.patience, T.hear = options.step or T.TICK, options.patience or T.patience, hear or T.hear
  for name, fn in pairs(options.maths or {}) do
    if not T.maths[name] then describe.none("tell.open, `maths`", "function", tostring(name), T.maths) end
    T.maths[name] = fn
  end
  T.maths.chance = options.chance or T.maths.chance
  T.host = { files = options.files, calendar = options.calendar or T.host.calendar }
  local bring = need("kit").open(T, fetch)
  for _, app in ipairs(options.apps) do bring(app) end
  T.replaces = true
  for _, path in ipairs(T.vocabulary.apps) do
    T.replaces = T.replaces and T.vocabulary.apps[path].goes_on == true end
  return T
end

-- ---------------------------------------------------------------- telling the host
local function printed(mark)
  return function(line, text) print(("%s line %s: %s"):format(mark, tostring(line or "?"), text)) end
end
local LOUD = { problem = printed "!", remark = printed "?",
  bug = function(detail) print("! " .. tostring(detail)) end }
local Run = { SECOND = moment.SECOND }
Run.__index = Run
-- What the host's own function throws isn't the mistake of the program or of an app: it waits until they are done.
-- `app remark` is what an app tells under a name that Tell has by now (kit/outside.lua). Its host means that one with
-- the name, so what Tell tells under it goes on as if nobody heard it
local function tell(run, name, ...)
  local of_app = name:match("^app (.*)$")
  local taken = not of_app and run.tells and run.tells[name] and describe.OWN[name]
  local fn = not taken and run.hears[of_app or name] or not of_app and LOUD[name]
  if not fn then return end
  local ok, bad = pcall(fn, ...)
  if not ok then run.thrown = run.thrown or { bad } end
end
-- Does something with the program that nobody may do in the middle of it, and then says what was thrown
local function by_itself(run, what, fn, ...)
  if run.busy then error(("`%s` can't be done while the program is in the middle of something."):format(what), 3) end
  run.busy = true
  local r = pack(pcall(fn, run, ...))
  local thrown = run.thrown
  run.busy, run.thrown = false, nil
  if not r[1] then error(r[2], 0) end
  if thrown then error(thrown[1], 0) end
  return unpack(r, 2, r.n)
end

-- ---------------------------------------------------------------- one program after another
-- The next one gets a runtime of its own, with nothing of the last one in it. It is there before it is needed: the
-- compiler and the events ask it for the words of the apps.
local function next_runtime(run)
  run.next = run.next or runtime(run.options, run.fetch, function(...) tell(run, ...) end)
  return run.next
end
-- One that was made ready: does it fit this Tell and these words? As a mistake in no line: 0
local function look_through(run, T, program)
  run.marks = run.marks or ready.marks(T)                            -- the same for each runtime of this run
  local wrong = ready.wrong(program, run.marks)
  if wrong then return nil, 0, wrong end
  return program
end
local function read(run, T, source)
  local fetch = type(source) == "table" and look_through or run.load
  return fetch(run, T, source)
end
-- known: the program, if it was read already
local function load(run, source, known)
  local T, program, line, text, from, to = next_runtime(run), known, nil, nil, nil, nil
  if not program then program, line, text, from, to = read(run, T, source) end
  if not program then return nil, line, text, from, to end
  run.next = nil
  for _, e in ipairs(run.lasting) do T.vocabulary.events[e.name].run(unpack(e.values, 1, e.values.n)) end
  return T, program
end
-- The new one takes the place of the old one. Gives what the host said will happen: it happens in the new one then.
-- hand_over: see `T.quietly` in replace.lua
local function take_over(run, T, program, hand_over)
  local old = run.T
  local ahead = old and old.ahead() or {}
  if old then old.stop() end
  run.T = T
  if hand_over then hand_over() end
  tell(run, "begins")
  T.tell_remarks(program)
  return ahead
end
local function hand_on(ahead, T) for _, a in ipairs(ahead) do T.happens(a.at, a.fn) end end
local function now(run) return run.T and run.T.reached() or 0 end
local function start(run, source)
  local T, program, text, from, to = load(run, source)
  if not T then return nil, program, text, from, to end
  T.began = now(run)
  local ahead = take_over(run, T, program)
  T.run(program)
  hand_on(ahead, T)
  return true
end
-- All or nothing: its first moment runs while the old one still stands, and nothing it says goes out. Only what it does
-- to the world outside, like writing a file, is done.
local function reload(run, source, known)
  local T, program, text, from, to = load(run, source, known)
  if not T then return nil, program, text, from, to end
  T.began = now(run)
  local wrong, hand_over, tell_rest = T.quietly(function() T.run(program) end)
  if wrong then
    T.quietly(T.stop)
    return nil, unpack(wrong, 1, wrong.n)
  end
  hand_on(take_over(run, T, program, hand_over), T)
  tell_rest()
  return true
end
-- A sound is one thing, and isn't done by the runtime at all
local function replace(run, source)
  local T = run.T
  if not T or T.main.Gone or not T.replaces then return reload(run, source) end
  local program, line, text, from, to = read(run, T, source)
  if not program then return nil, line, text, from, to end
  local function goes_on(p) return p.blocks and not p.sound end
  if goes_on(T.program) and goes_on(program) then return T.replace(program) end
  return reload(run, source, program)
end

-- ---------------------------------------------------------------- what the host does
local function running(run, what)
  if not run.T then error(("There is no program yet, so `%s` can't be done. First comes `start`."):format(what), 3) end
  return run.T
end
-- How it is from now on, for each program that begins later
local function remember(run, name, values)
  for i, e in ipairs(run.lasting) do if e.name == name then table.remove(run.lasting, i) break end end
  table.insert(run.lasting, { name = name, values = values })
end
local function happens(run, at, name, ...)
  local event = run.events[name] or describe.none("tell", "event", tostring(name), run.events)
  local values = pack(event.values(...))
  local later = event.lasts and at and run.T                         -- it isn't so before that moment
  if event.lasts and not later then
    remember(run, name, values)
    if not run.T then return end                                     -- it is told when it begins
  end
  running(run, "send").happens(at, function(T)
    if later then remember(run, name, values) end
    T.vocabulary.events[name].run(unpack(values, 1, values.n))
  end)
end
function Run:start(source) return by_itself(self, "start", start, source) end
function Run:reload(source) return by_itself(self, "reload", reload, source) end
function Run:replace(source) return by_itself(self, "replace", replace, source) end
function Run:step() local T = running(self, "step"); by_itself(self, "step", T.step) end
function Run:go_to(time)
  local T = running(self, "go_to")
  by_itself(self, "go_to", function() T.go_to(time) end)
end
function Run:stop() if self.T then by_itself(self, "stop", self.T.stop) end end
function Run:send(name, ...) happens(self, nil, name, ...) end
function Run:send_at(time, name, ...) happens(self, time, name, ...) end
function Run:reached() return now(self) end
function Run:waiting() return self.T and self.T.waiting() end
function Run:look(name)                                              -- before `start`: as it is without a program
  if not self.offers[name] then describe.none("tell", "offer", tostring(name), self.offers) end
  return (self.T or next_runtime(self)).vocabulary.offers[name].look()
end

-- options: as above. fetch(path): what a file in the folder of the apps gives, like "bells/words". load(T, source):
-- makes a program of a text that `start` got (`T.run` says what one is), or gives nil and what `start` gives then.
-- Without it, `start` only takes one that was made ready
local function no_texts() error("Only a program that was made ready can start here, and this is none.", 0) end
local function open(options, fetch, load_program)
  describe.fields("tell.open", "open", options)
  load_program = load_program or no_texts
  local run = setmetatable({ options = options, fetch = fetch, hears = options.hears or {}, lasting = {},
    load = function(_, T, source) return load_program(T, source) end }, Run)
  local V = next_runtime(run).vocabulary
  run.length = run.next.TICK
  run.events, run.tells, run.offers = V.events, V.tells, V.offers
  for name in pairs(run.hears) do if not V.tells[name] and not describe.OWN[name] then
    describe.none("tell.open, `hears`", "`tells`", tostring(name), V.tells) end end
  return run
end
return { open = open, runtime = runtime, SECOND = moment.SECOND, patience = need("patience") }
end
