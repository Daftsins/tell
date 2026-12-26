-- lua apps/flags/host.lua     in Tell's folder: a program with flags, changed while it runs
local tell = dofile("tell.lua")
local function show(what)
  return function(line, text, from, to)
    print(("%s, line %s: %s"):format(what, tostring(line), text))
    if from then print(("  letters %d to %d"):format(from, to)) end
  end
end
local mistake = show("MISTAKE")
local run = tell.open { apps = { "flags" }, hears = {
  print = print, problem = mistake, remark = show("maybe a slip"),
  replaced = function() print("-- changed, and the rest goes on") end,
} }
local function flags(when) print(when .. ": " .. table.concat(run:look("flags"), " ")) end
local function check(ok, line, text, from, to) if not ok then mistake(line, text, from, to) end end

local PROGRAM = [[
ship
  raise "red blue white"
boat
  raise "yellow"
]]
check(run:start(PROGRAM))
run:go_to(1.5 * tell.SECOND)
flags("after 1.5 s")
check(run:replace((PROGRAM:gsub("yellow", "black"))))
flags("the boat was changed")
run:go_to(3 * tell.SECOND)
flags("after 3 s")
check(run:replace(PROGRAM .. 'mast1 = 1\nmast2 = 2\nprint mast1'))
check(run:replace(PROGRAM .. 'raise "red gren"'))
flags("at the end")
run:stop()
