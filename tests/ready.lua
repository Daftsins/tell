-- A program made ready ahead (ready.lua): it does the same as its text, and one that doesn't fit says so in plain words and doesn't start.
-- On Luau all of these were made on another Lua (bundle.lua), so there it is also shown that one Lua takes what another made.
local me = "tests/ready"
-- The app they were made for. `other`: in which way it is another one now
local function brings(other)
  return { name = "bells", kit = (other.puts or other.check) and 3 or 1, uses = other.uses or { "library", "keys" }, setup = function(app)
    local function strike(_, times) app.tell("print", "ding " .. app.text(times) .. " " .. app.text(app.program().loudness)) end
    app.value { name = "tin", sort = other.sort or "metal" }
    app.sort { name = "metal" }
    app.setting { name = "loudness", kind = "number", from = 0, to = other.to or 10, start = other.start or 5, whole = true, help = other.help or "How loud." }
    app.setting { name = "gap", kind = "time", from = app.time(other.gap or 0.1, "s"), start = app.time(1, "s"), help = "How long." }
    app.setting { name = "stuff", kind = "metal", start = app.nothing, help = "What it is of." }
    app.unit { name = "swing", shown = other.shown or "swings", seconds = function() return 0.5 end }
    app.word { name = "strike", help = other.help or "Lets it ring.", example = other.example or "strike 2", takes = { { "times", other.kind or "number" } },
      run = other.run or strike }
    app.word { name = "mix", help = "Two of them.", example = "mix 1 tin", any_order = other.any_order, takes = { { "much", "number" }, { "of", "metal" } }, run = function() end }
    app.word { name = "info", help = "What there is.", gives = "parts", parts = { loud = "number", [other.part or "more"] = "number" }, run = function() return {} end }
    app.word { name = "tune", help = "Plays it.", example = 'tune "a"', takes = { { "what", "text", check = other.check } }, run = function() end }
    if other.puts then app.puts(other.puts) end
    if other.word then app.word { name = other.word, help = "New.", run = function() end } end
    app.hint { names = "bang", says = other.hint or "Write `strike 1`." }
    app.offers { name = "asks", run = function() return app.uses("strike") end }
  end }
end
local P = {
  all = 'loudness = 8\nstrike 2\nn = 0\nevery 1swing\n  n += 1\n  print "n {n}"\nwhen key a\n  print "a"\ntry\n  x = 1 / 0\nelse\n  print it',
  breaks = 'print "é" "a\rb"\nwait 100ms\n\nx = 1 / 0',
  old = 'n = 0\nevery 100ms\n  n += 1\n  print "old {n}"',
  new = 'print "new"',
}
local WITH = { source = 'use "tools"\nprint "a" (double 2)\nbad', files = { ["tools.tell"] = '-- mine\nteach double n\n  give n * 2\nuse "more"\nteach bad\n  worse', ["more.tell"] = 'teach worse\n  print "b"\n  y = 1 / 0' } }
local SOUND = "amount = knob 40% 0% 90%\ngap = knob 300ms 1ms 1s\nmuch = knob 5 -10 10\non = knob yes\nevery sample\n  if on\n    sound *= amount * much * (gap / 1s)"
local LIBRARY = 'print "a"\nwait 1s\nprint "b"'
local STEP = 11760000

