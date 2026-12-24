-- One way to run a program inside something: a window, a terminal, a plugin, a test. It knows no files and no compiler,
-- so it also works for programs that were built ahead, and on Luau. tell.lua adds those.
--   local run = open { apps = { "bells" }, hears = { print = ..., problem = ... } }
--   run:start(source)               yes; or nil, line, text, and nothing began. One that runs already is stopped first
--   run:step()                      goes on by one step: for what shows pictures
--   run:go_to(time)                 or: does all that is due before that time, moment by moment
--   run:send("press", 5)            something happened, an event of an app. It counts from the next step on
--   run:send_at(time, "press", 5)   or: it happened just then
--   run:reached()                   the time it is at. For a function of `hears`: when what it hears happens
--   run:look("picture")             what an app offers to be read
--   run:reload(source)              yes; or nil, line, text, and the old one goes on as if nothing had been
--   run:waiting()                   when something is due next, or nil: nothing can happen any more
--   run:stop()                      ends it. A second time does nothing
-- run.events, run.tells and run.offers say what the apps have: name -> an entry with `takes` (kit/describe.lua).
-- run.length: how long a step is. run.SECOND: how long a second is.
--
-- What `open` takes, besides `apps` (kit/describe.lua has each with its sort):
--   hears       functions by the name of what an app `tells`, and of what Tell itself says:
--     problem(line, text)   something went wrong in the program, and the rest of it goes on
--     bug(detail)           Tell or an app is wrong: for who wrote that one
--     again()               the program wants to begin again. Whoever runs it may do `run:start(source)`
--     begins()              a new program begins, by `start` or `reload`. The last one has nothing more to say
--     What nobody hears is no mistake; a problem and a bug are printed then. Who wants to hear everything adds a
--     function for each name in `run.tells` before `start`.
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
-- throws comes out of `step`, `go_to`, `start`, `reload` or `stop` once that is done.
return function(need)
local moment, describe = need("moment"), need("kit/describe")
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
  return T
end

-- ---------------------------------------------------------------- telling the host
local LOUD = { problem = function(line, text) print(("! line %s: %s"):format(tostring(line or "?"), text)) end,
  bug = function(detail) print("! " .. tostring(detail)) end }
local Run = { SECOND = moment.SECOND }
Run.__index = Run
-- What the host's own function throws isn't the mistake of the program or of an app: it waits until they are done
local function tell(run, name, ...)
  local fn = run.hears[name] or LOUD[name]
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
local function load(run, source)
  local program, line, text = run.load(next_runtime(run), source)
  if not program then return nil, line, text end
  local T = run.next
  run.next = nil
  for _, e in ipairs(run.lasting) do T.vocabulary.events[e.name].run(unpack(e.values, 1, e.values.n)) end
  return T, program
end
-- The new one takes the place of the old one. Gives what the host said will happen: it happens in the new one then
local function take_over(run, T)
  local old = run.T
  local ahead = old and old.ahead() or {}
  if old then old.stop() end
  run.T = T
  tell(run, "begins")
  return ahead
end
local function hand_on(ahead, T) for _, a in ipairs(ahead) do T.happens(a.at, a.fn) end end
local function now(run) return run.T and run.T.reached() or 0 end
local function start(run, source)
  local T, program, text = load(run, source)
  if not T then return nil, program, text end
  T.began = now(run)
  local ahead = take_over(run, T)
  T.run(program)
  hand_on(ahead, T)
  return true
end
-- All or nothing: its first moment runs while the old one still stands, and nothing it says goes out. Only what it does
-- to the world outside, like writing a file, is done. A bug isn't kept back: who wrote the app wants to know.
local function reload(run, source)
  local T, program, text = load(run, source)
  if not T then return nil, program, text end
  local hear, kept, wrong = T.hear, {}, nil
  function T.hear(name, ...)
    if name == "bug" then hear(name, ...) elseif name == "problem" then wrong = wrong or pack(...)
    else kept[#kept + 1] = pack(name, ...) end
  end
  T.began = now(run)
  T.run(program)
  if wrong then
    T.stop()
    return nil, wrong[1], wrong[2]
  end
  hand_on(take_over(run, T), T)
  T.hear = hear
  for _, k in ipairs(kept) do hear(unpack(k, 1, k.n)) end
  return true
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
-- makes a program of what `start` got (`T.run` says what one is), or gives nil, line, text. Without it, `start` takes a
-- program
local function open(options, fetch, load_program)
  describe.fields("tell.open", "open", options)
  local run = setmetatable({ options = options, fetch = fetch, hears = options.hears or {}, lasting = {},
    load = load_program or function(_, program) return program end }, Run)
  local V = next_runtime(run).vocabulary
  run.length = run.next.TICK
  run.events, run.tells, run.offers = V.events, V.tells, V.offers
  for name in pairs(run.hears) do if not V.tells[name] and not describe.OWN[name] then
    describe.none("tell.open, `hears`", "`tells`", tostring(name), V.tells) end end
  return run
end
return { open = open, runtime = runtime, SECOND = moment.SECOND, patience = need("patience") }
end
