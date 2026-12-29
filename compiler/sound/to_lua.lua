-- The Lua of a sound, from its steps (steps.lua). It knows nothing of what a person wrote. Runs on Lua 5.1 to 5.5,
-- LuaJIT and Luau, and needs nothing of Tell. The text gives a table:
--   sides, knobs: { start, from, to, kind } for each. why: what each number of `told` means
--   before: so many lines at the top came from other files (`use`), so line 12 of `told` is 12 - before in this one
--   new(rate, told): takes all memory, and gives { turn(i, value), snap(), reset(), play(in_left, in_right, out_left,
--     out_right, from, to) }. After `snap` each knob is where it was turned to, without a glide. The four are lists of
--     numbers from 1 on, and in and out may be the same. A yes or no is turned to 1 or 0, and the first knob is number
--     1. `told` is a list with a 0 for each line that can say something, and gets a number of `why` there. After `new`
--     nothing makes a text or a table.
--   A sound with words that a C++ part works out (steps.lua: `parts`) has new(rate, told, parts) instead.
--     parts(made_of, rate): a new part with all its memory, as two functions: the one that does one step, and the one
--     that sets it back to its beginning. Asked once for each side and each place, only in `new`.
-- Whoever plays it cuts a block where a knob is turned: play, turn, play.
return function(need)
local maths = need("maths")
-- A function of Lua has room for 200 locals, and some of it goes to what Lua and this file need themselves
local LOADED, LOCALS = 90, 170                                       -- those kept while it plays, and all of them
-- The notes in it are written into the Lua of each sound, so they stay as they are. `plus`, of which one of them says
-- that it is in runtime.lua, is in values.lua, the one on top.
local HEAD = [[
local floor, root, size, left_over = math.floor, math.sqrt, math.abs, math.fmod
rate = rate + 0.0
local turn, glide = 1.0 / rate, floor(@glide@ * rate + 0.5) + 0.0
if glide < 1.0 then glide = 1.0 end
local two, power = {}, 1.0
for k = 0, 1023 do two[k] = power power = power * 2.0 end
power = 1.0
for k = 0, -1022, -1 do two[k] = power power = power / 2.0 end
-- a + b or a - b is d. Is that only what a double gets wrong? As `plus` in runtime.lua
local function near(a, b, d)
  a, b = size(a), size(b)
  if b > a then a = b end
  a = a * @same@
  if d > a or d < -a or d ~= d then return d end
  return 0.0
end
-- are a and b the same? As `level` in maths.lua
local function level(a, b)
  if a == b then return true end
  local d, most = size(a - b), size(a)
  if size(b) > most then most = size(b) end
  if most < 1.0 then most = 1.0 end
  most = most * @same@
  if most > @nearest@ then most = @nearest@ end
  if d > most or d - d ~= 0 then return false end
  return a ~= floor(a) or b ~= floor(b)
end
-- which power of 2 is in x
local function exponent(x)
  if not (x >= two[-1022] and x - x == 0) then return 0.0 end
  local e, by = -1022, 1024
  if x >= two[-32] and x < two[32] then e, by = -32, 32 end          -- nearly every number in a sound: half the rounds
  while by >= 1 do
    if e + by <= 1023 and x >= two[e + by] then e = e + by end
    by = by / 2
  end
  return e + 0.0
end]]
-- Only in a sound with such words. own: does a step of each part. again: sets each back
local PARTS = [[
local function part(made_of)
  local next, back
  if parts then next, back = parts(made_of, rate) end
  if not next then error("The C++ part `" .. made_of .. "` is missing.", 0) end
  return next, back
end]]

local function number(n)  -- with all its digits, and never a whole one of Lua's
  local s = ("%.17g"):format(n)
  if not s:find("[.e]") then s = s .. ".0" end
  return n < 0 and "(" .. s .. ")" or s
end
local function filled(text, given) return (text:gsub("@(%w+)@", given)) end

