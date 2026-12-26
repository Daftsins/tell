-- The keyboard, for every app whose programs ask for keys: the word `key`. Whoever runs Tell says what happens to a key
-- with the events `down` and `up`; its name is one of these, or the letter, digit or sign on it.
local KEYS = { "left", "right", "up", "down", "space", "enter", "escape", "tab", "shift", "backspace" }

return { name = "keys", kit = 3, goes_on = true, setup = function(app)
  local held, tapped = {}, {}                                        -- tapped: since the last step, however short
  local function which() return { { "which", "name", choices = KEYS, signs = true } } end
  app.event { name = "down", takes = which(), run = function(name) held[name], tapped[name] = true, true end }
  app.event { name = "up", takes = which(), run = function(name) held[name] = nil end }
  app.on("after step", function() tapped = {} end)

  app.word { name = "key", help = "Is this key held down? With `when` it counts once for each press.",
    example = "when key space", takes = which(), gives = "yes or no", changes = "always",
    run = function(_, name) return held[name] == true or tapped[name] == true end }
end }
