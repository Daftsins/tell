-- by hand, from the top folder:  lua apps/games/tests/life.lua some.tell     the lists of a program, every half second
local tell = dofile("tell.lua")
local run = tell.open { apps = { "games" } }
local T = run.next                                                   -- its insides, which only tests may look into
print(run:start(dofile("files.lua").read(arg[1])))
local function snap() local r = {} for k, v in pairs(T.main) do if T.is_list(v) then r[#r+1] = k .. " = " .. T.text(v) end end table.sort(r) return table.concat(r, "\n  "):sub(1,400) end
for g = 0, 4 do print("t=" .. g*0.5, snap(), table.concat(run:look("shows"), " | ")); run:go_to((g + 1) * 0.5 * tell.SECOND) end
