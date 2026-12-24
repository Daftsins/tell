local lg = love.graphics
local paddle = {x = 350, y = 560, w = 100, h = 15}
local ball = {r = 10}
local score, lives = 0, 3

local function drop()
  ball.x, ball.y = love.math.random(ball.r, 800 - ball.r), 0
end

love.load = drop

function love.update(dt)
  if lives == 0 then return end
  local dir = 0
  if love.keyboard.isDown("left") then dir = dir - 1 end
  if love.keyboard.isDown("right") then dir = dir + 1 end
  paddle.x = math.max(0, math.min(800 - paddle.w, paddle.x + dir * 500 * dt))

  ball.y = ball.y + 300 * dt
  if ball.y + ball.r >= paddle.y and ball.y - ball.r <= paddle.y + paddle.h
      and ball.x >= paddle.x and ball.x <= paddle.x + paddle.w then
    score = score + 1
    drop()
  elseif ball.y > 600 then
    lives = lives - 1
    drop()
  end
end

function love.draw()
  lg.setColor(0.3, 0.7, 1)
  lg.rectangle("fill", paddle.x, paddle.y, paddle.w, paddle.h)
  lg.setColor(1, 0.8, 0.2)
  lg.circle("fill", ball.x, ball.y, ball.r)
  lg.setColor(1, 1, 1)
  lg.print("Score: " .. score .. "   Lives: " .. lives, 10, 10)
  if lives == 0 then lg.printf("Game over", 0, 290, 800, "center") end
end
