-- SOUND.md: reads the page itself, does every example on it and compares with what the page says, as tests/rules.lua does for RULES.md, whose reading it takes.
-- What happens stands below an example as
--   Goes in: 1, 0, 0                       the samples, on both sides, at 48,000 a second. Or two lines: `Goes in left: ...` and `Goes in right: ...`
--   Turned: `amount` to 960 at sample 2    a hand turns that knob just before that sample, the first one being 1
--   Comes out: 0.5, 0.25, 0.125            to 9 digits. Or `Comes out left: ...` and `Comes out right: ...`
--   On line 3 Tell says: ...               before it begins, or, with samples above it, while it plays
--   On line 1 Tell remarks: ...            it plays, but that line may not be meant so
-- Each word of the app `sound` and of the library that a sound may have, each of Tell's words that it may have, and each row of compiler/sound/refused.lua needs its place.
local PAGE, APP, RATE = "SOUND.md", "sound", 48000
local TELLS = "every if else repeat stop teach give is not and or yes no use"
-- rows that no program of the app `sound` can get, since that has no such thing: what the page says of it
local ONLY_SAID = { unit = "A unit that some app has, like `2laps`, isn't possible.",
  ["in repeat"] = "it can't stand in a `repeat`: it remembers what came before, and each round would count as a sample." }

local function numbers(s)                                            -- "1, 0.5, -1", or nothing if it is anything else
  local r = {}
  for x in (s .. ", "):gmatch("(.-), ") do
    local n = tonumber(x)
    if not n then return nil end
    r[#r + 1] = n + 0.0
  end
  return r
end
local function reads(l, e)                                           -- see `examples` in tests/rules.lua
  local way, side, rest = l:match("^(%a+ %a+) ?(%a*): (.*)$")
  if way == "Goes in" or way == "Comes out" then
    local list = numbers(rest)
    local to = way == "Goes in" and "goes" or "shows"
    if not list or side ~= "" and side ~= "left" and side ~= "right" then return true, "write: " .. way .. ": 1, 0.5, 0" end
    e[to] = e[to] or {}
    if side ~= "right" then e[to].left = list end
    if side ~= "left" then e[to].right = list end
    return true
  end
  if l:find("^Turned") then
    local name, value, at = l:match("^Turned: `(%w+)` to (%S+) at sample (%d+)$")
    e.turned = name and { name = name, at = tonumber(at), value = value == "yes" and 1 or value == "no" and 0 or tonumber(value) + 0.0 }
    return true, not name and "write: Turned: `amount` to 960 at sample 2" or nil
  end
  return false
end

-- { left, right, tells = { { line, text } }, remarks = the same }, and the row of refused.lua if one was told
local function played(H, compile, row, vocabulary, joined, e)
  local source = joined(e)
  local before = e.other and select(2, e.other.code:gsub("\n", "")) + 1 or 0
  local ok, facts, text = compile(source, vocabulary)
  if not ok then return { tells = { { line = facts - before, text = text } }, remarks = {} }, row() end
  local remarks = {}
  for i, r in ipairs(facts.remarks) do remarks[i] = { line = r.line - before, text = r.text } end
  if not e.goes then return { tells = {}, remarks = remarks }, row() end
  local sound, told, n = H.sound(APP, source), {}, #e.goes.left
  local p, out, knob = sound.new(RATE, told), { {}, {} }, nil
  for i = 1, n do out[1][i], out[2][i] = 0.0, 0.0 end
  for i, k in ipairs(facts.sound.knobs) do if e.turned and k.name == e.turned.name then knob = i end end
  local at = knob and e.turned.at or n + 1
  p.play(e.goes.left, e.goes.right, out[1], out[2], 1, at - 1)
  if knob then p.turn(knob, e.turned.value); p.play(e.goes.left, e.goes.right, out[1], out[2], at, n) end
  local got = { left = out[1], right = out[2], tells = {}, remarks = remarks }
  for line, why in pairs(told) do if why ~= 0 then got.tells[#got.tells + 1] = { line = line - before, text = sound.why[why] } end end
  table.sort(got.tells, function(a, b) return a.line < b.line end)
  return got, row()
end
local function differs(rules, e, got)                                       -- nothing, or what isn't as the page says
  local other = rules.told_other(e, got)
  if other then return other end
  if (e.goes ~= nil) ~= (e.shows ~= nil) then return "`Goes in` and `Comes out` belong together" end
  for _, side in ipairs(e.shows and { "left", "right" } or {}) do
    local want, is = e.shows[side], got[side]
    if not want or not is or #want ~= #is then return "there are more numbers on one side than on the other" end
    for i, x in ipairs(want) do
      if math.abs(x - is[i]) > 1e-9 * math.max(1, math.abs(x)) then return ("sample %d on the %s should be %.10g and is %.10g"):format(i, side, x, is[i]) end
    end
  end
end

local function main(H)
  local rules, vocabulary = H.module("tests/rules"), H.vocabulary(APP)
  local source = H.source(PAGE)
  local list, wrong = rules.examples(source, reads)
  H.check("sound page: it has its shape", #wrong == 0, table.concat(wrong, " | "))
  local compile, row, ROWS = H.module("tests/sound").watched(H)
  local seen, missed = {}, {}
  for _, e in ipairs(list) do
    local name = ("sound page: %s %d"):format(e.rule, e.number)
    H.try(name, function()
      local got, refused = played(H, compile, row, vocabulary, rules.joined, e)
      if refused then seen[refused] = true end
      local note = differs(rules, e, got)
      H.check(name, not note, note)
      -- is a change noticed? One number of what comes out, and one letter of what is told
      if e.shows then
        local x = e.shows.right
        x[#x] = x[#x] + 0.001
        if not differs(rules, e, got) then missed[#missed + 1] = name end
        x[#x] = x[#x] - 0.001
      end
      local one = e.tells[1] or e.remarks[1]
      if one then
        one.text = one.text .. "x"
        if not differs(rules, e, got) then missed[#missed + 1] = name end
      end
    end)
  end
  H.check("sound page: a changed result is noticed", #missed == 0 and #list > 50, table.concat(missed, ", "))
  for name in pairs(ROWS) do
    local said = ONLY_SAID[name]
    H.check("sound page: `" .. name .. "` has its place", seen[name] or said and source:find(said, 1, true) ~= nil, "no example gets this message")
  end
  local words = {}
  for w in TELLS:gmatch("%a+") do words[w] = true end
  for _, all in ipairs { vocabulary.words, vocabulary.settings } do for name, x in pairs(all) do if x.sound then words[name] = true end end end
  local none = rules.uncovered(list, words)
  H.check("sound page: each word has an example", #none == 0, "none for: " .. table.concat(none, " "))
  for name, said in pairs { ["no number"] = "Goes in: 1, x", ["another side"] = "Comes out top: 1", ["no knob"] = "Turned: to 5" } do
    local _, bad = rules.examples("## a\n    every sample\n      sound = 0\n" .. said .. "\n", reads)
    H.check("sound page: a page with " .. name, #bad > 0, "nothing was said about it")
  end
end
return { main = main, small = function(H)
  local rules, r = H.file("tests/rules"), {}
  for i, e in ipairs((rules.examples(H.source(PAGE), reads))) do r[PAGE .. " " .. i] = rules.joined(e) end
  return { [APP] = r }
end }
