-- the `tell` command. By hand: lua cli.lua program.tell
local here = arg[0]:match("^(.*)[/\\]") or "."
local HELP = [[
tell program.tell          does the program
tell check program.tell    looks for mistakes and doesn't do it
tell build program.tell    makes program.lua, which runs with any Lua from 5.1 on, without Tell
tell sound program.tell    makes program.h, the C++ of a sound, for a plugin.
                           With some/where.h behind it, it goes there
tell --version             says which Tell this is]]
local function stop(text) io.stderr:write(text, "\n") os.exit(1) end
local files, tell = dofile(here .. "/files.lua"), dofile(here .. "/tell.lua")
local read = files.read
if arg[1] == "--version" then print("Tell " .. tell.version.text) os.exit(0) end
local what, file = "run", arg[1]
if arg[1] == "check" or arg[1] == "build" then what, file = arg[1], arg[2] end
if arg[1] == "sound" and arg[2] then what, file = "sound", arg[2] end    -- alone it is a program of that name
if not file or file == "help" or file:sub(1, 1) == "-" then print(HELP) os.exit(file and 0 or 1) end
local source = read(file)
if not source and not file:find("%.tell$") then
  source = read(file .. ".tell")
  file = source and file .. ".tell" or file
end
if not source then stop(("There is no program %s"):format(file)) end

local folder, name = tell.split(file)
local function with(app, hears) return { apps = { app }, folder = folder, name = name, hears = hears } end
local function ours(to, mark)                                        -- nobody's own file is written over
  local old = read(to)
  if old and old:sub(1, #mark) ~= mark then
    stop(("There is already a %s, and Tell didn't make it, so it stays as it is."):format(to)) end
end
-- One with `once` hangs on how a test comes out, so only a run can tell it
local function say_remarks(program)
  for _, r in ipairs(program.remarks) do if not r.once then
    io.stderr:write(("remark, line %s: %s\n"):format(tostring(r.line), r.text)) end end
end
if what == "sound" then
  local program, line, text = tell.compile(with("sound"), source)
  if not program then stop(("line %s: %s"):format(tostring(line), text)) end
  if not program.sound then stop("This program is no sound: it has no line `every sample` with lines under it.") end
  say_remarks(program)
  local to, MARK = arg[3] or file:gsub("%.tell$", "") .. ".h", "// made by `tell sound`"
  ours(to, MARK)
  -- `my old-echo` becomes MyOldEcho, `3 taps` Sound3Taps and `NAN`, a word of C++, Nan
  local struct = name:gsub("%f[%a]%u+%f[%A]", string.lower):gsub("[^%w]*(%w)([%w]*)", function(first, rest)
    return first:upper() .. rest end):gsub("[^%w]", "")
  if not struct:find("^%a") then struct = "Sound" .. struct end
  local ok, why = files.at(".").write(to, ("%s of Tell %s from %s. Change that one, not this one.\n%s"):format(MARK,
    tell.version.text, file:match("[^/\\]*$"):gsub("%c", " "), tell.cpp(program.sound, struct)))
  if not ok then stop(("%s can't be written: %s"):format(to, why)) end
  print(("Made %s. In C++ it is `%s`."):format(to, struct))
  os.exit(0)
end
local program, line, text = tell.compile(with("library"), source)
-- a game, for the window? Then the mistake is told with the words of the window
if not program then
  local ok, at, wrong = tell.compile(with("window"), source)
  if ok and what == "check" then
    say_remarks(ok)
    print("No mistakes. This program is for Tell's window.")
    os.exit(0)
  end
  if ok then stop("This program is for Tell's window. Open it there.") end
  -- further down: up to there the window knew all its words
  if what == "check" or tonumber(at) and tonumber(line) and at > line then line, text = at, wrong end
  stop(("line %s: %s"):format(tostring(line), text))
end
if what == "run" then
  math.randomseed(os.time())
  local function open(hears) return tell.open(with("library", hears)) end
  os.exit(dofile(here .. "/terminal.lua")(open, source) and 1 or 0)
end
say_remarks(program)
if what == "check" then print("No mistakes.") os.exit(0) end

local to = file:gsub("%.tell$", "") .. ".lua"
local MARK = "-- made by `tell build`"
ours(to, MARK)
local function part(name) return "(function(...)\n" .. read(here .. "/" .. name) .. "\nend)()" end
local need, needed = dofile(here .. "/need.lua")(function(name) return dofile(here .. "/" .. name .. ".lua") end)
-- so `needed` has all that a running program needs, and `apps` the files of the library
local apps = {}
local function fetch(path) apps[#apps + 1] = "apps/" .. path; return dofile(here .. "/apps/" .. path .. ".lua") end
need("files"); need("host").runtime(with("library"), fetch)
local inside = {}                                                    -- in the built one: name -> what loads it
for _, list in ipairs { needed, apps } do for _, path in ipairs(list) do
  inside[#inside + 1] = ("Tell[%q] = function() return %s end\n"):format(path, part(path .. ".lua")) end end
local licence = read(here .. "/LICENSE"):gsub("[^\n]*\n", function(l) return l == "\n" and "--\n" or "-- " .. l end)
local f = io.open(to, "wb") or stop(("%s can't be written."):format(to))
f:write(MARK, " of Tell ", tell.version.text, " from ", file:match("[^/\\]*$"), ". Change that one, not this one.\n",
  "-- It has Tell itself in it, so this notice stays with it:\n--\n", licence,
  "local Tell = {}\n", table.concat(inside),
  "local need = ", part("need.lua"), "(function(name) return Tell[name]() end)\n",
  "local program = (function()\n", tell.ready(with("library"), source), "end)()\n",
  [[
local function open(hears)
  return need("host").open({ apps = { "library" }, hears = hears,
    files = need("files").at(need("files").split(arg and arg[0] or "")) },
    function(path) return Tell["apps/" .. path]() end)
end
math.randomseed(os.time())
]], "os.exit(", part("terminal.lua"), "(open, program) and 1 or 0)\n")
f:close()
print(("Made %s. Run it with: lua %s"):format(to, to))
