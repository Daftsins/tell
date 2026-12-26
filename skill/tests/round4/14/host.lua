-- Starts a program with flags and changes it while it runs. In Tell's folder: lua apps/flags/host.lua
local tell = dofile("tell.lua")

local FIRST = [[
bow
  raise "red blue white"
stern
  raise "yellow black"
]]
-- only `stern` is different
local SECOND = [[
bow
  raise "red blue white"
stern
  raise "black yellow"
]]
-- a wrong color, so this one isn't taken
local WRONG = [[
bow
  raise "red blue white"
stern
  raise "black grean"
]]
-- `mast2` may be a slip. `top` goes wrong only after a second, for its text comes from a name
local LAST = SECOND .. [[
mast1 = 3
mast2 = 4
print mast1
top
  wait 1s
  late = "red green"
  raise late
]]

-- mistake: the program isn't taken. problem: it went wrong while it runs. remark: it runs, but may be a slip
local function show(what)
  return function(line, text, from, to)
    local letters = from and ("letters %d to %d"):format(from, to or from) or "letters not known"
    print(("%s, line %s, %s: %s"):format(what, tostring(line or "not known"), letters, text))
  end
end
local mistake = show("MISTAKE")

local run = tell.open { apps = { "flags" }, hears = {
  print = function(text) print("the program says: " .. text) end,
  problem = show("PROBLEM"),
  remark = show("remark, maybe a slip"),
  begins = function() print("a program begins") end,
  replaced = function() print("the new program is taken, what was told about the old one is over") end,
} }

local function flags(when)
  print(when .. ": " .. table.concat(run:look("flags"), " "))
end
local function go_to(seconds)
  run:go_to(seconds * tell.SECOND)
  flags("flags at " .. seconds .. " s")
end
local function replace(source)
  local ok, line, text, from, to = run:replace(source)
  if not ok then mistake(line, text, from, to) end
  flags("flags after the change")
end

local ok, line, text, from, to = run:start(FIRST)
if not ok then
  mistake(line, text, from, to)
  os.exit(1)
end
go_to(1.5)
replace(SECOND)                                    -- `bow` is in the middle of its flags, and goes on
go_to(4)
replace(WRONG)                                     -- the old program and its flags stay
go_to(5)
replace(LAST)
go_to(7)
run:stop()
