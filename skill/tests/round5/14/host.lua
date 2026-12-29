-- Starts a program with flags and changes it while it runs. In Tell's folder: lua apps/flags/host.lua
local tell = dofile("tell.lua")

local FIRST = [[
mast
  raise "red blue white"
stern
  raise "yellow black"
]]
local OTHER_STERN = FIRST:gsub('"yellow black"', '"black"')
local WRONG = FIRST:gsub('"yellow black"', '"black gren"')
local SLIP = OTHER_STERN .. [[
flags1 = "white"
flags2 = "red"
bow
  wait 1s
  raise flags1
]]
local WRONG_LATER = SLIP:gsub('"white"\n', '"gren"\n'):gsub("wait 1s", "wait 0.5s")

-- The letters are counted in the line, from 1. Sometimes Tell doesn't know them
local function show(what)
  return function(line, text, from, to)
    local letters = from and ("letters %d to %d"):format(from, to or from) or "letters not known"
    print(("%s, line %s, %s: %s"):format(what, tostring(line or "not known"), letters, text))
  end
end
local mistake = show("MISTAKE, not taken")           -- this program can't begin

local run = tell.open { apps = { "flags" }, hears = {
  print = print,
  problem = show("PROBLEM while it runs"),           -- it went wrong, and the rest goes on
  remark = show("maybe a slip, it runs"),            -- it can be done, but was it meant so?
} }

local function start(source)
  local ok, line, text, from, to = run:start(source)
  if not ok then mistake(line, text, from, to) end
  return ok
end
local function change(what, source)
  print("-- " .. what)
  local ok, line, text, from, to = run:replace(source)
  if not ok then mistake(line, text, from, to) end   -- the old program goes on
end
local function go_to(seconds)
  run:go_to(math.floor(seconds * tell.SECOND + 0.5))
end
local function flags()
  print(("%.1f s: %s"):format(run:reached() / tell.SECOND, table.concat(run:look("flags"), ", ")))
end

if not start(FIRST) then return end
flags()
go_to(1.5)
flags()

change("the stern gets other flags, the mast goes on", OTHER_STERN)
flags()
go_to(2.5)
flags()

change("a wrong color", WRONG)
flags()

change("a name that nobody uses", SLIP)
go_to(4)
flags()

change("a wrong color that only shows while it runs", WRONG_LATER)
go_to(5)
flags()
run:stop()
