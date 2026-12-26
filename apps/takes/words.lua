-- Lines and buttons, for small tools: each thing in a program is a button, and `show` writes above them.
-- Whoever draws it reads the offer `lines`, all of it each time, from the top down:
--   line TEXT
--   button N on|off TEXT     off: it is gray, and pressing it does nothing. N stays the same as long as the button
--                            lives
-- and sends the event `press N`.
return { name = "takes", kit = 3, goes_on = true, uses = { "library" }, without = { "print", "ask" },
  setup = function(app)
  local kept, pressed = app.memory(), {}                             -- pressed: thing -> yes, since the last step
  kept.shows, kept.last, kept.numbers = {}, 0, setmetatable({}, { __mode = "k" })      -- numbers: thing -> its N
  app.on("new", function(new)
    if new ~= app.program() then kept.last = kept.last + 1; kept.numbers[new] = kept.last end
  end)
  app.on("anew", function(thing)                                     -- its lines say what they show again
    for i = #kept.shows, 1, -1 do if kept.shows[i].who == thing then table.remove(kept.shows, i) end end
  end)
  app.on("after step", function() pressed = {} end)

  app.setting { name = "label", kind = "text", start = "",
    help = "What stands on the button. Without one it is its name." }
  app.setting { name = "off", kind = "yes or no", start = false,
    help = "With `yes` it is gray, and pressing it does nothing." }

  app.event { name = "press", takes = { { "button", "number", from = 1, whole = true } }, run = function(n)
    for _, t in ipairs(app.things()) do if kept.numbers[t] == n and not t.off then pressed[t] = true end end
  end }
  app.word { name = "pressed", help = "Was this button pressed? At the left edge: was any?", example = "when pressed",
    gives = "yes or no", changes = "always",
    hints = { more = "`when pressed` stands with the lines of the button." },
    run = function(me)
      if me == app.program() then return next(pressed) ~= nil end
      return pressed[me] == true
    end }
  app.word { name = "show", help = "Writes a line above the buttons, and stays up to date.",
    example = 'show "take {take}"', takes = { { "text", "live" } },
    run = function(me, text) kept.shows[#kept.shows + 1] = { who = me, text = text } end }

  app.hint { names = "print write_line say", says = 'Write `show`, like: `show "hello"`' }
  app.hint { names = "ask", says = "There is no box to type in here. Buttons are what can be pressed." }
  app.hint { names = "click clicked", says = "Write `pressed`, like: `when pressed`" }
  app.hint { names = "text title name", says = 'Write `label`, like: `label = "next take"`', given = true }
  app.hint { names = "disabled enabled", says = "To make it gray: `off = yes`", given = true }

  app.offers { name = "lines", run = function()
    local r = {}
    for _, s in ipairs(kept.shows) do if not app.gone(s.who) then r[#r + 1] = { "line", app.peek(s.text) or "" } end end
    for _, t in ipairs(app.things()) do
      r[#r + 1] = { "button", kept.numbers[t], t.off and "off" or "on", t.label ~= "" and t.label or app.text(t) }
    end
    return r
  end }
end }
