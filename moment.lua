-- A moment: when something is due, counted from the beginning of a program. It is two numbers: `at`, whole flicks, and
-- `rest`, what is over, from -0.5 to under 0.5 of one. So adding the same length again and again never drifts, however
-- it is cut: the rest isn't lost, and small errors don't add up on a big number. What is due compares only `at`.
-- Small and pure: numbers in, numbers out.
-- A flick is 1/705,600,000 of a second (github.com/facebookarchive/Flicks). Whole numbers of them are 1/60 s, 1 ms, and
-- one sample at 44.1, 48, 88.2, 96, 176.4 and 192 kHz. A double counts them exactly for 147 days (2 ^ 53).
local floor = math.floor
local SECOND = 705600000

-- `+ 0.0`: whole numbers in Lua 5.3 and later would wrap round, and those are never meant here
local function whole(flicks) return floor(flicks + 0.5) + 0.0 end    -- the nearest one
local function flicks(seconds) return seconds * SECOND end           -- of a length: with what is over
-- The moment so many flicks later: at, rest. A length above 0 takes one flick at least, so time always goes on
local function later(at, rest, length)
  if length > 0 and length < 0.5 then length = 1 end
  local sum = rest + length
  local more = floor(sum + 0.5)
  return at + more, sum - more
end
local function seconds(at, rest) return (at + rest) / SECOND end
return { SECOND = SECOND, whole = whole, flicks = flicks, later = later, seconds = seconds }
