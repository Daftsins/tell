-- The app `quiz`: it says whether an answer is right, counts the points, and has a unit for the rest between two
-- questions. The asking is the library's `ask`. Whoever runs it may send the event `colors`: a terminal shows them.
local GREEN, RED, PLAIN = "\27[32m", "\27[31m", "\27[0m"             -- ECMA-48, 8.3.117: "select graphic rendition"
local PAUSE = 0.8                                                    -- seconds. Set by feel, 2026-12-24

return { name = "quiz", kit = 1, uses = { "library" }, setup = function(app)
  local colors, answers = false, 0                                   -- answers: how many were looked at
  local function say(color, text) app.tell("print", colors and color .. text .. PLAIN or text) end
  local function bare(me, text) return app.call("trimmed", me, app.call("lower", me, text)) end

  app.event { name = "colors", lasts = true, takes = { { "shown", "yes or no" } },
    run = function(shown) colors = shown end }

  app.setting { name = "points", kind = "number", start = 0, whole = true, help = "How many answers were right." }
  app.unit { name = "pause", shown = "pauses", seconds = function() return PAUSE end }

  app.word { name = "right",
    help = "Looks at an answer and prints `Right!`, or `No, it's 7.` with what was wanted. Adds a point if it was "
      .. "right. Capitals and spaces around it don't matter.",
    example = 'right "a" "A"', takes = { { "answer", "text" }, { "wanted", "text" } }, gives = "yes or no",
    run = function(me, answer, wanted)
      local is, program = bare(me, answer) == bare(me, wanted), app.program()
      answers = answers + 1
      if is then program.points = program.points + 1 end
      say(is and GREEN or RED, is and "Right!" or "No, it's " .. wanted .. ".")
      return is
    end }
  app.word { name = "results", help = "Prints how many of the answers so far were right, like `3 of 5`.",
    example = "results",
    run = function() app.tell("print", app.text(app.program().points) .. " of " .. answers) end }
end }
