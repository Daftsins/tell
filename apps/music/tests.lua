-- what the tests run for the music: its programs, the songs of three writers, and note by note against the real Strudel
local function prepare(T, hears)
  T.hits = {}                                                        -- when each hit came
  hears.sound = function(_, at) T.hits[#T.hits+1] = at end
end
local tests = {
 ["6_song"] = function(T) T.pass(50); local bar = 4*60/124; local per = {} for _, h in ipairs(T.hits) do local k = math.floor(h/bar + 1e-6) + 1; per[k] = (per[k] or 0) + 1 end
     local s = {} for i = 1, 25 do s[i] = per[i] or 0 end return s[4] > 0 and s[5] > s[4] and s[14] > 0 and s[14] < s[12] and s[22] > 0 and s[23] == 0, "hits per bar " .. table.concat(s, " ") end,
}
local MORE = {
  ["hard/fourth"] = { 8 },                                           -- 4 bars, the fourth is the different one
  ["examples/sections"] = { 12 }, ["examples/song"] = { 12 },        -- past the first 4 bars
}
local UNDER = "`fast` goes under a `loop` or `play` line, moved in."
local LINES = 'bass\n  play "c1"\n  play "c2"\n  play "c3"\n  play "c4"\ndrums\n  loop "bd"\n'
local small = {
  lines = LINES, lines_then = (LINES:gsub("bd", "sd")), lines_more = 'lead\n  play "e4"\n' .. LINES,
  sets_tempo = 'tempo = 60\nbass\n  loop "c1"\nlead\n  wait 2s\n  tempo = 240\n',
  anew = 'bass\n  loop "c1"\ndrums\n  loop "bd bd"', anew_then = 'bass\n  loop "c1"\ndrums\n  loop "sd sd"',
  at_120 = 'wait 4beats\nsound "x"',
  at_240 = 'tempo = 240\nwait 4beats\nsound "x"',
  mixed = 'wait 2bars - 1beat\nsound "x"',
  later = 'pause = 4beats\ntempo = 240\nwait pause\nsound "x"',
  text = 'x = 4beats\nsound "{x} {1bar} {1beat + 1s}"',
  alone = 'fast 2',
  no_unit = 'wait 2',
  strange_unit = 'wait 2hours',
  taught = 'teach quicker\n  fast 2\nquicker',
  own_unit = 'each 1, 2, 3 beat\n  x = beat\n  if x is 9\n    tempo = 100',
  bar_slip = 'count = 1\nevery 1bar\n  if (remainder 16 bar) is cuont\n    tempo = 100',
  bar_value = 'every 1bar\n  if (remainder 16 bar) is 0\n    tempo = 100',
  twice = 'bass\n  loop "c3" "e3"',
  by_zero = 'x = remainder 5 0',
  odd_sign = 'bass\n  loop "c3 &"',
  no_text = 'bass\n  loop 2s',
  odd_scale = 'bass\n  loop "c3"\n    scale "c4 odd"',
  no_tempo = 'tempo = 0\nwait 1beat',
  back = 'tempo = -1\nloop "bd"',
  higher = 'bass\n  loop "c3"\n    higher "a"', higher_half = 'bass\n  loop "c3"\n    higher 0.5', higher_down = 'bass\n  play "c3"\n    higher -5',
  long = 'bass\n  loop "c3" 0s',
  number = 'bass\n  loop 5',
  open = 'bass\n  loop "c3 ["',
  every = 'bass\n  loop "c3"\n    every 0bars\n      fast 2',
  fast = 'bass\n  loop "c3"\n    fast 0',
  scale = 'bass\n  loop "c3"\n    scale 5',
  sums = 'bass\n  volume = wave 0 1 1s\n  play "c3"', by_chance = 'bass\n  play "c3?"', odds = "x = chance 50%",
  wave = 'bass\n  volume = wave 0 1 0s',
  by_word = 'teach wide\n  pan = 2s\nbass\n  loop "c3"\n    wide',
  moving = 'bass\n  volume = wave 1 1 2s\n  play "c3"\n  play "~"\n  wait 9s',
  fields = 'bass\n  q = 1\n  copies = 2\n  kind = 3\n  owner = 4\n  sample = 5\n  scalesteps = 6\n  scaleroot = 7\n  bar = 8\n  chords = 9\n  slices = 10\n  play "c3"\n    sound "{q} {copies} {kind} {owner} {sample} {scalesteps} {scaleroot} {bar} {chords} {slices}"\n  wait 9s',
  leftover = 'big = 123456789 * 987654321\nsound "{remainder big 97} {remainder -7 3} {remainder 7 -3} {remainder 5.5 2}"',
}
-- PATTERNS.md: `## ` one rule, its program, `It plays:` and what is heard, all of it, one sound a line with its second
local PAGE = "apps/music/PATTERNS.md"
local LAST = "By chance"                                             -- what that one plays nobody can know
local function on_the_page(H)
  local list, one = {}, nil
  for line in H.source(PAGE):gmatch("[^\n]+") do
    local head, code = line:match("^## (.*)"), line:match("^    (.*)")
    if head then one = { name = head, program = {}, plays = {} }; one.to = one.program; list[#list + 1] = one
    elseif line == "It plays:" then one.to = one.plays
    elseif code then table.insert(one.to, code) end
  end
  return list
end
local function patterns(H)
  local list = on_the_page(H)
  H.check("music: there are rules on the page about patterns", #list >= 15, #list)
  for _, c in ipairs(list) do if c.name ~= LAST then H.try("music: patterns, " .. c.name, function()
    local run, T, hears = H.fresh(7, "music")
    local got = {}
    hears.sound = function(name, at) got[#got + 1] = ("%.4g %s"):format(at, name) end
    hears.problem = function(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line), text) end
    local ok, line, text = run:start(small["page: " .. c.name])
    if not ok then got[1] = ("line %d: %s"):format(line, text) end
    while ok and T.now < 10 * T.SECOND do run:step() end             -- longer than any of them
    table.sort(got)                                                  -- at one moment nothing comes first
    got = table.concat(got, " | ")
    H.check("music: patterns, " .. c.name, got == table.concat(c.plays, " | ") and #c.plays > 0, got)
  end) end end
end
local UNDER_A_LOOP = 'bass\n  loop "0 2 4"\n    HERE'
return {
  small = function(H)
    small.sets_tempo_then = "k = 1\n" .. small.sets_tempo
    for _, c in ipairs(on_the_page(H)) do if c.name ~= LAST then small["page: " .. c.name] = table.concat(c.program, "\n") end end
    return { music = small }
  end,
  examples = { around = UNDER_A_LOOP, sound = "HERE", play = "HERE", loop = "HERE", wave = "bass\n  HERE", bar = UNDER_A_LOOP, chance = UNDER_A_LOOP },
  main = function(H)
    H.module("tests/programs")(H, { "apps/music/examples", "apps/music/tests/hard" }, MORE)
    H.module("tests/check")(H, { "apps/music/tests/written/a", "apps/music/tests/written/b", "apps/music/tests/written/c" }, tests, prepare)
    H.module("apps/music/tests/strudel/match")(H)
    patterns(H)
    local function expect(name, source, want)                        -- when each sound came, or what was told
      name = "music: " .. name
      H.try(name, function()
        local run, T, hears = H.fresh(7, "music")
        local got = {}
        hears.sound = function(name, at) got[#got + 1] = ("%.3f %s"):format(at, name) end
        hears.problem = function(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
        local ok, line, text = run:start(source)
        if not ok then got[1] = ("line %d: %s"):format(line, text) end
        while ok and T.now < 5 * T.SECOND do run:step() end
        got = table.concat(got, " | ")
        H.check(name, got == want, ("gives `%s` and should give `%s`"):format(got, want))
      end)
    end
    expect("4 beats at tempo 120", small.at_120, "2.000 x")
    expect("4 beats at tempo 240", small.at_240, "1.000 x")
    expect("bars and beats together", small.mixed, "3.500 x")
    expect("beats follow a tempo that changes later", small.later, "1.000 x")
    expect("beats as text", small.text, "0.000 4beats 1bars 1.5s")
    expect("a word that has to go under a pattern", small.alone, "line 1: " .. UNDER)
    expect("the same from a taught word, while it runs", small.taught, "line 2: " .. UNDER)
    expect("a time without a unit", small.no_unit, "line 1: 2 what? Write 2s, or 2beats.")
    expect("a unit nobody knows", small.strange_unit, "line 1: There is no unit `hours` here. Tell knows only `s`, `ms`, `beats`, `bars` and `%`.")
    expect("a name after each that is a unit", small.own_unit, "")
    expect("bar as a value after a number", small.bar_value, "")
    expect("a slip next to bar", small.bar_slip, "line 3: There is no `cuont` here. Did you mean `count`?")
    expect("two patterns", small.twice, "line 2: `loop` got two of the same kind: c3 and e3.")
    expect("what is left over by 0", small.by_zero, "line 1: Nothing can be divided by 0.")
    expect("a sign no pattern has", small.odd_sign, "line 2: `&` doesn't fit in a pattern.")
    expect("a pattern of only a time", small.no_text, 'line 2: Loop what? For example: loop "bd sd"')
    expect("a scale nobody knows", small.odd_scale, 'line 3: Scale needs a note and a kind, like: scale "c4 minor"')
    expect("tempo 0", small.no_tempo, "line 1: `tempo` is always a number above 0, and this is the number 0.")
    expect("tempo below 0", small.back, "line 1: `tempo` is always a number above 0, and this is the number -1.")
    expect("higher with a text", small.higher, 'line 3: `higher` needs a whole number, and this is the text "a". For example: higher 7')
    expect("higher with a half", small.higher_half, "line 3: `higher` needs a whole number, and this is the number 0.5. For example: higher 7")
    expect("higher that goes down", small.higher_down, "0.000 g2")
    expect("a pattern of 0s", small.long, 'line 2: `loop` needs a time above 0s, and this is the time 0s. For example: loop "bd sd"')
    expect("a number for a pattern", small.number, "line 2: `loop` can't use the number 5. It takes: text, time.")
    expect("a pattern that isn't closed", small.open, "line 2: This pattern is missing a ]")
    expect("every 0 bars", small.every, "line 3: Every needs a time above 0s, and this is 0s.")
    expect("fast 0", small.fast, "line 3: `fast` needs a number above 0, and this is the number 0. For example: fast 2")
    expect("scale with a number", small.scale, 'line 3: Scale needs a note and a kind, like: scale "c4 minor"')
    expect("a wave of 0s", small.wave, "line 2: `wave` needs a time above 0s, and this is the time 0s. For example: filter = wave 300 2000 8bars")
    expect("a wrong value that a taught word gives", small.by_word, "line 2: `pan` is always a number or a wave, and this is the time 2s.")
    expect("a volume that moves", small.moving, "0.000 c3")
    expect("values called as the parts of a pattern", small.fields, "0.000 1 2 3 4 5 6 7 8 9 10 | 0.000 c3")
    local once = "This `if` looks only once, right at the start. To do it each time it happens: `when key f`. To do it for as long as it lasts: `while key f`"
    H.planted("music", {
      { "music: wait 4 beats", 'wait 4 beats\nsound "x"', "line 1: A time is one piece: `wait 4beats`", fix = { "wait 4beats" } },
      { "music: every bar", 'every bar\n  sound "x"', "line 1: A time needs a number: `every 1bar`", fix = { "every 1bar" } },
      { "music: loop without quotes", 'bass\n  loop c3 e3', 'line 2: Text needs quotes: `loop "c3 e3"`', fix = { 'loop "c3 e3"' } },
      { "music: if key in a thing", 'bass\n  if key f\n    sound "x"', "remark line 2: " .. once, fix = { "when key f", "while key f" } },
      { "music: volume as a text", 'bass\n  volume = "loud"', 'line 2: `volume` is always a number or a wave, and this is the text "loud".', why = "Tell can't know which number" },
    })
    expect("what is left over of a big number", small.leftover, "0.000 1 2 -2 1.5")
    for name, want in pairs { sums = "sin", by_chance = "chance", odds = "chance slack" } do H.module("tests/maths").asks(H, "music", small[name], want) end
    local function in_its_place(name, twice, seconds, seconds_then, want)
      local hits = {}
      for hit, at in (H.replaced("music", twice, seconds, seconds_then)):gmatch("sound (%S+) (%S+)") do hits[#hits + 1] = at .. " " .. hit end
      H.check("music: replaced, " .. name, table.concat(hits, ", ") == want, table.concat(hits, ", "))
    end
    -- a bar is 2 s
    in_its_place("the drums begin anew and play once", { small.anew, small.anew_then }, 1.1, 2, "0 c1, 0 bd, 1 bd, 1.1 sd, 2 c1, 2.1 sd")
    in_its_place("the bass goes on in the middle of its lines", { small.lines, small.lines_then }, 5, 3, "0 c1, 0 bd, 2 c2, 2 bd, 4 c3, 4 bd, 5 sd, 6 c4, 7 sd")
    in_its_place("a new one above", { small.lines, small.lines_more }, 5, 2, "0 c1, 0 bd, 2 c2, 2 bd, 4 c3, 4 bd, 5 e4, 6 c4, 6 bd")
    in_its_place("a tempo that another one has set stays", { small.sets_tempo, "k = 1\n" .. small.sets_tempo }, 4.2, 1.5, "0 c1, 4 c1, 5 c1")
    local function begin()                                           -- the whole song, however its host cuts time
      local run, _, hears = H.fresh(7, "music")
      local got = {}
      hears.sound = function(name, at, who) got[#got + 1] = ("%.9f %s %s"):format(at, who, name) end
      hears.problem = function(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line), text) end
      assert(H.begin(run, "apps/music/examples/song.tell"))
      return run, function() return table.concat(got, "\n") end
    end
    local SECOND = H.module("moment").SECOND
    local function crash(send) send("down", "f"); send("up", "f") end
    local heard = H.module("tests/time").every_way(H, "a song", begin, { { 48000 * 14700, crash }, { 9.3 * SECOND, crash } }, 30 * SECOND)
    local _, crashes = heard:gsub("crash", "")
    H.check("music: the song was heard", #heard > 5000 and crashes == 2 and heard:find("bass c2", 1, true) ~= nil, heard:sub(1, 300))
  end,
  slips = function(H)
    -- the floor: measured 2026-12-23
    H.module("tests/slips")(H, { name = "music", floor = { 200, 227 }, named = 201, through = "apps/music/tests/slips-through.txt",
      folders = { "apps/music/examples", "apps/music/tests/hard", "apps/music/tests/strudel", "apps/music/tests/written/c" } })
  end,
}
