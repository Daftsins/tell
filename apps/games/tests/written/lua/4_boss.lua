local lg = love.graphics
local boss = {x = 400, y = 200, r = 50, hp = 10, vx = 80}
local sparks = {}

function love.mousepressed(x, y, button)
  if button ~= 1 or boss.hp <= 0 or (x - boss.x)^2 + (y - boss.y)^2 > boss.r^2 then return end
  boss.hp = boss.hp - 1
  if boss.hp == 0 then
    for i = 1, 8 do
      local a = i * math.pi / 4
      sparks[i] = {x = boss.x, y = boss.y, vx = math.cos(a) * 250, vy = math.sin(a) * 250, life = 1}
    end
  end
end

function love.update(dt)
  if boss.hp > 5 then
    boss.x = boss.x + boss.vx * dt
    if boss.x < 200 then boss.vx = math.abs(boss.vx) end
    if boss.x > 600 then boss.vx = -math.abs(boss.vx) end
  elseif boss.hp > 0 then
    local mx, my = love.mouse.getPosition()
    local dx, dy = mx - boss.x, my - boss.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d > 1 then
      local step = math.min(d, 120 * dt)
      boss.x, boss.y = boss.x + dx / d * step, boss.y + dy / d * step
    end
  end

  for i = #sparks, 1, -1 do
    local s = sparks[i]
    s.x, s.y, s.life = s.x + s.vx * dt, s.y + s.vy * dt, s.life - dt
    if s.life <= 0 then table.remove(sparks, i) end
  end
end

function love.draw()
  if boss.hp > 0 then
    if boss.hp > 5 then lg.setColor(0.5, 0.3, 0.8) else lg.setColor(1, 0.2, 0.2) end
    lg.circle("fill", boss.x, boss.y, boss.r)
    lg.setColor(1, 1, 1)
    lg.print("Boss: " .. boss.hp, 10, 10)
  end
  for _, s in ipairs(sparks) do
    lg.setColor(1, 0.7, 0.2, s.life)
    lg.circle("fill", s.x, s.y, 6)
  end
end
