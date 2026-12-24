-- 500 moving things that look whether they touch the player: how long does a frame take?
-- By hand, from the top folder:  lua apps/games/tests/speed.lua     says the milliseconds. tests/work.lua counts the work instead.
local PROGRAM = [[
every 2s
  make coin anywhere
repeat 500
  make coin anywhere
player
  color = blue
coin
  size = 10
  while yes
    move right 1
    if x > 800
      x = 0
  when touches player
    remove
]]
if arg[0]:find("speed%.lua$") then
  local run = dofile("tell.lua").open { apps = { "games" } }
  print(run:start(PROGRAM))
  local FRAMES, from = 300, os.clock()
  for _ = 1, FRAMES do run:step() end
  print(("500 moving things: %.2f ms a frame"):format((os.clock() - from) / FRAMES * 1000))
end
return PROGRAM
