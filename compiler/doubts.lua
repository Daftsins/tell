-- What only the whole program can say, when every line by itself is right: a name nobody uses, a thing that never
-- comes, lines that never run.
-- Takes P with the notes of the lines. Changes nothing in it but main.read and P.remarks: all of these can be done, so
-- they are only remarks. But `look` throws if a value and a word of one place have one name, for that breaks a rule:
-- the one highest up, so it is the same one every time. `whiles` needs no notes, and is asked before the lines of a
-- scope.
return function(need)
local letters, meaning = need("letters"), need("compiler/meaning")
local reader, program, messages = need("compiler/pieces"), need("compiler/program"), need("compiler/messages")
local say = messages.say
local lower, near, two_swapped, mean = letters.lower, letters.near, letters.two_swapped, letters.mean
local is, COMPARE, first, name_at, each_name = reader.is, reader.COMPARE, program.first, program.name_at,
  program.each_name
local is_rule, same_run, remark = program.is_rule, program.same_run, messages.remark

local function odd(found, line, text)                                -- found.worst: the one highest up so far
  if not found.worst or line < found.worst.line then found.worst = { line = line, text = text } end
end
local function on_piece(P, line, i, text)                            -- a remark about the i-th piece of that line
  local t = P.root.lines[line].p[i]
  remark(P, line, t.from, t.to, text)
end
-- a line of another file: what it has may stay unused
local function is_shared(P, line) return line <= P.shared end

-- ---------------------------------------------------------------- names
-- a value and a word of one place (the owner, 2026-12-23)
local function one_name(P, found, scope)
  for w, info in pairs(scope.words) do
    local line = scope.vars[w]
    if line and (P.root.lines[line].off or info.node.off) then       -- one of them is turned off
    elseif line and line < info.line then
      odd(found, info.line, say("`%s` is a value already, on %s. Pick another name for the word.", w,
        { line = line }))
    elseif line then
      odd(found, line, say("`%s` is a word you taught, on %s. Pick another name for this value.", w,
        { line = info.line })) end
  end
end
-- `run "hop"`: does the name of that word stand in a text?
local function by_name(P, w)
  local runs, there, words = false, false, P.app.words
  for v in pairs(P.asked) do if words[v] and words[v].by_name then runs = true end end
  if not runs then return false end
  for _, n in pairs(P.root.lines) do if not n.asleep then
    for _, t in ipairs(n.p) do if t.t == "text" and lower(t.v) == w then there = true end end
    -- `run what`, `run "level{n}"`: any word may be meant
    each_name(P, n.p, function(t, i, p)
      local x, given = words[t.v], p[i + 1]
      if x and x.by_name and given and not (given.t == "text" and not given.v:find("{", 1, true)) then there = true end
    end)
  end end
  return there
end
-- a value nobody reads is nearly always a spelling mistake
local function unread(P, v, line, slip, others)
  if slip and not is_shared(P, line) then
    on_piece(P, line, 1, ("`%s` gets a value, but nothing ever uses it.%s"):format(v, mean(slip, others))) end
end
local function lost(P, scope)
  local app = P.app
  for v, line in pairs(scope.vars) do if not app.settings[v] and not scope.used[v] then
    if app.given_hints[v] and not is_shared(P, line) then
      on_piece(P, line, 1, ("`%s` changes nothing here. %s"):format(v, app.given_hints[v]))
    else unread(P, v, line, near(v, scope.used, P.main.used, app.settings)) end
  end end
  for w, info in pairs(scope.words) do if not P.asked[w] then
    -- `prnit`, when `print` is used. Who taught both `trail` and `trial` means both
    local slip
    for x in pairs(P.asked) do
      if not scope.words[x] and two_swapped(x, w) and (not slip or x < slip) then slip = x end
    end
    if slip and not by_name(P, w) and not is_shared(P, info.line) then
      local text = "Nothing ever does or tells `%s`, so these lines would never run.%s"
      on_piece(P, info.line, 2, text:format(w, mean(slip))) end
  end end
