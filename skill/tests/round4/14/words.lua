-- Flags on a ship: `raise "red blue white"` hoists one after another, a second apart.
-- A host sees those that hang there with `run:look("flags")`, like { "red", "blue" }, in the order they went up.

local COLORS = { red = true, blue = true, white = true, yellow = true, black = true }

-- Tell asks this before the program begins, and for a text that is only known later, before `raise` does anything
local function check(text)
  for at, color in text:gmatch("()(%S+)") do
    if not COLORS[color] then
      return "There is no flag `" .. color .. "`. There are `red`, `blue`, `white`, `yellow` and `black`, with spaces between.",
        at, at + #color - 1
    end
  end
end

return { name = "flags", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()                        -- as it was again, if a new program isn't taken
  kept.flags = {}                                  -- each with its color, and who hoisted it
  app.on("start", function() kept.flags = {} end)

  app.word { name = "raise", help = "Hoists flags one after another, a second apart.",
    example = 'raise "red blue white"', takes_time = true,
    takes = { { "colors", "text", check = check } },
    run = function(me, colors)
      local at
      for color in colors:gmatch("%S+") do
        if at then
          at = app.later(at, app.time(1, "s"))
          app.wait_until(at)
        else
          at = app.moment()
        end
        table.insert(kept.flags, { who = me, color = color })
      end
    end }

  -- Lines that begin anew hoist their flags again, and those of a thing that is gone come down
  local function take_down(thing)
    for i = #kept.flags, 1, -1 do
      if kept.flags[i].who == thing then table.remove(kept.flags, i) end
    end
  end
  app.on("anew", take_down)
  app.on("gone", take_down)

  app.offers { name = "flags", run = function()
    local colors = {}
    for i, flag in ipairs(kept.flags) do colors[i] = flag.color end
    return colors
  end }
end }
