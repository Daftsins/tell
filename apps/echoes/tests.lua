-- what the tests run for the sound: what goes out to whoever plays it, worked out by hand, and each message. How it sounds is in tests/sound.cpp.
local PROGRAM = "apps/echoes/program.tell"
local P = {
  by_two = 'rack\n  connect strings wah\nwah\n  part = filter\nconnect strings tail\ntail\n  part = drive',
  by_one = 'wah\n  part = filter\nconnect strings tail\ntail\n  part = drive',
  by_two_then = 'rack\n  connect strings wah\nwah\n  part = filter\nn = 1\nconnect strings tail\ntail\n  part = drive\n  amount = n',
  value = 'connect strings wah\nwah\n  part = filter\nwait 100ms\nwah.cutoff = 300\nwait 100ms\nwah.cutoff = 300\nvolume = 20%',
  slide = 'connect strings tail\ntail\n  part = echo\nwait 100ms\ntail.gap = 1.5s\ntail.slide = no',
  later = 'connect strings wah tail\nwah\n  part = filter\ntail\n  part = echo\n  slide = no\nwait 1s\nconnect strings tail',
  shared = 'connect strings wah tail\nconnect strings tail\nwah\n  part = drive\ntail\n  part = echo',
  two_ways = 'if yes\n  connect strings wah\nconnect wah tail\nwah\n  part = filter\ntail\n  part = drive\n  amount = 70%',
  families = 'connect strings left.wah right.wah\nleft\n  wah\n    part = filter\nright\n  wah\n    part = drive',
  broken = 'connect strings wah\nn = 2\nwah\n  part = filter\n  every 100ms\n    n -= 1\n    cutoff = 1000 / n',
  broken_way = 'connect strings wah\nwah\n  part = filter\nwait 100ms\nconnect wah\nconnect wah strings',
  other_part = 'connect strings wah\nwah\n  part = filter\nwait 100ms\nwah.part = drive\nwait 100ms\nwah.part = nothing',
  nothing_there = 'print "hello"', no_source = 'connect wah\nwah\n  part = echo',
  swell = 'connect strings tail\ntail\n  part = echo\n  gap = 100ms\nvolume = 0\nrepeat 20\n  wait 50ms\n  volume += 5%\nrepeat 19\n  wait 50ms\n  tail.gap += 0.1s',
  unheard = 'connect strings\nwah\n  part = filter\nwait 100ms\nconnect strings wah',
}
local ALL = "part strings strings\npart wah filter\npart tail echo\nvalue wah cutoff 800\nvalue tail gap 0.3\nvalue tail again 0.4\nvalue tail amount 0.5\nvalue tail slide 1\nvolume 0.5\nconnect strings wah tail\ndone"
-- told while its first moment runs, so a save with it changes nothing: { program, line, text }
local TOLD = {
  { 'connect strings wah\nwah\n  part = filter\n  gap = 1s', 1, "`wah` is `part = filter`, and that has no `gap`. It has: `cutoff`." },
  { 'tail\n  part = echo\ntail.cutoff = 300\nconnect strings tail', 4, "`tail` is `part = echo`, and that has no `cutoff`. It has: `gap`, `again`, `amount`, `slide`." },
  { 'connect strings wah\nwah\n  cutoff = 300', 1, "`wah` is no part of a sound yet. Give it one, like: `part = filter`" },
  { 'connect strings a b\nconnect strings b a\na\n  part = drive\nb\n  part = drive', 2, "The sound would go round in a circle here: `a` leads to `b` already." },
  { 'connect strings a a\na\n  part = drive', 1, "The sound would go round in a circle here: `a` leads to `a` already." },
  { 'connect wah strings\nwah\n  part = drive', 1, "`strings` makes a sound of its own, so nothing goes into it. It comes first, like: connect strings wah" },
  { 'wah\n  part = strings', 2, "`part` is always a part, and this is strings." },
  { 'connect strings everyone\na\n  part = drive\nb\n  part = drive', 1, "Each name after `connect` is one part, and `everyone` is 2. Write them one by one, like: connect strings wah tail" },
  { 'connect 5', 1, "`connect` needs a source or a thing, and this is the number 5. For example: connect strings wah tail" },
  { 'x = 0.3\ntail\n  part = echo\n  gap = x', 4, "`gap` is always a time from 0.001s to 2s, and this is the number 0.3." },
  { 'x = 3\ntail\n  part = echo\n  again = x', 4, "`again` is always a number from 0 to 0.9, and this is the number 3." },
}
local PLANTED = {
  { "a slip in connect", 'conect strings wah\nwah\n  part = filter', "line 1: There is no word `conect`. Did you mean `connect`?", why = "it names the word that was meant" },
  { "a slip in cutoff", 'connect strings wah\nwah\n  part = filter\n  cutof = 300', "remark line 4: `cutof` gets a value, but nothing ever uses it. Did you mean `cutoff`?", why = "it names the setting" },
  { "a slip in echo", 'connect strings tail\ntail\n  part = ehco', "line 3: There is no `ehco` here. Did you mean `echo`?", why = "it names the value that was meant" },
  { "a slip in part", 'connect strings tail\ntail\n  prat = echo', "remark line 3: `prat` gets a value, but nothing ever uses it. Did you mean `part`?", why = "it names the setting" },
  { "a slip in the name of a thing", 'connect strings tial\ntail\n  part = echo', "line 1: There is no `tial` here. Did you mean `tail`?", why = "it names the thing" },
  { "a gap without its unit", 'tail\n  part = echo\n  gap = 0.3', "line 3: `gap` is always a time, and this is the number 0.3.", why = "s or ms, only the person knows" },
  { "a word from elsewhere", 'patch strings wah\nwah\n  part = filter', "line 1: There is no word `patch`. Write `connect`, like: `connect strings wah`", why = "it shows an example" },
  { "a setting from elsewhere", 'tail\n  part = echo\n  feedback = 3\nconnect strings tail', "remark line 3: `feedback` changes nothing here. How much of an echo comes again is `again`, like: `again = 40%`", why = "it shows an example" },
}
local small = {}
for name, source in pairs(P) do small[name] = source end
for i, c in ipairs(TOLD) do small["told" .. i] = c[1] end
do                                                                   -- one more part than there is room for: 32 with `strings`
  local names, things = {}, {}
  for i = 1, 32 do names[i] = "p" .. i; things[i] = names[i] .. "\n  part = drive" end
  small.most = "connect strings " .. table.concat(names, " ", 1, 31) .. "\n" .. table.concat(things, "\n")
  small.more = "connect strings " .. table.concat(names, " ") .. "\n" .. table.concat(things, "\n")
