-- Each kind of line to Lua: Tell's own words (`DO`) and doing a word. Giving a value stands in giving.lua.
-- Takes P, a line `n`, its scope, `here` (see here.lua) and `out`, the writer that gets the Lua (see write.lua).
-- `whole` does all lines of one scope and gives two writers, each with one text for each line of the program: its
-- rules, and its other lines.
-- Notes for the doubts at the end: P.changes, P.maybes, P.set_at, P.made, P.asked, and `did` of a scope. Marks on a
-- line: open_if and open_try (an `else` may still come), passes (it is turned off, and its `if` goes on).
return function(need)
local letters, messages, meaning = need("letters"), need("compiler/messages"), need("compiler/meaning")
local reader, program, judge = need("compiler/pieces"), need("compiler/program"), need("compiler/judge")
local every_line, here_for = need("compiler/every_line"), need("compiler/here")
local values, giving, begins = need("compiler/values"), need("compiler/giving"), need("compiler/begins")
local names, write, to_lua = need("compiler/names"), need("compiler/write"), need("compiler/to_lua")
local set, near, mean = letters.set, letters.near, letters.mean
local oops, right, is, plain, COMPARE = messages.oops, messages.right, reader.is, reader.plain, reader.COMPARE
local say = messages.say
local raw, rewrite, cut, some, names_of = program.raw, program.rewrite, program.cut, program.some, program.names_of
local first, name_at, sign_at, last_line = program.first, program.name_at, program.sign_at, program.last_line
local each_name, word_at, is_rule, same_run = program.each_name, program.word_at, program.is_rule, program.same_run
local mine, known = meaning.mine, meaning.known
local value, test, lua_name, gate = values.value, values.test, to_lua.lua_name, begins.gate
local writer, emit, note = write.writer, write.emit, write.note

-- ---------------------------------------------------------------- lines under a line
local block
local function under(n, what)
  if #n.kids > 0 then return end
  local text = ("`%s` needs lines under it, moved in."):format(what or first(n))
  error({ line = n.line, text = text, needs_lines = true }, 0)
end
local function plain_line(n)
  if #n.kids == 0 then return end
  local text = ("These lines are moved in, but `%s` doesn't take lines under it."):format(first(n))
  error({ line = n.kids[1].line, above = n.line, text = text }, 0)
