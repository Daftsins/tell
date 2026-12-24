-- The mouse. Whoever runs Tell says where it is and what its button does: the events `mouse`, `click` and `free`.
return function(app, places)
-- down: the button is held. click: where it went down since the last step, or nothing. The mouse may be elsewhere by
-- the time somebody asks
local mouse = { x = places.WIDTH / 2, y = places.HEIGHT / 2, down = false, click = nil }
local SPOT = { { "x", "number" }, { "y", "number" } }
app.event { name = "mouse", takes = SPOT, lasts = true, run = function(x, y) mouse.x, mouse.y = x, y end }
app.event { name = "click", takes = SPOT,                            -- the button goes down there
  run = function(x, y) mouse.x, mouse.y, mouse.click, mouse.down = x, y, { x = x, y = y }, true end }
app.event { name = "free", run = function() mouse.down = false end }      -- it is let go
app.on("after step", function() mouse.click = nil end)

local function under_click(b)
  local x, y = places.middle(b)
  return math.abs(mouse.click.x - x) <= b.width / 2 and math.abs(mouse.click.y - y) <= b.height / 2
end
app.word { name = "mouse", help = "Where the mouse is, and whether its button is held.", example = "move mouse 3",
  gives = "spot", parts = { x = "number", y = "number", down = "yes or no" }, changes = "always",
  run = function()
    -- a short click counts too
    return { name = "mouse", sort = "spot", x = mouse.x, y = mouse.y, down = mouse.down or mouse.click ~= nil }
  end }
app.word { name = "clicked", help = "Was this thing clicked? At the left edge: was anything?",
  example = "when clicked", gives = "yes or no", changes = "always",
  hints = { more = "`when clicked` stands with the lines of the thing that is clicked." },
  run = function(me)
    if not mouse.click or me == app.program() then return mouse.click ~= nil end
    if places.hidden(me) then return false end
    return places.any_body(me, under_click)
  end }
end
