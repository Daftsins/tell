-- What the tests play into a plugin, as doubles, left and right in turn: `input` of apps/sound/tests/render.lua. That
-- one says what it is. From the top folder, on Lua 5.3 or later: input.lua RATE OUT [LEVEL]
-- With a LEVEL it is 1000 samples of that number
arg[0] = "plugin/tests/input.lua"                                    -- not render.lua, so that one only gives its parts
local left, right, n = dofile("apps/sound/tests/render.lua").input(tonumber(arg[1]))
local r = {}
local level = tonumber(arg[3])
for i = 1, level and 1000 or n do r[i] = string.pack("<dd", level or left[i], level or right[i]) end
local f = assert(io.open(arg[2], "wb"))
f:write(table.concat(r)); f:close()
