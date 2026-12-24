local lg = love.graphics
local player, bullets, enemies, spawn, score
local over = 0

local function reset()
  player = {x = 380, y = 550, w = 40, h = 30}
  bullets, enemies = {}, {}
  spawn, score = 0, 0
end

local function overlap(a, b)
  return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

love.load = reset

function love.keypressed(key)
  if key == "space" then
    table.insert(bullets, {x = player.x + 17, y = player.y, w = 6, h = 12})
  end
end

function love.update(dt)
  over = over - dt
  local dir = 0
  if love.keyboard.isDown("left") then dir = dir - 1 end
  if love.keyboard.isDown("right") then dir = dir + 1 end
  player.x = math.max(0, math.min(800 - player.w, player.x + dir * 400 * dt))

  spawn = spawn + dt
  if spawn >= 1.5 then
    spawn = spawn - 1.5
    table.insert(enemies, {x = love.math.random(0, 770), y = 0, w = 30, h = 30})
  end

  for i = #bullets, 1, -1 do
    local b = bullets[i]
    b.y = b.y - 600 * dt
    if b.y + b.h < 0 then table.remove(bullets, i) end
  end

  for i = #enemies, 1, -1 do
    local e = enemies[i]
    e.y = e.y + 120 * dt
    if overlap(e, player) then
      over = 2
      return reset()
    end
    for j = #bullets, 1, -1 do
      if overlap(e, bullets[j]) then
        table.remove(enemies, i)
        table.remove(bullets, j)
        score = score + 10
        break
      end
    end
    if e.y > 600 and enemies[i] == e then table.remove(enemies, i) end
  end
end

local function rect(o, r, g, b)
  lg.setColor(r, g, b)
  lg.rectangle("fill", o.x, o.y, o.w, o.h)
end

function love.draw()
  rect(player, 0.3, 0.7, 1)
  for _, b in ipairs(bullets) do rect(b, 1, 1, 0.3) end
  for _, e in ipairs(enemies) do rect(e, 1, 0.3, 0.3) end
  lg.setColor(1, 1, 1)
  lg.print("Score: " .. score, 10, 10)
  if over > 0 then lg.printf("Game over", 0, 290, 800, "center") end
end
