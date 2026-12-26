-- a sound (compiler/sound/): what is refused, with its exact message, and what the made Lua gives, worked out by hand. The app here has its own names
-- for everything, so nothing in the compiler can go by the name of a word. 10 samples a second, so one sample is 100ms: easy to count.
local function nobody() end
local app = { name = "wires", kit = 2, setup = function(app)
  app.sort { name = "tub" }
  local function setting(name, role) app.setting { name = name, kind = "number", start = 0, whole = true, sound = role, help = "What comes and goes." } end
  setting("wire", "each side"); setting("west", "left side"); setting("east", "right side"); setting("height", nil)
  local function word(name, role, example, takes, gives, more)
    local d = { name = name, help = "A word for a wire.", example = example, takes = takes, gives = gives, sound = role, run = nobody }
    for k, v in pairs(more or {}) do d[k] = v end
    app.word(d)
  end
  local one, any = { { "number", "number" } }, "number time yes or no"
  word("tick", "turn", "every tick", nil, "time")
  word("dial", "control", "size = dial 0.5 0 1", { { "start", any }, { "from", any, maybe = true }, { "to", any, maybe = true } }, any)
  word("tub", "store", "keeps = tub 1s", { { "length", "time" } }, "tub")
  word("back", "past", "old = back keeps 300ms", { { "tub", "tub" }, { "time", "time" } }, "number")
  word("crackle", "hiss", "wire = crackle", nil, "number")
  word("creep", "share", "x += creep 100", one, "number")
  word("sinus", "sine", "x = sinus 90", one, "number")
  word("cosinus", "cosine", "x = cosinus 90", one, "number")
  word("radix", "square root", "x = radix 9", one, "number")
  word("bare", "without minus", "x = bare -5", one, "number")
  word("times", "logarithm", "x = times 8 2", { { "number", "number" }, { "base", "number" } }, "number")
  word("over", "left over", "x = over 7 3", { { "number", "number" }, { "by", "number" } }, "number")
  word("gentle", "softened", "x = gentle 3", one, "number")
  word("least_of", "least", "x = least_of (1, 2)", { { "list", "list" } }, "number time")
  word("most_of", "most", "x = most_of (1, 2)", { { "list", "list" } }, "number time")
  word("even", "whole", "x = even 2.7", { { "number", "number" }, { "digits", "number", maybe = true } }, "number")
  word("glowing", "own part", "x = glowing 3 1s", { { "number", "number" }, { "time", "time" } }, "number", { made_of = "glow.h Glow" })
  word("drip", "own part", "x = drip 3", one, "number", { made_of = "wet/drip.h plum::Drip" })
  word("write_down", nil, "write_down 5", one)
  word("answer", nil, "x = answer", nil, "number", { takes_time = true })
  app.value { name = "blue", sort = "paint" }
  app.unit { name = "turn", shown = "turns", seconds = function() return 1 end }
end }
local ME, RATE = "tests/sound", 10

