-- A line that surely is wrong, as a whole: is it a way of writing people bring from elsewhere? Each part knows one such
-- way. Takes P, a line `n`, its scope and `here` (see here.lua). Gives nothing back and changes nothing, or throws a
-- mistake, nearly always with the line put right. These are guesses, so it is only asked about a line that surely is
-- wrong: then it can never refuse a right program. What is wrong on any line stands in every_line.lua.
return function(need)
local letters, messages, meaning = need("letters"), need("compiler/messages"), need("compiler/meaning")
local reader, program, every_line = need("compiler/pieces"), need("compiler/program"), need("compiler/every_line")
local set, lower, character, near = letters.set, letters.lower, letters.character, letters.near
local elsewhere, advice, parts, code = need("compiler/elsewhere"), need("compiler/advice"), need("parts"), messages.code
local oops, right, is, COMPARE, OWN = messages.oops, messages.right, reader.is, reader.COMPARE, reader.OWN
local raw, rewrite, cut, instead = program.raw, program.rewrite, program.cut, program.instead
local replace, before, after = program.replace, program.before, program.after
local first, name_at, sign_at, opens = program.first, program.name_at, program.sign_at, program.opens
local mine, known, unknown, wanted = meaning.mine, meaning.known, meaning.unknown, meaning.wanted
local is_test, text_end, in_quotes, with_value = meaning.is_test, meaning.text_end, meaning.in_quotes,
  meaning.with_value
local AS_VALUE = meaning.AS_VALUE

local ARTICLE = set "a an the"
-- ---------------------------------------------------------------- signs that look like another one
local SPACE = { ["\194\160"] = " ", ["\226\128\175"] = " ", ["\227\128\128"] = " ", ["\226\128\139"] = "" }
local DASH = { ["\226\128\148"] = true, ["\226\128\147"] = true, ["\226\128\149"] = true }
local QUOTE = { ["'"] = "'", ["`"] = "`", ["\194\180"] = "\194\180" }
for _, q in ipairs { "\226\128\156", "\226\128\157", "\226\128\158", "\194\171", "\194\187" } do QUOTE[q] = "double" end
for _, q in ipairs { "\226\128\152", "\226\128\153" } do QUOTE[q] = "single" end

