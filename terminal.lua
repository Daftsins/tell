-- Tell in a terminal: a program goes on in real time, asks real questions, and ends when nothing can happen any more.
-- open(hears) gives a run (host.lua), source is what its `start` takes. Gives back whether there was a problem, and
-- whether somebody ended it with ctrl-C. A program that `tell build` made has this file in it too.
-- saved(), if there is one: the new text of the program if its file was saved since it was last asked, or nil. Then the
-- new one takes over, and what nobody changed goes on; while a question waits, after its answer. And ctrl-C asks if it
-- should begin again.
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

-- After ctrl-C while no `sleep` runs Lua makes a mistake of it (`laction` in its lua.c). It does so only once: the next
-- one that comes then ends the process
local function interrupted(bad) return tostring(bad):find("interrupted!", 1, true) ~= nil end
-- What somebody types: a line, or nothing if nobody is there any more. After ctrl-C `nil, yes`: 5.4 says it at once and
-- others after the next return
local function typed()
  io.stdout:flush()
  local ok, line = pcall(io.read)
  if ok then return line end
  if not interrupted(line) then error(line, 0) end
  return nil, true
end

-- Is somebody looking at a terminal, and do they want colors? NO_COLOR: https://no-color.org
local function shows_colors()
  if (os.getenv("NO_COLOR") or "") ~= "" then return false end
  local ok = os.execute("[ -t 1 ]")                                  -- Lua itself doesn't know. 5.1 gives a number
  return ok == true or ok == 0
end

