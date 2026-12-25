-- Plays the made Lua of a sound: the same input for everyone, knobs turned at their samples, and out come raw numbers. From the top folder:
--   lua apps/sound/tests/render.lua PROGRAM.tell RATE BLOCK TURNS OUT     Lua 5.3 or later. BLOCK is a number, or `any`: a different length each time
--   lua apps/sound/tests/render.lua --write                               writes bits.txt anew: read below when that is right
-- TURNS: `none`, `usual` (each knob two times, see `usual`), or KNOB@SAMPLE=VALUE with commas between. The first knob is 1, the first sample 0, a time
-- is in seconds, and a yes or no is 1 or 0. More than one turn at a sample: in the order in which they stand there.
-- OUT gets doubles, little end first: left and right of the first sample, then of the second.
--
-- This file defines what goes in and what the number in bits.txt is. play.cpp does the same in C++. All of it is made of + - * / and floor, so it is the
-- same everywhere. Half a second (LASTS), in four parts:
--   until 0.2 of it   clicks: at every sample whose number can be divided by floor(rate / 50) a 1 on the left, and floor(rate / 200) later a -0.5 on the right
--   until 0.5         a falling saw: `turned` begins at 0 and goes up by (440 - 600 * seconds) / rate, seconds counted from the beginning, and from 1 on
--                     1 is taken away. Left (turned * 2 - 1) * 0.6, right 0.3 minus that times 0.5
--   until 0.7         noise by Park and Miller: seed = seed * 16807 % 2147483647, first 1, one step for each side. seed / 2147483647 * 0.4 - 0.2
--   then              nothing
--
-- The number (`bits`): of each double, left and right in turn, sign, power of 2 and the 52 digits behind it, two halves of 26. h = (h * 16807 + part) %
-- 2147483647, for the upper half, the lower one, and the power + 1100 + (4000 if it is below 0). h begins at 1. A 0 has the parts 0, 0, 0.
-- bits.txt has one line for each program and rate: `echo 48000 123`, with the usual turns. It only changes when a sound is meant to come out differently:
-- another rule, another program. If a test says it differs and nobody wanted that, the code is wrong and not the list.
local LASTS = 0.5
local RATES = { 44100, 48000, 96000 }
local M, A = 2147483647, 16807
local floor, fmod = math.floor, math.fmod

local function input(rate)                                           -- the two sides, and how many samples there are
  local n = floor(rate * LASTS)
  local left, right = {}, {}
  local every, later = floor(rate / 50), floor(rate / 200)
  local one, two, three = floor(n * 0.2), floor(n * 0.5), floor(n * 0.7)
  local turned, seed = 0.0, 1.0
  for i = 0, n - 1 do
    local l, r = 0.0, 0.0
    if i < one then
      if fmod(i, every) == 0 then l = 1.0 end
      if fmod(i, every) == later then r = -0.5 end
    elseif i < two then
      turned = turned + (440.0 - 600.0 * (i / rate)) / rate
      if turned >= 1.0 then turned = turned - 1.0 end
      l = (turned * 2.0 - 1.0) * 0.6
      r = 0.3 - l * 0.5
    elseif i < three then
      seed = fmod(seed * A, M)
      l = seed / M * 0.4 - 0.2
      seed = fmod(seed * A, M)
      r = seed / M * 0.4 - 0.2
    end
    left[i + 1], right[i + 1] = l, r
  end
  return left, right, n
