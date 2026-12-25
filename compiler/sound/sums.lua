-- What `+ - * /` can't do: sines, powers and the like, as Tell text, once. steps.lua puts it in where a sound asks
-- for it, so the Lua and the C++ are made of the very same sums and can't differ in one digit. Here all is plain: no
-- two numbers are taken as the same because they are nearly so, and nothing is told.
-- `floored`, `doubled n` (2 to the power of a whole number) and `exponent x` (which power of 2 is in it) are steps of
-- their own, exact in both. Angles are in degrees.
-- The numbers with many digits, and the way they are used, are those of fdlibm: e_exp.c (P1 to P5, ln2), k_sin.c
-- (S1 to S6), k_cos.c (C1 to C6) and e_log.c (Lg1 to Lg7), https://netlib.org/fdlibm. Its notice:
--   Copyright (C) 2004 by Sun Microsystems, Inc. All rights reserved.
--   Permission to use, copy, modify, and distribute this software is freely granted, provided that this notice is
--   preserved.
return function(need)
local maths = need("maths")
-- how near two numbers are the same, see maths.lua: a part of their size, and never more than the second
local function typed(n) return ("%.40f"):format(n) end
local SAME, UTMOST = typed(maths.slack(1)), typed(maths.slack(math.huge))
local TEXT = [[
-- e to the power of x. Beyond 709 it leaves what a number can hold, and is infinite: whoever keeps that is told
teach natural x
  if x > 709
    give (doubled 1023) * 2
  if x < -700
    x = -700
  k = floored (x * 1.44269504088896338700 + 0.5)
  high = x - k * 0.693147180369123816490
  low = k * 0.000000000190821492927058770002
  r = high - low
  t = r * r
  c = 0.0000000413813679705723846039
  c = c * t - 0.00000165339022054652515390
  c = c * t + 0.0000661375632143793436117
  c = c * t - 0.00277777777770155933842
  c = c * t + 0.166666666666666019037
  c = r - t * c
  give (1 - ((low - (r * c) / (2 - c)) - high)) * (doubled k)

-- the natural logarithm of x, which is above 0
teach logged x
  k = exponent x
  m = x / (doubled k)
  if m > 1.4142135623730951
    m = m / 2
    k = k + 1
  f = m - 1
  s = f / (2 + f)
  z = s * s
  w = z * z
  odd = 0.1479819860511658591
  odd = odd * w + 0.1818357216161805012
  odd = odd * w + 0.2857142874366239149
  odd = odd * w + 0.6666666666666735130
  even = 0.1531383769920937332
  even = even * w + 0.2222219843214978396
  even = even * w + 0.3999999999940941908
  half = 0.5 * f * f
  r = w * even + z * odd
  give k * 0.693147180369123816490 - ((half - (s * (half + r) + k * 0.000000000190821492927058770002)) - f)

-- a below 0 has only whole powers, and 0 none below 0: steps.lua has asked
teach power a b
  r = 0
  if b is 0
    r = 1
  else if a is not 0
    sign = 1
    if a < 0
      a = 0 - a
      if b / 2 is not (floored (b / 2))
        sign = -1
    r = sign * (natural (b * (logged a)))
  give r

-- log 1000 10 is 3, not 2.9999999999999996: 4 times the last digit of a number
teach based n base
  r = (logged n) / (logged base)
  near = floored (r + 0.5)
  size = r * 0.00000000000000088817841970012523
  if size < 0
    size = 0 - size
  d = r - near
  if d <= size and d >= 0 - size
    r = near
  give r

-- up to 45 degrees by the sine, from there by the cosine, so sine 180 is 0 and sine 90 is 1
teach sine x
  d = x - 360 * (floored (x / 360))
  sign = 1
  if d >= 180
    d = d - 180
    sign = -1
  if d > 90
    d = 180 - d
  if d <= 45
    y = d * 0.017453292519943295
    z = y * y
    r = 0.000000000158969099521155010221
    r = r * z - 0.0000000250507602534068634195
    r = r * z + 0.00000275573137070700676789
    r = r * z - 0.000198412698298579493134
    r = r * z + 0.00833333333332248946124
    r = r * z - 0.166666666666666324348
    r = y + y * z * r
  else
    y = (90 - d) * 0.017453292519943295
    z = y * y
    r = 0 - 0.0000000000113596475577881948265
    r = r * z + 0.00000000208757232129817482790
    r = r * z - 0.000000275573143513906633035
    r = r * z + 0.0000248015872894767294178
    r = r * z - 0.00138888888888741095749
    r = r * z + 0.0416666666666666019037
    r = 1 - (0.5 * z - z * z * r)
  give sign * r

-- the hyperbolic tangent. Near 0 by its Taylor series, or its last digits would be lost. From 22 on it is 1
teach softened x
  a = x
  if x < 0
    a = 0 - x
  if a > 22
    r = 1
  else if a < 0.05
    z = a * a
    r = 21844 / 6081075
    r = r * z - 1382 / 155925
    r = r * z + 62 / 2835
    r = r * z - 17 / 315
    r = r * z + 2 / 15
    r = r * z - 1 / 3
    r = a + a * z * r
  else
    e = natural (2 * a)
    r = (e - 1) / (e + 1)
  if x < 0
    r = 0 - r
  give r

-- with the sign of b, which isn't 0. 0.6 / 0.2 goes, but for the last digits
teach left a b
  r = a - b * (floored (a / b))
  size = a
  if a < 0
    size = 0 - a
  if size < 1
    size = 1
  size = size * SAME
  if size > UTMOST
    size = UTMOST
  if r <= size and r >= 0 - size
    r = 0
  d = r - b
  if d <= size and d >= 0 - size
    r = 0
  give r

-- to the nearest whole number. What is that close to one is meant as one, as in `based`
teach rounding x
  y = x + 0.5
  near = floored (y + 0.5)
  size = x * 0.00000000000000088817841970012523
  if size < 0
    size = 0 - size
  d = y - near
  r = floored y
  if d <= size and d >= 0 - size
    r = near
  give r

-- how much of the way to go in one sample, so that all above a pitch in Hz gets quieter. 2 pi times the pitch,
-- which isn't below 0: steps.lua has asked
teach part_of pitch rate
  give 1 - (natural (0 - 6.283185307179586 * pitch / rate))
]]

-- the words in it that it doesn't teach
local function word(name)
  return { name = name, value = true, least = 1, most = 1, wants = { "value" }, sound = name }
end
local APP = { words = { floored = word("floored"), doubled = word("doubled"), exponent = word("exponent") },
  values = {}, settings = {}, units = {}, hints = {}, given_hints = {} }

return { text = TEXT:gsub("SAME", SAME):gsub("UTMOST", UTMOST), app = APP }
end
