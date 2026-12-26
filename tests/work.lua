-- how much work is a frame with 500 moving things, and a step with 500 that rest? Lua 5.4 only: <lua5.4> tests/work.lua     from the top folder
-- It counts Lua's own instructions, so it says the same on a busy computer as on one that rests. LuaJIT leaves out what it has
-- compiled. The program is the one of apps/games/tests/speed.lua, which says the milliseconds.
-- The limit: 4 ms a frame, at 3.79 ns for each instruction: 4.75 ms were 1.2528 million of them, measured 2026-12-24.
local LIMIT = 1055000
local EVERY, FRAMES = 100, 60                                        -- looks once in so many instructions
-- 500 things that rest, whose rule never comes true: what a step took in Tell 1.1 (9417250), measured 2026-12-26 with the same programs and the same
-- chance. It may be 2 % more: the time of one and the same program varies by that from run to run (0.654 to 0.672 ms, measured 2026-12-26)
local MORE, STEPS = 1.02, 100
local COIN = "coin\n  hp = 3\n  size = 10\n"
local AT_REST = {
  { "no rule", 11409, "repeat 500\n  make coin\n" .. COIN .. "  teach hit\n    hp -= 1\n" },
  { "`when` with a value of its own", 47867, "repeat 500\n  make coin\n" .. COIN .. "  when hp < 1\n    remove\n" },
  { "`when` with a setting", 48388, "repeat 500\n  make coin\n" .. COIN .. "  when size > 20\n    remove\n" },
  { "`when` with one that is worked out", 68701, "repeat 500\n  make coin\n" .. COIN .. "  when x > 2000\n    remove\n" },
  { "`when` with a word", 186410, "repeat 500\n  make coin anywhere\nplayer\n  color = blue\n" .. COIN .. "  when touches player\n    hp -= 1\n" },
}
-- Reading a long program: what 1.1 took for 400 and for 1600 lines, in thousands of instructions, measured 2026-12-26 with these programs. `most` is how
-- many times as much it may be. As much as in 1.1, but for what is noted since then, and each needs some for every line: where each text stands, which value
-- each line gives, and a sum of each block, so that a program can be replaced while it runs. A word has the most of that and is the shortest to read: 1.33
-- times, and a thing 1.11 times (measured the same day). # is a number of its own for each
local READ = {
  { "values and texts", 3806, 44777, most = 1, "score# = 0\nscore# += 5\nprint \"now {score#}\"\nif score# > 3\n  print \"more\"\n" },
  { "things", 1649, 10025, most = 1.15, "cat#\n  lives = 9\n  teach purr\n    lives -= 1\n" },
  { "rules", 3299, 36713, most = 1, "n# = 0\nwhen n# is 5\n  print n#\nevery 1s\n  n# += 1\n  print \"tick {n#}\"\n" },
  { "words", 1324, 5310, most = 1.4, "teach w# a\n  b = a * 2\n  give b + 1\nprint (w# 5)\n" },
}
-- 580 lines, and 20 with a remark that shows how to write it. Whether the shown line works is read once for all of them, and once more if some don't. The
-- first of each has no remark. How many times as much it may be: once, and as often again as it is read, and a tenth for the texts themselves
local SHOWN = {
  { "that works", "dice# = (random 1), 6", "dice# = random 1, 6", most = 2.1 },
  { "that doesn't", "repeat 1\n  each 3 m\n    print 1", "repeat 1\n  each 3 s\n    print 1", most = 3.1 },
  { "that would make another one wrong", "teach w# way a\n  print a\nw# 1 2", "teach w# with a\n  print a\nw# 1 2", most = 2.1 },
}
if _VERSION ~= "Lua 5.4" then print("FAIL work: this counts on Lua 5.4, and here is " .. _VERSION) os.exit(1) end

