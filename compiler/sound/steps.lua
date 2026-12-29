-- A sound as single steps: one sum, one test, one reading or one giving each, in the order in which a line does them,
-- each into a place of its own. to_lua.lua and to_cpp.lua only write these down, so both do the very same.
-- Takes P and `read`, which gives the P of another text (compiler/sound/sums.lua).
-- Gives nothing if the program is no sound, or:
--   sides: 2, each side goes through the steps by itself, or 1, both go through them together
--   knobs: { name, kind, percent (typed with a %), start, from, to, line, place }, in order. A time is in seconds, and
--     `yes` is 1. glide: how long one takes to its new value, in seconds
--   stores: { name, seconds, line }. parts: { made_of, header, struct, line }, one for each place where a word stands
--     that a C++ part works out, from top to bottom. kept: the places that keep their value from one sample to the next
--   first: the steps that give those their first values. steps: those of one sample. count: how many, with rounds
--   comes: the places that come in and go out: one, or left and right
--   typed: line -> how it was typed, for a note. told: the lines that may tell something while it plays
--   before: so many lines at the top came from other files. why: the texts for `tell`
-- A place: { n, sort, where }. sort: "number" (a time too) or "yes". where: "step", "value" (a name for as long as
-- the lines around it), "kept", "turned" or "side". What a step gets is a place, { v = 0.5 }, { v = true },
-- { rate = true } (samples in a second) or { turn = true } (seconds in a sample).
-- A step: op, to (the place it fills), and:
--   give: a, and to is a name
--   line: line, steps. values: places, the names that begin here
--   +, -: a, b, near (the same has a difference of 0)
--   *, /, minus, square root, size, floored, doubled, exponent, not: a, and b for the first two
--   <, >, <=, >=, is: a, b, near (the same slack as in maths.lua)
--   both: a, b, two tests that are worked out already
--   hiss: chance, from -1 to 1
--   own: part (a number in `parts`), values (what it gets, one to four numbers)
--   past: store, a (seconds), after (this sample is in it already). put: store, a
--   keep: to, line, why. What isn't a number or leaves LIMIT becomes 0 and is told. What is nearly nothing becomes 0
--   tell: line, why (a number of WHY)
--   if: a, steps, other. repeat: times, steps, left. block: steps, left (somebody leaves it)
--   leave: block, the `repeat` or `block` that ends here
return function(need)
local program = need("compiler/program")
local refused, look, sums = need("compiler/sound/refused"), need("compiler/sound/look"), need("compiler/sound/sums")
local refuse, bare, role_of, first = refused.refuse, look.bare, look.role_of, program.first
local sign_at, raw = program.sign_at, program.raw

-- What isn't possible while it plays is told as one of these numbers, and the value is 0
local WHY = { "Nothing can be divided by 0. Here it is 0 instead.",
  "A number below 0 has no root. Here it is 0 instead.",
  "This power can't be worked out: a number below 0 has only whole ones, and 0 none below 0. Here it is 0 instead.",
  "This needs numbers above 0, and the second one can't be 1. Here it is 0 instead.",
  "This got too big to count with, so it begins again at 0. Is something added to itself again and again?",
  "A pitch can't be below 0. Here it is 0 instead, and nothing gets through.",
  "Nothing can be less than no time ago. Here it is 0s instead." }
local BY_ZERO, ROOT, POWER, LOG, TOO_BIG, PITCH, AHEAD = 1, 2, 3, 4, 5, 6, 7
-- Whole numbers are shown exactly up to there: `clean` in values.lua
local LIMIT = 1e15
-- That is -400 dB, and fifteen of them multiplied are still a normal double (2.2e-308)
local NOTHING = 1e-20
-- The usual glide of a control: Elementary's default, SMOOTH in apps/echoes/mac/parts.cpp
local GLIDE = 0.020
-- The longest a store can be: 192,000 samples a second on two sides are 31 MB (chosen 2026-12-24)
local LONGEST = 10
-- One sample lasts 20.8 us at 48,000 in a second. The dearest line of apps/sound/tests/cost.lua takes 17 ns for a
-- step on Lua 5.4.9, so as many as this fill a whole core with one side. Most lines take 1 to 4 ns (M4 Pro, 2026-12-24)
local MOST = 1200

local SORT = { ["number"] = "number", ["time"] = "number", ["yes or no"] = "yes" }
local CALLED = { ["number"] = "a number", ["time"] = "a time", ["yes or no"] = "a yes or no" }
local function called(P, kind)
  return CALLED[kind] or "a " .. (refused.with_role(P.app.words, "store") or "store") end

