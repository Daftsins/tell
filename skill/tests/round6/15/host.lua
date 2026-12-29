-- Plays the garden. Type one of these in Tell's folder:
--   lua apps/garden/host.lua new     begins, lets number 2 sleep, plays a while, saves and ends
--   lua apps/garden/host.lua load    goes on with what was saved, and plays a while
local tell = dofile("tell.lua")
local PROGRAM, SAVED = "apps/garden/garden.tell", "apps/garden/saved.lua"

local function show(what)
  return function(line, text) print((line and what .. ", line " .. line or what) .. ": " .. text) end
end
local run = tell.open { apps = { "garden" }, folder = "apps/garden", hears = {
  print = print, problem = show("problem"), remark = show("remark"),
} }

local function stop(text)
  print(text)
  os.exit(1)
end
local function start(state)
  local file, why = io.open(PROGRAM, "rb")
  if not file then stop(why) end
  local source = file:read("*a")
  file:close()
  run:send("load", state)                              -- before `start`, which puts the flowers there
  local ok, line, text = run:start(source)
  if not ok then
    show("not started")(line, text)
    os.exit(1)
  end
end
local function go(seconds)
  run:go_to(math.floor(run:reached() + seconds * tell.SECOND + 0.5))
end
local function look(title)
  print(title)
  for _, flower in ipairs(run:look("garden")) do
    print(("  flower %d: height %g%s"):format(flower.number, flower.height, flower.asleep and ", asleep" or ""))
  end
end

local function written(v)                              -- plain data as a text that Lua reads
  if type(v) == "number" then return ("%.17g"):format(v) end
  if type(v) == "string" then return ("%q"):format(v) end
  if type(v) ~= "table" then return tostring(v) end
  local r = {}
  for name, x in pairs(v) do r[#r + 1] = ("[%s] = %s"):format(written(name), written(x)) end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function save()
  run:step()                                           -- so that all that was sent is done
  local state = run:look("save")
  if state.lost[1] then                                -- the old file stays as it is
    stop("Not saved. This can't be kept in a file: " .. table.concat(state.lost, ", "))
  end
  local text = "return " .. written(state) .. "\n"
  local file, why = io.open(SAVED, "wb")
  if not file then stop(why) end
  local ok, wrong = file:write(text)
  if not ok then stop(wrong) end
  file:close()
end

if arg[1] == "new" then
  start { flowers = { { number = 1 }, { number = 2 }, { number = 3 } } }
  go(1.5)
  run:send("sleep", 2)
  go(3)
  save()
  look("saved")
elseif arg[1] == "load" then
  local file = io.open(SAVED, "rb")
  if not file then stop("Nothing is saved yet. Begin with: lua apps/garden/host.lua new") end
  file:close()
  start(dofile(SAVED))
  look("loaded")
  go(3.5)
  look("a while later")
else
  stop("Type `new` or `load` behind it, like: lua apps/garden/host.lua new")
end
run:stop()
