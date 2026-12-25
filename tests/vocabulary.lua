-- What apps bring, written down (vocabulary.lua): is each page the one that is made now, does each example work, and does everything
-- that programs count on still stand? The rules for that are proven on an app that is made up here.
local function nothing() end
-- An app with one of each. change(d) may do something to a description before it is said
local function made_up(change)
  return { name = "bells", kit = 1, setup = function(app)
    local function say(what, d) d = change and change(d.name, d) or d; if d ~= "gone" then app[what](d) end end
    for _, name in ipairs { "gold", "tin" } do say("value", { name = name, sort = "metal" }) end
    say("setting", { name = "loudness", kind = "number", start = 5, from = 0, to = 10, sound = "each side", help = "How loud it is." })
    say("setting", { name = "gap", kind = "time", start = app.time(1, "s"), help = "How long it waits." })
    say("unit", { name = "swing", shown = "swings", seconds = function() return 0.5 end })
    say("word", { name = "ring", help = "Lets a bell sound.", example = 'ring "C" 3', run = nothing,
      takes = { { "note", "text list" }, { "loud", "number", from = 0, to = 10, start = 5 }, { "long", "time", maybe = true } } })
    say("word", { name = "swap", help = "Puts one for the other.", example = "swap 1 2", takes = { { "old", "number" }, { "new", "number" } }, sound = "left over", run = nothing })
    say("word", { name = "warm", help = "Makes it warmer.", example = "x = warm 1", takes = { { "number", "number" } }, gives = "number", sound = "own part", made_of = "warm.h Warm", run = nothing })
    say("word", { name = "hang", help = "Hangs it up.", example = "hang gold", any_order = true, run = nothing,
      takes = { { "what", "metal" }, { "high", "number", above = 0, maybe = true }, { "way", "name", choices = { "left", "right" }, maybe = true } } })
    say("word", { name = "tower", help = "The tower it hangs in.", gives = "any", parts = { height = "number", age = "number" }, run = function() return { height = 9, age = 5 } end })
    say("word", { name = "weight", help = "How heavy it is.", gives = "number", run = function() return 3 end })
    say("word", { name = "round", help = "Rings them all, one after another.", opens = "round", run = nothing })
    say("word", { name = "faster", help = "A faster round.", under = "round", run = nothing })
  end }
