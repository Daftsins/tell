-- What plugin/make.lua makes of a sound and its settings. For make.sh: <lua> plugin/tests/make.lua LUA EMPTY_FOLDER
local LUA, D = arg[1], arg[2]
local count, failed = 0, 0
local function check(what, got, wanted)
  count = count + 1
  if got ~= wanted then
    failed = failed + 1
    print(("FAIL make: %s\n  got    %s\n  wanted %s"):format(what, tostring(got), tostring(wanted)))
  end
end
local function put(name, text) local f = assert(io.open(D .. "/" .. name, "wb")); f:write(text); f:close() end
local function get(name)
  local f = io.open(D .. "/" .. name, "rb")
  if not f then return nil end
  local s = f:read("*a"); f:close(); return s
end
local function make(more)                                            -- what it said, and "0" or "1" how it ended
  local p = io.popen(('"%s" plugin/make.lua "%s/sound.tell" "%s/settings.txt" "%s/out" %s 2>&1; echo "=$?"'):format(
    LUA, D, D, D, more or ""))
  local said = p:read("*a"); p:close()
  return said:match("^(.-)\n?=(%d+)\n$")
end
local NOTES = "-- one\n-- two\n"
local function settings(text) put("settings.txt", NOTES .. text) end
local function sound(knobs, body)
  put("sound.tell", knobs .. "every sample\n" .. (body or "  sound *= 1") .. "\n")
