-- sums and chance stand in maths.lua, and patience in patience.lua: with others in their place every program follows, and nothing else does
-- such a sum by itself. That is also what makes a program come out the same on every computer.
local me = "tests/maths"
local app = { name = "maths", kit = 1, uses = { "library" }, setup = function(app)
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps it.", example = "out 1", takes = { { "values", "shown", many = true } },
    run = function(_, ...) outs[#outs + 1] = ("%.0f %s"):format(app.moment().at, table.concat({ ... }, " ")) end }
end }
-- { app, program, which functions it asks }. Showing a number that isn't whole asks `log`, for its 12 digits, and giving one to a word
-- `slack`: is a whole one meant?
local ASKS = {
  { "library", "x = 2 ^ 3", "power" }, { "library", "x = root 9", "root" }, { "library", "x = log 8 2", "log power" },
  { "library", "x = sin 45", "sin" }, { "library", "x = cos 45", "sin" }, { "library", "x = tan 45", "sin" }, { "library", "x = sin 90", "" },
  { "library", "x = angle 3 4", "angle" }, { "library", "x = 0.1 + 0.2 is 0.3", "level" }, { "library", "x = 0.5 < 0.7", "level" },
  { "library", "x = 1s is 2s", "level" }, { "library", "x = random 1 6", "chance" }, { "library", "bag = 1, 2, 3\nx = random bag", "chance" },
  { "library", "bag = 1, 2, 3\nx = shuffled bag", "chance" }, { "library", "x = random 0.5 1.5", "chance slack" }, { "library", "x = rounded 2.7", "power slack" },
  { "library", "x = shifted 1 4", "power" }, { "library", "x = remainder 7 3", "slack" }, { "library", 'x = "{0.5}"', "log" },
  { "library", "x = 7 * 3 - 2 / 4 + 1", "" }, { "library", "x = sum (1, 2)", "" }, { "library", "x = tobase 255 16", "" },
  { "library", 'x = date "2026-12-24" 7', "" }, { "library", "x = positive -5", "" }, { "library", "x = bitxor 6 3", "" },
}
local LONG = 'n = 0\nteach far\n  i = 0\n  repeat 40000\n    i += 1\n  give i\nevery 10ms\n  n += 1\nwait 10ms\nout "far" (far) n\nout "again" (far) n'
local ENDLESS = 'teach ever\n  i = 0\n  repeat while i >= 0\n    i += 1\n  give i > 0\nwhen ever\n  out 1\nout 2'
local small = { [me] = { long = LONG, endless = ENDLESS, dice = 'out (random 1 6) (shuffled (1, 2, 3))' }, library = {} }
for i, c in ipairs(ASKS) do small[c[1]]["asks" .. i] = c[2] end
local function start(H, app, source, options)                        -- gives the run, and a function that says what was told
  local run, _, hears = H.fresh(7, app, options)
  local told
  hears.problem = function(line, text) told = ("line %s: %s"):format(tostring(line), text) end
  assert(run:start(source))
  return run, function() return told end
end
local function asks(H, app, source, want)                            -- for the suites of apps too
  H.try("maths: " .. source, function()
    local asked, names, all = {}, {}, {}
    for name, fn in pairs(H.module("maths")) do all[name] = function(...) asked[name] = true; return fn(...) end end
    local run, told = start(H, app, source, { maths = all, chance = all.chance })
    run:step()
    for name in pairs(asked) do names[#names + 1] = name end
    table.sort(names)
    H.check("maths: " .. source, table.concat(names, " ") == want and not told(), ("asks `%s` and should ask `%s` %s"):format(table.concat(names, " "), want, told() or ""))
  end)
end
local function main(H)
  for _, c in ipairs(ASKS) do asks(H, c[1], c[2], c[3]) end
  local shape = {}
  for name in pairs(H.module("maths")) do shape[#shape + 1] = name end
  local used = {}; for _, c in ipairs(ASKS) do for name in c[3]:gmatch("%S+") do used[name] = true end end
  for _, name in ipairs(shape) do H.check(("maths: something asks `%s`"):format(name), used[name], "nothing does") end
  local outs = start(H, me, small[me].dice, { chance = function(_, b) return b or 1 end }):look("outs")
  H.check("maths: another chance", outs[1] == "0 6 2, 3, 1", tostring(outs[1]))

  -- a long calculation, by rounds: it gives way at the same round on every Lua, and however time is cut
  local function patient(source) return function()
    local run, told = start(H, me, source, { patience = H.module("patience").by_rounds(5000, 200000) })
    return run, function() return table.concat(run:look("outs"), "\n") .. (told() and "\n" .. told() or "") end
  end end
  -- by hand: it is asked after each 1000 rounds, so it gives way after 6000. 40,000 take 6 steps after the wait, and 80,000 take 13
  local got = H.module("tests/time").every_way(H, "a long calculation", patient(LONG), {}, H.module("moment").SECOND)
  H.check("maths: patience by rounds", got == "82320000 far 40000 11\n164640000 again 40000 23", got)
  got = H.module("tests/time").every_way(H, "one without an end", patient(ENDLESS), {}, H.module("moment").SECOND)
  H.check("maths: and one without an end is told", got == "0 2\nline 3: This has been going round for 200000 rounds without an end.", got)
end
return { asks = asks, app = app, small = small, main = main }
