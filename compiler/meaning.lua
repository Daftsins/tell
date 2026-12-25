-- What a name is at a place, and what is wanted there. Also what to say about a name nobody knows.
-- Takes P, and a place: p and i (the pieces and which one), the scope whose line it is, and `here`, what the lines
-- around it bring (here.lua). Gives answers and changes nothing; `word_of` alone notes in P.asked that somebody uses a
-- word. `hidden`, `stranger` and `goes_under` throw.
return function(need)
local language, letters, messages = need("language"), need("letters"), need("compiler/messages")
local elsewhere = need("compiler/elsewhere")
local reader, program = need("compiler/pieces"), need("compiler/program")
local near, mean, PART = letters.near, letters.mean, letters.PART
local oops, right, is, COMPARE = messages.oops, messages.right, reader.is, reader.COMPARE
local name_at, word_at, raw, rewrite, replace = program.name_at, program.word_at, program.raw, program.rewrite,
  program.replace

local AS_VALUE = {}                                                  -- those of Tell's words that stand for a value
for v, w in pairs(language) do if w.value then AS_VALUE[v] = true end end

-- ---------------------------------------------------------------- whose is it?
-- Whose value `v` is on a line of `scope`. The only place that says so: reading, writing, sorts, gates and doubts ask
-- it. Gives nothing if it is nobody's, or who has it, whose scope that is, and `at_first`: no line gives it, it is only
-- there because an app has such a setting. Then a thing or a word of that name comes before it.
--   "lines"    it begins in the lines around this one
--   "opened"   what a word like `fold` opened has it, for the lines under that word
--   "thing"    whoever does this line: the thing, and at the left edge the program itself or who does the word
--   "program"  the program
-- A setting there is only one of is the program's, also in a thing. The first look asks without `here`: then what
-- begins in the lines around it, and what a word opened, isn't known yet.
local function owner(P, v, scope, here)
  local main, setting = P.main, P.app.settings[v]
  local given = scope.vars[v] ~= nil
  if here and here.vars[v] then return "lines" end
  if setting and setting.whole then return "program", main, not (given or main.vars[v]) end
  if setting and here and here.on then return "opened", nil, not given end
  if scope ~= main and (given or setting) then return "thing", scope, not given end
  if main.vars[v] then return "program", main end
  if setting then return "thing", main, true end
end
-- Is `v` here a setting, which keeps its sort? At the left edge the name of one is a value of the person's own.
local function keeps_sort(P, v, scope, here)
  local who, whose = owner(P, v, scope, here)
  local setting = P.app.settings[v]
  return setting ~= nil
    and (setting.whole and who == "program" or who == "opened" or who == "thing" and whose ~= P.main)
end
-- a value every thing has: "number", "text", "yes or no", "time", "list", or the sort of a value of the app. And
-- whether it may be nothing
local function kind_of(P, v)
  local setting = P.app.settings[v]
  if setting then return setting.kind, setting.maybe end
end
local function is_value(P, v, scope, here) return here and here.vars[v] or scope.vars[v] or P.main.vars[v] end
local function mine(P, v, scope, here)                               -- something the person made
  return (is_value(P, v, scope, here) or P.kinds[v] or scope.words[v] or P.main.words[v]) and true or false
end
local function known(P, v, scope, here)
  local app = P.app
  return P.language[v] or mine(P, v, scope, here) or (app.words[v] or app.settings[v] or app.values[v]) ~= nil
    or P.choices[v] == true
end
-- `teach f amount`, `each coin c`: names that begin right here
local function introduces(p, i)
  return name_at(p, 1, "teach") or name_at(p, 1, "each") and i == #p and program.item_name(p)
end
local function unknown(P, p, i, scope, here)
  return name_at(p, i) and not known(P, p[i].v, scope, here) and not introduces(p, i) and not is(p[i - 1], ".")
end
local function word_of(P, scope, w) P.asked[w] = true; return scope.words[w] or P.main.words[w] or P.app.words[w] end
-- `tube.x` in one of its parts is its own tube, and `tubetop.x` in a tube its own part: things of one family find each
-- other. Gives the node (to_lua.lua), or nothing. count: `wheel.count`, how many of its own there are
local function family(P, v, scope, here, count)
  local k = P.kinds[v]
  if not k or here.on or k == scope or not scope.root or k.root ~= scope.root then return nil end
  return { k = "thing", v = v, kin = true, all = count and not k.vars.count or nil }
end

-- The thing that stands before the dot at `dot`, if that is sure: `cat.lives`, `me.lives` in the lines of a thing, and
-- `me.wheel.size`. In a word taught at the left edge nobody knows who `me` is, nor under a line that gives `me` another
-- meaning (here.on).
local function thing_before(P, p, dot, scope, here)
  if p[1].t ~= "name" then return nil end
  local k = P.kinds[p[1].v]
  if p[1].v == "me" and scope ~= P.main and not (here and here.on) then k = scope end
  for i = 2, dot - 1, 2 do
    k = k and is(p[i], ".") and name_at(p, i + 1) and P.kinds[p[i + 1].v .. PART .. k.name] or nil
  end
  return k
