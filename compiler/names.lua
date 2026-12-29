-- The first look at a whole program: which things, values and words exist, whose part a name is, what sort a value has,
-- and which words can take time. So order in the file doesn't matter to the lines after it.
-- Takes P. Fills P.kinds, P.main, P.order, P.from_outside and P.by_tell, and marks lines: `thing` (it begins a thing),
-- `top`, `part`, `odd`, `never` and `asleep` (it is off, or a line that it stands under). A name that means a part gets
-- its whole name in its piece. Throws what is wrong with the names themselves.
return function(need)
local language, letters, messages = need("language"), need("letters"), need("compiler/messages")
local elsewhere = need("compiler/elsewhere")
local reader, program, meaning = need("compiler/pieces"), need("compiler/program"), need("compiler/meaning")
local near, mean, PART = letters.near, letters.mean, letters.PART
local oops, right, is, plain = messages.oops, messages.right, reader.is, reader.plain
local say, join = messages.say, messages.join
local first, name_at, sign_at, raw, each_name = program.first, program.name_at, program.sign_at, program.raw,
  program.each_name
local word_at, is_rule, same_run = program.word_at, program.is_rule, program.same_run
local ALONE = {}                                                     -- Tell's words that stand alone above their lines
for v, w in pairs(language) do if w.opens and w.alone then ALONE[v] = true end end

-- ---------------------------------------------------------------- values
-- Which names may this line give something, whoever's they are? `v = cat`, `door.v = cat`, `v += me`, and `v.1 = cat`,
-- which makes a list of nothing. But not `v = nothing`, nor `v.size = 5`. `teach` and `each` hand something on too
local function may_give(P, n)
  local p, at, given = n.p, sign_at(n.p), P.given
  if n.asleep then return end
  for v in pairs(program.names_of(n)) do given[v] = true end
  if not at or p[at].v == "=" and #p == at + 1 and name_at(p, at + 1, "nothing") then return end
  for i = 1, at - 1 do
    local t = p[i]
    -- `door.(which) = cat`: that may be any of them
    if is(t, "(") or t.t == "text" and t.v:find("{", 1, true) then given[1] = true end
    local gets = i == at - 1 or is(p[i + 1], ".") and not name_at(p, i + 2)
    if gets and (t.t == "name" or t.t == "text") then given[letters.lower(t.v)] = true end
  end
end
local function from_elsewhere(P)                                     -- values that not the thing's own lines give
  for _, n in pairs(P.root.lines) do
    may_give(P, n)
    for i = 2, #n.p - 2 do
      if is(n.p[i], ".") and n.p[i + 1].t == "name" and is(n.p[i + 2], "=") then
        local v = n.p[i + 1].v
        P.from_outside[v] = not n.asleep or P.from_outside[v] or "off"
      end
    end
    if first(n) == "tell" and not n.asleep then
      local function look(list) for _, k in ipairs(list) do
        if is(k.p[2], "=") and not k.asleep then P.by_tell[first(k)] = true end
        look(k.kids)
      end end
      look(n.kids)
    end
  end
end
local function mark_asleep(nodes, asleep)
  for _, n in ipairs(nodes) do n.asleep = asleep or n.off or false; mark_asleep(n.kids, n.asleep) end
end
-- off: those of lines that are turned off, if nothing else gives them. They are checked too. under: these stand under
-- an `if`; in a thing, a name of the program is meant as that there. Straight in the thing it is told, see `in_both`.
local function gather_vars(P, nodes, scope, off, under)
  local main = P.main
  for _, n in ipairs(nodes) do
    local a = first(n)
    if is(n.p[2], "=") and n.p[1].t == "name" and n.asleep == off and not (off and main.vars[a]) then
      local others = scope ~= main and meaning.owner(P, a, scope) == "program"
      if not (others and (under or P.app.settings[a])) then scope.vars[a] = scope.vars[a] or n.line end
    end
    if same_run(n) then gather_vars(P, n.kids, scope, off, true) end
  end
