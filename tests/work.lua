-- how much work is a frame with 500 moving things? Lua 5.4 only: <lua5.4> tests/work.lua     from the top folder
-- It counts Lua's own instructions, so it says the same on a busy computer as on one that rests. LuaJIT leaves out what it has
-- compiled. The program is the one of apps/games/tests/speed.lua, which says the milliseconds.
-- The limit: 4 ms a frame, at 3.79 ns for each instruction: 4.75 ms were 1.2528 million of them, measured 2026-12-24.
local LIMIT = 1055000
local EVERY, FRAMES = 100, 60                                        -- looks once in so many instructions
if _VERSION ~= "Lua 5.4" then print("FAIL work: this counts on Lua 5.4, and here is " .. _VERSION) os.exit(1) end

local H = dofile("tests/host.lua"); dofile("tests/harness.lua")(H)
local run, T, hears = H.fresh(7, "games")
local looks, create = 0, coroutine.create
local function look() looks = looks + 1 end
function coroutine.create(fn)                                        -- each has a count of its own
  local co = create(fn)
  debug.sethook(co, look, "", EVERY)
  return co
end
hears.problem = function(line, text) print(("FAIL work: line %s: %s"):format(tostring(line), text)) os.exit(1) end
assert(run:start(dofile("apps/games/tests/speed.lua")))
run:step()
local before = #T.things
debug.sethook(look, "", EVERY); looks = 0
for _ = 1, FRAMES do run:step() end
debug.sethook()
local each = math.floor(looks * EVERY / FRAMES)
print(("work: %d instructions a frame with %d things, and %d are allowed"):format(each, before, LIMIT))
if before < 450 then print("FAIL work: that are too few things to say anything") os.exit(1) end
if each > LIMIT then print("FAIL work: it is more than 4 ms") os.exit(1) end
