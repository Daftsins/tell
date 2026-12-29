-- With which values a thing begins, for an app that puts copies of it into a program, each with a card of its own
-- (cards.lua), and with what an app gives a thing or the program that was reached before, if one says `saves`. Such
-- a value stands where the typed one would stand: in the first line `name = ...` straight in the lines of the thing,
-- or at the left edge, that gives that name.
-- Takes P. `mark` notes on each such line whose value it gives, `card`, before the lines become Lua. `cards` gives the
-- rows of each scope once they are: { name, line, kind, typed, start, lua }. Those of its parts stand among them, as
-- `bulb.size`.
--   kind: of a setting all it can be, else the one that is sure. typed: the value just as typed, if nothing has to be
--     worked out for it. start: that as plain data, where it is a number, a text or yes and no. lua: that in Lua
-- `words` has how many values each taught word of a scope takes, and `taught` rows of them: { name, takes, line }, with
-- the names of the values in `takes`.
return function(need)
local letters, meaning, program = need("letters"), need("compiler/meaning"), need("compiler/program")
local reader, parts, to_lua = need("compiler/pieces"), need("parts"), need("compiler/to_lua")
local field = need("field")
local is, first = reader.is, program.first

-- With `puts` the left edge has rows too, for whoever wants to read them (since kit 3), and no card
local function has_rows(P) return P.app.puts or P.app.saves end
local function mark(P, nodes, scope)                                 -- nodes: its lines, without rules and things
  if not has_rows(P) then return end
  local seen = {}
  for _, n in ipairs(nodes) do
    local v = n.p[1].t == "name" and is(n.p[2], "=") and not n.off and first(n)
    if v and not seen[v] and select(2, meaning.owner(P, v, scope)) == scope then seen[v], n.card = true, v end
  end
end
-- under a line that is off nothing is there, but it is checked
local function is_off(scope)
  while scope do
    if scope.node and scope.node.off then return true end
    scope = scope.outer
  end
  return false
end

-- ---------------------------------------------------------------- what is a value for that begins with `nothing`?
-- Each use in the thing's own lines asks for kinds or says nothing about it: kind -> "asked", or "too" if it would go
-- as well. No more than that, and nothing about where a value goes from there: what isn't sure isn't told.
local function asks_for(...)
  local r = {}
  for _, kind in ipairs { ... } do r[kind] = "asked" end
  return r
end
local THING, YES_NO, NUMBER, TIME = asks_for("thing"), asks_for("yes or no"), asks_for("number"), asks_for("time")
local TOLD = { ["thing"] = "asked", ["list"] = "too" }               -- `tell v blink`: a list of them may be told too
local COUNTS = asks_for("number", "time")
local LEFT = { ["+"] = asks_for("number", "text", "time", "list"), ["-"] = asks_for("number", "time", "list", "named"),
  ["*"] = COUNTS, ["/"] = COUNTS, ["^"] = NUMBER }
local RIGHT = { ["*"] = COUNTS, ["/"] = COUNTS, ["^"] = NUMBER }     -- behind `+` and `-` it goes by what is before
local HOLDS, BY_NUMBER = asks_for("list", "text", "named"), asks_for("list", "named")
-- What a word or a setting takes. Where any value may stand nothing is asked. `new thing` is the name of one, and
-- `nothing` is no kind that somebody could pick
local ANY = letters.set "any shown live name"
local CALLED = { file = "text", ["taught word"] = "text", nothing = false, ["new thing"] = false }
local function of_kinds(kinds)
  local r = {}
  for _, k in ipairs(kinds or {}) do
    if ANY[k] then return nil end
    if CALLED[k] ~= nil then k = CALLED[k] end
    if k then r[k] = "asked" end
  end
  if r.text and not r.number then r.number = "too" end               -- a number counts as its text
  return next(r) and r or nil
end
-- What stands behind a dot and may belong to something else than a thing: `count` of a list, what a value of an app
-- holds
local function not_only_things(P)
  local r = {}
  local function add(all) for name in pairs(all or {}) do r[name] = true end end
  for _, sort in pairs(parts) do add(sort) end
  for _, v in pairs(P.app.values) do add(v.says and v.says.holds) end
  for _, w in pairs(P.app.words) do add(w.parts) end
  return r
