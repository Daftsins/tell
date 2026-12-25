-- What does a step of a sound cost? By hand, from the top folder: .luas/bin/lua5.4 apps/sound/tests/cost.lua
-- MOST in compiler/sound/steps.lua comes from it: as many steps as fill a whole core with one side at 48,000 samples a second.
-- Each kind of line stands in a sound many times, one below the other. Says the nanoseconds for one step of each, the dearest last.
local H = dofile("tests/host.lua")
H.out = print
dofile("tests/harness.lua")(H)
local TOP = "x = 0.3\ny = 0.7\nk = knob 0.5 0 1\non = yes\ntape = memory 1s\nevery sample\n  tape += sound\n"
local LINES = { sum = "x = x + y * 0.1 - x", kept = "x += 0.1", divide = "x = y / k", compare = "on = x < y", same = "on = x is y", past = "y = ago tape 300.3ms",
  sine = "y = sin (x * 100)", soft = "y = soft x", power = "y = (positive x) ^ 1.7", log = "y = log 5 2", follow = "y = follow 900", noise = "y = noise",
  whole = "y = rounded x", left = "y = remainder 7.3 2", biggest = "y = biggest (x, k, 0.2)", branch = "if on\n    x = 0.5\n  else\n    x = 0.6", loop = "repeat 5\n    x = y" }
local RATE, all = 48000, {}
for name, line in pairs(LINES) do
  local function made(times) return assert(H.compiler.compile(TOP .. ("  " .. line .. "\n"):rep(times), H.vocabulary("sound"))) and select(2, H.compiler.compile(TOP .. ("  " .. line .. "\n"):rep(times), H.vocabulary("sound"))).sound end
  local one = made(1).count
  local base = made(2).count - one
  local times = math.floor(400 / base)
  local function time(sound)
    local play = assert(H.load(sound.lua))().new(RATE, {}).play
    local a, b = {}, {}
    for i = 1, RATE do a[i], b[i] = math.sin(i / 9) * 0.5, 0.0 end
    local best = math.huge
    for _ = 1, 3 do
      local t = os.clock()
      play(a, a, b, b, 1, 4800)
      best = math.min(best, os.clock() - t)
    end
    return best / 4800 / 2
  end
  local many = made(times)
  all[#all + 1] = { name, (time(many) - time(made(1))) / (many.count - one) * 1e9, base }
end
table.sort(all, function(a, b) return a[2] < b[2] end)
for _, x in ipairs(all) do print(("%-8s %6.1f ns a step, %3d steps in a line"):format(x[1], x[2], x[3])) end
print(("%s: %d steps of the dearest fill a core"):format(_VERSION, math.floor(1e9 / RATE / all[#all][2])))
