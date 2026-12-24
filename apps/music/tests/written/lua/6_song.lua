local STEP = 60 / 124 / 4

local drums = {
  kick  = "x...x...x...x...",
  snare = "....x.......x...",
  hat   = "..x...x...x...x.",
}
local fill = {
  kick  = "x...x...x.......",
  snare = "....x...x.x.xxxx",
}
local intro = {kick = drums.kick}
local bass = {bass = "x..x..x...x..x.."}

local song = {
  {bars = 4, intro},
  {bars = 8, drums, bass},
  {bars = 2, bass},
  {bars = 8, drums, bass},
}

local bars = {}
for _, section in ipairs(song) do
  for n = 1, section.bars do
    local bar = {}
    for _, part in ipairs(section) do
      table.insert(bar, part == drums and n % 4 == 0 and fill or part)
    end
    table.insert(bars, bar)
  end
end

local time, step = 0, 0

function love.update(dt)
  time = time + dt
  while step < #bars * 16 and time >= step * STEP do
    local i = step % 16 + 1
    for _, part in ipairs(bars[math.floor(step / 16) + 1]) do
      for name, pattern in pairs(part) do
        if pattern:sub(i, i) == "x" then hit(name) end
      end
    end
    step = step + 1
  end
end
