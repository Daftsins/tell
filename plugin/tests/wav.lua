-- The WAV files of the tests with REAPER. From the top folder, on Lua 5.3 or later:
--   wav.lua make IN WAV       of what input.lua writes, at 48,000: 32 bit floats, two channels. Says how many seconds
--   wav.lua samples WAV OUT   only the samples, without what stands around them
local what, from, to = arg[1], arg[2], arg[3]
local f = assert(io.open(from, "rb"))
local s = f:read("a")
f:close()
local out
if what == "make" then
  local r = {}
  for i = 1, #s, 8 do r[#r + 1] = string.pack("<f", (string.unpack("<d", s, i))) end
  local all = table.concat(r)
  out = table.concat { "RIFF", string.pack("<I4", 36 + #all), "WAVEfmt ",
    string.pack("<I4I2I2I4I4I2I2", 16, 3, 2, 48000, 48000 * 8, 8, 32), "data", string.pack("<I4", #all), all }
  print(("%.17g"):format(#all / 8 / 48000))
else
  local at = 13
  while at < #s and not out do
    local id, n = s:sub(at, at + 3), string.unpack("<I4", s, at + 4)
    if id == "data" then out = s:sub(at + 8, at + 7 + n) end
    at = at + 8 + n + n % 2
  end
end
f = assert(io.open(to, "wb"))
f:write(out or os.exit(1))
f:close()
