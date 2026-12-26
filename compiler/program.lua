-- What is known about one program: the table `P` that the parts of the compiler fill and ask. Each field stands in
-- `new`. Also the person's lines as they were typed, to put one right, and small questions about a line.
-- Takes the tree and the app. Gives P. After `new` nothing here changes it. `inside` keeps on a text what it found.
return function(need)
local language, reader = need("language"), need("compiler/pieces")
local is = reader.is

-- A scope is the program itself (`main`) or a thing (a kind), with what its lines give and teach:
--   name
--   vars: value -> the first line that gives it
--   sort: value -> its sort, when every line that gives it says so
--   words: taught word -> { taught, value, least, most, line, node, scope, takes_time }
--   taught: the names behind `teach` straight in it
--   used: the values somebody asked for
--   did: its first lines did a word that can change something, see write.lua
-- A kind also has node (its line), outer (the thing it is a part of), root (the outermost one) and shown (what the
-- person calls it).
local function scope(name) return { name = name, words = {}, vars = {}, used = {}, sort = {}, taught = {} } end

local function new(root, app, how, shared)
  how = how or {}
  local P = {
    root = root,               -- the tree, see pieces.lua
    app = app,                 -- what apps bring: the vocabulary, see kit.lua. It is only read
    language = language,       -- Tell's own words, see language.lua
    guess = how.guess or {},   -- lines that are surely wrong, where a better message may be found: line -> yes
    others = how.others,       -- a message that is only told if its line works was thrown, and it didn't: the others
    -- { lines, wrong, right }: lines that were put right, line -> yes. What is wrong with one is kept in `wrong`, by
    -- its line, and the next ones are read. `right` has the others
    tried = how.tried,
    shared = shared,           -- so many lines at the top come from other files, and what they have may stay unused
    maker = nil,               -- the app's word that brings a thing, if it has one
    named = {},                -- the app's words that take one of their own names, in order
    choices = {},              -- the names that a word takes after its first value: `down` in `rounded 2.7 down`
    -- names.lua fills these by a first look at all lines, so order in the file doesn't matter:
    main = scope("Program"),   -- it also has `read`: what is asked where no thing is
    kinds = {},                -- the things by name
    order = {},                -- and from top to bottom: `pairs` goes a different way each time
    from_outside = {},         -- `it.lives = 3` may give a thing a value that no line of its own gives. "off" if only
                               -- lines that are turned off would
    given = {},                -- names that some line may give something, but for `nothing`. [1]: maybe any name
    by_tell = {},              -- and so may the lines under `tell cat`
    -- the lines add to these while they become Lua, for the doubts at the end:
    made = {},                 -- things that wait until a line brings one -> who has that line
    asked = {},                -- words somebody does or tells, on a line that is on
    checked = {},              -- the same, also on lines that are off
    off = false,               -- while a line that is off is read: it uses nothing
    set_at = {},               -- values that begin in a word or a `when`: { name, line, here }
    begun = {},                -- `vars` of such a `here` -> the line that all its lines are under
    changes = {},              -- lines that change a value: see `change` in lines.lua
    remarks = {},              -- what may not be meant, though it can be done: see `remark` in messages.lua
    maybes = {},               -- each `if` that looks only once at values: see `looks_once` there
    -- What was read, as trees (to_lua.lua says which nodes there are), for whoever writes something else than Lua. For
    -- each line: the first piece of a value -> its tree, for all values that stand by themselves on that line. The
    -- piece itself, not its number: some values are read from a part of the line. Behind `left` the name that the line
    -- gives a value, as a node too: its `who` says whose it is
    trees = {},
    -- Where texts stand, for the calls of words of apps. Letters are bytes from 1 in the line as it was typed, inside
    -- the quotes. An empty text ends one before it begins:
    texts = {},                -- the node of a text -> its piece
    -- number of a call -> { line, [which value] = { from, to } }, or {} for a text with { }. Only the texts typed
    -- there. Also { line, off = the name that it gives }: a line that is off, for who uses that name
    places = {},
    typed = {},                -- each such text without { }: { word, line, value (which one), text, from, to }
    -- begins.lua fills it when it is first asked:
    waiting = nil,             -- the things that may have to wait
    unreached = false,         -- are there lines below a loop that never ends? They are marked `never`: see names.lua
  }
  P.main.read = {}
  for w, x in pairs(app.words) do
    if x.makes and (not P.maker or w < P.maker) then P.maker = w end
    if type(x.names) == "table" then P.named[#P.named + 1] = w end
    for c in pairs(x.choices or {}) do P.choices[c] = true end
  end
  table.sort(P.named)
  return P
end

local function takes_text(w) return w.wants ~= nil and w.wants[1] == "text" end      -- a word: does a text come first?

-- Has a word of an app something to do on a line of its own? It gives nothing, or the thing that it brings
local function does(w) return not w.value or w.gives_new or false end

-- ---------------------------------------------------------------- the person's line, to put it right
local function raw(P, line, p, i, j) return P.root.lines[line].text:sub(p[i].from, p[j].to) end

-- edits: { from, to, what comes there }, in places of the line
local function rewrite(P, line, edits)
  local n = P.root.lines[line]
  for i, e in ipairs(edits) do e.i = i end
  table.sort(edits, function(a, b)
    if a[1] ~= b[1] then return a[1] < b[1] end
    if a[2] ~= b[2] then return a[2] < b[2] end
    return a.i < b.i
  end)
  local r, from = {}, n.p[1].from
  for _, e in ipairs(edits) do r[#r + 1] = n.text:sub(from, e[1] - 1) .. e[3]; from = math.max(from, e[2] + 1) end
  r[#r + 1] = n.text:sub(from, n.p[#n.p].to)
  return (table.concat(r):match("^%s*(.-)%s*$"))
end
-- edits for it
-- takes the pieces i to j out, with the space that goes with them
local function cut(p, i, j)
  j = j or i
  if p[j + 1] then return { p[i].from, p[j + 1].from - 1, "" } end
  return { i > 1 and p[i - 1].to + 1 or p[i].from, p[j].to, "" }
end
local function instead(p, i, j, s)                                   -- puts s there, with a space on both sides
  local before, after = p[i].gap and "" or " ", (p[j].tight and p[j + 1]) and " " or ""
  return { p[i].from, p[j].to, before .. s .. after }
end
local function replace(p, i, j, s) return { p[i].from, p[j].to, s } end      -- puts s there, just so
local function before(p, i, s) return { p[i].from, p[i].from - 1, s } end
local function after(p, i, s) return { p[i].to + 1, p[i].to, s } end

-- ---------------------------------------------------------------- small questions about a line
local function first(n, i) return n.p[i or 1] and n.p[i or 1].v end
local function some(p, i, j) local r = {} for k = i, j do r[#r + 1] = p[k] end return r end      -- the pieces i to j
local function name_at(p, i, v) return p[i] ~= nil and p[i].t == "name" and (v == nil or p[i].v == v) end
local NONE = {}
local function word_at(p, i)                                         -- what language.lua says of the word there
  return name_at(p, i) and language[p[i].v] or NONE
end
local function is_rule(n) return word_at(n.p, 1).line == "rule" end
local function same_run(n) return word_at(n.p, 1).line == "run" end
local function opens(n) return word_at(n.p, 1).opens end
local function last_line(n) return #n.kids > 0 and last_line(n.kids[#n.kids]) or n.line end
-- where the `=` or `+=` of `score = 5`, `player.lives -= 1` stands
local function sign_at(p)
  if not name_at(p, 1) then return nil end
  for i = 2, #p do if p[i].t == "op" and (p[i].v == "=" or p[i].v:find("^[-+*/^]=$")) then
    if i > 2 and not is(p[2], ".") then return nil end
    return i
  end end
end
-- the `c` of `each coin c`, if the line gives the item a name
local function item_name(p)
  local i = #p
  return i > 2 and p[i].t == "name" and p[i].gap and (p[i - 1].t ~= "op" or is(p[i - 1], ")")) and p[i].v or nil
end
-- the names a line brings for the lines under it: those behind `teach`, and what an `each` calls its item
local function names_of(n)
  local r, p = {}, n.p
  if first(n) == "teach" then for i = 3, #p do if p[i].t == "name" then r[p[i].v] = true end end
  elseif first(n) == "each" then
    r.it = true
    local name = item_name(p)
    if name then r[name] = true end
  end
  return r
end
-- Lines under `tell cat`, `hatch cat` and `mine = hatch cat` are about another thing: where the name of that stands.
-- words: those of the apps
local function about_at(words, n)
  local w = words[first(n)]
  if first(n) == "tell" or w and w.makes then return 2 end
  w = is(n.p[2], "=") and name_at(n.p, 3) and words[n.p[3].v]
  return w and w.gives_new and not w.opens and 4 or nil
end
-- where the bracket that opens at i or after it closes
local function closing(p, i, a, b)
  local depth = 0
  for j = i, #p do if p[j].t ~= "text" then
    if p[j].v == a then depth = depth + 1 elseif p[j].v == b then depth = depth - 1; if depth == 0 then return j end end
  end end
end
-- Where the one value that begins at i ends: `5`, `-5`, `bag.count` and `(n + 1)` are one, `n / 2` is not.
local function one_value(p, i)
  if is(p[i], "-") then i = i + 1 end
  if is(p[i], "(") then i = closing(p, i, "(", ")") or i end
  while is(p[i + 1], ".") and p[i + 2] and not is(p[i + 2], "(") do i = i + 2 end
  return i
end
local function inside(P, t)                                          -- the pieces between each { } of a text
  if not t.inside then
    t.inside = {}
    local from = 1
    while true do
      local a, b = reader.braces(t.v, from, #t.v)
      if not a then break end
      local text = P.root.lines[t.line].text
      t.inside[#t.inside + 1] = reader.pieces(text, t.line, P.app.units, t.from + a + 1, t.from + b - 1)
      from = b + 1
    end
  end
  return t.inside
end
-- fn(piece, where, the pieces it is one of, is that in a text)
local function each_name(P, p, fn, in_text)
  for i, t in ipairs(p) do
    if t.t == "name" then fn(t, i, p, in_text)
    elseif t.t == "text" then for _, q in ipairs(inside(P, t)) do each_name(P, q, fn, true) end end
  end
end

local function names_in(P, nodes, v)                                 -- does one of these lines use that name?
  local yes = false
  for _, k in ipairs(nodes) do if not k.off then
    each_name(P, k.p, function(t) if t.v == v then yes = true end end)
    yes = yes or names_in(P, k.kids, v)
  end end
  return yes
end
-- Is there a line in these, or under them, that gives `v` a value and is on? but: not that one
local function gives_on(nodes, v, but)
  for _, n in ipairs(nodes) do
    if not n.off and n ~= but
      and (first(n) == v and is(n.p[2], "=") or not names_of(n)[v] and gives_on(n.kids, v, but)) then
      return true end
  end
  return false
end
-- `v` begins in the lines around this one, further down. Are both in a loop, so that it may be there the next time
-- round? body: the line that all the lines are under in which it begins. Each time those begin, it is a new one
local function comes_round(P, line, v, body)
  local n, round = P.root.lines[line], nil
  local up = n.up
  while up.p and up.line ~= body do
    if word_at(up.p, 1).loops then round = up end
    up = up.up
  end
  return round ~= nil and gives_on(round.kids, v, n)
end
-- What can end this loop: "itself", by its test, its list or how often; a "stop" or a "give" in it; or nothing. A
-- mistake can too, if a `try` is around it: T.goes_on knows.
local function ending(n)
  local p, i, j, w = n.p, 2, #n.p, word_at(n.p, 1)
  if w.followed_by and name_at(p, 2, w.followed_by) then w, i = word_at(p, 2), 3 end      -- `repeat while yes`
  while is(p[i], "(") and is(p[j], ")") do i, j = i + 1, j - 1 end
  local for_ever = w.for_ever
  if not for_ever or for_ever == "alone" and p[i]
    or for_ever ~= "alone" and not (i == j and name_at(p, i, for_ever)) then
    return "itself" end
  local stop, give = false, false
  local function look(list, inside)                                  -- inside: in another loop, whose `stop` it is
    for _, k in ipairs(list) do if not k.off then
      local x = word_at(k.p, 1)
      if first(k) == "give" then give = true elseif first(k) == "stop" and not inside then stop = true end
      look(k.kids, inside or x.loops and same_run(k))
    end end
  end
  look(n.kids, false)
  return stop and "stop" or give and "give" or nil
end
local function goes_below(n)                                         -- does the line below it get its turn?
  local by = ending(n)
  return n.off or by == "itself" or by == "stop"
end

return { takes_text = takes_text, does = does,
  word_at = word_at, is_rule = is_rule, same_run = same_run, opens = opens, new = new,
  scope = scope,
  raw = raw, rewrite = rewrite, cut = cut, instead = instead, replace = replace, before = before, after = after,
  first = first, some = some, name_at = name_at, last_line = last_line, sign_at = sign_at,
  item_name = item_name, about_at = about_at, inside = inside,
  each_name = each_name, names_of = names_of, gives_on = gives_on, comes_round = comes_round, names_in = names_in,
  closing = closing, one_value = one_value, ending = ending, goes_below = goes_below }
end
