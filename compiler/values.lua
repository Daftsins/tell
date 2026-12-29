-- Values and tests to trees, and with to_lua.lua to Lua. Which nodes there are stands there.
-- Takes P, the pieces p and where to begin, the line's number, its scope and `here` (see here.lua).
-- Gives the Lua, its sort if that is sure (only a `yesno` can be a test), and facts about it:
--   live: its answer changes by itself. calls: the runtime works something out for it, so that may take time
--   plain: a number, `yes` or `no`, just as typed. did: a taught word is done in it. words: the app's words in it
--   brings: a word in it that brings a thing, with that
--   host: it asks a value of a thing that the host may change at any time (`outside` of a setting in kit.lua)
-- Notes which values were asked, in `used` of a scope, main.read and here.used. Keeps each tree in P.trees, and in
-- P.places where the texts stand that a word of an app gets.
return function(need)
local letters, messages, meaning = need("letters"), need("compiler/messages"), need("compiler/meaning")
local reader, program, advice = need("compiler/pieces"), need("compiler/program"), need("compiler/advice")
local endless = need("compiler/endless")
local parts, to_lua, names = need("parts"), need("compiler/to_lua"), need("compiler/names")
local set, lower, near, mean, character = letters.set, letters.lower, letters.near, letters.mean, letters.character
local PART = letters.PART
local oops, right, is, plain, COMPARE = messages.oops, messages.right, reader.is, reader.plain, reader.COMPARE
local say, code = messages.say, messages.code
local raw, rewrite, cut, before, after = program.raw, program.rewrite, program.cut, program.before, program.after
local replace, name_at, word_at, sign_at = program.replace, program.name_at, program.word_at, program.sign_at
local first = program.first
local mine = meaning.mine

-- `v` begins in the lines around this one, and none above gives it. Refused only if it surely isn't there
local function given_later(P, line, here, v)
  local vars = here.vars
  while rawget(vars, v) == nil do vars = getmetatable(vars).owner.vars end
  return program.comes_round(P, line, v, P.begun[vars])