-- ---------------------------------------------------------------- the wrong letters
-- The most columns of a line that are shown: a new window of macOS Terminal has 80, like most others
local WIDE = 80
local TAB = 8                                                        -- columns from one stop of a tab to the next
local MARK = "\239\187\191"                                          -- some editors put it unseen at the beginning
local JOINS = "\226\128\141"                                         -- makes one picture of two
-- What stands on the letter before it and takes no room: accents (Unicode's block 0300 to 036F), how a picture looks
-- (FE00 to FE0F), and its skin
local ON_TOP = { "^\204", "^\205[\128-\175]", "^\239\184[\128-\143]", "^\240\159\143[\187-\191]", "^" .. JOINS }
-- Two columns wide: 3000 to D7FF, FF00 to FF60, and pictures from 1F000 on. After Markus Kuhn's wcwidth, in bytes
local TWO = { "^[\227-\236]", "^\237[\128-\159]", "^\239\188", "^\239\189[\128-\160]", "^\240[\159-\191]" }
local function any(c, list)
  for _, form in ipairs(list) do if c:find(form) then return true end end
  return false
end
-- the letters of a line as a person sees them: { text, wide, column, wrong }
local function seen(s, from, to)
  local r, column = {}, 0
  for i, c in s:gmatch("()(.[\128-\191]*)") do
    local last = r[#r]
    if not last or not any(c, ON_TOP) and last.text:sub(-3) ~= JOINS then
      last = { text = "", wide = c == "\t" and TAB - column % TAB or any(c, TWO) and 2 or 1, column = column }
      r[#r + 1], column = last, column + last.wide
    end
    last.text = last.text .. c
    last.wrong = last.wrong or i <= to and i + #c > from
  end
  return r, column
end
-- That line of the program, and below it a `^` under each letter from the byte `from` to the byte `to`. Of a line that
-- is too long only what stands around them
local function marked(source, line, from, to)
  local n, s = 0, nil
  for l in (source .. "\n"):gmatch("(.-)\r?\n") do n = n + 1; if n == line then s = l break end end
  if not s then return "" end
  if line == 1 and s:sub(1, #MARK) == MARK then s, from, to = s:sub(#MARK + 1), from - #MARK, to - #MARK end
  local all, columns = seen(s, from, to)
  local above, below, begin, room, cut = "", "", 0, math.huge, columns > WIDE
  if cut then
    for _, c in ipairs(all) do if c.wrong then begin = math.max(0, c.column - WIDE / 2) break end end
    if begin > 0 then above, below = "...", "   " end
    room = begin + WIDE - 6                                          -- with `...` on both sides
  end
  for _, c in ipairs(all) do
    if c.column + c.wide > room then above = above .. "..." break end
    if c.column >= begin then
      local tab = c.text == "\t"
      above = above .. (tab and cut and (" "):rep(c.wide) or c.text)
      below = below .. (c.wrong and "^" .. (" "):rep(c.wide - 1) or tab and not cut and c.text or (" "):rep(c.wide))
    end
  end
  return above .. "\n" .. below:gsub("%s+$", "") .. "\n"
end

local SAVED = "-- saved"
-- the first time
local GOES_ON = SAVED .. ". what you didn't change goes on. ctrl-C and return: from the beginning"
-- An app with the event `colors` is told if there are any.
return function(open, source, saved)
  local bad, again, saving, answered = false, false, false, false
  local question                                                     -- its text, while nobody has answered it
  -- newest: what the file held last, right or wrong. coming: the one that is just tried. source: the one that runs
  local says, newest, coming = GOES_ON, source, source
  local function say(program, before, line, text, from, to)         -- one that was made ready has no lines here
    io.stdout:flush()
    io.stderr:write(("%sline %s: %s\n"):format(before, tostring(line or "?"), text))
    if from and type(program) == "string" then io.stderr:write(marked(program, line, from, to)) end
  end
  local function wrong(program, ...)
    bad = true
    say(program, "", ...)
  end
  local function problem(...) wrong(source, ...) end
  local function remark(...) say(source, "remark, ", ...) end
  local hears = { problem = problem, remark = remark, bug = function(detail) io.stderr:write(detail, "\n") end,
    again = function() again = true end,
    -- also an app that can't go along gets here: then all of it begins anew
    begins = function()
      source = coming
      if saving then io.stdout:write(SAVED, ". all of it begins anew\n") end
    end,
    replaced = function() source = coming; io.stdout:write(says, "\n"); says = SAVED end }
  local run = open(hears)
  if run.events.colors and shows_colors() then run:send("colors", true) end
  if run.tells.print then hears.print = function(text) io.stdout:write(text, "\n") end end
  if run.tells.ask then hears.ask = function(text) question = text; io.stdout:write(text, " ") end end
  if run.tells.answered then hears.answered = function() answered = true end end
  local function start()
    coming = source
    local ok, line, text, from, to = run:start(source)
    if not ok then problem(line, text, from, to) end
    return ok
  end
  local function take(ok, line, text, from, to)
    if not ok then wrong(coming, line, text .. " The old one goes on.", from, to) end
    return ok
  end
  local function look()                                              -- was it saved, and does the new one go?
    local new = saved and saved()
    if not new then return end
    newest, coming, saving = new, new, true
    take(run:replace(new))
    saving = false
  end
  local seconds, sleep = clock()
  local from, looked = 0, 0                                          -- from: the time of the run when this clock began
  local function now() return from + seconds() * run.SECOND end
  -- All of it from the beginning, with the file as it is now. The time until then doesn't count
  -- over: the old one was stopped in the middle of its lines, so it doesn't go on
  local function begin_again(over)
    newest = saved() or newest
    coming = newest
    local ok, line, text, a, b = run:start(newest)
    if ok or not over then take(ok, line, text, a, b) else wrong(newest, line, text, a, b) end
    from, looked, seconds, sleep = run:reached(), 0, clock()
    return ok
  end
  local asking = false                                               -- a ctrl-C now is the second one: it ends
  local function wants_again()                                       -- after ctrl-C
    io.stdout:write("\nPress return to begin again, or close this window. ")
    asking = true
    asking = typed() == nil
    return not asking
  end
  local function go_on() while true do
    if question then
      local was, answer, stopped = question, typed()
      if not answer and not stopped then return bad end
      question, answered = nil, false
      if stopped then
        if not (saved and wants_again()) then return bad, true end
        if not begin_again() then hears.ask(was) end
      else
        look()
        -- unless the question is gone with the lines that asked it: then it is no answer to the next one
        if not answered and not question then
          run:send_at(math.max(now(), run:reached()), "answer", (answer:gsub("\r$", "")))
        end
      end
    elseif saved and seconds() - looked >= LOOKS then look(); looked = seconds() end
    if again then again = false; if not start() then return true end end
    local due = run:waiting()
    if not due then return bad end                                   -- nothing can change any more
    local ahead = (due - now()) / run.SECOND
    if ahead > 0 then
      ahead = math.max(LONG, ahead)
      if not sleep(saved and math.min(ahead, LOOKS) or ahead) then
        if not (saved and wants_again()) then return bad, true end
        begin_again()
      end
    end
    -- moment by moment: a question comes before what is due after it
    while due and due < now() and not question and not again do run:go_to(due + 1); due = run:waiting() end
  end end
  local function begin()
    if not start() then return true end
    return go_on()
  end
  local function once_more()                                         -- it was stopped in the middle of its lines
    repeat if not wants_again() then return bad, true end until begin_again(true)
    return go_on()
  end
  local todo = begin
  while true do
    local ok, r, stopped = pcall(todo)
    if ok then return r, stopped end
    if not interrupted(r) then error(r, 0) end
    if not saved or asking then return bad, true end
    todo, question, answered, again, saving = once_more, nil, false, false, false
  end
end