end

local function giving_words(words)
  local r = {}
  for w, x in pairs(words) do if x.value then r[w] = true end end
  return r
end
-- everything that could be meant where a value is wanted
local function values_here(P, scope, here)
  local locals, v = {}, here.vars
  while v do
    for w in pairs(v) do locals[w] = true end
    local m = getmetatable(v); v = m and m.__index
  end
  return locals, scope.vars, P.main.vars, P.kinds, giving_words(scope.words), giving_words(P.main.words),
    giving_words(P.app.words), P.app.settings, P.app.values, AS_VALUE
end

-- ---------------------------------------------------------------- what is wanted?
-- A text could stand here, a thing, a time, a list, a yes or no (`test`), or some value. Also where that is decided:
-- the word or sign to the left.
-- the word of the app at j gets this as its how many-th value? Then it knows what that is
local function by_word(w, p, j, i)
  if not w.wants then return "value" end                             -- it takes nothing
  local n, depth = 1, 0
  for k = j + 1, i - 1 do
    if is(p[k], ")") then depth = depth - 1 end
    if depth == 0 and p[k].t ~= "op" and not is(p[k - 1], ".") or depth == 0 and is(p[k], ")") then n = n + 1 end
    if is(p[k], "(") then depth = depth + 1 end
  end
  return w.wants[math.min(n, #w.wants)] or "value"
end
local function wanted(P, p, i, scope)
  local depth, main, app = 0, P.main, P.app
  for j = i - 1, 1, -1 do
    local t = p[j]
    if is(t, ")") then depth = depth + 1 elseif is(t, "(") then depth = math.max(0, depth - 1)
    elseif depth > 0 then
    elseif t.t == "op" and (t.v == "=" or t.v:find("^[-+*/^]=$")) then return "text", j
    elseif t.t == "op" and COMPARE[t.v] then return "value", j
    elseif t.t == "name" and not is(p[j - 1], ".") then
      local v = t.v
      if v == "is" then return "text", name_at(p, j + 1, "not") and j + 1 < i and j + 1 or j end
      local says = word_at(p, j).wants
      if says then return says, j end
      if scope.words[v] or main.words[v] then return "text", j end
      if app.words[v] and not (scope.vars[v] or main.vars[v] or P.kinds[v])
        and not (j == 2 and name_at(p, 1, "tell")) then
        return by_word(app.words[v], p, j, i), j end
    end
  end
  return "value", 0
end
local function is_test(p)                                            -- `if …`, `else if …`, `repeat while …`
  local w = word_at(p, 1)
  return (w.followed_by and word_at(p, 2) or w).wants == "test"
end

-- ---------------------------------------------------------------- a text without its quotes
local function text_end(p, i)                                        -- how far the quotes reach
  local depth, j, test = 0, i, is_test(p)
  while p[j + 1] do
    local t = p[j + 1]
    if t.t == "text" or test and (t.t == "op" and (COMPARE[t.v] or t.v == "=")
      or t.t == "name" and (t.v == "and" or t.v == "or" or t.v == "is")) then break end
    if is(t, "(") then depth = depth + 1 elseif is(t, ")") then if depth == 0 then break end depth = depth - 1 end
    j = j + 1
  end
  return j
end
local function names_and_commas(p, i, j)                             -- `red, blue, green`
  for k = i, j do
    if (k - i) % 2 == 0 and not name_at(p, k) or (k - i) % 2 == 1 and not is(p[k], ",") then return false end
  end
  return j > i
end
-- the line with quotes around the text that begins at i
local function in_quotes(P, p, i, line, scope, here)
  local _, g = wanted(P, p, i, scope)
  local j, language = text_end(p, i), P.language
  -- each has its own quotes
  if (p[g].t == "op" or p[g].v == "is" or p[g].v == "not") and names_and_commas(p, g + 1, j) then
    local edits = {}
    for k = g + 1, j, 2 do
      if not mine(P, p[k].v, scope, here) and not language[p[k].v] then
        edits[#edits + 1] = replace(p, k, k, '"' .. raw(P, line, p, k, k) .. '"') end
    end
    return rewrite(P, line, edits)
  end
  while i - 1 > g and (name_at(p, i - 1) and language[p[i - 1].v]
    or p[i].t == "bad" and p[i - 1].t ~= "text" and p[i - 1].t ~= "op") do i = i - 1 end
  return rewrite(P, line, { replace(p, i, j, '"' .. raw(P, line, p, i, j):gsub('"', "") .. '"') })
end
-- the pieces from i on belong on a line of their own
local function goes_under(P, n, i, from)
  local p = n.p
  right(n.line, ("What `%s` does goes on a line of its own under it, moved in: "):format(program.first(n)),
    rewrite(P, n.line, { program.cut(p, i, #p) }), nil, raw(P, n.line, p, from, #p))
end
-- `sqrt 9`, `max bag`: a word of another language with its value
local function with_value(P, p, i, scope, here)
  local q = p[i + 1]
  return P.app.hints[p[i].v] and q
    and (q.t == "number" or is(q, "(") or name_at(p, i + 1) and mine(P, q.v, scope, here)) and true or false
end

-- ---------------------------------------------------------------- what to say about a name
-- without `teach`, the lines under a name are a thing
local function to_teach(P, a)
  return messages.say("If it's something to do, write `teach %s` on %s.", a, { line = P.kinds[a].node.line })
end
-- a word was taught, and here it is meant as a thing
local function taught_not_thing(P, v)
  local w = P.main.words[v]
  return w and messages.say("`%s` is taught on %s, so it's something to do. If it's a thing, leave out `teach` there.",
    v, { line = w.line })
end
local function hidden(P, p, i, line, scope, here)                    -- `when key space` with a thing called `key`
  local v = name_at(p, i) and p[i].v
  if not v or not P.app.words[v] or scope.words[v] or P.main.words[v] or is(p[i - 1], ".") then return end
  local what = is_value(P, v, scope, here) and "value" or P.kinds[v] and "thing"
  if not what then return end
  oops(line, ("Here `%s` is your own %s, so the word `%s` can't be used. Give your %s another name.")
    :format(v, what, v, what))
end
local function always(P, v)                                          -- what a value every thing has can be
  local kind, start = kind_of(P, v), P.app.settings[v].start
  if kind == "yes or no" then return "`yes` or `no`" end
  if kind == "time" or kind == "list" then return "a " .. kind end
  local all = {}
  for w, x in pairs(P.app.values) do if x.sort == kind then all[#all + 1] = "`" .. w .. "`" end end
  table.sort(all)
  local like = #all > 0 and table.concat(all, ", ") or "like `" .. tostring(start.name) .. "`"
  return ("a %s: %s"):format(kind, like)
end
local function of_outer(P, p, i, line, scope)                        -- it belongs to a thing around this one
  local v, o = p[i].v, scope.outer
  while o do
    if o.vars[v] then
      right(line, ("`%s` belongs to `%s`: "):format(v, o.name),
        rewrite(P, line, { replace(p, i, i, o.shown .. "." .. raw(P, line, p, i, i)) })) end
    o = o.outer
  end
end
-- a name nobody knows, where a value is wanted. choices: the names that the word it stands behind takes
local function stranger(P, p, i, line, scope, here, in_text, choices)
  local v, app, after = p[i].v, P.app, p[i + 1]
  hidden(P, p, i - 1, line, scope, here)
  local want, g = wanted(P, p, i, scope)
  local w = not in_text and g == i - 1 and p[g] and p[g].t == "name" and app.words[p[g].v]
  local says = w and want == "text" and not with_value(P, p, i, scope, here)      -- `print middle`: that is a text
  if in_text then want = "value" end
  if is(after, ".") then want = "thing" end
  local theirs = elsewhere.told(v)
  if theirs and (want ~= "text" or elsewhere.word(v).value) then oops(line, theirs) end
  of_outer(P, p, i, line, scope)
  local none = ("There is no `%s` here."):format(v)
  if app.hints[v] and not says then oops(line, none .. " " .. app.hints[v]) end
  local slip, others = near(v, choices or {}, values_here(P, scope, here))
  if slip then oops(line, none .. mean(slip, others), slip) end
  if after and (after.t == "text" and after.gap or is(after, "(") and not after.gap) then
    oops(line, ("There is no word `%s` here."):format(v)) end
  local gets = program.sign_at(p); gets = gets and p[gets - 1].v
  local kind = gets and kind_of(P, gets)
  if want == "text" and kind == "number" then
    oops(line, ("%s `%s` is always a number, so give `%s` one first, like: `%s = 5`"):format(none, gets, v, v)) end
  if want == "text" and kind and kind ~= "text" then
    oops(line, ("%s `%s` is always %s."):format(none, gets, always(P, gets))) end
  if want == "text" then
    right(line, none .. " If it's text, it needs quotes: ", in_quotes(P, p, i, line, scope, here)) end
  if want == "thing" then oops(line, none .. " If it's a thing, give it lines of its own first.") end
  local compared = after and after.t == "op" and (COMPARE[after.v] or ("+-*/^"):find(after.v, 1, true))
  local like = want == "time" and "2s" or want == "list" and "1, 2" or want == "test" and not compared and "no" or "5"
  oops(line, ("%s Give it a value first, like: `%s = %s`"):format(none, v, like))
end

return { AS_VALUE = AS_VALUE, owner = owner, keeps_sort = keeps_sort, kind_of = kind_of, mine = mine,
  known = known, introduces = introduces, unknown = unknown, word_of = word_of, family = family,
  thing_before = thing_before, giving_words = giving_words,
  values_here = values_here, wanted = wanted, is_test = is_test, text_end = text_end, in_quotes = in_quotes,
  with_value = with_value, to_teach = to_teach, taught_not_thing = taught_not_thing, hidden = hidden,
  stranger = stranger, goes_under = goes_under }
end
