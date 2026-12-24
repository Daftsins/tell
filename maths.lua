-- The sums that computers and Lua versions may do a little differently, and chance: here, and nowhere else in Tell or
-- in an app. Whoever runs Tell may put functions of their own in the place of these (`T.maths`), and every program
-- follows. `+ - * /`, `floor` and `fmod` come out the same everywhere, so they stand where they are needed.
-- Angles are in radians. What Tell promises about a sum, like `cos 90` being 0, stands with the word.

-- Ten times 0.1 is 0.99999999999999989, and Tell shows 1. So what differs only in the last digits of a double is the
-- same: one part in a million millions, some thousand sums worth of a double's own error (2 ^ -53).
-- never more than a millionth: with big numbers half is still half
local function slack(size) return math.min(1e-12 * math.max(1, size), 1e-6) end
local function level(a, b)
  if a == b then return true end
  local d = a - b
  if (d < 0 and -d or d) > slack(math.max(math.abs(a), math.abs(b))) or d - d ~= 0 then return false end
  return a ~= math.floor(a) or b ~= math.floor(b)                    -- two whole numbers are exact, however big
end
return {
  power = function(a, b) return a ^ b end,
  root = math.sqrt, log = math.log,                                  -- log: the natural one
  sin = math.sin,
  angle = math.atan2 or math.atan,                                   -- angle(y, x): of the way to that point
  slack = slack,                                                     -- how far apart two numbers of a size are the same
  level = level,                                                     -- are they the same?
  chance = math.random,                                              -- from 0 to under 1; (6): 1 to 6; (2, 6): 2 to 6
}
