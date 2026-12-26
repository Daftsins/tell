-- an app of kit 1 with events and tells of every name that the lines of player.lua have, or might get. For the sessions in this folder
local EVENTS = { "over", "remark", "marks", "changed", "replaced", "replace", "reload", "loaded", "mistake", "lost", "go", "go_on", "start", "start_over", "send",
  "again", "problem", "begins", "bug" }
local TELLS = { "over", "remark", "marks", "changed", "replaced", "replace", "loaded", "mistake", "lost", "go", "start" }
return { name = "names", kit = 1, uses = { "library" }, setup = function(app)
  local seen = "nothing"
  for _, name in ipairs(EVENTS) do
    app.event { name = name, takes = { { "one", "text", maybe = true }, { "two", "text", maybe = true } },
      run = function(one, two) seen = table.concat({ name, one or "-", two or "-" }, " ") end }
  end
  for _, name in ipairs(TELLS) do
    app.tells { name = name, takes = { { "one", "text" }, { "two", "text" } } }
    app.word { name = "tell_" .. name, help = "Tells it.", run = function() app.tell(name, "a b", "c d") end }
  end
  app.tells { name = "whole", takes = { { "who", "thing" } } }
  app.word { name = "tell_whole", help = "Tells a thing, which no line can hold.", run = function(me) app.tell("whole", me) end }
  app.word { name = "seen", help = "The last event.", gives = "text", changes = "always", run = function() return seen end }
  app.word { name = "anew", help = "Wants to begin again.", takes_time = true, run = function() app.again(); app.frame() end }
  app.offers { name = "lines", run = function() return { { "size", 5 }, { "seen", seen } } end }
end }
