-- Live against C++: the Lua side of test.sh, on Lua 5.4. From the top folder:
--   compare.lua live OUT RATE NAME PROGRAM.tell    plays it as while it is tuned. OUT gets NAME-RATE.raw (the usual turns), NAME-RATE-snap.raw (the same, and each
--                                                  knob begins somewhere else, see `begins` in render.lua), NAME-RATE-knobN.raw (one turn of that
--                                                  knob) and NAME-RATE.turns (where that was, for play.cpp). Looks that it is the same however it is cut into blocks,
--                                                  and that each turn is heard in its block
--   compare.lua phrase OUT NAME PROGRAM.tell       what goes in is OUT/phrase.raw, at 48,000: gives OUT/NAME-phrase.raw
--   compare.lua same LIVE MADE NAME...             is each file of LIVE there in MADE, bit for bit?
--   compare.lua table RESULTS NAME...              the table of all lines in RESULTS. Ends with 1 if one of them is wrong or missing
-- Every line that comes out is CHECK NAME ok, CHECK NAME FAIL and why, or CHECK NAME NOTE and what is no mistake but not proven either.
local R = dofile("apps/sound/tests/render.lua")
local H = dofile("tests/host.lua")
local BLOCK = 512                                                    -- for the turns: a usual one of a DAW
-- Where a knob is turned: a little behind the middle of the block that is there after so much of the half second, and to its most (yes to no). There the saw
-- sounds, and in an echo already what sounded before. A program for which that is no good place says a better one in a note of its own:
--   -- The test turns NAME after 60%, to 0.25
--   -- The test turns NAME after 45%, to 0.9, with OTHER at 0.001        what is only heard in the next echo needs a short one
local PLACE, NOTE = 0.45, "%-%- The test turns (%S+) after (%d+)%%, to (%-?[%d.]+)([^\n]*)"

-- In a person's own program (none of programs/) a knob may have no note and still not be heard there. Then these are tried too: after how much, and to its most
-- or its least. Is it heard at none of them, then that is said, and it isn't a mistake
local OTHERS = { 0.05, 0.25, 0.35, 0.55, 0.65 }

local function raw(left, right)
  local r = {}
  for i = 1, #left do r[i] = string.pack("<dd", left[i], right[i]) end
  return table.concat(r)
end
local function put(path, text) local f = assert(io.open(path, "wb")); f:write(text); assert(f:close()) end
local function said(check, name, wrong, note)
  print(("%s %s %s"):format(check, name, wrong and "FAIL " .. wrong or note and "NOTE " .. note or "ok"))
  return not wrong
