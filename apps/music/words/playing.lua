-- The words for music, and what every instrument has. Whoever runs Tell hears each hit: `tells` "sound".
return function(app, patterns, notes)
local fail = app.fail

-- ---------------------------------------------------------------- what an instrument has
app.sort { name = "wave" }                                           -- a number that goes up and down by itself
local saw = app.value { name = "saw", sort = "voice" }
app.value { name = "sine", sort = "voice" }
app.value { name = "pulse", sort = "voice" }
local TEMPO = 120                                                    -- beats a minute
app.setting { name = "tempo", kind = "number", above = 0, start = TEMPO, whole = true,
  help = "How fast the song is, in beats a minute. One song has one tempo." }
app.setting { name = "voice", kind = "voice", start = saw, help = "What it sounds like." }
local SET = { volume = { 1, "How loud it is: 50% is half as loud." },
  pan = { 0.5, "Where it plays: 0 is left, 1 is right." },
  filter = { 20000, "How bright it sounds: nothing above so many Hz is heard." },
  room = { 0, "How much of the room is heard, from 0 to 1." },
  speed = { 1, "How fast a sample plays: 2 is twice as fast." } }
for name, d in pairs(SET) do app.setting { name = name, kind = "number wave", start = d[1], help = d[2] } end

local BEATS = 4                                                      -- in a bar
local function beat() local song = app.program(); return 60 / (song and song.tempo or TEMPO) end
local function bar() return BEATS * beat() end
app.unit { name = "beat", shown = "beats", seconds = beat }
app.unit { name = "bar", shown = "bars", seconds = bar }
local function in_bars(t) return app.kind(t) == "time" and app.seconds(t) / bar() or t end

-- ---------------------------------------------------------------- playing a pattern
-- What the lines under a `loop` are about, and what they change: layer -> { hits, a pattern; round, the bar it is in,
-- from 0; copies, more layers; and what `scale`, `chords` and `slices` said, which a copy has from the one it is of }
local about = setmetatable({}, { __mode = "k" })
local function new_layer(me, hits, round)
  local on = app.layer(me, function(length) return (round + 1) % in_bars(length) == 0 end)
  about[on] = setmetatable({ hits = hits, round = round, copies = {} }, { __index = about[me] })
  return on
end
local function change(on, fn, ...)                                   -- its pattern, and those of its copies
  local a = about[on]
  a.hits = fn(a.hits, ...)
  for _, copy in ipairs(a.copies) do change(copy, fn, ...) end
end
local function names_of(a, hit)                                      -- what one hit finally is
  if a.slices then return { ("%s:%s/%s"):format(a.slices.sample, hit.name, app.text(a.slices.count)) } end
  local number = tonumber(hit.name)
  if number and a.scale then return { notes.in_scale(a.scale, number + hit.up) } end
  return a.chords and notes.chord(hit.name, hit.up) or { notes.higher(hit.name, hit.up) }
