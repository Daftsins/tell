-- lua player.lua FOLDER PROGRAM [APP]     a program in a process of its own, for a window or an editor in any language
-- that talks to it in lines. FOLDER has tell.lua and apps/ in it; without APP it has Tell's library. It only does
-- something when asked, so nothing is read without waiting, and closing its input ends it. In:
--   step N                  goes on by N steps of 1/60 s. The first one starts the program
--   load                    the file was saved: the new program takes over, if nothing is wrong with it
--   NAME VALUES             an event of the app, like `answer Bob`. It counts from the next step on
-- Out, after each step, in the order it happened:
--   mistake LINE TEXT       the program can't start. After `load`: the new one can't, and the old one goes on
--   problem LINE TEXT       while it runs. It goes on
--   again                   the program began again, as it wished: all of it is new
--   loaded                  after `load`: from here on it is the new program that speaks
--   NAME VALUES             what the app tells, like `print hello`. Not if it tells a thing, or what only Lua can hold
--   lost N                  this many lines of the same name as the next one came before it, and aren't sent
-- then the lines that the app's offer `lines` gives, if it has one: a list of lists, { "size", 5 } is `size 5`
--   end
-- VALUES have a space between them. In a text a `\` is `\\` and a new line is `\n`. The last value goes to the end of
-- its line and may be empty; in one before it a space is `\s`. A LINE nobody knows is 0.
local folder, path, app = arg[1], arg[2], arg[3] or "library"
if not folder or not path then
  io.stderr:write("Which folder and which program? lua player.lua FOLDER PROGRAM\n")
  os.exit(1)
end
local stdout, stderr = io.stdout, io.stderr
stdout:setvbuf("full")
function print(...) stderr:write(table.concat({ ... }, " "), "\n") end      -- nothing but the lines above goes out

local MOST = 1000                                           -- lines of one name in one step: more than any screen shows
local MEMORY = 1000000                                               -- KB: an eighth of 8 GB, the least a new Mac has
local TOO_BIG = "This got too big for the computer. Something keeps growing."

local tell, read = dofile(folder .. "/tell.lua"), dofile(folder .. "/files.lua").read

-- ---------------------------------------------------------------- values in lines
local ESCAPE = { ["\\"] = "\\\\", ["\n"] = "\\n", [" "] = "\\s" }
local PLAIN = { ["\\\\"] = "\\", ["\\n"] = "\n", ["\\s"] = " " }
local function written(v, last)
  if type(v) == "boolean" then return v and "yes" or "no" end
  if type(v) == "number" then return ("%.14g"):format(v) end         -- as many digits as Lua itself shows
  return (v:gsub(last and "[\\\n]" or "[\\\n ]", ESCAPE))
end
local function line_of(list)
  local r = {}
  for i, v in ipairs(list) do r[i] = written(v, i == #list) end
  return table.concat(r, " ")
end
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
  return (text:gsub("\\.", PLAIN))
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
  local own = places[name] or {}
  places[name] = own
  own[#own + 1] = count
  local old = own[#own - MOST]
  if old then lines[old] = false end
end
local function send_lines()
  local lost = {}
  for name, own in pairs(places) do if #own > MOST then lost[name] = #own - MOST end end
  for i = 1, count do
    local l = lines[i]
    if l then
      if lost[l[1]] then stdout:write("lost ", lost[l[1]], "\n"); lost[l[1]] = nil end
      stdout:write(line_of(l), "\n")
    end
  end
  lines, count, places = {}, 0, {}
end

-- ---------------------------------------------------------------- the program
local again, how = false, nil                                        -- how: the line that says why a new one begins
local hears = { problem = function(line, text) add("problem", line or 0, text) end,
  bug = function(detail) stderr:write(detail, "\n") end,
  again = function() again = true end,
  begins = function() if how then add(how) end end }
local where, name = tell.split(path)
local run = tell.open { apps = { app }, folder = where, name = name, hears = hears }
for told, t in pairs(run.tells) do
  if fits(t.takes) then hears[told] = function(...) add(told, ...) end end
end

local source, running, begun
local function begin(new, reason)                                 -- by `start` or `reload`; nothing if there is no file
  how = reason
  local ok, line, text
  if not new then line, text = 0, "There is no file " .. path
  elseif reason == "loaded" then ok, line, text = run:reload(new) else ok, line, text = run:start(new) end
  if ok then source = new else add("mistake", line or 0, text) end
  return ok == true
end
local function step()
  run:step()
  if again then again = false; running = begin(source, "again") end
end
local DO = {}
function DO.load() if begun then running = begin(read(path), "loaded") or running end end
function DO.step(n)
  if not begun then begun = true; running = begin(read(path)) end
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
