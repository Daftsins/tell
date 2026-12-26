-- A tiny app for tests/shell.sh: one word, one event, and the lines the view beside it draws.
return { name = "blank", kit = 3, uses = { "library" }, setup = function(app)
  local pressed, last = false, "nothing yet"
  app.setting { name = "label", kind = "text", start = "press me", whole = true, help = "What stands on the button." }
  app.event { name = "press", run = function() pressed = true end }
  app.on("after step", function() pressed = false end)
  app.word { name = "pressed", help = "Was the button pressed?", example = "when pressed", gives = "yes or no",
    changes = "always", run = function() return pressed end }
  local function loud(text)                                          -- so there is a letter that can be wrong
    local at = text:find("!", 1, true)
    if at then return "Not so loud.", at, at end
  end
  app.word { name = "say", help = "Shows a text above the button.", example = 'say "hello"',
    takes = { { "text", "text", check = loud } },
    run = function(_, text) last = text end }
  app.offers { name = "lines", run = function()
    local program = app.program()
    return { { "text", last }, { "button", program and program.label or "" } }
  end }
end }
