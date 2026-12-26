-- The look over all lines before a sound is made of them: is this program a sound, and is there anything in it that no
-- sound can have, wherever it stands? Lines that are off and words nobody does are looked at too.
-- Takes P when all lines are read (P.trees). Gives the lines `every` with a word of the role `turn`, from top to
-- bottom, or nothing if the program is no sound. Throws what is refused (refused.lua), the one highest up.
return function(need)
local reader, program, refused = need("compiler/pieces"), need("compiler/program"), need("compiler/sound/refused")
local roles, language = need("roles"), need("language")
local refuse, first, name_at, sign_at = refused.refuse, program.first, program.name_at, program.sign_at
local is, raw, names = reader.is, program.raw, need("compiler/names")

-- Tell's own words that no sound may have
local NEVER = need("letters").set "wait when while each try tell has me nothing everyone"
local ONLY = {}                                                      -- the roles that are nothing outside of a sound
for _, r in ipairs(roles.word) do ONLY[r[1]] = r.only end

local function bare(node)                                            -- without the brackets around it
  while node and node.k == "bracket" do node = node.a end
  return node
end
-- fn(tree) for each value that stands by itself on this line, from left to right
local function each_tree(P, n, fn)
  local trees = P.trees[n.line]
  if not trees then return end
  for _, t in ipairs(n.p) do if trees[t] then fn(trees[t]) end end
end
local function is_turn(P, n)
  local node = first(n) == "every" and P.trees[n.line] and bare(P.trees[n.line][n.p[2]])
  return node and node.k == "word" and not node.w.taught and node.w.sound == "turn"
end
local function role_of(node) return node.k == "word" and not node.w.taught and node.w.sound or nil end

