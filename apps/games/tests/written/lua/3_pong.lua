local lg = love.graphics
local ball = {x = 400, y = 200, r = 10, vx = 250, vy = 200}
local paddle = {x = 350, y = 540, w = 100, h = 15}

function love.update(dt)
  local dir = 0
  if love.keyboard.isDown("left") then dir = dir - 1 end
  if love.keyboard.isDown("right") then dir = dir + 1 end
  paddle.x = math.max(0, math.min(800 - paddle.w, paddle.x + dir * 500 * dt))

  local r = ball.r
  ball.x, ball.y = ball.x + ball.vx * dt, ball.y + ball.vy * dt
  if ball.x < r then ball.vx = math.abs(ball.vx) end
  if ball.x > 800 - r then ball.vx = -math.abs(ball.vx) end
  if ball.y < r then ball.vy = math.abs(ball.vy) end
  if ball.y > 600 - r then ball.vy = -math.abs(ball.vy) end

  if ball.x + r > paddle.x and ball.x - r < paddle.x + paddle.w
      and ball.y + r > paddle.y and ball.y - r < paddle.y + paddle.h then
    local above = ball.y < paddle.y + paddle.h / 2
    ball.vy = math.abs(ball.vy) * (above and -1 or 1)
  end
end

function love.draw()
  lg.rectangle("fill", paddle.x, paddle.y, paddle.w, paddle.h)
  lg.circle("fill", ball.x, ball.y, ball.r)
end
