-- Tell in a terminal: a program goes on in real time, asks real questions, and ends when nothing can happen any more.
-- open(hears) gives a run (host.lua), source is what its `start` takes. Gives back whether there was a problem. A
-- program that `tell build` made has this file in it too.
-- saved(), if there is one: the new text of the program if its file was saved since it was last asked, or nil. Then the
-- new one takes over; while a question waits, after its answer.
local LOOKS = 0.5                                         -- seconds between two looks at the file: for a person at once
-- Seconds slept at least: starting `sleep` takes some thousandths itself, and a loop without a wait would do no more.
local LONG = 0.05

-- How many seconds it goes on already. Lua only has a clock of whole seconds and one of what the processor did. So it
-- adds up what it slept and worked, and that can't be more than there was; the first one says when it is far less,
-- after a question or while the computer slept.
local function clock()
  local slept, worked, began = 0, os.clock(), os.time()
  return function()
    local sure = os.difftime(os.time(), began) - 1
    slept = slept + math.max(0, sure - (slept + os.clock() - worked))
    return slept + os.clock() - worked
  end, function(seconds)                                          -- sleeps, and says whether nobody stopped it (ctrl-C)
    io.stdout:flush()
    local ok, how, code = os.execute(("sleep %.3f"):format(seconds))
    slept = slept + seconds
    return not (how == "signal" or code == 130 or type(ok) == "number" and ok ~= 0)
  end
end

-- Is somebody looking at a terminal, and do they want colors? NO_COLOR: https://no-color.org
local function shows_colors()
  if (os.getenv("NO_COLOR") or "") ~= "" then return false end
  local ok = os.execute("[ -t 1 ]")                                  -- Lua itself doesn't know. 5.1 gives a number
  return ok == true or ok == 0
end

-- An app with the event `colors` is told if there are any.
return function(open, source, saved)
  local bad, question, again, saving = false, false, false, false
  local function problem(line, text)
    bad = true
    io.stdout:flush()
    io.stderr:write(("line %s: %s\n"):format(tostring(line or "?"), text))
  end
  local hears = { problem = problem, bug = function(detail) io.stderr:write(detail, "\n") end,
    again = function() again = true end,
    begins = function() if saving then io.stdout:write("-- saved: here is the new one\n") end end }
  local run = open(hears)
  if run.events.colors and shows_colors() then run:send("colors", true) end
  if run.tells.print then hears.print = function(text) io.stdout:write(text, "\n") end end
  if run.tells.ask then hears.ask = function(text) question = true; io.stdout:write(text, " ") end end
  local function start()
    local ok, line, text = run:start(source)
    if not ok then problem(line, text) end
    return ok
  end
  local function look()                                              -- was it saved, and does the new one go?
    local new = saved and saved()
    if not new then return false end
    saving = true
    local ok, line, text = run:reload(new)
    saving = false
    if ok then source = new else problem(line, text .. " The old one goes on.") end
    return ok
  end
  if not start() then return true end

  local seconds, sleep = clock()
  local function now() return seconds() * run.SECOND end
  local looked = 0
  while true do
    if question then
      io.stdout:flush()
      local answer = io.read()
      if not answer then return bad end                              -- nobody is there any more
      question = false
      if not look() then run:send_at(math.max(now(), run:reached()), "answer", (answer:gsub("\r$", ""))) end
    elseif saved and seconds() - looked >= LOOKS then look(); looked = seconds() end
    if again then again = false; if not start() then return true end end
    local due = run:waiting()
    if not due then return bad end                                   -- nothing can change any more
    local ahead = (due - now()) / run.SECOND
    if ahead > 0 then
      ahead = math.max(LONG, ahead)
      if not sleep(saved and math.min(ahead, LOOKS) or ahead) then return bad end
    end
    -- moment by moment: a question comes before what is due after it
    while due and due < now() and not question and not again do run:go_to(due + 1); due = run:waiting() end
  end
end
