-- Where things are, and which can be seen and touched: for the words, and for the picture. No words in here.
-- `x` and `y` are the top left corner, and of a circle the middle, as LÖVE, Pygame and web pages have it. All that is
-- about where a thing is (move to it, distance, touching, make) goes by the middle, so nobody ever adds half a size.
-- Takes the app, and its value `circle`.
return function(app, circle)
local WIDTH, HEIGHT = 800, 600                                       -- the screen, as WORDS.md says
local outer, parts, given, has_parts = app.outer, app.parts, app.given, app.has_parts      -- asked very often

local function half(t, side) return t.shape == circle and 0 or t[side] / 2 end
-- of a thing, or of a spot like the mouse
local function middle(t)
  if app.kind(t) == "spot" then return t.x, t.y end
  return t.x + half(t, "width"), t.y + half(t, "height")
end
local function hidden(t)                                             -- by itself, or with one it is a part of
  while t do
    if t.hidden then return true end
    t = outer(t)
  end
  return false
end
-- A thing that only has other things in it, and got no look of its own, isn't drawn: it is there to hold them together.
local LOOK = { "color", "shape", "size", "width", "height", "text" }
local function has_look(t)
  for _, name in ipairs(LOOK) do if given(t, name) then return true end end
  return false
end
local function has_body(t) return not has_parts(t) or has_look(t) end
local function seen(t) return not hidden(t) and has_body(t) end
-- What of a thing can be touched is itself and its parts, those of parts too. Is test(body, with) true for one of them?
local function any_body(t, test, with)
  if has_body(t) and test(t, with) then return true end
  local all = parts(t)
  for i = 1, #all do if not all[i].hidden and any_body(all[i], test, with) then return true end end
  return false
end
-- The nearest of these to `me`, and how far it is. They are a thing, some things or a spot. only_seen: none that is
-- hidden
local function nearest(me, those, only_seen)
  local best, distance = nil, math.huge
  local x, y = middle(me)
  for _, t in ipairs(app.items(those)) do
    if t ~= me and not app.gone(t) and not (only_seen and hidden(t)) then
      local to_x, to_y = middle(t)
      local across, down = to_x - x, to_y - y
      local d = across * across + down * down
      if d < distance then best, distance = t, d end
    end
  end
  return best, app.maths.root(distance)
end
return { WIDTH = WIDTH, HEIGHT = HEIGHT, circle = circle, half = half, middle = middle, hidden = hidden, seen = seen,
  any_body = any_body, nearest = nearest }
end