end
local function collect(on, round, out)
  local a = about[on]
  for _, hit in ipairs(a.hits(round)) do out[#out + 1] = { hit = hit, on = on } end
  for _, copy in ipairs(a.copies) do collect(copy, round, out) end
  return out
end
-- at, len: in seconds. bar: at, in bars. What comes after `volume` only a pattern has
local HIT = { { "name", "text" }, { "at", "number" }, { "who", "text" }, { "len", "number" }, { "voice", "name" },
  { "volume", "number" } }
for _, name in ipairs { "bar", "pan", "filter", "room", "speed" } do
  HIT[#HIT + 1] = { name, "number", maybe = true } end
app.tells { name = "sound", takes = HIT }
app.offers { name = "shows", run = function() return {} end }        -- nothing is written anywhere
local function now(on, what, at)                                     -- a setting of an instrument, or of a pattern
  local v = app.fits(what, on[what])
  return app.kind(v) == "wave" and v.moving(at) or v
end
local ROUND = 1e-6                                                   -- of a bar: this far before it is in it already
local function one_bar(me, text, length, lines)                      -- the lines under it run again for every bar
  local from, len = app.moment(), app.seconds(length)
  local round = math.floor(app.seconds(from) / len + ROUND)
  local on = new_layer(me, patterns.pattern(text), round)
  if lines then lines(on) end
  local out = collect(on, round, {})
  table.sort(out, function(x, y) return x.hit.a < y.hit.a end)
  for _, h in ipairs(out) do
    local due = app.later(from, app.time(h.hit.a * len, "s"))
    local at = app.seconds(due)
    app.wait_until(due)
    for _, name in ipairs(names_of(about[h.on], h.hit)) do
      local function set(what) return now(h.on, what, at) end
      app.tell("sound", name, at, app.text(me), h.hit.len * len, set "voice", set "volume", at / len, set "pan",
        set "filter", set "room", set "speed")
    end
  end
  app.wait_until(app.later(from, length))
end
local function long() return { "long", "time", above = app.time(0, "s"), start = app.time(1, "bar") } end
app.word { name = "play", help = "Plays a pattern once, and then the next line comes.", example = 'play "bd sd"',
  takes = { { "pattern", "text" }, long() }, any_order = true, takes_time = true, opens = "pattern", run = one_bar }
app.word { name = "loop", help = "Plays a pattern again and again, one bar each time.", example = 'loop "bd sd"',
  takes = { { "pattern", "text" }, long() }, any_order = true, takes_time = true, opens = "pattern",
  run = function(...) while true do one_bar(...) end end }
local SHORT = 0.3                                                    -- seconds one hit is long
app.word { name = "sound", help = "One hit, right now.", example = 'sound "crash"', takes = { { "name", "text" } },
  run = function(me, name)
    local at = app.seconds(app.moment())
    app.tell("sound", name, at, app.text(me), SHORT, now(me, "voice", at), now(me, "volume", at))
  end }

-- ---------------------------------------------------------------- what the lines under a pattern do
local function under(d) d.under = "pattern"; app.word(d) end
under { name = "fast", help = "Plays it so many times as fast.", example = "fast 2",
  takes = { { "times", "number", above = 0 } }, run = function(on, times) change(on, patterns.faster, times) end }
under { name = "slow", help = "Plays it so many times as slowly.", example = "slow 2",
  takes = { { "times", "number", above = 0 } }, run = function(on, times) change(on, patterns.faster, 1 / times) end }
under { name = "late", help = "Plays it so much later.", example = "late 0.25bars",
  takes = { { "by", "time number" } }, run = function(on, by) change(on, patterns.later, in_bars(by)) end }
under { name = "reverse", help = "Plays each bar backwards.", example = "reverse",
  run = function(on) change(on, patterns.backwards) end }
under { name = "higher", help = "So many half steps higher, or in a scale so many of its notes.", example = "higher 7",
  takes = { { "by", "number", whole = true } }, run = function(on, by) change(on, patterns.higher, by) end }
under { name = "rhythm", help = "Plays what is there in another rhythm: `x` is a hit.",
  example = 'rhythm "x ~ x x"', takes = { { "pattern", "text" } },
  run = function(on, text) change(on, patterns.in_rhythm, patterns.pattern(text)) end }
under { name = "copy", help = "Plays it a second time beside itself. Lines under it change only the copy.",
  example = "copy", opens = "pattern",
  run = function(on, lines)
    local a = about[on]
    local copy = new_layer(on, a.hits, a.round)
    if lines then lines(copy) end
    a.copies[#a.copies + 1] = copy
  end }
under { name = "scale", help = "The numbers in the pattern are the notes of a scale, counted from 0.",
  example = 'scale "c4 minor"', takes = { { "scale", "text" } },
  run = function(on, text)
    about[on].scale = notes.scale(text)
      or fail('Scale needs a note and a kind, like: scale "c4 minor"')
  end }
under { name = "chords", help = "The names in the pattern are chords, like `Cm7` or `F`.", example = "chords",
  run = function(on) about[on].chords = true end }
under { name = "slices", help = "Cuts a sample into so many pieces. The numbers in the pattern say which, from 0.",
  example = 'slices "break" 8', takes = { { "sample", "text" }, { "count", "number" } },
  run = function(on, sample, count) about[on].slices = { sample = sample, count = count } end }

-- ---------------------------------------------------------------- values
app.word { name = "bar", help = "Which bar the song is in, counted from 1.", example = "if bar > 8", gives = "number",
  changes = "always",
  run = function(me)
    local a = about[me]
    return (a and a.round or math.floor(app.seconds(app.moment()) / bar() + ROUND)) + 1
  end }
app.word { name = "chance", help = "Yes so often, by chance: 30% is about 3 times out of 10.",
  example = "if chance 50%", takes = { { "odds", "number" } }, gives = "yes or no", changes = "between",
  run = function(_, odds) return app.maths.chance() < odds end }
app.word { name = "wave", help = "A number that goes from the first to the second and back, over and over.",
  example = "filter = wave 300 2000 8bars", gives = "wave",
  takes = { { "low", "number" }, { "high", "number" }, { "long", "time", above = app.time(0, "s") } },
  run = function(_, low, high, length)
    local function moving(at)
      return low + (high - low) * (0.5 + 0.5 * app.maths.sin(2 * math.pi * at / app.seconds(length)))
    end
    return { name = "wave", sort = "wave", moving = moving }
  end }
end
