-- The app `chimes`: small bells that ring one after another, from a text like `c e . g`. It shows how an app looks at a
-- text before the program begins and says which letter is wrong (`check`), and where a text stands (`app.place`), so
-- whoever runs it may light up each letter as it rings.
local BETWEEN = 0.25                                                 -- seconds from bell to bell: chosen 2026-12-25
local BELLS = { c = true, d = true, e = true, f = true, g = true, a = true, b = true }
local REST = "."
local NO_BELL = "There is no bell `%s`. There are c, d, e, f, g, a and b."

-- fn(bell, its first letter, its last) for each one, until fn gives something
local function each_bell(text, fn)
  for from, bell, after in text:gmatch("()(%S+)()") do
    local wrong = fn(bell, from, after - 1)
    if wrong then return wrong, from, after - 1 end
  end
end
local function check(text)
  return each_bell(text, function(bell) return bell ~= REST and not BELLS[bell] and NO_BELL:format(bell) or nil end)
end
local function percent(app, much) return app.text(much * 100) .. "%" end

return { name = "chimes", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()                                          -- tone: the one that was said last
  local function say(text) app.tell("print", text) end

  -- For a host that shows the program: this bell rings now. line, from, to: where it stands, if it was typed right
  -- there. A line of a program that this one uses isn't shown, so then they are missing
  app.tells { name = "rings", takes = { { "bell", "text" }, { "line", "number", maybe = true },
    { "from", "number", maybe = true }, { "to", "number", maybe = true } } }

  app.setting { name = "tone", kind = "number text", start = "soft", whole = true,
    help = "How the bells sound: a word for it, or how high they are as a number." }

  app.word { name = "chime",
    help = "Rings small bells, one after another. They are `c d e f g a b`, and `.` is a rest. "
      .. "Put a space between two.",
    example = 'chime "c e . g"', takes = { { "bells", "text", check = check } }, takes_time = true,
    run = function(_, bells)
      local place, now = app.place("bells"), app.program().tone
      if place and place.file then place = nil end
      if not app.same(now, kept.tone or "soft") then say("tone: " .. app.what(now)) end
      kept.tone = now
      each_bell(bells, function(bell, from, to)
        if bell ~= REST then
          local first = place and place.from
          say("ding " .. bell)
          app.tell("rings", bell, place and place.line, first and first + from - 1, first and first + to - 1)
        end
        app.wait(app.time(BETWEEN, "s"))
      end)
    end }

  app.word { name = "reverb", help = "How much all bells echo.", example = "reverb 60%",
    takes = { { "much", "number", from = 0, to = 1 } },
    run = function(_, much) say("reverb " .. percent(app, much)) end }
  app.word { name = "send", help = "Sends some of the sound to a thing of yours, or to `reverb`.",
    example = { "send reverb 20%", "send hall 20%" },
    takes = { { "where", "thing name", choices = { "reverb" } }, { "much", "number", from = 0, to = 1 } },
    run = function(_, where, much)
      local thing = app.kind(where) == "thing"
      say(("%s to %s%s"):format(percent(app, much), thing and "your thing " or "the ", app.text(where)))
    end }
end }