end
local function body(P, nodes, scope, here, out, line)                -- names first given a value in here stay in here
  local main, settings = P.main, P.app.settings
  local function look(list) for _, n in ipairs(list) do
    local a = first(n)
    if n.p[1].t == "name" and is(n.p[2], "=") and not (here.vars[a] or scope.vars[a] or main.vars[a] or settings[a])
      and not P.language[a] then
      here.vars[a] = "later"; emit(out, line, "local " .. lua_name(a))
      P.set_at[#P.set_at + 1] = { name = a, line = n.line, here = here }
    end
    if same_run(n) then look(n.kids) end
  end end
  look(nodes)
  block(P, nodes, scope, here, out)
end
-- lines under `tell door`, or under a word that gives a thing, are about it
local function about(P, n, here, out, target, at_start)
  local k = P.kinds[n.p[2].v] or oops(n.line, "Lines under this need the name of a thing.")
  emit(out, n.line, target .. ", function(me)")
  body(P, n.kids, k, here_for("about", here, { at_start = at_start }), out, n.line)
  emit(out, last_line(n), "end)")
end

-- ---------------------------------------------------------------- `if`, `else` and `try`
-- An `if` straight in the program or a thing runs once, when that begins. One that asks something that changes by
-- itself was meant as a `when` or `while`. One that asks a value is told only when its lines can surely never run
-- (`never_runs` in doubts.lua).
-- The parts of a simple test: NAME, not NAME, NAME is VALUE, NAME < NUMBER, with only `and` or only `or` between them.
-- Each is { name, no, sign, sort, x }. Also that `and` or `or`. Nothing if the test is anything else.
local function simple_test(P, p, k, here)
  local parts, joint = {}, nil
  while true do
    local part = { no = name_at(p, k, "not") }
    if part.no then k = k + 1 end
    if not name_at(p, k) or P.language[p[k].v] or here.vars[p[k].v] then return end
    part.name = p[k].v; k = k + 1
    local s = p[k]
    if s and not name_at(p, k, "and") and not name_at(p, k, "or") then
      if part.no or not (s.t == "op" and COMPARE[s.v] or name_at(p, k, "is")) then return end
      part.sign = s.v; k = k + 1
      if part.sign == "is" and name_at(p, k, "not") then part.sign = "is not"; k = k + 1 end
      local to = is(p[k], "-") and k + 1 or k
      part.sort, part.x = plain(p, k, to)
      if not part.sort or part.sort == "time" or COMPARE[part.sign] and part.sort ~= "number"
        or part.sort == "text" and part.x:find("{", 1, true) then return end
      k = to + 1
    end
    parts[#parts + 1] = part
    if not p[k] then return parts, joint end
    if not (name_at(p, k, "and") or name_at(p, k, "or")) or joint and joint ~= p[k].v then return end
    joint = p[k].v; k = k + 1
  end
end
local function looks_once(P, n, i, here, scope, out, live)
  local what = first(n) == "else" and "else if" or "if"
  if live then
    local when, as_long = messages.instead_of_if(raw(P, n.line, n.p, i, #n.p))
    oops(n.line, say("This `%s` looks only once, right at the start. To do it each time it happens: %s. "
      .. "To do it for as long as it lasts: %s%s", what, when, as_long, here.under and "." .. messages.BOTH or ""))
  end
  if out.muted or out.did then return end                            -- a word may have changed what it asks
  local parts, joint = simple_test(P, n.p, i, here)
  if parts then
    P.maybes[#P.maybes + 1] = { n = n, i = i, what = what, parts = parts, joint = joint, scope = scope, here = here,
      under = here.under }
  end
end
-- a test that is about something: `it` under it is that one
local function finds(P, p, i, scope, here)
  local yes = false
  each_name(P, p, function(t, k)
    local w = P.app.words[t.v]
    if k >= i and w and w.finds and not mine(P, t.v, scope, here) and not is(p[k - 1], ".") then yes = true end
  end)
  return yes
end
local function if_so(P, n, i, scope, here, out, start)               -- the test and its lines
  local found, t, facts = finds(P, n.p, i, scope, here), test(P, n.p, i, n.line, scope, here)
  if found then t = "T.look_anew() and (" .. t .. ")" end
  emit(out, n.line, start .. t .. " then"
    .. (found and " local it = T.found(" .. (here.it and "it" or "") .. ")" or ""), facts)
  under(n)
  if here.at_start then looks_once(P, n, i, here, scope, out, facts.live) end
  block(P, n.kids, scope, here_for("same", here, found and { it = true }), out)
end
local function leave(here)                                           -- how `stop` gets out of its loop from here
  if here.leaves then here.leaves.stop = true; return 'return "stop"' end
  return "break"
end
local function went_wrong(P, n, scope, here, out, try)               -- the `else` of a `try`. `it` is what went wrong
  if n.p[2] then oops(n.line, "After `try` comes a plain `else`. What went wrong is `it` there.") end
  local after = "end)"
  if try.stop then after = after .. ' if tried and how == "stop" then ' .. leave(here) .. " end" end
  if try.give then
    if here.returns then here.returns.give = true end
    after = after .. ' if tried and how == "give" then return ' .. (here.returns and '"give", ' or "") .. "what end"
  end
  emit(out, n.line, after .. " if not tried then local it = how")
  under(n)
  block(P, n.kids, scope, here_for("same", here, { it = true }), out)
  emit(out, last_line(n), "end")
end

-- ---------------------------------------------------------------- Tell's own words
-- Each gets P, n, scope, here, out, the line before it, and whether this is a place for rules.
local DO = {}
local function needs_unit(P, n, start)                               -- `wait 2`
  local p, x = n.p, P.app.units[1]
  if p[2] and p[2].t == "number" and not p[2].unit and not p[3] then
    oops(n.line, (start .. " what? Write %ss%s."):format(p[2].v, p[2].v, x and ", or " .. p[2].v .. x.shown or "")) end
end
local function not_a_name(P, n, v)
  if P.language[v] then oops(n.line, ("`%s` is one of Tell's own words. Pick another name."):format(v)) end
end
DO["wait"] = function(P, n, scope, here, out)
  plain_line(n)
  needs_unit(P, n, "%s")
  local time, _, facts = value(P, n.p, 2, n.line, scope, here)
  emit(out, n.line, "T.wait(" .. time .. ")", facts)
end
DO["stop"] = function(_, n, _, here, out)
  if n.p[2] then oops(n.line, "`stop` stands alone. It leaves the `repeat` or `each` it is in.") end
  plain_line(n)
  if not here.loop then
    oops(n.line, "`stop` leaves the `repeat` or `each` it is in, and there is none around this line.") end
  emit(out, n.line, "do " .. leave(here) .. " end")
end
DO["use"] = function(_, n)                                           -- tell.lua has taken the right ones out already
  if n.off and n.p[2] and n.p[2].t == "text" and not n.p[3] then return end      -- turned off
  oops(n.line, "`use` stands at the left edge, with the name of a program in quotes, like: `use \"tools\"`")
end
DO["give"] = function(P, n, scope, here, out)
  plain_line(n)
  if not here.word then
    oops(n.line, "`give` hands a value back from a word you made. There is no such word around this line.") end
  local how = ""                                                     -- inside a `try` the lines after it hand it on
  if here.returns then here.returns.give = true; how = '"give", ' end
  -- `give` alone ends the word early
  if not n.p[2] then return emit(out, n.line, "do return " .. how .. "T.nothing end") end
  local v, _, facts = value(P, n.p, 2, n.line, scope, here)
  emit(out, n.line, "do return " .. how .. "(" .. v .. ") end", facts)
end
DO["if"] = function(P, n, scope, here, out) if_so(P, n, 2, scope, here, out, "if ") end
-- The lines of a `try` are a function of their own, so `stop` and `give` in them tell the lines after it what to do
DO["try"] = function(P, n, scope, here, out)
  if n.p[2] then oops(n.line, "`try` stands alone on its line. What to try goes under it, moved in.") end
  emit(out, n.line, "do local tried, how, what = T.try(function()")
  under(n)
  n.open_try = {}
  block(P, n.kids, scope, here_for("same", here, { returns = n.open_try, leaves = n.open_try }), out)
end
DO["else"] = function(P, n, scope, here, out, last)
  if last and last.open_try then return went_wrong(P, n, scope, here, out, last.open_try) end
  if not last or not last.open_if then 
    oops(n.line, ("This `else` has no `%s` right above it.")
      :format(table.concat(word_at(n.p, 1).goes_with, "` or `"))) end
  if first(n, 2) == "if" then n.open_if = true; return if_so(P, n, 3, scope, here, out, "elseif ") end
  if n.p[2] then oops(n.line, "Write `else` alone, or `else if` with a test.") end
  emit(out, n.line, "else")
  under(n)
  block(P, n.kids, scope, here_for("same", here), out)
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
local function goes_on(P, n) return not ending(n) and begins.goes_on(P, n) or "" end
DO["repeat"] = function(P, n, scope, here, out)
  emit(out, n.line, goes_on(P, n))
  if first(n, 2) == "while" then
    local t, facts = test(P, n.p, 3, n.line, scope, here)
    emit(out, n.line, "while " .. t .. " do T.long()", facts)
    if facts.live and here.at_start then
      local _, as_long = messages.instead_of_if(raw(P, n.line, n.p, 3, #n.p))
      oops(n.line, say("This `repeat while` can only begin right at the start. To do it whenever it's so: %s%s",
        as_long, here.under and ". It goes straight inside a thing or at the left edge." or "")) end
  elseif n.p[2] then
    local often, _, facts = value(P, n.p, 2, n.line, scope, here)
    emit(out, n.line, "for _ = 1, T.times(" .. often .. ") do T.long()", facts)
  else emit(out, n.line, "while true do local t0 = T.mark()") end
  under(n)
  block(P, n.kids, scope, here_for("loop", here), out)
  emit(out, last_line(n), n.p[2] and "end" or "T.breathe(t0) end")
end
DO["each"] = function(P, n, scope, here, out)
  local p, name = n.p, program.item_name(n.p)
  if name then not_a_name(P, n, name); p = some(p, 1, #p - 1) end
  local all, _, facts = value(P, p, 2, n.line, scope, here)
  emit(out, n.line, "for _, it in ipairs(T.items(" .. all .. ")) do", facts)
  under(n)
  local h = here_for("item", here)
  if name then h.vars[name] = "set"; emit(out, n.line, "local " .. lua_name(name) .. " = it") end
  block(P, n.kids, scope, h, out)
  emit(out, last_line(n), "end")
end

-- ---------------------------------------------------------------- the rules
DO["while"] = function(P, n, scope, here, out, _, rule)
  local how = rule and "T.rule_while" or goes_on(P, n) .. "T.during"
  local t, facts = test(P, n.p, 2, n.line, scope, rule and here_for("test", here) or here)
  emit(out, n.line, how .. "(me, function() return (" .. t .. ") end, function(me, it)", facts)
  if rule then note(out.asks, facts) end
  under(n)
  body(P, n.kids, scope, here_for(rule and "rule" or "during", here, { it = true }), out, n.line)
  emit(out, last_line(n), "end" .. (rule and gate(P, { n }, scope) or "") .. ")")
end
DO["every"] = function(P, n, scope, here, out, _, rule)
  if here.on then
    needs_unit(P, n, "Every %s")
    local time, _, facts = value(P, n.p, 2, n.line, scope, here)
    emit(out, n.line, "if T.every_turn(on, " .. time .. ") then", facts)
    under(n)
    block(P, n.kids, scope, here, out)
    emit(out, last_line(n), "end")
    return
  end
  if not rule then
    oops(n.line, "`every` stands on its own, next to the `when`s, not inside one. Inside, use `repeat` and `wait`.") end
  needs_unit(P, n, "Every %s")
  local time, _, facts = value(P, n.p, 2, n.line, scope, here_for("test", here))
  emit(out, n.line, "T.rule_every(me, function() return (T.pace(" .. time .. ")) end, function(me)", facts)
  under(n)
  body(P, n.kids, scope, here_for("rule", here), out, n.line)
  emit(out, last_line(n), "end" .. gate(P, { n }, scope) .. ")")
end
local function nothing_happens(P, n, scope, here)                    -- `when space`, `when hpapens`
  local v, line, app, main = n.p[2].v, n.line, P.app, P.main
  for _, w in ipairs(P.named) do
    if app.words[w].names[v] and not mine(P, w, scope, here) then
      right(line, ("First `%s`, then which one: "):format(w), ("when %s %s"):format(w, v)) end
  end
  if app.hints[v] then oops(line, ("There is no `%s` here. %s"):format(v, app.hints[v])) end
  local gives = meaning.giving_words
  local slip, others = near(v, scope.vars, main.vars, gives(app.words), gives(main.words), gives(scope.words))
  oops(line, ("There is no `%s` to wait for.%s For a new word: `teach %s`"):format(v, mean(slip, others), v), slip)
end
DO["when"] = function(P, n, scope, here, out, _, rule)
  if not rule then
    oops(n.line, "`when` stands on its own, not inside other lines. To check something right now, use `if`.") end
  if not n.p[2] then oops(n.line, "When what?") end
  local v = name_at(n.p, 2) and n.p[2].v
  if v and (scope.words[v] or P.main.words[v]) and not meaning.word_of(P, scope, v).value then
    oops(n.line, ("`%s` is a word you taught, not something that happens. `when` waits for something to become true.")
      :format(v)) end
  if v and #n.p == 2 and not known(P, v, scope, here) then nothing_happens(P, n, scope, here) end
  local t, facts = test(P, n.p, 2, n.line, scope, here_for("test", here))
  emit(out, n.line, "T.rule_when(me, function() return (" .. t .. ") end, function(me, it)", facts)
  note(out.asks, facts)
  under(n)
  body(P, n.kids, scope, here_for("rule", here, { it = true }), out, n.line)
  emit(out, last_line(n), "end" .. gate(P, { n }, scope) .. ")")
end

-- ---------------------------------------------------------------- `teach`
local function gives_on(P, k)                                        -- may the word end at this line?
  if k.off then return false end
  local w = P.app.words[first(k)]
  if first(k) == "give" or w and w.gives == "never" then return true end
  for _, x in ipairs(k.kids) do if gives_on(P, x) then return true end end
  return false
end
local function does_again(P, k, w)                                   -- does this line surely do `w`?
  local a, stop, again = first(k), false, false
  each_name(P, k.p, function(t, i, p, in_text)
    -- what comes after these isn't always looked at
    if not in_text and (t.v == "and" or t.v == "or") then stop = true end
    if t.v == w and not stop and not is(p[i - 1], ".")
      and not (not in_text and (a == "tell" and i <= 3 or a == "each" and i == #p and i > 2)) then again = true end
  end)
  return again
end
-- `teach f` with a line straight in it that surely does `f` again
local function endless(P, n, scope)
  local w = n.p[2].v
  for i = 3, #n.p do if n.p[i].v == w then return end end
  if scope.vars[w] or P.main.vars[w] then return end
  for _, k in ipairs(n.kids) do if is(k.p[2], "=") and first(k) == w then return end end
  for _, k in ipairs(n.kids) do if not k.off then
    local a = first(k)
    local by = P.app.words[a]
    if not (by and by.live and not mine(P, a, scope)) and not word_at(k.p, 1).goes_with and does_again(P, k, w) then
      oops(k.line, ("`%s` does itself again and again and never finishes. To go on and on, use `repeat`.")
        :format(w)) end
    if gives_on(P, k) or ending(k) ~= "itself" then return end
  end end
end
-- Is there a `v.1 = 5` in these lines? What an `each` hands out of `v` may be a part of it, however it is asked for:
-- `r.first`, `(r, s)`. A copy too many only takes time.
local function changed_in(P, nodes, v)
  for _, k in ipairs(nodes) do
    local brings = names_of(k)
    if first(k) == v and is(k.p[2], ".") and sign_at(k.p) then return true end
    -- under a line that brings the name anew it is another value
    if not brings[v] and changed_in(P, k.kids, v) then return true end
    if first(k) == "each" then
      local from, to = false, program.item_name(k.p) and #k.p - 1 or #k.p
      each_name(P, some(k.p, 2, to), function(t, i, p) if t.v == v and not is(p[i - 1], ".") then from = true end end)
      for item in pairs(from and brings or {}) do if changed_in(P, k.kids, item) then return true end end
    end
  end
  return false
end
local NOT_NEEDED = set "with takes using and"
DO["teach"] = function(P, n, scope, here, out, _, rule)
  local line = n.line
  if not rule then oops(line, "`teach` stands on its own, not inside other lines.") end
  if not name_at(n.p, 2) then oops(line, ("Teach what? For example: `%s`"):format(word_at(n.p, 1).example)) end
  local w, params, fill = n.p[2].v, "", ""
  local h = here_for("word", here, { word = w })
  for i = 3, #n.p do
    local t, v = n.p[i], n.p[i].v
    if t.t == "name" and v ~= "and" then not_a_name(P, n, v) end
    if t.t == "name" and P.kinds[v] then
      oops(line, ("`%s` is a thing. Pick another name for this value."):format(v)) end
    if t.t ~= "name" or P.language[v] then
      oops(line, ("After `teach %s`, write names for the values it gets, like: `teach %s amount`"):format(w, w)) end
    if rawget(h.vars, v) then oops(line, ("`teach %s` has `%s` twice."):format(w, v)) end
    if NOT_NEEDED[v] and not program.names_in(P, n.kids, v) then
      right(line, ("Leave out `%s`: "):format(v), rewrite(P, line, { cut(n.p, i) })) end
    local x = lua_name(v)
    params = params .. ", " .. x; h.vars[v] = "set"
    -- `p.1 = 99` changes its own list, as `p += 99` does
    if changed_in(P, n.kids, v) then fill = fill .. ("%s = T.copy(%s) "):format(x, x) end
    -- told by someone who doesn't know how many it takes
    fill = fill .. ("if %s == nil then %s = T.nothing end "):format(x, x)
  end
  under(n)
  emit(out, line, ("T.make_word(%s, %q, function(me%s) %s")
    :format(scope == P.main and "nil" or "kind", w, params, fill))
  body(P, n.kids, scope, h, out, line)
  endless(P, n, scope)
  emit(out, last_line(n), "end)")
end

-- ---------------------------------------------------------------- doing a word
-- a word that brings a thing: its first value names the thing, which now waits for this
local function brings(P, n, i, w, by)
  local t = n.p[i]
  if not w.makes or not t then return end
  local thing = t.v
  if t.t == "number" and name_at(n.p, i + 1) then
    oops(n.line, ("For %s of them: `repeat %s`, and under it, moved in, `%s %s`.")
      :format(thing, thing, n.p[i - 1].v, n.p[i + 1].v)) end
  if not P.kinds[thing] and thing ~= "it" then
    local taught = meaning.taught_not_thing(P, thing)
    if taught then oops(n.line, taught) end
    local slip, others = near(thing, P.kinds)
    oops(n.line, ("There is no thing called `%s`.%s"):format(thing, mean(slip, others)), slip) end
  P.made[thing] = P.made[thing] or {}
  P.made[thing][by] = true
end
-- the words `tell` may mean. Which one is only known while it runs
local function could_be(P, n, k, w)
  local could, words, main_words = {}, P.app.words, P.main.words
  if k then could[1] = k.words[w] else for _, x in ipairs(P.order) do could[#could + 1] = x.words[w] end end
  if main_words[w] and not (k and could[1]) then could[#could + 1] = main_words[w] end
  if words[w] and not words[w].value and #could == 0 then could[1] = words[w] end
  if #could > 0 then return could end
  local all = {}
  for _, x in pairs(k and { k } or P.kinds) do for v in pairs(x.words) do all[v] = true end end
  local who = k and "No `" .. n.p[2].v .. "`" or "Nothing here"
  local slip, others
  if not words[w] then slip, others = near(w, all, main_words, words) end
  oops(n.line, ("%s knows how to `%s`.%s To teach it: `teach %s`"):format(who, w, mean(slip, others), w), slip)
end
DO["tell"] = function(P, n, scope, here, out)
  local p, line = n.p, n.line
  if not p[2] then oops(line, ("Tell who? For example: `%s`"):format(word_at(p, 1).example)) end
  if #n.kids > 0 and not p[3] then
    local who, _, facts = value(P, { p[2] }, 1, line, scope, here)
    note(out, facts)
    return about(P, n, here, out, "T.about(" .. who, here.at_start)
  end
  plain_line(n)
  local who, i, about_who = values.value_at(P, p, 2, line, scope, here)
  local k, w = P.kinds[p[2].v], p[i]
  if not w then
    oops(line, say("Tell `%s` to do what?%s", p[2].v,
      k and say(" `%s` is a thing. %s", p[2].v, meaning.to_teach(P, p[2].v)) or "")) end
  if w.v == "to" and p[i + 1] and not P.main.words.to then
    right(line, "No `to` needed: ", rewrite(P, line, { cut(p, i) })) end
  if w.t ~= "name" then oops(line, "After who you tell comes a word, like: `tell door open`") end
  P.asked[w.v] = true
  local could, app_word = could_be(P, n, k, w.v), P.app.words[w.v]
  local by_app = could[1] == app_word
  if by_app and app_word.under then oops(line, app_word.goes_under) end
  local args, facts = values.values(P, p, i + 1, line, scope, here, by_app and app_word or nil)
  local fits = false
  for _, x in ipairs(could) do if #args >= (x.least or 0) and #args <= (x.most or #args) then fits = true end end
  if not fits then values.counted(P, line, w.v, could[1], #args) end
  if by_app then
    brings(P, n, i + 1, app_word, k and k.name or P.main.name)
    giving.changes(P, out, k, app_word, here, n)
  end
  note(out, about_who)
  emit(out, line, ("T.send(%s, %q%s)"):format(who, w.v, #args > 0 and ", " .. table.concat(args, ", ") or ""), facts)
  out.did = true
end

-- `say "I am " age " years old"`. With one text in it, where the word takes other values too, they may be those
local function in_one(P, n, w)
  local p, r, texts = n.p, "", 0
  for _, t in ipairs(p) do if t.t == "text" then texts = texts + 1 end end
  if texts < 2 and w.wants[#w.wants] ~= "text" then return end
  for i = 2, #p do
    local t = p[i]
    if t.t ~= "text" and t.t ~= "number" and not (t.t == "name" and not P.language[t.v] and not P.app.words[t.v]) then
      return
    end
    local typed = raw(P, n.line, p, i, i)
    local s = t.t == "text" and t.v or t.t == "number" and typed or "{" .. typed .. "}"
    r = r .. ((r == "" or r:find("%s$") or s:find("^[%s,.!?]")) and "" or " ") .. s
  end
  right(n.line, "One text can hold all of it: ", raw(P, n.line, p, 1, 1) .. ' "' .. r .. '"')
end
-- Tell's words that begin alike: `hello` isn't a slip of `tell`
local function meant(P, a)
  local r = {}
  for w in pairs(P.language) do
    if w:sub(1, 1) == a:sub(1, 1) or w:sub(1, 2) == a:sub(2, 2) .. a:sub(1, 1) then r[w] = true end
  end
  return r
end
local function no_beginning(line, what)
  oops(line, ("A line starts with a word that does something, and this one starts with %s."):format(what))
end
local function no_word(P, n, scope, here)                            -- nobody knows the word this line begins with
  local p, line, a, app, main = n.p, n.line, first(n), P.app, P.main
  local maker = P.maker
  if P.kinds[a] then                                                 -- `cat jump` was told before
    local bring = maker and #p == 1 and ("To bring one, write `%s %s`. "):format(maker, a) or ""
    oops(line, say("`%s` is a thing, so it does nothing here. %s%s", a, bring, meaning.to_teach(P, a))) end
  if a == "me" and is(p[2], ".") and name_at(p, 3) then
    right(line, "What a thing does itself goes without `me`: ", raw(P, line, p, 3, #p)) end
  if P.language[a] then no_beginning(line, "`" .. a .. "`") end      -- `it x`: Tell knows it, but not here
  if app.hints[a] then oops(line, ("There is no word `%s`. %s"):format(a, app.hints[a])) end
  -- a value every thing has is no slip: `pan 1 =` isn't about `tan`
  local slip, others
  if not app.settings[a] then slip, others = near(a, scope.words, main.words, app.words, meant(P, a)) end
  if #p == 2 and p[2].t == "number" and not p[2].unit and not slip then
    right(line, ("There is no word `%s`. To give a value, write "):format(a),
      raw(P, line, p, 1, 1) .. " = " .. raw(P, line, p, 2, 2)) end
  if #p == 1 and here.top and #n.kids == 0 then
    local close, as_close = near(a, main.words, app.words, meant(P, a))
    oops(line, ("There is no word `%s`.%s If it is a thing, put its lines under it, moved in.")
      :format(a, mean(close, as_close)), close) end
  if not slip and #p == 1 and #n.kids > 0 then                       -- `tubetop` with its lines, inside another thing
    local bring = maker and (" To bring one from here, write `%s %s` on this line."):format(maker, a) or ""
    oops(line, ("If `%s` is a thing, it goes to the left edge with its lines, or straight into another thing.%s")
      :format(a, bring))
  end
  oops(line, ("There is no word `%s`.%s"):format(a, mean(slip, others)), slip)
end
local function command(P, n, scope, here, out)
  local p, line, t = n.p, n.line, n.p[1]
  if t.t ~= "name" then
    no_beginning(line, t.t == "text" and '"' .. t.v .. '"' or "`" .. t.v .. (t.unit or "") .. "`") end
  local a = t.v
  local w = meaning.word_of(P, scope, a)
  if not w then no_word(P, n, scope, here) end
  -- `screen.size`: which parts there are comes first
  if w.parts and is(p[2], ".") then value(P, p, 1, line, scope, here) end
  if w.value and not w.taught and not w.by_name then
    local like = (w.example or ""):match("(%S+ = )" .. a) or "x = "
    right(line, ("`%s` is a value. Use it somewhere, like: "):format(a), like .. raw(P, line, p, 1, #p)) end
  brings(P, n, 2, w, scope.name)
  giving.changes(P, out, scope, w, here, n)
  local args, facts = values.values(P, p, 2, line, scope, here, w)
  if program.takes_text(w) and w.most and (w.least or 0) < 2 and #args > w.most then in_one(P, n, w) end
  values.counted(P, line, a, w, #args)
  if w.under and not here.on and not here.word then oops(line, w.goes_under) end
  local given = #args > 0 and ", " .. table.concat(args, ", ") or ""
  local call = ("T.call(%s, %q%s"):format(here.on and "on" or "me", a, given)
  if not w.taught then facts.words[a] = true end
  facts.did = facts.did or w.taught or w.makes
  if #n.kids == 0 then return emit(out, line, call .. ")", facts) end
  note(out, facts)
  if not (w.opens or w.makes) then plain_line(n) end
  if not w.opens then return about(P, n, here, out, "T.about(" .. call .. ")", false) end
  emit(out, line, call .. ", function(on)")
  body(P, n.kids, scope, here_for("opened", here), out, line)
  emit(out, last_line(n), "end)")
end

-- ---------------------------------------------------------------- lines one after another
local function needs_else(n) oops(n.line, "`try` needs an `else` after it, with what to do when it goes wrong.") end
-- does the line before this one end, and does this one get its turn?
local function after_last(n, last, out, rules)
  local a = first(n)
  if last.open_if and a ~= "else" then emit(out, last_line(last), "end"); last.open_if = nil end
  -- turned off, while its `try` still counts
  if last.open_try and (a ~= "else" or n.off and not last.off) then needs_else(last) end
  -- a `give` in it ends the word too, so this line hasn't got a turn then either
  local by, instead = ending(last), word_at(last.p, 1).to_end
  if not last.off and by ~= "itself" and by ~= "stop" and not (rules and is_rule(n)) then
    oops(n.line, say("This line never gets its turn: the `%s` on %s goes on forever.%s",
      first(last), { line = last.line },
      instead and " " .. instead or "")) end
end
local function one_line(P, n, scope, here, out, last, rules)
  local a = first(n)
  if n.line == P.guess then judge(P, n, scope, here) end
  every_line.check(P, n, scope, here)
  if name_at(n.p, 1) and DO[a] and sign_at(n.p) ~= 2 then
    if a == "if" then n.open_if = true end
    DO[a](P, n, scope, here, out, last, rules)
    if a == "else" and last then
      last.open_if, last.open_try = nil, nil
      if first(n, 2) ~= "if" then emit(out, last_line(n), "end") end
    end
  elseif sign_at(n.p) then
    plain_line(n)
    giving.give(P, n, scope, here, out)
  else command(P, n, scope, here, out) end
end
function block(P, nodes, scope, here, out, rules)
  for i, n in ipairs(nodes) do
    local a, last = first(n), nodes[i - 1]
    if not n.off then
      if last then after_last(n, last, out, rules) end
      one_line(P, n, scope, here, out, last, rules)
      if here.at_start and names.takes_time(P, n) then here = here_for("later", here) end
    else                                                             -- as if it weren't there, but checked
      -- the next `else` still belongs to the `if` above it
      local passes = a == "else" and last and last.open_if and (not last.off or last.passes)
      if last then after_last(n, last, out, rules) end
      one_line(P, n, scope, here, writer(P, true), last, rules)
      local following = nodes[i + 1]
      if passes then n.open_if, n.passes = true, true
      elseif not (following and following.off and first(following) == "else") then n.open_if, n.open_try = nil, nil end
    end
  end
  local z = nodes[#nodes]
  if z and z.open_if then emit(out, last_line(z), "end"); z.open_if = nil end
  if z and z.open_try then needs_else(z) end
end

-- ---------------------------------------------------------------- a whole scope
-- A thing: its rules are set first, then its own lines run from top to bottom. Line numbers must stay in order, so each
-- of the two fills lines of its own. So the rules are written first here too, and what happens at the start is only
-- asked about the others.
local function whole(P, nodes, scope)
  local here = here_for("scope", nil, { top = scope == P.main })
  local muted, rules, lines = scope.node and scope.node.off or false, {}, {}
  for _, n in ipairs(nodes) do
    if is_rule(n) then rules[#rules + 1] = n
    elseif not n.thing then lines[#lines + 1] = n end                -- the things come after the program's own lines
  end
  local rules_out, out = writer(P, muted), writer(P, muted)
  block(P, rules, scope, here, rules_out, true)
  block(P, lines, scope, here_for("first", here), out)
  scope.did = out.did
  return rules_out, out
end

return { DO = DO, whole = whole }
end