-- ---------------------------------------------------------------- where things are
-- `W` is one function while it is written: out (its lines), at (place -> its name), many (locals there are now), breaks
-- (the loops around, see `leave`). All that outlasts a sample has a slot in the list `s`: W.slots says which.
local function slots_of(sound)
  local r, n = {}, 0
  local function slot(x, name) n = n + 1; r[x] = r[x] or {}; r[x][name] = n; r[n] = { x = x, name = name } end
  for _, k in ipairs(sound.knobs) do
    slot(k, "value")
    if k.place.sort == "number" then slot(k, "left"); slot(k, "end"); slot(k, "step") end
  end
  for _, p in ipairs(sound.kept) do slot(p, "value") end
  for _, x in ipairs(sound.stores) do slot(x, "at"); slot(x, "many"); slot(x, "most") end
  slot(sound, "seed")
  r.count = n
  return r
end
local function put(W, form, ...) W.out[#W.out + 1] = select("#", ...) > 0 and form:format(...) or form end
local function what(W, x)
  if x.rate then return "rate" elseif x.turn then return "turn" end
  if x.v == nil then return W.at[x] end
  return type(x.v) == "number" and number(x.v) or tostring(x.v)
end
-- A new place gets a local, or a slot if there are too many. Gives what stands in front of the `=`
local function begin(W, to)
  if W.many < LOCALS then
    W.many = W.many + 1
    W.at[to] = "t" .. to.n
    return "local t" .. to.n
  end
  W.slots.count = W.slots.count + 1
  W.at[to] = ("s[%d]"):format(W.slots.count)
  return W.at[to]
end

-- ---------------------------------------------------------------- each step
local DO = {}
local all
local function simple(op, form)                                      -- one line with a and b in it
  DO[op] = function(W, x) put(W, "%s = " .. form, begin(W, x.to), what(W, x.a), x.b and what(W, x.b)) end
end
simple("*", "%s * %s"); simple("/", "%s / %s"); simple("both", "%s and %s"); simple("not", "not %s")
simple("minus", "-%s"); simple("square root", "root(%s)"); simple("size", "size(%s)")
simple("floored", "floor(%s) + 0.0")
simple("doubled", "two[%s] or 0.0"); simple("exponent", "exponent(%s)")
for _, op in ipairs { "+", "-" } do
  DO[op] = function(W, x)
    local a, b = what(W, x.a), what(W, x.b)
    put(W, "%s = %s %s %s", begin(W, x.to), a, op, b)
    local t = W.at[x.to]
    if x.near then
      put(W, "if %s <= %s and %s >= -%s and %s ~= 0.0 then %s = near(%s, %s, %s) end", t, W.nearest, t, W.nearest, t, t,
        a, b, t) end
  end
end
-- op -> how it is in Lua, what `level` makes of it, and which difference says that this may be so
local TESTS = { ["<"] = { "<", false, "%s - %s", true }, [">"] = { ">", false, "%s - %s" },
  ["<="] = { "<=", true, "%s - %s" }, [">="] = { ">=", true, "%s - %s", true }, ["is"] = { "==", true } }
for op, how in pairs(TESTS) do
  DO[op] = function(W, x)
    local a, b = what(W, x.a), what(W, x.b)
    put(W, "%s = %s %s %s", begin(W, x.to), a, how[1], b)
    local t = W.at[x.to]
    if not x.near or x.a.sort == "yes" or x.b.sort == "yes" or type(x.a.v) == "boolean" then return end
    local ask = how[2] and "not " .. t or t
    if op == "is" then
      put(W, "if %s and %s - %s <= %s and %s - %s <= %s then %s = level(%s, %s) end", ask, a, b, W.nearest,
        b, a, W.nearest, t, a, b)
      return
    end
    local d = how[4] and how[3]:format(b, a) or how[3]:format(a, b)
    put(W, "if %s and %s <= %s then %s = %slevel(%s, %s) end", ask, d, W.nearest, t, how[2] and "" or "not ", a, b)
  end
end
DO["give"] = function(W, x)
  if not W.at[x.to] then put(W, "%s = %s", begin(W, x.to), what(W, x.a))
  else put(W, "%s = %s", W.at[x.to], what(W, x.a)) end
end
local function declare(W, to)                                        -- a slot is there already
  local front = begin(W, to)
  if front:find("^local") then put(W, front) end
end
DO["values"] = function(W, x) for _, p in ipairs(x.places) do declare(W, p) end end
DO["line"] = function(W, x) put(W, "do"); all(W, x.steps); put(W, "end") end
DO["hiss"] = function(W, x)
  -- Park and Miller 1988: every step stays exact in a double
  local seed = W.at.seed
  put(W, "%s = left_over(%s * 16807.0, 2147483647.0)", seed, seed)
  put(W, "%s = %s / 1073741823.5 - 1.0", begin(W, x.to), seed)
end
DO["own"] = function(W, x)
  local given = {}
  for i, v in ipairs(x.values) do given[i] = what(W, v) end
  put(W, "%s = own[%d](%s) + 0.0", begin(W, x.to), x.part, table.concat(given, ", "))
end
DO["past"] = function(W, x)
  local k = W.at[x.store]
  local least = x.after and "0.0" or "1.0"
  declare(W, x.to)
  put(W, "do local n = %s * rate", what(W, x.a))
  put(W, "if n > %s then n = %s elseif not (n > %s) then n = %s end", k.most, k.most, least, least)
  put(W, "local whole = floor(n) local p = %s - whole%s if p < 1 then p = p + %s end", k.at, x.after and " - 1" or "",
    k.many)
  put(W, "local q = p - 1 if q < 1 then q = q + %s end", k.many)
  put(W, "local a = %s[p] %s = a + (%s[q] - a) * (n - whole) end", k.list, W.at[x.to], k.list)
end
DO["put"] = function(W, x)
  local k = W.at[x.store]
  put(W, "%s[%s] = %s %s = %s + 1 if %s > %s then %s = 1 end", k.list, k.at, what(W, x.a), k.at,
    k.at, k.at, k.many, k.at)
end
DO["keep"] = function(W, x)
  local t = W.at[x.to]
  put(W, "if %s < %s and %s > -%s then %s = 0.0", t, W.nothing, t, W.nothing, t)
  put(W, "elseif not (%s < %s and %s > -%s) then %s = 0.0 told[%d] = %d end", t, W.limit, t, W.limit, t, x.line, x.why)
end
DO["tell"] = function(W, x) put(W, "told[%d] = %d", x.line, x.why) end
DO["if"] = function(W, x)
  put(W, "if %s then", what(W, x.a))
  all(W, x.steps)
  if #x.other > 0 then put(W, "else"); all(W, x.other) end
  put(W, "end")
end

-- Lua has only `break`, for the innermost loop. A step that leaves one further out says so with a flag, and each
-- loop on the way asks it as soon as it is over.
local function loop(W, x, head, tail)
  local out = W.out
  local mine = { x = x, asks = {} }
  W.out, W.breaks[#W.breaks + 1] = {}, mine
  W.many = W.many + 2                                                -- its flag, and what `for` keeps for itself
  all(W, x.steps)
  W.many = W.many - 2
  local inner = W.out
  W.out, W.breaks[#W.breaks] = out, nil
  if mine.flag then put(W, "local %s = false", mine.flag) end
  put(W, head)
  for _, l in ipairs(inner) do out[#out + 1] = l end
  put(W, tail)
  for _, flag in ipairs(mine.asks) do put(W, "if %s then break end", flag) end
end
DO["repeat"] = function(W, x)
  put(W, "do")
  loop(W, x, ("for _ = 1, %d do"):format(x.times), "end")
  put(W, "end")
end
DO["block"] = function(W, x)
  if not x.left then return DO["line"](W, x) end
  put(W, "do")
  loop(W, x, "repeat", "until true")
  put(W, "end")
end
DO["leave"] = function(W, x)
  local breaks = W.breaks
  local top = #breaks
  if breaks[top].x == x.block then put(W, "do break end") return end
  local to = top
  while breaks[to].x ~= x.block do to = to - 1 end
  local aim = breaks[to]
  if not aim.flag then
    W.flags = W.flags + 1
    aim.flag = "over" .. W.flags
  end
  for i = to + 1, top do
    if not breaks[i].asks[aim.flag] then table.insert(breaks[i].asks, aim.flag); breaks[i].asks[aim.flag] = true end
  end
  put(W, "%s = true do break end", aim.flag)
end
function all(W, steps)
  local many = W.many
  for _, x in ipairs(steps) do DO[x.op](W, x) end
  W.many = many
end

-- ---------------------------------------------------------------- the four functions of one side
local function writer(sound, slots, limits)
  return { out = {}, at = {}, many = 0, breaks = {}, flags = 0, slots = slots, nearest = limits.nearest,
    nothing = number(sound.nothing), limit = number(sound.limit) }
end
-- Where each thing is that outlasts a sample: as many as fit are locals while it plays. Gives those
local function load(W, sound, most)
  local loaded = {}
  for i = 1, W.fixed do
    local e = W.slots[i]
    local here = i <= most and e.name ~= "end" and e.name ~= "step"
    local name = here and "k" .. i or ("s[%d]"):format(i)
    if here then loaded[#loaded + 1] = i end
    if e.name == "value" then W.at[e.x.place or e.x] = name
    elseif e.name == "seed" then W.at.seed = name end
    if type(W.at[e.x]) ~= "string" then
      W.at[e.x] = W.at[e.x] or {}
      W.at[e.x][e.name] = name
    end
  end
  for i, x in ipairs(sound.stores) do W.at[x].list = ("w[%d]"):format(i) end
  W.many = #loaded
  return loaded
end
local function each_loaded(W, loaded, form) for _, i in ipairs(loaded) do put(W, form, i, i) end end
local function snap(sound, W)
  put(W, "local function snap()")
  load(W, sound, 0)
  for _, k in ipairs(sound.knobs) do if k.place.sort == "number" then
    put(W, "%s = %s %s = 0.0", W.at[k.place], W.at[k]["end"], W.at[k].left) end end
  put(W, "end")
end
local function reset(sound, W)
  put(W, "local function reset()")
  load(W, sound, 0)
  for i, x in ipairs(sound.stores) do
    put(W, "for i = 1, %s do w[%d][i] = 0.0 end %s = 1", W.at[x].many, i, W.at[x].at) end
  put(W, "snap()")
  for i in ipairs(sound.parts) do put(W, "again[%d]()", i) end
  put(W, "%s = seed", W.at.seed)
  all(W, sound.first)
  put(W, "end")
end
local function turn(sound, W)
  put(W, "local function turn_it(i, v)")
  put(W, "if v ~= v then return end")
  load(W, sound, 0)
  for i, k in ipairs(sound.knobs) do
    put(W, i == 1 and "if i == 1 then" or "elseif i == %d then", i)
    local at = W.at[k]
    if k.place.sort == "yes" then put(W, "%s = v >= 0.5", W.at[k.place])
    else
      put(W, "v = v + 0.0 if v < %s then v = %s elseif v > %s then v = %s end", number(k.from), number(k.from),
        number(k.to), number(k.to))
      put(W, "if v == %s then return end", at["end"])
      put(W, "%s = v %s = (v - %s) / glide %s = glide", at["end"], at.step, W.at[k.place], at.left)
    end
  end
  if #sound.knobs > 0 then put(W, "end") end
  put(W, "end")
end
local function play(sound, W)
  local sides = #sound.comes
  put(W, sides == 1 and "local function play(in1, out1, from, to)"
    or "local function play(in1, in2, out1, out2, from, to)")
  local own = #sound.parts > 0
  put(W, own and "local s, w, own = s, w, own" or "local s, w = s, w")
  local loaded = load(W, sound, LOADED)
  each_loaded(W, loaded, "local k%d = s[%d]")
  W.many = W.many + (own and 15 or 14)                               -- what it gets, s, w, own, `for` and sums
  put(W, "for i = from, to do")
  for _, k in ipairs(sound.knobs) do if k.place.sort == "number" then
    local at, v = W.at[k], W.at[k.place]
    put(W, "if %s > 0.0 then %s = %s - 1.0 %s = %s - %s * %s end", at.left, at.left, at.left, v, at["end"], at.step,
      at.left) end end
  for i, p in ipairs(sound.comes) do put(W, "%s = in%d[i] + 0.0", begin(W, p), i) end
  all(W, sound.steps)
  for i, p in ipairs(sound.comes) do put(W, "out%d[i] = %s", i, W.at[p]) end
  put(W, "end")
  for _, i in ipairs(loaded) do put(W, "s[%d] = k%d", i, i) end
  put(W, "end")
end
-- What each slot begins with, all of them there, so nothing grows while it plays
local function slots_begin(sound, slots, out)
  local r = {}
  for i = 1, slots.fixed do
    local e = slots[i]
    local k, x = e.x.start and e.x, "0.0"
    if k and k.place.sort == "yes" then x = tostring(k.start == 1)
    elseif k and (e.name == "value" or e.name == "end") then x = number(k.start)
    elseif e.name == "many" then x = ("floor(%s * rate) + 3"):format(number(e.x.seconds))
    elseif e.name == "most" then x = number(e.x.seconds) .. " * rate" end
    r[i] = x
  end
  out[#out + 1] = "local s, w = { " .. table.concat(r, ", ") .. " }, {}"
  out[#out + 1] = ("for i = %d, %d do s[i] = 0.0 end"):format(slots.fixed + 1, slots.count)
  for i, x in ipairs(sound.stores) do
    out[#out + 1] = ("w[%d] = {} for i = 1, s[%d] do w[%d][i] = 0.0 end"):format(i, slots[x].many, i)
    out[#out + 1] = ("if s[%d] < 1.0 then s[%d] = 1.0 end"):format(slots[x].most, slots[x].most)
  end
  if #sound.parts > 0 then out[#out + 1] = "local own, again = {}, {}" end
  for i, x in ipairs(sound.parts) do out[#out + 1] = ("own[%d], again[%d] = part(%q)"):format(i, i, x.made_of) end
end

-- Two numbers of one Park and Miller chain, 10 ^ 8 and 9 * 10 ^ 8 steps from 1. So each side has 4 hours before it gets
-- to where the other one began, and the two go no way together (0.0035 measured over 200,000)
local SEEDS = { 1209575029, 184641623 }
local function whole(sound)
  local same, nearest = maths.slack(1), maths.slack(math.huge)
  local slots, limits = slots_of(sound), { nearest = number(nearest) }
  slots.fixed = slots.count
  local parts = {}
  for i, fn in ipairs { snap, reset, turn, play } do
    local W = writer(sound, slots, limits)
    W.fixed = slots.fixed
    fn(sound, W)
    parts[i] = table.concat(W.out, "\n")
  end
  local knobs, why, lines, out = {}, {}, {}, {}
  for i, k in ipairs(sound.knobs) do
    knobs[i] = ("{ start = %s, from = %s, to = %s, kind = %q }"):format(number(k.start), number(k.from), number(k.to),
      k.kind) end
  for i, x in ipairs(sound.why) do why[i] = ("%q"):format(x) end
  for l in pairs(sound.told) do lines[#lines + 1] = l end
  table.sort(lines)
  out[1] = ("return { sides = %d, before = %d,\nknobs = { %s },\nwhy = { %s },\nnew = function(rate, told%s)")
    :format(sound.sides, sound.before, table.concat(knobs, ",\n"), table.concat(why, ",\n"),
      #sound.parts > 0 and ", parts" or "")
  for _, l in ipairs(lines) do out[#out + 1] = ("told[%d] = 0"):format(l) end
  out[#out + 1] = filled(HEAD, { glide = number(sound.glide), same = number(same), nearest = number(nearest) })
  if #sound.parts > 0 then out[#out + 1] = PARTS end
  out[#out + 1] = "local function side(seed)"
  slots_begin(sound, slots, out)
  for _, x in ipairs(parts) do out[#out + 1] = x end
  out[#out + 1] = "reset()\nreturn { snap = snap, reset = reset, turn = turn_it, play = play }\nend"
  out[#out + 1] = "local a = side(" .. number(SEEDS[1]) .. ")"
  if sound.sides == 1 then out[#out + 1] = "return a\nend }\n"
  else
    out[#out + 1] = "local b = side(" .. number(SEEDS[2]) .. ")"
    out[#out + 1] = [[
return { turn = function(i, v) a.turn(i, v) b.turn(i, v) end, snap = function() a.snap() b.snap() end,
reset = function() a.reset() b.reset() end,
play = function(in_left, in_right, out_left, out_right, from, to)
a.play(in_left, out_left, from, to)
b.play(in_right, out_right, from, to)
end }
end }
]]
  end
  return table.concat(out, "\n")
end
return { whole = whole, filled = filled, number = number, SEEDS = SEEDS }
end