end
local function places()                                            -- "gap:0, again:1", each with the number of its knob
  local h, r, knob = get("out/settings.h"), {}, {}
  for n in h:match("knob_of%[%] = {(.-)}"):gmatch("%-?%d+") do knob[#knob + 1] = n end
  for row in h:match("params%[%] = {\n(.-)};\n"):gmatch("[^\n]+") do
    local id = row:match('^    {"(.-)"')
    if id then r[#r + 1] = id .. ":" .. knob[#r + 1] .. (row:find("false, true}") and " hidden" or "") end
  end
  return table.concat(r, ", ")
end
local function row(id) return (get("out/settings.h"):match('\n    ({"' .. id:gsub("%p", "%%%0") .. '".-}),?}?;?\n')) end
local function list(name) return get("out/settings.h"):match(name .. "%[%] = {(.-)}") end

-- ---------------------------------------------------------------- places
local GAP, AGAIN, ON = "gap = knob 300ms 20ms 1s\n", "again = knob 40% 0% 90%\n", "on = knob yes\n"
local ALL = "gap time ms = 300\nagain number % = 40\n"
settings(ALL)
sound(GAP .. AGAIN); check("two knobs", make() .. places(), "gap:0, again:1")
sound(AGAIN .. GAP); check("in another order", make() .. places(), "gap:1, again:0")
sound(AGAIN); check("one is gone", make() .. places(), "gap:-1 hidden, again:0")
check("a hidden place holds any number", row("gap"),
  '{"gap", "gap", "", -1073741824.0f, 1073741824.0f, float(300.0), 0, nullptr, nullptr, 0, false, true}')
sound(GAP .. AGAIN); check("it is back", make() .. places(), "gap:0, again:1")
sound(GAP .. ON .. AGAIN)
local said, ended = make()
check("a new one in a release", said .. " " .. ended,
  "`on` isn't in settings.txt yet. Build the tuning build once, or DAWs can't find it again. 1")
check("and nothing is made", places(), "gap:0, again:1")
check("nor written", get("settings.txt"), NOTES .. ALL)
check("a new one in the middle, while tuning", make("--add") .. places(), "gap:0, again:2, on:1")
check("goes to the end of the file", get("settings.txt"), NOTES .. ALL .. "on yes = 1\n")
check("and then in a release too", make() .. places(), "gap:0, again:2, on:1")
sound("gap = knob 3 1 5\n" .. AGAIN)
check("another kind", make("--add") .. places(), "gap:-1 hidden, again:1, on:-1 hidden, gap.number:0")
sound(AGAIN .. GAP)
check("the first kind again", make() .. places(), "gap:1, again:0, on:-1 hidden, gap.number:-1 hidden")
sound("GAP = knob 300ms 20ms 1s\n" .. AGAIN)
check("capitals don't matter", make() .. places(), "gap:0, again:1, on:-1 hidden, gap.number:-1 hidden")
settings("gap time ms = 300"); sound(GAP .. AGAIN); make("--add")
check("a file without an end of its last line", get("settings.txt"), NOTES .. ALL)
settings(ALL); sound("gap = knob 0.1234s 20ms 1s\n" .. AGAIN)
make(); check("another first value, in a release", get("settings.txt"), NOTES .. ALL)
make("--add"); check("and while tuning", get("settings.txt"), NOTES .. "gap time ms = 123.4\nagain number % = 40\n")
sound(AGAIN); make("--add")
check("it stays when the knob is gone", row("gap"):match("1073741824.0f, float%b()") .. " " .. get("settings.txt"),
  "1073741824.0f, float(123.40000000000001) " .. NOTES .. "gap time ms = 123.4\nagain number % = 40\n")
settings("on yes = 1\r\n"); sound(""); make(); check("a yes that is gone", row("on"):match("1.0f, 1.0f") ~= nil, true)
sound("on = knob no\n"); make("--add"); check("the end of a line stays", get("settings.txt"), NOTES .. "on yes = 0\r\n")
sound(GAP .. AGAIN); os.remove(D .. "/settings.txt")
check("no file yet, in a release", (make()),
  "`gap` isn't in settings.txt yet. Build the tuning build once, or DAWs can't find it again.")
make("--add")
local two = get("settings.txt") or ""
check("no file yet, while tuning", two:gsub("^%-%- [^\n]+\n%-%- [^\n]+\n%-%- [^\n]+\n", ""), ALL)
for text, wrong in pairs {
  ["gap thyme = 3"] = "3: a line is a name, then `number`, `number %`, `time ms`, `time s` or `yes`, and `= 5`.",
  ["gap time = 3"] = "3: a line is a name, then `number`, `number %`, `time ms`, `time s` or `yes`, and `= 5`.",
  ["gap time ms"] = "3: a line is a name, then `number`, `number %`, `time ms`, `time s` or `yes`, and `= 5`.",
  ["gap time ms = 3\nGap time s = 3"] = "4: `Gap` is in here twice." } do
  settings(text .. "\n")
  check("settings.txt with " .. text, table.concat({ make() }, " "), "settings.txt:" .. wrong .. " 1") end

-- ---------------------------------------------------------------- what a DAW shows
settings("gap time ms = 1\nlong_gap time s = 1\nagain number % = 1\npitch number = 1\n"
  .. "on yes = 0\noff yes = 0\nplain number = 1\n")
sound(GAP .. "long_gap = knob 1s 0s 2s\n" .. AGAIN .. "pitch = knob 1000 20 20000\n" .. ON
  .. "off = knob no\nplain = knob -3 -10 10\n")
check("all sorts", table.concat({ make() }, " "), " 0")
check("a time up to 1s", row("gap"):sub(1, 70),
  '{"gap", "gap", "ms", float(20.0), float(1000.0), float(300.0), 0, null')
check("a longer one, and its label", row("long_gap"):sub(1, 60),
  '{"long_gap", "long gap", "s", float(0.0), float(2.0), float(')
check("a %", row("again"):sub(1, 62), '{"again", "again", "%", float(0.0), float(90.0), float(40.0), ')
sound("gap = knob 300ms 20ms 2s\nlong_gap = knob 1s 0s 1s\nagain = knob 0.4 0 0.9\n"); make()
check("a longer gap keeps its unit", row("gap"):sub(1, 71),
  '{"gap", "gap", "ms", float(20.0), float(2000.0), float(300.0), 0, nullp')
check("a shorter one too", row("long_gap"):sub(1, 60), '{"long_gap", "long gap", "s", float(0.0), float(1.0), float(')
check("and one typed without its %", row("again"):sub(1, 62),
  '{"again", "again", "%", float(0.0), float(90.0), float(40.0), ')
sound(GAP .. "long_gap = knob 1s 0s 2s\n" .. AGAIN .. "pitch = knob 1000 20 20000\n" .. ON
  .. "off = knob no\nplain = knob -3 -10 10\n"); make()
check("many times the least", row("pitch"):match("gsdf.*"),
  "gsdf::skewForCentre(float(20.0), float(20000.0), float(std::sqrt(20.0 * 20000.0)))}")
check("yes", row("on"), '{"on", "on", "", 0.0f, 1.0f, 1.0f, 2, nullptr, no_yes, 2, true, false}')
check("no", row("off"), '{"off", "off", "", 0.0f, 1.0f, 0.0f, 2, nullptr, no_yes, 2, true, false}')
check("kinds", list("kind_of"), "2, 3, 1, 0, 4, 4, 0")
check("first values", list("first_of"), "0.29999999999999999, 1.0, 0.40000000000000002, 1000.0, 1.0, 0.0, -3.0")
check("no memory", get("out/settings.h"):match("has_memory = (%a+)"), "false")
sound(GAP, "  sound += ago tape gap\n  tape += sound"); put("sound.tell", "tape = memory 1s\n" .. get("sound.tell"))
make(); check("a memory", get("out/settings.h"):match("has_memory = (%a+)"), "true")
check("the name of the struct",
  get("out/sound.h"):find("\nnamespace tell_made {\nstruct Sound {\n", 1, true) ~= nil, true)
sound("a = knob 1 1 1\n"); settings("a number = 1\n")
check("nowhere to turn it", (make()),
  "sound.tell:1: A DAW can't turn `a`: its least and its most are too near, or too big.")

-- ---------------------------------------------------------------- mistakes
settings(ALL)
put("sound.tell", GAP .. "\nevery sample\n  sound = soud * 2\n")
check("a wrong line", table.concat({ make() }, " "),
  "sound.tell:4: There is no `soud` here. Did you mean `sound`? 1")
put("more.tell", "x = 1\ny = z\n"); put("sound.tell", 'use "more"\nevery sample\n  sound *= x\n')
check("a wrong line in what it uses", (make()):match("^sound.tell:1: In `more`, line 2: ") ~= nil, true)
put("sound.tell", "x = 1\n")
check("no sound", (make()), "sound.tell:1: This is no sound: it has no line `every sample` with lines under it.")

-- ---------------------------------------------------------------- remarks
local GIAN = "`gian` gets a value, but nothing ever uses it. Did you mean `gain`?"
put("sound.tell", "gain = 1\ngian = 2\nevery sample\n  sound *= gain\n"); os.remove(D .. "/out/sound.h")
check("a remark stops nothing", table.concat({ make() }, " "), "sound.tell:2: remark: " .. GIAN .. " 0")
check("and the sound is made", get("out/sound.h"):find("struct Sound {", 1, true) ~= nil, true)
do
  local take = dofile("plugin/take.lua")(".", {})
  local function told(source)
    local r = {}
    for i, x in ipairs(take.tuned(D .. "/sound.tell", source).remarks or { { text = "none" } }) do
      r[i] = table.concat({ tostring(x.line), tostring(x.from), tostring(x.to), x.text }, " ") end
    return table.concat(r, " | ")
  end
  check("while tuning, with its letters", told(get("sound.tell")), "2 1 4 " .. GIAN)
  check("behind the mark at the very beginning",
    told("\239\187\191gian = 2\ngain = 1\nevery sample\n  sound *= gain\n"), "1 4 7 " .. GIAN)
  put("tools.tell", "-- one\nteach half with x\n  give x * 0.5\n")
  check("in a file of `use`", told('n = 1\nuse "tools"\nevery sample\n  sound = (half 1 sound) * n\n'),
    "2 nil nil In `tools`, line 2: `with` is a value here, and nothing uses it.")
  check("a right one has none", told("gain = 1\nevery sample\n  sound *= gain\n"), "")
  check("nor has a wrong one", told("gain = 1\ngian = 2\nevery sample\n  sound *= gani\n"), "nil nil nil none")
end

-- ---------------------------------------------------------------- parts
local WORD = [[return { name = "%s", kit = 2, uses = { "%s" }, setup = function(app)
  app.word { name = "%s", help = "Does it.", example = "sound = %s sound", takes = { { "number", "number" } },
    gives = "number", sound = "own part", made_of = "%s.h Part_%s", run = function() end } end }
]]
os.execute(('mkdir -p "%s/one" "%s/two"'):format(D, D))
put("one/words.lua", WORD:format("one", "sound", "gentle", "gentle", "a", "a")); put("one/a.h", "")
put("two/words.lua", WORD:format("two", "one", "rough", "rough", "b", "b"))
local ONE, TWO = ('--parts "%s/one"'):format(D), ('--parts "%s/two"'):format(D)
settings(""); sound("", "  sound = gentle sound")
check("a word of a part", table.concat({ make(ONE) }, " "), " 0")
check("a part may sound on", get("out/settings.h"):match("has_memory = (%a+)"), "true")
check("its header", get("out/sound.h"):find('\n#include "a.h"\n', 1, true) ~= nil, true)
check("without it", (make()):match("^sound.tell:2: There is no `gentle` here%.") ~= nil, true)
sound("", "  sound = rough (gentle sound)")
check("a header that isn't there", table.concat({ make(ONE .. " " .. TWO) }, " "),
  ("There is no b.h in %s/one or %s/two. 1"):format(D, D))
put("one/b.h", ""); check("it may be in the other folder", table.concat({ make(ONE .. " " .. TWO) }, " "), " 0")

-- ---------------------------------------------------------------- which letter is wrong, for the window while tuning
-- A word that looks at its text. A sound has no texts, so what uses one is told before it is found to be no sound
os.execute(('mkdir -p "%s/bells"'):format(D))
put("bells/words.lua", [[return { name = "bells", kit = 3, uses = { "sound" }, setup = function(app)
  app.word { name = "chime", help = "Rings.", example = 'chime "c e g"', run = function() end,
    takes = { { "bells", "text", check = function(text)
    for at, bell in text:gmatch("()(%S+)") do
      if not bell:find("^[a-g]$") and bell ~= "\195\169" then
        return "There is no bell `" .. bell .. "`.", at, at + #bell - 1
      end
    end
  end } } }
end }
]])
local take = dofile("plugin/take.lua")(".", { D .. "/bells" })
local function letters(source)                                       -- line, first and last, of both
  local program, line, _, from, to = take.sound(D .. "/sound.tell", source)
  local t = take.tuned(D .. "/sound.tell", source)
  local a = program and "right" or table.concat({ tostring(line), tostring(from), tostring(to) }, " ")
  local b = t.lua and "right" or table.concat({ tostring(t.line), tostring(t.from), tostring(t.to) }, " ")
  return a == b and a or a .. " but tuned " .. b
end
local RIGHT = "every sample\n  sound *= 1\n"
check("a wrong letter at the left edge", letters('chime "c x e"\n'), "1 10 10")
check("under a line", letters('n = 1\nevery 1s\n  chime "c xyz e"\n'), "3 12 14")
check("behind a letter of two bytes", letters('chime "\195\169 x"\n'), "1 11 11")
check("behind a tab", letters('every 1s\n\tchime "c x"\n'), "2 11 11")
check("behind the mark at the very beginning", letters('\239\187\191chime "c x"\n'), "1 13 13")
put("rings.tell", 'chime "c x"\n')
check("in a file of `use` there are none", letters('n = 1\nuse "rings"\n'), "2 nil nil")
check("(it is told)", select(3, take.sound(D .. "/sound.tell", 'n = 1\nuse "rings"\n')),
  "In `rings`, line 1: There is no bell `x`.")
check("nor for a mistake of Tell's own", letters('chime "c"\nx = darkre\n'), "2 nil nil")
check("nor in a sound, where no text is possible", letters('every sample\n  sound = chime "c x"\n'):match(" nil nil$"),
  " nil nil")
check("and a right one has none", letters(RIGHT), "right")

-- ---------------------------------------------------------------- only what has changed
local before = get("out/sound.h")
os.execute(('touch -t 200001010000 "%s/out/sound.h" "%s/out/settings.h"'):format(D, D))
make(ONE .. " " .. TWO)
local p = io.popen(('find "%s/out" -name "*.h" -newermt 2001-01-01'):format(D)); local newer = p:read("*a"); p:close()
check("the same again writes nothing", newer .. tostring(before == get("out/sound.h")), "true")
print(("make: %d checks, %d failed"):format(count, failed))
os.exit(failed == 0 and 0 or 1)
