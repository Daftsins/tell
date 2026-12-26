-- Flags on a ship: `raise "red blue white"` hoists them one after another.
local COLORS = { red = true, blue = true, white = true, yellow = true, black = true }

-- Tell asks this before the program begins, and for a text that is worked out, before `raise` gets it
local function check(text)
  for at, color in text:gmatch("()(%S+)") do
    if not COLORS[color] then
      return "There is no flag `" .. color .. "`. There are red, blue, white, yellow and black.", at, at + #color - 1
    end
  end
end

return { name = "flags", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()                        -- is as before if a new program isn't taken
  kept.flags = {}                                  -- each with its color and who hoisted it, in the order they went up

  app.word { name = "raise", example = 'raise "red blue white"',
    help = "Hoists flags, one each second. They are red, blue, white, yellow and black. Put a space between two.",
    takes = { { "colors", "text", check = check } }, takes_time = true,
    run = function(me, colors)
      local first = true
      for color in colors:gmatch("%S+") do
        if not first then app.wait(app.time(1, "s")) end
        first = false
        table.insert(kept.flags, { who = me, color = color })
      end
    end }

  -- Whose lines begin anew hoists its flags again, and who is gone has none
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
