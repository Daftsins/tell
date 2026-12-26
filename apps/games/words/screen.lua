-- What the screen shows, and what is heard. The offer `picture` is all of it as data, so whoever draws it needs nothing
-- else: back (a color), things, shows and says. A color is red, green and blue, each from 0 to 1.
--   things: { who, shape, x, y (its middle), width, height, color, text }, those further up first
--   shows: the texts of `show`, one below the other
--   says: { who, text, x, y }. Without x and y the program itself says it
-- `who` is the thing itself: one that moves stays the same one from picture to picture. The offer `shows` is that part
-- alone.
return function(app, places, colors)
app.setting { name = "background", kind = "color", start = colors.black, whole = true,
  help = "The color of the whole screen." }
local SAID = app.time(2, "s")                                        -- how long a text of `say` stays, without a time

local kept = app.memory()                                            -- said: thing -> { text, till }, a moment
app.on("start", function() kept.shows, kept.said = {}, setmetatable({}, { __mode = "k" }) end)
local function forget(which)                                         -- the shows of these things
  local left = {}
  for _, s in ipairs(kept.shows) do if not which(s.who) then left[#left + 1] = s end end
  kept.shows = left
end
app.on("after step", function() forget(app.gone) end)
app.on("anew", function(thing)                                       -- its lines say all of it again
  forget(function(who) return who == thing end)
  kept.said[thing] = nil
end)

app.word { name = "show", help = "Writes at the top left of the screen, and stays up to date.",
  example = 'show "score {score}"', takes = { { "text", "live" } },
  run = function(me, text) table.insert(kept.shows, { who = me, text = text }) end }
app.tells { name = "say", takes = { { "who", "thing" }, { "text", "text" } } }
app.word { name = "say", help = "A text beside the thing. With a time, the next line waits that long.",
  example = 'say "hello"', any_order = true, takes_time = true,
  takes = { { "what", "text number" }, { "long", "time", maybe = true } },
  hints = { more = 'To put a value in it: say "score {score}"' },
  run = function(me, what, long)
    local text = app.text(what)
    kept.said[me] = { text = text, till = app.later(app.moment(), long or SAID) }
    app.tell("say", me, text)
    if long then app.wait(long) end
  end }
app.tells { name = "sound", takes = { { "name", "text" }, { "at", "number" }, { "who", "text" } } }      -- at: seconds
app.word { name = "sound", help = "Plays a sound, right now.", example = 'sound "coin"', takes = { { "name", "text" } },
  run = function(me, name) app.tell("sound", name, app.seconds(app.moment()), app.text(me)) end }
app.word { name = "restart", help = "Begins the whole program again.", example = "restart", takes_time = true,
  gives = "never",
  run = function() app.again(); app.frame() end }

app.word { name = "screen", help = "How big the screen is.", example = "x = screen.width / 2", gives = "parts",
  parts = { width = "number", height = "number" },
  run = function() return { width = places.WIDTH, height = places.HEIGHT } end }
local FROM_EDGE = 40                                                 -- so all of a thing of the usual size is seen
app.word { name = "anywhere", help = "A place on the screen by chance.", example = "make coin anywhere",
  gives = "spot",
  run = function()
    return { name = "anywhere", sort = "spot", x = app.maths.chance(FROM_EDGE, places.WIDTH - FROM_EDGE),
      y = app.maths.chance(FROM_EDGE, places.HEIGHT - FROM_EDGE) }
  end }

-- ---------------------------------------------------------------- the picture
local function shown()
  local r = {}
  for _, s in ipairs(kept.shows or {}) do if not app.gone(s.who) then r[#r + 1] = app.peek(s.text) or "" end end
  return r
end
local function thing(t)
  local x, y = places.middle(t)
  return { who = t, shape = t.shape.name, x = x, y = y, width = t.width, height = t.height, color = t.color.rgb,
    text = app.peek(function() return app.text(t.text) end) or "" }
end
local function says(r, t)
  local s = kept.said[t]
  if not s or app.passed(s.till) or places.hidden(t) then return end
  local x, y
  if t ~= app.program() then x, y = places.middle(t) end
  r[#r + 1] = { who = t, text = s.text, x = x, y = y }
end
app.offers { name = "shows", run = shown }
app.offers { name = "picture", run = function()
  local program, r = app.program(), { things = {}, shows = {}, says = {} }
  r.back = program and program.background.rgb or colors.black.rgb
  if not program then return r end                                   -- it hasn't begun
  for _, t in ipairs(app.things()) do if places.seen(t) then r.things[#r.things + 1] = thing(t) end end
  r.shows = shown()
  says(r.says, program)
  for _, t in ipairs(app.things()) do says(r.says, t) end
  return r
end }
end
