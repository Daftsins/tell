-- What stands at the caret, while somebody types: which names are there, and what is wanted. For suggest.lua, which
-- makes the list of it. The line with the caret is hardly ever right, and others may be wrong too, so nothing here
-- throws what is wrong with a program.
-- Three steps. All around the caret comes from the first look (names.lua), with a name nobody can type in the place of
-- the word that is being typed. What the lines around bring is `here` (here.lua). And the line itself, up to the caret,
-- is read from left to right by a small reader: compiler/values.lua can't be asked, for it throws at the first thing
-- missing.
-- Takes the program, the line, the text of that line up to the caret, and the vocabulary. Gives nothing where the list
-- stays away: in a text, a note, a number, a line that is off, the middle of a word, and for a name that is new here.
-- Else a table:
--   typed: the letters of the word so far. gap: a space stands before them
--   P, scope, here, line: see program.lua, here.lua. unsure: names in `here` that may hold anything
--   given: name -> the lines that give it a value. brought: names that `teach` and `each` bring. path: the lines it
--   stands under. lines: some stand under it already. again: the name that gets a value here has one already
--   sound: the app is one for sounds. edge: the line is one at the left edge. top: it is there or straight in a thing
--   what: one of these four
--   "line": a line begins. last: the one before it. giving: it gives a value already. dotted: a dot comes next
--   "part": something behind a dot. of: see `before_dot`. giving: the line can only give it a value
--   "word": one for who is told. who: that thing, if it is known
--   "value": slots, what is wanted, any one of them: kinds (a set, nothing: anything), names (a list), word (the
--     word they belong to), strict (what may be anything doesn't fit; by_name: only a name does), bracket (it stands
--     in brackets), empty (`nothing` fits too), tight (no sum: only the
--     next value belongs there), one_test (no other test), turn (the `every` of a sound), only (typed values
--     alone). Where it comes from: take and at (the value of the word, and which one), got (the kinds of those before
--     it), setting, or asks (a word of Tell)
--     no: `not` may come. after_is: right behind an `is`. between: `is`, `and` ... may come. left: the kinds of the
--     value before that. straight: it is the first behind the `=`. also: words of Tell that go here too. test: the
--     line asks a yes or no
return function(need)
local language, letters, wanted = need("language"), need("letters"), need("compiler/wanted")
local reader, program, names = need("compiler/pieces"), need("compiler/program"), need("compiler/names")
local meaning, here_for = need("compiler/meaning"), need("compiler/here")
local with_role, set, is = need("compiler/sound/refused").with_role, letters.set, reader.is
local first, name_at, sign_at, word_at = program.first, program.name_at, program.sign_at, program.word_at
local same_run = program.same_run
local value, slot, known, called, NUMBERS = wanted.value, wanted.slot, wanted.known, wanted.called, wanted.NUMBERS

-- Stands for the word that is typed, and in names that nobody may see. Like PART from Unicode's private use
local HERE = "\238\128\129"

