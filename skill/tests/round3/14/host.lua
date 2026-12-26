-- Starts a program with flags and changes it while it runs. In Tell's folder: lua apps/flags/host.lua
local tell = dofile("tell.lua")

local FIRST = [[
bow
  raise "red blue white"
stern
  wait 0.5s
  raise "yellow black"
]]
-- Only the stern is different, so the bow goes on
local CHANGED = FIRST:gsub("yellow black", "black yellow")
-- A wrong color, so this one isn't taken
local WRONG = CHANGED:gsub("yellow", "yelow")
-- `knots` may be a slip, and `raise color` goes wrong after a second. The bow and the stern go on
local LONGER = CHANGED .. [[
top
  color = "green"
  wait 1s
  raise color
knots = 8
]]

-- MISTAKE: the program isn't taken. PROBLEM: it went wrong while it runs. remark: it runs, but may be a slip
local function show(what)
  return function(line, text, from, to)
    local letters = from and ("letters %d to %d"):format(from, to or from) or "letters not known"
    print(("%s, line %s, %s: %s"):format(what, tostring(line or "not known"), letters, text))
  end
end

local run = tell.open { apps = { "flags" }, hears = {
  print = print,
  problem = show("PROBLEM"),
  remark = show("remark, maybe a slip"),
  -- What was said about the program before is over at these two
  begins = function() print("-- a program begins") end,
  replaced = function() print("-- a new program is taken, and what is the same goes on") end,
} }

local function taken(ok, ...)
  if not ok then show("MISTAKE, not taken")(...) end
end
local function flags()
  print(("%.1f s, flags: %s"):format(run:reached() / tell.SECOND, table.concat(run:look("flags"), ", ")))
end
local function go_to(seconds)
  run:go_to(seconds * tell.SECOND)
  flags()
end

taken(run:start(FIRST))
go_to(1.2)
taken(run:replace(CHANGED))
flags()
go_to(4)
taken(run:replace(WRONG))
flags()
taken(run:replace(LONGER))
go_to(6)
run:stop()
