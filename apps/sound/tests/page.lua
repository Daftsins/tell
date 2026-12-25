-- The recordings and the page of listen.sh, on Lua 5.4, from the top folder:
--   page.lua phrase OUT                             what goes in: some plucked notes and a drum of noise, made here, 6 s at 48,000, as raw doubles
--   page.lua waves WORK TO NAME PROGRAM.tell        live.wav, made.wav and difference.wav in TO, from the numbers test.sh left in WORK. Prints the row of the page
--   page.lua page WORK ROWS TO                      index.html from the rows and test.sh's table
-- Raw doubles are left and right of the first sample, then of the second, as render.lua writes them.
local RATE, SECONDS, LOUDER = 48000, 6, 1000000                      -- LOUDER: 120 dB
local function read(path) local f = assert(io.open(path, "rb")); local s = f:read("a"); f:close(); return s end
local function put(path, text) local f = assert(io.open(path, "wb")); f:write(text); assert(f:close()) end
local DO = {}

-- ---------------------------------------------------------------- what goes in
-- { when, pitch in Hz, from the left 0 to the right 1 }: A minor without half steps, and a second of nothing at the end, so an echo is heard alone
local NOTES = { { 0, 220, 0.3 }, { 0.5, 329.63, 0.7 }, { 1, 440, 0.5 }, { 1.5, 392, 0.3 }, { 2, 261.63, 0.7 }, { 2.75, 329.63, 0.4 }, { 3, 440, 0.6 }, { 3.5, 587.33, 0.5 },
  { 4, 220, 0.5 } }
local DRUM = { 0.25, 1.25, 2.25, 2.5, 3.25, 4.25 }
function DO.phrase(out)
  local n, seed = RATE * SECONDS, 1
  local left, right = {}, {}
  for i = 1, n do left[i], right[i] = 0.0, 0.0 end
  local function noise() seed = seed * 16807 % 2147483647; return seed / 1073741823.5 - 1 end     -- as in render.lua
  for _, note in ipairs(NOTES) do                                    -- a string: noise that goes round and gets duller (Karplus and Strong 1983)
    local long, string = math.floor(RATE / note[2] + 0.5), {}
    for i = 1, long do string[i] = noise() end
    local at, from = 1, math.floor(note[1] * RATE)
    for i = from + 1, math.min(n, from + RATE) do
      local v = string[at]
      string[at] = (v + string[at % long + 1]) * 0.498
      at = at % long + 1
      v = v * 0.3 * math.min(1, (from + RATE - i) / 2400)
      left[i], right[i] = left[i] + v * (1 - note[3]), right[i] + v * note[3]
    end
  end
  for _, when in ipairs(DRUM) do
    local from = math.floor(when * RATE)
    for i = 0, math.floor(RATE * 0.2) do
      local v = noise() * 0.3 * math.exp(-i / RATE * 35)
      left[from + i + 1], right[from + i + 1] = left[from + i + 1] + v, right[from + i + 1] + v
    end
  end
  local r = {}
  for i = 1, n do r[i] = string.pack("<dd", left[i], right[i]) end
  put(out, table.concat(r))
end

-- ---------------------------------------------------------------- the recordings
local function wave(path, text, times)                               -- 24 bit, both sides. What is above 1 is cut off there
  local n, r = #text // 8, {}
  for i = 1, n do
    local v = math.max(-1, math.min(1, string.unpack("<d", text, i * 8 - 7) * times))
    r[i] = string.pack("<i3", math.floor(v * 8388607 + 0.5))
  end
  put(path, "RIFF" .. string.pack("<I4", 36 + n * 3) .. "WAVEfmt " .. string.pack("<I4I2I2I4I4I2I2", 16, 1, 2, RATE, RATE * 6, 6, 24) .. "data" .. string.pack("<I4", n * 3)
    .. table.concat(r))
end
local function loudest(text)
  local most = 0
  for i = 1, #text, 8 do most = math.max(most, math.abs((string.unpack("<d", text, i)))) end
  return most