end
-- a node for a value, see to_lua.lua. who: see meaning.owner. gets: it is only given one here
local function named(P, here, v, who, gets)
  local how, off = here.vars[v], nil
  local maybe = who == "lines" and (how == "maybe" or how == "later" and not gets) or nil
  if maybe and here.off[v] then
    P.places[#P.places + 1] = { line = here.off[v], off = v }
    off = #P.places
  end
  return { k = "name", v = v, who = who, maybe = maybe, off = off }
end

-- a whole value; a list or test; one value without a sign after it. Each gives a node and its sort
local whole, expr, one

-- ---------------------------------------------------------------- what is wrong with a value
local CAN_COMPARE = set "number text time list"
local function no_test(P, line, p, i, j, known_sort)                 -- `if 5`, `if lives`
  local sort = plain(p, i, j)
  if not sort and CAN_COMPARE[known_sort or ""] and i == j then
    oops(line, ("A test is a yes or no, and `%s` is a %s. Compare it with something, like: is, >, <")
      :format(p[i].v, known_sort)) end
  local typed = raw(P, line, p, i, j)
  local this = (sort == "number" or sort == "text" or sort == "time") and say("the %s %s", sort, messages.typed(typed))
    or sort == "nothing" and "nothing" or code(typed)
  oops(line, say("A test is a yes or no, and this is %s. Compare it with something, like: is, >, <", this))
end
local NOT_NEEDED = set "with takes using and"                       -- `teach greet with who`
local function counted(P, line, v, w, n)                             -- does a word get as many values as it wants?
  if w.most and n > w.most then
    local takes = w.most == 0 and "no values" or w.most == 1 and "one value"
      or (w.taught and "" or "up to ") .. w.most .. " values"
    oops(line, ("`%s` takes %s, and this line gives it %d."):format(v, takes, n)
      .. (w.more and " " .. w.more or "")) end
  if n >= (w.least or 0) then return end
  if not w.taught then oops(line, ("`%s` needs a value after it. %s"):format(v, w.example or "")) end
  local t = w.node.p
  local with = ""
  for i = 3, #t do if NOT_NEEDED[t[i].v] then with = (" There `%s` is a value too."):format(t[i].v) end end
  oops(line, say("`%s` needs %s after it, because %s says: %s.%s", v,
    w.least == 1 and "a value" or w.least .. " values", { line = w.line }, code(raw(P, w.line, t, 1, #t)), with))
end
-- does one of these lines give a value of `teach` a new one?
local function changed(n, params)
  if sign_at(n.p) == 2 then for k = 3, #params do if first(n) == params[k].v then return true end end end
  for _, k in ipairs(n.kids) do if changed(k, params) then return true end end
end
-- a test on anything but the names after `teach` and what is typed may come out another way next time
local function by_chance(P, n, params, top)
  if not top and program.same_run(n) then
    for k = 2, #n.p do
      local x, own_name = n.p[k], false
      for m = 3, #params do own_name = own_name or name_at(n.p, k, params[m].v) end
      if is(x, ".") or x.t == "text" and x.v:find("{", 1, true)
        or x.t == "name" and not own_name and (not P.language[x.v] or x.v == "it") then return true end
    end
  end
  for _, k in ipairs(n.kids) do if by_chance(P, k, params) then return true end end
end
-- `teach f n` with `(f n - 1)` in it: that takes 1 from what `f n` gives, and `f n` never ends. from, to: the word, and
-- what comes after its values. If time goes by before, that can be done
local function same_again(s, from, to, v, w, inside)
  local P, p, line = s.P, s.p, s.line
  local t, params = p[to], s.here.word == v and w.node and w.node.p
  if not params or to - from ~= #params - 1 or #params < 3 or inside then return end
  if not (t and t.t == "op" and ("+-*/^"):find(t.v, 1, true)) then return end
  for k = 3, #params do if not name_at(p, from + k - 2, params[k].v) then return end end
  if changed(w.node, params) or by_chance(P, w.node, params, true)
    or endless.may_differ(P, w.node, params, v, s.scope) then return end
  local j, depth = to, 0
  while p[j + 1] do
    local x = p[j + 1]
    if is(x, "(") then depth = depth + 1 elseif is(x, ")") then depth = depth - 1 end
    if depth < 0 or depth == 0 and (is(x, ",") or x.t == "op" and COMPARE[x.v]
      or x.t == "name" and P.language[x.v]) then
      break end
    j = j + 1
  end
  if j == to then return end
  local lead = say("Here `%s` gets only %s. Put brackets around all it should get: ", v,
    code(raw(P, line, p, from + 1, to - 1)))
  local fix = rewrite(P, line, { before(p, to - 1, "("), after(p, j, ")") })
  if not names.time_before(P, w.node, v, line) then right(line, lead, fix) end
  messages.remark(P, line, p[from].from, p[from].to, nil, lead, fix)
end
local function leftover(P, p, i, line, scope, here)                  -- the piece at i belongs to nothing
  meaning.hidden(P, p, i - 1, line, scope, here)
  local n, t, last = P.root.lines[line], p[i], p[i - 1]
  local words = P.app.words
  local w = words[t.v]
  if p == n.p and program.opens(n) and name_at(p, i) and not sign_at(p)
    -- `if x > 3 jump`
    and (scope.words[t.v] or P.main.words[t.v] or w and program.does(w)) then meaning.goes_under(P, n, i, i) end
  if p == n.p and sign_at(p) and name_at(p, i) and is(p[i + 1], "=") and p[i + 2] then
    oops(line, say("One line gives one value. Put %s on a line of its own.", code(raw(P, line, p, i, #p)))) end
  if w and w.value and w.most == 0 and last and last.t == "number" then      -- `5 dt`
    right(line, "To multiply, write `*`: ", rewrite(P, line, { before(p, i, "* ") })) end
  local its = w or last and last.t == "name" and words[last.v]
  local typed = t.t == "text" and '"' .. t.v .. '"' or t.v .. (t.unit or "")
  local more = its and its.most == 0 and its.more and " " .. its.more or ""
  oops(line, ("Tell can't tell what `%s` belongs to here.%s"):format(typed, more))
end

-- ---------------------------------------------------------------- reading on
-- `s` is how far one value was read: P, p, line, scope, here, in_text (it stands in a text); i: the next piece; facts,
-- see above; chain: the tests between `and` and `or`, each { from, to, left, sign, no, chain, word, asks, lacks, add,
-- behind }.
local function reading(P, p, i, line, scope, here, in_text)
  return { P = P, p = p, i = i, line = line, scope = scope, here = here, in_text = in_text, facts = { words = {} } }
end
-- a node for something the runtime works out
local function asks(s, node) s.facts.calls = true; return node end
local function peek(s) return s.p[s.i] end
local function next_is(s, i, v) return name_at(s.p, s.i + i, v) end
-- what stands between two values: a sign, or a word of Tell. Never a text
local function sign(s)
  local t = peek(s)
  return t and (t.t == "op" or t.t == "name" and s.P.language[t.v]) and t.v or nil
end
local function starts_value(s)
  local t = peek(s)
  return t and (t.t ~= "op" or t.v == "(" or (t.v == "-" and t.gap and t.tight))
    and not word_at(s.p, s.i).between
end
local function close(s)                                              -- the bracket that ends what was just read
  local p, line = s.p, s.line
  if not is(peek(s), ")") then
    if peek(s) then leftover(s.P, p, s.i, line, s.scope, s.here) end
    right(line, "This bracket is never closed: ", rewrite(s.P, line, { after(p, #p, ")") }))
  end
  s.i = s.i + 1
end

local function text(s, t)
  local r, from, n, line = { k = "text" }, 1, 0, s.line
  s.P.texts[r] = t
  while true do
    local a, b = reader.braces(t.v, from, #t.v)
    r[#r + 1] = t.v:sub(from, (a or 0) - 1)
    if not a then break end
    n = n + 1
    local q = program.inside(s.P, t)[n]
    for _, x in ipairs(q) do if x.t == "bad" then oops(line, x.why) end end
    if not q[1] then oops(line, "There is nothing between { and } in this text.") end
    r[#r + 1] = asks(s, (whole(s.P, q, 1, line, s.scope, s.here, true, s.facts)))
    from = b + 1
  end
  return r, "text"
end

-- A word `v` gets the values `nodes`. Notes where those stand that are a text typed right there. Gives the number of
-- this call in P.places, or nothing if there is none, or the word is none of an app
local function placed(P, v, w, nodes, line)
  if not w or w.taught then return nil end
  local moved, place = P.root.lines[line].moved, nil
  for i, node in ipairs(nodes) do
    while node.k == "bracket" do node = node.a end
    local t = P.texts[node]
    if t then
      place = place or { line = line }
      place[i] = {}
      if not reader.braces(t.v, 1, #t.v) then
        local from, to = t.from + 1 - moved, t.to - 1 - moved
        place[i] = { from, to }
        P.typed[#P.typed + 1] = { word = v, line = line, value = i, text = t.v, from = from, to = to }
      end
    end
  end
  if not place then return nil end
  P.places[#P.places + 1] = place
  return #P.places
end

-- ---------------------------------------------------------------- a word that gives something, with its values
local function one_name(s, v, w)                                     -- `key space`: one of its own names
  local t = peek(s)
  local key = lower(t.v)
  if type(w.names) == "table" and not w.names[key] and not (w.signs and character(key, 1) == key) then
    local slip, others = near(key, w.names)
    oops(s.line, ("There is no %s called `%s`.%s"):format(v, key, mean(slip, others)), slip) end
  s.i = s.i + 1
  local node = { k = "own name", v = key }
  if t.t == "text" then s.P.texts[node] = t end                      -- `key "a"`
  return node
end
local NO_LIST = set "number text time yesno"
-- `sum 1, 2, 3`: a list among the values of a word stands in brackets. The how many-th value it is, where it begins and
-- its sort
local function list_in_brackets(s, v, w, count, from, sort)
  if not (w.lists and w.lists[count] and NO_LIST[sort or ""] and is(peek(s), ",")) then return end
  s.i = s.i + 1
  expr(s, true)                                                      -- the rest of it
  right(s.line, ("`%s` needs a list. Put brackets around it: "):format(v),
    rewrite(s.P, s.line, { before(s.p, from, "("), after(s.p, s.i - 1, ")") }))
end
-- `clock.hour`, and of a word that takes values `(on_screen player).x`: a part goes behind the brackets around it and
-- all its values. typed: the word before the dot, as the person wrote it
local function all_parts(typed, w)
  local all = {}
  for x in pairs(w.parts) do all[#all + 1] = ("`%s.%s`"):format(typed, x) end
  table.sort(all)
  return table.concat(all, ", "), all[1]
end
local function no_part(line, v, w, k, typed)
  local slip, others = near(k, w.parts)
  local there = " There is " .. all_parts(typed, w) .. "."
  oops(line, ("`%s` has no `%s`.%s"):format(v, k, slip and mean(slip, others) or there), slip)
end
-- Does a dot come right behind the value from `from` up to here, or behind brackets that hold nothing else?
-- `bag.(...)` isn't such a bracket: what comes behind that is about the bag
local function part_follows(s, from)
  local p, i = s.p, s.i
  while is(p[i], ")") and is(p[from - 1], "(") and not is(p[from - 2], ".") do from, i = from - 1, i + 1 end
  return is(p[i], ".")
end
-- `on_screen.x player`: the values stand behind the part
local function part_too_early(s, v, w, from)
  local P, p, line = s.P, s.p, s.line
  local k = p[s.i + 1]
  if (w.least or 0) == 0 or not is(peek(s), ".") or not name_at(p, s.i + 1) then return end
  s.i = s.i + 2
  local values, count = s.i, 0
  while starts_value(s) and count < (w.most or #p) do one(s, true); count = count + 1 end
  if count == 0 then return counted(P, line, v, w, 0) end
  local own = ("(%s %s)"):format(raw(P, line, p, from, from), raw(P, line, p, values, s.i - 1))
  if not w.parts[k.v] then no_part(line, v, w, k.v, own) end
  right(line, ("The values of `%s` go first, and brackets around it all: "):format(v),
    rewrite(P, line, { replace(p, from, s.i - 1, own .. "." .. k.v) }))
end
-- A word that brings a thing: the name at i says which, and that one now waits for a line. by: whose line it is
local function brings(P, p, i, line, w, by)
  local t = p[i]
  if not w.makes or not t then return end
  local thing = t.v
  if t.t == "number" and name_at(p, i + 1) then
    oops(line, ("For %s of them: `repeat %s`, and under it, moved in, `%s %s`.")
      :format(thing, thing, p[i - 1].v, p[i + 1].v)) end
  if not P.kinds[thing] and thing ~= "it" then
    local taught = meaning.taught_not_thing(P, thing)
    if taught then oops(line, taught) end
    local slip, others = near(thing, P.kinds)
    oops(line, ("There is no thing called `%s`.%s"):format(thing, mean(slip, others)), slip) end
  P.made[thing] = P.made[thing] or {}
  P.made[thing][by] = true
end
-- `mine = hatch cat` at the left edge, with a word that gives nothing: lines under it can keep the new one. In a thing
-- they are the new one's, and a name there would be too
local function kept_by_lines(P, p, from, line, w, scope, here)
  local a, thing = p[1].v, p[from + 1]
  if not w.makes or w.opens or from ~= 3 or not is(p[2], "=") or not thing or not P.kinds[thing.v] then
    return nil end
  for i = from + 1, #p do if p[i].t == "op" then return nil end end
  if meaning.owner(P, a, scope, here) ~= "program" or P.app.settings[a] then return nil end
  return ("To keep the new one, first `%s = nothing`. Then `%s`, and under it, moved in, `%s = me`.")
    :format(a, raw(P, line, p, from, #p), a)
end
local function no_value(s, v, w, from)                               -- a word that gives nothing, where a value goes
  local P, p, as_thing = s.P, s.p, nil
  if w.taught then
    as_thing = P.main.words[v] == w
      and (is(peek(s), ".") or meaning.wanted(P, p, from, s.scope) == "thing") and meaning.taught_not_thing(P, v)
  end
  oops(s.line, as_thing or ("`%s` does something, it isn't a value. %s"):format(v,
    kept_by_lines(P, p, from, s.line, w, s.scope, s.here) or "Put it on its own line."))
end
-- A test is asked again and again, and so is a line that stays up to date: a word that brings a thing would bring one
-- each time. A test that is asked once, like that of an `if`, may have one
local function brings_none(line, facts)
  if facts.brings then
    oops(line, ("`%s` brings a new one each time, so it can't stand in a test that is asked again and again, "
      .. "or in a line that stays up to date. Do it first and give the new one a name: `mine = %s`")
      :format(facts.brings, facts.brings))
  end
end
-- Does the value typed at `at` stay up to date? Then the kit gets a function for it. Of all that a word takes only the
-- first may do that, and in any order that is the first one typed. With `many` of them all that are typed fall to it
local function stays_live(w, at) return at == 1 or #w.takes == 1 and w.takes[1].many end      -- w: with `live`
local function live_value(s, read)
  local facts = s.facts
  local before = facts.brings
  facts.brings = nil
  local node, sort = read(s, true)
  brings_none(s.line, facts)
  facts.brings = before
  return node, sort
end
local function word_value(s, v, w, inside)
  local P, p, line, facts, from = s.P, s.p, s.line, s.facts, s.i - 1
  if not w.value then no_value(s, v, w, from) end
  if w.gives_new then
    brings(P, p, s.i, line, w, s.scope.name)
    facts.brings = peek(s) and raw(P, line, p, from, s.i)            -- without one it is told below: see `counted`
  end
  if w.taught or w.gives_new then facts.did = true end
  if not w.taught then facts.words[v] = true end
  if w.changes == "always" then facts.live = true end
  local args, choices, by, at, loose = { k = "word", v = v, w = w, on = s.here.on }, s.choices, s.by, s.at, s.loose
  s.choices, s.by, s.loose = w.choices, w, false
  if w.names and peek(s) and peek(s).t ~= "op" then args[1] = one_name(s, v, w)
  elseif (w.most or 9) > 0 and starts_value(s) then
    while starts_value(s) do
      if inside and w.most and #args == w.most then break end
      local at_i, sort = s.i, nil
      s.at = #args + 1
      if w.live and stays_live(w, s.at) then args[s.at], sort = live_value(s, one)
      else args[#args + 1], sort = one(s, true) end
      list_in_brackets(s, v, w, #args, at_i, sort)
    end
    if inside then
      right(line, ("Put brackets around `%s` and its values, so it's clear which values are its own: "):format(v),
        rewrite(P, line, { before(p, from, "("), after(p, s.i - 1, ")") })) end
  end
  s.choices, s.by, s.at, s.loose = choices, by, at, loose
  local fine = not P.guess[line] and #args >= (w.least or 0) and #args <= (w.most or #args)
  advice(P, p, from, w, line, s.scope, s.here, fine)
  if #args == 0 and w.parts then part_too_early(s, v, w, from) end
  if w.gives == "parts" and #args >= (w.least or 0) and not part_follows(s, from) then
    local typed = raw(P, line, p, from, s.i - 1)
    local all, one_of_them = all_parts(#args > 0 and "(" .. typed .. ")" or v, w)
    oops(line, ("Which part of `%s`? "):format(v) .. (w.most == 0 and "There is " .. all .. "."
      or "Like: " .. one_of_them)) end
  counted(P, line, v, w, #args)
  same_again(s, from, s.i, v, w, inside)
  args.place = placed(P, v, w, args, line)                           -- before the next line: it looks for texts
  if w.live then for i, a in ipairs(args) do if stays_live(w, i) then args[i] = { k = "live", a = a } end end end
  return asks(s, args)
end

-- ---------------------------------------------------------------- a name
local function language_name(s, v)                                   -- one of Tell's own words
  local here, line = s.here, s.line
  local always = s.P.language[v].value
  if type(always) == "table" then
    if always[2] == "yesno" then return { k = "yes or no", v = v }, "yesno" end
    return asks(s, { k = "fixed", v = v }), always[2]
  end
  if v == "it" then
    if not here.it then oops(line, "`it` means what the `when` or `each` above is about, and there isn't one here.") end
    return { k = "it" }
  end
  if v == "me" then
    if s.scope == s.P.main and not here.on and not here.word then
      oops(line, "`me` is the thing whose lines these are, and at the left edge there is none.") end
    return { k = "me", on = here.on }, "thing"
  end
  oops(line, ("`%s` is in a strange place."):format(v))
end
local function use(s, list, v) if not s.P.off then list[v] = true end end
local function local_name(s, v)                                      -- one that begins in this word or `when`
  local here = s.here
  if here.vars[v] == "later" and not given_later(s.P, s.line, here, v) then
    oops(s.line, ("`%s` has no value yet. Give it one first: `%s = 0`"):format(v, v))
  end
  use(s, here.used, v)
  local node = named(s.P, here, v, "lines")
  return node.maybe and asks(s, node) or node
end
local function thing_name(s, v)
  local p, from, words = s.p, s.i - 1, s.P.app.words
  local dot = is(peek(s), ".")
  local told = from == 2 and name_at(p, 1)
    and (p[1].v == "tell" or p[1].v == "each" or words[p[1].v] and words[p[1].v].own)
  local all = name_at(p, 1, "each") and from == 2 or dot and next_is(s, 1, "count")
  return asks(s, (dot or told) and meaning.family(s.P, v, s.scope, s.here, all) or { k = "thing", v = v }), "thing"
end
local SORT = { ["yes or no"] = "yesno", ["text"] = "text", ["number"] = "number", ["time"] = "time", ["list"] = "list" }
local function by_host(s, v)                                         -- may the host change what is called so?
  local setting = s.P.app.settings[v]
  if setting and setting.outside then s.facts.host = true end
end
local function owned(s, v, who, whose)                               -- a value: notes that it is asked
  if who == "lines" then return local_name(s, v) end
  local setting = s.P.app.settings[v]
  -- at the left edge the name of one is the person's own, but for one that is `whole`
  if who ~= "program" or setting and setting.whole then by_host(s, v) end
  if whose and whose.vars[v] then
    use(s, whose.used, v)
    return named(s.P, s.here, v, who), whose.sort[v] or nil
  end
  if whose == s.P.main then use(s, whose.read, v) end
  local _, maybe = meaning.kinds_of(s.P, v)
  -- Of several nobody knows which one it is now. But if none of them is a yes or no, it surely is no test
  local sure = not maybe and (meaning.only_kind(s.P, v) or not meaning.may_be(s.P, v, "yes or no"))
  return named(s.P, s.here, v, who), sure and (SORT[sure] or "own") or nil
end
-- Is the name that was just read a whole value by itself? `level + 1` and `level.x` are about what a word gives. In a
-- list or brackets, and in a line that does a word, a value may be a sum (`loose`).
local function alone(s, inside)
  local t, back = peek(s), s.i - 2
  if is(t, ".") then return false elseif not s.loose then return true end
  if t and not (is(t, ")") or is(t, ",") or inside and starts_value(s)) then return false end
  local b = s.p[back]
  return not (b.t == "op" and not is(b, "(") and not is(b, ")") and not is(b, ",") or word_at(s.p, back).between
    or name_at(s.p, back, "not"))
end
-- one of the names that the word before it takes. The order is said in meaning.lua, `name_first`
local function choice(s, v) return asks(s, { k = "choice", v = v }), "own" end
local function name(s, t, inside)
  local P, scope, here, v = s.P, s.scope, s.here, t.v
  if P.language[v] then return language_name(s, v) end
  local who, whose, at_first = meaning.owner(P, v, scope, here)
  if who and not at_first then return owned(s, v, who, whose) end
  if P.kinds[v] then return thing_name(s, v) end
  if s.by and meaning.name_first(P, scope, s.by, s.at, v) and alone(s, inside) then return choice(s, v) end
  local w = meaning.word_of(P, scope, v)
  if w then return word_value(s, v, w, inside) end
  if who then return owned(s, v, who, whose) end
  if P.app.values[v] then return asks(s, { k = "value", v = v }), "own" end
  if s.choices and s.choices[v] or s.by and meaning.takes_name(s.by, s.at, v) then return choice(s, v) end
  meaning.stranger(P, s.p, s.i - 1, s.line, scope, here, s.in_text, s.choices)
end

-- ---------------------------------------------------------------- after a dot
local HOW_MANY = set "length len size amount total"
-- nobody knows what it is a part of. Does anything have one?
local function part_of_any(s, k)
  local P, line, v, settings = s.P, s.line, k.v, s.P.app.settings
  local all = {}
  for _, sort in pairs(parts) do for x in pairs(sort) do all[x] = true end end
  for _, kind in pairs(P.kinds) do
    use(s, kind.used, v)
    if kind.outer then all[kind.shown] = true end
    for x in pairs(kind.vars) do all[x] = true end
  end
  if all[v] then return end
  if HOW_MANY[v] then oops(line, ("Nothing here has a `%s`. How many there are is `count`."):format(v)) end
  if settings[v] then return end
  for _, n in pairs(P.root.lines) do for i, t in ipairs(n.p) do      -- is there a `."age"` somewhere?
    if t.t == "text" and is(n.p[i - 1], ".") and lower(t.v) == v then
      local fix = { k.from, k.to, '"' .. raw(P, line, s.p, s.i - 1, s.i - 1) .. '"' }
      right(line, "What is kept by a name goes in quotes: ", rewrite(P, line, { fix })) end
  end end
  local slip, others = near(v, all, settings)
  oops(line, ("Nothing here has a `%s`.%s"):format(v, mean(slip, others)), slip)
end
local function own_word(r)                                           -- the word of an app that this node is
  while r.k == "bracket" do r = r.a end
  return r.k == "word" and not r.w.taught and r or nil
end
-- r: the node before the dot, t: what the value begins with, at: where that stands, k: the name after the dot
local function named_part(s, r, t, at, k)
  local P, v, line = s.P, t.v, s.line
  local straight = t.t == "name" and s.p[s.i - 3] == t
  local kind = straight and meaning.thing_before(P, { t }, 2, s.scope, s.here)
  local word = own_word(r)
  if word and word.w.parts then
    if not word.w.parts[k.v] then
      local typed = #word == 0 and word.v or raw(P, line, s.p, at, s.i - 3)
      no_part(line, word.v, word.w, k.v, typed) end
  elseif kind then
    if kind.vars[k.v] then use(s, kind.used, k.v)
    elseif P.kinds[k.v .. PART .. kind.name] then                    -- `me.wheel`
    elseif not P.app.settings[k.v] and not parts.thing[k.v] then
      local slip, others = near(k.v, kind.vars, P.app.settings)
      oops(line, ("`%s` has no `%s`.%s"):format(v, k.v, mean(slip, others)), slip) end
  else part_of_any(s, k) end
  by_host(s, k.v)
  local all_of = is(peek(s), ".") and next_is(s, 1, "count")         -- `b.wheel.count`
  return asks(s, { k = "part", v = k.v, a = r, all = all_of })
end
local function dotted(s, r, t, at)
  local line = s.line
  while is(peek(s), ".") do
    local k = s.p[s.i + 1] or oops(line, "Something is missing after the dot.")
    s.i = s.i + 2
    if is(k, "(") then
      if is(peek(s), ")") then oops(line, "There is nothing between these brackets.") end
      r = asks(s, { k = "at", a = r, b = (expr(s, false)) })
      for v in pairs(s.P.app.settings) do by_host(s, v) end          -- it may be any of them
      close(s)
    elseif k.t == "number" and not k.unit then r = asks(s, { k = "item", v = k.v, a = r })
    elseif k.t == "text" then
      for v in pairs(s.P.app.settings) do if v == lower(k.v) or k.v:find("{", 1, true) then by_host(s, v) end end
      r = asks(s, { k = "at", a = r, b = (text(s, k)) })
    elseif k.t ~= "name" then oops(line, "After a dot comes a name or a number, like: `bag.count`, `bag.2`")
    else r = named_part(s, r, t, at, k) end
  end
  return r
end

-- ---------------------------------------------------------------- one value, and values with a sign between them
-- `inside`: among the values of a word, where `move 5 -3` is two of them.
-- `2 ^ 3 ^ 2` is `2 ^ (3 ^ 2)`, and `-2 ^ 2` is `-(2 ^ 2)`
local function power(s, inside)
  local a, sort = one(s, inside, true)
  if not is(peek(s), "^") then return a, sort end
  s.i = s.i + 1
  return asks(s, { k = "math", v = "^", a = a, b = (power(s, inside)) }), "maths"
end
local function number(s, t)
  if t.unit == "%" or not t.unit then return { k = "number", v = t.v, unit = t.unit }, "number" end
  local unit = reader.OWN[t.unit] and t.unit or s.P.app.units[t.unit].name
  return asks(s, { k = "number", v = t.v, unit = unit }), "time"
end
local function bracket(s)
  if is(peek(s), ")") then oops(s.line, "There is nothing between these brackets. An empty list is `nothing`.") end
  local loose = s.loose
  s.loose = true
  local r, sort = expr(s, false)
  s.loose = loose
  if not is(peek(s), ")") then meaning.hidden(s.P, s.p, s.i - 1, s.line, s.scope, s.here) end
  close(s)
  return { k = "bracket", a = r }, sort
end
local function minus(s, inside, powers)
  local x = peek(s)
  local typed = x and x.t == "number" and not x.unit and not is(s.p[s.i + 1], ".")
  local r, sort = (powers and power or one)(s, inside)
  if typed then return { k = "minus", a = r, typed = true }, "number" end
  return asks(s, { k = "minus", a = r }), sort == "time" and sort or "number"
end
function one(s, inside, powers)
  local t, at = peek(s) or oops(s.line, "Something is missing at the end of this line."), s.i
  s.i = s.i + 1
  local r, sort
  if t.t == "number" then r, sort = number(s, t)
  elseif t.t == "text" then r, sort = text(s, t)
  elseif t.t == "name" then r, sort = name(s, t, inside)
  elseif is(t, "(") then r, sort = bracket(s)
  elseif is(t, "-") then r, sort = minus(s, inside, powers)
  else oops(s.line, ("`%s` is in a strange place."):format(t.v)) end
  if is(peek(s), ".") then return dotted(s, r, t, at) end
  return r, sort
end
local function counting(s, inside, signs, next_level)                -- + and -, or * and /
  local a, sort = next_level(s, inside)
  while true do
    local t = peek(s)
    if not t or t.t ~= "op" or not signs[t.v] or t.v == "-" and t.gap and t.tight and inside then return a, sort end
    s.i = s.i + 1
    a, sort = asks(s, { k = "math", v = t.v, a = a, b = (next_level(s, inside)) }), "maths"
  end
end
local TIMES, PLUS = set "* /", set "+ -"
local function product(s, inside) return counting(s, inside, TIMES, power) end
local function sum(s, inside) return counting(s, inside, PLUS, product) end

-- ---------------------------------------------------------------- tests
local function two_tests(s, part)                                    -- `0 < x < 10`, `a is b is c`
  local between = raw(s.P, s.line, s.p, part.sign + 1, s.i - 1)
  right(s.line, "Two tests need `and` between them: ",
    rewrite(s.P, s.line, { before(s.p, s.i, "and " .. between .. " ") }))
end
-- `key left or right`: the second one is a name of `key` too. word: the one before, if it is one of the app's
local function bare_name(s, word)
  local p, from = s.p, s.i
  local names = word and (word.names or name_at(p, from) and meaning.takes_name(word, 1, p[from].v))
  if not names or not name_at(p, from) then return false end
  local v = p[from].v
  if names ~= true and not names[v] and not (word.signs and character(v, 1) == v) then return false end
  if s.P.language[v] or mine(s.P, v, s.scope, s.here) or (s.P.app.words[v] or {}).value then return false end
  return not p[from + 1] or next_is(s, 1, "and") or next_is(s, 1, "or") or is(p[from + 1], ")")
end
-- `send_to hall is "a" or reverb`: the same, where the test before it compares what the word gives. Then the word is
-- missing, and what it is compared with. Not if it means something by itself. Gives the word as it was typed
local function name_alone(s, last)
  local v = name_at(s.p, s.i) and s.p[s.i].v
  if not v or not last or not last.asks or s.P.app.settings[v] or s.P.app.values[v] then return nil end
  return bare_name(s, last.asks) and raw(s.P, s.line, s.p, last.from, last.from)
end
-- Begins one test of the chain. Is it only a half one, like `< 9` in `x > 3 and < 9`? Then it is read here, and noted
-- what it lacks. Gives it, the one before it, and whether it was read.
local function begin_test(s, inside)
  local P, p, line, from, chain = s.P, s.p, s.line, s.i, s.chain
  local part, last = { from = from }, nil
  if name_at(p, from - 1, "and") or name_at(p, from - 1, "or") then
    for k = #chain, 1, -1 do if not chain[k].lacks then last = chain[k] break end end
  end
  chain[#chain + 1] = part
  local v = sign(s)
  if last and last.left and (v == "is" or v == "has" or COMPARE[v]) then
    part.lacks, part.add = last, raw(P, line, p, last.from, last.left) .. " "
    s.i = s.i + (v == "is" and next_is(s, 1, "not") and 2 or 1)
    one(s, inside); part.to = s.i - 1
    return part, last, true
  end
  if bare_name(s, last and last.word and P.app.words[p[last.from].v]) then
    part.lacks, part.add, part.to = last, raw(P, line, p, last.from, last.from) .. " ", from
    s.i = from + 1
    return part, last, true
  end
  local word = name_alone(s, last)
  if word then
    part.lacks, part.add, part.to = last, word .. " ", from
    part.behind = " " .. raw(P, line, p, last.left + 1, last.to)
    s.i = from + 1
    return part, last, true
  end
  return part, last, false
end
local TURNED = { ["<"] = ">=", [">"] = "<=", ["<="] = ">", [">="] = "<" }
local function same(s, part, a, inside)                              -- after `is`: gives the node of the whole test
  local P, p, line, at_sign = s.P, s.p, s.line, s.i
  if is(peek(s), "=") then oops(line, "`=` gives a value. To compare, write `is`.") end
  local function yes_or_no(i) return next_is(s, i, "yes") or next_is(s, i, "no") end
  if part.chain and not (yes_or_no(1) or next_is(s, 1, "not") and yes_or_no(2)) then two_tests(s, part) end
  s.i = s.i + 1
  local no = sign(s) == "not"
  if no then s.i = s.i + 1 end
  local typed, more = peek(s), p[s.i + 1]
  if typed and typed.t == "op" and COMPARE[typed.v] then
    if no then oops(line, ("Tell has no `is not %s`. Turn it around: `%s`"):format(typed.v, TURNED[typed.v])) end
    right(line, "Leave out `is`: ", rewrite(P, line, { cut(p, at_sign) }))
  end
  local how = yes_or_no(0) and "yes" or nil
  if typed and (typed.t == "number" and not typed.unit or typed.t == "text" and tonumber(typed.v))
    and not (more and more.t == "op" and ("+-*/^."):find(more.v, 1, true)) then how = "number" end
  part.no, part.chain = no, true
  return asks(s, { k = "same", a = a, b = (sum(s, inside)), no = no, how = how })
end
local function comparison(s, inside)
  local P, p = s.P, s.p
  if sign(s) == "not" then
    s.i = s.i + 1
    local from = s.i
    local a, sort = comparison(s, inside)
    if sort and sort ~= "yesno" then no_test(P, s.line, p, from, s.i - 1, sort) end
    return asks(s, { k = "not", a = a }), "yesno"
  end
  local part, last, read = begin_test(s, inside)
  if read then return { k = "yes or no", v = "yes" }, "yesno" end      -- `whole_tests` tells it
  local a, sort = sum(s, inside)
  while true do
    local v, at_sign = sign(s), s.i
    if part.left and v and COMPARE[v] then two_tests(s, part) end
    if v == "is" or v == "=" then a = same(s, part, a, inside)
    elseif v == "has" then s.i = s.i + 1; a = asks(s, { k = "has", a = a, b = (sum(s, inside)) })
    elseif v and COMPARE[v] then
      s.i = s.i + 1
      a = asks(s, { k = "compare", v = v, a = a, b = (sum(s, inside)) })
    else break end
    sort = "yesno"
    part.left, part.sign = at_sign - 1, at_sign + (part.no and 1 or 0)
  end
  part.to = s.i - 1
  local w = name_at(p, part.from) and P.app.words[p[part.from].v]
  local asks = w and w.value and part.to > part.from and not mine(P, p[part.from].v, s.scope, s.here)
  part.word, part.asks = asks and not part.left, asks and part.left and w or nil
  if last and not part.left and sort and sort ~= "yesno" then        -- `n is 1 or 2`: the 2 is no test
    part.lacks = last
    part.add = raw(P, s.line, p, last.from, last.sign or last.from) .. " "
    sort = "yesno"
  end
  return a, sort
end
local function joined(s, inside, word, next_level)                   -- tests with `and` or `or` between them
  local from = s.i
  local a, sort = next_level(s, inside)
  while sign(s) == word do
    if sort and sort ~= "yesno" then no_test(s.P, s.line, s.p, from, s.i - 1, sort) end
    s.i = s.i + 1
    local right_from = s.i
    local b, other = next_level(s, inside)
    if other and other ~= "yesno" then no_test(s.P, s.line, s.p, right_from, s.i - 1, other) end
    a, sort = asks(s, { k = word, a = a, b = b }), "yesno"
  end
  return a, sort
end
local function all_of(s, inside) return joined(s, inside, "and", comparison) end
-- all that lack a side in this value, put right in one go
local function whole_tests(s)
  local p, edits, lead, no = s.p, {}, nil, false
  for _, part in ipairs(s.chain) do
    if part.lacks then
      local joint = p[part.from - 1]
      edits[#edits + 1] = before(p, part.from, part.add)
      if part.behind then edits[#edits + 1] = after(p, part.to, part.behind) end
      if part.lacks.no and joint.v == "or" then
        no = true
        edits[#edits + 1] = replace(p, part.from - 1, part.from - 1, "and")
      end
      lead = lead or ("After `%s` comes a whole test again: "):format(joint.v)
    end
  end
  if no then lead = "To rule out both, write " end
  if lead then right(s.line, lead, rewrite(s.P, s.line, edits)) end
end
local function any_of(s, inside)
  s.chain = {}
  local a, sort = joined(s, inside, "or", all_of)
  whole_tests(s)
  return a, sort
end
function expr(s, inside)
  local outer = s.chain
  local a, sort = any_of(s, inside)
  if is(peek(s), ",") then
    local items = { k = "list", a }
    while is(peek(s), ",") do s.i = s.i + 1; items[#items + 1] = (any_of(s, inside)) end
    a, sort = asks(s, items), "list"
  end
  s.chain = outer
  return a, sort
end

-- ---------------------------------------------------------------- from outside
local function keep(P, line, piece, node)                            -- see P.trees in program.lua
  P.trees[line] = P.trees[line] or {}
  P.trees[line][piece] = node
end
-- a whole value, to the end of the line. facts: those of the value it stands in, if it does
function whole(P, p, i, line, scope, here, in_text, facts)
  local like = i == 2 and #p == 1 and word_at(p, 1).example
  if like then oops(line, ("Something is missing after `%s`. For example: `%s`"):format(p[1].v, like)) end
  if not p[i] then oops(line, "A value is missing at the end of this line.") end
  local s = reading(P, p, i, line, scope, here, in_text)
  s.facts = facts or s.facts
  local r, sort = expr(s, false)
  if peek(s) then leftover(P, p, s.i, line, scope, here) end
  s.facts.plain = i == #p and (p[i].t == "number" and not p[i].unit or name_at(p, i, "yes") or name_at(p, i, "no"))
  if not in_text then keep(P, line, p[i], r) end
  return r, sort, s.facts
end
-- the same, for a line: gives its Lua
local function value(P, p, i, line, scope, here)
  local r, sort, facts = whole(P, p, i, line, scope, here)
  return to_lua.lua(r), sort, facts
end
-- the same, where only a yes or no will do. Gives its Lua and the facts
local function test(P, p, i, line, scope, here)
  local r, sort, facts = whole(P, p, i, line, scope, here)
  if sort and sort ~= "yesno" then no_test(P, line, p, i, #p, sort) end
  return to_lua.test(r), facts
end
-- The Lua of values one after another, their facts, and the number of the call (see `placed`). w: the word that gets
-- them, if it is known. It stands before them
local function values(P, p, i, line, scope, here, w)
  local s, r, nodes = reading(P, p, i, line, scope, here), {}, {}
  local function add(from, node, way)
    keep(P, line, p[from], node)
    r[#r + 1], nodes[#nodes + 1] = way(node), node
  end
  s.choices, s.by, s.loose = w and w.choices, w, true
  if w and w.names and not w.taught and name_at(p, i) then            -- `turn left`
    add(i, one_name(s, p[i - 1].v, w), to_lua.lua) end
  while peek(s) do
    if is(peek(s), ")") or word_at(p, s.i).between then leftover(P, p, s.i, line, scope, here) end
    s.at = #r + 1
    local from = s.i
    if w and w.live and stays_live(w, s.at) then add(from, live_value(s, expr), to_lua.live)
    else add(from, expr(s, true), to_lua.lua) end
  end
  return r, s.facts, placed(P, p[i - 1].v, w, nodes, line)
end
-- one value among others: its Lua, where the next piece is, and the facts
local function value_at(P, p, i, line, scope, here)
  local s = reading(P, p, i, line, scope, here)
  local r = one(s, true)
  keep(P, line, p[i], r)
  return to_lua.lua(r), s.i, s.facts
end

return { named = named, given_later = given_later, value = value, test = test, values = values,
  value_at = value_at, counted = counted,
  brings = brings, brings_none = brings_none, NOT_NEEDED = NOT_NEEDED }
end
