-- Plays a program without a window, for every app: what happens becomes lines, and keys, clicks and answers come at set
-- times. Gives `play` and OPTIONS: which options there are, with an example and the event of an app each needs.
--   play(open, source, out, seconds, options)
--     open(hears) gives a run (host.lua), source is what its `start` takes, out(line) gets everything. Gives back
--     whether there was a problem. A remark is none: `? line 2: ...`. It ends early when the program wants to begin
--     again.
-- It counts its seconds by adding up steps, and what comes at a set time is sent before the step that begins then: so
-- all recordings here were made. A line has the time of its step; only a sound has its own.
local OPTIONS = { answers = { event = "answer", example = "12|Bob" },
  keys = { event = "down", example = "right@0.5-2,space@1" }, clicks = { event = "click", example = "400,300@1" } }
local unpack = table.unpack or unpack
local THINKS = 0.5                                                   -- seconds before an answer: what goes on is seen

-- what is to happen: { at, event, its values }, in the order in which they are looked at
local function script(options)
  local r = {}
  for name, from, to in (options.keys or ""):gmatch("(%w+)@([%d.]+)%-?([%d.]*)") do
    r[#r + 1] = { tonumber(from), "down", name }
    r[#r + 1] = { tonumber(to) or tonumber(from), "up", name }
  end
  for x, y, at in (options.clicks or ""):gmatch("([%d.]+),([%d.]+)@([%d.]+)") do
    r[#r + 1] = { tonumber(at), "click", tonumber(x), tonumber(y) }
    r[#r + 1] = { tonumber(at), "free" }
  end
  return r
end
local function answers_of(text)
  local r = {}
  if text then for a in (text .. "|"):gmatch("(.-)|") do r[#r + 1] = a end end
  return r
end
-- What is seen, asked after each step: a line for each change. shows: the texts on the screen; texts: those on things
local function looks(run, say)
  local shown, on = nil, {}
  local function shows()
    local now = run.offers.shows and table.concat(run:look("shows"), " | ")
    if now ~= shown then say("screen: " .. now); shown = now end
  end
  local function texts()
    for _, t in ipairs(run.offers.texts and run:look("texts") or {}) do
      if t.text ~= (on[t.who] or "") then
        on[t.who] = t.text
        say(("%s has on it: %s"):format(tostring(t.who), t.text))
      end
    end
  end
  return shows, texts
end

-- What an app tells under these names is heard, if it has the values its line needs: "" is any value, and "at" a number
-- of that name. In another app `sound` may mean something else.
local NEEDS = { print = { "" }, ask = { "" }, answered = {}, say = { "", "" }, sound = { "", "at", "" } }
local function has_values(takes, needs)
  for i, need in ipairs(needs) do
    local t = takes[i]
    if not t or t.maybe and t.start == nil then return false end
    if need ~= "" and not (t.name == need and #t.kinds == 1 and t.kinds[1] == "number") then return false end
  end
  return true
end

local function play(open, source, out, seconds, options)
  options = options or {}
  local events, answers = script(options), answers_of(options.answers)
  local bad, again, asked = false, false, nil                        -- asked: when the question that waits was asked
  local played, step, now = 0, 0, 0                                  -- in seconds; how many; the time of this one
  local function say(text) out(("%6.2f  %s"):format(now, text)) end
  local HEARS = { print = say, ask = function(text) asked = played; say("asks: " .. text) end,
    answered = function() asked = nil end,
    say = function(who, text) say(("%s says: %s"):format(tostring(who), text)) end,
    sound = function(name, at, who) out(("%6.3f  %s plays %s"):format(at, who, name)) end }
  local hears = { again = function() again = true end,
    problem = function(line, text) bad = true; out(("! line %s: %s"):format(tostring(line or "?"), text)) end,
    remark = function(line, text) out(("? line %s: %s"):format(tostring(line or "?"), text)) end }
  local run = open(hears)
  for name, fn in pairs(HEARS) do
    if run.tells[name] and has_values(run.tells[name].takes, NEEDS[name]) then hears[name] = fn end
  end
  local shows, texts = looks(run, say)

  local ok, line, text = run:start(source)
  if not ok then out(("line %d: %s"):format(line, text)); return true end
  while played < seconds and not again do
    if answers[1] and asked and played >= asked + THINKS then run:send("answer", table.remove(answers, 1)) end
    for i, e in ipairs(events) do
      if e and played >= e[1] then events[i] = false; run:send(unpack(e, 2)) end
    end
    played, step = played + run.length / run.SECOND, step + 1
    now = math.floor(step * run.length + 0.5) / run.SECOND
    run:step()
    shows()
    if again then say("restart") end
    texts()
  end
  return bad
end
return { play = play, OPTIONS = OPTIONS }