-- the same table with one field in another way
local function but(t, field, v) local r = {} for k, x in pairs(t) do r[k] = x end r[field] = v return r end
local function all_of(v)                                             -- a table as a text, and functions as what they are
  if type(v) ~= "table" then return tostring(v) end
  local r = {}
  for k, x in pairs(v) do r[#r + 1] = tostring(k) .. "=" .. all_of(x) end
  table.sort(r)
  return "{" .. table.concat(r, ",") .. "}"
end

-- a run with the app in that way, and a function that gives what it said since. Texts are compiled for the app as it was, for only the made ones are looked at
local function open(H, other, more)
  local said, hears = {}, {}
  local function note(name) return function(...)
    local r = { name }
    for i = 1, select("#", ...) do r[#r + 1] = tostring((select(i, ...))) end
    said[#said + 1] = table.concat(r, " ")
  end end
  for _, name in ipairs { "print", "problem", "begins", "bug" } do hears[name] = note(name) end
  local run = H.module("host").open({ apps = more or { me }, hears = hears }, function(path) return path == me .. "/words" and brings(other or {}) or H.file("apps/" .. path) end,
    function(_, source) return H.ready(me, source) end)
  return run, function() local r = table.concat(said, " | "); said = {}; return r end
end
local function steps(run, n) for _ = 1, n do run:step() end end

local function starts(H, is)
  local function plays(source)                                       -- the same keys at the same times
    local run, said = open(H)
    assert(run:start(source)); steps(run, 20); run:send("down", "a"); steps(run, 50)
    return said(), run
  end
  local program = H.ready(me, P.all)
  local before = all_of(program)
  local want = "begins | print ding 2 8 | print Nothing can be divided by 0. | print a | print n 1 | print n 2"
  is("as its text", plays(P.all), want)
  is("made ready", plays(program), want)
  is("a second time", plays(program), want)
  local a, says_a = open(H); local b, says_b = open(H)
  a:start(program); steps(a, 31); b:start(program); steps(b, 1); a:start(program); steps(a, 1)
  is("in two runs at once", says_a() .. " / " .. says_b(), "begins | print ding 2 8 | print Nothing can be divided by 0. | print n 1 | begins | print ding 2 8 | print Nothing can be divided by 0."
    .. " / begins | print ding 2 8 | print Nothing can be divided by 0.")
  is("nothing changes its table", all_of(program), before)
  is("which words are in it", tostring(a:look("asks")), "true")
  local run, said = open(H)
  run:start(P.old); steps(run, 7); is("a text, then a ready one", tostring(run:reload(H.ready(me, P.new))) .. " " .. said(), "true begins | print old 1 | begins | print new")
  is("and a text again", tostring(run:reload(P.old)) .. " " .. said(), "true begins"); steps(run, 7); is("which runs", said(), "print old 1")

  run, said = open(H); run:start(H.ready(me, P.breaks)); steps(run, 10)
  is("a mistake while it runs has its line, and the letters are the same", said(), "begins | print é a\rb | problem 4 Nothing can be divided by 0.")
  run, said = open(H); run:start(H.ready(me, WITH.source, WITH.files))
  is("one in a file that a file uses", said(), "begins | print a 4 | print b | problem 1 In `more`, line 3: Nothing can be divided by 0.")

  local function sounds(source)
    local r = {}
    local sound, _, hears = H.open("sound")
    function hears.sound(text) r[#r + 1] = text end
    function hears.knob(...) for _, v in ipairs { ... } do r[#r + 1] = tostring(v) end end
    assert(sound:start(source))
    return table.concat(r, " ")
  end
  local made = sounds(H.ready("sound", SOUND))
  is("a sound", made, sounds(SOUND))
  H.check("ready: and it has its text and its knobs", made:find("^return { sides = 2") ~= nil and made:find(" 1 amount percent 0.4 ", 1, true) ~= nil and made:find("3 much number", 1, true) ~= nil and made:find("4 on yes 1 0 1", 1, true) ~= nil, made:sub(-200))
end

-- ---------------------------------------------------------------- who needs what
local function no_compiler(H, is)
  local tell = H.file("inside")(function(name)
    if name:find("^compiler") then error("asked for " .. name, 0) end
    return H.file(name)
  end)
  local said = {}
  local run = tell.open { apps = { "library" }, hears = { print = function(text) said[#said + 1] = text end } }
  local ok, line, text = run:start(H.ready("library", LIBRARY)); run:go_to(2 * tell.SECOND)
  is("without a compiler", table.concat(said, " ") .. tostring(ok) .. tostring(line) .. tostring(text), "a btruenilnil")
  for i = 1, 2 do local fine, why = pcall(run.start, run, LIBRARY); is("a text needs it, time " .. i, tostring(fine) .. " " .. tostring(why), "false asked for compiler") end
  is("and the old one is still there", run:reached() == 2 * tell.SECOND, true)
  -- a host of its own, with nothing that reads a text
  local bare = H.module("host").open({ apps = { "library" } }, function(path) return H.file("apps/" .. path) end)
  is("a host that takes no texts", tostring(select(2, pcall(bare.start, bare, LIBRARY))), "Only a program that was made ready can start here, and this is none.")
  is("and takes a ready one", bare:start(H.ready("library", 'x = 1')), true)
end

-- ---------------------------------------------------------------- its text, on every Lua
local function its_text(H, is)
  local ready, version = H.module("ready"), H.module("version").text
  local tell = H.file("inside")(H.file)
  local files = { read = function(name) return WITH.files[name] end }
  local text = tell.ready({ apps = { "library" }, files = files, name = "a" }, 'use "tools"\nprint "é\r\\" (double 2) "\1"\nwhen clock.second > 5\n  bad')
  local head, rest = text:match("^(.-)\nreturn { map = .-\nend }\nend%)%(%)\n(.*)$")
  is("what stands on top", head, "-- Made ready by Tell " .. version .. ". Change the program that it was made from, not this one.\nlocal program = (function()")
  is("what stands below", (rest:gsub('(%["library"%] = )%d+', "%1N")), [[
program.parts = {
  { name = "more", before = 0, asked = 1 },
  { name = "tools", before = 3, asked = 1 },
  { name = nil, before = 9, asked = nil } }
program.words = { ["clock"] = true, ["print"] = true }
program.outside = true
program.made = { tell = "]] .. version .. [[", apps = { ["library"] = N } }
return program
]])
  H.check("ready: letters that Lua writes in several ways", text:find('"é\\013\\\\"', 1, true) and text:find('"\\001"', 1, true), text)
  is("the same text each time", tell.ready({ apps = { "library" }, files = files, name = "a" }, 'use "tools"\nprint "é\r\\" (double 2) "\1"\nwhen clock.second > 5\n  bad'), text)
  local none, line, why = tell.ready({ apps = { "library" }, files = files }, 'use "tools"\nprnt 5')
  is("a mistake", ("%s %s %s"):format(tostring(none), tostring(line), tostring(why)), "nil 2 There is no word `prnt`. Did you mean `print`?")
  local sound = tell.ready({ apps = { "sound" } }, SOUND)
  is("its knobs", sound:match("(program.sound = .-),\nlua"), [[program.sound = { knobs = {
  { name = "amount", kind = "number", percent = true, start = 0.40000000000000002, from = 0.0, to = 0.90000000000000002 },
  { name = "gap", kind = "time", percent = false, start = 0.29999999999999999, from = 0.001, to = 1.0 },
  { name = "much", kind = "number", percent = false, start = 5.0, from = -10.0, to = 10.0 },
  { name = "on", kind = "yes or no", percent = false, start = 1, from = 0, to = 1 } }]])

  -- the mark of a small app, written down by hand: what is only for people isn't in it, and of a function only that there is one
  local small = { name = "small", kit = 1, without = nil, setup = function(app)
    app.value { name = "b_tin", sort = "metal", holds = { shine = 5 } }
    app.setting { name = "gap", kind = "time", start = app.time(500, "ms"), to = app.time(2, "s"), help = "Long." }
    app.unit { name = "nod", seconds = function() return 1 end }
  end }
  local T = H.module("host").runtime({ apps = { "small" } }, function() return small end)
  is("a mark", ready.marks(T).small, H.sum("{}"
    .. "values 5:b_tin{3:app=t5:small4:name=t5:b_tin4:sort=t5:metal}"
    .. "settings 3:gap{3:app=t5:small4:fits=f;5:kinds={t4:time}4:name=t3:gap5:start=v4:time{1:s=n0.5;}}2:to=v4:time{1:s=n2;}"
    .. "units 3:nod{3:app=t5:small4:name=t3:nod7:seconds=f;5:shown=t3:nod}"))
end

-- ---------------------------------------------------------------- does it fit?
local WORDS = "The words of `bells` aren't the ones this program was made ready for. It has to be made ready again from its text."
local function apps(there, here) return ("This program was made ready with the apps %s, and here are %s. It has to be made ready again with these."):format(there, here) end
local THREE = "`bells`, `keys` and `library`"
local REFUSED = {                                                    -- what is another, how, and the apps, if there are others
  { "another kind", { kind = "text" }, WORDS }, { "one more kind", { kind = "number text" }, WORDS },
  { "a new word", { word = "toll" }, WORDS }, { "a limit", { to = 9 }, WORDS }, { "a limit that is a time", { gap = 0.2 }, WORDS },
  { "a start", { start = 4 }, WORDS }, { "the sort of a value", { sort = "stone" }, WORDS }, { "a name of a unit", { shown = "swinging" }, WORDS },
  { "values in any order", { any_order = true }, WORDS }, { "a value has a `check` now", { check = function() end }, WORDS }, { "it puts things into a program now", { puts = function() end }, WORDS },
  { "a part that is called like a field for people", { part = "help" }, WORDS }, { "another one", { part = "phrase" }, WORDS },
  { "an app less", { uses = { "library" } }, apps(THREE, "`bells` and `library`") },
  { "an app more", {}, apps(THREE, "`bells`, `keys`, `library` and `quiz`"), { me, "quiz" } },
}
local TAKEN = { { "another help", { help = "Something else." } }, { "another example", { example = "strike 7" } }, { "another hint", { hint = "Try `strike`." } },
  { "another `run`", { run = function() end } } }
local function fits(H, is)
  local program, version = H.ready(me, P.new), H.module("version")
  local function by(text) return ("This program was made ready by Tell %s, and this is Tell %s. It has to be made ready again from its text."):format(text, version.text) end
  local newer, NONE = ("%d.%d"):format(version.major, version.minor + 1), "This isn't a program that Tell made ready."
  local list = {}
  for _, c in ipairs(REFUSED) do list[#list + 1] = { c[1], program, c[3], c[2], c[4] } end
  for _, text in ipairs { "0.9", newer } do list[#list + 1] = { "Tell " .. (text == newer and "that is newer" or text), but(program, "made", but(program.made, "tell", text)), by(text) } end
  for i, t in ipairs { {}, { made = true }, { run = program.run, map = program.map }, but(program, "run", nil), but(program, "made", but(program.made, "apps", nil)) } do
    list[#list + 1] = { "a table of the host's own, " .. i, t, NONE } end
  for _, c in ipairs(list) do for _, how in ipairs { "start", "reload" } do
    H.try("ready: refused, " .. c[1], function()
      local run, said = open(H, c[4], c[5]); run:start(P.old); steps(run, 7)
      local ok, line, text = run[how](run, c[2])
      local at = run:reached()
      steps(run, 6)
      is("refused, " .. c[1] .. ", " .. how, ("%s %s %s"):format(tostring(ok), tostring(line), tostring(text)), "nil 0 " .. c[3])
      is("and the old one goes on, " .. c[1] .. ", " .. how, said() .. " " .. ("%.0f"):format(at), "begins | print old 1 | print old 2 " .. ("%.0f"):format(7 * STEP + 1))
    end)
  end end
  for _, c in ipairs(TAKEN) do
    local run, said = open(H, c[2])
    is("taken, " .. c[1], tostring(run:start(program)) .. " " .. said(), "true begins | print new")
  end
end

local function main(H)
  local function is(name, got, want) H.check("ready: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  for name, fn in pairs { starts = starts, ["no compiler"] = no_compiler, ["its text"] = its_text, fits = fits } do H.try("ready: " .. name, function() fn(H, is) end) end
end
return { app = brings {}, main = main, small = { [me] = P, sound = { ready = SOUND }, library = { ready = LIBRARY, short = "x = 1" } },
  ready = { { me, WITH.source, WITH.files } } }
