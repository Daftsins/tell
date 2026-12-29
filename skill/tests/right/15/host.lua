-- lua apps/garden/host.lua new|load     in Tell's folder: a garden that is saved and goes on another day
local tell = dofile("tell.lua")
local FILE = "apps/garden/saved.lua"
local run = tell.open { apps = { "garden" }, hears = { print = print } }
local function read(path) local f = assert(io.open(path)); local s = f:read("*a"); f:close(); return s end
local function go(seconds) run:go_to(run:reached() + math.floor(seconds * tell.SECOND + 0.5)) end
local function show(when)
  print(when)
  for _, f in ipairs(run:look("garden")) do print(("  flower %d: %g high%s"):format(f.number, f.height, f.asleep and ", asleep" or "")) end
end
local function start(state)
  run:send("plant", state)
  local ok, line, text = run:start(read("apps/garden/garden.tell"))
  if not ok then print(("line %s: %s"):format(tostring(line), text)); os.exit(1) end
end
local function written(v)
  if type(v) == "number" then return ("%.17g"):format(v) end
  if type(v) == "string" then return ("%q"):format(v) end
  if type(v) ~= "table" then return tostring(v) end
  local r = {}
  for k, x in pairs(v) do r[#r + 1] = ("[%s] = %s"):format(written(k), written(x)) end
  return "{ " .. table.concat(r, ", ") .. " }"
end

if arg[1] == "new" then
  start { program = {}, flowers = { { number = 1 }, { number = 2 }, { number = 3 } } }
  go(2.5)
  run:send("sleep", 2)
  go(4)
  local f = assert(io.open(FILE, "w"))
  f:write("return ", written(run:look("save")), "\n")
  f:close()
  show("saved")
elseif arg[1] == "load" then
  start(dofile(FILE))
  go(0.1)
  show("loaded")
  go(4)
  show("later")
else
  print("lua apps/garden/host.lua new, or: lua apps/garden/host.lua load")
end
