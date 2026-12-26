-- The window's words: Tell's library, and the words for small games. The window has no sound yet, and a word that does
-- nothing is worse than none, so `sound` isn't here.
-- The window is another process, so it gets lines (player.lua). Besides what is printed and asked:
--   uses keys, uses mouse   as a program begins, or takes over: does it ask for them?
-- and the offer `lines` is the picture, all of it each time (colors go from 0 to 1, X and Y are the middle):
--   back R G B, thing SHAPE X Y WIDTH HEIGHT R G B TEXT, show TEXT
--   say X Y TEXT            `- -` for X Y: the program itself says it
return { name = "window", kit = 3, goes_on = true, uses = { "games" }, without = { "sound" }, setup = function(app)
  app.hint { names = "sound play", says = "Tell's window makes no sounds." }

  app.tells { name = "uses", takes = { { "what", "name", choices = { "keys", "mouse" } } } }
  local function uses()
    if app.uses("key") then app.tell("uses", "keys") end
    if app.uses("mouse") or app.uses("clicked") then app.tell("uses", "mouse") end
  end
  app.on("start", uses)
  app.on("replaced", uses)                                           -- all of it: it may ask for less than the last one

  -- finer than any screen shows
  local function place(n) return ("%.7g"):format(n) end
  local function shade(n) return ("%.3g"):format(n) end
  app.offers { name = "lines", run = function()
    local p = app.look("picture")
    local r = { { "back", shade(p.back[1]), shade(p.back[2]), shade(p.back[3]) } }
    for _, t in ipairs(p.things) do
      r[#r + 1] = { "thing", t.shape, place(t.x), place(t.y), place(t.width), place(t.height), shade(t.color[1]),
        shade(t.color[2]), shade(t.color[3]), t.text }
    end
    for _, text in ipairs(p.shows) do r[#r + 1] = { "show", text } end
    for _, s in ipairs(p.says) do
      r[#r + 1] = { "say", s.x and place(s.x) or "-", s.y and place(s.y) or "-", s.text } end
    return r
  end }
  -- what is written on a thing is seen as much as what `show` shows: { who, text } for each that is there
  app.offers { name = "texts", run = function()
    local on, r = {}, {}
    for _, t in ipairs(app.look("picture").things) do on[t.who] = t.text end
    for i, t in ipairs(app.things()) do r[i] = { who = t, text = on[t] or "" } end
    return r
  end }
end }