end
-- each knob to its most (a yes or no to no) a little after 0.3, and to a quarter of its way (to yes) a little after 0.6
local function usual(knobs, n)
  local r = {}
  for i, k in ipairs(knobs) do
    local yes = k.kind == "yes or no"
    r[#r + 1] = { knob = i, at = floor(n * 0.3) + 7 * i, value = yes and 0 or k.to }
    r[#r + 1] = { knob = i, at = floor(n * 0.6) + 11 * i, value = yes and 1 or k.from + (k.to - k.from) * 0.25 }
  end
  return r
end
-- What each knob is turned to before the first sample, and then `snap`: three quarters of its way, and a yes or no to no
local function begins(knobs)
  local r = {}
  for i, k in ipairs(knobs) do r[i] = k.kind == "yes or no" and 0 or k.from + (k.to - k.from) * 0.75 end
  return r
end
local function turns_of(text, knobs, n)
  if text == "none" then return {} elseif text == "usual" then return usual(knobs, n) end
  local r = {}
  for part in text:gmatch("[^,]+") do
    local i, at, value = part:match("^(%d+)@(%d+)=(%-?[%d.e-]+)$")
    if not i or not knobs[tonumber(i)] or not tonumber(value) then error("Turns are written like 1@4800=0.5 and there are " .. #knobs .. " knobs, and this is " .. part, 0) end
    r[#r + 1] = { knob = tonumber(i), at = tonumber(at), value = tonumber(value) }
  end
  return r
end
-- sound: what the made Lua gives. block: a number or "any". turns: as from `turns_of`. first: nothing, or as from `begins`. Gives left, right, and what was told: { [line] = text }
local function render(sound, rate, block, turns, left, right, first)
  local told = {}
  local play, n = sound.new(rate, told), #left
  for i, value in ipairs(first or {}) do play.turn(i, value + 0.0) end
  if first then play.snap() end
  local order = {}
  for i, t in ipairs(turns) do order[i] = { t = t, i = i } end
  table.sort(order, function(a, b) if a.t.at ~= b.t.at then return a.t.at < b.t.at end return a.i < b.i end)
  local out_left, out_right = {}, {}
  for i = 1, n do out_left[i], out_right[i] = 0.0, 0.0 end
  local from, k, seed = 1, 1, 7
  while from <= n do
    local length = block
    if block == "any" then seed = seed * A % M; length = 1 + seed % 700 end
    local to = math.min(n, from + length - 1)
    while from <= to do                                              -- a turn cuts the block, so it counts from its own sample on
      while order[k] and order[k].t.at + 1 <= from do play.turn(order[k].t.knob, order[k].t.value + 0.0); k = k + 1 end
      local till = order[k] and math.min(to, order[k].t.at) or to
      play.play(left, right, out_left, out_right, from, till)
      from = till + 1
    end
  end
  local said = {}
  for line, why in pairs(told) do if why ~= 0 then said[line] = sound.why[why] end end
  return out_left, out_right, said
end

local function parts(v)                                              -- the power of 2, and the two halves of the 52 digits behind it
  local e = 0
  while v >= 65536 do v = v / 65536; e = e + 16 end
  while v >= 2 do v = v / 2; e = e + 1 end
  while v < 1 / 65536 do v = v * 65536; e = e - 16 end
  while v < 1 do v = v * 2; e = e - 1 end
  local upper = (v - 1) * 67108864
  local high = floor(upper)
  return e, high, (upper - high) * 67108864
end
local function bits(left, right)
  local h = 1
  for i = 1, #left do for side = 1, 2 do
    local v = side == 1 and left[i] or right[i]
    local a, b, c = 0, 0, 0
    if v - v ~= 0 then error("sample " .. i .. " is no number") end
    if v ~= 0 then
      c, a, b = parts(v < 0 and -v or v)
      c = c + 1100 + (v < 0 and 4000 or 0)
    end
    h = fmod(h * A + a, M); h = fmod(h * A + b, M); h = fmod(h * A + c, M)
  end end
  return h
end
local R = { RATES = RATES, input = input, usual = usual, begins = begins, turns_of = turns_of, render = render, bits = bits, LIST = "apps/sound/tests/bits.txt" }
if not arg or not arg[0] or not arg[0]:find("render%.lua$") then return R end

local H = dofile("tests/host.lua")
H.out = print
dofile("tests/harness.lua")(H)
if arg[1] == "--write" then
  local lines = {}
  for _, path in ipairs(H.files("apps/sound/programs", ".tell")) do
    local sound = H.sound("sound", H.source(path))
    for _, rate in ipairs(RATES) do
      local left, right, n = input(rate)
      lines[#lines + 1] = ("%s %d %.0f"):format(path:match("([^/]+)%.tell$"), rate, bits(render(sound, rate, 64, usual(sound.knobs, n), left, right)))
    end
  end
  local f = assert(io.open(R.LIST, "wb"))
  f:write(table.concat(lines, "\n"), "\n"); f:close()
  print("wrote " .. R.LIST)
  return
end
local path, rate, block, turns, to = arg[1], tonumber(arg[2]), tonumber(arg[3]) or arg[3], arg[4], arg[5]
if not to or not rate or type(block) ~= "number" and block ~= "any" or not string.pack then
  print("lua apps/sound/tests/render.lua PROGRAM.tell RATE BLOCK TURNS OUT, on Lua 5.3 or later"); os.exit(1) end
local ok, line, text = H.compiler.compile(H.source(path), H.vocabulary("sound"))
if not ok then print(("line %d: %s"):format(line, text)); os.exit(1) end
local sound = H.sound("sound", H.source(path))
local left, right, n = input(rate)
local out_left, out_right, said = render(sound, rate, block, turns_of(turns, sound.knobs, n), left, right)
local f, r = assert(io.open(to, "wb")), {}
for i = 1, n do r[i] = string.pack("<dd", out_left[i], out_right[i]) end
f:write(table.concat(r)); f:close()
for l, why in pairs(said) do io.stderr:write(("line %d: %s\n"):format(l - sound.before, why)) end
print(("%.0f"):format(bits(out_left, out_right)))