end
local function safe(s) return (s:gsub("[&<>\"]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;" })) end
function DO.waves(work, to, name, program)
  local live, made = read(("%s/%s-phrase.raw"):format(work, name)), read(("%s/made/%s-phrase.raw"):format(work, name))
  assert(#live == #made and #live == RATE * SECONDS * 16, "the two aren't equally long")
  local r = {}
  for i = 1, #live, 8 do r[#r + 1] = string.pack("<d", string.unpack("<d", live, i) - string.unpack("<d", made, i)) end
  local difference = table.concat(r)
  -- louder than a file can be: both are made quieter by the same, and the page says so
  local most = math.max(loudest(live), loudest(made))
  local times = most > 1 and 0.9 / most or 1
  wave(to .. "/live.wav", live, times); wave(to .. "/made.wav", made, times); wave(to .. "/difference.wav", difference, LOUDER)
  local apart = loudest(difference)
  local note = read(program):match("^%-%- ([^\r\n]*)") or ""
  note = note:match("^.-%.%f[%s]") or note                           -- its first sentence
  if times ~= 1 then note = note .. (" (%d dB quieter here, or it would be too loud)"):format(math.ceil(-20 * math.log(times, 10))) end
  print(table.concat({ name, program:match("([^/]+)%.tell$") or name, note:gsub("\t", " "), apart == 0 and live == made and "0" or ("%.3g"):format(apart) }, "\t"))
end

-- ---------------------------------------------------------------- the page
local function base64(s)
  local ABC, r = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = a << 16 | (b or 0) << 8 | (c or 0)
    for k = 0, 3 do
      local at = (n >> 18 - 6 * k & 63) + 1
      r[#r + 1] = (k == 2 and not b or k == 3 and not c) and "=" or ABC:sub(at, at)
    end
  end
  return table.concat(r)
end
local function font(name, weight, file)
  return ("@font-face { font-family: '%s'; font-weight: %d; src: url(data:font/ttf;base64,%s); }\n"):format(name, weight, base64(read("apps/window/mac/fonts/" .. file)))
end
-- The colors are those of apps/window/mac/Style.swift
local HEAD = [[
:root { color-scheme: dark; --bg: #000000; --bone: #E8E4DA; --dim: #8B8983; --line: #383734; --live: #5BC8FF; --wrong: #FF453A;
  --word: 'Mluvka', system-ui, sans-serif; --num: 'Azeret Mono', ui-monospace, monospace; --text: 12px; --small: 11px; --row: 28px; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { background: var(--bg); color: var(--bone); font: 450 var(--text)/1.4 var(--word); min-width: 1180px; padding-bottom: 24px; }
header { height: 32px; display: flex; align-items: center; gap: 16px; padding: 0 12px; }
header b { font-weight: 700; }
header span { color: var(--dim); }
header span:last-child { margin-left: auto; font: 400 var(--small) var(--num); }
table { width: 100%; border-collapse: collapse; }
th { background: var(--bone); color: var(--bg); font-weight: 450; text-align: left; padding: 3px 12px; vertical-align: bottom; }
th:nth-child(n+6) { width: 96px; }
td { height: var(--row); padding: 5px 12px; border-bottom: 1px solid var(--line); vertical-align: middle; }
td:nth-child(2) { color: var(--dim); }
.n { font: 400 var(--small) var(--num); white-space: nowrap; }
.no { color: var(--wrong); }
.why { padding: 10px 12px; color: var(--wrong); }
.play { display: flex; align-items: center; gap: 8px; width: 132px; height: 18px; background: none; border: 0; color: inherit; font: inherit; cursor: pointer; }
.play i { font-style: normal; border: 1px solid var(--bone); width: 40px; line-height: 16px; text-align: center; flex: none; }
.play u { display: block; border: 1px solid var(--bone); height: 9px; flex: 1; }
.play u::before { content: ''; display: block; height: 100%; width: var(--at, 0%); background: var(--bone); }
.play:hover, .play:focus-visible, .play.on { color: var(--live); outline: 0; }
.play:hover i, .play:hover u, .play:focus-visible i, .play:focus-visible u, .play.on i, .play.on u { border-color: var(--live); }
.play.on i { background: var(--live); color: var(--bg); }
.play.on u::before { background: var(--live); }
.play.gone { color: var(--wrong); }
footer { position: fixed; left: 0; right: 0; bottom: 0; height: 24px; background: var(--bg); border-top: 1px solid var(--bone); padding: 0 12px; line-height: 23px; color: var(--dim); }
footer b { color: var(--bone); font-weight: 700; }
]]
local SCRIPT = [[
let now = null
const hint = document.querySelector('footer'), first = hint.innerHTML
const says = { live: 'your program, as you hear it while you tune it', 'c++': 'the same as c++, as a plugin has it',
  difference: 'the one taken away from the other, and made 120 dB louder: a million times. silent means that they are the same' }
function stop() { if (now) { now.sound.pause(); now.classList.remove('on'); now.firstChild.textContent = 'play'; now = null } }
for (const b of document.querySelectorAll('.play')) {
  const sound = b.sound = new Audio(b.dataset.file)
  sound.preload = 'auto'
  sound.onloadedmetadata = () => { b.dataset.ready = sound.duration }
  sound.onerror = () => { b.classList.add('gone'); b.firstChild.textContent = 'gone' }
  sound.onended = () => { stop(); sound.currentTime = 0; b.style.setProperty('--at', '0%') }
  b.onclick = e => {
    const bar = b.lastChild.getBoundingClientRect(), there = e.detail && e.clientX >= bar.left
    const was = now
    if (was === b && !there) return stop()
    if (there) sound.currentTime = (e.clientX - bar.left) / bar.width * sound.duration
    else if (was && was.dataset.name === b.dataset.name) sound.currentTime = was.sound.currentTime
    stop(); now = b; b.classList.add('on'); b.firstChild.textContent = 'stop'; sound.play()
  }
  b.onmouseenter = b.onfocus = () => { hint.innerHTML = '<b></b> · ' + says[b.dataset.what] + '. press another one of its row to go on there at the same place'
    hint.firstChild.textContent = b.dataset.name + ', ' + b.dataset.what }
  b.onmouseleave = b.onblur = () => { hint.innerHTML = first }
}
setInterval(() => { if (now) now.style.setProperty('--at', now.sound.currentTime / now.sound.duration * 100 + '%') }, 33)
]]
local MARK = "<!-- made by apps/sound/listen.sh -->"
local function cells(line) local r = {} for c in (line .. "  "):gmatch("(.-)%s%s+") do if c ~= "" then r[#r + 1] = c end end return r end
function DO.page(work, rows, to)
  local heads, checked, why, at = nil, {}, {}, 0
  local rows_of = {}
  for line in io.lines(rows) do
    local name, called, what, apart = line:match("^(.-)\t(.-)\t(.-)\t(.*)$")
    rows_of[#rows_of + 1] = { name = name, called = called, what = what, apart = apart }
  end
  for line in io.lines(work .. "/table.txt") do                      -- the heads, a line for each program, and then what is wrong
    at = at + 1
    if at == 1 then heads = cells(line)
    elseif at <= #rows_of + 1 then local c = cells(line); checked[table.remove(c, 1)] = c
    else why[#why + 1] = line end
  end
  local out = { "<!doctype html>\n", MARK, "\n<html lang=\"en\"><head><meta charset=\"utf-8\"><title>Sound recordings</title><style>\n",
    font("Mluvka", 450, "Mluvka-450.ttf"), font("Mluvka", 700, "Mluvka-700.ttf"), font("Azeret Mono", 400, "AzeretMono-400.ttf"), HEAD, "</style></head><body>\n",
    "<header><b>sound recordings</b><span>each program live in tell, as c++, and what is between them</span><span>tell ", dofile("version.lua").text, "</span></header>\n",
    "<table><tr><th>program<th>what it does<th>live<th>c++<th>difference<th>its loudest sample" }
  for _, h in ipairs(heads) do out[#out + 1] = "<th>" .. safe(h:lower()) end
  out[#out + 1] = "</tr>\n"
  for _, r in ipairs(rows_of) do
    local function player(what, file)
      return ('<td><button class="play" data-name="%s" data-what="%s" data-file="%s/%s.wav" aria-label="%s, %s"><i>play</i><u></u></button>'):format(safe(r.called), what, r.name, file,
        safe(r.called), what)
    end
    out[#out + 1] = ("<tr><td>%s<td>%s%s%s%s<td class=\"n%s\">%s"):format(safe(r.called), safe(r.what), player("live", "live"), player("c++", "made"), player("difference", "difference"),
      r.apart == "0" and "" or " no", r.apart)
    for _, c in ipairs(checked[r.name]) do out[#out + 1] = ('<td class="n%s">%s'):format(c == "NO" and " no" or "", c:lower()) end
    out[#out + 1] = "</tr>\n"
  end
  out[#out + 1] = "</table>\n"
  for _, line in ipairs(why) do out[#out + 1] = ('<p class="why">%s</p>\n'):format(safe(line)) end
  out[#out + 1] = "<footer>point at something, and here it says what it is</footer>\n<script>\n" .. SCRIPT .. "</script></body></html>\n"
  put(to, table.concat(out))
end
if not DO[arg[1]] then print("page.lua phrase, waves or page: see on top of it"); os.exit(2) end
DO[arg[1]](table.unpack(arg, 2))