-- ---------------------------------------------------------------- the line up to the caret
-- What stands between the { of a text and the caret, if it is in one
local function in_braces(text, units)
  local p = reader.pieces(text .. '}"', 1, units)
  local t, from = p[#p], 1
  if not t or t.t ~= "text" then return nil end
  while true do
    local a, b = reader.braces(t.v, from, #t.v)
    if not a then return nil end
    if b == #t.v then return t.v:sub(a + 1, b - 1) end
    from = b + 1
  end
end
-- The pieces before the typed word, its letters, whether a space stands before it, and whether all that is in a text.
-- Or nothing: there is no word here
local function up_to_caret(text, units, in_text)
  local p = reader.pieces(text, 1, units)
  local last = p[#p]
  if last and last.open then
    local inner = in_braces(text, units)
    if inner then return up_to_caret(inner, units, true) end
    return nil
  end
  if text:find("^%s*%-%-", last and last.to + 1 or 1) then return nil end
  if last and last.to == #text and last.t ~= "op" and last.t ~= "text" then
    if last.t ~= "name" then return nil end
    p[#p] = nil
    return p, last.v, last.gap, in_text
  end
  return p, "", text:find("%s$") ~= nil, in_text
end

-- ---------------------------------------------------------------- the lines around it, though some are wrong
local function path_to(root, n)                                      -- the lines that n stands under, the outer first
  local path = {}
  local function find(nodes)
    for _, k in ipairs(nodes) do
      if k == n then return true end
      path[#path + 1] = k
      if find(k.kids) then return true end
      path[#path] = nil
    end
  end
  return find(root.kids) and path or {}
end
local function beside(root, n)                                       -- the lines n is one of, and its place there
  local path = path_to(root, n)
  local nodes = (path[#path] or root).kids
  for i, k in ipairs(nodes) do if k == n then return nodes, i end end
end
local function lone_name(n) return #n.p == 1 and name_at(n.p, 1) and #n.kids > 0 end
local function twin(root, n)                                         -- the thing of that name that is there already
  if not lone_name(n) then return nil end
  for _, k in ipairs((beside(root, n))) do
    if k == n then return nil elseif lone_name(k) and first(k) == first(n) then return k end
  end
end
local function put(n, text, units)
  n.p, n.typed, n.text = reader.pieces(text, n.line, units), n.typed or n.text, text
end
-- A line that gives a value has no lines under it, but for `mine = hatch cat`. Those moved in by mistake belong
-- beside it
local function flat(nodes, app)
  local r = {}
  for _, n in ipairs(nodes) do
    r[#r + 1] = n
    local inner = flat(n.kids, app)
    if sign_at(n.p) and program.about_at(app.words, n) ~= 4 then
      for _, k in ipairs(inner) do r[#r + 1] = k end
      n.kids = {}
    else n.kids = inner end
  end
  return r
end
-- One line that the first look can't take, each way so that all names around it stay:
local MEND = {}
function MEND.corrected(_, n, how, units) put(n, how.fix, units) end      -- the message knows the line put right
function MEND.name_anew(_, n) n.p[2].v = HERE .. n.line end              -- `teach` with a name that is taken
function MEND.join(root, n)                                          -- a second thing of that name: one of both
  local to, nodes, i = twin(root, n).kids, beside(root, n)
  for _, k in ipairs(n.kids) do to[#to + 1] = k end
  table.remove(nodes, i)
  root.lines[n.line], root.gone[n.line] = nil, n
end
function MEND.take_out(root, n, _, units)
  if is(n.p[2], "=") and name_at(n.p, 1) then n.gave = first(n) end  -- that name is there all the same
  root.taken[#root.taken + 1] = n
  if #n.kids > 0 then return put(n, "if yes", units) end
  local nodes, i = beside(root, n)
  table.remove(nodes, i)
  root.lines[n.line], root.gone[n.line] = nil, n
end
function MEND.caret(_, n, _, units) put(n, #n.kids > 0 and "if " .. HERE or HERE, units) end
local function how_to_mend(root, e, line, before)
  local n = root.lines[e.line]
  if not n or before == "take_out" or before == "caret" then return nil end      -- never the same one again
  if e.line == line then return "caret" elseif before then return "take_out"
  elseif e.fix then return "corrected" elseif first(n) == "teach" and name_at(n.p, 2) then return "name_anew"
  elseif twin(root, n) then return "join" end
  return "take_out"
end
-- The first look over all lines. If it throws, that line is mended and it looks again, until all is well: each line
-- gets its turn once, and is taken out if that didn't help
local function outline(source, line, app, shared)
  local mended, how = {}, {}
  while true do
    local root = reader.tree(source, app.units, true)
    root.kids, root.taken, root.gone = flat(root.kids, app), {}, {}
    root.over = #root.lines[line].kids > 0                           -- lines stand under the one with the caret
    for _, m in ipairs(mended) do MEND[m.how](root, root.lines[m.line], m, app.units) end
    local P = program.new(root, app, nil, shared)
    local ok, e = pcall(names.look, P)
    if not ok and type(e) ~= "table" then error(e, 0) end
    how[e and e.line or 0] = not ok and how_to_mend(root, e, line, how[e.line]) or nil
    if ok or not how[e.line] then return P end
    mended[#mended + 1] = { line = e.line, how = how[e.line], fix = e.fix }
  end
end
-- What the lines that were taken out gave stays known, whoever's it was
local function still_there(P)
  for _, n in ipairs(P.root.taken) do if n.gave then
    local scope = P.main
    for _, k in ipairs(P.order) do
      if n.line > k.node.line and n.line <= program.last_line(k.node) then scope = k end end
    scope.vars[n.gave] = scope.vars[n.gave] or n.line
  end end
end

-- ---------------------------------------------------------------- what the lines around bring
-- Names that begin in the lines of a word or a `when`. One further down has no value yet
local function begin_in(P, W, nodes)
  local vars = W.here.vars
  for _, n in ipairs(nodes) do
    local a = first(n)
    if n.line < W.line and name_at(n.p, 1) and is(n.p[2], "=") and not (vars[a] or W.scope.vars[a] or P.main.vars[a]
      or P.app.settings[a] or language[a]) then vars[a] = "set" end
    if same_run(n) then begin_in(P, W, n.kids) end
  end
end
local function finds(P, W, n)                                        -- its test finds one: `it` is that
  local yes = false
  program.each_name(P, n.p, function(t)
    local w = P.app.words[t.v]
    if w and w.finds and not meaning.mine(P, t.v, W.scope, W.here) then yes = true end
  end)
  return yes
end
local function of_try(nodes, n)                                      -- does this `else` belong to a `try`?
  local last
  for _, k in ipairs(nodes) do if k == n then return last ~= nil and first(last) == "try" end last = k end
end
local UNDER = {}
UNDER["if"] = function(P, W, n) return "same", { it = finds(P, W, n) or W.here.it } end
UNDER["else"] = function(P, W, n, nodes)
  if of_try(nodes, n) then return "same", { it = true } end
  return UNDER["if"](P, W, n)
end
UNDER["try"] = function() return "same" end
UNDER["repeat"] = function() return "loop" end
UNDER["each"] = function() return "item" end
UNDER["when"] = function() return "rule", { it = true } end
UNDER["while"] = function(_, W) return W.top and "rule" or "during", { it = true } end
UNDER["every"] = function(_, W) return not W.here.on and "rule" or nil end
UNDER["teach"] = function(_, _, n) return "word", { word = first(n, 2) } end
UNDER["tell"] = function(P, W, n)
  local k = n.p[program.about_at(P.app.words, n) or 2]
  W.scope = k and P.kinds[k.v] or W.scope
  return "about"
end
local function under_word(P, W, n)                                   -- under a word of an app, or `mine = hatch cat`
  local gives = sign_at(n.p) ~= nil
  if gives and program.about_at(P.app.words, n) ~= 4 then return nil end
  local v = first(n, gives and 3 or 1)
  local w = not meaning.mine(P, v, W.scope, W.here) and P.app.words[v]
  if not w then return nil elseif w.opens then return "opened" end
  return UNDER["tell"](P, W, n)
end
-- W: scope and here, for the lines under those of the path
local function around(P, W, path)
  W.scope, W.here, W.top, W.unsure = P.main, here_for("scope", nil, { top = true }), true, {}
  local nodes = P.root.kids
  for _, n in ipairs(path) do
    if n.thing then W.scope, W.here, W.top, W.unsure = P.kinds[first(n)], here_for("scope"), true, {}
    else
      local kind, more = (UNDER[first(n)] or under_word)(P, W, n, nodes)
      if kind then W.here = here_for(kind, W.here, more) end
      W.top = false
      for v in pairs(program.names_of(n)) do if v ~= "it" then W.here.vars[v], W.unsure[v] = "set", n.line end end
      if kind and kind ~= "item" and W.here.body then begin_in(P, W, n.kids) end
    end
    nodes = n.kids
  end
end

-- The lines that give each name a value, but for the one with the caret, whoever's it is, from top to bottom. And the
-- names that `teach` and `each` bring: those may hold anything
local function given(P, line)
  local r, brought = {}, {}
  for i = 1, P.root.count do
    local n = P.root.lines[i]
    if n and i ~= line and name_at(n.p, 1) and is(n.p[2], "=") and n.p[3] then
      r[first(n)] = r[first(n)] or {}
      table.insert(r[first(n)], n)
    end
    for v in pairs(n and program.names_of(n) or {}) do brought[v] = true end
  end
  return r, brought
end

-- ---------------------------------------------------------------- each kind of line
local function whole(kinds, test) return { slots = { { kinds = kinds } }, test = test } end
local function doing(W, w) return { word = w, command = true, count = 0, got = {}, left = wanted.any_order(W, w) } end
local function in_open_bracket(p)
  for i = 1, #p do if is(p[i], "(") and not program.closing(p, i, "(", ")") then return true end end
  return false
end
-- Is what `each` or `tell` is about still being typed? Else gives where the next piece is
local function after_who(p)
  if not p[2] or is(p[#p], ".") or in_open_bracket(p) then return nil end
  return program.one_value(p, 2) + 1
end

local LINE = {}                                                      -- by the word of Tell the line begins with
local function silent() end
LINE["teach"], LINE["use"], LINE["stop"], LINE["try"] = silent, silent, silent, silent
LINE["repeat"] = function(P, W, p)
  local asks = language[first({ p = p })]
  if W.sound and p[2] then return nil end                            -- there it takes only a typed number
  if name_at(p, 2, "while") then return value(P, W, p, 3, whole(nil, true)) end
  W.also = not p[2] and not W.sound and { "while" } or nil
  local frame = whole(set "number")
  frame.slots[1].asks, frame.slots[1].only = asks, W.sound
  return value(P, W, p, 2, frame)
end
LINE["else"] = function(P, W, p)
  if name_at(p, 2, "if") then return value(P, W, p, 3, whole(nil, true)) end
  if p[2] or not W.last or first(W.last) == "try" then return nil end
  W.what, W.slots, W.also = "value", {}, { "if" }
  return W
end
LINE["each"] = function(P, W, p)                                     -- behind it comes a new name
  if after_who(p) then return nil end
  return value(P, W, p, 2, whole(set "thing list named"))
end
LINE["tell"] = function(P, W, p)
  local i = after_who(p)
  if not i then
    local frame = whole(set "thing")
    if W.lines then frame.slots[1] = slot(W, { "new thing" }) end    -- lines under it are about one thing, by its name
    return value(P, W, p, 2, frame)
  elseif W.lines then return nil end
  local k = called(P, W.scope, first({ p = p }, 2))
  W.who = i == 3 and #k == 1 and k[1] or nil
  if not p[i] then W.what = "word"; return W end
  local v = first({ p = p }, i)
  local w = W.who and W.who.words[v] or P.main.words[v] or P.app.words[v]
  for _, x in ipairs(P.order) do w = w or x.words[v] end
  if not w then return nil end
  return value(P, W, p, i + 1, doing(W, w))
end
local TIME = { time = true }
local function by_word(P, W, p, l)                                   -- `wait`, `every`, `give`, `if` ...
  local kinds, word = l.wants == "time" and TIME or nil, W.here.word and P.main.words[W.here.word]
  -- in a sound a word always gives the same kind
  if W.sound and word and first({ p = p }) == "give" then kinds = wanted.taught_kinds(P, W, word) end
  local frame = whole(kinds, l.wants == "test")
  if W.sound and first({ p = p }) == "every" then frame.slots[1].turn = true
  elseif l.asks then frame.slots[1].asks = l end
  return value(P, W, p, 2, frame)
end
-- In a sound a name keeps the kind that another line gives it. A name in the lines of a word is only that one's
local function same_kind(P, W, v)
  local given = W.given[v]
  local around = W.path[1]
  for _, n in ipairs(given or {}) do
    if not P.main.vars[v] and not (around and n.line > around.line and n.line <= program.last_line(around)) then
      return nil end
  end
  W.again = given ~= nil
  return given and wanted.own_kinds(P, W, v, W.scope) or nil
end
local function gives(P, W, p, i)                                     -- `score = `, `player.color = `
  local v, sign, kinds = p[i - 1].v, p[i].v, nil
  local setting = P.app.settings[v]
  if setting and (i > 2 or wanted.setting_here(W, v)) then
    return value(P, W, p, i + 1, { slots = { slot(W, setting.kinds,
      { empty = setting.maybe, setting = sign == "=" and setting or nil }) } })
  end
  if sign ~= "=" then
    kinds = i == 2 and wanted.meant(P, W, v) or nil
    kinds = known(kinds, "number", "time") and (known(kinds, "time") and NUMBERS.kinds or kinds) or nil
    if sign ~= "+=" and sign ~= "-=" then kinds = NUMBERS.kinds end
    if W.sound then kinds = kinds or set "number" end                -- also what is put into a store
  elseif W.sound and i == 2 then kinds = same_kind(P, W, v) end
  return value(P, W, p, i + 1, whole(kinds))
end
local function in_line(P, W, p)
  local a, i = first({ p = p }), sign_at(p)
  if i then return gives(P, W, p, i) end
  if not name_at(p, 1) then return nil end
  if is(p[2], ".") then
    W.giving = is(p[#p], ".") and not in_open_bracket(p)             -- a line can only give it a value
    if not (W.giving or in_open_bracket(p)) then return nil end
    return value(P, W, p, 1, whole())
  end
  local l = language[a]
  if LINE[a] then return LINE[a](P, W, p) end
  if l then return l.line and by_word(P, W, p, l) or nil end
  local w = W.scope.words[a] or P.main.words[a] or P.app.words[a]
  if not w or not (w.taught or w.by_name or program.does(w)) then return nil end
  return value(P, W, p, 2, doing(W, w))
end

local function begins_at(source, line)                             -- the first letter of that line
  local at = 1
  for _ = 2, line do at = source:find("\n", at, true) + 1 end
  return at
end
-- files: as for `compile`
local function at_caret(source, line, before, app, files)
  if before:find("^%s*%-") then return nil end                       -- a note, or turned off
  local start = begins_at(source, line)
  if source:sub(start, start + #before - 1) ~= before then return nil end      -- a `use` line that was taken out
  local text = line == 1 and before:gsub("^\239\187\191", "") or before
  local p, typed, gap, in_text = up_to_caret(text, app.units)
  local at = start + #before
  local rest = source:match("^[^\r\n]*", at)
  if not p or letters.letters_to(rest, 1, true) > 0 then return nil end
  local P = outline(source:sub(1, at - 1 - #typed) .. HERE .. source:sub(at), line, app, files and files.shared or 0)
  still_there(P)
  local n = P.root.lines[line]
  local path = path_to(P.root, n)
  for _, k in ipairs(path) do if k.off then return nil end end
  local all, brought = given(P, line)
  local W = { typed = typed, gap = gap, P = P, line = line, edge = #path == 0, path = path, lines = P.root.over,
    given = all, brought = brought,
    sound = with_role(app.words, "turn") ~= nil }
  around(P, W, path)
  for _, k in ipairs((beside(P.root, n))) do if k == n then break elseif not k.off then W.last = k end end
  if in_text then return value(P, W, p, 1, whole()) end
  if p[1] then return in_line(P, W, p) end
  W.what, W.dotted = "line", rest:find("^%.") ~= nil
  W.giving = W.dotted or rest:find("^%s*[-+*/^]?=") ~= nil
  return W
end
-- The line of that number as it was typed, without a note behind it
local function typed_line(P, line)
  local n = P.root.lines[line] or P.root.gone[line]
  if not n then return "" end
  local text = n.typed or n.text
  local p = reader.pieces(text, line, P.app.units)
  return text:sub(p[1].from, p[#p].to)
end
return { look = at_caret, typed_line = typed_line, HERE = HERE }
end
