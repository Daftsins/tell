-- What is wanted at the end of a line that isn't finished, and what kinds a name has. For place.lua, which has found
-- out by then what stands around the line: the table W, described there. suggest.lua asks for the kinds too.
-- A small reader goes over the pieces from left to right. compiler/values.lua can't be asked, for it throws at the
-- first thing missing. Nothing here throws.
-- Kinds are a set, as the descriptions of apps have them: { ["number"] = true }. None: it may be anything.
return function(need)
local language, letters, parts = need("language"), need("letters"), need("parts")
local reader, program, meaning = need("compiler/pieces"), need("compiler/program"), need("compiler/meaning")
local look, steps = need("compiler/sound/look"), need("compiler/sound/steps")
local set, PART, is, plain, COMPARE = letters.set, letters.PART, reader.is, reader.plain, reader.COMPARE
local first, name_at, word_at, some = program.first, program.name_at, program.word_at, program.some

-- Does the name mean the setting here? In a word taught at the left edge it is that of whoever does the word
local function setting_here(W, v)
  if meaning.keeps_sort(W.P, v, W.scope, W.here) then return true end
  local _, _, at_first = meaning.owner(W.P, v, W.scope, W.here)
  return W.P.app.settings[v] ~= nil and at_first and W.here.word ~= nil
end

-- ---------------------------------------------------------------- the kinds of a value
local SORT = { number = "number", text = "text", time = "time", yesno = "yes or no" }
local function join(a, b)
  if not a or not b then return nil end
  local r = {}
  for k in pairs(a) do r[k] = true end
  for k in pairs(b) do r[k] = true end
  return r
end
local function set_of(list) local r = {} for _, k in ipairs(list) do r[k] = true end return r end
local function result(w)
  local gives = meaning.gives(w)
  return gives and set_of(gives) or nil
end
-- Those of the words of Tell that stand for a value: language.lua has their sort
local ALWAYS = { me = { thing = true } }
for v, l in pairs(language) do
  if type(l.value) == "table" then ALWAYS[v] = { [SORT[l.value[2]] or l.value[2]] = true } end
end
local function known(kinds, a, b) return kinds and (kinds[a] or kinds[b]) and not kinds.any end
-- What comes out of `a sign b`: which kinds go together stands in steps.lua, and a text joins with anything
local NUMBERS = { kinds = set "number time" }
local function sum(a, sign, b)
  if sign == "+" and (a and a.text or b and b.text) then return { text = true } end
  local r = {}
  for x in pairs(a or {}) do for y in pairs(b or {}) do
    local gives = steps.GIVES[sign][x] and steps.GIVES[sign][x][y]
    if gives then r[gives] = true end
  end end
  if next(r) then return r end
  return sign ~= "+" and NUMBERS.kinds or nil                        -- only `+` joins texts too
