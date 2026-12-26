-- lua player.lua FOLDER PROGRAM [APP]     a program in a process of its own, for a window or an editor in any language
-- that talks to it in lines. FOLDER has tell.lua and apps/ in it; without APP it has Tell's library. It only does
-- something when asked, so nothing is read without waiting, and closing its input ends it. In:
--   step N                  goes on by N steps of 1/60 s. The first one starts the program
--   go-on                   the file was saved: the new program takes over, if nothing is wrong with it. What nobody
--                           changed goes on, in the middle of a wait too, and what somebody reached stays
--   start-over              all of it from the beginning, with the file as it is now, if nothing is wrong with it, also
--                           in its first moment
--   load                    the same, and `loaded` comes back: so a save was before Tell 1.2
--   NAME VALUES             an event of the app, like `answer Bob`. It counts from the next step on. No event has a `-`
--                           in its name, so new lines of Tell's own have one
-- A program that calculates answers when it is done, and what was sent meanwhile is read then. So does a save, and
-- nobody has to end it for one.
-- Out, after each step, in the order it happened:
--   mistake LINE TEXT       the program can't start. After `go-on`, `start-over` and `load`: this one can't, and the
--                           old one goes on
--   problem LINE TEXT       while it runs. It goes on
--   remark LINE TEXT        this line can be done, but maybe it wasn't meant so. Right behind `loaded` or `again`, or
--                           later while it runs. Each new program tells all of its own anew: the old ones are over then
--   marks FROM TO           right behind one of these three, if it is known which letters of that line are wrong: the
--                           first and the last, as bytes from 1. Not if the app tells something called `marks`
--   again                   the program began again, as it wished or after `start-over`: all of it is new
--   loaded                  after `go-on` and `load`: from here on it is the new program that speaks
--   changed                 the app changed a card, so what was told as `problem` before says nothing any more. It is
--                           told again only if its lines run again and go wrong again
--   NAME VALUES             what the app tells, like `print hello`. Not if it tells a thing, or what only Lua can hold
--   lost N                  this many lines of the same name as the next one came before it, and aren't sent
-- then the lines that the app's offer `lines` gives, if it has one: a list of lists, { "size", 5 } is `size 5`
--   end
-- VALUES have a space between them. In a text a `\` is `\\` and a new line is `\n`. The last value goes to the end of
-- its line and may be empty; in one before it a space is `\s` (wire.lua). A LINE nobody knows is 0.
local folder, path, app = arg[1], arg[2], arg[3] or "library"
if not folder or not path then
  io.stderr:write("Which folder and which program? lua player.lua FOLDER PROGRAM\n")
  os.exit(1)
end
local stdout, stderr = io.stdout, io.stderr
local wire = dofile(folder .. "/wire.lua")
wire.only_lines()
local line_of = wire.line

local MOST = 1000                                           -- lines of one name in one step: more than any screen shows
local MEMORY = 1000000                                               -- KB: an eighth of 8 GB, the least a new Mac has
local TOO_BIG = "This got too big for the computer. Something keeps growing."

local tell, read = dofile(folder .. "/tell.lua"), dofile(folder .. "/files.lua").read

-- ---------------------------------------------------------------- values in lines
local FITS = { ["number"] = true, ["text"] = true, ["shown"] = true, ["name"] = true, ["yes or no"] = true }
local function fits(takes)                                           -- can all its values stand in a line?
  for _, t in ipairs(takes) do for _, kind in ipairs(t.kinds) do if not FITS[kind] then return false end end end
  return true
end
local function value(t, text)                                        -- of that kind, if it can be
  for _, kind in ipairs(t.kinds) do
    if kind == "number" and tonumber(text) then return tonumber(text) end
    if kind == "yes or no" and (text == "yes" or text == "no") then return text == "yes" end
  end
  return wire.text(text)
end
local function may_be_empty(t)                                       -- else nothing was given for it
  for _, kind in ipairs(t.kinds) do if kind == "text" or kind == "shown" then return true end end
  return false
end
local function values(takes, rest)
  local r = {}
  for i, t in ipairs(takes) do
    local one, more = rest, nil
    if i < #takes or t.many then one, more = rest:match("^(%S*) ?(.*)$") end
    if one == "" and not may_be_empty(t) then break end
    r[i], rest = value(t, one), more
  end
  if rest and rest ~= "" and #takes == 0 then r[1] = rest end        -- too much: `send` says so
  return r
end

-- ---------------------------------------------------------------- what happened in this step
-- Of each name only the last lines are kept: `places` knows where they stand
local lines, count, places = {}, 0, {}
local function add(name, ...)
  count = count + 1; lines[count] = { name, ... }
  local line = lines[count]
  local own = places[name] or {}
  places[name] = own
  own[#own + 1] = count
  local old = own[#own - MOST]
  if old then lines[old] = false end
  return line
end
-- `marks` stays with its line, also if some are lost
local run
local function add_wrong(name, line, text, from, to)
  add(name, line or 0, text).marks = from and not run.tells.marks and { "marks", from, to }
end
local function send_lines()
  local lost = {}
  for name, own in pairs(places) do if #own > MOST then lost[name] = #own - MOST end end
  for i = 1, count do
    local l = lines[i]
    if l then
      if lost[l[1]] then stdout:write("lost ", lost[l[1]], "\n"); lost[l[1]] = nil end
      stdout:write(line_of(l), "\n")
      if l.marks then stdout:write(line_of(l.marks), "\n") end
    end
  end
  lines, count, places = {}, 0, {}
end

-- ---------------------------------------------------------------- the program
local again, how = false, nil                                        -- how: the line that says why a new one begins
local hears = { problem = function(...) add_wrong("problem", ...) end,
  remark = function(...) add_wrong("remark", ...) end,
  bug = function(detail) stderr:write(detail, "\n") end,
  again = function() again = true end }
-- before the first word of the new program, whether the rest goes on or all of it begins anew
function hears.begins() if how then add(how) end end
hears.replaced = hears.begins
function hears.changed() add("changed") end
local where, name = tell.split(path)
run = tell.open { apps = { app }, folder = where, name = name, hears = hears }
-- What an app tells goes under its own name, also where Tell has something of that name by now
for told, t in pairs(run.tells) do hears[told] = fits(t.takes) and function(...) add(told, ...) end or nil end

local source, running, begun
-- new: nothing if there is no file. way: what `run` does with it. reason: the line that says why, if there is one
local function begin(new, way, reason)
  how = reason
  local ok, line, text, from, to
  if new then ok, line, text, from, to = run[way](run, new) else line, text = 0, "There is no file " .. path end
  if ok then source = new else add_wrong("mistake", line, text, from, to) end
  return ok == true
end
local function step()
  run:step()
  if again then again = false; running = begin(source, "start", "again") end
end
local function saved(way, reason) return function()
  if begun then running = begin(read(path), way, reason) or running end
end end
local DO = { load = saved("reload", "loaded"), ["go-on"] = saved("replace", "loaded"),
  ["start-over"] = saved("reload", "again") }
function DO.step(n)
  if not begun then begun = true; running = begin(read(path), "start") end
  for _ = 1, tonumber(n) do if running then step() end end
  local full = collectgarbage("count") > MEMORY
  -- what nobody needs any more doesn't count
  if full then collectgarbage(); full = collectgarbage("count") > MEMORY end
  if full then add("problem", 0, TOO_BIG) end
  local seen = not full and run.offers.lines and run:look("lines") or {}      -- first: it may have a problem
  send_lines()
  for _, l in ipairs(seen) do stdout:write(line_of(l), "\n") end
  stdout:write("end\n"); stdout:flush()
  if full then os.exit(0) end
end
local function send(name, rest)
  local event = run.events[name]
  if begun and not running and not event.lasts then return end       -- it couldn't start, so nothing can happen in it
  run:send(name, (table.unpack or unpack)(values(event.takes, rest)))
end
for line in io.stdin:lines() do
  local word, rest = line:match("^(%S+) ?(.*)$")
  if DO[word] then DO[word](rest)
  elseif run.events[word] then
    local ok, why = pcall(send, word, rest)
    if not ok then stderr:write(tostring(why), "\n") end
  else stderr:write("player.lua doesn't know: ", line, "\n") end
end