local H = dofile("tests/host.lua"); dofile("tests/harness.lua")(H)
function H.guard(T) return T end                                    -- the look of the tests at each value isn't Tell's work
local looks, create, bad = 0, coroutine.create, false
local function look() looks = looks + 1 end
function coroutine.create(fn)                                        -- each has a count of its own
  local co = create(fn)
  debug.sethook(co, look, "", EVERY)
  return co
end
local function wrong(text) print("FAIL work: " .. text); bad = true end
-- how much a step of that program takes, and how many things there are
local function work_of(run, T, hears, source, steps)
  function hears.problem(line, text) wrong(("line %s: %s"):format(tostring(line), text)) end
  assert(run:start(source))
  run:step()
  local before = #T.things
  debug.sethook(look, "", EVERY); looks = 0
  for _ = 1, steps do run:step() end
  debug.sethook()
  return math.floor(looks * EVERY / steps), before
end

local run, T, hears = H.fresh(7, "games")
local each, before = work_of(run, T, hears, dofile("apps/games/tests/speed.lua"), FRAMES)
print(("work: %d instructions a frame with %d things, and %d are allowed"):format(each, before, LIMIT))
if before < 450 then wrong("that are too few things to say anything") end
if each > LIMIT then wrong("it is more than 4 ms") end
-- the chance with which 1.1 was measured, so the coins lie where they lay then
local function chance_of(s) return function(a, b)
  s = (s * 16807) % 2147483647
  if not a then return s / 2147483647 end
  if not b then a, b = 1, a end
  return a + s % (b - a + 1)
end end
for _, p in ipairs(AT_REST) do
  local name, was, source = p[1], p[2], p[3]
  local r, insides, all = H.open("games", { chance = chance_of(1) })
  local now, count = work_of(r, insides, all, source, STEPS)
  print(("work: %d instructions a step with 500 things at rest, %s: %+.1f %% of Tell 1.1"):format(now, name, (now / was - 1) * 100))
  if count < 500 then wrong("that are too few things to say anything") end
  local most = math.floor(was * MORE)
  if now > most then wrong(("%s: it is more than %d"):format(name, most)) end
end
local words = H.vocabulary("library")
local function many(block, lines, before)
  local all = { before }
  local n = select(2, block:gsub("\n", ""))
  for i = 1, math.floor(lines / n) do all[#all + 1] = block:gsub("#", i) end
  return table.concat(all)
end
local function reading(source)                                       -- in thousands
  looks = 0
  debug.sethook(look, "", EVERY)
  local ok, line, text = H.compiler.compile(source, words)
  debug.sethook()
  if not ok then wrong(("line %d: %s"):format(line, text)) end
  return looks * EVERY / 1000, ok and #line.remarks
end
for _, p in ipairs(READ) do for i, lines in ipairs { 400, 1600 } do
  local now, was = reading(many(p[4], lines)), p[i + 1]
  print(("work: %.0f thousand instructions to read %d lines, %s: %.2f times Tell 1.1"):format(now, lines, p[1], now / was))
  if now > was * p.most then wrong(("%s: it is more than %.2f times"):format(p[1], p.most)) end
end end
for _, p in ipairs(SHOWN) do
  local before = many('s# = 0\ns# += 1\nprint "now {s#}"\nprint 5\n', 580)
  local without, none = reading(before .. many(p[2] .. "\n", 20 * select(2, (p[2] .. "\n"):gsub("\n", ""))))
  local with, all = reading(before .. many(p[3] .. "\n", 20 * select(2, (p[3] .. "\n"):gsub("\n", ""))))
  print(("work: 20 remarks that show a line %s: %.2f times the same without a remark"):format(p[1], with / without))
  if none ~= 0 or all ~= 20 then wrong(("%s remarks and %s"):format(tostring(none), tostring(all))) end
  if with > without * p.most then wrong(("%s: it is more than %.1f times"):format(p[1], p.most)) end
end
os.exit(bad and 1 or 0)