end
local kinds_at
-- Of a value of the person's own: what all lines say that give it one. seen: names that are looked at already
local function own_kinds(P, W, v, scope, seen)
  seen = seen or {}
  if W.unsure[v] or P.from_outside[v] or P.by_tell[v] or seen[v] then return nil end
  local sort = scope and not W.here.vars[v] and scope.sort[v]
  if SORT[sort] then return { [SORT[sort]] = true } end
  local r = {}
  seen[v] = true
  for _, n in ipairs(W.given[v] or {}) do
    -- `best = nothing` says only that something comes later
    if not (#n.p == 3 and name_at(n.p, 3, "nothing")) then r = join(r, kinds_at(P, W, n.p, 3, seen)) end
  end
  seen[v] = nil
  return r and next(r) and r or nil
end
-- what a taught word gives, but for the line with the caret
local function taught_kinds(P, W, w, seen)
  seen = seen or {}
  if seen[w] then return nil end
  local r = {}
  seen[w] = true
  local function lines(nodes)
    for _, n in ipairs(nodes) do
      if first(n) == "give" and n.line ~= W.line then r = join(r, n.p[2] and kinds_at(P, W, n.p, 2, seen) or nil) end
      lines(n.kids)
    end
  end
  lines(w.node.kids)
  seen[w] = nil
  return r and next(r) and r or nil
end

-- ---------------------------------------------------------------- which one is meant?
-- The things that are called so here: `top` is that of the thing around it, or else any
local function called(P, scope, v)
  if v == "me" then return scope ~= P.main and { scope } or {} end
  if P.kinds[v] then return { P.kinds[v] } end
  local up, all = scope, {}
  while up do
    if up.shown == v then return { up } end
    if P.kinds[v .. PART .. (up.name or "")] then return { P.kinds[v .. PART .. up.name] } end
    up = up.outer
  end
  for _, k in ipairs(P.order) do if k.shown == v then all[#all + 1] = k end end
  return all
end
-- What a name is where a value is wanted: its kinds, and the word if it is one. In the order of compiler/values.lua.
-- seen: it stands in another line, where the names around it may be others
local function meant(P, W, v, seen)
  if seen and (W.brought[v] or W.given[v]) then return not W.brought[v] and own_kinds(P, W, v, nil, seen) or nil end
  local scope = seen and P.main or W.scope
  local who, whose, at_first = meaning.owner(P, v, scope, not seen and W.here or nil)
  local setting = P.app.settings[v]
  local kinds = setting and set_of(setting.kinds)
  if who and not at_first then
    if not seen and setting_here(W, v) then return kinds end
    return own_kinds(P, W, v, whose or scope, seen)
  end
  if #called(P, scope, v) > 0 then return { thing = true } end
  local w = scope.words[v] or P.main.words[v] or P.app.words[v]
  if w then return w.taught and taught_kinds(P, W, w, seen) or not w.taught and w.value and result(w) or nil, w end
  if who then return kinds end
  local x = P.app.values[v]
  return x and x.sort and { [x.sort] = true } or nil
end

-- ---------------------------------------------------------------- what is wanted
local ANY = {}                                                       -- the slot that takes anything
local ANYTHING = set "any shown live"
local TELLS = { number = true, time = true, ["yes or no"] = true }   -- the kinds a sound has
-- of a list of kinds, for one value of a word or for a setting
local function slot(W, kinds, more)
  local r = { kinds = {}, strict = true }
  for k, v in pairs(more or {}) do r[k] = v end
  for _, k in ipairs(kinds) do
    if ANYTHING[k] then r.kinds, r.strict = nil, nil; return r end
    if k ~= "name" then r.kinds[k] = true end
    -- only the name of a thing, or one of the word's own names, can stand for those. In a sound a name whose kind
    -- nobody knows is never one of an app's sort
    if not (k == "name" or k == "new thing" or W.sound and not TELLS[k]) then r.strict = nil end
    r.by_name = r.by_name or k == "name" or k == "new thing"
  end
  return r
end
-- In a sound a word takes only what it must get, but for one that somebody turns (`too many` in refused.lua)
local function left_out(W, w, t) return W.sound and t.maybe and not look.LEFT_EDGE[w.sound] end
local function takes(W, w, i)                                        -- the slot for the i-th value of the word `w`
  local t = w.takes[i]
  local r = slot(W, t.kinds, { names = t.choices, word = w, of = t.of and set_of(t.of), maybe = t.maybe })
  -- the name of something in quotes is a kind of its own, and a text
  if r.kinds and not w.says.any_order and w.wants[i] == "text" then r.kinds.text = true end
  r.take, r.at, r.only = t, i, W.sound and look.LEFT_EDGE[w.sound] or nil
  return r
end
-- In brackets there may be a sum, or a list with commas
local function in_brackets(W, slots)
  local r = {}
  for i, x in ipairs(slots) do
    local k = x.kinds
    local list = k and (k.list or k.named)
    if list and W.sound then r[i] = { kinds = NUMBERS.kinds, bracket = true }
    elseif list and not x.of then r[i] = { bracket = true, names = x.names, word = x.word, at = x.at }
    else
      if list then k = join(k, x.of) end
      if k and (k.number or k.time) then k = join(k, NUMBERS.kinds) end
      r[i] = { kinds = k, names = x.names, word = x.word, at = x.at, strict = x.strict, bracket = true }
    end
  end
  return r
end

-- The reader. s: P, W; f, the frame it is in, and those around it; expect: a value has to come now, for a sign stands
-- there or nothing yet; left: the kinds of the value that ended last; no: `not` may come.
-- A frame is a word that takes values (word, count, left: what it still takes, in any order), or a whole value: that
-- of the line, or one in brackets. command: the word the line begins with. slots: what is wanted in it now, and at
-- first (base). test: a yes or no is asked for. What was read of it so far: sum and plus, all before the last `+` or
-- `-`, and that sign; times and by, the same for `*` and `/`; power, a `^` stands before the last one; tested, it is a
-- yes or no by a comparison; list, there was a comma. begins: the first value of a word, if it is a typed number
local function room(s)                                               -- what the word of this frame may still take
  local f = s.f
  local w = f.word
  if not w then return {} end
  if w.taught then return f.count < w.most and { { word = w } } or {} end
  for _, x in ipairs(f.left or {}) do x.tight = not f.command end
  -- what it makes comes first, and a text that stays up to date
  if f.left then return (w.makes or w.live) and f.count == 0 and { f.left[1] } or f.left end
  local i = w.most == nil and math.min(f.count + 1, #w.takes) or f.count + 1
  local x = w.takes[i] and not left_out(s.W, w, w.takes[i]) and takes(s.W, w, i)
  -- one that is on or off needs no least and no most
  if not x or x.only and f.got[1] and f.got[1]["yes or no"] then return {} end
  x.got, x.tight, x.begins = f.got, not f.command, f.begins
  return { x }
end
local function lacks(f)                                              -- must another value come?
  if not f.left then return f.count < (f.word.least or 0) end
  for _, x in ipairs(f.left) do if not x.maybe then return true end end
  return false
end
local function any_order(W, w)
  if not (w.says and w.says.any_order) then return nil end
  local r = {}
  for i, t in ipairs(w.takes) do if not left_out(W, w, t) then r[#r + 1] = takes(W, w, i) end end
  return r
end
local function meets(kinds, x)
  if not x.kinds then return true end
  for k in pairs(kinds or {}) do
    if k == "any" or x.kinds[k] or x.kinds["new thing"] and k == "thing" then return true end end
  return false
end
local function take(f, kinds, v)                                     -- in any order it is the first that it fits
  f.count = f.count + 1
  f.got[f.count] = kinds or false
  if not f.left then return end
  local at, left = nil, {}
  for i, x in ipairs(f.left) do
    local by_name = false
    for _, c in ipairs(x.names or {}) do by_name = by_name or c == v end
    if not at and (by_name or meets(kinds, x)) then at = i end
  end
  for i, x in ipairs(f.left) do if i ~= (at or 1) then left[#left + 1] = x end end
  f.left = left
end
local function push(s, f) s.up[#s.up + 1] = s.f; s.f = f end
local function pop(s)                                                -- a word is done: now what it gives counts
  if s.f.word then s.left = s.f.gives end
  s.f = table.remove(s.up)
end
-- the kinds of what stands in this frame so far, with the value that ended last
local function factor(s)
  local f, last = s.f, s.left
  if f.power then last = sum(f.power, "^", last) end
  if f.by then last = sum(f.times or nil, f.by, last) end
  return last or nil
end
local function total(s)
  local f = s.f
  if f.tested then return { ["yes or no"] = true } end
  local last = factor(s)
  if f.plus then last = sum(f.sum or nil, f.plus, last) end
  return last
end
local function anew(f) f.sum, f.plus, f.times, f.by, f.power, f.tested = nil, nil, nil, nil, nil, nil end
local function end_words(s) while s.f.word and not s.f.command do pop(s) end end
local function begin(s, kinds, v)                                    -- a value begins: gives what was wanted there
  local slots = s.f.slots
  if not s.expect then
    while s.f.word and not s.f.command and #room(s) == 0 do pop(s) end
    if s.f.word then
      slots = room(s)
      s.f.slots = slots
      if s.f.command then anew(s.f) end
      take(s.f, kinds, v)
    end
  end
  s.expect, s.left, s.is = false, kinds, false
  return slots
end
local function want(s, slots, no)                                    -- a sign: now another one has to come
  s.f.slots, s.expect, s.no = slots, true, no or false
end
local SIGN = {}
SIGN["("] = function(s)
  local slots = in_brackets(s.W, s.dot and { ANY } or begin(s, nil))
  push(s, { bracket = true, base = slots, slots = slots, test = s.f.test, dot = s.dot })
  s.expect, s.no = true, true
end
SIGN[")"] = function(s)
  while #s.up > 0 and not s.f.bracket do pop(s) end
  local kinds = s.f.list and { list = true } or total(s)
  if s.f.dot then kinds = nil end                                    -- `bag.(n)`: nobody knows what is there
  if #s.up > 0 then pop(s) end
  s.expect, s.left = false, kinds
end
SIGN[","] = function(s)
  end_words(s)
  local one = s.W.sound and total(s)                                 -- there all of a list are of one kind
  s.f.list = true
  anew(s.f)
  want(s, one and { { kinds = one, bracket = true } } or in_brackets(s.W, s.f.base or { ANY }), true)
end
local function plus(s, sign)
  end_words(s)
  local f = s.f
  local kinds = total(s)
  f.sum, f.plus, f.times, f.by, f.power = kinds or false, sign, nil, nil, nil
  -- `+` joins texts too, and in a sound there are none
  want(s, { (sign == "-" or s.W.sound or known(kinds, "number", "time")) and NUMBERS or ANY })
end
SIGN["+"] = function(s) plus(s, "+") end
SIGN["-"] = function(s, t)
  if s.expect then return end                                        -- a minus in front of a value
  if t.gap and t.tight and s.f.word and #room(s) > 0 then begin(s, NUMBERS.kinds); s.expect = true
  else plus(s, "-") end
end
-- in a sound only what goes together: `1 / ` a time isn't possible
local function goes_with(s, kinds, sign)
  if not s.W.sound then return { NUMBERS } end
  local r = {}
  for x in pairs(kinds or NUMBERS.kinds) do for y in pairs(steps.GIVES[sign][x] or {}) do r[y] = true end end
  return { { kinds = next(r) and r or NUMBERS.kinds, tight = true } }
end
local function times(s, t)
  end_words(s)
  local f, sign = s.f, steps.GIVES[t.v] and t.v or "*"
  if sign == "^" then f.power = s.left or false; want(s, goes_with(s, s.left, sign)); return end
  local kinds = factor(s)
  f.times, f.by, f.power = kinds or false, sign, nil
  want(s, goes_with(s, kinds, sign))
end
local function a_test(s)                                             -- a comparison: gives the kinds of its left side
  end_words(s)
  local kinds = total(s)
  anew(s.f)
  s.f.tested, s.f.test = true, true
  return kinds
end
local function compared(s)
  local kinds = a_test(s)
  want(s, { known(kinds, "number", "time") and { kinds = kinds } or NUMBERS })
end
local function next_test(s)                                          -- `and`, `or`, and signs from elsewhere
  end_words(s)
  anew(s.f)
  s.f.test = true
  want(s, { ANY }, true)
end
local BETWEEN = {
  ["is"] = function(s)
    want(s, { { kinds = a_test(s), one_test = true } }, true)
    s.is = true
  end,
  ["has"] = function(s)
    a_test(s)
    want(s, { ANY })
  end,
}

-- Does the word that waits for a value here take that name, though a word is called so too? See meaning.lua
local function is_name(s, v)
  local f, up, slots = s.f, #s.up, s.f.slots
  if not s.expect then
    slots = room(s)
    while f.word and not f.command and #slots == 0 do
      f, up = s.up[up], up - 1
      slots = room({ f = f, W = s.W })
    end
  end
  for _, x in ipairs(slots or {}) do
    if x.names and meaning.name_first(s.P, s.W.scope, x.word, x.at, v) then return true end end
  return false
end
local function one_name(s, v)
  local P, W = s.P, s.W
  if language[v] then
    if v ~= "not" then begin(s, ALWAYS[v], v) elseif s.is then s.no = false
    else s.f.slots, s.f.test = { ANY }, true end
    return
  end
  local kinds, w = meant(P, W, v, s.seen)
  if w and is_name(s, v) then kinds, w = { ["name"] = true }, nil end
  begin(s, kinds, v)
  if w and w.value and (w.most or 1) > 0 then
    push(s, { word = w, count = 0, got = {}, gives = kinds or false, left = any_order(W, w) })
    s.alone = s.alone or W.sound and look.LEFT_EDGE[w.sound] or false      -- nothing else may stand on its line
  end
end
-- The word of an app with parts that ends at i, if that is all there is before the dot behind it: `mouse`, and with
-- values `(on_screen player)`
local function with_parts(P, W, p, i)
  local from, to = i, i
  if is(p[i], ")") then
    from = nil
    for j = i, 1, -1 do if is(p[j], "(") and program.closing(p, j, "(", ")") == i then from = j break end end
    if not from or is(p[from - 1], ".") then return nil end
    while is(p[from], "(") and program.closing(p, from, "(", ")") == to do from, to = from + 1, to - 1 end
  end
  local w = name_at(p, from) and not meaning.mine(P, p[from].v, W.scope, W.here) and P.app.words[p[from].v]
  if not w or not w.parts then return nil end
  local j, count = from + 1, 0
  while j <= to and (p[j].t ~= "op" or is(p[j], "(") or is(p[j], "-") and p[j].gap and p[j].tight)
    and not word_at(p, j).between do j, count = program.one_value(p, j) + 1, count + 1 end
  return j == to + 1 and count >= (w.least or 0) and count <= (w.most or count) and w or nil
end
-- of the name at i, behind a dot: `cat.size`, `bag.count`, `mouse.x`
local function part_kinds(P, W, p, i)
  local v, w = p[i].t == "name" and p[i].v, with_parts(P, W, p, i - 2)
  if not v then return nil end
  if w and w.parts[v] then return set_of(w.parts[v]) end
  if P.app.settings[v] then return set_of(P.app.settings[v].kinds) end
  for _, k in ipairs(P.order) do if k.vars[v] then return nil end end
  for _, list in pairs(parts) do if list[v] then return list[v] ~= "item" and { [list[v]] = true } or nil end end
end
local KIND = { text = function() return { text = true } end,
  number = function(t) return { [t.unit and t.unit ~= "%" and "time" or "number"] = true } end }
local function read(s, p, from)
  for i = from, #p do
    local t = p[i]
    if s.dot and not is(t, "(") then s.left, s.dot = part_kinds(s.P, s.W, p, i), false
    elseif is(t, ".") then s.dot = true
    elseif t.t == "op" or t.t == "bad" and not t.open and not t.v:find("^%d") then
      local fn = SIGN[t.v] or COMPARE[t.v] and compared or t.t == "op" and times or next_test
      fn(s, t)
      s.dot = false
    elseif word_at(p, i).between then (BETWEEN[t.v] or next_test)(s)
    elseif t.t == "name" then one_name(s, t.v)
    else
      begin(s, (KIND[t.t] or KIND.text)(t))
      if t.t == "number" and s.f.word and s.f.count == 1 then
        s.f.begins = (is(p[i - 1], "-") and "-" or "") .. t.v .. (t.unit or "") end
    end
  end
end

local function takes_test(slots)                                     -- may a yes or no stand there?
  for _, x in ipairs(slots or {}) do if not x.kinds or x.kinds["yes or no"] or x.kinds.any then return true end end
  return false
end
-- A value in another line, from the piece `from` on: which kinds can come out?
function kinds_at(P, W, p, from, seen)
  if not p[from] then return nil end
  if #p == from + 1 or #p == from then
    local sort = plain(p, from, #p)
    if SORT[sort] then return { [SORT[sort]] = true } elseif sort then return nil end
  end
  local w = name_at(p, from) and P.app.words[p[from].v]
  -- what somebody turns is of the kind that is typed there first
  if w and w.sound == "control" and not (W.brought[w.name] or W.given[w.name]) and p[from + 1] then
    return kinds_at(P, W, some(p, from + 1, program.one_value(p, from + 1)), 1, seen) end
  local s = { P = P, W = W, f = { slots = { ANY } }, up = {}, expect = true, seen = seen }
  read(s, p, from)
  if s.dot then return nil end
  while #s.up > 0 do pop(s) end
  return s.f.list and { list = true } or total(s)
end
-- What may come after all that was read
local function wanted(s, W)
  local f = s.f
  if s.expect then
    W.slots, W.after_is, W.no = f.slots, s.is, s.no and (s.is or takes_test(f.slots))
    return
  end
  W.slots, W.between = {}, true
  for i = #s.up, 0, -1 do
    if not f.word then break end
    for _, x in ipairs(room({ f = f, W = W })) do W.slots[#W.slots + 1] = x end
    if lacks(f) or f.command and f.count == 0 then W.between = false break end
    if f.command then break end
    f = s.up[i]
  end
  W.between = W.between and not s.alone and (f.test or takes_test(f.base or f.slots)) or false
  end_words(s)
  W.left, W.tested = total(s) or false, s.f.tested
end

-- ---------------------------------------------------------------- behind a dot
-- things: whose part it is. word: a word of the app with parts. kinds: what stands there. None of them: who knows
local function before_dot(P, W, p)
  local dot = #p
  local from = dot - 1
  while is(p[from - 1], ".") and from > 2 do from = from - 2 end
  local t = p[from]
  if is(t, ")") and from == dot - 1 then return { word = with_parts(P, W, p, from) } end
  if not t or t.t == "op" then return {} end
  if t.t == "text" and from == dot - 1 then return { kinds = { text = true } } end
  if t.t ~= "name" then return {} end
  local kinds, w = meant(P, W, t.v)
  local who, _, at_first = meaning.owner(P, t.v, W.scope, W.here)
  local own = who ~= nil and not at_first
  if from == dot - 1 and w and not own then return w.parts and { word = w } or { kinds = kinds } end
  local things = not own and called(P, W.scope, t.v) or {}
  if #things == 0 and from == dot - 1 then return { kinds = kinds } end
  local r = {}
  for _, k in ipairs(things) do                                      -- the whole name, and then as meaning.lua has it
    local q = some(p, from, dot)
    q[1] = { t = "name", v = k.name }
    r[#r + 1] = meaning.thing_before(P, q, #q, W.scope, W.here)
  end
  if #r > 0 then return { things = r } end
  local v = p[dot - 1].t == "name" and p[dot - 1].v
  local kept = #things > 0 and v and things[1].vars[v] and own_kinds(P, W, v, things[1])
  return { kinds = kept or v and part_kinds(P, W, p, dot - 1) or nil }
end
local function value(P, W, p, from, frame)                           -- gives W, or nothing
  if is(p[#p], ".") then W.what, W.of = "part", before_dot(P, W, p); return W end
  local s = { P = P, W = W, f = frame, up = {}, expect = not frame.command, no = true }
  frame.base, W.test = frame.slots, frame.test
  read(s, p, from)
  wanted(s, W)
  W.what, W.straight = "value", #p < from
  return W
end
return { value = value, any_order = any_order, slot = slot, meant = meant, called = called, known = known,
  own_kinds = own_kinds, taught_kinds = taught_kinds, setting_here = setting_here, set_of = set_of, ALWAYS = ALWAYS,
  NUMBERS = NUMBERS }
end
