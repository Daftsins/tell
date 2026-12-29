-- ctrl-C while a program calculates. Lua makes a mistake of it, "interrupted!", wherever it is just then. Nobody made that one: it goes on to whoever
-- runs the program, from each place that catches mistakes, and nothing is told. In a real terminal: tests/command.sh. Here a word throws what Lua throws.
local me = "tests/stopped"
local armed = false
local function stops(...) if armed then armed = false; error("interrupted!", 0) end return ... end
local app = { name = "stopped", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
  local kept = app.memory()
  app.word { name = "halt", help = "Is stopped.", run = function() stops() end }
  app.word { name = "halts", help = "Is stopped too.", gives = "yes or no", changes = "always", run = function() return stops(false) end }
  app.word { name = "spell", help = "Has a check.", example = 'spell "a"', takes = { { "what", "text", check = function(s) if s == "now" then stops() end end } }, run = function() end }
  app.word { name = "swing", help = "Uses the unit.", run = function() app.wait(app.time(1, "swing")) end, takes_time = true }
  app.unit { name = "swing", shown = "swings", seconds = function() return stops(0.1) end }
  app.setting { name = "near", kind = "number", start = 0, help = "In the host.",
    get = function(t) return stops(kept[t] or 0) end, set = function(t, v) kept[t] = v; stops() end }
  app.on("after step", function() if kept.steps then stops() end end)
  -- lines that it does later, from another word or in a moment of its own: `T.for_later`
  app.word { name = "keep", help = "Keeps lines.", opens = "part", run = function(me, lines) kept.lines = function() return lines(me) end end }
  app.offers { name = "rings", run = function() return kept.lines() end }      -- a host may ask outside of all moments
  app.word { name = "rung", help = "Does them.", run = function() kept.lines() end }
  app.on("after step", function() if kept.rings and app.now() > 0.58 then kept.lines() end end)
  app.word { name = "at_rings", help = "From now on after each step.", run = function() kept.rings = true end }
  app.word { name = "at_steps", help = "From now on after each step.", run = function() kept.steps = true end }
end }
local BESIDE = "\nevery 0.25s\n  print \"beside\""
-- { where, the program, which is stopped after half a second }
local ROWS = {
  { "at the left edge", "wait 0.6s\nhalt\nprint \"never\"" },
  { "in a thing", "cat\n  wait 0.6s\n  halt\n  print \"never\"" },
  { "in a word that is told", "cat\n  teach go\n    halt\nwait 0.6s\ntell cat go\nprint \"never\"" },
  { "in a try", "wait 0.6s\ntry\n  halt\nelse\n  print it\nprint \"never\"" },
  { "in a while in a try", "try\n  while yes\n    wait 0.6s\n    halt\nelse\n  print it\nprint \"never\"" },
  { "in a when", "when halts\n  print \"never\"" },
  { "in the test of an if", "wait 0.6s\nif halts\n  print 1\nelse\n  print \"never\"" },
  { "in a check", "a = \"now\"\nwait 0.6s\nspell a\nprint \"never\"" },
  { "in a unit", "wait 0.6s\nswing\nprint \"never\"" },
  { "in a get", "cat\n  wait 0.6s\n  print near" },
  { "in a set", "cat\n  wait 0.6s\n  near = 5\n  print \"never\"" },
  { "in a moment of the app", "at_steps" },
  { "in lines that are done later", "keep\n  halt\n  print \"never\"\nwait 0.6s\nrung\nprint \"never\"" },
  { "in lines that are done in a moment of the app", "keep\n  halt\nat_rings" },
}
local KEEPS, OFTEN = "keep\n  halt\n  print \"rung\"", "every 0.05s\n  print \"beside\""
local AT_RINGS = KEEPS .. "\nat_rings"
local GOES, ANEW = "cat\n  repeat 9\n    print \"cat\"\n    wait 0.5s", "\ndog\n  halt\n  print \"dog\""
local function main(H)
  local function is(name, got, want) H.check("stopped: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  local function open()
    local run, _, hears = H.fresh(7, me)
    local said = {}
    for _, name in ipairs { "problem", "bug", "remark", "print" } do hears[name] = function(...) said[#said + 1] = tostring((select((name == "print" or name == "bug") and 1 or 2, ...))) end end
    return run, function() local r = table.concat(said, " | "); said = {}; return r end
  end
  local function thrown(fn, ...) armed = true; local ok, why = pcall(fn, ...); armed = false; return tostring(ok) .. " " .. tostring(why) end
  for _, c in ipairs(ROWS) do
    local run, said = open()
    assert(run:start(c[2] .. BESIDE)); run:go_to(0.55 * run.SECOND); said()
    is(c[1], thrown(run.go_to, run, run.SECOND * 0.7), "false interrupted!")
    is(c[1] .. ", and nothing is told", said(), "")
    run:go_to(1.1 * run.SECOND); is(c[1] .. ", and a host may go on", (said():gsub("^0 | ", "")), "beside | beside")
  end
  local run, said = open()
  is("in the first lines", thrown(run.start, run, "halt\nprint 1"), "false interrupted!"); is("in the first lines, nothing is told", said(), "")
  for _, how in ipairs { "replace", "reload" } do
    run, said = open(); assert(run:start(GOES)); run:go_to(0.2 * run.SECOND); said()
    is("while it takes over, " .. how, thrown(run[how], run, GOES .. ANEW), "false interrupted!")
    run:go_to(1.2 * run.SECOND); is("and the old one goes on, " .. how, said(), "cat | cat")
    assert(run[how](run, GOES .. ANEW)); is("and then it is taken, " .. how, said(), how == "replace" and "dog" or "cat | dog")
  end
  -- one that stops such lines again and again, more often than they may be inside each other. Afterwards they are done as before
  for _, c in ipairs { { "in a moment of the app", function(run) run:step() end, AT_RINGS }, { "asked by the host", function(run) run:look("rings") end, KEEPS } } do
    run, said = open(); assert(run:start(c[3])); run:go_to(0.6 * run.SECOND); said()
    for i = 1, 120 do local how = thrown(c[2], run); if how ~= "false interrupted!" then is("stopped 120 times, " .. c[1], i .. " " .. how, "false interrupted!") break end end
    said(); c[2](run)
    is("stopped 120 times, and they are done as before, " .. c[1], said(), "rung")
  end
  -- Right behind the two values that a new step gives anew, one after the other, and behind lines that had just ended: ctrl-C may come between any two
  -- instructions. So here it comes at each of the first ones of a step, and afterwards the program does what it did. LuaJIT looks at a hook only now and then
  -- and Luau has none, so there nothing is looked at, and the check says so
  local wrong, stops, looks = nil, 0, debug ~= nil and debug.sethook ~= nil and not rawget(_G, "jit")
  if looks then
    for k = 1, 600 do
      run, said = open(); assert(run:start(OFTEN)); run:go_to(0.549 * run.SECOND)
      local ok = pcall(function() debug.sethook(function() debug.sethook(); error("interrupted!", 0) end, "", k); run:step(); debug.sethook() end)
      debug.sethook()
      if not run.busy then                                           -- in host.lua a few instructions lie around the pcall, and nobody can close that gap
        if not ok then stops = stops + 1 end
        said(); local rounds = 0
        debug.sethook(function() rounds = rounds + 1; if rounds > 30 then error("without an end", 0) end end, "", 100000)
        local fine, why = pcall(run.go_to, run, 0.66 * run.SECOND)
        debug.sethook()
        local got = said()
        if not wrong and not (fine and (got == "beside | beside" or got == "beside | beside | beside")) then wrong = k .. ": " .. tostring(why) .. " " .. got end
      end
    end
  end
  is("at each place in a step" .. (looks and "" or ", which this Lua can't be stopped at"), wrong or looks and stops < 50 and "only " .. stops .. " stops" or "well", "well")
  local limits = H.module("limits")
  is("as LuaJIT says it", limits.stopped("interrupted!"), true); is("as the others do", limits.stopped("./runtime.lua:12: interrupted!"), true)
  is("a text of somebody's own isn't it", limits.stopped("they interrupted!"), false); is("nor is a mistake of Tell's", limits.stopped({}), false)
end
local small = { "halt\nprint 1", GOES, GOES .. ANEW, KEEPS, AT_RINGS, OFTEN }
for _, c in ipairs(ROWS) do small[#small + 1] = c[2] .. BESIDE end
return { app = app, small = { [me] = small }, main = main }
