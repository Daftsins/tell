-- Flags on a ship. `raise "red blue"` hoists them, and a host sees with `run:look("flags")` which hang there
local COLORS = { red = true, blue = true, white = true, yellow = true, black = true }

-- Nothing if all is right, else what is wrong, and the first and the last letter of that word
local function check(text)
  for at, color in text:gmatch("()(%S+)") do
    if not COLORS[color] then
      return "There is no flag `" .. color .. "`. There are red, blue, white, yellow and black.",
        at, at + #color - 1
    end
  end
end

return { name = "flags", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()
  kept.flags = {}                                    -- { who = the thing that hoisted it, color = a text }

  app.word { name = "raise", help = "Hoists one flag after another, a second apart.",
    example = 'raise "red blue white"', takes_time = true,
    takes = { { "colors", "text", check = check } },
    run = function(me, colors)
      local is_first = true
      for color in colors:gmatch("%S+") do
        if not is_first then app.wait(app.time(1, "s")) end
        is_first = false
        table.insert(kept.flags, { who = me, color = color })
      end
    end }

  -- When the lines of a thing begin anew they hoist their flags again, so the old ones come down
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
