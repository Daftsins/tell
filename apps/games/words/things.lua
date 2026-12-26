-- What every thing has and how it looks, and bringing things and taking them away. Gives what places.lua has, and the
-- colors by name.
return function(app)
-- red, green and blue, each from 0 to 1
local COLORS = { red = { 1, .25, .3 }, orange = { 1, .6, .2 }, yellow = { 1, .85, .25 }, green = { .3, .85, .45 },
  blue = { .3, .55, 1 }, purple = { .65, .4, 1 }, pink = { 1, .5, .75 }, white = { 1, 1, 1 }, gray = { .5, .5, .55 },
  black = { 0, 0, 0 }, brown = { .55, .35, .2 } }
local colors, shape = {}, {}
for name, rgb in pairs(COLORS) do colors[name] = app.value { name = name, sort = "color", holds = { rgb = rgb } } end
for _, name in ipairs { "square", "circle", "triangle" } do shape[name] = app.value { name = name, sort = "shape" } end
local places = app.file("words/places")(app, shape.circle)
local middle, half = places.middle, places.half

-- Until its lines say where, its middle is where it was made, or the middle of the screen.
local made_at = setmetatable({}, { __mode = "k" })
local SCREEN = { places.WIDTH / 2, places.HEIGHT / 2 }
app.setting { name = "x", kind = "number", follows = { "size", "width", "shape" }, moves_along = true,
  help = "How far to the right: its left edge, and of a circle its middle.",
  start = function(t) return (made_at[t] or SCREEN)[1] - half(t, "width") end }
app.setting { name = "y", kind = "number", follows = { "size", "height", "shape" }, moves_along = true,
  help = "How far down: its top edge, and of a circle its middle.",
  start = function(t) return (made_at[t] or SCREEN)[2] - half(t, "height") end }
app.setting { name = "size", kind = "number", start = 40, two = { "width", "height" },
  help = "How big it is, both ways." }
app.setting { name = "width", kind = "number", follows = { "size" }, start = function(t) return t.size end,
  help = "How wide it is, if that is another number than its size." }
app.setting { name = "height", kind = "number", follows = { "size" }, start = function(t) return t.size end,
  help = "How high it is, if that is another number than its size." }
app.setting { name = "color", kind = "color", start = colors.white, help = "The color it has." }
app.setting { name = "shape", kind = "shape", start = shape.square, help = "The shape it has." }
app.setting { name = "text", kind = "text", start = "", help = "What is written on it." }
app.setting { name = "hidden", kind = "yes or no", start = false,
  help = "Nobody sees it, and it touches nothing. Its parts are hidden with it." }

app.on("new", function(new, from)
  if app.outer(new) then new.x, new.y = from.x, from.y return end    -- a part begins with the same `x` and `y`
  -- the program itself stands nowhere: its `x` is the person's own value
  if from ~= nil and from ~= app.program() then made_at[new] = { middle(from) } end
end)

app.sort { name = "spot" }                                           -- a place on the screen that is no thing
app.word { name = "make", help = "Makes one more of a thing, where the thing that makes it is, or somewhere else.",
  example = "make coin", any_order = true, gives = "thing",
  takes = { { "what", "new thing" }, { "where", "spot", maybe = true } },
  hints = { more = "To say where, put lines under it, moved in: `x = 100` and `y = 200`" },
  run = function(me, what, where)
    local new = app.new(what, where or me)
    -- a place said in the `make` line counts more than one in its own lines
    if where then new.x, new.y = where.x - half(new, "width"), where.y - half(new, "height") end
    return new
  end }
app.word { name = "remove", help = "Takes a thing away: the one whose line it is, or the one that is named.",
  example = { "remove", "remove it" },
  takes = { { "what", "thing list", of = "thing", maybe = true, own = true } },
  run = function(me, what) for _, t in ipairs(app.items(what or me)) do app.remove(t) end end }
return places, colors
end