local function other_quotes(P, n)
  local p, edits, from = n.p, {}, 1
  for i, t in ipairs(p) do
    local q = t.t == "bad" and QUOTE[t.v]
    if q and t.from >= from and (i == 1 or t.gap or not name_at(p, i - 1)) then
      -- the quote that ends it: of the same sort, with no letter right after it
      local k, last = t.to + 1, nil
      while k <= #n.text do
        local c = character(n.text, k)
        local _, letter = character(n.text, k + #c)
        if (QUOTE[c] == q or c == '"') and not letter then last = k break end
        k = k + #c
      end
      local to = last and last + #character(n.text, last) - 1 or p[#p].to
      edits[#edits + 1] = { t.from, to, '"' .. n.text:sub(t.to + 1, last and last - 1 or to):gsub('"', "'") .. '"' }
      from = to + 1
    end
  end
  if #edits > 0 then right(n.line, "Text needs straight double quotes: ", rewrite(P, n.line, edits)) end
end
-- spaces that aren't plain, a note after a long dash, other quotes
local function strange_signs(P, n)
  local p, edits = n.p, {}
  for i, t in ipairs(p) do if t.t == "bad" and SPACE[t.v] then edits[#edits + 1] = replace(p, i, i, SPACE[t.v]) end end
  if #edits > 0 then
    right(n.line, "This line has a space that isn't a plain one. Type it again: ", rewrite(P, n.line, edits)) end
  for i, t in ipairs(p) do
    local dash = t.t == "bad" and DASH[t.v]
    if dash and p[i + 1] and p[i + 1].t == "number" and i > 1 or t.t == "bad" and t.v == "\226\136\146" then
      right(n.line, "Write a plain `-`: ", rewrite(P, n.line, { replace(p, i, i, "-") })) end
    local slashes = is(t, "/") and is(p[i + 1], "/") and t.tight and (i == 1 or t.gap)
    if dash or slashes or t.t == "bad" and t.v == "#" and (i == 1 or t.gap) then
      local to = slashes and p[i + 1].to or t.to
      local line, note = i > 1 and n.text:sub(p[1].from, t.from - 1) or "", n.text:sub(to + 1):gsub("^%s+", "")
      right(n.line, "A note starts with two dashes: ", line .. "-- " .. note:gsub("%s+$", ""))
    end
  end
  other_quotes(P, n)
end

-- ---------------------------------------------------------------- texts
local TEXTY = set ": ; { } [ ] ' ! ? & | \\ $ @ #"
local BRACKETS = set "[ ] { }"
-- do the pieces i to j belong together as one text?
local function is_text(P, p, i, j, g, sign, scope, here)
  local count, together, typos, vars = 0, sign, true, P.main.vars
  local list = p[g].t == "op" or p[g].v == "is" or p[g].v == "not"
  for k = i, j do
    local t = p[k]
    if unknown(P, p, k, scope, here) then
      local before_known = ARTICLE[t.v] and name_at(p, k + 1) and not unknown(P, p, k + 1, scope, here)
        and not P.language[p[k + 1].v]
      if not before_known then count = count + 1; if count > 1 then together = true end end
      if not near(t.v, here.vars, scope.vars, vars) then typos = false end
    elseif t.t == "bad" and not t.unit then together, typos = true, false; count = count + 1
    elseif t.t == "op" and not (list and t.v == ",") and t.v ~= "," and t.v ~= "." and t.gap and count < 2 then
      break end
  end
  return together and not (typos and count > 0)
end
local function texts(P, n, scope, here, only_first)                  -- `print hello world`
  local p, list_open = n.p, false
  for i = 2, #p do
    local t, next_one = p[i], p[i + 1]
    local strange = unknown(P, p, i, scope, here) and not is(next_one, ".") and not is(p[i - 1], ".")
    if strange and p[i - 1].t == "number" and every_line.TIME_WORDS[t.v] then strange = false end
    local sign = t.t == "bad" and not t.unit and not t.open and (TEXTY[t.v] or #t.v > 1 and not elsewhere.sign(t.v))
    if t.t == "bad" and (t.v == "[" or t.v == "{") and (is(p[i - 1], "=") or not t.gap
      or next_one and (next_one.t == "number" or next_one.t == "text")) then list_open = true end
    if list_open and BRACKETS[t.v] then sign = false end             -- a list or an item, as other languages write them
    if strange and is(next_one, "(") and not next_one.gap then return end
    if strange or sign then
      local want, g = wanted(P, p, i, scope)
      if want ~= "text" or only_first and g ~= i - 1 or strange and with_value(P, p, i, scope, here) then return end
      if is_text(P, p, i, text_end(p, i), g, sign, scope, here) then
        right(n.line, "Text needs quotes: ", in_quotes(P, p, i, n.line, scope, here)) end
      return
    end
  end
end
-- ---------------------------------------------------------------- numbers and measures in words
local SMALL = { zero = 0, one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7, eight = 8, nine = 9,
  ten = 10 }
local MEASURE = set "pixel pixels px step steps point points"
local OF = {}                                                        -- `first bag` is `bag.first`
for _, sort in ipairs { parts.list, parts.text } do for v in pairs(sort) do OF[v] = true end end
local function word_for_number(P, p, i, line, scope, here)           -- `three`, `50 percent`, `50 pixels`, `first bag`
  local v, back = p[i].v, p[i - 1]
  local want, g = wanted(P, p, i, scope)
  if SMALL[v] and back.t == "op" and ("+-*/^"):find(back.v, 1, true) then want, g = "value", i - 1 end
  if v == "percent" and back.t == "number" then
    right(line, "A part of a hundred is one piece: ", rewrite(P, line, { { back.to + 1, p[i].to, "%" } })) end
  if v == "of" and back.unit == "%" and p[i + 1] then
    right(line, "A part of something is `*`: ", rewrite(P, line, { instead(p, i, i, "*") })) end
  if SMALL[v] and g == i - 1 and (want ~= "text" or is(p[g], "=") and i == #p) then
    right(line, "Write a number with digits: ", rewrite(P, line, { replace(p, i, i, tostring(SMALL[v])) })) end
  if MEASURE[v] and back.t == "number" and (want ~= "text" or is(p[g], "=")) then
    right(line, ("Leave out `%s`: "):format(v), rewrite(P, line, { cut(p, i) })) end
  local j = name_at(p, i + 1, "of") and i + 2 or i + 1
  if OF[v] and name_at(p, j) and mine(P, p[j].v, scope, here) and not is(back, ".") and not is(p[j + 1], ".") then
    right(line, "That comes after a dot: ",
      rewrite(P, line, { replace(p, i, j, raw(P, line, p, j, j) .. "." .. v) })) end
end
local function commas(P, n)                                          -- `list = 1 2 3` has none, `teach f a, b` too many
  local p, line, edits, last = n.p, n.line, {}, #n.p
  if is(p[2], "=") and name_at(p, 1) and p[4] then
    local plain_ones = true
    for k = 3, last do
      if p[k].t ~= "number" and p[k].t ~= "text" then plain_ones = false end
      if k < last then edits[#edits + 1] = after(p, k, ",") end
    end
    if plain_ones then right(line, "A list has commas: ", rewrite(P, line, edits)) end
  end
  if p[1].v == "teach" then
    edits = {}
    for k = 3, last do if is(p[k], ",") then edits[#edits + 1] = replace(p, k, k, p[k].tight and " " or "") end end
    if #edits > 0 then right(line, "No commas needed: ", rewrite(P, line, edits)) end
  end
end
-- `three times`, `50 pixels`, `first bag`, `player touches coin`
local function in_words(P, n, scope, here)
  local p, line, last, kinds = n.p, n.line, #n.p, P.kinds
  if last > 3 and name_at(p, last, "times") and p[last - 1].t == "number" and not p[last - 1].unit
    and unknown(P, p, last, scope, here) and #n.kids == 0 and not opens(n) and p[last - 2].t ~= "op" then
    local times, rest = raw(P, line, p, last - 1, last - 1), raw(P, line, p, 1, last - 2)
    right(line, "To do it more than once: ", "repeat " .. times, nil, rest)
  end
  for i = 2, last do if unknown(P, p, i, scope, here) then word_for_number(P, p, i, line, scope, here) end end
  commas(P, n)
  every_line.text_in_text(P, n, scope, here)
  local i = p[1].v == "else" and 3 or 2
  local w = is_test(p) and name_at(p, i) and name_at(p, i + 1) and P.app.words[p[i + 1].v]
  local who = p[i] and p[i].v
  if w and w.value and not w.gives_new and not mine(P, p[i + 1].v, scope, here)
    and (kinds[who] or who == "it" and not here.it) then
    local k, fix = kinds[who], rewrite(P, line, { cut(p, i) })
    right(line, (k and k ~= scope)
      and ("Only `%s` itself can ask that. Put it with the lines of `%s`: "):format(who, who)
      or "The lines of a thing are about that thing already: ", fix)
  end
end

-- ---------------------------------------------------------------- giving a value
local function has_sign(P, p, i, j, signs)                           -- one of these signs, outside brackets
  local depth = 0
  for k = i, j do
    if is(p[k], "(") then depth = depth + 1 elseif is(p[k], ")") then depth = depth - 1
    elseif depth == 0 and k > i and (p[k].t == "op" or p[k].t == "name" and P.language[p[k].v]) and signs[p[k].v] then
      return true end
  end
  return false
end
local GAVE, ADDED, TAKEN = "To give a value, write ", "To add to a value, write ", "To take from a value, write "
local CHANGED = "To change a value, write "
-- with these signs in it `score - 1 + 2` isn't `score -= 1 + 2`
local COUNTS = { { "+", ADDED, set "< > <= >= = and or is has ," },
  { "-", TAKEN, set "+ - < > <= >= = and or is has ," },
  { "*", CHANGED, set "+ - < > <= >= = and or is has ," }, { "/", CHANGED, set "+ - * / < > <= >= = and or is has ," } }
local GIVE, TO, BY, FROM = set "set change let var local const put", set "to = as be :=", set "by", set "from"
local ADD, TAKE, ADD_TO = set "add increase raise", set "subtract decrease lower reduce take remove", set "to"
local ADDS, BECOMES, IS_TO = set "add push append insert", set "is to = == equals becomes :=", set "is to ="
local function find(p, what, from) for k = from, #p do if p[k].t ~= "text" and what[p[k].v] then return k end end end

local function giving_verb(P, n, scope, here)                        -- `set score to 5`, `add 1 to score`
  local p, line, v, app = n.p, n.line, n.p[1].v, P.app
  local function said(i, j) return raw(P, line, p, i, j or #p) end
  if GIVE[v] and not mine(P, v, scope, here) and not app.words[v] and name_at(p, 2) then
    local by, to = find(p, BY, 3), find(p, TO, 3)
    if v == "change" and by and p[by + 1] then right(line, ADDED, said(2, by - 1) .. " += " .. said(by + 1)) end
    if to and p[to + 1] then right(line, GAVE, said(2, to - 1) .. " = " .. said(to + 1)) end
    if #p == 3 then right(line, GAVE, said(2, 2) .. " = " .. said(3, 3)) end
    if #p == 2 then right(line, GAVE, said(2, 2) .. " = 0") end
  end
  if (ADD[v] or TAKE[v]) and not mine(P, v, scope, here) and p[2] then
    local sign, lead = ADD[v] and " += " or " -= ", ADD[v] and ADDED or TAKEN
    local to, by = find(p, ADD[v] and ADD_TO or FROM, 3), find(p, BY, 3)
    if to and p[to + 1] and unknown(P, p, to, scope, here) then
      right(line, lead, said(to + 1) .. sign .. said(2, to - 1)) end
    if by and p[by + 1] and not app.words[v] then right(line, lead, said(2, by - 1) .. sign .. said(by + 1)) end
    if #p == 2 and name_at(p, 2) and not app.words[v] then right(line, lead, said(2, 2) .. sign .. "1") end
  end
end
-- `door open`, `score: 5`, `bag.add 5`, `player color blue`
local function giving_to(P, n, scope, here, thing)
  local p, line, v, app, kinds = n.p, n.line, n.p[1].v, P.app, P.kinds
  local function said(i, j) return raw(P, line, p, i, j or #p) end
  if thing and p[2] and (name_at(p, 2) or is(p[2], ".") and name_at(p, 3)) then
    local k = is(p[2], ".") and 3 or 2
    local w = p[k].v
    if kinds[v].words[w] or P.main.words[w] or app.words[w] and program.does(app.words[w]) then
      right(line, ("To tell `%s` something, start with `tell`: "):format(v), "tell " .. said(1, 1)
        .. " " .. said(k)) end
  end
  if unknown(P, p, 1, scope, here) and p[3] and #n.kids == 0 and not elsewhere.told(v)
    and (p[2].t == "bad" and (p[2].v == "==" or p[2].v == ":") or name_at(p, 2, "is")) then
    right(line, GAVE, said(1, 1) .. " = " .. said(3)) end
  local how = is(p[2], ".") and name_at(p, 3) and not thing and mine(P, v, scope, here) and p[4]
    and (ADDS[p[3].v] and "+" or p[3].v == "remove" and "-")
  if how then
    local a, b = 4, #p
    if is(p[4], "(") and is(p[b], ")") and b > 5 then a, b = 5, b - 1 end
    right(line, how == "+" and ADDED or TAKEN, said(1, 1) .. " " .. how .. "= " .. said(a, b))
  end
  if thing and name_at(p, 2) and p[3] and (kinds[v].vars[p[2].v] or app.settings[p[2].v]) then
    local k = p[3].t ~= "text" and IS_TO[p[3].v] and 4 or 3
    if p[k] then right(line, GAVE, said(1, 1) .. "." .. said(2, 2) .. " = " .. said(k)) end
  end
end
local LIKE = { time = "2s", list = "1, 2" }
local LIKELY = { "number", "text", "yes or no", "time", "list" }     -- of several, the plainest first
local function likely(P, v)                                         -- of a setting, or nothing
  for _, kind in ipairs(P.app.settings[v] and LIKELY or {}) do if meaning.may_be(P, v, kind) then return kind end end
  return P.app.settings[v] and "a sort"
end
-- `score + 1`, `score is 5`, `player.x: 5`, or `score` alone
local function giving_after(P, n, scope, here, thing)
  local p, line, v, app = n.p, n.line, n.p[1].v, P.app
  -- the last piece of what gets the value: `score`, `player.x`
  local j = 1
  if is(p[2], ".") and p[3] and (p[3].t == "name" or p[3].t == "number") then j = 3 elseif thing then return end
  if not (mine(P, v, scope, here) or app.settings[v]) then return end
  local target, t = raw(P, line, p, 1, j), p[j + 1]
  local kind = likely(P, p[j].v)
  if not t and kind and kind ~= "number" and kind ~= "text" then
    local start = app.settings[p[j].v].start
    local other = kind == "yes or no" and (start and "no" or "yes") or LIKE[kind] or start.name or "nothing"
    oops(line, ("`%s` is a value. To change it: `%s = %s`"):format(target, target, other)) end
  if not t then
    oops(line, messages.say("%s is a value. To change it: %s, or %s", code(target), code(target .. " = 5"),
      code(target .. " += 1"))) end
  if t.t == "bad" and t.v == "++" then right(line, ADDED, target .. " += 1") end
  for _, x in ipairs(COUNTS) do if is(t, x[1]) and p[j + 2] then
    if has_sign(P, p, j + 2, #p, x[3]) then right(line, GAVE, target .. " = " .. raw(P, line, p, 1, #p)) end
    right(line, x[2], target .. " " .. x[1] .. "= " .. raw(P, line, p, j + 2, #p))
  end end
  local k = j + 1
  if name_at(p, k, "is") and name_at(p, k + 1, "equal") and name_at(p, k + 2, "to") then k = k + 3
  elseif t.t ~= "text" and BECOMES[t.v] then k = k + 1
  elseif t.t == "bad" and t.v == ":" then k = k + (is(p[k + 1], "=") and 2 or 1) end
  for i = k, #p - 1 do if is(p[i], "=") then                         -- `pan pan = 0`
    right(line, "Only one name goes before `=`: ", target .. " = " .. raw(P, line, p, i + 1, #p)) end end
  if p[k] and (k > j + 1 or t.t ~= "op") then right(line, GAVE, target .. " = " .. raw(P, line, p, k, #p)) end
end
local function giving(P, n, scope, here)
  local p, line, main = n.p, n.line, P.main
  local v = name_at(p, 1) and p[1].v
  if #p == 3 and p[1].t == "number" and is(p[2], "=") and name_at(p, 3) and not P.language[p[3].v] then
    right(line, "The name goes first: ", raw(P, line, p, 3, 3) .. " = " .. raw(P, line, p, 1, 1)) end
  if v and is(p[2], ",") and sign_at(p) == nil and p[3] and not P.language[v] then
    for _, t in ipairs(p) do if is(t, "=") then oops(line, "One line gives one value. Write a line for each.") end end
  end
  if not v or sign_at(p) == 2 or is(p[2], ".") and sign_at(p) then return end
  giving_verb(P, n, scope, here)
  if scope.words[v] or main.words[v] or P.app.words[v] then return end
  local thing = P.kinds[v] and not here.vars[v]
  giving_to(P, n, scope, here, thing)
  giving_after(P, n, scope, here, thing)
end

-- ---------------------------------------------------------------- tests
-- what people write for these, from other languages and from plain English
local TESTS = { { "is not equal to", "is not" }, { "is equal to", "is" }, { "is equal", "is" },
  { "is the same as", "is" }, { "does not equal", "is not" },
  { "is not greater than", "<=" }, { "is not more than", "<=" }, { "is not less than", ">=" },
  { "is greater than or equal to", ">=" }, { "is more than or equal to", ">=" }, { "is less than or equal to", "<=" },
  { "is at least", ">=" }, { "is at most", "<=" }, { "equals", "is" }, { "equal to", "is" }, { "contains", "has" },
  { "includes", "has" } }
for words, sign in pairs { ["greater more bigger larger higher"] = ">", ["less smaller lower fewer"] = "<" } do
  for w in words:gmatch("%S+") do
    TESTS[#TESTS + 1] = { "is " .. w .. " than", sign }; TESTS[#TESTS + 1] = { w .. " than", sign }
  end
end
for w, sign in pairs { above = ">", over = ">", below = "<", under = "<" } do
  TESTS[#TESTS + 1] = { "is " .. w, sign } end
local TEST_WITH = {}                                                 -- the same by their first word
for _, x in ipairs(TESTS) do
  x.words = {}
  for w in x[1]:gmatch("%S+") do x.words[#x.words + 1] = w end
  local w = x.words[1]
  TEST_WITH[w] = TEST_WITH[w] or {}; table.insert(TEST_WITH[w], x)
end
local AS_IS, AS_IS_NOT = "To compare, write `is`: ", "To compare, write `is not`: "

-- where the value that ends at j begins: `score`, `player.x`, `x + 1`
local function side(P, p, j)
  local depth, k, language = 0, j, P.language
  while k > 1 do
    local x = p[k]
    if is(x, ")") then depth = depth + 1 elseif is(x, "(") then depth = depth - 1 end
    if depth < 0 or depth == 0 and not is(p[k - 1], ".") and (x.t == "op" and COMPARE[x.v]
      or x.t == "name" and language[x.v] and (x.v == "not" or not AS_VALUE[x.v])) then break end
    k = k - 1
  end
  return k + 1
end
local function between_or_in(P, n, scope, here)                      -- `x is between 1 and 5`, `x in bag`
  local p, line = n.p, n.line
  local function said(i, j) return raw(P, line, p, i, j) end
  for k = 3, #p do
    local last = name_at(p, k - 1, "is") and k - 2 or k - 1
    if unknown(P, p, k, scope, here) and p[k + 1] and last > 1 and p[last].t ~= "op" then
      local from = side(P, p, last)
      if from > last then                                            -- `x is not between`: nothing sure to say
      elseif name_at(p, k, "between") and p[k + 3] and name_at(p, k + 2, "and") then
        local x = said(from, last)
        local both = name_at(p, from - 1, "not") and "(%s >= %s and %s <= %s)" or "%s >= %s and %s <= %s"
        both = both:format(x, said(k + 1, k + 1), x, said(k + 3, k + 3))
        right(line, "Between two numbers takes two tests: ", rewrite(P, line, { replace(p, from, k + 3, both) }))
      elseif name_at(p, k, "in") and p[k + 1].t == "name" then
        local to = is(p[k + 2], ".") and p[k + 3] and k + 3 or k + 1
        local has = said(k + 1, to) .. " has " .. said(from, last)
        right(line, "First the list, then `has`: ", rewrite(P, line, { replace(p, from, to, has) }))
      end
    end
  end
end
-- Each of these looks at the piece at i. Gives which pieces go, what comes there and what to say first; or nothing.
local function lone_not(P, p, i, test)                               -- `if x not 5`
  local a, b = p[i - 1], p[i + 1]
  if test and i > 2 and name_at(p, i, "not") and b and b.t ~= "op" and a.t ~= "op"
    and not (a.t == "name" and P.language[a.v]) then return i, i, "is not", AS_IS_NOT end
end
local function foreign_sign(_, p, i)                                 -- `x == 5`, `x && y`, `!x`
  local t, b = p[i], p[i + 1]
  local theirs = t.t == "bad" and elsewhere.sign(t.v)
  if not (theirs and theirs.write and b and (t.v ~= "!" or t.tight and (b.t == "name" or is(b, "(")))) then return end
  local new, from = theirs.write, i
  if (new == "is" or new == "is not" or COMPARE[new]) and name_at(p, i - 1, "is") then from = i - 1      -- `x is == 5`
  elseif new == "is" and name_at(p, i - 1, "not") and name_at(p, i - 2, "is") then from, new = i - 2, "is not" end
  return from, i, new, (theirs.compares and "To compare, write `%s`: " or "Write `%s`: "):format(new)
end
local function equals_sign(_, p, i, test)                            -- `if x = 5`, `if x < = 5`
  local a, b = p[i - 1], p[i + 1]
  if not (test and i > 2 and is(p[i], "=") and b and not (b.t == "op" and b.v ~= "(" and b.v ~= "-")) then return end
  if is(a, "<") or is(a, ">") then return i - 1, i, a.v .. "=", ("To compare, write `%s=`: "):format(a.v)
  elseif name_at(p, i - 1, "is") then return i - 1, i, "is", AS_IS
  elseif name_at(p, i - 1, "not") and name_at(p, i - 2, "is") then return i - 2, i, "is not", AS_IS_NOT end
  return i, i, "is", "`=` gives a value. To compare, write `is`: "
end
local function times_x(P, p, i, _, scope, here)                      -- `3 x 5`
  local a, b = p[i - 1], p[i + 1]
  if i > 1 and unknown(P, p, i, scope, here) and p[i].v == "x" and b and a.t ~= "op" and b.t ~= "op"
    and a.t ~= "text" and b.t ~= "text"
    and not unknown(P, p, i - 1, scope, here) and not unknown(P, p, i + 1, scope, here)
    and not P.language[a.v] and not P.app.words[a.v] then return i, i, "*", "To multiply, write `*`: " end
end
local function isnt(_, p, i)                                         -- `x isn't 5`
  if name_at(p, i, "isn") and p[i + 1] and QUOTE[p[i + 1].v] and name_at(p, i + 2, "t") then
    return i, i + 2, "is not", AS_IS_NOT end
end
local function in_english(P, p, i, _, scope, here)                   -- `x equals 5`, `x is greater than 5`
  if not (i > 1 and name_at(p, i) and not is(p[i - 1], ".")) then return end
  local best
  for _, x in ipairs(TEST_WITH[p[i].v] or {}) do
    local fits, new = true, false
    for k, w in ipairs(x.words) do
      if not name_at(p, i + k - 1, w) then fits = false break end
      if not known(P, w, scope, here) then new = true end
    end
    if fits and new and p[i + #x.words] and (not best or #x.words > #best.words) then best = x end
  end
  if best then
    local lead = best[2] == "has" and "Write `has`: " or ("To compare, write `%s`: "):format(best[2])
    return i, i + #best.words - 1, best[2], lead
  end
end
local WAYS = { lone_not, foreign_sign, equals_sign, times_x, isnt, in_english }
local function signs(P, n, scope, here)
  local p, edits, lead, test, i = n.p, {}, nil, is_test(n.p), 1
  if test then between_or_in(P, n, scope, here) end
  while p[i] do
    for _, way in ipairs(WAYS) do
      local from, to, new, says = way(P, p, i, test, scope, here)
      if from then
        edits[#edits + 1] = instead(p, from, to, new)
        lead, i = lead or says, to
        break
      end
    end
    i = i + 1
  end
  if lead then right(n.line, lead, rewrite(P, n.line, edits)) end
end
local function pressed(P, n, scope, here)                            -- `when space is pressed`, `when key is space`
  local p = n.p
  if not is_test(p) then return end
  local function odd(i) return unknown(P, p, i, scope, here) end
  for _, w in ipairs(P.named) do local names = P.app.words[w].names; if not mine(P, w, scope, here) then
    for i = 2, #p do
      local from, to, k
      if name_at(p, i, w) and p[i + 1] then
        k = i + 1
        while p[k] and (name_at(p, k, "is") or is(p[k], "=") or odd(k) and not names[p[k].v] and #p[k].v > 1) do
          k = k + 1 end
        if k > i + 1 and name_at(p, k) and names[p[k].v] then from, to = i, k end
      elseif name_at(p, i) and names[p[i].v] and not name_at(p, i - 1, w) and not mine(P, p[i].v, scope, here) then
        local j, a = name_at(p, i + 1, w) and i + 1 or i, i          -- `the space key is pressed`, `i press space`
        local with = name_at(p, j + 1, "is") and j + 2 or j + 1
        if odd(with) then j = with end
        while odd(a - 1) do a = a - 1 end
        if j > i or a < i then from, to, k = a, j, i end
      end
      if from then
        local fix = rewrite(P, n.line, { replace(p, from, to, w .. " " .. raw(P, n.line, p, k, k)) })
        right(n.line, ("First `%s`, then which one: "):format(w), fix)
      end
    end
  end end
end

-- ---------------------------------------------------------------- the end of a line, times, and words too many
-- `if yes then`, `if yes:`, `repeat 5 times`, `print 5;`
local function endings(P, n, scope, here)
  local p, line, a, last = n.p, n.line, first(n), n.p[#n.p]
  local function needless(i) right(line, ("No `%s` needed: "):format(p[i].v), rewrite(P, line, { cut(p, i) })) end
  if #p > 1 and (last.t == "bad" and last.v == ";" or (is(last, ".") or is(last, ",")) and #p > 2) then needless(#p) end
  if not opens(n) then return end
  for i = 2, #p do
    local t = p[i]
    if t.t == "bad" and (t.v == ":" or t.v == "{")
      or unknown(P, p, i, scope, here) and (t.v == "then" or t.v == "do" or t.v == "times" and a == "repeat") then
      if i == #p then needless(i) end
      if t.t ~= "bad" or wanted(P, p, i, scope) ~= "text" then meaning.goes_under(P, n, i, i + 1) end
      return
    end
  end
end
local function times(P, n, scope, here)                              -- `wait 2 seconds`, `every minute`
  local p, edits, no_number, words, units = n.p, {}, false, P.app.words, P.app.units
  for i, t in ipairs(p) do
    local u, w = name_at(p, i + 1) and p[i + 1].v, name_at(p, i - 1) and words[p[i - 1].v]
    -- a word that wants two, and the second one is a value here
    local two_values = u and w and (w.least or 0) > 1 and words[u] and words[u].value
    if t.t == "number" and not t.unit and u and (every_line.TIME_WORDS[u] or units[u]) and not mine(P, u, scope, here)
      and not meaning.introduces(p, i + 1) and not two_values then
      edits[#edits + 1] = replace(p, i, i + 1, every_line.amount(P, t.v, u))
    -- `2seconds`: Tell has that unit
    elseif t.t == "bad" and t.unit and every_line.TIME_WORDS[t.unit] and every_line.TIME_WORDS[t.unit][1] == 1 then
      edits[#edits + 1] = replace(p, i, i, every_line.amount(P, t.v, t.unit)) end
  end
  local article = p[3] and name_at(p, 2) and (ARTICLE[p[2].v] or p[2].v == "one") and unknown(P, p, 2, scope, here)
  local k = article and 3 or 2
  if program.word_at(p, 1).wants == "time" and #p == k and name_at(p, k)
    and (every_line.TIME_WORDS[p[k].v] or units[p[k].v])
    and not mine(P, p[k].v, scope, here) then
    edits[1], no_number = replace(p, 2, k, every_line.amount(P, "1", p[k].v)), true
  end
  if #edits > 0 then
    right(n.line, no_number and "A time needs a number: " or "A time is one piece: ", rewrite(P, n.line, edits)) end
end
local function articles(P, n, scope, here)                           -- `touches the player`
  local p = n.p
  for i = 1, #p - 1 do
    local w = i > 1 and P.app.words[p[i - 1].v]
    if name_at(p, i) and ARTICLE[p[i].v] and unknown(P, p, i, scope, here) and name_at(p, i + 1) and not (w and w.names)
      and (not unknown(P, p, i + 1, scope, here) and not P.language[p[i + 1].v] or w and w.makes) then
      right(n.line, ("Leave out `%s`: "):format(p[i].v), rewrite(P, n.line, { cut(p, i) })) end
  end
end
local FILL = set "from to between number by at on with of into for than"
-- cuts for the `from` and `to` after the word at i, and where the first one stands
local function needless(P, p, i, scope, here)
  local edits, k, between, depth, from = {}, i + 1, false, 0, nil
  while p[k] and depth >= 0 do
    local x = p[k]
    if is(x, "(") then depth = depth + 1 elseif is(x, ")") then depth = depth - 1 end
    if depth == 0 then
      if x.t == "op" and (x.v == "=" or COMPARE[x.v]) then break end
      if unknown(P, p, k, scope, here) and FILL[x.v] then
        edits[#edits + 1] = cut(p, k); between, from = between or x.v == "between", from or k
      elseif between and name_at(p, k, "and") then edits[#edits + 1] = cut(p, k); between = false
      elseif x.t == "name" and P.language[x.v] and not AS_VALUE[x.v] then break end
    end
    k = k + 1
  end
  return edits, from
end
-- `random from 1 to 6`, `when clicked on`, `wait for 2s`
local function fillers(P, n, scope, here)
  local p = n.p
  for i, t in ipairs(p) do
    local w = name_at(p, i) and not mine(P, t.v, scope, here) and P.app.words[t.v]
    if w then advice(P, p, i, w, n.line, scope, here) end
    if w and not w.names or i == 1 and #p > 2 and name_at(p, 1, "wait") then
      local edits, from = needless(P, p, i, scope, here)
      -- two of them where a text could stand are more like a sentence
      if #edits > 0 and not (w and #edits > 1 and meaning.wanted(P, p, from, scope) == "text") then
        local lead = not p[i + 2] and "`%s` stands alone: " or "`%s` only needs its values: "
        right(n.line, lead:format(t.v), rewrite(P, n.line, edits)) end
    end
  end
end

-- ---------------------------------------------------------------- lines that begin as in another language
local EACH = set "each for foreach"
local function for_each(P, n)                                        -- `for each coin`, `each coin in coins`
  local p, line, v = n.p, n.line, first(n)
  local at = EACH[v] and 1 or nil
  if (v == "for" or v == "repeat") and name_at(p, 2, "each") then at = 2
  elseif v == "repeat" and name_at(p, 2, "for") then at = name_at(p, 3, "each") and 3 or 2 end
  if not at then return end
  local a = at + 1
  if name_at(p, a) and name_at(p, a + 1, "in") and p[a + 2] and p[a + 2].v ~= "range" then
    local list = raw(P, line, p, a + 2, p[#p].t == "bad" and #p - 1 or #p)
    right(line, "To go through a list, first the list, then a name for each one: ",
      "each " .. list .. " " .. raw(P, line, p, a, a)) end
  if p[a] and at > 1 then right(line, "Write only `each`: ", "each " .. raw(P, line, p, a, #p)) end
end
local function repeats(P, n, scope, here)                            -- `repeat until x`, `repeat forever`, `repeat 5x`
  local p, line = n.p, n.line
  local strange = unknown(P, p, 2, scope, here)
  if #p == 2 and strange and (p[2].v == "forever" or p[2].v == "always") then
    right(line, "Write only `repeat`: ", "repeat") end
  if p[2] and p[2].t == "bad" and p[2].unit == "x" then
    right(line, "Write only the number: ", rewrite(P, line, { replace(p, 2, 2, p[2].v) })) end
end
local function foreign(P, n, scope, here)
  local p, line, v = n.p, n.line, first(n)
  if not name_at(p, 1) or mine(P, v, scope, here) or P.app.words[v] then return end
  for_each(P, n)
  local function rest(i) return raw(P, line, p, i, #p) end
  -- behind a `not`: with brackets, if there is an `and` in it
  local function so(i)
    for k = i, #p do if name_at(p, k, "and") or name_at(p, k, "or") then return "(" .. rest(i) .. ")" end end
    return rest(i)
  end
  local until_so = p[3] and name_at(p, 2, "until") and unknown(P, p, 2, scope, here)
  if v == "wait" and until_so then
    right(line, "To wait until something happens, write `when`, and under it what to do then: ", "when " .. rest(3)) end
  if v == "repeat" and until_so then right(line, "Write `while not`: ", "repeat while not " .. so(3)) end
  local x, theirs = elsewhere.word(v), elsewhere.told(v)
  if x and x.rest and (p[2] or x.alone) and (not x.under or #n.kids > 0 and not n.thing) then
    local after_it = p[2] and " " .. (x.rest == "in brackets" and so(2) or rest(2)) or ""
    right(line, x.lead or x.says:gsub("%.$", ": "), x.write .. after_it, x.lead and theirs) end
  if v == "repeat" then repeats(P, n, scope, here) end
  if theirs and not n.thing then oops(line, theirs) end
end

-- the first one is told
local PARTS = { in_words, giving, foreign, pressed, signs, endings, texts, times, articles, fillers,
  every_line.no_sign, every_line.brackets }
local function judge(P, n, scope, here)
  local p, words = n.p, P.app.words
  strange_signs(P, n)
  every_line.other_reading(P, n)
  every_line.several(P, n, scope, here)
  local w = name_at(p, 1) and (name_at(p, 1, "tell") and p[3] and words[p[3].v] or words[p[1].v])
  if w and program.takes_text(w) then texts(P, n, scope, here, true) end      -- all of `print x == y is wrong` is one
  for _, part in ipairs(PARTS) do part(P, n, scope, here) end
  for _, t in ipairs(p) do if t.t == "bad" then
    if t.open then right(n.line, 'This text has no closing ": ', raw(P, n.line, p, 1, #p) .. '"', t.why) end
    oops(n.line, t.why)
  end end
end

return judge
end
