-- When does each thing, `when`, `while` and `every` begin? As soon as each value at the left edge that it uses has been
-- given once. What comes later changes nothing about that (the owner, 2026-12-23). A value that was never given isn't
-- in its place, so the running program sees that by itself. One that none of its lines can give any more goes into
-- `Never`: whoever uses it begins, and is told. `Later` has what a rule or something else may still give when the first
-- lines are done.
-- Takes P and lines. Gives the gate of these lines, what a loop without an end can still give (`goes_on`), and for a
-- whole scope `block`: all that write.lua needs of it, but for `given` and `unset`, which come when all lines
-- are done. Of P it only fills P.waiting, once.
return function(need)
local letters, meaning = need("letters"), need("compiler/meaning")
local reader, program = need("compiler/pieces"), need("compiler/program")
local write = need("compiler/write")
local lower, PART, is, is_rule = letters.lower, letters.PART, reader.is, program.is_rule
local word_at = program.word_at
local first, name_at, each_name, last_line = program.first, program.name_at, program.each_name, program.last_line
local names_of = program.names_of

-- the names in a table, in order, each as a text in Lua
local function quoted(list, form, between)
  local r = {}
  for v in pairs(list) do r[#r + 1] = v end
  table.sort(r)
  for i, v in ipairs(r) do r[i] = form:format(v) end
  return table.concat(r, between or ", ")
end
-- `own`: the names lines have for themselves, those that this line brings for the ones under it along with them
local function also(own, n)
  local r = names_of(n)
  for v in pairs(own) do r[v] = true end
  return r
end
-- `run "hop"` does that word, and `run it` may do any that was taught
local function run_here(P, t, i, p, scope, fn)
  local w, main, given = P.app.words[t.v], P.main, p[i + 1]
  if not w or not w.by_name then return end
  local text = given and given.t == "text" and not given.v:find("{", 1, true) and lower(given.v)
  for _, k in ipairs(scope == main and { main } or { scope, main }) do
    for name, x in pairs(k.words) do if not text or name == text then fn(x, k) end end
  end
end
-- `cat.name`, `car.wheel.size`: whose value that is, if a thing's own lines give it
local function value_of(P, p, i)
  local k = p[i].t == "name" and not is(p[i - 1], ".") and P.kinds[p[i].v]
  while k and is(p[i + 1], ".") and name_at(p, i + 2) do
    local v = p[i + 2].v
    if k.vars[v] then
      if P.app.settings[v] then return end                       -- `x`, `color`: there from the start
      return k, v
    end
    k, i = P.kinds[v .. PART .. k.name], i + 2
  end
end

-- ---------------------------------------------------------------- what lines use
-- names: the values, also in the words these lines do (`x` at the left edge, `.cat.name` a thing's, `=speed` its own);
-- things: the outermost ones; seen: words looked at; own: names that belong to the lines looked at now; me: whose lines
-- these are; rule: are they a rule's; first: only the lines that run first
local uses_of
local function uses_word(P, w, whose, into)
  if not w or not w.node or into.seen[w] then return end
  into.seen[w] = true
  local was, own = into.first, into.own
  into.first, into.own = false, names_of(w.node)
  uses_of(P, w.node.kids, whose, into)
  into.first, into.own = was, own
end
local function own_name(scope, v, into) return scope == into.me and "=" .. v or "." .. scope.name .. "." .. v end
local function uses_name(P, n, t, i, p, scope, into)              -- n: the line it is on
  local v, main, names = t.v, P.main, into.names
  local gives = i == 1 and is(p[2], "=")
  local who = meaning.owner(P, v, scope)
  -- a setting is there from the start, so nothing waits for its own
  local own = who == "thing" and not P.app.settings[v]
  local k, x = value_of(P, p, i)
  if k and (k.root ~= into.me.root or into.rule and k ~= into.me)
    and not (i == 1 and is(p[program.sign_at(p) or 1], "=")) then
    names["." .. k.name .. "." .. x] = true end
  if v == "me" and into.rule and scope ~= main and is(p[i + 1], ".") and name_at(p, i + 2) then
    local x = p[i + 2].v                                             -- `me.lives` is its own `lives`
    if scope.vars[x] and not P.app.settings[x] and not (i == 1 and is(p[program.sign_at(p) or 1], "=")) then
      names[own_name(scope, x, into)] = true end
  end
  if who == "program" and main.vars[v] and not gives then names[v] = true end
  if into.rule and own and not gives then
    names[own_name(scope, v, into)] = true end
  if P.kinds[v] then into.things[P.kinds[v].root] = true end
  if v == "everyone" then for _, kind in ipairs(P.order) do into.things[kind.root] = true end end
  if meaning.only_a_name(P, scope.words[v] or main.words[v], n, p, i) then return end
  uses_word(P, scope.words[v] or main.words[v], scope.words[v] and scope or main, into)
  run_here(P, t, i, p, scope, function(w, whose) uses_word(P, w, whose, into) end)
end
function uses_of(P, nodes, scope, into)
  for _, n in ipairs(nodes) do if not n.off and not (into.first and (is_rule(n) or n.thing)) then
    -- `tell cat greet`: what the cat's word uses. Whose it is may be known only later: then all who know it
    local told = first(n) == "tell"
    local to = told and name_at(n.p, 2) and not is(n.p[3], ".") and P.kinds[n.p[2].v]
    local outside = into.own
    into.own = also(outside, n)
    each_name(P, n.p, function(t, i, p)
      if is(p[i - 1], ".") or into.own[t.v] then return end          -- `enemy.hp` is the enemy's
      uses_name(P, n, t, i, p, scope, into)
      if told then
        for _, k in ipairs(P.order) do if not to or k == to then uses_word(P, k.words[t.v], k, into) end end
      end
    end)
    uses_of(P, n.kids, scope, into)
    into.own = outside
  end end
  return into
end
local function all_uses(P, nodes, scope, only_first)
  return uses_of(P, nodes, scope,
    { seen = {}, names = {}, things = {}, own = {}, me = scope, rule = not only_first, first = only_first })
end
-- may that thing have to wait: does it, or a part of it, use a value, or a thing that does?
local function waits_for(P, k)
  if P.waiting then return P.waiting[k] end
  local waiting, used_by, left = {}, {}, {}
  P.waiting = waiting
  for _, part in ipairs(P.order) do
    local u = all_uses(P, part.node.kids, part, true)
    if next(u.names) and not waiting[part.root] then waiting[part.root] = true; left[#left + 1] = part.root end
    for other in pairs(u.things) do used_by[other] = used_by[other] or {}; table.insert(used_by[other], part.root) end
  end
  while #left > 0 do
    for _, x in ipairs(used_by[table.remove(left)] or {}) do
      if not waiting[x] then waiting[x] = true; left[#left + 1] = x end
    end
  end
  return waiting[k]
end

-- ---------------------------------------------------------------- what lines give
-- r.gives: the values it may give, the words it does counted in. r.all: also of lines that never get their turn
local function does_what(P, n, r)
  r = r or { gives = {}, seen = {}, own = {} }
  if n.off or n.never and not r.all then return r end
  local a, outside, main = first(n), r.own, P.main
  r.own = also(outside, n)
  if is(n.p[2], "=") and main.vars[a] and not r.own[a] then r.gives[a] = true end
  each_name(P, n.p, function(t, i, p)
    local function word(w)
      if not w.node or r.seen[w] then return end
      r.seen[w] = true
      local own = r.own
      r.own = names_of(w.node)
      for _, k in ipairs(w.node.kids) do does_what(P, k, r) end
      r.own = own
    end
    if r.own[t.v] or is(p[i - 1], ".") then return end
    if main.words[t.v] then word(main.words[t.v]) end
    run_here(P, t, i, p, main, word)
  end)
  for _, k in ipairs(n.kids) do does_what(P, k, r) end
  r.own = outside
  return r
end
-- As a value in the Lua: the values these lines use, and `@cat` for a thing. What they give themselves they can't wait
-- for.
local function gate(P, nodes, scope, only_first)
  local uses, list = all_uses(P, nodes, scope, only_first), {}
  local given = { gives = {}, seen = {}, own = scope ~= P.main and scope.vars or {} }
  local function look(k)
    if is(k.p[2], "=") and scope.vars[k.p[1].v] then uses.names["=" .. k.p[1].v] = nil end
    for _, x in ipairs(k.kids) do look(x) end
  end
  for _, n in ipairs(nodes) do does_what(P, n, given); look(n) end
  for v in pairs(uses.names) do if not given.gives[v] then list[v] = true end end
  for k in pairs(uses.things) do if k ~= scope.root and waits_for(P, k) then list["@" .. k.name] = true end end
  return next(list) and write.elsewhere(", { " .. quoted(list, "%q") .. " }") or ""
end
-- a loop without an end: from here on only what it gives can still come
local function goes_on(P, n)
  n.for_ever = true
  return write.elsewhere("T.goes_on({ " .. quoted(does_what(P, n).gives, "[%q] = true") .. " }) ")
end

-- ---------------------------------------------------------------- the end of the first lines
-- value -> the last of these lines that gives it: gives(line) says what each does. An `if` or `try` and its `else` are
-- over together
local function last_of(nodes, gives)
  local last, chain = {}, {}
  for _, n in ipairs(nodes) do if not is_rule(n) and not n.thing and not n.off then
    if not word_at(n.p, 1).goes_with then chain = {} end
    for v in pairs(gives(n)) do chain[v] = true end
    for v in pairs(chain) do last[v] = n end
  end end
  return last
end
local function put(all, line, v) all[line] = all[line] or {}; all[line][v] = true end
-- line -> the values that no line of these can give after it. elsewhere: what a rule or something else may give at any
-- time
local function never_given(nodes, gives, elsewhere)
  local r = {}
  for v, n in pairs(last_of(nodes, gives)) do                        -- not one that gives it surely
    if not elsewhere[v] and not (first(n) == v and is(n.p[2], "=")) then put(r, last_line(n), v) end
  end
  return r
end
-- what a rule gives, but not what its own test asks for: if nothing else gives that, it never comes
local function add_given(P, n, gives, into)
  each_name(P, n.p, function(t, i, p) if first(n) ~= "teach" and not is(p[i - 1], ".") then gives[t.v] = nil end end)
  for v in pairs(gives) do into[v] = true end
end
-- the values of a thing that this line gives it, and the ones under it. all: as in `does_what`
local function own_values(P, n, scope, r, all)
  if n.off or n.never and not all then return r end
  local v = first(n)
  if is(n.p[2], "=") and scope.vars[v] and not P.app.settings[v] then r[v] = true end
  for _, k in ipairs(n.kids) do own_values(P, k, scope, r, all) end
  return r
end
-- Values that only lines below a loop without an end give, so nobody ever does. They are told before the first line,
-- for these lines never come so far. all(line): what each would give
local function unreached(P, nodes, gives, all, elsewhere)
  if not P.unreached then return nil end
  local top, given, r = nil, {}, {}
  for _, n in ipairs(nodes) do if not is_rule(n) and not n.thing and not n.off then
    top = top or n
    for v in pairs(gives(n)) do given[v] = true end
    for v in pairs(all(n)) do r[v] = true end
  end end
  for v in pairs(r) do if given[v] or elsewhere[v] then r[v] = nil end end
  return top and next(r) and { line = top.line, values = r } or nil
end
-- `later`, and what stands behind some lines, and before the first one
local function later_and_never(P, nodes, scope)
  local later = {}
  if scope == P.main then
    local function gives(n) return does_what(P, n).gives end
    for _, n in ipairs(nodes) do
      if is_rule(n) and first(n) ~= "teach" and not n.off then add_given(P, n, gives(n), later) end
    end
    local all = { gives = later, seen = {}, own = {} }
    for _, k in ipairs(P.order) do
      all.own = k.vars
      for _, n in ipairs(k.node.kids) do does_what(P, n, all) end
    end
    local function would(n) return does_what(P, n, { gives = {}, seen = {}, own = {}, all = true }).gives end
    return later, never_given(nodes, gives, later), unreached(P, nodes, gives, would, later)
  end
  local function gives(n) return own_values(P, n, scope, {}) end
  local function would(n) return own_values(P, n, scope, {}, true) end
  for _, n in ipairs(nodes) do if is_rule(n) and not n.off then add_given(P, n, gives(n), later) end end
  for v in pairs(scope.vars) do if P.from_outside[v] == true or P.by_tell[v] then later[v] = true end end
  return later, never_given(nodes, gives, later), unreached(P, nodes, gives, would, later)
end
-- rules, lines: the Lua of these, line by line. Gives one block for write.lua, but for `given`: that needs them all.
local function block(P, nodes, scope, rules, lines)
  local later, never, before = later_and_never(P, nodes, scope)
  local function marks(values) return quoted(values, "me.Never[%q] = true", " ") end
  for line, all in pairs(never) do lines[line] = lines[line] .. write.elsewhere(" " .. marks(all)) end
  if before then lines[before.line] = write.elsewhere(marks(before.values) .. " ") .. lines[before.line] end
  local vars = {}
  for v, line in pairs(scope.vars) do
    -- a setting is there from the start, and a line that is off doesn't give it
    if not (P.app.settings[v] and P.root.lines[line].asleep) then vars[#vars + 1] = v end
  end
  table.sort(vars)
  return { scope = scope, nodes = nodes, gate = scope ~= P.main and gate(P, nodes, scope, true) or "",
    later = next(later) and "{ " .. quoted(later, "[%q] = true") .. " }" or nil, vars = table.concat(vars, " "),
    rules = rules, lines = lines }
end

-- ---------------------------------------------------------------- what only lines give that are off
-- May this line that is on give `scope` its value `v`? c: one of P.changes
local function may_give(P, c, scope, v)
  if not c.raw then return false end                                 -- `v += 1` needs one that is there
  if c.who then return c.who == scope and (c.name == nil or c.name == v) end
  -- Nobody knows whose: `it.v = 1`, `it."v" = 1`, `it.(k) = 1`. The program's own are only reached through `me`
  local key = c.key
  if scope == P.main and first(P.root.lines[c.line]) ~= "me" or key.t == "number" then return false end
  local sure = key.t == "name" or key.t == "text" and not key.v:find("{", 1, true)
  return not sure or lower(key.v) == v
end
-- word of this scope -> the line that teaches it, if that is turned off
local function quiet(scope)
  local r = {}
  for w, x in pairs(scope.words) do if x.node.asleep then r[w] = x.line end end
  return r
end
-- value of this scope -> the first line that gives it, if all are turned off and none that is on may do it. Once all
-- lines are Lua
local function unset(P, scope)
  local r = {}
  for v, line in pairs(scope.vars) do if P.root.lines[line].asleep and not P.app.settings[v] then
    r[v] = line
    for _, c in ipairs(P.changes) do if may_give(P, c, scope, v) then r[v] = nil break end end
  end end
  return r
end

-- ---------------------------------------------------------------- what stays when a program is replaced
-- For the values of a block, once all lines are Lua (replace.lua asks for it):
--   gives: value -> the Lua of the first lines that give it, also in a word that they do. If none of them does, that of
--     the first line anywhere
--   begins: which of them those first lines give, not only a rule
local function given(P, b)
  local main, scope, seen, r = P.main, b.scope, {}, { gives = {}, begins = {} }
  local function add(v, n) r.gives[v] = (r.gives[v] or "") .. (n.gives and n.gives.lua or "") .. "\n" end
  local function whose(n)                                            -- a word of the program gives to who does it
    local left = n.gives and P.trees[n.line].left
    if not left then return end
    return left.who == "program" and main or left.who == "thing" and (n.gives.scope == main and scope or n.gives.scope)
  end
  local function look(n, taught)
    if n.off or n.never or n.thing or is_rule(n) and not taught then return end
    local v = first(n)
    if whose(n) == scope then r.begins[v] = true; add(v, n) end
    local function word(w)
      if not w.node or seen[w] then return end
      seen[w] = true
      for _, k in ipairs(w.node.kids) do look(k, true) end
    end
    -- what somebody else is told to do gives that one something
    local to = v == "tell" and not is(n.p[3], ".") and P.kinds[n.p[2].v]
    if not to or to == scope then each_name(P, n.p, function(t, i, p)
      if not is(p[i - 1], ".") then word(scope.words[t.v] or main.words[t.v] or {}) end
      run_here(P, t, i, p, scope, word)
    end) end
    for _, k in ipairs(n.kids) do look(k, taught) end
  end
  for _, n in ipairs(b.nodes) do look(n) end
  for v, line in pairs(scope.vars) do if not r.gives[v] then add(v, P.root.lines[line]) end end
  return r
end

return { gate = gate, goes_on = goes_on, block = block, given = given, unset = unset, quiet = quiet }
end
