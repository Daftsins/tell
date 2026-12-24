local lg = love.graphics
local button = {x = 340, y = 80, w = 120, h = 40}
local a, b
local totals, sum = {}, 0

function love.mousepressed(x, y)
  if x < button.x or x > button.x + button.w or y < button.y or y > button.y + button.h then return end
  a, b = love.math.random(6), love.math.random(6)
  table.insert(totals, a + b)
  sum = sum + a + b
end

function love.draw()
  lg.setColor(0.2, 0.5, 0.8)
  lg.rectangle("fill", button.x, button.y, button.w, button.h)
  lg.setColor(1, 1, 1)
  lg.printf("Roll", button.x, button.y + 13, button.w, "center")
  if a then
    lg.printf(a .. " + " .. b .. " = " .. a + b, 0, 160, 800, "center")
    lg.printf(("Average: %.2f"):format(sum / #totals), 0, 190, 800, "center")
    lg.printf("Totals: " .. table.concat(totals, ", "), 50, 240, 700)
  end
end