-- ---------------------------------------------------------------- values
local function possible(P)                                           -- all words of the app that a sound may have
  local r = {}
  for v, w in pairs(P.app.words) do if w.sound then r[#r + 1] = "`" .. v .. "`" end end
  table.sort(r)
  return table.concat(r, ", ")
end
local function no_word(P, line, v)                                   -- a word of the app, or a value of it
  local w = P.app.words[v]
  if w and w.takes_time and w.value then refuse(P, line, "person", { name = v }) end
  refuse(P, line, "word", { name = v, possible = possible(P) })
end
local LISTS = { ["least"] = true, ["most"] = true }
local EDGE = need("letters").set "every teach use"                   -- what may begin a line at the left edge
local LEFT_EDGE = { ["control"] = true, ["store"] = true }
local NODE = {
  ["text"] = function(P, line) refuse(P, line, "text") end,
  ["list"] = function(P, line) refuse(P, line, "list") end,
  ["part"] = function(P, line, n) refuse(P, line, "part", { name = n.v }) end,
  ["item"] = function(P, line, n) refuse(P, line, "part", { name = n.v }) end,
  ["at"] = function(P, line) refuse(P, line, "part", { name = "(...)" }) end,
  ["thing"] = function(P, line, n) refuse(P, line, "thing", { name = n.v }) end,
  ["value"] = function(P, line, n) no_word(P, line, n.v) end,
  ["fixed"] = function(P, line, n)
    refuse(P, line, n.v == "nothing" and "nothing" or "thing", { name = n.v }) end,
  ["name"] = function(P, line, n)
    local setting = n.who == "program" and not P.main.vars[n.v] and P.app.settings[n.v]
    if (setting or n.who == "opened") and not (setting and setting.sound) then no_word(P, line, n.v) end
  end,
  ["number"] = function(P, line, n)
    if n.unit and n.unit ~= "%" and not reader.OWN[n.unit] then refuse(P, line, "unit", { typed = n.v .. n.unit }) end
  end,
  ["word"] = function(P, line, n)
    if n.w.taught then return end
    if not n.w.sound then no_word(P, line, n.v) end
    if LEFT_EDGE[n.w.sound] then refuse(P, line, "where", { word = n.v, example = refused.example(n.w) }) end
  end,
}
-- fn(node) for each of a tree, the outer one first. From a list among others: `1 + 1 + 1 ...` may go on for thousands.
-- The list that `biggest (x, 1)` gets isn't one of them: only its items are
local function each_node(tree, fn)
  local left = { tree }
  while #left > 0 do
    local n = table.remove(left)
    fn(n)
    local inner = {}
    for _, x in ipairs { n.a or false, n.b or false } do if x then inner[#inner + 1] = x end end
    for _, x in ipairs(n) do
      local list = LISTS[role_of(n) or ""] and bare(x)
      if list and list.k == "list" then for _, y in ipairs(list) do inner[#inner + 1] = y end
      elseif type(x) == "table" then inner[#inner + 1] = x end
    end
    for i = #inner, 1, -1 do left[#left + 1] = inner[i] end
  end
end
local function values(P, line, tree)
  each_node(tree, function(n) if NODE[n.k] then NODE[n.k](P, line, n) end end)
end

-- ---------------------------------------------------------------- lines
local LINE = {}                                                      -- by the word of Tell they begin with
for w in pairs(NEVER) do
  local how = language[w]
  if how.line then LINE[w] = function(P, n) refuse(P, n.line, w) end
  elseif type(how.value) ~= "table" then NODE[w] = function(P, line) refuse(P, line, w) end end      -- `has`, `me`
end
LINE["every"] = function(P, n)
  if not is_turn(P, n) then refuse(P, n.line, "every", { typed = raw(P, n.line, n.p, 1, #n.p) }) end
end
LINE["repeat"] = function(P, n)
  if name_at(n.p, 2, "while") then refuse(P, n.line, "repeat while") end
  local often = n.p[2] and bare(P.trees[n.line][n.p[2]])
  if not often or often.k ~= "number" or often.unit then refuse(P, n.line, "how often") end
end
local lines
local function one_line(P, n, edge)
  local a, line, sign = first(n), n.line, sign_at(n.p)
  if n.thing then names.not_meant(n) end
  if n.thing then refuse(P, line, "thing", { name = a }) end
  local gives = sign ~= nil
  if not gives and LINE[a] then LINE[a](P, n) end
  if sign and sign > 2 then refuse(P, line, "part", { name = n.p[sign - 1].v }) end
  local w = not gives and not P.language[a] and not P.main.words[a] and P.app.words[a]
  if w then no_word(P, line, a) end
  if edge and not (gives and is(n.p[sign], "=") or EDGE[a]) then
    refuse(P, line, "left edge") end
  each_tree(P, n, function(tree)
    if edge and gives and LEFT_EDGE[role_of(tree) or ""] then        -- `gap = knob 300ms 1ms 1s`
      for _, x in ipairs(tree) do values(P, line, x) end
    else values(P, line, tree) end
  end)
  lines(P, n.kids, false)
end
function lines(P, nodes, edge) for _, n in ipairs(nodes) do one_line(P, n, edge) end end

-- a word that does itself, also through another one
local function itself(P)
  local does = {}                                                    -- word -> { the words in it, each with its line }
  local function look(nodes, into)
    for _, n in ipairs(nodes) do
      local a = first(n)
      if P.main.words[a] and not sign_at(n.p) then into[#into + 1] = { a, n.line } end
      each_tree(P, n, function(tree) each_node(tree, function(x)
        if x.k == "word" and x.w.taught then into[#into + 1] = { x.v, n.line } end end) end)
      look(n.kids, into)
    end
  end
  for v, w in pairs(P.main.words) do does[v] = {}; look(w.node.kids, does[v]) end
  local function leads(from, to, seen)
    for _, x in ipairs(does[from]) do
      if x[1] == to then return true end
      if not seen[x[1]] then seen[x[1]] = true; if leads(x[1], to, seen) then return true end end
    end
  end
  local worst
  for v, list in pairs(does) do for _, x in ipairs(list) do
    if (x[1] == v or leads(x[1], v, {})) and (not worst or x[2] < worst.line) then worst = { line = x[2], name = v } end
  end end
  if worst then refuse(P, worst.line, "itself", worst) end
end

-- ---------------------------------------------------------------- a program that is no sound
local function needs_sound(P)                                        -- a word that is nothing without one
  for i = 1, P.root.count do
    local n = P.root.lines[i]
    if n then program.each_name(P, n.p, function(t, k, p)
      local v = t.v
      if is(p[k - 1], ".") or P.main.vars[v] or P.main.words[v] or P.kinds[v] then return end
      local w, setting = P.app.words[v], P.app.settings[v]
      if w and ONLY[w.sound or ""] or setting and setting.sound then refuse(P, i, "no sound", { name = v }) end
    end) end
  end
end
local function look(P)
  if not refused.with_role(P.app.words, "turn") then return nil end   -- an app without sounds
  local all = {}
  for _, n in ipairs(P.root.kids) do
    if is_turn(P, n) then all[#all + 1] = n end
  end
  if #all == 0 then return needs_sound(P) end
  lines(P, P.root.kids, true)
  itself(P)
  local on
  for _, n in ipairs(all) do if not n.off then
    if on then refuse(P, n.line, "second", { line = on.line }) end
    on = n
  end end
  return all
end
return { look = look, NEVER = NEVER, LEFT_EDGE = LEFT_EDGE, EDGE = EDGE, LISTS = LISTS,
  bare = bare, each_tree = each_tree, each_node = each_node, role_of = role_of }
end