end

-- ---------------------------------------------------------------- things that never come
-- one that waits for a line which only runs once there is one
local function never_there(P)
  local main, made, there = P.main, P.made, {}
  there[main.name] = true
  for _, k in ipairs(P.app.puts and P.order or {}) do if not k.outer then there[k.name] = true end end
  local more
  repeat
    more = false
    for _, k in ipairs(P.order) do if not there[k.name] then
      local yes = not made[k.name] and (not k.outer or there[k.outer.name])
      for by in pairs(made[k.name] or {}) do yes = yes or there[by] end
      if yes then there[k.name], more = true, true end
    end end
  until not more
  -- a part that waits for its outer one: that one is told
  for _, k in ipairs(P.order) do if not there[k.name] and made[k.name] then
    local other
    for by in pairs(made[k.name]) do if by ~= k.name and (not other or by < other) then other = by end end
    on_piece(P, k.node.line, 1,
      other and ("A `%s` only comes from a `%s`, and there is never a first `%s`."):format(k.name, other, other)
      or ("Only `%s` itself brings a `%s`, so there is never a first one."):format(k.name, k.name))
  end end
end

-- ---------------------------------------------------------------- `color = green` where no thing is
-- The program itself has none, so nothing gets green. Who does a word taught at the left edge? by.things: word -> yes;
-- by.program: word -> { line, the word it is in }
local function who_does(P, by, nodes, thing, word)
  local main = P.main
  for _, n in ipairs(nodes) do if not n.off then
    local a = first(n)
    local other = thing or program.about_at(P.app.words, n) ~= nil   -- its lines are about another one
    each_name(P, n.p, function(t, i, p)
      local v = t.v
      if v == "me" and is(p[i + 1], ".") and p[i + 2] then main.read[p[i + 2].v] = true end
      if not main.words[v] or a == "teach" and i == 2 
        or meaning.only_a_name(P, main.words[v], n, p, i) then return end
      if other then by.things[v] = true
      else by.program[v] = by.program[v] or {}; table.insert(by.program[v], { line = n.line, word = word }) end
    end)
    if a == "teach" and not thing and name_at(n.p, 2) then who_does(P, by, n.kids, false, n.p[2].v)
    elseif n.thing then who_does(P, by, n.kids, true) else who_does(P, by, n.kids, other, word) end
  end end
end
-- the first value of a thing that is given here, and read by nobody
local function nobodys(P, nodes)
  local app, main = P.app, P.main
  for _, n in ipairs(nodes) do if not n.off then
    local a = first(n)
    if n.p[1].t == "name" and is(n.p[2], "=") and app.settings[a] and meaning.owner(P, a, main) == "thing"
      and not main.used[a] and not main.read[a] then return a, n.line end
    if same_run(n) or is_rule(n) and a ~= "teach" then
      local v, line = nobodys(P, n.kids)
      if v then return v, line end
    end
  end end
end
local function done_by_nobody(P)
  local by, main, maker = { things = {}, program = {} }, P.main, P.maker
  who_does(P, by, P.root.kids, false)
  local more
  -- a word that a thing's word does is done by that thing
  repeat
    more = false
    for w, list in pairs(by.program) do for _, x in ipairs(list) do
      if x.word and by.things[x.word] and not by.things[w] then by.things[w], more = true, true end
    end end
  until not more
  if not maker then return end
  for w, info in pairs(main.words) do
    if by.program[w] and not by.things[w] and not by_name(P, w) and not is_shared(P, info.line) then
      local v = nobodys(P, info.node.kids)
      local text = "The program itself does `%s`, and the program isn't a thing, so `%s` changes nothing. "
        .. "To bring a thing: write `%s` here, without `teach`, and `%s %s` on %s."
      if v then on_piece(P, info.line, 2, say(text, w, v, w, maker, w, { line = by.program[w][1].line })) end
    end
  end