-- ---------------------------------------------------------------- places and steps
-- `S` is one sound while it is made: P, sound (what comes out), sums (the P of compiler/sound/sums.lua), names (name of
-- the program -> what it is), frame (the lines that have values of their own: those of `every` or of a word), into (the
-- list that gets the steps), rounds (how often these are done), given (place -> yes, on every way to here), dead (no
-- way leads here), off (these lines are turned off), early (first values are made), line.
-- What a name is: { kind, line, place }, { kind = "store", store }, or with `knob` too.
local function place(S, sort, where)
  S.n = S.n + 1
  return { n = S.n, sort = sort, where = where or "step" }
end
local function add(S, op, step)
  step = step or {}
  step.op = op
  S.into[#S.into + 1] = step
  if op ~= "values" and op ~= "line" and op ~= "block" then
    S.sound.count = S.sound.count + S.rounds                         -- what is off counts too, and is taken back
    if S.sound.count > MOST then
      refuse(S.P, S.line, "too much", { count = S.sound.count, most = MOST }) end
  end
  return step
end
local function work(S, op, sort, a, b, near)                         -- one step that gives a new value
  return add(S, op, { to = place(S, sort), a = a, b = b, near = near }).to
end
-- the same for a sum or a test that somebody wrote. Those of compiler/sound/sums.lua are plain
local function theirs(S, op, sort, a, b) return work(S, op, sort, a, b, not S.frame.plain or nil) end
local function tell(S, why)
  if not S.off then S.sound.told[S.line] = true end
  add(S, "tell", { line = S.line, why = why })
end
local function into(S, list, fn)                                     -- what fn does goes into this list
  local was = S.into
  S.into = list
  fn()
  S.into = was
  return list
end
-- a name that these lines begin: it is there for all of them
local function value_place(S, sort)
  local p = place(S, sort, "value")
  local all = S.frame.values
  if not S.off then all[#all + 1] = p end
  return p
end
local function keep(S, to)
  if to.sort ~= "number" then return end
  if not S.off then S.sound.told[S.line] = true end
  add(S, "keep", { to = to, line = S.line, why = TOO_BIG })
end

-- ---------------------------------------------------------------- which names surely have a value
local function copy(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
local function in_both(a, b)                                         -- nothing: no way led there
  if not a or not b then return a or b end
  local r = {}
  for k in pairs(a) do if b[k] then r[k] = true end end
  return r
end
local function way(S) return not S.dead and S.given or nil end
local function goes_on(S, given) S.given, S.dead = given or {}, given == nil end
local function choose(S, a, yes, no)                                 -- does yes() if a is so, and else no()
  local before, dead = S.given, S.dead
  local step = add(S, "if", { a = a, steps = {}, other = {} })
  S.given = copy(before)
  into(S, step.steps, yes)
  local one = way(S)
  S.given, S.dead = copy(before), dead
  into(S, step.other, no or function() end)
  goes_on(S, in_both(one, way(S)))
end
-- The lines of a word or a loop, which `give` and `stop` may leave. step: the one that holds them
local function leave(S, step)
  if S.dead then return end
  step.leaves = (step.leaves or 0) + 1
  step.exits = in_both(step.exits, S.given)
  add(S, "leave", { block = step })
  S.dead = true
end
local function ends(S, step)
  local last = step.steps[#step.steps]
  local steps = last and last.op == "line" and last.steps or step.steps
  -- the last line needn't say that it is the last
  if step.op == "block" and steps[#steps] and steps[#steps].op == "leave" and steps[#steps].block == step then
    steps[#steps] = nil
    step.leaves = step.leaves - 1
  end
  step.left = (step.leaves or 0) > 0
  goes_on(S, in_both(step.exits, way(S)))
  step.exits = nil
end

-- ---------------------------------------------------------------- names
local function name_of(S, node)
  local own = node.who == "lines"
  local all = own and S.frame.names or S.names
  return all[node.v] or S.off and (own and S.frame.off or S.names_off)[node.v] or nil
end
local function has_value(S, x) return S.off or S.dead or x.store or x.knob or S.given[x.place] end
local SIDES = { "each side", "left side", "right side" }
-- May a sound have both of these? It has each side by itself, or the left and the right one
local function both_ways(a, b) return (a == SIDES[1]) ~= (b == SIDES[1]) end
-- The roles of what is only there while it plays, so no first value has it. Nor what a hand turns
local PLAYS = need("letters").set "past hiss"
for _, x in ipairs { "own part", SIDES[1], SIDES[2], SIDES[3] } do PLAYS[x] = true end
local function not_early(S, role, v)
  if S.early and PLAYS[role] then refuse(S.P, S.line, "too early", { name = v }) end
end
-- what comes in and goes out. All of a sound uses the one or the two
local function side(S, v)
  local role = S.P.app.settings[v].sound
  local each, was = role == SIDES[1], S.sides
  not_early(S, role, v)
  if was and both_ways(was.role, role) then
    refuse(S.P, S.line, "both ways", { name = v, other = was.name, line = was.line,
    there = refused.with_role(S.P.app.settings, SIDES[3]) })
  end
  if not S.off and not was then S.sides = { each = each, role = role, name = v, line = S.line } end
  if not S.comes[role] then S.comes[role] = { kind = "number", place = place(S, "number", "side"), side = true } end
  S.given[S.comes[role].place] = true
  return S.comes[role]
end
local function named(S, node)                                        -- what a name is that is asked here
  local setting = node.who == "program" and not S.P.main.vars[node.v] and S.P.app.settings[node.v]
  if setting then return side(S, node.v) end
  local x = name_of(S, node)
  if not x or not has_value(S, x) then refuse(S.P, S.line, "no value", { name = node.v }) end
  if x.knob and S.early then refuse(S.P, S.line, "too early", { name = node.v }) end
  return x
end
-- A word that is done further on in the same line may change it: then what it is now goes to a place of its own
local function now(S, x)
  local where = x.place.where
  if not S.copies or where == "step" or where == "turned" then return x.place end
  return work(S, "give", x.place.sort, x.place)
end

-- ---------------------------------------------------------------- values
-- Each gets S and a node and gives what it is (a place or { v }) and its kind
local value
local NODE = {}
local function number_of(node)                                       -- a typed one: its value and kind. Else nothing
  node = bare(node)
  if node.k == "minus" then
    local x, kind = number_of(node.a)
    return x and (x == 0 and 0 or -x), kind
  elseif node.k == "number" then
    local n = tonumber(node.v) + 0.0
    if node.unit == "%" then return n / 100, "number" elseif node.unit == "ms" then return n / 1000, "time" end
    return n, node.unit and "time" or "number"
  elseif node.k == "yes or no" then return node.v == "yes" and 1 or 0, "yes or no" end
end
local function typed(_, node)
  local n, kind = number_of(node)
  if kind == "yes or no" then return { v = n == 1 }, kind end
  return { v = n }, kind
end
NODE["number"], NODE["yes or no"] = typed, typed
NODE["bracket"] = function(S, node) return value(S, node.a) end
NODE["name"] = function(S, node)
  local x = named(S, node)
  if x.store then refuse(S.P, S.line, "memory alone", { name = node.v }) end
  return now(S, x), x.kind
end
NODE["minus"] = function(S, node)
  if number_of(node) then return typed(S, node) end
  local a, kind = value(S, node.a)
  if kind == "yes or no" then
    refuse(S.P, S.line, "wants", { name = "-", wants = "a number or a time", kind = CALLED[kind], example = "-5" }) end
  return work(S, "minus", "number", a), kind
end

-- `if` one of these is so it is told and 0, else what fn gives
local function guarded(S, why, tests, fn)
  local r = value_place(S, "number")
  local function from(i)
    if not tests[i] then return add(S, "give", { to = r, a = fn() }) end
    choose(S, tests[i](), function() tell(S, why); add(S, "give", { to = r, a = { v = 0.0 } }) end,
      function() from(i + 1) end)
  end
  from(1)
  return r
end
local ZERO, ONE = { v = 0.0 }, { v = 1.0 }
local do_word
local function sum_word(S, name, ...)                                -- one of compiler/sound/sums.lua
  local w, values = S.sums.main.words[name], {}
  for i, a in ipairs { ... } do values[i] = { a, "number" } end
  return (do_word(S, name, w, values, true))
end
-- as it is typed: `x ^ 3` is x * x * x. 64 is where 11 products are the most it takes (chosen 2026-12-24)
local function power(S, a, b)
  local n = b.v
  if n == 0 then return ONE end
  if n and n > 0 and n <= 64 and n == math.floor(n) then
    local r
    while n > 0 do
      if math.fmod(n, 2) == 1 then r = r and work(S, "*", "number", r, a) or a end
      n = math.floor(n / 2)
      if n > 0 then a = work(S, "*", "number", a, a) end
    end
    return r
  end
  local function test(op, x, y) return work(S, op, "yes", x, y) end
  return guarded(S, POWER, {
    function() return test("both", test("<", b, ZERO), test("is", a, ZERO)) end,
    function()
      return test("both", test("<", a, ZERO), work(S, "not", "yes", test("is", b, work(S, "floored", "number", b))))
    end,
  }, function() return sum_word(S, "power", a, b) end)
end
local function divided(S, a, b)
  if b.v and b.v ~= 0 or S.frame.plain then return work(S, "/", "number", a, b) end
  return guarded(S, BY_ZERO, { function() return work(S, "is", "yes", b, ZERO) end },
    function() return work(S, "/", "number", a, b) end)
end
-- which kinds go together, and what comes out: `*` of a time and a number is a time
local GIVES = {
  ["+"] = { number = { number = "number" }, time = { time = "time" } },
  ["*"] = { number = { number = "number", time = "time" }, time = { number = "time" } },
  ["/"] = { number = { number = "number" }, time = { number = "time", time = "number" } },
  ["^"] = { number = { number = "number" } },
}
GIVES["-"] = GIVES["+"]
local function sum(S, a, kind_a, sign, b, kind_b)
  local kind = (GIVES[sign][kind_a] or {})[kind_b]
  if not kind then
    local units = (sign == "+" or sign == "-") and (kind_a == "time" and kind_b == "number"
      or kind_a == "number" and kind_b == "time")
    refuse(S.P, S.line, "other kinds", { a = called(S.P, kind_a), sign = sign, b = called(S.P, kind_b),
      more = units and " Give both a unit, like 2s." or "" })
  end
  if sign == "^" then return power(S, a, b), kind elseif sign == "/" then return divided(S, a, b), kind end
  return theirs(S, sign, "number", a, b), kind
end
-- `1 + 1 + 1 ...` may go on for thousands, so this goes along its left side in a loop
NODE["math"] = function(S, node)
  local chain = {}
  while node.k == "math" do chain[#chain + 1] = node; node = node.a end
  local a, kind = value(S, node)
  for i = #chain, 1, -1 do
    local b, other = value(S, chain[i].b)
    a, kind = sum(S, a, kind, chain[i].v, b, other)
  end
  return a, kind
end

-- ---------------------------------------------------------------- tests
local function test_of(S, node)
  local a, kind = value(S, node)
  if kind ~= "yes or no" then refuse(S.P, S.line, "test", { kind = called(S.P, kind) }) end
  return a
end
local function two(S, node)                                          -- both sides, of one kind
  local a, kind = value(S, node.a)
  local b, other = value(S, node.b)
  if kind ~= other or node.k == "compare" and kind == "yes or no" then
    refuse(S.P, S.line, "compare", { a = called(S.P, kind), b = called(S.P, other) }) end
  return a, b
end
NODE["compare"] = function(S, node)
  local a, b = two(S, node)
  return theirs(S, node.v, "yes", a, b), "yes or no"
end
NODE["same"] = function(S, node)
  local a, b = two(S, node)
  local r = theirs(S, "is", "yes", a, b)
  return node.no and work(S, "not", "yes", r) or r, "yes or no"
end
NODE["not"] = function(S, node) return work(S, "not", "yes", test_of(S, node.a)), "yes or no" end
-- what stands at the right is only worked out if it still counts, as in Lua
local function joined(S, node)
  local r = value_place(S, "yes")
  add(S, "give", { to = r, a = test_of(S, node.a) })
  local function other() add(S, "give", { to = r, a = test_of(S, node.b) }) end
  if node.k == "and" then choose(S, r, other) else choose(S, r, function() end, other) end
  return r, "yes or no"
end
NODE["and"], NODE["or"] = joined, joined

-- ---------------------------------------------------------------- the words of the app
-- what a word with this role takes, and what it gives. fn gets S, what it takes, and the node
local ROLE = {}
local function role(name, takes, gives, fn) ROLE[name] = { takes = takes, gives = gives, fn = fn } end
local function one_step(op) return function(S, a) return work(S, op, "number", a) end end
local function by_sums(name) return function(S, ...) return sum_word(S, name, ...) end end
role("turn", {}, "time", function() return { turn = true } end)
role("hiss", {}, "number", function(S)
  if not S.off then S.sound.chance = true end
  return work(S, "hiss", "number")
end)
-- never below 0, so nobody has to ask while it plays
local function known(a) return a.turn or a.v and a.v >= 0 end
role("share", { "number" }, "number", function(S, a)
  return guarded(S, PITCH, { not known(a) and function() return work(S, "<", "yes", a, ZERO) end or nil },
    function() return sum_word(S, "part_of", a, { rate = true }) end)
end)
role("sine", { "number" }, "number", by_sums("sine"))
role("cosine", { "number" }, "number",
  function(S, a) return sum_word(S, "sine", work(S, "+", "number", a, { v = 90.0 })) end)
role("square root", { "number" }, "number", function(S, a)
  return guarded(S, ROOT, { function() return work(S, "<", "yes", a, ZERO) end },
    function() return work(S, "square root", "number", a) end)
end)
role("without minus", { "number" }, "number", one_step("size"))
role("logarithm", { "number", "number" }, "number", function(S, a, b)
  local function test(op, x, y) return function() return work(S, op, "yes", x, y) end end
  return guarded(S, LOG, { test("<=", a, ZERO), test("<=", b, ZERO), test("is", b, ONE) },
    function() return sum_word(S, "based", a, b) end)
end)
role("left over", { "number", "number" }, "number", function(S, a, b)
  return guarded(S, BY_ZERO, { function() return work(S, "is", "yes", b, ZERO) end },
    function() return sum_word(S, "left", a, b) end)
end)
role("softened", { "number" }, "number", by_sums("softened"))
role("whole", { "number" }, "number", by_sums("rounding"))
for _, op in ipairs { "floored", "doubled", "exponent" } do role(op, { "number" }, "number", one_step(op)) end

local function wants(S, node, i, kind, other)
  if kind == other then return end
  refuse(S.P, S.line, "wants", { name = node.v, wants = called(S.P, kind), kind = called(S.P, other),
    example = refused.example(node.w) })
end
local function past(S, node)                                         -- `ago tape 300ms`
  local from = bare(node[1])
  local x = from.k == "name" and named(S, from)
  if not (x and x.store) then
    local _, kind = value(S, from)
    wants(S, node, 1, "store", kind)
  end
  local a, kind = value(S, node[2])
  wants(S, node, 2, "time", kind)
  if not known(a) then                                               -- `past` itself takes such a time as 0
    choose(S, work(S, "<", "yes", a, ZERO), function() tell(S, AHEAD) end) end
  return add(S, "past", { to = place(S, "number"), store = x.store, a = a, after = x.store.filled or nil }).to, "number"
end
-- A word that a C++ part of the app works out. A taught word that holds one is put in wherever it is done (do_word), so
-- there too each place has one of its own. kit/describe.lua has looked at what the word takes
local function own_part(S, node)
  local w, values = node.w, {}
  if S.loop then refuse(S.P, S.line, "in repeat", { name = node.v }) end
  for i, x in ipairs(node) do
    local a, kind = value(S, x)
    wants(S, node, i, w.takes[i].kinds[1], kind)
    values[i] = a
  end
  local parts = S.sound.parts
  if not S.off then
    local header, struct = w.made_of:match("^(%S+) (%S+)$")
    parts[#parts + 1] = { made_of = w.made_of, header = header, struct = struct, line = S.line }
  end
  return add(S, "own", { to = place(S, "number"), part = #parts, values = values }).to, "number"
end
local function of_list(op) return function(S, node)                  -- `biggest (x, 1)`
  local list = bare(node[1])
  if list.k ~= "list" then list = { node[1] } end
  local r, kind
  for i, x in ipairs(list) do
    local a, other = value(S, x)
    if i == 1 then
      if #list == 1 or other == "yes or no" then refuse(S.P, S.line, "typed list", { name = node.v }) end
      r, kind = value_place(S, "number"), other
      add(S, "give", { to = r, a = a })
    else
      if other ~= kind then
        refuse(S.P, S.line, "compare", { a = called(S.P, kind), b = called(S.P, other) }) end
      choose(S, work(S, op, "yes", a, r), function() add(S, "give", { to = r, a = a }) end)
    end
  end
  return r, kind
end end
local SPECIAL = { ["past"] = past, ["own part"] = own_part, ["least"] = of_list("<"), ["most"] = of_list(">") }
NODE["word"] = function(S, node)
  local w, values = node.w, {}
  if w.taught then
    for i, x in ipairs(node) do
      local named_one = bare(x)
      local store = named_one.k == "name" and name_of(S, named_one)
      if store and store.store then values[i] = { store, "store" } else values[i] = { value(S, x) } end
    end
    return do_word(S, node.v, w, values, S.frame.plain, true)
  end
  local how = role_of(node)
  not_early(S, how, node.v)
  if SPECIAL[how] then return SPECIAL[how](S, node) end
  local r = ROLE[how]
  if #node > #r.takes then refuse(S.P, S.line, "too many", { name = node.v }) end
  for i, x in ipairs(node) do
    local a, kind = value(S, x)
    wants(S, node, i, r.takes[i], kind)
    values[i] = a
  end
  return r.fn(S, (table.unpack or unpack)(values)), r.gives
end
function value(S, node) return NODE[node.k](S, node) end

-- ---------------------------------------------------------------- lines
local lines
-- Lines that are turned off are checked, and nothing of them stays. What they give to a name only such lines can see
local function aside(S, fn)
  local was, count, filled = {}, S.sound.count, {}
  for k, v in pairs(S) do was[k] = v end
  for i, store in ipairs(S.sound.stores) do filled[i] = store.filled or false end
  S.off, S.given, S.into = true, copy(S.given), {}
  fn()
  for _, k in ipairs { "given", "into", "off", "dead", "line", "frame", "top", "nodes", "copies" } do S[k] = was[k] end
  for i, store in ipairs(S.sound.stores) do store.filled = filled[i] or nil end
  S.sound.count = count
end
-- the names that the lines of a word give something, so what it gets for them needs a place of its own
local function given_in(nodes, r)
  for _, n in ipairs(nodes) do
    if sign_at(n.p) == 2 then r[first(n)] = true end
    given_in(n.kids, r)
  end
  return r
end
local function own_value(S, frame, w, v, x)  -- v of `teach f v` gets x: { what it is, its kind }
  if x[2] == "store" then frame.names[v] = { kind = "store", store = x[1].store, line = S.line }; return end
  w.changed = w.changed or given_in(w.node.kids, {})
  local a = x[1]
  -- what a line of the word may change meanwhile, or gives itself
  if w.changed[v] or not frame.plain and (a.where == "kept" or a.where == "side") then
    a = value_place(S, SORT[x[2]])
    add(S, "give", { to = a, a = x[1] })
  end
  S.given[a] = true
  frame.names[v] = { kind = x[2], place = a, line = S.line }
end
-- Puts the lines of a taught word in right here. values: { what it is, its kind } for each. Gives what it gives, and
-- the kind of that. plain: it is one of compiler/sound/sums.lua. asked: somebody wants what it gives
function do_word(S, name, w, values, plain, asked)
  local was = { P = S.P, frame = S.frame, line = S.line, copies = S.copies, loop = S.loop }
  local results = {}
  add(S, "values", { places = results })
  local block = add(S, "block", { steps = {} })
  local frame = { names = {}, off = {}, values = {}, results = results, plain = plain, block = block, word = name }
  S.P, S.copies = plain and S.sums or S.P, false
  into(S, block.steps, function()
    add(S, "values", { places = frame.values })
    S.frame = frame
    for i, x in ipairs(values) do own_value(S, frame, w, w.node.p[i + 2].v, x) end
    lines(S, w.node.kids)
  end)
  ends(S, block)
  for k in pairs { P = 1, frame = 1, line = 1, copies = 1, loop = 1 } do S[k] = was[k] end
  local r = frame.result
  if asked and not (r and (S.given[r.place] or S.dead or S.off)) then
    refuse(S.P, S.line, "no give", { name = name }) end
  return r and r.place, r and r.kind
end

-- ---------------------------------------------------------------- giving a value
local function first_piece(S, n, i) return S.P.trees[n.line][n.p[i]] end
local function fill_store(S, n, x, op)
  local v = first(n)
  if op ~= "+=" then refuse(S.P, S.line, "put in", { name = v }) end
  if x.store.filled or S.nodes ~= S.top then refuse(S.P, S.line, "put once", { name = v }) end
  local a, kind = value(S, first_piece(S, n, 3))
  if kind ~= "number" then
    refuse(S.P, S.line, "wants", { name = v, wants = "a number", kind = called(S.P, kind), example = v .. " += 0.5" })
  end
  local to = value_place(S, "number")
  add(S, "give", { to = to, a = a })
  keep(S, to)
  add(S, "put", { store = x.store, a = to })
  x.store.filled = true
end
local function what_gets(S, node)  -- what the name at the left is, if it is anything yet
  local setting = node.who == "program" and not S.P.main.vars[node.v] and S.P.app.settings[node.v]
  if setting then return side(S, node.v) end
  local x = name_of(S, node)
  if not x and node.who ~= "lines" then refuse(S.P, S.line, "no value", { name = node.v }) end
  if x and x.knob then refuse(S.P, S.line, "turned by hand", { name = node.v }) end
  return x
end
local function set(S, x, a, kind, name)
  if x.kind ~= kind then
    refuse(S.P, S.line, x.side and "always" or "two kinds", { name = name, was = called(S.P, x.kind), line = x.line,
      kind = called(S.P, kind) })
  end
  add(S, "give", { to = x.place, a = a })
  S.given[x.place] = true
  if x.place.where == "kept" then keep(S, x.place) end
  if x.side and not S.off then x.last = S.line end
end
local function give(S, n)                                            -- `x = 5`, `x += 1`
  local node, op = S.P.trees[n.line].left, n.p[2].v
  local x = what_gets(S, node)
  if x and x.store then return fill_store(S, n, x, op) end
  local a, kind = value(S, first_piece(S, n, 3))
  if op ~= "=" then
    if not x or not has_value(S, x) then refuse(S.P, S.line, "no value", { name = node.v }) end
    a, kind = sum(S, x.place, x.kind, op:sub(1, 1), a, kind)
  end
  if not x then
    x = { kind = kind, line = S.line, place = value_place(S, SORT[kind]) }
    S.frame[S.off and "off" or "names"][node.v] = x
  end
  set(S, x, a, kind, node.v)
end

-- ---------------------------------------------------------------- each kind of line
local LINE = {}
LINE["give"] = function(S, n)
  local frame = S.frame
  if n.p[2] then
    local a, kind = value(S, first_piece(S, n, 2))
    local r = frame.result
    if r and r.kind ~= kind then
      refuse(S.P, S.line, "one kind", { name = frame.word, was = called(S.P, r.kind), line = r.line,
        kind = called(S.P, kind) }) end
    if not r then
      r = { kind = kind, line = S.line, place = place(S, SORT[kind], "value") }
      frame.result = r
      table.insert(frame.results, r.place)
    end
    add(S, "give", { to = r.place, a = a })
    S.given[r.place] = true
  end
  leave(S, frame.block)
end
LINE["stop"] = function(S) leave(S, S.loop) end
LINE["repeat"] = function(S, n)
  local times = math.floor((number_of(first_piece(S, n, 2))))
  local rounds, loop, before = S.rounds, S.loop, copy(S.given)
  local step = add(S, "repeat", { times = times, steps = {} })
  S.rounds, S.loop = rounds * math.max(times, 1), step
  into(S, step.steps, function() lines(S, n.kids) end)
  S.rounds, S.loop = rounds, loop
  ends(S, step)
  if times < 1 then goes_on(S, before) end
end
local function has_word(S, n)  -- is a taught word done among the values of this line?
  local yes = false
  look.each_tree(S.P, n, function(tree) look.each_node(tree, function(x)
    yes = yes or x.k == "word" and x.w.taught or false end) end)
  return yes
end
local function branch(S, nodes, i)  -- the `if` or `else if` at i, and what belongs to it
  local n = nodes[i]
  if not S.frame.plain then S.copies = has_word(S, n) end
  local a = test_of(S, first_piece(S, n, first(n) == "if" and 2 or 3))
  choose(S, a, function() lines(S, n.kids) end, function()
    local k = i + 1
    while nodes[k] and first(nodes[k]) == "else" and nodes[k].off do k = k + 1 end
    if not nodes[k] or first(nodes[k]) ~= "else" then return end
    if first(nodes[k], 2) == "if" then S.line = nodes[k].line; branch(S, nodes, k) else lines(S, nodes[k].kids) end
  end)
end
LINE["if"] = function(S, _, nodes, i) branch(S, nodes, i) end
LINE["else"] = function(S, n, nodes, i)                              -- only one that is off gets here
  if first(n, 2) == "if" then branch(S, nodes, i) else lines(S, n.kids) end
end
local function command(S, n)                                         -- `bump 3`: the word was taught, or it was refused
  local v, values = first(n), { k = "word", v = first(n), w = S.P.main.words[first(n)] }
  for i = 2, #n.p do values[#values + 1] = first_piece(S, n, i) end
  local w, given = values.w, {}
  for i, x in ipairs(values) do
    local store = bare(x).k == "name" and name_of(S, bare(x))
    if store and store.store then given[i] = { store, "store" } else given[i] = { value(S, x) } end
  end
  do_word(S, v, w, given, false)
end
local function one_line(S, nodes, i)
  local n, nodes_before = nodes[i], S.nodes
  local fn = not sign_at(n.p) and (LINE[first(n)] or command) or give
  S.nodes = nodes
  if S.frame.plain then fn(S, n, nodes, i)
  else
    S.line, S.copies = n.line, has_word(S, n)
    into(S, add(S, "line", { line = n.line, steps = {} }).steps, function() fn(S, n, nodes, i) end)
  end
  S.nodes = nodes_before
end
function lines(S, nodes)
  for i, n in ipairs(nodes) do
    if n.off then aside(S, function() one_line(S, nodes, i) end)
    elseif first(n) ~= "else" then one_line(S, nodes, i) end         -- its `if` has done it
  end
end

-- ---------------------------------------------------------------- the left edge
local function as_typed(n, i)                                        -- the numbers from piece i on, as in `-3 0.5`
  local r = {}
  for k = i, #n.p do
    local t = n.p[k]
    if t.t ~= "op" then r[#r + 1] = (n.p[k - 1].v == "-" and "-" or "") .. t.v .. (t.unit or "") end
  end
  return r
end
local function knob(S, n, node)
  local P, line, all = S.P, n.line, {}
  local word, example = node.v, refused.example(node.w)
  for i, x in ipairs(node) do
    local a, kind = number_of(x)
    if not a or i > 1 and kind ~= all[1].kind then refuse(P, line, "ends", { word = word, example = example }) end
    all[i] = { a = a, kind = kind }
  end
  local yes = all[1].kind == "yes or no"
  if #all ~= (yes and 1 or 3) then refuse(P, line, "ends", { word = word, example = example }) end
  local start, from, to = all[1].a, yes and 0 or all[2].a, yes and 1 or all[3].a
  if start < from or start > to then
    local said = as_typed(n, 4)
    refuse(P, line, "outside", { start = said[1], from = said[2], to = said[3], example = example }) end
  local r = { name = raw(P, line, n.p, 1, 1), kind = all[1].kind, start = start, from = from, to = to, line = line,
    percent = n.p[4].unit == "%", place = place(S, SORT[all[1].kind], "turned") }
  if not S.off then table.insert(S.sound.knobs, r) end
  return { kind = r.kind, place = r.place, knob = r, line = line }
end
local function store(S, n, node)
  local seconds, kind = number_of(node[1])
  if kind ~= "time" or seconds <= 0 or seconds > LONGEST then
    refuse(S.P, n.line, "how long", { word = node.v, most = LONGEST .. "s", example = refused.example(node.w) }) end
  local r = { name = first(n), seconds = seconds, line = n.line }
  if not S.off then table.insert(S.sound.stores, r) end
  return { kind = "store", store = r, line = n.line }
end
local function first_value(S, n)                                     -- `x = 0`, `gap = knob 300ms 1ms 1s`
  local P, v, names = S.P, first(n), S.off and S.names_off or S.names
  S.line = n.line
  if P.app.settings[v] and P.app.settings[v].sound then refuse(P, n.line, "too early", { name = v }) end
  local was, node = names[v], bare(first_piece(S, n, 3))
  local makes = ({ ["control"] = knob, ["store"] = store })[role_of(node) or ""]
  if was and was.knob then refuse(P, n.line, "turned by hand", { name = v }) end
  if was and was.store then refuse(P, n.line, "put in", { name = v }) end
  if makes and was then refuse(P, n.line, "where", { word = node.v, example = refused.example(node.w) }) end
  if makes then names[v] = makes(S, n, node); return end
  S.copies = has_word(S, n)
  into(S, add(S, "line", { line = n.line, steps = {} }).steps, function()
    local a, kind = value(S, node)
    if not was then
      was = { kind = kind, line = n.line, place = place(S, SORT[kind], "kept") }
      names[v] = was
      if not S.off then table.insert(S.sound.kept, was.place) end
    end
    set(S, was, a, kind, v)
  end)
end

-- ---------------------------------------------------------------- the whole sound
local function first_values(S)
  S.early = true
  S.frame = { names = {}, off = {}, values = {} }
  into(S, S.sound.first, function()
    for _, n in ipairs(S.P.root.kids) do
      if sign_at(n.p) and n.off then aside(S, function() first_value(S, n) end)
      elseif sign_at(n.p) then first_value(S, n) end
    end
  end)
  S.early = false
end
local function each_sample(S, n)                                     -- the lines under `every`
  S.top, S.nodes, S.line = n.kids, nil, n.line
  S.frame = { names = {}, off = {}, values = {} }
  add(S, "values", { places = S.frame.values })
  lines(S, n.kids)
end
local function come_and_go(S, line)                                  -- what goes out is looked at once more
  local r = {}
  for i, role in ipairs(S.sides and not S.sides.each and { SIDES[2], SIDES[3] } or { SIDES[1] }) do
    local x = S.comes[role] or { place = place(S, "number", "side") }
    S.line = x.last or line
    keep(S, x.place)
    r[i] = x.place
  end
  return r
end
local sums                                         -- the P of compiler/sound/sums.lua, the same for all sounds
local function sound_of(P, read)
  local every = look.look(P)
  if not every then return nil end
  sums = sums or read(need("compiler/sound/sums"))
  local r = { knobs = {}, stores = {}, parts = {}, kept = {}, first = {}, steps = {}, typed = {}, told = {}, count = 0,
    glide = GLIDE, limit = LIMIT, nothing = NOTHING, why = WHY, before = P.shared }
  local S = { P = P, sound = r, sums = sums, names = {}, names_off = {}, comes = {}, rounds = 1, given = {}, n = 0 }
  first_values(S)
  r.count = 0                                                        -- those are done only once
  local line = every[1].line
  into(S, r.steps, function()
    for _, n in ipairs(every) do
      if n.off then aside(S, function() each_sample(S, n) end) else line = n.line; each_sample(S, n) end end
    r.comes = come_and_go(S, line)
  end)
  r.sides = #r.comes == 1 and 2 or 1
  for _, x in ipairs(r.stores) do if not x.filled then                -- then it gives 0
    refused.remark(P, x.line, P.root.lines[x.line].p[1], "never filled", { name = x.name }) end end
  for i, n in pairs(P.root.lines) do r.typed[i] = n.text:match("^%s*(.-)%s*$") end
  return r
end
-- GIVES, PLAYS and both_ways are for the list while somebody types too (compiler/suggest.lua)
return { sound_of = sound_of, MOST = MOST, GIVES = GIVES, PLAYS = PLAYS, both_ways = both_ways }
end
