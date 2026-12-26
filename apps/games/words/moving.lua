-- Moving: at once, or bit by bit over some time.
return function(app, places)
local WAYS = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
for name, way in pairs(WAYS) do app.value { name = name, sort = "direction", holds = { x = way[1], y = way[2] } } end

-- pixels, where the line doesn't say how many
local STEP, TOWARDS, GLIDE = 4, 3, 100                               -- in a direction, towards a thing, over some time
local kind, nothing = app.kind, app.nothing
local function by(way, amount) return way.x * amount, way.y * amount end
local function towards(me, there, amount, long)                      -- never past it
  local to, distance = places.nearest(me, there)
  if not to or distance == 0 then return nil end                     -- there is none, or it is there
  local x, y = places.middle(me)
  local to_x, to_y = places.middle(to)
  local step = math.min(distance, amount or long and distance or TOWARDS)
  return (to_x - x) / distance * step, (to_y - y) / distance * step
end
app.word { name = "move",
  help = "Moves in a direction, or towards a thing. With a time after it, it takes that long.",
  example = { "move left 5", "move player" }, any_order = true, takes_time = true, sets = { "x", "y" },
  -- `move (nearest coin) 3`, and there is no coin any more
  takes = { { "where", "direction thing spot nothing" }, { "amount", "number", maybe = true },
    { "long", "time", maybe = true } },
  advice = { { typed = "to NUMBER", says = "To put it somewhere: `x = 100` and `y = 200`. "
    .. "To move there bit by bit, make a thing there and `move` to it." } },
  run = function(me, where, amount, long)
    if where == nothing then return end
    local x, y
    if kind(where) == "direction" then x, y = by(where, amount or long and GLIDE or STEP)
    else x, y = towards(me, where, amount, long) end
    if not x then return end
    if not long then me.x, me.y = me.x + x, me.y + y return end
    local done = 0
    app.during(long, function(k) me.x, me.y = me.x + x * (k - done), me.y + y * (k - done); done = k end)
  end }

local kept = app.memory()
-- thing -> its last jump: `goes_on`, and how far `up` it is
kept.jumps = setmetatable({}, { __mode = "k" })
app.on("anew", function(thing)                                       -- nobody ends it now, so it lands where it began
  local jump = kept.jumps[thing]
  if jump and jump.goes_on() then thing.y = thing.y + jump.up end
  kept.jumps[thing] = nil
end)
app.word { name = "jump", help = "Goes up and comes down again.", example = { "jump 100", "jump 100 1s" },
  any_order = true, takes_time = true, sets = { "x", "y" },
  takes = { { "high", "number", start = 120 }, { "long", "time", start = app.time(0.6, "s") } },
  run = function(me, high, long)
    -- one that was stopped halfway isn't going on any more
    if kept.jumps[me] and kept.jumps[me].goes_on() then return end
    local jump = { goes_on = app.waiting(), up = 0 }
    kept.jumps[me] = jump
    app.during(long, function(k)
      local now = 4 * high * k * (1 - k)                             -- 0 at both ends, and `high` in the middle
      me.y = me.y - (now - jump.up)
      jump.up = now
    end)
    kept.jumps[me] = nil
  end }
end
