-- what the tests run for the sound: each program of programs/ gives the same bits everywhere, what goes out when one begins, and the slips. What each step does is
-- in tests/sound.lua, and what is refused too. How it sounds in C++ is in tests/test.sh.
local BLOCKS = { 64, "any", 511 }                                    -- one for each rate: however it is cut, the bits are the same
local ON_BITS = { "all", "chorus", "crush", "echo", "filter", "hiss", "pingpong", "quieter", "tremble", "warm", "wild" }
local TOLD = {                                                       -- program -> what is told while it plays
  wild = "line 8: This got too big to count with, so it begins again at 0. Is something added to itself again and again? | "
    .. "line 9: Nothing can be divided by 0. Here it is 0 instead. | line 10: A number below 0 has no root. Here it is 0 instead.",
}
local small = {
  quiet = "every sample\n  sound = 0",
  knobs = "Gap = knob 300ms 1ms 1s\nagain = knob 40% 0% 90%\nvolume = knob 5 -10 10\non = knob no\nevery sample\n  if on\n    sound *= volume * again * (Gap / 1s)",
  none = "x = 5",
}
local PLANTED = {
  { "a slip in sample", "every sampel\n  sound = 0", "line 1: There is no `sampel` here. Did you mean `sample`?", why = "it names the word that was meant" },
  { "a slip in sound", "every sample\n  sound = soud * 2", "line 2: There is no `soud` here. Did you mean `sound`?", why = "it names the value that was meant" },
  { "a slip in knob", "x = knbo 1 0 2\nevery sample\n  sound *= x", "line 1: There is no `knbo` here. Did you mean `knob`?", why = "it names the word that was meant" },
  { "a slip in ago", "tape = memory 1s\nevery sample\n  tape += sound\n  sound = agi tape 1ms", "line 4: There is no `agi` here. Did you mean `ago`?", why = "it names the word that was meant" },
  { "tanh", "every sample\n  sound = tanh sound", "line 2: There is no `tanh` here. Write `soft`, like: `sound = soft (sound * 3)`", why = "it shows an example" },
  { "lowpass", "every sample\n  sound = lowpass 900", "line 2: There is no `lowpass` here. Write `last += (sound - last) * (follow 1000)`, with `last = 0` at the left edge.", why = "it shows two lines" },
  { "delay", "every sample\n  sound = delay 1s", "line 2: There is no `delay` here. Write `memory`, like: `tape = memory 1s`, and `ago tape 300ms` for what was in it.", why = "it shows an example" },
  { "feedback", "every sample\n  sound = feedback", "line 2: There is no `feedback` here. Put a part of what comes out in again, like: `tape += sound + old * 40%`", why = "it shows an example" },
  { "input", "every sample\n  sound = input", "line 2: There is no `input` here. What comes in is `sound`, and what you give to `sound` goes out.", why = "it says what it is called" },
  { "output", "every sample\n  sound = output", "line 2: There is no `output` here. What comes in is `sound`, and what you give to `sound` goes out.", why = "it says what it is called" },
  { "ask", 'every sample\n  x = ask "how loud?"', "line 2: `ask` isn't possible in a sound: a sound can't wait for a person. For something to change while it plays, use a knob: `amount = knob 0.5 0 1`", why = "it shows an example" },
}

