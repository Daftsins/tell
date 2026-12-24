-- lua run.lua program.tell [seconds] [--app NAME] [--lua]     runs without a window and says what happened
-- Without a number it runs 5 seconds, without --app it has Tell's library. What else there is: play.lua. --lua gives
-- the Lua it becomes.
local here = arg[0]:match("^(.*)[/\\]") or "."
local function stop(text) print(text) os.exit(1) end
local file, seconds, app, lua, options = nil, 5, nil, false, {}
local i = 1
while arg[i] do
  local name = arg[i]:match("^%-%-(.+)$")
  if name == "lua" then lua = true
  elseif name then
    i = i + 1
    local v = arg[i] or stop("--" .. name .. " needs something after it.")
    if name == "app" then app = v else options[name] = v end
  elseif not file then file = arg[i]
  else seconds = tonumber(arg[i]) or stop(("`%s` is not a number of seconds."):format(arg[i])) end
  i = i + 1
end
local tell, player = dofile(here .. "/tell.lua"), dofile(here .. "/play.lua")
local read = dofile(here .. "/files.lua").read
if not file then stop("Which program? For example: lua run.lua program.tell 5") end
local source = read(file) or stop("There is no file " .. file)

app = app or "library"
if not read(here .. "/apps/" .. app .. "/words.lua") then
  local there, p = {}, io.popen(("ls '%s/apps'"):format((here:gsub("'", "'\\''"))))
  for name in p:lines() do if read(here .. "/apps/" .. name .. "/words.lua") then there[#there + 1] = name end end
  p:close()
  stop(("There is no app called `%s`. There are: %s"):format(app, table.concat(there, ", ")))
end
local folder, name = tell.split(file)
local function open(hears)
  hears.bug = function(detail) io.stderr:write(detail, "\n") end
  return tell.open { apps = { app }, folder = folder, name = name, hears = hears }
end
local events = open({}).events
for option in pairs(options) do
  local known = player.OPTIONS[option]
  if not (known and events[known.event]) then
    local own = {}
    for o, d in pairs(player.OPTIONS) do
      if events[d.event] then own[#own + 1] = ("--%s \"%s\""):format(o, d.example) end end
    table.sort(own)
    local there = #own > 0 and " This app has: " .. table.concat(own, "  ") or ""
    stop(("There is no option --%s here.%s"):format(option, there))
  end
end
if lua then
  local program, line, mistake = tell.compile({ apps = { app }, folder = folder, name = name }, source)
  if not program then stop(("line %d: %s"):format(line, mistake)) end
  print(program.lua) os.exit(0)
end
-- any number will do: the same program goes the same way each time
math.randomseed(7)
os.exit(player.play(open, source, print, seconds, options) and 1 or 0)
