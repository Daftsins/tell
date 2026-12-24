-- the units: Tell's own, and what is told about any other
local app = { name = "units", kit = 1, setup = function(app)
  local got
  app.offers { name = "got", run = function() return got end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5", takes = { { "what", "shown" } },
    run = function(_, v) got = v end }
  app.unit { name = "hour", shown = "hours", seconds = function() return 3600 end }
end }
local me = "tests/units"
local P = { times = 'if 500ms is 0.5s and 300ms is 0.3s\n  out "{1500ms} {2s - 2s} {2hours} {1hour + 1s} {90s / 1s} {0.5hours * 2 - 1hour}"' }
local function main(H)
  local none = H.vocabulary("none")
  local function told(name, source, with, want)
    local ok, line, text = H.compiler.compile(source, with)
    local got = ok and "no mistake" or ("line %d: %s"):format(line, text)
    H.check(name, got == want, ("gives `%s` and should give `%s`"):format(got, want))
  end
  told("a unit nobody knows", "wait 4beats", none, "line 1: There is no unit `beats` here. Tell knows only `s`, `ms` and `%`.")
  told("a time without a unit", "wait 2", none, "line 1: 2 what? Write 2s.")
  told("every without a unit", "every 2\n  wait 1s", none, "line 1: Every 2 what? Write 2s.")
  told("a line that starts with a text", "x = 1\n\"hello\"", none, 'line 2: A line starts with a word that does something, and this one starts with "hello".')
  told("a line that starts with a number", "5s", none, "line 1: A line starts with a word that does something, and this one starts with `5s`.")
  local run, T = H.fresh(7, me)
  told("a unit nobody knows, when an app has its own", "wait 4days", T.vocabulary, "line 1: There is no unit `days` here. Tell knows only `s`, `ms`, `hours` and `%`.")
  told("a time without a unit, when an app has its own", "wait 2", T.vocabulary, "line 1: 2 what? Write 2s, or 2hours.")
  run:start(P.times)
  H.check("times as text", run:look("got") == "1.5s 0s 2hours 3601s 90 0s", tostring(run:look("got")))
  local ok, err = pcall(T.time, 1, "days")
  H.check("a time in a unit nobody knows, while it runs", not ok and tostring(err):find("There is no unit `days` here.", 1, true) ~= nil, tostring(err))
end
return { app = app, small = { [me] = P }, main = main }