end

-- ---------------------------------------------------------------- an `if` that looked once
-- when its value was still what it was at first. Each of P.maybes is such an `if`. Its test has simple parts, and the
-- lines above it may say what they were then.
-- The scope whose value `v` is there. Nothing for a setting at the left edge that no line gives.
local function owner(P, m, v)
  local _, whose, at_first = meaning.owner(P, v, m.scope, m.here)
  return not (whose == P.main and at_first) and whose or nil
end
-- a value that isn't from this same run: did it surely get no other one before?
local function there_from_start(P, scope, who)
  if P.made[scope.name] or scope.outer then return false end
  if who ~= P.main then return true end
  if P.main.did then return false end
  for _, k in ipairs(P.order) do if k ~= scope and k.did then return false end end
  return true
end
local function typed_setting(P, v)                                   -- what every thing has at first
  local setting = P.app.settings[v]
  if not setting then return nil end
  for _, o in ipairs(setting.follows or {}) do if P.from_outside[o] then return nil end end      -- it depends on these
  local d = setting.start
  if type(d) == "number" then return "number", d, ("%.14g"):format(d)
  elseif type(d) == "string" then return "text", d, '"' .. d .. '"'
  elseif type(d) == "boolean" then return "yesno", d, d and "yes" or "no" end
end
-- the sort, the value and how it was typed; nothing if that isn't sure
local function first_value(P, m, v)
  local scope, line, main = m.scope, m.n.line, P.main
  -- an app may put one more there at any time, and give it other values
  if P.app.puts and scope ~= main then return nil end
  local who = owner(P, m, v)
  -- or give values that were reached before, to a thing or to the program. At the left edge a setting of things is none
  local setting = P.app.settings[v]
  if not who or P.app.saves and (who.vars[v] or setting and (setting.whole or who ~= main)) then return nil end
  if (who == main and scope ~= main or not who.vars[v]) and not there_from_start(P, scope, who) then return nil end
  local it
  for _, c in ipairs(P.changes) do
    if not c.rule and (c.who == who or c.who == nil) and (c.name == v or c.name == nil) then
      if it or not c.first or who == scope and c.line > line then return nil end
      it = c
    end
  end
  if setting and setting.outside and (setting.whole or who ~= main) then return nil end      -- the host may change it
  if who.vars[v] then if it then return it.sort, it.x, it.raw end return nil end
  if it then return nil end
  for _, o in ipairs(setting and setting.follows or {}) do if who.vars[o] then return nil end end
  return typed_setting(P, v)
end
local function answer(part, sort, x)                                 -- yes, no, or nothing if that isn't sure
  local sign, y = part.sign, part.x
  if not sign then
    if sort ~= "yesno" then return nil end
    return x ~= part.no
  end
  if COMPARE[sign] then
    if sort ~= "number" then return nil end
    if sign == "<" then return x < y elseif sign == ">" then return x > y elseif sign == "<=" then return x <= y end
    return x >= y
  end
  if sort == "time" then return nil end
  return (sort == part.sort and x == y) == (sign == "is")
end
-- in a rule, so nobody sees it with an `if` that looks once
local function changes_later(P, m, v)
  local who = owner(P, m, v) or m.scope
  for _, c in ipairs(P.changes) do
    if c.rule and (c.who == who or c.who == nil) and (c.name == v or c.name == nil) then return true end
  end
  return false
