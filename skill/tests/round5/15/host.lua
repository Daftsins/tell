-- lua apps/garden/host.lua new      begins a garden, plays a while, saves it and ends
-- lua apps/garden/host.lua load     goes on with the saved one
-- To change the program while it runs: run:replace(source). It gives true, or nil, the line and what is wrong
local tell = dofile("tell.lua")
local PROGRAM, SAVED = "apps/garden/garden.tell", "apps/garden/saved.lua"

local function show(what)
  return function(line, text) print(what .. ", line " .. tostring(line) .. ": " .. text) end
end
local run = tell.open { apps = { "garden" }, folder = "apps/garden", name = "garden",
  hears = { print = print, problem = show("problem"), remark = show("remark") } }

local function go(seconds)
  run:go_to(math.floor(run:reached() + seconds * tell.SECOND + 0.5))
end
local function look(title)
  print(title)
  for _, flower in ipairs(run:look("garden")) do
    print(("  flower %d: height %g%s"):format(flower.number, flower.height, flower.asleep and ", asleep" or ""))
  end
end
local function begin(garden)
  local file = assert(io.open(PROGRAM, "rb"))
  local source = file:read("*a")
  file:close()
  run:send("load", garden)
  local ok, line, text = run:start(source)
  if not ok then
    show("not started")(line, text)
    os.exit(1)
  end
  run:step()                                           -- the first lines, and then who slept sleeps again
end

local function written(v)                              -- plain data as a text that Lua reads
  if type(v) == "number" then
    if v == math.huge then return "math.huge" elseif v == -math.huge then return "-math.huge" end
    local text = ("%.17g"):format(v)
    if math.type and math.type(v) == "float" and not text:find("[.e]") then text = text .. ".0" end
    return text
  end
  if type(v) == "string" then return ("%q"):format(v) end
  if type(v) ~= "table" then return tostring(v) end
  local r = {}
  for name, x in pairs(v) do r[#r + 1] = ("[%s] = %s"):format(written(name), written(x)) end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function save()
  run:step()                                           -- so what was just sent is in it
  local garden = run:look("save")
  if garden.lost[1] then                               -- the old file stays as it is
    print("Not saved, for this can't be saved: " .. table.concat(garden.lost, ", "))
    os.exit(1)
  end
  garden.lost = nil
  local text = "return " .. written(garden) .. "\n"
  local file = assert(io.open(SAVED, "wb"))
  assert(file:write(text))
  assert(file:close())
end

if arg[1] == "new" then
  begin { flowers = { { number = 1 }, { number = 2 }, { number = 3 } } }
  go(1.5)
  run:send("sleep", 2)                                 -- in the middle of its wait
  run:step()
  look("number 2 falls asleep")
  go(3)
  save()
  look("saved")
elseif arg[1] == "load" then
  local file = io.open(SAVED, "rb")
  if not file then
    print("There is no saved garden yet. Begin one: lua apps/garden/host.lua new")
    os.exit(1)
  end
  file:close()
  begin(dofile(SAVED))
  look("loaded")
  go(3.5)
  look("a while later")
else
  print("lua apps/garden/host.lua new     or     lua apps/garden/host.lua load")
  os.exit(1)
end
run:stop()