end
-- the first sample that isn't the same, from there to there, or nil
local function differs(a, b, from, to)
  if a == b then return nil end
  for at = (from or 0) * 16 + 1, math.min(to and to * 16 or #a, #a), 8 do
    if a:sub(at, at + 7) ~= b:sub(at, at + 7) then
      if at + 7 > #b then return "the C++ ended sooner" end
      local v, w = string.unpack("<d", a, at), string.unpack("<d", b, at)
      return ("sample %d on the %s: %.17g and %.17g, %.3g apart"):format((at - 1) // 16, (at - 1) % 16 == 0 and "left" or "right", v, w, math.abs(v - w))
    end
  end
  return #a ~= #b and "one is longer than the other" or nil
end
local function sound_of(path)
  dofile("tests/harness.lua")(H)
  -- `use` too, so not only the text of this one file
  local tell = dofile("tell.lua")
  local folder, name = tell.split(path)
  local program, line, text = tell.compile({ apps = { "sound" }, folder = folder, name = name }, H.source(path))
  if not program or not program.sound then error(("%s: line %s: %s"):format(path, tostring(line), tostring(text)), 0) end
  local sound = assert(load(program.sound.lua, "=sound"))()
  sound.names = {}
  for i, k in ipairs(program.sound.knobs) do sound.names[i] = k.name end
  return sound
end

local DO = {}
function DO.live(out, rate, name, path)
  rate = math.tointeger(tonumber(rate))
  local sound = sound_of(path)
  local left, right, n = R.input(rate)
  local function played(turns, block) return raw(R.render(sound, rate, block, turns, left, right)) end
  local usual, wrong = R.usual(sound.knobs, n), nil
  local whole = played(usual, 64)
  put(("%s/%s-%d.raw"):format(out, name, rate), whole)
  put(("%s/%s-%d-snap.raw"):format(out, name, rate), raw(R.render(sound, rate, 64, usual, left, right, R.begins(sound.knobs))))
  for _, block in ipairs { 1, 511, 512, "any" } do
    local d = differs(whole, played(usual, block))
    if d and not wrong then wrong = ("live, at %d in blocks of 64 and of %s: %s"):format(rate, block, d) end
  end
  local fine = said("cut", name, wrong)
  wrong = nil
  local plain, turns, noted, number = played({}, BLOCK), {}, {}, {}
  for i, k in ipairs(sound.names) do number[k:lower()] = i end
  for knob, after, value, rest in H.source(path):gmatch(NOTE) do
    local other, stands = rest:match("^, with (%S+) at (%-?[%d.]+)")
    noted[knob:lower()] = { after = after / 100, value = tonumber(value), other = other and number[other:lower()], stands = tonumber(stands) }
    if other and not number[other:lower()] then wrong = ("a note turns `%s`, and there is no such knob"):format(other) end
  end
  local function turned(i, after, value, first)                      -- where, how it sounds without it and with it, and whether it is heard in its block
    local at = math.floor(n * after) // BLOCK * BLOCK + BLOCK // 2 + 11
    local without = first and played({ first }, BLOCK) or plain
    local with = played({ { knob = i, at = at, value = value }, first }, BLOCK)
    return at, without, with, differs(without, with, at, (at // BLOCK + 1) * BLOCK) ~= nil, value
  end
  local unheard
  for i, k in ipairs(sound.knobs) do
    local note = noted[sound.names[i]:lower()]
    noted[sound.names[i]:lower()] = nil
    local most = k.kind == "yes or no" and 0 or k.to
    local first = note and note.other and { knob = note.other, at = 0, value = note.stands }
    local at, without, with, heard, value = turned(i, note and note.after or PLACE, note and note.value or most, first)
    if not heard and not note and not path:find("apps/sound/programs/", 1, true) then
      for _, after in ipairs(OTHERS) do for _, v in ipairs { most, k.kind == "yes or no" and 1 or k.from } do
        if not heard then at, without, with, heard, value = turned(i, after, v) end
      end end
      if not heard then unheard = sound.names[i] .. " isn't heard at once" end
    elseif not heard then wrong = wrong or ("live, `%s` at %d isn't heard in the block in which it is turned"):format(sound.names[i], rate) end
    local before = differs(without, with, 0, at)
    if before then wrong = wrong or ("live, `%s` at %d is heard before it is turned: %s"):format(sound.names[i], rate, before) end
    put(("%s/%s-%d-knob%d.raw"):format(out, name, rate, i), with)
    turns[i] = ("%d %d %d %.17g %d %d %.17g %d\n"):format(rate, i - 1, at, value, BLOCK, first and first.knob - 1 or -1, first and first.value or 0, heard and 1 or 0)
  end
  for knob in pairs(noted) do wrong = wrong or ("a note turns `%s`, and there is no such knob"):format(knob) end
  put(("%s/%s-%d.turns"):format(out, name, rate), table.concat(turns))
  return said("turn", name, wrong, unheard) and fine
end
function DO.phrase(out, name, path)
  local text, left, right = H.source(out .. "/phrase.raw"), {}, {}
  for i = 1, #text // 16 do left[i], right[i] = string.unpack("<dd", text, i * 16 - 15) end
  put(("%s/%s-phrase.raw"):format(out, name), raw(R.render(sound_of(path), 48000, BLOCK, {}, left, right)))
  return true
end
function DO.same(live, made, ...)
  local all = true
  for _, name in ipairs { ... } do
    local wrong, many = nil, 0
    for _, path in ipairs(H.files(live, ".raw")) do
      local file = path:match("[^/]*$")
      if file:match("^(.-)%-") == name then
        many = many + 1
        local other = H.expected(made .. "/" .. file)
        local d = not other and "there is none from the C++" or differs(H.source(path), other)
        if d and not wrong then wrong = file:gsub("%.raw$", "") .. ", live and C++: " .. d end
      end
    end
    all = said("same", name, wrong or many == 0 and "nothing was compared" or nil) and all
  end
  return all
end
-- what stands on top of a column, and the checks that belong to it: each of them has to have looked at each program
local COLUMNS = { { "live = C++", "same", "cut", "mode" }, { "played = bounced", "pace" }, { "a turn is heard in its block", "turn" }, { "memory asked for", "memory" },
  { "Tell can't be read in it", "release" } }
function DO.table(path, ...)
  local got, notes, all = {}, {}, true
  for line in io.lines(path) do
    local check, name, rest = line:match("^(%S+) (%S+) (.*)$")
    if check then
      local key = check .. " " .. name
      if rest:find("^NOTE ") then notes[key] = rest:sub(6)
      elseif rest ~= "ok" then got[key] = rest:gsub("^FAIL ", "") elseif not got[key] then got[key] = "ok" end
    end
  end
  local heads, why = { ("%-10s"):format("") }, {}
  for i, c in ipairs(COLUMNS) do heads[i + 1] = c[1] end
  print(table.concat(heads, "  "))
  for _, name in ipairs { ... } do
    local row = { ("%-10s"):format(name) }
    for _, c in ipairs(COLUMNS) do
      local cell = c[2] == "memory" and "0" or "yes"
      for k = 2, #c do
        local is = got[c[k] .. " " .. name] or "it was not looked at"
        if notes[c[k] .. " " .. name] then cell = "not all"; why[#why + 1] = ("%s, %s: %s"):format(name, c[1], notes[c[k] .. " " .. name]) end
        if is ~= "ok" then cell, all = "NO", false; why[#why + 1] = ("%s, %s: %s"):format(name, c[1], is) end
      end
      row[#row + 1] = ("%-" .. #c[1] .. "s"):format(cell)
    end
    print((table.concat(row, "  "):gsub("%s+$", "")))
  end
  for _, line in ipairs(why) do print(line) end
  return all
end
if not DO[arg[1]] then print("compare.lua live, phrase, same or table: see on top of it"); os.exit(2) end
os.exit(DO[arg[1]](table.unpack(arg, 2)) and 0 or 1)
