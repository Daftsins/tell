local lg = love.graphics
local squares = {
  {x = 190, y = 90, color = {1, 0.2, 0.2}},
  {x = 410, y = 90, color = {0.2, 1, 0.2}},
  {x = 190, y = 310, color = {0.2, 0.4, 1}},
  {x = 410, y = 310, color = {1, 1, 0.2}},
}
local SIZE = 200
local seq, pos, showing, timer, message
local lit, flash = nil, 0

local function grow(delay)
  table.insert(seq, love.math.random(4))
  pos, showing, timer = 1, true, -delay
end

local function restart(delay)
  seq = {}
  grow(delay)
end

function love.load()
  restart(1)
end

function love.update(dt)
  flash = flash - dt
  if not showing then return end
  timer = timer + dt
  if timer < 0.6 then return end
  timer = 0
  message = nil
  if seq[pos] then
    lit, flash = seq[pos], 0.4
    pos = pos + 1
  else
    pos, showing = 1, false
  end
end

function love.mousepressed(x, y)
  if showing then return end
  for i, s in ipairs(squares) do
    if x >= s.x and x < s.x + SIZE and y >= s.y and y < s.y + SIZE then
      lit, flash = i, 0.2
      if i ~= seq[pos] then
        message = "Wrong! You reached length " .. #seq
        restart(1.5)
      elseif pos == #seq then
        grow(0.4)
      else
        pos = pos + 1
      end
      return
    end
  end
end

function love.draw()
  for i, s in ipairs(squares) do
    local dim = (flash > 0 and lit == i) and 1 or 0.4
    lg.setColor(s.color[1] * dim, s.color[2] * dim, s.color[3] * dim)
    lg.rectangle("fill", s.x, s.y, SIZE, SIZE)
  end
  lg.setColor(1, 1, 1)
  lg.printf(message or "Length: " .. #seq, 0, 40, 800, "center")
end
