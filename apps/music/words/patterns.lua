-- A pattern is a question: "what plays in bar c?" (from 0). Every change makes a new question from an old one. The
-- answer is a list of hits { a, len, name, up }: where it begins and how long it is, both as a part of the bar, what it
-- says, and how many half steps it goes up.
-- What stands in the quotes: space ~ . [ ] < > , *n !n @n (3,8) ?
return function(app)
local fail, maths = app.fail, app.maths
local NEAR = 1e-9                                                    -- of a bar: two places closer than this are one

-- ---------------------------------------------------------------- the text
-- A layer is a list of steps, one after another; layers play at the same time. A step has w (its share of the room),
-- times (how often in it), maybe, and one of: name, layers, turns (one of them in each bar)
local function step(d) d.w, d.times = 1, 1; return d end
local function spread(name, k, n)                                    -- `bd(3,8)`: 3 hits, as evenly as it goes
  local hits = {}
  for x = 0, n - 1 do hits[x + 1] = step { name = (x * k) % n < k and name or "~" } end
  return step { layers = { hits } }
end
local function read(s)
  local i = 1
  local seq
  local function one(c)                                              -- the step that begins with c
    if c == "[" then i = i + 1; return step { layers = seq("]") } end
    if c == "<" then i = i + 1; return step { turns = seq(">")[1] } end
    local name = s:match("^[%w_#]+", i) or s:match("^[~%.%-]", i)
    if not name then fail(("`%s` doesn't fit in a pattern."):format(c)) end
    i = i + #name
    local k, n, after = s:match("^%((%d+),(%d+)%)()", i)
    if not k then return step { name = name } end
    i = after
    return spread(name, tonumber(k), tonumber(n))
  end
  local function signs(st)                                           -- those behind it. Gives how many of it there are
    local copies = 1
    while true do
      local sign, n = s:match("^([%*!@])(%d+%.?%d*)", i)
      if not sign then break end
      i = i + 1 + #n
      n = tonumber(n)
      if sign == "*" then st.times = n elseif sign == "@" then st.w = n else copies = n end
    end
    if s:sub(i, i) == "?" then st.maybe = true; i = i + 1 end
    return copies
  end
  function seq(close)
    local layers, steps = {}, {}
    while true do
      i = s:match("^%s*()", i)
      local c = s:sub(i, i)
      if c == "" and close then fail(("This pattern is missing a %s"):format(close)) end
      if c == "" then break end
      if c == close then i = i + 1 break end
      if c == "," then layers[#layers + 1] = steps; steps = {}; i = i + 1
      else
        local st = one(c)
        for _ = 1, signs(st) do steps[#steps + 1] = st end
      end
    end
    layers[#layers + 1] = steps
    return layers
  end
  return seq(nil)
end
local REST = { ["~"] = true, ["."] = true, ["-"] = true }
local function lay(layers, at, len, bar, out)                        -- the hits of these layers, into `out`
  for _, steps in ipairs(layers) do
    local total, p = 0, at
    for _, st in ipairs(steps) do total = total + st.w end
    for _, st in ipairs(steps) do
      local d = len * st.w / total
      for k = 0, st.times - 1 do
        local a, l = p + d / st.times * k, d / st.times
        if st.maybe and maths.chance() < 0.5 then                     -- not this time
        elseif st.layers then lay(st.layers, a, l, bar, out)
        elseif st.turns then
          local n = #st.turns
          lay({ { st.turns[bar % n + 1] } }, a, l, math.floor(bar / n), out)
        elseif not REST[st.name] then out[#out + 1] = { a = a, len = l, name = st.name, up = 0 } end
      end
      p = p + d
    end
  end
end
local read_already = {}
local function pattern(text)
  read_already[text] = read_already[text] or read(text)
  return function(c)
    local out = {}
    lay(read_already[text], 0, 1, c, out)
    return out
  end
end

-- ---------------------------------------------------------------- a new one from an old one
local function copy_of(e) local r = {} for k, v in pairs(e) do r[k] = v end return r end
local function each_hit(q, fn)                                       -- fn changes a hit
  return function(c)
    local out = {}
    for i, e in ipairs(q(c)) do
      out[i] = copy_of(e)
      fn(out[i])
    end
    return out
  end
end
local function faster(q, n)                                          -- n times as fast: 0.5 is half as fast
  return function(c)
    local out, from, to = {}, c * n, (c + 1) * n
    for k = math.floor(from + NEAR), math.ceil(to - NEAR) - 1 do for _, e in ipairs(q(k)) do
      local a = k + e.a
      if a >= from - NEAR and a < to - NEAR then
        e = copy_of(e)
        e.a, e.len = a / n - c, e.len / n
        out[#out + 1] = e
      end
    end end
    return out
  end
end
local function later(q, bars)
  return function(c)
    local out = {}
    for k = math.floor(c - bars), c do for _, e in ipairs(q(k)) do
      local a = k + e.a + bars - c
      if a >= -NEAR and a < 1 - NEAR then
        e = copy_of(e)
        e.a = a
        out[#out + 1] = e
      end
    end end
    return out
  end
end
local function backwards(q) return each_hit(q, function(e) e.a = math.max(0, 1 - e.a - e.len) end) end
local function higher(q, n) return each_hit(q, function(e) e.up = e.up + n end) end
local function in_rhythm(q, beat)                                    -- what plays there, whenever `beat` hits
  return function(c)
    local out, all = {}, q(c)
    for _, b in ipairs(beat(c)) do for _, e in ipairs(all) do
      if b.a >= e.a - NEAR and b.a < e.a + e.len - NEAR then
        local x = copy_of(e)
        x.a, x.len = b.a, b.len
        out[#out + 1] = x
      end
    end end
    return out
  end
end
return { pattern = pattern, faster = faster, later = later, backwards = backwards, higher = higher,
  in_rhythm = in_rhythm }
end
