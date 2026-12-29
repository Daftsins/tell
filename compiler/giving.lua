-- Giving a value: `score = 5`, `score += 1`, `player.lives -= 1`, `prices."apple" = 5`.
-- Takes P, a line with such a sign in it, its scope, `here` (see here.lua) and `out`, the writer that gets the Lua.
-- Notes for the doubts what changes, in P.changes. In here.vars it notes that a name has its value now.
return function(need)
local letters, messages, meaning = need("letters"), need("compiler/messages"), need("compiler/meaning")
local reader, program = need("compiler/pieces"), need("compiler/program")
local values, write, every_line = need("compiler/values"), need("compiler/write"), need("compiler/every_line")
local to_lua = need("compiler/to_lua")
local emit, note, parts = write.emit, write.note, need("parts")
local lower, near, mean, PART = letters.lower, letters.near, letters.mean, letters.PART
local oops, right, is, plain = messages.oops, messages.right, reader.is, reader.plain
local say, code, typed = messages.say, messages.code, messages.typed
local raw, rewrite, replace, some = program.raw, program.rewrite, program.replace, program.some
local first, name_at, sign_at, each_name = program.first, program.name_at, program.sign_at, program.each_name
local mine, known = meaning.mine, meaning.known
local value, named, place = values.value, values.named, to_lua.place