-- { a row of compiler/sound/refused.lua, a program, the exact message }
local EVERY = "every tick\n  wire = wire\n"
local REFUSED = {
  { "wait", "every tick\n  wait 1s", "line 2: `wait` isn't possible in a sound. Its lines are done anew for each sample, so none of them can wait. For what was a while ago, write `back`, like: `old = back keeps 300ms`" },
  { "wait", EVERY .. "wait 1s", "line 3: `wait` isn't possible in a sound. Its lines are done anew for each sample, so none of them can wait. For what was a while ago, write `back`, like: `old = back keeps 300ms`" },
  { "wait", "every tick\n  - wait 1s", "line 2: `wait` isn't possible in a sound. Its lines are done anew for each sample, so none of them can wait. For what was a while ago, write `back`, like: `old = back keeps 300ms`" },
  { "wait", "teach nap\n  wait 1s\n" .. EVERY, "line 2: `wait` isn't possible in a sound. Its lines are done anew for each sample, so none of them can wait. For what was a while ago, write `back`, like: `old = back keeps 300ms`" },
  { "when", "x = 1\n" .. EVERY .. "when x > 1\n  x = 0", "line 4: `when` isn't possible in a sound. Its lines are done anew for each sample, so write `if` under `every tick`." },
  { "while", "x = 1\nevery tick\n  while x > 1\n    x = 0", "line 3: `while` isn't possible in a sound. Its lines are done anew for each sample, so write `if` under `every tick`." },
  { "each", "every tick\n  each (1, 2)\n    wire = 1", "line 2: `each` isn't possible in a sound: there are no lists in it. To do lines several times: `repeat 4`" },
  { "try", "every tick\n  try\n    wire = 1\n  else\n    wire = 0", "line 2: `try` isn't possible in a sound: nothing stops in it, and what can't be worked out is 0. Leave out `try` and its `else`." },
  { "tell", "teach hop\n  wire = 1\nevery tick\n  tell everyone hop", "line 4: `tell` isn't possible in a sound: there are no things in it. Teach a word at the left edge, and write its name on a line." },
  { "every", EVERY .. "every 2s\n  wire = 1", "line 3: `every 2s` isn't possible in a sound: only `every tick` is. To know how much time went by, count it: `passed += tick`" },
  { "second", EVERY .. "every tick\n  wire = 1", "line 3: There is an `every tick` already, on line 1. A sound has only one, so put these lines under that one." },
  { "thing", "box\n  lid = 1\n" .. EVERY, "line 1: `box` is a thing, and there are none in a sound. Its first values go to the left edge, and its other lines under `every tick`." },
  { "thing", "every tick\n  x = everyone", "line 2: `everyone` is a thing, and there are none in a sound. Its first values go to the left edge, and its other lines under `every tick`." },
  { "left edge", "x = 1\nif x > 0\n  x = 2\n" .. EVERY, "line 2: This line can't stand at the left edge of a sound. Only first values, like `x = 0`, and `teach` and `use` can. Put it under `every tick`." },
  { "left edge", "x = 1\nx += 2\n" .. EVERY, "line 2: This line can't stand at the left edge of a sound. Only first values, like `x = 0`, and `teach` and `use` can. Put it under `every tick`." },
  { "repeat while", "x = 1\nevery tick\n  repeat while x < 5\n    x += 1", "line 3: `repeat while` isn't possible in a sound: nobody knows how long it takes. Write how often at most, like `repeat 4`, and leave it with `stop`." },
  { "how often", "x = 3\nevery tick\n  repeat x\n    wire += 1", "line 3: In a sound `repeat` needs a number typed right behind it, like `repeat 4`, so it is always done in time. To end it sooner, write `stop` under an `if`." },
  { "how often", "every tick\n  repeat\n    stop", "line 2: In a sound `repeat` needs a number typed right behind it, like `repeat 4`, so it is always done in time. To end it sooner, write `stop` under an `if`." },
  { "itself", "teach down n\n  if n > 1\n    down (n - 1)\nevery tick\n  down 3", "line 3: `down` does itself, and in a sound no word can. To do lines several times: `repeat 4`" },
  { "itself", "teach ping n\n  if n > 1\n    pong n\nteach pong n\n  ping n\n" .. EVERY, "line 3: `ping` does itself, and in a sound no word can. To do lines several times: `repeat 4`" },
  { "in repeat", "every tick\n  repeat 3\n    wire = drip wire", "line 3: `drip` can't stand in a `repeat`: it remembers what came before, and each round would count as a sample." },
  { "in repeat", "teach more n\n  give drip n\nevery tick\n  repeat 1\n    if wire > 0\n      wire = more wire", "line 2: `drip` can't stand in a `repeat`: it remembers what came before, and each round would count as a sample." },
  { "text", 'every tick\n  x = "a"', "line 2: A text isn't possible in a sound: there are only numbers, times, and yes or no. For a note write `--` in front of it." },
  { "list", "bag = 1, 2\n" .. EVERY, "line 1: A list isn't possible in a sound: there are only numbers, times, and yes or no. To keep what comes in, write `tub`, like: `keeps = tub 1s`" },
  { "has", "x = 1\nevery tick\n  if x has 2\n    wire = 0", "line 3: `has` isn't possible in a sound: there are no lists in it. Compare with each one: `x is 1 or x is 2`" },
  { "part", "x = 1\nevery tick\n  wire = x.count", "line 3: `.count` isn't possible in a sound: a number, a time, and a yes or no have no parts. Give it a name of its own, like `x = 0`." },
  { "part", "x = 1\nevery tick\n  x.2 = 5", "line 3: `.2` isn't possible in a sound: a number, a time, and a yes or no have no parts. Give it a name of its own, like `x = 0`." },
  { "nothing", "bag = nothing\n" .. EVERY, "line 1: `nothing` isn't possible in a sound: there each name always has a value. Begin with 0, like `x = 0`." },
  { "me", "teach hop\n  x = me\nevery tick\n  hop", "line 2: `me` isn't possible in a sound: there are no things in it. Write only the name, without `me`." },
  { "unit", "x = 2turns\n" .. EVERY, "line 1: `2turn` isn't possible in a sound: there a time has `s` or `ms` behind it, like `300ms`." },
  { "word", "every tick\n  write_down 5", "line 2: `write_down` isn't possible in a sound. These words are: `back`, `bare`, `cosinus`, `crackle`, `creep`, `dial`, `drip`, `even`, `gentle`, `glowing`, `least_of`, `most_of`, `over`, `radix`, `sinus`, `tick`, `times`, `tub`." },
  { "word", "every tick\n  x = height", "line 2: `height` isn't possible in a sound. These words are: `back`, `bare`, `cosinus`, `crackle`, `creep`, `dial`, `drip`, `even`, `gentle`, `glowing`, `least_of`, `most_of`, `over`, `radix`, `sinus`, `tick`, `times`, `tub`." },
  { "word", "every tick\n  x = blue", "line 2: `blue` isn't possible in a sound. These words are: `back`, `bare`, `cosinus`, `crackle`, `creep`, `dial`, `drip`, `even`, `gentle`, `glowing`, `least_of`, `most_of`, `over`, `radix`, `sinus`, `tick`, `times`, `tub`." },
  { "person", "every tick\n  x = answer", "line 2: `answer` isn't possible in a sound: a sound can't wait for a person. For something to change while it plays, use a dial: `size = dial 0.5 0 1`" },
  { "wants", "every tick\n  x = radix 2s", "line 2: `radix` needs a number here, and this is a time. For example: `x = radix 9`" },
  { "wants", "every tick\n  x = glowing 3 5", "line 2: `glowing` needs a time here, and this is a number. For example: `x = glowing 3 1s`" },
  { "wants", "keeps = tub 1s\nevery tick\n  keeps += wire\n  x = back keeps 3", "line 4: `back` needs a time here, and this is a number. For example: `old = back keeps 300ms`" },
  { "wants", "x = 1\nevery tick\n  y = back x 3s", "line 3: `back` needs a tub here, and this is a number. For example: `old = back keeps 300ms`" },
  { "wants", "on = yes\nevery tick\n  x = -on", "line 3: `-` needs a number or a time here, and this is a yes or no. For example: `-5`" },
  { "wants", "keeps = tub 1s\nevery tick\n  keeps += 1s", "line 3: `keeps` needs a number here, and this is a time. For example: `keeps += 0.5`" },
  { "too many", "every tick\n  wire = even wire 2", "line 2: In a sound `even` takes only one value. To round to tenths: `(even (x * 10)) / 10`" },
  { "typed list", "x = 1\nevery tick\n  wire = most_of x", "line 3: In a sound `most_of` needs its list right there, in brackets: `most_of (x, 1)`" },
  { "two kinds", "x = 1\nevery tick\n  x = yes", "line 3: `x` was a number before, on line 1, and here it gets a yes or no. In a sound a name keeps its kind, so take another name for this." },
  { "two kinds", "every tick\n  x = 1s\n  x = 1", "line 3: `x` was a time before, on line 2, and here it gets a number. In a sound a name keeps its kind, so take another name for this." },
  { "always", "keeps = dial 300ms 1ms 1s\nevery tick\n  wire *= keeps", "line 3: `wire` is always a number, and here it gets a time." },
  { "one kind", "teach pick n\n  if n > 1\n    give yes\n  give 0\nevery tick\n  x = pick wire", "line 4: `pick` gives a yes or no on line 3 and a number here. In a sound a word always gives the same kind." },
  { "no value", "every tick\n  if wire > 0\n    x = 1\n  wire = x", "line 4: `x` may have no value yet when this line is done. Give it one first, at the left edge or right under `every tick`: `x = 0`" },
  { "no value", "y = x\nx = 1\n" .. EVERY, "line 1: `x` may have no value yet when this line is done. Give it one first, at the left edge or right under `every tick`: `x = 0`" },
  { "no value", "- x = 1\nevery tick\n  wire = x", "line 3: `x` may have no value yet when this line is done. Give it one first, at the left edge or right under `every tick`: `x = 0`" },
  { "no value", "every tick\n  repeat 3\n    if wire > 0\n      stop\n    x = 1\n  wire = x", "line 6: `x` may have no value yet when this line is done. Give it one first, at the left edge or right under `every tick`: `x = 0`" },
  { "no give", "teach pick n\n  if n > 1\n    give 1\nevery tick\n  wire = pick 2", "line 5: `pick` may end without a `give`, and then it has no value. End it with a line like `give 0`." },
  { "other kinds", "every tick\n  x = 1s + 2", "line 2: Can't do a time + a number. Give both a unit, like 2s." },
  { "other kinds", "on = yes\nevery tick\n  on += 1", "line 3: Can't do a yes or no + a number." },
  { "other kinds", "every tick\n  x = 2s * 2s", "line 2: Can't do a time * a time." },
  { "compare", "every tick\n  x = 1s < 2", "line 2: Can't compare a time with a number. Both have to be of one kind." },
  { "compare", "on = yes\nevery tick\n  x = on is 2", "line 3: Can't compare a yes or no with a number. Both have to be of one kind." },
  { "compare", "every tick\n  x = most_of (1, 2s)", "line 2: Can't compare a number with a time. Both have to be of one kind." },
  { "test", "every tick\n  x = wire * 2\n  if x or wire > 1\n    wire = 0", "line 3: A test is a yes or no, and this is a number. Compare it with something, like: is, >, <" },
  { "too early", "x = wire\n" .. EVERY, "line 1: `wire` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "too early", "wire = 0\n" .. EVERY, "line 1: `wire` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "too early", "size = dial 0.5 0 1\nx = size * 2\n" .. EVERY, "line 2: `size` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "too early", "x = crackle\n" .. EVERY, "line 1: `crackle` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "too early", "x = drip 1\n" .. EVERY, "line 1: `drip` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "too early", "keeps = tub 1s\nx = back keeps 1s\nevery tick\n  keeps += wire", "line 2: `back` is only there while the sound plays, so it can't be in a first value. Put this line under `every tick`." },
  { "both ways", "every tick\n  wire = 1\n  west = 0", "line 3: This sound has `wire` on line 2 and `west` here. Write `wire` for both sides alike, or `west` and `east` everywhere." },
  { "turned by hand", "size = dial 0.5 0 1\nevery tick\n  size = 1", "line 3: `size` is a dial, and only a hand turns it. For a value that these lines change, take another name: `now = size`" },
  { "turned by hand", "size = dial 0.5 0 1\nsize = 3\n" .. EVERY, "line 2: `size` is a dial, and only a hand turns it. For a value that these lines change, take another name: `now = size`" },
  { "where", "every tick\n  size = dial 0.5 0 1", "line 2: `dial` stands at the left edge and gives a name its first value, like: `size = dial 0.5 0 1`" },
  { "where", "size = 2 * dial 0.5 0 1\n" .. EVERY, "line 1: `dial` stands at the left edge and gives a name its first value, like: `size = dial 0.5 0 1`" },
  { "where", "keeps = 1\nkeeps = tub 1s\n" .. EVERY, "line 2: `tub` stands at the left edge and gives a name its first value, like: `keeps = tub 1s`" },
  { "ends", "size = dial 0.5\n" .. EVERY, "line 1: `dial` needs its first value, the least and the most, all typed and of one kind, like: `size = dial 0.5 0 1`" },
  { "ends", "size = dial 0.5 0 1s\n" .. EVERY, "line 1: `dial` needs its first value, the least and the most, all typed and of one kind, like: `size = dial 0.5 0 1`" },
  { "outside", "size = dial 30% -10% 20%\n" .. EVERY, "line 1: This begins with 30%, and that isn't between -10% and 20%. First comes where it begins, then the least, then the most, like: `size = dial 0.5 0 1`" },
  { "how long", "keeps = tub 11s\n" .. EVERY, "line 1: `tub` needs a time typed right behind it, more than 0 and at most 10s, like: `keeps = tub 1s`" },
  { "how long", "x = 1s\nkeeps = tub x\n" .. EVERY, "line 2: `tub` needs a time typed right behind it, more than 0 and at most 10s, like: `keeps = tub 1s`" },
  { "put in", "keeps = tub 1s\nevery tick\n  keeps = wire", "line 3: `keeps` is a tub, and it takes only `+=`, like: `keeps += wire`" },
  { "put once", "keeps = tub 1s\nevery tick\n  if wire > 0\n    keeps += wire", "line 4: `keeps += ...` stands once in a sound, straight under `every tick`, or it would miss a sample or get two. Work the value out first, and put it in there." },
  { "put once", "keeps = tub 1s\nevery tick\n  keeps += wire\n  keeps += 1", "line 4: `keeps += ...` stands once in a sound, straight under `every tick`, or it would miss a sample or get two. Work the value out first, and put it in there." },
  { "memory alone", "keeps = tub 1s\nevery tick\n  keeps += wire\n  wire = keeps", "line 4: `keeps` is a tub. What was in it a while ago is `back`, like: `back keeps 300ms`" },
  { "never filled", "keeps = tub 1s\nevery tick\n  - keeps += wire\n  wire = back keeps 1s", "remark line 1: Nothing is ever put into `keeps`. Write a line under `every tick`, like: `keeps += wire`" },
  { "too much", "x = 1\nevery tick\n  repeat 900\n    x += 1", "line 4: This is too much for one sample: here the sound gets to 1801 steps, and a computer has time for 1200. Take away lines, or let `repeat` go round less often." },
  { "no sound", "size = dial 0.5 0 1", "line 1: `dial` is only for a sound, and this program is none: it has no line `every tick` with lines under it." },
  { "no sound", "x = 1\nwhen x > 1\n  x = wire", "line 3: `wire` is only for a sound, and this program is none: it has no line `every tick` with lines under it." },
}
-- What Tell says anyway, before it looks at the sound
local AS_ALWAYS = {
  { "every tick\n  wire = wrie * 2", "line 2: There is no `wrie` here. Did you mean `wire`?" },
  { "every tick\n  x = it", "line 2: `it` means what the `when` or `each` above is about, and there isn't one here." },
  { "every tick\n  wire = 1 +", "line 2: Something is missing at the end of this line." },
  { "every tick\n  if wire\n    x = 1", "line 2: A test is a yes or no, and `wire` is a number. Compare it with something, like: is, >, <" },
}

-- { name, program, what goes in, what comes out }. Where the sides differ, or a knob is turned: more = { right = in, out_right = out, turns = { { sample from 0, knob, value, then `snap`? } } }
local K = "keeps = tub 1s\n"
local GIVES = {
  { "a sound without lines that change it", "every tick\n  x = 1", { 1, 0.5, -2 }, { 1, 0.5, -2 } },
  { "its lines are off", "- every tick\n  wire = 0", { 1, 0.5, -2 }, { 1, 0.5, -2 } },
  { "a line that is off", "every tick\n  wire = wire * 2\n  - wire = 0", { 1, 0.5, -2 }, { 2, 1, -4 } },
  { "one of two that is on", "- every tick\n  wire = 0\nevery tick\n  wire *= 2", { 1, 0.5 }, { 2, 1 } },
  { "sums", "every tick\n  wire = wire + 3 * 2 - 8 / 4", { 1, 2 }, { 5, 6 } },
  { "brackets and a minus", "every tick\n  wire = -(wire - 3) * (0 - 2)", { 1, 2 }, { -4, -2 } },
  { "with a sign", "x = 0\nevery tick\n  x = 10\n  x += 2\n  x -= 4\n  x *= 3\n  x /= 6\n  x ^= 2\n  wire = x", { 0 }, { 16 } },
  { "a part of a hundred", "every tick\n  wire *= 50%", { 1, 4 }, { 0.5, 2 } },
  { "a value that is kept", "n = 0\nevery tick\n  n += 1\n  wire = n", { 0, 0, 0 }, { 1, 2, 3 } },
  { "each side has its own", "n = 0\nevery tick\n  n += wire\n  wire = n", { 1, 1, 1 }, { 1, 2, 3 }, { right = { 5, 0, 1 }, out_right = { 5, 5, 6 } } },
  { "both sides at once", "n = 0\nevery tick\n  n += west\n  west = east\n  east = n", { 1, 2, 3 }, { 4, 5, 6 }, { right = { 4, 5, 6 }, out_right = { 1, 3, 6 } } },
  { "only the left", "every tick\n  west = 0", { 1, 2 }, { 0, 0 }, { right = { 4, 5 }, out_right = { 4, 5 } } },
  { "first values one after the other", "a = 2\nb = a * 3 + 1\na = 5\nevery tick\n  wire = a * 10 + b", { 0 }, { 57 } },
  { "a time is in seconds", "x = 250ms\nevery tick\n  wire = (x + 1s) / 1s", { 0 }, { 1.25 } },
  { "times in sums", "every tick\n  x = 2s * 3 - 1s / 2\n  y = 0.5 * 4s\n  wire = x / y + -x / 1s", { 0 }, { -2.75 } },
  { "from one sample to the next", "t = 0s\nevery tick\n  t += tick\n  wire = t / 100ms", { 0, 0, 0 }, { 1, 2, 3 } },
  { "ten times 0.1 from 1 is 0", "every tick\n  x = 1\n  repeat 10\n    x -= 0.1\n  wire = x * 10000000000000000", { 0 }, { 0 } },
  { "and so is a kept one", "x = 0.3\nevery tick\n  x -= 0.1\n  if x < 0.05\n    x *= 100000000000000000\n  wire = x", { 0, 0, 0 }, { 0.2, 0.1, 0 } },
  { "small ones keep their difference", "every tick\n  wire = (0.0000000000005 - 0.0000000000003) * 10000000000000", { 0 }, { 2 } },
  { "divided by 0", "every tick\n  wire = 5 / wire + 1", { 0, 5 }, { 1, 2 }, { told = "line 2: Nothing can be divided by 0. Here it is 0 instead." } },
  { "if and else", "every tick\n  if wire > 2\n    wire = 30\n  else if wire > 1\n    wire = 20\n  else\n    wire = 10", { 3, 2, 1 }, { 30, 20, 10 } },
  { "an else if that is off", "every tick\n  if wire > 2\n    wire = 30\n  - else if wire > 1\n    wire = 20\n  else\n    wire = 10", { 3, 2, 1 }, { 30, 10, 10 } },
  { "tests", "x = 0\nevery tick\n  x = 0\n  if wire < 2\n    x += 1\n  if wire <= 2\n    x += 10\n  if wire > 2\n    x += 100\n  if wire >= 2\n    x += 1000\n  if wire is 2\n    x += 10000\n  if wire is not 2\n    x += 100000\n  wire = x",
    { 1, 2, 3, 2.0000000000001 }, { 100011, 11010, 101100, 11010 } },
  { "far from the slack", "every tick\n  if wire is 1000000000000001\n    wire = 1\n  else if wire > 1\n    wire = 2", { 1000000000000000, 1.0001, 1 }, { 2, 2, 1 } },
  { "and, or, not", "every tick\n  a = wire > 0\n  b = wire > 1\n  x = 0\n  if a and b\n    x += 1\n  if a or b\n    x += 10\n  if not a\n    x += 100\n  if not a or a and not b\n    x += 1000\n  wire = x", { 0, 1, 2 }, { 1100, 1010, 11 } },
  { "yes and no are the same or not", "on = no\nevery tick\n  on = not on\n  if on is yes\n    wire = 1\n  else\n    wire = 2", { 0, 0, 0 }, { 1, 2, 1 } },
  { "the second test is only asked when it counts", "every tick\n  if wire is not 0 and 6 / wire > 2\n    wire = 1", { 0, 2, 4 }, { 0, 1, 4 } },
  { "repeat", "every tick\n  x = 1\n  repeat 5\n    x *= 2\n  wire = x", { 0 }, { 32 } },
  { "repeat 0 and 2.7", "every tick\n  x = 1\n  repeat 0\n    x = 100\n  repeat 2.7\n    x += 1\n  wire = x", { 0 }, { 3 } },
  { "stop", "every tick\n  x = 0\n  repeat 9\n    if x >= wire\n      stop\n    x += 1\n  wire = x * 10", { 3, 0, 20 }, { 30, 0, 90 } },
  { "stop leaves only its own", "every tick\n  x = 0\n  repeat 3\n    repeat 5\n      x += 1\n      if wire > 0\n        stop\n    x += 100\n  wire = x", { 1, 0 }, { 303, 315 } },
  { "a word", "teach half n\n  give n / 2\nevery tick\n  wire = (half wire) + half 3", { 1 }, { 2 } },
  { "a word that gives early", "teach step_of n\n  if n > 2\n    give 3\n  else if n > 1\n    give 2\n  give 1\nevery tick\n  wire = step_of wire", { 5, 1.5, 0 }, { 3, 2, 1 } },
  { "a give out of two loops", "teach find n\n  x = 0\n  repeat 4\n    repeat 4\n      x += 1\n      if x >= n\n        give x * 10\n    x += 100\n  give -1\nevery tick\n  wire = find wire", { 3, 105, 5000 }, { 30, 1050, -1 } },
  { "a word that only does", "n = 0\nteach more by\n  if by > 5\n    give\n  n += by\nevery tick\n  more wire\n  wire = n", { 1, 9, 2 }, { 1, 1, 3 } },
  { "the values of a word are its own", "teach grow n\n  n += 1\n  give n\nevery tick\n  x = 5\n  wire = (grow x) * 10 + x", { 0 }, { 65 } },
  { "a value is read before a word changes it", "n = 1\nteach bump\n  n += 1\n  give n\nevery tick\n  wire = n + bump * 100", { 0, 0 }, { 201, 302 } },
  { "also in an else if", "n = 1\nteach bump\n  n += 1\n  give n\nevery tick\n  if wire > 5\n    wire = 0\n  else if n + bump is 3\n    wire = 7", { 0, 0 }, { 7, 0 } },
  { "a word in a word, of any kind", "teach twice x\n  give x + x\nteach four x\n  give twice (twice x)\nevery tick\n  wire = (four wire) + (four 1s) / 1s", { 1 }, { 8 } },
  { "a word at the left edge", "teach half n\n  give n / 2\nx = half 9\nevery tick\n  wire = x", { 0 }, { 4.5 } },
  { "a tub handed to a word", K .. "teach old what\n  give back what 200ms\nevery tick\n  keeps += wire\n  wire = old keeps", { 1, 2, 3, 4 }, { 0, 0, 1, 2 } },
  { "back before it is put in", K .. "every tick\n  old = back keeps 200ms\n  keeps += wire\n  wire = old", { 1, 2, 3, 4 }, { 0, 0, 1, 2 } },
  { "back to this very sample", K .. "every tick\n  keeps += wire * 2\n  wire = back keeps 0s", { 1, 2, 3 }, { 2, 4, 6 } },
  { "less than a sample ago, before it is put in", K .. "every tick\n  old = back keeps 10ms\n  keeps += wire\n  wire = old", { 1, 2, 3 }, { 0, 1, 2 } },
  { "between two samples", K .. "every tick\n  keeps += wire\n  wire = back keeps 125ms", { 4, 8, 0, 0 }, { 0, 3, 7, 2 } },
  { "longer ago than it keeps", "keeps = tub 200ms\nevery tick\n  keeps += wire\n  wire = back keeps 9s", { 1, 2, 3, 4, 5 }, { 0, 0, 1, 2, 3 } },
  { "again and again", K .. "every tick\n  old = back keeps 200ms\n  keeps += wire + old * 50%\n  wire = old", { 8, 0, 0, 0, 0, 0, 0 }, { 0, 0, 8, 0, 4, 0, 2 } },
  { "a dial", "size = dial 0.5 0 1\nevery tick\n  wire *= size", { 1, 2 }, { 0.5, 1 } },
  { "a dial that is turned", "size = dial 0.5 0 1\nevery tick\n  wire *= size", { 1, 1, 1, 1 }, { 0.5, 0.5, 1, 0 }, { turns = { { 2, 1, 1 }, { 3, 1, -7 } } } },
  { "a dial goes there in 20ms", "size = dial 0 0 8\nevery tick\n  wire = size", { 0, 0, 0, 0, 0, 0 }, { 0, 2, 4, 6, 8, 8 }, { rate = 200, turns = { { 1, 1, 8 } } } },
  { "turned again on its way", "size = dial 0 0 8\nevery tick\n  wire = size", { 0, 0, 0, 0, 0, 0 }, { 2, 4, 3, 2, 1, 0 }, { rate = 200, turns = { { 0, 1, 8 }, { 2, 1, 0 } } } },
  { "a dial that snaps is there at once", "size = dial 0 0 8\nevery tick\n  wire = size", { 0, 0, 0, 0, 0 }, { 0, 8, 8, 4, 4 }, { rate = 200, turns = { { 1, 1, 8, true }, { 3, 1, 4, true } } } },
  { "snap ends each glide", "size = dial 0 0 8\nwide = dial 0 0 80\nevery tick\n  wire = size + wide", { 0, 0, 0, 0 }, { 22, 88, 88, 88 }, { rate = 200, turns = { { 0, 1, 8 }, { 0, 2, 80 }, { 1, 2, 80, true } } } },
  { "snap forgets nothing", "size = dial 0 0 8\nn = 0\nkeeps = tub 1s\nevery tick\n  n += 1\n  keeps += wire\n  wire = size * 1000 + n * 100 + back keeps 10ms", { 1, 2, 3, 4 }, { 100, 200, 8301, 8402 }, { rate = 200, turns = { { 2, 1, 8, true } } } },
  { "a dial for yes or no jumps", "on = dial yes\nevery tick\n  if on\n    wire = 1", { 5, 5, 5 }, { 1, 5, 1 }, { rate = 200, turns = { { 1, 1, 0 }, { 2, 1, 1 } } } },
  { "a dial for a time", "gap = dial 100ms 0ms 1s\nevery tick\n  wire = gap / 1ms", { 0, 0 }, { 100, 500 }, { turns = { { 1, 1, 0.5 } } } },
  { "angles", "every tick\n  wire = (sinus 90) * 1000 + (cosinus 90) * 100 + (sinus 180) * 10 + cosinus -360", { 0 }, { 1001 } },
  { "roots", "every tick\n  wire = radix wire", { 9, -1 }, { 3, 0 }, { told = "line 2: A number below 0 has no root. Here it is 0 instead." } },
  { "without its minus", "every tick\n  wire = bare wire", { -3, 3, 0 }, { 3, 3, 0 } },
  { "logarithms", "every tick\n  wire = (times 1000 10) + times wire 2", { 8, 0 }, { 6, 3 }, { told = "line 2: This needs numbers above 0, and the second one can't be 1. Here it is 0 instead." } },
  { "left over", "every tick\n  wire = (over wire 3) * 100 + over 0.6 0.2", { 7, -7 }, { 100, 200 } },
  { "left over of nothing", "every tick\n  wire = over 5 wire", { 0, 3 }, { 0, 2 }, { told = "line 2: Nothing can be divided by 0. Here it is 0 instead." } },
  { "whole numbers", "every tick\n  wire = even wire", { 2.5, 2.4, -2.5, -2.6 }, { 3, 2, -2, -3 } },
  { "the least and the most", "every tick\n  wire = (most_of (wire, 1, 3)) * 10 + (least_of (wire, 2)) + (most_of (1s, 2s)) / 1s", { 5, 0 }, { 54, 32 } },
  { "soft", "every tick\n  wire = gentle wire", { 0, 100, -100 }, { 0, 1, -1 } },
  { "powers", "every tick\n  wire = wire ^ 2 + wire ^ 1 + wire ^ 0", { 3, 0 }, { 13, 1 } },
  { "powers that can't be", "every tick\n  wire = (wire ^ -1) + wire ^ 0.5", { 0, 1, -4 }, { 0, 2, -0.25 }, { told = "line 2: This power can't be worked out: a number below 0 has only whole ones, and 0 none below 0. Here it is 0 instead." } },
  { "beyond what counts", "x = 1\nevery tick\n  x *= 1000000\n  wire = x / 1000000", { 0, 0, 0, 0 }, { 1, 1000000, 0, 0 }, { told = "line 3: This got too big to count with, so it begins again at 0. Is something added to itself again and again?" } },
  { "out goes only what counts", "every tick\n  wire = wire * 1000000000000000000000", { 1, 0.0000001 }, { 0, 100000000000000 }, { told = "line 2: This got too big to count with, so it begins again at 0. Is something added to itself again and again?" } },
  { "a power beyond what a number can hold", "every tick\n  wire = times (2 ^ (wire * 1000)) 2", { 1, 2 }, { 1000, 0 }, { told = "line 2: This got too big to count with, so it begins again at 0. Is something added to itself again and again?" } },
  { "and one divided by another", "every tick\n  wire = (2 ^ (wire * 1000)) / 2 ^ (wire * 1000 - 1)", { 1, 2 }, { 2, 0 }, { told = "line 2: This got too big to count with, so it begins again at 0. Is something added to itself again and again?" } },
  { "a pitch below 0", "every tick\n  wire = 1 + creep wire", { -500, 0 }, { 1, 1 }, { told = "line 2: A pitch can't be below 0. Here it is 0 instead, and nothing gets through." } },
  { "less than no time ago", "keeps = tub 1s\nevery tick\n  keeps += wire\n  wire = back keeps (wire * 1s)", { 5, -5 }, { 0, -5 }, { told = "line 4: Nothing can be less than no time ago. Here it is 0s instead." } },
  -- made of C++: `drip x` is all it got so far, `glowing x t` what it got the time before, ten times, and the seconds
  { "a C++ part", "every tick\n  wire = drip wire", { 1, 2, 3 }, { 1, 3, 6 }, { right = { 5, 5, 5 }, out_right = { 5, 10, 15 } } },
  { "with two values, and a time", "every tick\n  wire = glowing wire 500ms", { 1, 2, 3 }, { 0.5, 10.5, 20.5 } },
  { "each place has its own", "every tick\n  wire = (drip wire) * 100 + drip 1", { 1, 2, 3 }, { 101, 302, 603 } },
  { "also where a word is done", "teach twice_as n\n  give (drip n) * 2\nevery tick\n  wire = (twice_as wire) * 100 + twice_as 1", { 1, 2, 3 }, { 202, 604, 1206 } },
  { "it stands still under an if", "x = 0\nevery tick\n  if wire > 0\n    x = drip 1\n  wire = x", { 1, 0, 0, 1 }, { 1, 1, 1, 2 } },
  { "one that is off isn't there", "every tick\n  - wire = drip 5\n  wire = drip wire", { 1, 2 }, { 1, 3 } },
  { "nearly nothing is 0", "every tick\n  wire = wire * 0.0000000001 * 0.000000000001", { 1, 1000 }, { 0, 0.0000000000000000001 } },
}
-- What a computer works out is compared with what Lua's own does: { program, how it goes with maths.lua }
local SUMS = {
  { "sine", "every tick\n  wire = sinus (wire * 1000)", function(m, x) return m.sin(math.rad(math.fmod(x * 1000, 360))) end },
  { "cosine", "every tick\n  wire = cosinus (wire * 100)", function(m, x) return m.sin(math.rad(x * 100 + 90)) end },
  { "power", "every tick\n  wire = (bare wire) ^ 2.7", function(m, x) return m.power(math.abs(x), 2.7) end },
  { "power below 0", "every tick\n  wire = 1.7 ^ (wire * 9)", function(m, x) return m.power(1.7, x * 9) end },
  { "whole power", "n = -3\nevery tick\n  wire = (wire - 3) ^ n", function(m, x) return m.power(x - 3, -3) end },
  { "logarithm", "every tick\n  wire = times ((bare wire) * 50 + 0.001) 7", function(m, x) return m.log(math.abs(x) * 50 + 0.001) / m.log(7) end },
  { "soft", "every tick\n  wire = gentle (wire * 5)", function(m, x) local e = m.power(2.718281828459045, x * 10) return (e - 1) / (e + 1) end },
  { "follow", "every tick\n  wire = creep ((bare wire) * 5)", function(m, x) return 1 - m.power(2.718281828459045, -2 * math.pi * math.abs(x) * 5 / RATE) end },
  { "left over", "every tick\n  wire = over (wire * 100) 0.7", function(m, x)
    local r, near = math.fmod(x * 100, 0.7), m.slack(math.abs(x * 100))
    if math.abs(r) <= near or 0.7 - math.abs(r) <= near then return 0 end
    return r < 0 and r + 0.7 or r
  end },
}
local big = {}                                                       -- as much as fits: more names than a function of Lua can have, and as many steps as may be
for i = 1, 230 do big[#big + 1] = ("  n%d = wire + %d"):format(i, i) end
big[#big + 1] = "  repeat 1"
for i = 1, 230 do big[#big + 1] = ("    n%d += n%d"):format(i, i % 230 + 1) end
local BIG = "every tick\n" .. table.concat(big, "\n") .. "\n  wire = n1 + n230"
-- a branch that jumps over nearly all there can be
local WIDE = "x = 0\nevery tick\n  repeat 1\n    if wire > 0\n      stop\n" .. ("    x += wire * 2 + 1\n"):rep(230) .. "  wire = x"
local ALL = 'size = dial 0.5 0 1\non = dial yes\nkeeps = tub 1s\nlast = 0\nevery tick\n  old = back keeps (100ms + 300ms * size)\n  keeps += wire + old * 0.3\n  last += (old - last) * creep 2\n  repeat 3\n    if last > 0.7\n      stop\n    last += crackle * 0.1\n  wire = gentle (last + sinus (wire * 90))\n  if on\n    wire = -wire'

local MADE = "teach more n\n  give drip n\nevery tick\n  x = glowing wire tick\n  wire = (more x) + more 1"
local small = {}
-- C++ parts, made in Lua: what `parts` of to_lua.lua gives. asked: which were made, one after the other
local asked = {}
local PARTS = {
  ["glow.h Glow"] = function() local last = 0.0; return function(x, t) local r = last * 10 + t; last = x; return r end, function() last = 0.0 end end,
  ["wet/drip.h plum::Drip"] = function() local all = 0.0; return function(x) all = all + x; return all end, function() all = 0.0 end end,
}
local function parts(made_of, rate) asked[#asked + 1] = made_of .. " " .. rate; return PARTS[made_of]() end
for i, c in ipairs(GIVES) do small["gives" .. i] = c[2] end
for i, c in ipairs(SUMS) do small["sums" .. i] = c[2] end
for i, c in ipairs(REFUSED) do small["refused" .. i] = c[2] end
small.big, small.all, small.wide, small.made = BIG, ALL, WIDE, MADE

local function lists(all, n)                                         -- a list of its own, with n numbers in it
  local r = {}
  for i = 1, n do r[i] = (all[i] or 0) + 0.0 end
  return r
end
-- plays a sound in pieces of that length. Gives both sides and what was told, as lines
local function play(sound, left, right, more, block)
  local told, n = {}, #left
  local p = sound.new(more.rate or RATE, told, parts)
  local out_left, out_right, from, turns, k = lists({}, n), lists({}, n), 1, more.turns or {}, 1
  while from <= n do
    while turns[k] and turns[k][1] + 1 <= from do p.turn(turns[k][2], turns[k][3]); if turns[k][4] then p.snap() end k = k + 1 end
    local to = math.min(n, from + block - 1, turns[k] and turns[k][1] or n)
    p.play(left, right, out_left, out_right, from, to)
    from = to + 1
  end
  local said = {}
  for line, why in pairs(told) do if why ~= 0 then said[#said + 1] = ("line %d: %s"):format(line, sound.why[why]) end end
  table.sort(said)
  return out_left, out_right, table.concat(said, " | "), p
end
local function near(a, b)                                            -- to 12 digits, as Tell compares
  for i = 1, math.max(#a, #b) do if not a[i] or not b[i] or math.abs(a[i] - b[i]) > 1e-12 * math.max(1, math.abs(b[i])) then return false end end
  return true
end
local function text(l) local r = {} for i, v in ipairs(l) do r[i] = ("%.14g"):format(v) end return table.concat(r, ", ") end

-- a compiler that also says which row of refused.lua was told last: compile(source, vocabulary), row()
local function watched(H)
  local refused, last
  local need = H.file("need")(function(name)
    local file = H.file(name)
    if name ~= "compiler/sound/refused" then return file end
    return function(inner)
      refused = file(inner)
      local refuse = refused.refuse
      function refused.refuse(P, line, row, given) last = row; return refuse(P, line, row, given) end
      local remark = refused.remark
      function refused.remark(P, line, piece, row, given) last = row; return remark(P, line, piece, row, given) end
      return refused
    end
  end)
  local compile = need("compiler").compile
  return function(...) last = nil; return compile(...) end, function() return last end, refused.ROWS
end

local function made_of_cpp(H, vocabulary)                             -- a sound with words that C++ parts work out
  local sound = H.sound(ME, MADE)
  asked = {}
  local input = { 1.0, 2.0, 3.0 }
  local want, _, _, p = play(sound, input, input, {}, 3)
  local each = "glow.h Glow %d, wet/drip.h plum::Drip %d, wet/drip.h plum::Drip %d"
  local once = each:format(RATE, RATE, RATE)
  H.check("sound, parts: one for each side and each place, asked in `new`", table.concat(asked, ", "):gsub("%.0", "") == once .. ", " .. once, table.concat(asked, ", "))
  p.reset()
  local again = lists({}, 3)
  p.play(input, input, again, lists({}, 3), 1, 3)
  H.check("sound, parts: `reset` sets them back", text(again) == text(want) and near(want, { 1.1, 12.2, 33.3 }), text(again) .. " and not " .. text(want))
  for what, brought in pairs { ["no parts"] = false, ["another one"] = function(name) if name:find("glow") then return PARTS[name]() end end } do
    local ok, why = pcall(sound.new, RATE, {}, brought or nil)
    local name = brought and "wet/drip.h plum::Drip" or "glow.h Glow"
    H.check("sound, parts: " .. what, not ok and why == "The C++ part `" .. name .. "` is missing.", tostring(why))
  end
  local _, facts = H.compiler.compile(MADE, vocabulary)
  local s = facts.sound
  H.check("sound, parts: the facts", #s.parts == 3 and s.parts[1].header == "glow.h" and s.parts[1].struct == "Glow" and s.parts[1].line == 4 and s.parts[3].struct == "plum::Drip"
    and s.parts[3].made_of == "wet/drip.h plum::Drip" and s.parts[3].line == 2, "something else")
  local cpp = H.compiler.cpp(s, "Echo")
  local _, headers = cpp:gsub("#include \"", "")
  local at, off = cpp:find('\n#include "glow.h"\n#include "wet/drip.h"\n', 1, true), cpp:find("FP_CONTRACT OFF", 1, true)
  H.check("sound, parts: each header once in the C++, behind the line about a * b + c", headers == 2 and at and at > off, headers .. " of them")
  for _, l in ipairs { "::Glow p1;", "::plum::Drip p3;", "p2.prepare(rate);", "p3.reset();", " = p1.next(" } do
    H.check("sound, parts: `" .. l .. "` in the C++", cpp:find(l, 1, true) ~= nil, "it isn't there") end
  local ok, why = pcall(H.compiler.cpp, s, "Glow")
  H.check("sound, parts: a sound called like one", not ok and why == "`Glow` is the name of a C++ part in this sound. Give the sound another one.", tostring(why))
  local _, plain = H.compiler.compile(ALL, vocabulary)
  H.check("sound, parts: nothing of it without such a word", #plain.sound.parts == 0 and not plain.sound.lua:find("part", 1, true) and not plain.sound.lua:find("own", 1, true), "there is something")
end
local function main(H)
  local vocabulary = H.vocabulary(ME)
  local compile, row, ROWS = watched(H)
  local seen = {}
  for i, c in ipairs(REFUSED) do H.try("sound, refused " .. i, function()
    local ok, line, why = compile(c[2], vocabulary)
    local got = H.verdict(ok, line, why)
    if row() then seen[row()] = true end
    H.check("sound, refused " .. i, got == c[3] and row() == c[1], ("gives `%s` (%s) and should give `%s` (%s)"):format(got, tostring(row()), c[3], c[1]))
  end) end
  for name in pairs(ROWS) do H.check("sound: a check for `" .. name .. "`", seen[name], "no program here gets it") end
  for i, c in ipairs(AS_ALWAYS) do
    local ok, line, why = compile(c[1], vocabulary)
    local got = H.verdict(ok, line, why)
    H.check("sound, as always " .. i, got == c[2] and not row(), got)
  end

  for i, c in ipairs(GIVES) do H.try("sound: " .. c[1], function()
    local more = c[5] or {}
    local sound, n = H.sound(ME, small["gives" .. i]), #c[3]
    local left, right, told = play(sound, lists(c[3], n), lists(more.right or c[3], n), more, n)
    local want = more.out_right or c[4]
    H.check("sound: " .. c[1], near(left, c[4]) and near(right, want) and told == (more.told or ""),
      ("gives %s and %s and should give %s and %s. Told: %s"):format(text(left), text(right), text(c[4]), text(want), told))
  end) end
  local maths = H.module("maths")
  for i, c in ipairs(SUMS) do H.try("sound, sums: " .. c[1], function()
    local input, want = {}, {}
    for k = 1, 401 do input[k] = (k - 201) / 100 + 0.003; want[k] = c[3](maths, input[k]) end
    local got = play(H.sound(ME, small["sums" .. i]), input, input, {}, 401)
    local worst = 0
    for k = 1, 401 do worst = math.max(worst, math.abs(got[k] - want[k]) / math.max(1, math.abs(want[k]))) end
    H.check("sound, sums: " .. c[1], worst < 2e-12, ("differs by %.3g"):format(worst))
  end) end

  -- however it is cut, the same comes out, to the last bit
  local input, other = {}, {}
  local seeded = H.seeded(5)
  for i = 1, 1500 do input[i] = seeded() - 0.5; other[i] = seeded() - 0.5 end
  local more = { turns = { { 100, 1, 1 }, { 700, 2, 0 }, { 701, 1, 0.1 }, { 1100, 2, 1 } } }
  local sound = H.sound(ME, ALL)
  local left, right, _, p = play(sound, input, other, more, 1500)
  for _, block in ipairs { 1, 64, 511 } do
    local a, b = play(sound, input, other, more, block)
    local same = true
    for i = 1, 1500 do same = same and a[i] == left[i] and b[i] == right[i] end
    H.check("sound: cut into " .. block, same, "it differs")
  end
  local apart, moves = 0, 0
  for i = 1, 1500 do if left[i] ~= right[i] then apart = apart + 1 end if left[i] ~= input[i] then moves = moves + 1 end end
  H.check("sound: there is something to compare", apart > 1400 and moves > 1400, apart .. " " .. moves)
  p.turn(1, 0.5); p.turn(2, 1); p.reset()
  local again, first = lists({}, 1500), lists({}, 1500)
  p.play(input, other, again, lists({}, 1500), 1, 1500)
  sound.new(RATE, {}).play(input, other, first, lists({}, 1500), 1, 1500)
  H.check("sound: `reset` begins anew", text(again) == text(first), "it goes on")
  local mine = lists(input, 1500)
  sound.new(RATE, {}).play(mine, lists(other, 1500), mine, lists({}, 1500), 1, 1500)
  H.check("sound: into the list it came from", text(mine) == text(first), "it differs")

  H.try("sound: more names than Lua has room for", function()
    local n, x = {}, 3
    for i = 1, 230 do n[i] = x + i end
    for i = 1, 230 do n[i] = n[i] + n[i % 230 + 1] end
    local got = play(H.sound(ME, BIG), { 3.0 }, { 3.0 }, {}, 1)
    H.check("sound: more names than Lua has room for", got[1] == n[1] + n[230], got[1] .. " and not " .. n[1] + n[230])
  end)
  H.try("sound: a long way to jump", function()
    local got = play(H.sound(ME, WIDE), { 1.0, 0.0 }, { 0.0, 0.0 }, {}, 2)
    H.check("sound: a long way to jump", got[1] == 0 and got[2] == 230, text(got))
  end)

  H.try("sound, parts", function() made_of_cpp(H, vocabulary) end)
  -- what plans to read it can count on
  local _, facts = H.compiler.compile(ALL, vocabulary)
  local s = facts.sound
  local k = s.knobs[1]
  H.check("sound: the facts", s.sides == 2 and #s.knobs == 2 and k.name == "size" and k.kind == "number" and k.start == 0.5 and k.from == 0 and k.to == 1 and k.line == 1
    and s.knobs[2].kind == "yes or no" and #s.stores == 1 and #s.kept == 1 and not facts.outside, "something is missing")
  H.check("sound: the program itself does nothing", (H.compiler.compile(ALL, vocabulary)) == (H.compiler.compile("", vocabulary)), "it does")
  local cpp = H.compiler.cpp(s, "Echo")
  local bare = cpp:gsub("//[^\n]*", "")
  for _, name in ipairs { "keeps", "size", "last", "old", "wire", "crackle", "gentle" } do
    local found = name ~= "size" and ("%f[%w]" .. name .. "%f[%W]") or "%f[%w]size%f[%W] ="
    H.check("sound: nothing of `" .. name .. "` in the C++", not bare:find(found) and cpp:find("%f[%w]" .. name .. "%f[%W]") ~= nil, "it is there, or not even in a note")
    if name ~= "size" then H.check("sound: nothing of `" .. name .. "` in the Lua", not s.lua:find("%f[%w]" .. name .. "%f[%W]"), "it is there") end
  end
  H.check("sound: no text in the C++", not bare:gsub("#error[^\n]*", ""):gsub("__asm__[^\n]*", ""):find('"'), "there is one")
  local ok, why = pcall(H.compiler.cpp, s, "my echo")
  H.check("sound: a name that C++ can't have", not ok and why == "`my echo` can't be the name of a struct.", tostring(why))
end
return { app = app, small = { [ME] = small }, main = main, watched = watched }