end
-- The same app after a change to one thing: { what, its name, what changes in its description, what is told }
local function without(field) return function(d) d[field] = nil return d end end
local function with(field, v) return function(d) d[field] = v return d end end
local function take(i, field, v) return function(d) d.takes[i][field] = v return d end end
local function gone() return "gone" end
local BREAKS = {
  { "a word that is gone", "swap", gone, "word `swap` is gone" },
  { "a value that is gone", "tin", gone, "value `tin` is gone" },
  { "a setting that is gone", "gap", gone, "setting `gap` is gone" },
  { "a unit that is gone", "swing", gone, "unit `swing` is gone | unit `swings` is gone" },
  { "its other name", "swing", with("shown", nil), "unit `swings` is gone" },
  { "a value of another sort", "tin", with("sort", "alloy"), "value `tin` is of another kind" },
  { "a setting of another kind", "gap", function(d) d.kind, d.start = "number", 1 return d end, "setting `gap` is of another kind | setting `gap` begins with something else" },
  { "a kind it no longer takes", "ring", take(1, 2, "text"), "word `ring` takes no list as `note` any more" },
  { "another order", "swap", function(d) d.takes = { d.takes[2], d.takes[1] } return d end, "word `swap` takes `old` at another place | word `swap` takes `new` at another place" },
  { "a new one in between", "swap", function(d) table.insert(d.takes, 2, { "with", "text" }) return d end, "word `swap` takes `new` at another place | word `swap` must be given `with` now" },
  { "one value less", "swap", function(d) d.takes[2] = nil return d end, "word `swap` no longer takes `new`" },
  { "a higher from", "ring", take(2, "from", 1), "word `ring` takes less as `loud` than before (from)" },
  { "above where from was", "ring", function(d) d.takes[2].from, d.takes[2].above = nil, 0 return d end, "word `ring` takes less as `loud` than before (from)" },
  { "a lower to", "ring", take(2, "to", 9), "word `ring` takes less as `loud` than before (to)" },
  { "an end where there was none", "swap", take(1, "to", 100), "word `swap` takes less as `old` than before (to)" },
  { "only whole numbers", "swap", take(1, "whole", true), "word `swap` takes less as `old` than before (whole)" },
  { "less in a list", "ring", take(1, "of", "number"), "word `ring` takes less as `note` than before (of)" },
  { "one choice less", "hang", take(3, "choices", { "left" }), "word `hang` takes less as `way` than before (`right`)" },
  { "a setting that goes less far", "loudness", with("to", 9), "setting `loudness` takes less than before" },
  { "a new one that must be given", "ring", function(d) table.insert(d.takes, 1, { "how", "number" }) return d end,
    "word `ring` takes `note` at another place | word `ring` takes `loud` at another place | word `ring` takes `long` at another place | word `ring` must be given `how` now" },
  { "one more at the end that must be given", "swap", function(d) d.takes[3] = { "with", "text" } return d end, "word `swap` must be given `with` now" },
  { "one that could be left out", "hang", function(d) d.takes[2].maybe = nil return d end, "word `hang` must be given `high` now" },
  { "another start", "ring", take(2, "start", 6), "word `ring` begins with another `loud`" },
  { "another start of a setting", "loudness", with("start", 6), "setting `loudness` begins with something else" },
  { "one for the whole program", "loudness", with("whole", true), "setting `loudness` belongs to somebody else" },
  { "one order only", "hang", with("any_order", nil), "word `hang` takes its values in one order now" },
  { "another kind it gives", "weight", function(d) d.gives, d.run = "text", nothing return d end, "word `weight` gives another kind" },
  { "a part that is gone", "tower", with("parts", { height = "number" }), "word `tower` has no part `age` any more" },
  { "a part of another kind", "tower", with("parts", { height = "number", age = "text" }), "word `tower` has another kind of `age`" },
  { "no longer in a sound", "swap", with("sound", nil), "word `swap` isn't possible in a sound any more" },
  { "something else in a sound", "swap", with("sound", "least"), "word `swap` is something else in a sound" },
  { "a setting no longer in a sound", "loudness", with("sound", nil), "setting `loudness` isn't possible in a sound any more" },
  { "a setting on one side only", "loudness", with("sound", "left side"), "setting `loudness` is something else in a sound" },
  { "another C++ part", "warm", with("made_of", "warm.h Warmer"), "word `warm` is something else in a sound" },
  { "no C++ part any more", "warm", function(d) d.sound, d.made_of = nil, nil return d end, "word `warm` isn't possible in a sound any more" },
  { "Tell's own in place of a C++ part", "warm", function(d) d.sound, d.made_of = "sine", nil return d end, "word `warm` is something else in a sound" },
  { "no lines under it", "round", function(d) d.opens = nil return d end, "word `faster` goes under other lines | word `round` opens no such lines any more" },
}
local FINE = {                                                       -- what may change: { what, name, what changes }
  { "a kind more", "swap", take(1, 2, "number text") },
  { "a lower from", "ring", take(2, "from", -5) },
  { "a higher to", "ring", take(2, "to", 11) },
  { "no end any more", "ring", function(d) d.takes[2].from, d.takes[2].to = nil, nil return d end },
  { "from where above was", "hang", function(d) d.takes[2].from, d.takes[2].above = 0, nil return d end },
  { "one choice more", "hang", take(3, "choices", { "left", "right", "up" }) },
  { "a new one at the end that may be left out", "swap", function(d) d.takes[3] = { "with", "text", maybe = true } return d end },
  { "one that may be left out now", "swap", take(2, "maybe", true) },
  { "a part more", "tower", with("parts", { height = "number", age = "number", bells = "number" }) },
  { "any order", "ring", with("any_order", true) },
  { "in a sound too", "weight", with("sound", "hiss") },
  { "a setting in a sound too", "gap", with("sound", "left side") },
  { "a setting that goes further", "loudness", with("to", 11) },
}
local SAME = { { "other help", "ring", with("help", "Rings.") }, { "another example", "ring", with("example", 'ring "D"') }, { "other hints", "ring", with("hints", { more = "Only one bell." }) } }

local function opened(H, change)                                     -- the facts about the made-up app with that change
  local T = H.module("runtime")()
  H.module("kit").open(T, function() return made_up(change) end)("bells")
  return H.module("kit/list").facts(T, "bells")