-- ---------------------------------------------------------------- what the doubts want to know
-- who: the scope whose value it is, or nothing if that isn't known; sort, x: what it gets, if that is typed right
-- there; key: the piece after the dot, if it is a part of something
local function change(P, out, who, v, here, n, op, sort, x, key)
  if out.muted then return end
  local once = op == "=" and sort ~= nil and here.at_start and not here.under
  P.changes[#P.changes + 1] = { who = who, name = v, rule = here.rule, line = n.line, sort = sort, x = x, first = once,
    key = key, raw = op == "=" and raw(P, n.line, n.p, sign_at(n.p) + 1, #n.p) }
end
local function changes(P, out, who, w, here, n)                      -- the values that a word of the app changes
  for _, v in ipairs(w.sets or {}) do change(P, out, who, v, here, n) end
end
-- somebody in the program uses this name for a value of their own
local function vars_named(P, v, here)
  if here.vars[v] or P.main.vars[v] or P.kinds[v] then return true end
  for _, k in pairs(P.kinds) do if k.vars[v] then return true end end
  return false
end
-- what a value every thing has should be, or nothing if it's right
local function always_is(P, n, v, sort, t)
  local function may_be(kind) return meaning.may_be(P, v, kind) end
  local _, maybe = meaning.kinds_of(P, v)
  local kind, start = meaning.only_kind(P, v), P.app.settings[v].start
  if sort == "nothing" and (maybe or may_be("list")) then return nil end
  if not kind then
    if may_be(sort == "yesno" and "yes or no" or sort) or sort == "number" and may_be("text") then return nil end
    local quoted = sort == "text" and P.app.values[lower(t.v)]
    if not (quoted and may_be(quoted.sort)) then return P.app.settings[v].phrase end
  elseif kind == "number" then return sort ~= "number" and "a number"
  elseif kind == "text" then return sort ~= "text" and sort ~= "number" and "a text"
  elseif kind == "yes or no" then return sort ~= "yesno" and "yes or no"
  elseif kind == "time" or kind == "list" then return sort ~= kind and "a " .. kind end
  if sort == "text" and P.app.values[lower(t.v)] then
    right(n.line, "Leave out the quotes: ", rewrite(P, n.line, { { t.from, t.to, t.v } })) end
  return "a " .. kind .. (start.name and (", like `%s`"):format(start.name) or "")
end
-- `x = "a"`, when every thing has an x and it is a number
local function misfit(P, n, v, i, here)
  local p, line, setting = n.p, n.line, P.app.settings[v]
  local sort = plain(p, i + 1, #p)
  local one = #p == i + 1 and name_at(p, i + 1) and not P.language[p[i + 1].v] and p[i + 1].v
  local other, like = one and P.app.values[one], type(setting.start) == "table" and setting.start.name
  -- `color = left`
  if other and like and not meaning.may_be(P, v, other.sort) and not vars_named(P, one, here) then
    local kind = meaning.only_kind(P, v)
    oops(line, ("`%s` is always %s, like `%s`, and `%s` is something else."):format(v,
      kind and "a " .. kind or setting.phrase, like, one)) end
  local want = sort and always_is(P, n, v, sort, p[i + 1])
  if not want then return end
  local this = (sort == "yesno" or sort == "nothing") and p[#p].v
    or say("the %s %s", sort, typed(raw(P, line, p, i + 1, #p)))
  oops(line, say("`%s` is always %s, and this is %s.", v, want, this))
end
-- `x += "a"`: a number takes no text, but a text and a list do
local function no_text(P, v)
  return meaning.may_be(P, v, "number") and not meaning.may_be(P, v, "text") and not meaning.may_be(P, v, "list")
end
-- Does the program know that `a` may be nothing, or use it as a list? It asks for that, or takes a part of it.
local function knows_empty(P, m, a)
  local yes = false
  each_name(P, m.p, function(t, i, p)
    if t.v ~= a then return end
    local w = name_at(p, i - 1) and P.app.words[p[i - 1].v]
    local asks = name_at(p, i + 1, "is")
      and (name_at(p, i + 2, "nothing") or name_at(p, i + 2, "not") and name_at(p, i + 3, "nothing"))
    if is(p[i + 1], ".") or name_at(p, i + 1, "has") or asks or name_at(p, i - 1, "each") or name_at(p, i - 1, "not")
      or w and w.value then yes = true end
  end)
  return yes
end
-- `n = load "visits"`, `n += 1`: nothing is there until `save` has run (`empty_until`), and nothing and 1 is a list
local function starts_empty(P, a, who)
  if P.app.saves then return end                                     -- an app may have given it one that was saved
  local from, times, words = P.root.lines[who.vars[a]], 0, P.app.words
  -- nearly always it begins with something else, so nobody has to look through the program
  local w = from and is(from.p[2], "=") and #from.p == 4 and name_at(from.p, 3) and words[from.p[3].v]
  if not w or not w.empty_until or from.asleep then return end
  for _, m in pairs(P.root.lines) do if not m.asleep then
    if first(m) == a and is(m.p[2], "=") then times = times + 1 elseif knows_empty(P, m, a) then return end
  end end
  if times ~= 1 then return end
  local filled_by = words[from.p[3].v].empty_until
  for _, m in pairs(P.root.lines) do                                 -- saved a few lines before: then it's there
    local t = m.p[2]
    if first(m) == filled_by and m.line < from.line and t and t.t == "text" and t.v == from.p[4].v then return end
  end
  local s = raw(P, from.line, from.p, 1, #from.p)
  messages.remark(P, from.line, from.p[3].from, from.p[4].to, say("There may be nothing there the first time. "
    .. "To count, say what it starts with: %s. For a list: %s", code(s .. " 0"), code(s .. " nothing")))
end
-- This line gives `a`, a name of the lines around it. off: it is turned off, so nothing has a value from it
local function settle(here, a, off)
  if rawget(here.vars, a) ~= nil and here.body and not off then here.vars[a] = "set" end
  -- as long as only lines under an `if` or in a loop give it, or one that is off
  if here.vars[a] == "later" then
    local h = here
    while rawget(h.vars, a) == nil do h = getmetatable(h.vars).owner end
    h.vars[a] = "maybe"
  end
end
local function assign_name(P, n, scope, here, out, op, v, facts)            -- `score = 5`, `score += 1`
  local p, line, app, main = n.p, n.line, P.app, P.main
  local a, later = p[1].v, ""
  local sort, x = plain(p, 3, #p)
  if P.language[a] then oops(line, ("`%s` is one of Tell's own words. Pick another name."):format(a)) end
  if P.kinds[a] then oops(line, ("`%s` is a thing. Pick another name for this value."):format(a)) end
  local who, whose = meaning.owner(P, a, scope, here)
  if op == "=" and #p == 3 and name_at(p, 3, a) and main.vars[a] and who == "thing" and whose ~= main then
    messages.remark(P, line, p[1].from, p[3].to, ("Inside `%s`, `%s` is its own already, so this changes nothing. "
      .. "To use the one at the left edge, give that one another name.")
      :format(scope.name, a)) end
  if not who then
    local slip, others = near(a, here.vars, scope.vars, main.vars, app.settings)
    oops(line, ("`%s` has no value to change yet.%s Give it one first: `%s = 0`"):format(a, mean(slip, others), a),
      slip) end
  if op ~= "=" then
    if here.vars[a] == "later" and not values.given_later(P, line, here, a) then
      oops(line, ("`%s` has no value to change yet. Give it one first: `%s = 0`"):format(a, a)) end
    -- `score += ask "bonus?"`: what `score` is when the answer is there
    if facts.calls then emit(out, line, "do local new = " .. v); v, later = "new", " end" end
    v = to_lua.sum(to_lua.lua(named(P, here, a, who)), op == "+=" and op or op:sub(1, 1), v)
  elseif who == "lines" then settle(here, a, out.muted) end
  if whose then change(P, out, whose, a, here, n, op, sort, x) end
  if meaning.keeps_sort(P, a, scope, here) then
    if op == "=" or sort == "text" and no_text(P, a) then
      every_line.several(P, n, scope, here, 1); misfit(P, n, a, 2, here) end
    v = ("T.fits(%q, %s)"):format(a, v)
  else
    if op == "=" and not facts.plain then v = "T.copy(" .. v .. ")" end
    -- the program may give such a name anything, but whoever does a word taught here may be a thing
    if who == "thing" and app.settings[a] then v = ("T.fits_on(me, %q, %s)"):format(a, v) end
  end
  emit(out, line, place(a, who) .. " = " .. v .. later)
end

-- ---------------------------------------------------------------- giving a part of something a value
-- the last one up to i that isn't in brackets, or 1 or less
local function last_dot(p, i)
  local depth = 0
  while i > 1 and not (is(p[i], ".") and depth == 0) do
    depth = depth + (is(p[i], ")") and 1 or is(p[i], "(") and -1 or 0)
    i = i - 1
  end
  return i
end
-- a value that becomes a part of the Lua of this line
local function read(P, p, line, scope, here, out)
  local v, _, facts = value(P, p, 1, line, scope, here)
  note(out, facts)
  return v
end
-- the thing with that name, if it is one of the family: its Lua
local function kin(P, v, scope, here)
  local node = meaning.family(P, v, scope, here)
  return node and to_lua.lua(node)
end
-- the pieces i to j, right after a dot, as a value in Lua
local function key_of(P, p, i, j, line, scope, here, out)
  local key = p[i]
  if is(key, "(") then return read(P, some(p, i + 1, j - 1), line, scope, here, out) end
  if key.t == "number" then return key.v end
  if key.t == "text" then return read(P, { key }, line, scope, here, out) end
  return ("%q"):format(key.v)
end
local function can_change(P, n, scope, here, dot, op_at)             -- is there something that has such a part?
  local p, line, app, a = n.p, n.line, P.app, n.p[1].v
  local key = p[dot + 1]
  if dot + 1 >= op_at then oops(line, "Something is missing after the dot.") end
  if dot ~= 2 then return key end
  local seen = not mine(P, a, scope, here) and app.words[a] and app.words[a].parts
  if seen then
    local why = not seen[key.v] and app.given_hints[a]
    oops(line, ("`%s` can't be changed, only read.%s"):format(a, why and " " .. why or "")) end
  local who, _, at_first = meaning.owner(P, a, scope, here)
  local w = (not who or at_first) and not P.kinds[a] and P.main.words[a]
  if w and not w.value then oops(line, meaning.taught_not_thing(P, a)) end
  if (key.t == "text" or is(key, "(")) and not known(P, a, scope, here)
    and not near(a, meaning.values_here(P, scope, here)) then
    oops(line, ("There is no `%s` here. It starts empty: `%s = nothing`"):format(a, a)) end
  return key
end
-- `player.lives -= 1`, and the player has none. `me.lives = 5` straight in the lines of a thing: it can have one
local function not_there(P, n, here, thing, op, op_at)
  local p, line, v = n.p, n.line, n.p[op_at - 1].v
  if P.kinds[v .. PART .. thing.name] then
    oops(line, ("`%s` is a thing. Pick another name for this value."):format(v)) end
  local slip, others = near(v, thing.vars, P.app.settings)
  local me = op_at == 4 and p[1].v == "me"
  local none = ("`%s` has no `%s`."):format(me and "me" or thing.shown, v)
  -- in a rule or a word such a line begins a value of its own
  if me and op == "=" and not slip and getmetatable(here.vars) == nil then
    right(line, none .. " To give it one, write ", raw(P, line, p, op_at - 1, #p)) end
  oops(line, none .. mean(slip, others), slip)
end
-- does a thing have that, and does it fit?
local function part_there(P, n, scope, here, thing, op, op_at)
  local p, line, settings, v = n.p, n.line, P.app.settings, n.p[op_at - 1].v
  if thing and not thing.vars[v] and not settings[v] then not_there(P, n, here, thing, op, op_at) end
  if not thing and op ~= "=" and not settings[v] then                -- it changes a value that has to be there already
    local all = {}
    for _, k in pairs(P.kinds) do for x in pairs(k.vars) do all[x] = true end end
    if not all[v] and parts.list[v] ~= "item" and not P.main.vars[v] and not P.from_outside[v] then
      local slip, others = near(v, all, settings)
      oops(line, ("Nothing here has a `%s`.%s"):format(v, mean(slip, others)), slip) end
  end
  if thing and settings[v]
    and (op == "=" or plain(p, op_at + 1, #p) == "text" and no_text(P, v)) then
    every_line.several(P, n, scope, here, op_at - 1); misfit(P, n, v, op_at, here) end
end
-- Each key and the new value are worked out first and once: they may take time (`ask`), and what they change meanwhile
-- counts. What is `nothing` becomes something that keeps values by name, and that has to be put where the nothing was:
-- `box."a"."b" = 1`.
-- head: the pieces before the last dot, key: what comes after it
local function put_in(P, n, scope, here, out, op, head, key, v)
  local line, keys, are_names, from = n.line, { key }, { "false" }, head
  while #from > 1 do                                                 -- from the last key to the first
    local dot = last_dot(from, #from)
    if dot <= 1 or not from[dot + 1] then break end                  -- a value in brackets
    table.insert(keys, 1, key_of(P, from, dot + 1, #from, line, scope, here, out))
    table.insert(are_names, 1, tostring(from[dot + 1].t == "name"))
    from = some(from, 1, dot - 1)
  end
  local a = #from == 1 and from[1].v
  local root = a and kin(P, a, scope, here) or read(P, from, line, scope, here, out)
  local back, who, _, at_first = "", nil, nil, nil
  if a and from[1].t == "name" then who, _, at_first = meaning.owner(P, a, scope, here) end
  -- what an app has for every thing, and not a thing or a word of that name
  if at_first and not P.kinds[a] and not meaning.word_of(P, scope, a) then at_first = false end
  local node = a and meaning.family(P, a, scope, here) or P.trees[line][from[1]]
  local called = to_lua.called(node)                                 -- for a part of it that is nothing
  if who and not at_first then back = place(a, who) .. " = " end
  emit(out, line, ("do local keys, new = { %s }, %s %sT.put_in(%s, keys, { %s }, %q, new%s) end")
    :format(table.concat(keys, ", "), v, back, root, table.concat(are_names, ", "), op,
      called and (", %q"):format(called) or ""))
end
local function assign_part(P, n, scope, here, out, op, op_at, v)     -- `player.lives -= 1`, `bag.2 = "key"`
  local p, line = n.p, n.line
  local dot = last_dot(p, op_at - 1)
  local key, head = can_change(P, n, scope, here, dot, op_at), some(p, 1, dot - 1)
  local base = dot == 2 and kin(P, p[1].v, scope, here) or read(P, head, line, scope, here, out)
  if is(key, "(") then if dot + 2 > op_at - 2 then oops(line, "There is nothing between these brackets.") end
  elseif op_at ~= dot + 2 then oops(line, ("Tell can't tell what `%s` belongs to here."):format(p[dot + 2].v)) end
  local k = key_of(P, p, dot + 1, op_at - 1, line, scope, here, out)
  local thing, is_name = meaning.thing_before(P, p, dot, scope, here), key.t == "name"
  if is_name then part_there(P, n, scope, here, thing, op, op_at) end
  change(P, out, thing, is_name and key.v or nil, here, n, op, nil, nil, key)
  op = op:sub(1, 1)
  -- `prices."apple" = 5`, also when `prices` is still nothing
  if is(key, "(") or key.t == "text" or key.t == "number" then return put_in(P, n, scope, here, out, op, head, k, v) end
  local tree = P.trees[line][p[1]]                                   -- before the dot. None for one of its own family
  emit(out, line, ("T.set(%s,%s,%q,%s%s)"):format(base, k, op, v, tree and to_lua.its_name(tree) or ""))
end
local function give(P, n, scope, here, out)                          -- op_at: where the `=` or `+=` stands
  local p, line, op_at = n.p, n.line, sign_at(n.p)
  local a, op = p[1].v, p[op_at].v
  if not p[op_at + 1] then
    if op == "=" then oops(line, "Equals what?") end
    oops(line, say("By how much? For example: %s", code(raw(P, line, p, 1, #p) .. " 1"))) end
  if is(p[op_at + 1], "+") and p[op_at + 2] and op == "=" then
    right(line, "To add to a value, write ", rewrite(P, line, { replace(p, op_at, op_at + 1, "+=") })) end
  local v, _, facts = value(P, p, op_at + 1, line, scope, here)
  P.trees[line].left = named(P, here, a, (meaning.owner(P, a, scope, here)), true)
  note(out, facts)
  if op_at > 2 then return assign_part(P, n, scope, here, out, op, op_at, v) end
  if op == "+=" and plain(p, 3, #p) == "number" and not here.vars[a] then
    starts_empty(P, a, scope.vars[a] and scope or P.main) end
  assign_name(P, n, scope, here, out, op, v, facts)
end

return { give = give, changes = changes }
end