end
local function all_vars(P, nodes, scope) gather_vars(P, nodes, scope, false); gather_vars(P, nodes, scope, true) end

-- ---------------------------------------------------------------- things
-- as a value or a thing, not as the word a line begins with
local function used_names(P)
  local uses = {}
  for _, n in pairs(P.root.lines) do if not n.asleep then
    each_name(P, n.p, function(t, i, p, in_text)
      if not in_text and (i == 1 and not is(p[2], ".") or i == 2 and first(n) == "teach"
        or i == 3 and first(n) == "tell") then
        return end
      uses[t.v] = true
    end)
  end end
  return uses
end
-- `loop`, `print` or `els` with lines under it proves that it is a thing: it is used, or has a rule or a value of its
-- own. If not, a word of an app is that word. All others are things by the rule, but maybe that wasn't meant: `odd` of
-- the line has the remark, its `text`, and `wrong`, what is said if something about the line is surely wrong. of_app:
-- it is a word of an app, for nothing proves that it is a thing
local function proves_thing(P, n, uses, w, slip, others)
  local a, yes = first(n), uses[first(n)] or false
  for _, k in ipairs(n.part and slip and {} or n.kids) do
    local gives = is(k.p[2], "=") and k.p[1].t == "name" and not P.main.vars[first(k)]
    if not k.off and (is_rule(k) or gives) then yes = true end
  end
  if not yes and w then n.of_app = true end
  if yes or w then return yes end
  local theirs = elsewhere.told(a)
  if theirs then
    -- with an app that puts things there, nobody knows how often
    local once = P.app.puts and "" or ", so its lines run once"
    n.odd = { wrong = theirs, text = ("`%s` is a thing here%s. %s"):format(a, once, elsewhere.word(a).says) }
  else
    n.odd = { wrong = ("There is no `%s`.%s"):format(a, mean(slip, others)), slip = slip,
      text = ("`%s` is a thing here.%s"):format(a, mean(slip, others)) }
  end
  return true