end
local function rules(H)
  local broken = H.module("kit/changes")
  local before = opened(H)
  local function after(c)
    return opened(H, function(name, d)
      if c[2] == "round" and name == "faster" then d.under = nil return d end      -- or there is nothing it could stand under
      if name ~= c[2] then return d end
      return c[3](d)
    end)
  end
  for _, c in ipairs(BREAKS) do
    H.try("vocabulary: " .. c[1], function()
      local told = table.concat(broken(before, after(c)), " | ")
      H.check("vocabulary: " .. c[1], told == c[4], ("tells `%s` and should tell `%s`"):format(told, c[4]))
    end)
  end
  for _, c in ipairs(FINE) do
    H.try("vocabulary, fine: " .. c[1], function()
      local now = after(c)
      local told = table.concat(broken(before, now), " | ")
      H.check("vocabulary, fine: " .. c[1], told == "" and now ~= before, told .. (now == before and "the list doesn't show it" or ""))
    end)
  end
  for _, c in ipairs(SAME) do H.try("vocabulary, not in the list: " .. c[1], function() H.check("vocabulary, not in the list: " .. c[1], after(c) == before, "it is") end) end
  H.check("vocabulary: a new word breaks nothing", #broken(before:gsub("word swap[^\n]*\n", ""), before) == 0, "it does")
  local less = broken("uses other\nword a\n", "uses other\nwithout a\nword a\n")
  H.check("vocabulary: a word that is left out", table.concat(less, " | ") == "word `a` is gone", table.concat(less, " | "))
  H.check("vocabulary: an app that isn't used any more", table.concat(broken("uses other\n", ""), " | ") == "uses `other` is gone", "it isn't told")
end

local ALONE = "A word that gives something is a value, and a value can't stand alone on a line."
local function pages(H)                                              -- does a page say so, if a word of the app gives something?
  local function page(gone)
    local T = H.module("runtime")()
    H.module("kit").open(T, function() return made_up(function(name, d) return gone[name] and "gone" or d end) end)("bells")
    return H.module("kit/page")(T)("bells"), T.vocabulary
  end
  local text, V = page {}
  local _, times = text:gsub("It is also possible in a sound%.", "")
  H.check("a page: what is possible in a sound", times == 3, times .. " times and not 3")
  H.check("a page: a word made of C++", text:find("It is also possible in a sound. There the C++ part `warm.h Warm` works it out.", 1, true) ~= nil, "it doesn't say so")
  H.check("a page: a value can't stand alone", text:find("\n# Words\n\n" .. ALONE, 1, true) ~= nil, "it doesn't say so")
  H.check("a page without such a word", not page({ tower = true, weight = true, warm = true }):find(ALONE, 1, true), "it says so for nothing")
  local ok, _, told = H.compiler.compile("weight", V)
  H.check("a value alone on a line", not ok and told == "`weight` is a value. Use it somewhere, like: `x = weight`", told)
end

-- ---------------------------------------------------------------- every app there is
-- the example of a word as a whole program: { around, [word] = around } from the tests.lua of its app. HERE is where the example goes
local function program(H, around, w, example)
  local line, first = example, example:match("^%S+")
  if w.value and not w.by_name and first == w.name then line = "x = " .. example end
  if H.compiler.language[first] and H.compiler.language[first].opens then line = line .. "\n  wait 1s" end
  local text = around[w.name] or around.around or "HERE"
  local indent = text:match("([ ]*)HERE")
  return (text:gsub("HERE", function() return (line:gsub("\n", "\n" .. indent)) end))
end
local function changed(old, new)                                     -- the lines that are only in one of them
  local r, had = {}, {}
  for l in old:gmatch("[^\n]+") do had[l] = true end
  for l in new:gmatch("[^\n]+") do if had[l] then had[l] = nil else r[#r + 1] = "+ " .. l end end
  for l in pairs(had) do r[#r + 1] = "- " .. l end
  table.sort(r)
  return table.concat(r, "\n  ")
end
local function app_as_written(H, app)
  local T = H.runtime(app)
  local V, folder = T.vocabulary, "apps/" .. app .. "/"
  H.check(folder .. "REFERENCE.md is what is made now", H.expected(folder .. "REFERENCE.md") == H.module("kit/page")(T)(app), "make it again: lua vocabulary.lua page " .. app)
  local old, list = H.expected(folder .. "vocabulary.txt") or "", H.module("kit/list").facts(T, app)
  local broken = H.module("kit/changes")(old, list)
  H.check(folder .. "vocabulary.txt: all that programs count on is there", #broken == 0, table.concat(broken, "\n  "))
  H.check(folder .. "vocabulary.txt has all there is", #broken > 0 or old == list, "it isn't in the list yet: lua vocabulary.lua release " .. app .. "\n  " .. changed(old, list))
  local around, names = H.module(folder .. "tests").examples or {}, {}
  for name, w in pairs(V.words) do if w.app == app then names[#names + 1] = name end end
  table.sort(names)
  for _, name in ipairs(names) do
    local w = V.words[name]
    local examples = w.says.example or {}
    if type(examples) == "string" then examples = { examples } end
    H.check(("%s: `%s` has an example"):format(app, name), #examples > 0, "it has none")
    for _, e in ipairs(examples) do
      local source = program(H, around, w, e)
      local ok, line, text = H.compiler.compile(source, V)
      H.check(("%s: the example `%s`"):format(app, e), ok, ("line %s: %s\n%s"):format(tostring(line), tostring(text), source))
    end
  end
end
return { main = function(H)
  rules(H)
  pages(H)
  for _, app in ipairs(H.apps()) do H.try("vocabulary: " .. app, function() app_as_written(H, app) end) end
  local colors = H.module("kit/list").colors(H.runtime("window"))
  for _, l in ipairs { "tell when", "app print", "app move", "app key", "value red", "value circle", "setting size", "app random" } do
    H.check("a color for `" .. l .. "`", ("\n" .. colors):find("\n" .. l .. "\n", 1, true) ~= nil, "it isn't there") end
  H.check("no color for a word that is left out", not colors:find("\napp sound\n", 1, true), "`sound` has one")
end }
