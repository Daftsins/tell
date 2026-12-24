local questions = {
  {"What is 7 x 8?", a = "56", b = "54", answer = "a"},
  {"Which planet is closest to the Sun?", a = "Venus", b = "Mercury", answer = "b"},
  {"How many strings does a violin have?", a = "4", b = "6", answer = "a"},
}
local current, score, feedback = 1, 0, ""

function love.keypressed(key)
  local q = questions[current]
  if not q or (key ~= "a" and key ~= "b") then return end
  if key == q.answer then
    score, feedback = score + 1, "Right!"
  else
    feedback = "Wrong."
  end
  current = current + 1
end

function love.draw()
  local q = questions[current]
  local text = q and q[1] .. "\n\na) " .. q.a .. "\nb) " .. q.b
    or "Final score: " .. score .. " out of " .. #questions
  love.graphics.printf(text, 0, 200, 800, "center")
  love.graphics.printf(feedback, 0, 350, 800, "center")
end
