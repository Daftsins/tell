-- Tests about other things: touching and seeing them, and how far they are.
return function(app, places)
local circle, middle, hidden, any_body = places.circle, places.middle, places.hidden, places.any_body
local nearest, outer, items, gone = places.nearest, app.outer, app.items, app.gone
app.value { name = "edge" }                                          -- of the screen, for `touches`

local function within(a, b)                                          -- is a part of b, or of a part of it
  local up = outer(a)
  while up do
    if up == b then return true end
    up = outer(up)
  end
  return false
end
-- `middle` for both, but each size is asked only once: this runs for every pair
local function boxes(a, b)
  local a_half, b_half = a.width / 2, b.width / 2
  local across = a.x - b.x + (a.shape == circle and 0 or a_half) - (b.shape == circle and 0 or b_half)
  if math.abs(across) >= a_half + b_half then return false end
  a_half, b_half = a.height / 2, b.height / 2
  local down = a.y - b.y + (a.shape == circle and 0 or a_half) - (b.shape == circle and 0 or b_half)
  return math.abs(down) < a_half + b_half
end
local function touches_one_of(a, other) return any_body(other, boxes, a) end
local function at_edge(b)
  local x, y = middle(b)
  local w, h = b.width / 2, b.height / 2
  return x < w or x > places.WIDTH - w or y < h or y > places.HEIGHT - h
end
app.word { name = "touches",
  help = "Does it touch such a thing, or the edge of the screen? `it` is the one it touches.",
  example = "when touches player", finds = true, changes = "always",
  takes = { { "what", "thing list name", of = "thing", choices = { "edge" } } },
  run = function(me, what)
    if what == "edge" then return any_body(me, at_edge) and not hidden(me) end
    for _, t in ipairs(items(what)) do
      -- most don't, so that is asked first. A thing and its own part always touch, and that doesn't count
      if t ~= me and any_body(me, touches_one_of, t)
        and not (gone(t) or hidden(t) or hidden(me) or within(me, t) or within(t, me)) then return t end
    end
    return false
  end }

app.word { name = "sees",
  help = "Is such a thing near, within 200 or as far as the line says? `it` is the nearest one.",
  example = "while sees player", any_order = true, finds = true, changes = "always",
  takes = { { "what", "thing" }, { "far", "number", start = 200 } },
  run = function(me, what, far)
    if hidden(me) then return false end
    local t, distance = nearest(me, what, true)
    return t ~= nil and distance <= far and t
  end }

local NOWHERE = 1e9                                                  -- further than any place: there is none
local function those() return { "what", "thing spot list", of = "thing spot" } end
app.word { name = "distance", help = "How far it is to the nearest of these, from middle to middle.",
  example = "if distance player < 50", takes = { those() }, gives = "number", changes = "always",
  run = function(me, what)
    local t, distance = nearest(me, what)
    return t and distance or NOWHERE
  end }
app.word { name = "nearest", help = "The nearest of these, or nothing if there is none.",
  example = "move (nearest coin)", takes = { those() }, gives = "thing spot nothing", changes = "always",
  run = function(me, what) return (nearest(me, what, true)) or app.nothing end }
end
