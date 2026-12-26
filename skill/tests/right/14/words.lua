-- Flags on a ship. `raise "red blue"` hoists one after another, a second apart.
local COLORS = { red = true, blue = true, white = true, yellow = true, black = true }
local function colors(text)
  for at, word in text:gmatch("()(%S+)") do
    if not COLORS[word] then
      return "There is no flag `" .. word .. "`. There are red, blue, white, yellow and black.", at, at + #word - 1
    end
  end
end

return { name = "flags", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()
  kept.flags = {}                                                    -- { who, color }, in the order in which they went up
  app.word { name = "raise", help = "Hoists one flag after another, a second apart.", example = 'raise "red blue"',
    takes = { { "colors", "text", check = colors } }, takes_time = true,
    run = function(me, text)
      local first = true
      for color in text:gmatch("%S+") do
        if not first then app.wait(app.time(1, "s")) end
        first = false
        table.insert(kept.flags, { who = me, color = color })
      end
    end }
  local function take_down(thing)
    for i = #kept.flags, 1, -1 do if kept.flags[i].who == thing then table.remove(kept.flags, i) end end
  end
  app.on("anew", take_down)
  app.on("gone", take_down)
  app.offers { name = "flags", run = function()
    local all = {}
    for i, f in ipairs(kept.flags) do all[i] = f.color end
    return all
  end }
end }