local function main(H)
  local R = H.file("apps/sound/tests/render")
  local want, count = {}, 0
  for name, rate, number in H.source(R.LIST):gmatch("(%S+) (%d+) (%d+)\n") do want[name .. " " .. rate] = number; count = count + 1 end
  local paths, names = H.programs("apps/sound/programs"), {}
  H.check("sound: bits.txt has all programs and nothing else", count == #paths * #R.RATES, count .. " lines")
  local inputs = {}
  for i, rate in ipairs(R.RATES) do inputs[i] = { R.input(rate) } end
  for n, path in ipairs(paths) do
    local name, told = path:match("([^/]+)%.tell$"), {}
    names[n] = name
    H.try("programs/" .. name, function()
      local sound = H.sound("sound", H.source(path))
      for i, rate in ipairs(R.RATES) do
        local left, right, length = inputs[i][1], inputs[i][2], inputs[i][3]
        local out_left, out_right, said = R.render(sound, rate, BLOCKS[i], R.usual(sound.knobs, length), left, right)
        local got = ("%.0f"):format(R.bits(out_left, out_right))
        H.check(("programs/%s at %d"):format(name, rate), got == want[name .. " " .. rate], ("its number is %s, and bits.txt has %s"):format(got, tostring(want[name .. " " .. rate])))
        for line, why in pairs(said) do told[line] = why end
        local differs = false
        for k = 1, length do differs = differs or out_left[k] ~= left[k] end
        H.check(("programs/%s does something at %d"):format(name, rate), differs, "what comes out is what went in")
      end
    end)
    local lines = {}
    for line in pairs(told) do lines[#lines + 1] = line end
    table.sort(lines)
    for i, line in ipairs(lines) do lines[i] = ("line %d: %s"):format(line, told[line]) end
    H.check("programs/" .. name .. " tells what it should", table.concat(lines, " | ") == (TOLD[name] or ""), table.concat(lines, " | "))
  end
  H.check("sound: the programs", table.concat(names, " ") == table.concat(ON_BITS, " "), table.concat(names, " "))

  -- what goes out to whoever shows it
  local function begins(source)
    local run, _, hears = H.fresh(7, "sound")
    local got = {}
    function hears.sound(text) got[#got + 1] = "sound " .. (text:find("^return { sides = ") and "ok" or text) end
    function hears.knob(i, name, kind, ...) got[#got + 1] = ("knob %d %s %s %.14g %.14g %.14g"):format(i, name, kind, ...) end
    function hears.problem(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line), text) end
    local ok, line, text = run:start(source)
    if not ok then return ("line %d: %s"):format(line, text) end
    run:step()
    return table.concat(got, " | "), run
  end
  local function is(name, got, should) H.check("sound: " .. name, got == should, ("gives `%s` and should give `%s`"):format(got, should)) end
  is("what a program tells", (begins(small.quiet)), "sound ok")
  is("its knobs", (begins(small.knobs)), "sound ok | knob 1 Gap time 0.3 0.001 1 | knob 2 again percent 0.4 0 0.9 | knob 3 volume number 5 -10 10 | knob 4 on yes 0 0 1")
  local window = begins(H.source("apps/sound/program.tell"))          -- the one its window opens with
  H.check("sound/program begins", window == "sound ok | knob 1 gap time 0.3 0.001 1 | knob 2 again percent 0.4 0 0.9", window)
  is("a program that is no sound", (begins(small.none)), "")
  local _, run = begins(small.quiet)
  local heard = 0
  run.hears.sound = function() heard = heard + 1 end
  local ok = run:reload(small.knobs)
  is("a save tells the new one", tostring(ok) .. " " .. heard, "true 1")
  local fine, line = run:reload(PLANTED[1][2])
  is("a wrong one tells none", ("%s %s %d"):format(tostring(fine), tostring(line), heard), "nil 1 1")
  fine = run:replace(small.quiet); is("in the place of another it begins anew, as with `reload`", tostring(fine) .. " " .. heard, "true 2")
  H.planted("sound", PLANTED)
end
for i, c in ipairs(PLANTED) do small["planted" .. i] = c[2] end
return { main = main, small = { sound = small }, examples = {
  sample = "passed = 0s\nevery sample\n  HERE", knob = "HERE\nevery sample\n  sound = 0", memory = "HERE\nevery sample\n  tape += sound",
  ago = "tape = memory 1s\nevery sample\n  tape += sound\n  HERE", follow = "last = 0\nevery sample\n  HERE", around = "every sample\n  HERE" } }