end
local function taken(w, i)                                           -- what the i-th value of that word is asked for
  if not w or w.taught or w.says and w.says.any_order then return nil end
  local t = w.takes and (w.takes[i] or w.takes[#w.takes])
  return t and of_kinds(t.kinds)
end
local function one_word(P, scope, v)                                 -- a word of an app, if nobody taught one like it
  if scope.words[v] or P.main.words[v] then return nil end
  return P.app.words[v]
end

-- look: { P, scope, names, asked, others }. names: the values it is about. asked: value -> what each use asks for.
-- others: see `not_only_things`
local function own_value(look, node)                                 -- the name, if it is one of its own values
  if node.k == "part" and node.a.k == "me" and not node.a.on then return look.names[node.v] and node.v end
  local own = node.k == "name" and (node.who == "thing" or look.scope == look.P.main and node.who == "program")
  return own and look.names[node.v] and node.v
end
local function note(look, node, want)
  local v = want and own_value(look, node)
  if v then look.asked[v] = look.asked[v] or {}; table.insert(look.asked[v], want) end
end
local BOTH = { ["and"] = YES_NO, ["or"] = YES_NO, ["not"] = YES_NO, ["compare"] = COUNTS, ["minus"] = COUNTS }
local function walk(look, node, want)
  if type(node) ~= "table" then return end
  note(look, node, want)
  local k, a, b = node.k, nil, nil
  if k == "bracket" then return walk(look, node.a, want) end
  if k == "part" and not look.others[node.v] then a = THING
  elseif k == "item" then a = BY_NUMBER
  elseif k == "has" then a = HOLDS
  elseif k == "math" then a, b = LEFT[node.v], RIGHT[node.v]
  else a, b = BOTH[k], BOTH[k] end
  walk(look, node.a, a); walk(look, node.b, b)
  for i, x in ipairs(node) do walk(look, x, k == "word" and taken(node.w, i) or nil) end
end
-- `my_lamp.brightness = 9`, `n += 1`, `color = my_color`. ask(i, want): about the value that begins at the i-th piece
local function giving(look, n, trees, ask)
  local P, p, at = look.P, n.p, program.sign_at(n.p)
  local sign = p[at].v:sub(1, 1)
  if at == 2 and sign == "=" then
    local v = first(n)
    ask(3, meaning.keeps_sort(P, v, look.scope) and of_kinds(P.app.settings[v].kinds) or nil)
  elseif at == 2 then note(look, trees.left, LEFT[sign])
  elseif at == 4 and p[3].t == "number" then ask(1, BY_NUMBER)
  elseif at == 4 and p[3].t == "name" and not look.others[p[3].v] then ask(1, THING) end
end
local TEST, TIMED = letters.set "if when while", letters.set "wait every"
local function doing(look, n, trees, ask)                            -- any other line
  local P, p, f = look.P, n.p, first(n)
  local i, from, w = 0, 1, one_word(P, look.scope, f)
  if TEST[f] then ask(2, YES_NO)
  elseif first(n, 2) == "if" or first(n, 2) == "while" then ask(3, YES_NO)      -- `else if`, `repeat while`
  elseif TIMED[f] then ask(2, TIME)
  elseif f == "repeat" then ask(2, NUMBER)
  elseif f == "tell" then
    ask(2, TOLD)
    from = program.one_value(p, 2) + 1
    w = p[from] and one_word(P, look.scope, p[from].v)
    for _, k in ipairs(P.order) do if p[from] and k.words[p[from].v] then w = nil end end
  end
  for j = from + 1, w and #p or 0 do if trees[p[j]] then i = i + 1; ask(j, taken(w, i)) end end
end
local function look_at(look, n)
  if n.off or n.thing then return end
  local P, trees, done = look.P, look.P.trees[n.line] or {}, {}
  local function ask(i, want)
    local tree = n.p[i] and trees[n.p[i]]
    if tree then done[tree] = true; walk(look, tree, want) end
  end
  if program.sign_at(n.p) then giving(look, n, trees, ask) else doing(look, n, trees, ask) end
  for piece, tree in pairs(trees) do if piece ~= "left" and not done[tree] then walk(look, tree) end end
  -- the lines under these are about another thing, and a name there is that one's
  local at = program.about_at(P.app.words, n)
  if at and (first(n) == "tell" or one_word(P, look.scope, n.p[at - 1].v)) then return end
  for _, k in ipairs(n.kids) do look_at(look, k) end
end
local function kind_asked(asks)                                      -- the one that all take, and that one asks for
  local all, found
  for _, want in ipairs(asks or {}) do
    local both = {}
    for k, how in pairs(want) do
      local was = not all and "too" or all[k]
      if was then both[k] = (how == "asked" or was == "asked") and "asked" or "too" end
    end
    all = both
  end
  for k, how in pairs(all or {}) do if how == "asked" then if found then return nil end found = k end end
  return found
end

-- ---------------------------------------------------------------- what is typed
local SURE = { ["yes or no"] = "yes or no", ["thing"] = "thing", ["me"] = "thing" }
for _, test in ipairs { "compare", "same", "has", "not", "and", "or" } do SURE[test] = "yes or no" end
local FIXED = { ["everyone"] = "thing" }
local function read(P, node)                                         -- its kind if that is sure. Is all of it typed?
  local k = node.k
  if k == "bracket" then return read(P, node.a)
  elseif k == "number" then return node.unit and node.unit ~= "%" and "time" or "number", true
  elseif k == "minus" then
    local kind, typed = read(P, node.a)
    return COUNTS[kind or ""] and kind or nil, typed
  elseif k == "value" then return P.app.values[node.v].sort, true
  elseif k == "fixed" then return FIXED[node.v], true
  elseif k == "text" then return "text", #node == 1
  elseif k == "list" then
    local typed = true
    for _, x in ipairs(node) do typed = typed and select(2, read(P, x)) end
    return "list", typed
  end
  return SURE[k], k == "yes or no"
end
local function plain_data(node)                                      -- nothing for a time, a color or a list
  local k = node.k
  if k == "bracket" then return plain_data(node.a)
  elseif k == "minus" then local n = plain_data(node.a); return n and -n
  elseif k == "number" and (not node.unit or node.unit == "%") then
    return tonumber(node.v) / (node.unit and 100 or 1)
  elseif k == "text" then return node[1]
  elseif k == "yes or no" then return node.v == "yes" end
end

-- ---------------------------------------------------------------- the rows
local function own_rows(P, b, others)
  local look, r = { P = P, scope = b.scope, names = {}, asked = {}, others = others }, {}
  for _, n in ipairs(b.nodes) do if n.card then look.names[n.card] = true end end
  for _, n in ipairs(b.nodes) do look_at(look, n) end
  for _, n in ipairs(b.nodes) do if n.card then
    local tree, setting = P.trees[n.line][n.p[3]], P.app.settings[n.card]
    local kind, typed = read(P, tree)
    if tree.k == "fixed" and tree.v == "nothing" then kind = kind_asked(look.asked[n.card]) end
    -- at the left edge the name of a setting is a value of the person's own, but for one that is `whole`
    if setting and (setting.whole or b.scope ~= P.main) then kind = table.concat(setting.kinds, " ") end
    local row = { name = n.card, line = n.line, kind = kind }
    if typed then
      row.typed, row.start, row.lua = program.raw(P, n.line, n.p, 3, #n.p), plain_data(tree), to_lua.lua(tree)
    end
    r[#r + 1] = row
  end end
  return r
end
-- blocks: those of begins.lua. Gives scope -> its rows in the order of the lines, if it has any
local function cards(P, blocks)
  if not has_rows(P) then return {} end
  local r, others = {}, not_only_things(P)
  for _, b in ipairs(blocks) do r[b.scope] = is_off(b.scope) and {} or own_rows(P, b, others) end
  for i = #P.order, 1, -1 do                                         -- a part comes behind its outer one
    local part = P.order[i]
    for _, row in ipairs(part.outer and r[part] or {}) do
      local as = {}
      for k, v in pairs(row) do as[k] = v end
      as.name = part.shown .. "." .. row.name
      table.insert(r[part.outer], as)
    end
  end
  for _, rows in pairs(r) do table.sort(rows, function(a, b) return a.line < b.line end) end
  return r
end
local function words(scope)                                          -- word -> how many values it takes
  local r = {}
  for v, w in pairs(scope.words) do if not w.node.off then r[v] = w.most end end
  return r
end
local function taught(scope)                                         -- the same as rows, in the order of the lines
  local r = {}
  for v, w in pairs(scope.words) do if not w.node.off then
    local row = { name = v, line = w.line, takes = {} }
    for i = 3, #w.node.p do row.takes[i - 2] = w.node.p[i].v end
    r[#r + 1] = row
  end end
  table.sort(r, function(a, b) return a.line < b.line end)
  return r
end
-- The rows of a scope for whoever has no program running, as plain data: so a limit only if it is a number
local function shown(P, b)
  local r = {}
  for i, x in ipairs(b.card) do
    local more, row = field.of(x, P.app, b.scope == P.main), {}
    for _, k in ipairs { "from", "above", "to" } do row[k] = type(more[k]) == "number" and more[k] or nil end
    for _, k in ipairs { "name", "kind", "start", "typed", "line" } do row[k] = x[k] end
    row.choices = more.choices
    r[i] = row
  end
  return r
end
return { mark = mark, cards = cards, shown = shown, words = words, taught = taught, is_off = is_off }
end
