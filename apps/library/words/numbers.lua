-- Numbers: chance, rounding, maths, and whole numbers in other ways of writing.
return function(app)
local TWO_NUMBERS = app.file("words/two_numbers")
local fail, maths = app.fail, app.maths
local function whole(n) return n == math.floor(n) end

app.word { name = "random", help = "A number by chance, or one item of a list.", example = "random 1 6",
  takes = { { "from", "number list" }, { "to", "number", maybe = true } }, gives = "any", changes = "between",
  hints = { more = "To pick one of several, put them in a list: `bag = 2, 5, 9`, then `random bag`" },
  advice = TWO_NUMBERS,
  run = function(_, a, b)
    if app.kind(a) == "list" then
      if #a == 0 then return app.nothing end
      return a[maths.chance(#a)]
    end
    if not b then
      if a < 1 then
        fail(("Random from 1 to %s? Give it two numbers, like: random 1 6"):format(app.text(a))) end
      a, b = 1, a
    end
    if whole(a) and whole(b) then return maths.chance(math.min(a, b), math.max(a, b)) end
    return a + maths.chance() * (b - a)
  end }
app.word { name = "rounded",
  help = "Rounds a number to the nearest whole one, or to so many digits behind the dot. `down` and `up` say "
    .. "which way.",
  example = { "rounded 2.718 2", "rounded 2.7 down" }, any_order = true, gives = "number", sound = "whole",
  takes = { { "number", "number" }, { "digits", "number", from = 0, to = 9, whole = true, start = 0 },
    { "way", "name", choices = { "down", "up" }, maybe = true } },
  run = function(_, n, digits, way)
    local k = maths.power(10, digits)
    local v = n * k
    -- 0.29 * 100 is 28.999999999999996: what is that close to a whole number is meant as one. 4 times a double's last
    -- digit (2 ^ -52)
    local function clean(x)
      local near = math.floor(x + 0.5)
      return math.abs(x - near) <= 4 * 2.220446049250313e-16 * math.abs(v) and near or x
    end
    if way == "down" then v = math.floor(clean(v))
    elseif way == "up" then v = math.ceil(clean(v))
    else v = math.floor(clean(v + 0.5)) end
    return v / k + 0
  end }
app.word { name = "remainder", help = "What is left over after dividing.", example = "remainder 7 3",
  takes = { { "number", "number" }, { "by", "number" } }, gives = "number", sound = "left over",
  advice = TWO_NUMBERS,
  run = function(_, a, b)
    if b == 0 then fail("Nothing can be divided by 0.") end
    local r = math.fmod(a, b)                                        -- exact on every Lua; `%` on big numbers is not
    local e = maths.slack(math.abs(a))                                 -- the last digits of the big one
    -- 0.6 / 0.2 goes, but for the last digits of a double
    if math.abs(r) <= e or math.abs(math.abs(r) - math.abs(b)) <= e then return 0 end
    return r ~= 0 and (r < 0) ~= (b < 0) and r + b or r              -- the sign of the second number, as with `%`
  end }
app.word { name = "root",
  help = "The number that gives this one when you multiply it by itself: root 9 is 3.",
  example = "root 9",
  takes = { { "number", "number" } }, gives = "number", sound = "square root",
  run = function(_, n)
    if n < 0 then fail(("%s is below 0, so it has no root."):format(app.text(n))) end
    return maths.root(n)
  end }
app.word { name = "log",
  help = "How many times you multiply the second number by itself to get the first: log 8 2 is 3.",
  example = "log 8 2", takes = { { "number", "number" }, { "base", "number" } }, gives = "number",
  sound = "logarithm",
  advice = TWO_NUMBERS,
  run = function(_, n, base)
    if n <= 0 or base <= 0 or base == 1 then
      fail("Log needs numbers above 0, and the second one can't be 1, like: log 8 2") end
    local r = maths.log(n) / maths.log(base)
    local near = math.floor(r + 0.5)
    return maths.power(base, near) == n and near or r    -- log 1000 10 is 3, not 2.9999999999999996
  end }
app.word { name = "positive", help = "The number without its minus.", example = "positive -5",
  takes = { { "number", "number" } }, gives = "number", sound = "without minus",
  run = function(_, n) return math.abs(n) end }

-- ---------------------------------------------------------------- angles, in degrees
-- The quarters come out whole: `cos 90` is 0, not 6e-17
local QUARTERS = { [0] = 0, [30] = 0.5, [90] = 1, [150] = 0.5, [180] = 0, [210] = -0.5, [270] = -1, [330] = -0.5 }
local function sin(n)
  local d = math.fmod(n, 360)
  if d < 0 then d = d + 360 end
  return QUARTERS[d] or maths.sin(math.rad(d))
end
local function cos(n) return sin(n + 90) end
local function tan(n)
  local c = cos(n)
  if c == 0 then fail(("There is no tan of %s."):format(app.text(n))) end
  return sin(n) / c
end
local IN_SOUND = { sin = "sine", cos = "cosine" }
for name, fn in pairs { sin = sin, cos = cos, tan = tan } do
  app.word { name = name, help = ("The %s of an angle in degrees."):format(name), example = name .. " 45",
    takes = { { "angle", "number" } }, gives = "number", sound = IN_SOUND[name],
    run = function(_, n) return fn(n) end }
end
app.word { name = "angle",
  help = "The angle to a point, in degrees. The first number is how much further to the right it is, the "
    .. "second how much lower.",
  example = "angle 3 4", takes = { { "further", "number" }, { "lower", "number" } }, gives = "number",
  advice = TWO_NUMBERS,
  run = function(_, x, y) return math.deg(maths.angle(y, x)) end }

-- ---------------------------------------------------------------- whole numbers written another way, and their bits
-- as Lua 5.3 and later have them. Exact up to 2 ^ 53, like every number
local MOST = 9007199254740992
local DIGIT = "0123456789abcdefghijklmnopqrstuvwxyz"
local function bits(name) return { name, "number", from = 0, to = MOST, whole = true } end
local function base() return { "base", "number", from = 2, to = #DIGIT, whole = true } end
app.word { name = "tobase", help = 'The number written in another base: tobase 255 16 is "ff".',
  example = "tobase 255 16",
  takes = { bits "number", base() }, gives = "text",
  advice = TWO_NUMBERS,
  run = function(_, n, b)
    local r = ""
    repeat
      local d = math.fmod(n, b)
      r = DIGIT:sub(d + 1, d + 1) .. r; n = (n - d) / b
    until n == 0
    return r
  end }
app.word { name = "frombase", help = 'The number that a text in another base stands for: frombase "ff" 16 is 255.',
  example = 'frombase "ff" 16', takes = { { "text", "text" }, base() }, gives = "number",
  run = function(_, s, b)
    local n = 0
    local function bad() fail(("%s isn't a number in base %s."):format(app.what(s), app.text(b))) end
    for c in s:lower():gmatch(".") do
      local d = DIGIT:find(c, 1, true)
      if not d or d > b then bad() end
      n = n * b + d - 1
    end
    if s == "" or n > MOST then bad() end
    return n
  end }
local BITS = { bitand = { "in both", function(a, b) return a + b == 2 end },
  bitor = { "in one of them or both", function(a, b) return a + b > 0 end },
  bitxor = { "in only one of them", function(a, b) return a ~= b end } }
for name, how in pairs(BITS) do
  app.word { name = name, help = ("The bits that are %s."):format(how[1]), example = name .. " 6 3",
    takes = { bits "one", bits "other" }, gives = "number", advice = TWO_NUMBERS,
    run = function(_, a, b)
      local r, k = 0, 1
      while a > 0 or b > 0 do
        local x, y = math.fmod(a, 2), math.fmod(b, 2)
        if how[2](x, y) then r = r + k end
        a, b, k = (a - x) / 2, (b - y) / 2, k * 2
      end
      return r
    end }
end
app.word { name = "shifted",
  help = "Moves the bits of a number to the left, or with a number below 0 to the right: shifted 1 4 is 16.",
  example = "shifted 1 4", takes = { bits "number", { "places", "number", whole = true } }, gives = "number",
  advice = TWO_NUMBERS,
  run = function(_, n, by)
    local r = math.floor(n * maths.power(2, by))
    if r > MOST then fail(("`shifted` gets no further than %s, and this would be more."):format(app.text(MOST))) end
    return r
  end }
end