end
local function never_runs(P, m)
  local no, all, still = false, true, nil
  for _, part in ipairs(m.parts) do
    local v = part.name
    local sort, x, typed = first_value(P, m, v)
    if sort == "text" and x:find("{", 1, true) then sort = nil end
    if sort and answer(part, sort, x) == false then
      no = true
      if not still and changes_later(P, m, v) then still = say("`%s` is still %s", v, messages.typed(typed)) end
    else all = false end
  end
  if not still or m.joint == "or" and not all then return end
  local when, as_long = messages.instead_of_if(program.raw(P, m.n.line, m.n.p, m.i, #m.n.p))
  local text = "This `%s` looks only once, right at the start, when %s, so the lines under it never run. "
    .. "To do it the moment that changes: %s. To do it for as long as it's so: %s%s"
  local p = m.n.p
  remark(P, m.n.line, p[m.i - 1].from, p[#p].to,
    say(text, m.what, still, when, as_long, m.under and "." .. messages.BOTH or ""))
end

-- ---------------------------------------------------------------- lines after a `while`
-- `while guess is not secret`, with an `ask` in it, and then the lines for when it's right. Sure only if nothing but
-- its own lines can end it, and a line after it says or uses what they change.
local function asks_somebody(P, nodes)
  local yes = false
  for _, k in ipairs(nodes) do if not k.off then
    each_name(P, k.p, function(t)
      local w = P.app.words[t.v]
      yes = yes or w and w.takes_time and w.value
    end)
    yes = yes or asks_somebody(P, k.kids)
  end end
  return yes
end
local function changed_under(n, inside, sets)                        -- the lines under it, and the values they change
  for _, k in ipairs(n.kids) do if not k.off then
    inside[k] = true
    local sign = program.sign_at(k.p); if sign then sets[k.p[sign - 1].v] = true end
    changed_under(k, inside, sets)
  end end
end
local function ends_by_itself(P, nodes, n, scope, inside, sets)      -- can only the lines under this `while` end it?
  local tested, ends = {}, false
  each_name(P, n.p, function(t, k) if k > 1 and (scope.vars[t.v] or P.main.vars[t.v]) then tested[t.v] = true end end)
  for v in pairs(tested) do if sets[v] then ends = true end end
  for _, k in pairs(P.root.lines) do
    local sign = program.sign_at(k.p)
    -- what it is at first
    local before = k.line < n.line and (nodes[1].line <= k.line and k.indent == n.indent or k.indent == 0)
    if sign and tested[k.p[sign - 1].v] and not inside[k] and not before and not k.asleep then ends = false end
  end
  return ends
end
local function doesnt_wait(P, nodes, i, scope)
  local n, inside, sets = nodes[i], {}, {}
  if n.off or not asks_somebody(P, n.kids) then return end
  changed_under(n, inside, sets)
  if not ends_by_itself(P, nodes, n, scope, inside, sets) then return end
  for j = i + 1, #nodes do
    local m = nodes[j]
    local w, uses_it = P.app.words[first(m)], false
    each_name(P, m.p, function(t) if sets[t.v] then uses_it = true end end)
    if not m.off and not is_rule(m) and not m.thing and not (w and w.live) and uses_it then
      return remark(P, n.line, n.p[1].from, n.p[#n.p].to, nil,
        say("The lines after this `while` don't wait for it, so %s comes first. "
          .. "To finish it before they go on, write ", { line = m.line }),
        "repeat " .. program.raw(P, n.line, n.p, 1, #n.p)) end
  end
end
local function whiles(P, nodes, scope)
  for i, n in ipairs(nodes) do if first(n) == "while" then doesnt_wait(P, nodes, i, scope) end end
end

local function look(P)
  local found, main = {}, P.main
  one_name(P, found, main); for _, k in ipairs(P.order) do one_name(P, found, k) end
  lost(P, main); for _, k in ipairs(P.order) do lost(P, k) end
  for _, s in ipairs(P.set_at) do
    local used = s.here.used
    if not used[s.name] then unread(P, s.name, s.line, near(s.name, main.vars, P.app.settings, used)) end
  end
  -- who does the word gives it that value, so with the line put right that one would be wrong
  for _, m in ipairs(P.remarks) do if m.gets and P.checked[m.gets] then m.fix = nil end end
  never_there(P)
  done_by_nobody(P)
  for _, m in ipairs(P.maybes) do never_runs(P, m) end
  if found.worst then error(found.worst, 0) end
end

return { look = look, whiles = whiles }
end
