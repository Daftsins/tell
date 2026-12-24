-- What a program of `echoes` has for its sound, found out by running some: which parts, with which settings, how each
-- begins and how far it goes. In the lines in which `sound facts` writes the table of the core.
--   lua apps/echoes/tests/facts.lua       from the top folder
local tell = dofile("tell.lua")
local function said(source)                                          -- what it tells in its first step, and what went wrong
  local got, hears = {}, {}
  local run = tell.open { apps = { "echoes" }, hears = hears }
  for name in pairs(run.tells) do hears[name] = function(...) got[#got + 1] = { name, ... } end end
  function hears.problem(_, text) got.wrong = text end
  assert(run:start(source))
  run:step()
  return got
end
local need = dofile("need.lua")(function(name) return dofile(name .. ".lua") end)
local V = need("host").runtime({ apps = { "echoes" } }, function(path) return dofile("apps/" .. path .. ".lua") end)
  .vocabulary
local function show(what, name, start)
  local s = V.settings[name].says
  local function number(v) return type(v) == "table" and need("runtime")().seconds(v) or v end
  local from, to = number(s.from or 0), number(s.to or 1)            -- yes or no has no limits: 0 and 1
  print(("%s %s %.14g %.14g %.14g"):format(what, name, start, from, to))
end
for name, v in pairs(V.values) do if v.app == "echoes" then
  print(v.sort .. " " .. name)
  if v.sort == "part" then
    for _, l in ipairs(said(("connect strings x\nx\n  part = %s"):format(name))) do
      if l[1] == "value" then show(name, l[3], l[4]) end
      if l[1] == "volume" and name == "echo" then show("all", "volume", l[2]) end
    end
  end
end end
local function row(n)                                                -- so many parts one after another, with `strings`
  local names, things = {}, {}
  for i = 1, n - 1 do names[i] = "p" .. i; things[i] = names[i] .. "\n  part = drive" end
  return "connect strings " .. table.concat(names, " ") .. "\n" .. table.concat(things, "\n")
end
local n = 1
while not said(row(n + 1)).wrong do n = n + 1 end
print("room " .. n)