end

local function saved(H) return (H.source(PROGRAM):gsub("800", "300")) end      -- the program after somebody changed it

local function open(H)                                               -- a run, and what it tells since somebody looked last
  local run, _, hears = H.fresh(7, "echoes")
  local got = {}
  for name in pairs(run.tells) do
    hears[name] = function(...)
      local line = { name, ... }
      for i, v in ipairs(line) do line[i] = type(v) == "number" and ("%.14g"):format(v) or tostring(v) end
      got[#got + 1] = table.concat(line, " ")
    end
  end
  function hears.problem(line, text) got[#got + 1] = ("! line %s: %s"):format(tostring(line), text) end
  return run, function() local r = table.concat(got, "\n"); got = {}; return r end
end
local function main(H)
  local function is(name, got, want) H.check("echoes: " .. name, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end
  local function play(source, seconds)
    local run, said = open(H)
    local ok, line, text = run:start(source)
    if not ok then return ("! line %s: %s"):format(tostring(line), text) end
    for _ = 1, seconds * 60 + 1 do run:step() end
    return said()
  end
  local got = play(H.source(PROGRAM), 1)
  H.check(H.name(PROGRAM), got == "sound\n" .. ALL .. "\nnote ", got)      -- its name is what tests/break.sh looks for
  H.try("echoes: a save", function()                                 -- its first moment tells nothing: until that is over `reload` can still turn it down
    local run, said = open(H)
    run:start(H.source(PROGRAM)); is("nothing goes out in the first moment", said(), "")
    run:step(); said()
    for _ = 1, 121 do run:step() end
    local changed = said()
    H.check("echoes: every 2s one value is another one", changed:match("^value wah cutoff (%d+)$") ~= nil and tonumber(changed:match("%d+$")) >= 300, changed)
    local ok = run:reload(saved(H)); run:step()
    is("a save tells all of the new sound", tostring(ok) .. said(), "truesound\n" .. ALL:gsub("800", "300") .. "\nnote ")
    for i, c in ipairs(TOLD) do
      local fine, line, text = run:reload(small["told" .. i]); run:step()
      is("told " .. i, ("%s line %s: %s%s"):format(tostring(fine), tostring(line), tostring(text), said()), ("nil line %d: %s"):format(c[2], c[3]))
    end
    local fine, line, text = run:reload(small.more)
    is("33 parts", ("%s %s %s"):format(tostring(fine), tostring(line), tostring(text)), "nil 1 One sound has room for 32 parts, and these are more.")
    H.check("echoes: 32 parts", run:reload(small.most), "it was turned down")
  end)
  local function begins(rest, ways) return "sound\npart strings strings\n" .. rest .. "\nvolume 0.5\n" .. ways .. "\ndone\nnote " end
  local wah = begins("part wah filter\nvalue wah cutoff 800", "connect strings wah")
  is("only what changed", play(P.value, 0.5), wah .. "\nvalue wah cutoff 300\nvolume 0.2")
  is("a time goes out in seconds, and no is 0", play(P.slide, 0.5), begins("part tail echo\nvalue tail gap 0.3\nvalue tail again 0.4\nvalue tail amount 0.5\nvalue tail slide 1", "connect strings tail") .. "\nvalue tail gap 1.5\nvalue tail slide 0")
  local tail = "value tail gap 0.3\nvalue tail again 0.4\nvalue tail amount 0.5\nvalue tail slide "
  is("connected anew after a wait", play(P.later, 1.5), begins("part wah filter\npart tail echo\nvalue wah cutoff 800\n" .. tail .. "0", "connect strings wah tail")
    .. "\n" .. begins("part tail echo\n" .. tail .. "0", "connect strings tail") .. "wah isn't connected, so nobody hears it.")
  is("two ways that share an echo", play(P.shared, 0.5), begins("part wah drive\npart tail echo\nvalue wah amount 0.3\n" .. tail .. "1", "connect strings wah tail\nconnect strings tail"))
  is("all of one moment belong together", play(P.two_ways, 0.5), begins("part wah filter\npart tail drive\nvalue wah cutoff 800\nvalue tail amount 0.7", "connect strings wah\nconnect wah tail"))
  is("parts of things have the name of their family", play(P.families, 0.5), begins("part left.wah filter\npart right.wah drive\nvalue left.wah cutoff 800\nvalue right.wah amount 0.3", "connect strings left.wah right.wah"))
  is("a mistake later on ends its lines, and the last good value stays", play(P.broken, 0.25), wah .. "\nvalue wah cutoff 1000\n! line 7: Nothing can be divided by 0.")
  is("a mistake in `connect` later on, and what is right of that moment", play(P.broken_way, 0.5),
    wah .. "\n! line 6: `strings` makes a sound of its own, so nothing goes into it. It comes first, like: connect strings wah")
  is("another part of the same name, and none", play(P.other_part, 0.5), wah .. "\n" .. begins("part wah drive\nvalue wah amount 0.3", "connect strings wah"):gsub("\nnote $", "")
    .. "\nnote `wah` is no part of a sound yet. Give it one, like: `part = filter`")
  is("nothing connected", play(P.nothing_there, 0.5), "print hello\nsound\nvolume 0.5\ndone\nnote Nothing is connected, so nothing sounds. Write a line like: `connect strings`")
  is("a `connect` of lines that begin anew is there once, and that of the others stays", (H.replaced("echoes", { small.by_two, small.by_two_then }, 0.1, 0.1)):match("connect.*$"),
    "connect strings tail | connect strings wah | done | note  | <taken> | sound | part strings strings | part wah filter | part tail drive | value wah cutoff 800 | value tail amount 1 | "
      .. "volume 0.5 | connect strings wah | connect strings tail | done")
  is("a `connect` of a thing that isn't there any more is gone with it", (H.replaced("echoes", { small.by_two, small.by_one }, 0.1, 0.1)):match("<taken>.*$"),
    "<taken> | sound | part strings strings | part tail drive | value tail amount 0.3 | volume 0.5 | connect strings tail | done | note wah isn't connected, so nobody hears it.")
  H.check("echoes: no source", play(P.no_source, 0.5):find("note No `connect` begins with `strings`, so nothing sounds.", 1, true) ~= nil, "nobody says so")
  H.check("echoes: what was unheard is heard", play(P.unheard, 0.5):find("note wah isn't connected, so nobody hears it.\n.*\nnote $") ~= nil, play(P.unheard, 0.5))
  local swell = play(P.swell, 2.5)
  H.check("echoes: small steps up to the limit", swell:find("\nvolume 0.95\nvolume 1\n", 1, true) ~= nil and swell:find("\nvalue tail gap 2$") ~= nil and not swell:find("!", 1, true), swell)
  H.planted("echoes", PLANTED)
end
return { small = function(H) small.saved = saved(H); return { echoes = small } end, examples = { around = "wah\n  part = filter\ntail\n  part = echo\nHERE" }, main = main }