end
-- Something is wrong because that line is a thing. Then it surely wasn't meant as one, if there is a doubt
local function not_meant(n) if n.odd then oops(n.line, n.odd.wrong, n.odd.slip) end end
local function is_thing(P, n, uses)
  local p, a = n.p, first(n)
  local w = P.app.words[a]
  local alone = p[1].t == "name" and (#p == 1 or #p == 2 and p[2].t == "bad" and p[2].v == ":")
  if not (n.top and alone and #n.kids > 0) or P.language[a] or w and (w.opens or w.makes) and (w.least or 0) == 0 then
    return false
  end
  local slip, others, far = near(a, ALONE)
  if elsewhere.told(a) or w or slip and far <= 1 then return proves_thing(P, n, uses, w, slip, others) end
  return true
end
local function taught_in(nodes)
  local r = {}
  for _, n in ipairs(nodes) do if first(n) == "teach" and name_at(n.p, 2) then r[n.p[2].v] = true end end
  return r
end
local function does(P, v, k)                                         -- is that a word taught in k, or around it?
  while k do if k.taught[v] then return true end k = k.outer end
  return P.main.taught[v]
end
-- a thing may have things of its own straight under it: its parts
local function find_things(P, nodes, outer, uses)
  for _, n in ipairs(nodes) do
    local w = word_at(n.p, 1)
    -- one that opens lines, or misses what comes after it, is told as that. The others can only be meant as a name
    if #n.p == 1 and #n.kids > 0 and name_at(n.p, 1) and P.language[first(n)]
      and not (w.opens or w.line and w.wants) then
      oops(n.line, ("`%s` is one of Tell's own words. Pick another name for the thing."):format(first(n))) end
  end
  -- a line that begins with a taught word does it, also with lines under it
  for _, n in ipairs(nodes) do n.top, n.part = not outer or not does(P, first(n), outer), outer ~= nil end
  for _, n in ipairs(nodes) do
    n.thing = is_thing(P, n, uses)
    if n.thing then
      local shown = first(n)
      if n.p[2] or P.kinds[outer and shown .. PART .. outer.name or shown] then not_meant(n) end
      if n.odd then messages.remark(P, n.line, n.p[1].from, n.p[1].to, n.odd.text) end
      if n.p[2] then right(n.line, "No `:` needed: ", raw(P, n.line, n.p, 1, 1)) end
      local a = outer and shown .. PART .. outer.name or shown       -- two things may each have a `top`
      if P.kinds[a] then oops(n.line, ("There are two `%s`. Put their lines together."):format(a)) end
      local k = program.scope(a)
      k.node, k.outer, k.taught, k.shown = n, outer, taught_in(n.kids), shown
      k.root = outer and outer.root or k
      n.p[1].v = a
      P.kinds[a] = k
      P.order[#P.order + 1] = k                                      -- the outer one always comes before its parts
      find_things(P, n.kids, k, uses)
    end
  end
end

-- ---------------------------------------------------------------- whose part is it?
-- Which `top` is meant: its own, or one of the things around it, or the only one. `tube.top` is one name.
-- parts: what the person calls a part -> all that are called so. own: names of values that begin in the lines around
-- this one.
local function may_be_part(P, parts, p, i, me, own)
  local v = p[i].v
  return p[i].t == "name" and not is(p[i - 1], ".") and not P.kinds[v] and parts[v] and not P.language[v]
    and not (i == 1 and sign_at(p) == 2) and not own[v] and not (me and me.vars[v]) and not does(P, v, me)
    and not (i == 3 and name_at(p, 1, "tell"))
end
-- its whole name, or the same if it is a value at the left edge
local function part_name(P, all, v, me, line)
  local up, found = me, nil
  while up and not found do
    if up.shown == v then found = up end
    for _, k in ipairs(all) do if k.outer == up and not found then found = k end end
    up = up.outer
  end
  if found then return found.name elseif P.main.vars[v] then return v end
  if #all > 1 then
    local r = {}
    for j, k in ipairs(all) do r[j] = ("`%s.%s`"):format(k.outer.shown, k.shown) end
    oops(line, ("There are %d things called `%s`. Say whose: %s"):format(#r, v, table.concat(r, " or ")))
  end
  return all[1].name
end
local function whose(P, parts, p, me, line, own, from)
  local i = from
  while p[i] do
    local t = p[i]
    if t.t == "text" then for _, q in ipairs(program.inside(P, t)) do whose(P, parts, q, me, line, own, 1) end
    elseif may_be_part(P, parts, p, i, me, own) then t.v = part_name(P, parts[t.v], t.v, me, line) end
    while t.t == "name" and P.kinds[t.v] and is(p[i + 1], ".") and name_at(p, i + 2)
      and P.kinds[p[i + 2].v .. PART .. t.v] do
      t.v, t.to, t.tight = p[i + 2].v .. PART .. t.v, p[i + 2].to, p[i + 2].tight
      table.remove(p, i + 1); table.remove(p, i + 1)
    end
    i = i + 1
  end
end
local function look_whose(P, parts, nodes, me, own)
  for _, n in ipairs(nodes) do
    local a, p, inner = first(n), n.p, own
    if n.thing then look_whose(P, parts, n.kids, P.kinds[p[1].v], {})
    else
      local new = program.names_of(n)
      local body = { vars = {} }
      -- `when …` and `teach …` have values of their own
      if #n.kids > 0 and not same_run(n) then all_vars(P, n.kids, body) end
      for v in pairs(body.vars) do new[v] = true end
      if next(new) then inner = setmetatable(new, { __index = own }) end
      whose(P, parts, p, me, n.line, a == "each" and inner or own, a == "teach" and #p + 1 or 1)
      look_whose(P, parts, n.kids, me, inner)
    end
  end
end

-- ---------------------------------------------------------------- one name, one owner
-- A name belongs to the program or to things, never to both (the owner, 2026-12-24). What every thing has (`x`,
-- `color`) is always the thing's. The one highest up is told.
local function in_both(P)
  local lines, both = P.root.lines, nil
  for _, k in ipairs(P.order) do for v, line in pairs(k.vars) do
    local other = P.main.vars[v]
    if other and not P.app.settings[v] and not lines[line].asleep and not lines[other].asleep
      and (not both or math.max(line, other) < math.max(both.line, both.other)) then
      both = { k = k, v = v, line = line, other = other } end
  end end
  if not both then return end
  not_meant(both.k.node)
  local v, line, other, p = both.v, both.line, both.other, lines[both.line].p
  if other > line then
    oops(other, say("`%s` has a `%s` already, on %s. Pick another name for this one.", both.k.shown, v,
      { line = line })) end
  local lead = say("The program has a `%s` already, on %s. ", v, { line = other })
  -- `best = best + 1`: it surely means that one
  local sign, simple = p[4] and p[4].t == "op" and p[4].v, name_at(p, 3, v) and #p > 4
  for i = 5, #p do
    if p[i].t == "op" and not ("*/^.()"):find(p[i].v, 1, true) or p[i].t == "name" and P.language[p[i].v] then
      simple = false end
  end
  if simple and (sign == "+" or sign == "-" or #p == 5 and (sign == "*" or sign == "/")) then
    right(line, join(lead, "To change it, write "),
      ("%s %s= %s"):format(raw(P, line, p, 1, 1), sign, raw(P, line, p, 5, #p))) end
  oops(line, join(lead, ("Pick another name for the one of `%s`."):format(both.k.shown)))
end

-- ---------------------------------------------------------------- words, sorts and time
local function gives(n)
  for _, k in ipairs(n.kids) do if first(k) == "give" and k.p[2] or gives(k) then return true end end
end
local function gather_words(P, nodes, scope)
  for _, n in ipairs(nodes) do if first(n) == "teach" and n.p[2] then
    local w = n.p[2].v
    if P.language[w] then
      oops(n.line, ("`%s` is one of Tell's own words. Pick another name for the word."):format(w)) end
    if P.kinds[w] then
      not_meant(P.kinds[w].node)
      oops(n.line, ("`%s` is a thing already. Pick another name for the word."):format(w))
    end
    if scope.words[w] then oops(n.line, ("`teach %s` is here twice."):format(w)) end
    local takes = #n.p - 2
    scope.words[w] = { taught = true, value = gives(n), least = takes, most = takes, line = n.line, node = n,
      scope = scope }
  end end
end
-- unsure: `x.lives = …`, and nobody knows whose. all: any may be it
local function gather_sorts(P, nodes, scope, unsure)
  local kinds = P.kinds
  for _, n in ipairs(nodes) do
    local p, i = n.p, sign_at(n.p)
    if i and p[i].v == "=" then
      local sort = plain(p, i + 1, #p)
      if sort == "yesno" or sort == "nothing" then sort = nil end
      local who, v = nil, p[i - 1].v
      if i == 2 then
        who = select(2, meaning.owner(P, v, scope))
      elseif is(p[i - 1], ")") then unsure.all = true
      elseif i == 4 and meaning.thing_before(P, p, 2, scope) then who = meaning.thing_before(P, p, 2, scope)
      elseif not sort then unsure.names[v] = true end
      if who then
        local was = who.sort[v]
        if was == false or not sort then
          who.sort[v] = false
        else
          who.sort[v] = (was == nil or was == sort) and sort or "mixed"
        end
      end
    end
    local other = n.p[program.about_at(P.app.words, n) or 0]
    gather_sorts(P, n.kids, other and kinds[other.v] or scope, unsure)
  end
end
local function all_sorts(P)
  local unsure = { names = {}, all = false }
  gather_sorts(P, P.root.kids, P.main, unsure)
  for _, k in ipairs(P.order) do gather_sorts(P, k.node.kids, k, unsure) end
  local function only_sure(scope)
    if unsure.all then scope.sort = {} else for v in pairs(unsure.names) do scope.sort[v] = nil end end
  end
  -- with an app that puts things there, or gives what was reached before, a value may be another than that of the lines
  -- (card.lua)
  if P.app.saves then P.main.sort = {} else only_sure(P.main) end
  for _, k in ipairs(P.order) do if P.app.puts or P.app.saves then k.sort = {} else only_sure(k) end end
end

-- What comes after such a line is no longer the start. again, line: only what goes by before that line does the word
-- `again`
local function takes_time(P, n, again, line)
  if n.off or line and n.line > line then return false end
  local a, p, yes, w = first(n), n.p, false, word_at(n.p, 1)
  local around = line and program.last_line(n) >= line               -- a loop's first round begins at once
  if not around and (w.takes_time == "always" or w.takes_time and (not p[2] or name_at(p, 2, w.followed_by))) then
    return true end
  each_name(P, p, function(t, i, _, in_text)
    if a == "tell" and i == 3 and not in_text or t.v == again then return end
    local w, taught = P.app.words[t.v], P.main.words[t.v]
    if taught and taught.takes_time then yes = true end
    for _, k in ipairs(P.order) do
      local own_word = k.words[t.v]
      if own_word then taught = own_word; if own_word.takes_time then yes = true end end
    end
    if w and w.takes_time and not taught then yes = true end
  end)
  for _, k in ipairs(n.kids) do yes = yes or takes_time(P, k, again, line) end
  return yes
end
-- May time go by in the lines under n before that line does the word `again`?
local function time_before(P, n, again, line)
  for _, k in ipairs(n.kids) do if takes_time(P, k, again, line) then return true end end
  return false
end
-- words can use each other: again until nothing changes
local function slow_words(P)
  local more
  local function look(scope)
    for _, w in pairs(scope.words) do if not w.takes_time then
      for _, k in ipairs(w.node.kids) do if takes_time(P, k) then w.takes_time, more = true, true break end end
    end end
  end
  repeat
    more = false
    look(P.main)
    for _, k in ipairs(P.order) do look(k) end
  until not more
end

-- A line below a loop that never ends doesn't get its turn, so it gives nothing: `never`. edge: they stand straight in
-- the program or a thing, where the rules and the things don't wait for the others
local function never_done(P, nodes, edge)
  local ended = false
  for _, n in ipairs(nodes) do
    if not (edge and (is_rule(n) or n.thing)) then
      if ended then n.never, P.unreached = true, true end
      ended = ended or not program.goes_below(n)
    end
    never_done(P, n.kids, n.thing)
  end
end

-- The order matters. Each step says what it needs from the ones before.
local function look(P)
  local kids, main, order = P.root.kids, P.main, P.order
  mark_asleep(kids, false)
  from_elsewhere(P)
  local uses = used_names(P)                                         -- before a part gets its whole name
  all_vars(P, kids, main)                                            -- a thing's lines ask what the program has
  main.taught = taught_in(kids)
  find_things(P, kids, nil, uses)                                    -- a taught word or a value isn't a thing
  local parts = {}
  for _, k in ipairs(order) do
    if k.outer then parts[k.shown] = parts[k.shown] or {}; table.insert(parts[k.shown], k) end
  end
  for _, k in ipairs(order) do all_vars(P, k.node.kids, k) end
  if next(parts) then look_whose(P, parts, kids, nil, {}) end        -- a value's name isn't a part's
  in_both(P)
  gather_words(P, kids, main)                                        -- a thing's name can't be a word's
  for _, k in ipairs(order) do gather_words(P, k.node.kids, k) end
  all_sorts(P)                                                       -- needs all things and values
  slow_words(P)                                                      -- needs all words
  never_done(P, kids, true)                                          -- needs to know which lines are things
end

return { look = look, takes_time = takes_time, time_before = time_before, not_meant = not_meant }
end
