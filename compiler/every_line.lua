-- What is surely wrong wherever it stands: a bracket as in other languages, two values for what every thing has one of.
-- `check` is asked about every line, `several` about every value given to such a setting, and judge.lua asks for the
-- same things. No right program has one of these. What can be done all the same, like a text in a text, gets a remark.
-- Takes P, a line `n`, its scope and `here` (see here.lua). Gives nothing back, or throws a mistake.
return function(need)
local letters, messages, meaning = need("letters"), need("compiler/messages"), need("compiler/meaning")
local reader, program = need("compiler/pieces"), need("compiler/program")
local lower, oops, right, is, OWN = letters.lower, messages.oops, messages.right, reader.is, reader.OWN
local raw, rewrite, replace, before, after = program.raw, program.rewrite, program.replace, program.before,
  program.after
local closing, one_value = program.closing, program.one_value
local name_at, mine, known, unknown = program.name_at, meaning.mine, meaning.known, meaning.unknown

local TIME_WORDS = {}                                                -- how many seconds, and what Tell writes for it
for names, one in pairs { ["seconds second secs sec s"] = { 1, "s" }, ["milliseconds millisecond ms"] = { 1, "ms" },
  ["minutes minute mins min"] = { 60, "s" }, ["hours hour"] = { 3600, "s" }, ["days day"] = { 86400, "s" } } do
  for w in names:gmatch("%S+") do TIME_WORDS[w] = one end
end
local function amount(P, v, unit)
  if P.app.units[unit] and not OWN[unit] then return v .. unit end
  return ("%.10g"):format(tonumber(v) * TIME_WORDS[unit][1]) .. TIME_WORDS[unit][2]
end

-- ---------------------------------------------------------------- texts and brackets
-- A quote behind a { in a text: the text ends there, or it belongs to a value with a text in it. One rule says which
-- (`braces` in pieces.lua), and here is how to write the other one: a list of { from, to, inside, edit }, for each text
-- where that isn't plain. from, to: the letters of the { and what stands behind it. inside: it belongs to a value.
-- edit: for the line, if it can be read in the other way at all. signs: read like that, only signs would stand outside
-- of the quotes, as in `"{joined bag ", "}"`, and no value
local function readings(p)
  local r = {}
  for i, t in ipairs(p) do if t.t == "text" then
    local from, a, b = 1, nil, nil
    repeat
      a, b = reader.braces(t.v, from, #t.v)
      from = (b or 0) + 1
    until not a or t.v:sub(a, b):find('"', 1, true)
    local open, behind = t.v:match("()({[^{}]*)$")
    local closes = false
    for k = i + 1, #p do closes = closes or p[k].t == "text" and p[k].v:find("^[^{]*}") ~= nil end
    if a then
      local signs = true
      for quoted in t.v:sub(a, b):gmatch('"([^"]*)"') do signs = signs and not quoted:find("[%w\128-\255]") end
      r[#r + 1] = { from = t.from + a, to = t.from + b, inside = true, signs = signs,
        edit = { t.from + a + 1, t.from + a, " " } }
    elseif open and closes and behind:find("[^{%s]") then
      local value = behind:match("^{%s*(.*)$")
      if not value:find("[%s%.(,]$") then value = value .. " " end
      r[#r + 1] = { from = t.from + open, to = t.to - 1,
        edit = reader.before_text(value) and { t.from + open + 1, t.to - 1, value } or nil }
    end
  end end
  return r
end
local INSIDE = "Between { and } here is a value with a text in it. To end the text at that quote, write a space behind "
  .. "the {: "
local ENDS = "The text ends at this quote, so the { in it is only a sign. "
local PUT_VALUE = "To put a value there, write "
local function both_readings(P, n)
  if not n.text:find("{", 1, true) then return end                   -- nearly always
  for _, x in ipairs(readings(n.p)) do
    local fix = x.edit and rewrite(P, n.line, { x.edit })
    if x.inside then
      if not x.signs then messages.remark(P, n.line, x.from, x.to, nil, INSIDE, fix).only = true end
    else
      messages.remark(P, n.line, x.from, x.to, ENDS .. "A value stands between { and } in one text, like \"{5 + 1}\".",
        ENDS .. PUT_VALUE, fix).alone = true
    end
  end
end
-- On a line that is wrong, what may be right: told only if that line works
local function if_it_works(P, line, lead, fix)
  if P.others then return end
  error({ line = line, text = lead, lead = lead, fix = fix, only = true }, 0)
end
local function other_reading(P, n)                                   -- the same line, read in the other way
  local x = readings(n.p)[1]
  if x and x.edit then
    if_it_works(P, n.line, x.inside and INSIDE or ENDS .. PUT_VALUE, rewrite(P, n.line, { x.edit })) end
end
-- `"She said "hi""`, `"You have "lives" lives"`, `"{"lives"}"`. only_sure: nobody knows yet that the line is wrong, so
-- a value between two texts only gets a remark
local function text_in_text(P, n, scope, here, only_sure)
  local p, last = n.p, #n.p
  for k = 2, last - 1 do if p[k].t == "text" and p[k].tight and (p[k + 1].t == "name" or p[k + 1].t == "text") then
    -- `"{f"a"}"`: see `readings`. Without a } further on it is only a sign
    local open, closes = p[k].v:find("{[^{}]*[^{}%s][^{}]*$"), false
    for i = k + 1, last do closes = closes or p[i].t == "text" and p[i].v:find("}", 1, true) ~= nil end
    if open and closes and only_sure then return end
    if open and not only_sure then
      oops(n.line, "A text between { and } in a text needs a space before its quote. "
        .. "Or give that text a name first, and put the name there.") end
    local braces = not only_sure and p[k].v:find("{%s*$") ~= nil
    local to = k + 1
    while p[to].tight and p[to + 1] and p[to].t ~= "bad" do to = to + 1 end
    for j = last, to, -1 do if p[j].t == "text" then to = j break end end
    if p[to].t == "text" then
      local has_value = false
      -- a value between two texts was meant as its value
      local s = raw(P, n.line, p, k, to):sub(2, -2):gsub('"([^"]*)"', function(between)
        local v = lower(between:match("^[^%s%.]+") or "")
        if not between:find("%s") and mine(P, v, scope, here) and not P.kinds[v]
          and not (scope.words[v] or P.main.words[v]) then has_value = true; return "{" .. between .. "}" end
      end)
      s = s:gsub("{{", "{"):gsub("}}", "}")                          -- `"{"lives"}"`
      local fix = rewrite(P, n.line, { replace(p, k, to, '"' .. s:gsub('"', "'") .. '"') })
      local lead = "A value goes in a text between { and }: "
      if has_value and only_sure then
        return messages.remark(P, n.line, p[k].from, p[to].to, nil, lead, not open and fix or nil)
      elseif has_value then right(n.line, lead, fix)
      elseif braces then
        oops(n.line, "Between { and } goes a value. Give this text a name first, and put the name there.")
      elseif not only_sure then right(n.line, "Inside a text goes `'`: ", fix) end
    end
  end end
end

local function square(P, n, i)                                       -- `x = [1, 2]`, `bag[2]`, `{}`
  local p, line, t = n.p, n.line, n.p[i]
  local j = closing(p, i, t.v, t.v == "[" and "]" or "}")
  if not j then return end
  if i > 1 and not t.gap and (name_at(p, i - 1) or is(p[i - 1], ")")) and j > i + 1 then
    local one = j == i + 2 and p[i + 1].t == "number"
    right(line, "An item goes by its number, after a dot: ",
      rewrite(P, line, { replace(p, i, i, one and "." or ".("), replace(p, j, j, one and "" or ")") }))
  elseif j == i + 1 then right(line, "An empty list is `nothing`: ", rewrite(P, line, { replace(p, i, j, "nothing") }))
  elseif i > 1 then
    local edits = { { t.from, p[i + 1].from - 1, "" }, { p[j - 1].to + 1, p[j].to, "" } }
    right(line, "A list is just commas: ", rewrite(P, line, edits)) end
end
local function between_commas(p, from, to)                           -- the values from where to where
  local parts, depth = { { from } }, 0
  for k = from, to do
    if is(p[k], "(") then depth = depth + 1 elseif is(p[k], ")") then depth = depth - 1 end
    if depth == 0 and is(p[k], ",") then parts[#parts][2] = k - 1; parts[#parts + 1] = { k + 1 } end
  end
  parts[#parts][2] = to
  return parts
end
-- `jump()`, `move(left, 5)`. Gives yes if nothing on the line is sure
local function called(P, n, i)
  local p, line, t = n.p, n.line, n.p[i]
  local j = closing(p, i + 1, "(", ")")
  if not j then return true end
  if j == i + 2 then right(line, "No brackets needed: ", rewrite(P, line, { { t.to + 1, p[j].to, "" } })) end
  local last, more_after = p[i - 1], p[j + 1]
  local among = last and last.t ~= "op" and not (last.t == "name" and P.language[last.v])
    and not (i == 3 and name_at(p, 1, "tell"))
  local ends = not more_after or is(more_after, ")") or is(more_after, ",") or name_at(p, j + 1, "and")
    or name_at(p, j + 1, "or")
  local parts, edits, was = between_commas(p, i + 2, j - 1), {}, false
  -- `rounded(n / 2)` is `rounded (n / 2)`: without brackets it would get only the `n`
  for k, x in ipairs(parts) do
    if x[1] > x[2] then return true end
    local more = one_value(p, x[1]) ~= x[2] and not (i == 1 and #parts == 1)
    local from = k == 1 and t.to + 1 or p[x[1] - 2].to + 1
    edits[k] = { from, p[x[1]].from - 1, (was and ")" or "") .. " " .. (more and "(" or "") }
    was = more
  end
  if i == 1 or ends and not among then
    if i == 1 and more_after then return true end                    -- `print (a) + 1` typed without the space
    edits[#edits + 1] = { p[j - 1].to + 1, p[j].to, was and ")" or "" }
    right(line, was and #parts == 1 and "Leave a space before the bracket: " or "No brackets needed: ",
      rewrite(P, line, edits))
  end
  if was then edits[#edits + 1] = after(p, j, ")") end
  edits[#edits + 1] = before(p, i, "(")
  right(line, "The brackets go around all of it: ", rewrite(P, line, edits))
end
local NO_NUMBER = letters.set "is has and or not yes no nothing"
-- is the piece at i the end of a value, and no word?
local function ends_value(P, p, i, scope, here)
  local t = p[i]
  if t.t == "number" or is(t, ")") then return true elseif t.t ~= "name" or name_at(p, 1, "teach") then return false end
  if is(p[i - 1], ".") or t.v == "it" then return true end
  local who, _, at_first = meaning.owner(P, t.v, scope, here)
  local other = P.kinds[t.v] or scope.words[t.v] or P.main.words[t.v] or P.app.words[t.v]
  return who ~= nil and not (at_first and other)
end
-- `(a > 2)(b > 2)`: nobody multiplies these
local function no_number(p, i, j)
  for k = i, j do
    local t = p[k]
    if t.t == "text" or t.t == "op" and reader.COMPARE[t.v] or t.t == "name" and NO_NUMBER[t.v] then return true end
  end
  return false
end
-- `n(n + 1)` and `5(6)` are two values, as with the space. Gives the first letter, the last one, and the line with `*`
local function side_by_side(P, n, scope, here)
  local p = n.p
  for i = 2, #p do
    local to = is(p[i], "(") and not p[i].gap and not is(p[i + 1], ")") and ends_value(P, p, i - 1, scope, here)
      and closing(p, i, "(", ")")
    local from = i - 1
    while to and from > 1 and is(p[i - 1], ")") and closing(p, from, "(", ")") ~= i - 1 do from = from - 1 end
    if to and not no_number(p, from, to) then
      return p[i - 1].from, p[to].to, rewrite(P, n.line, { before(p, i, " * ") }) end
  end
end
local function no_sign(P, n, scope, here)                            -- on a line that is wrong
  local from, _, fix = side_by_side(P, n, scope, here)
  if from then if_it_works(P, n.line, "To multiply, write `*`: ", fix) end
end
local function brackets(P, n, scope, here)
  local p = n.p
  for i = 1, #p do
    local t, o = p[i], p[i + 1]
    if t.t == "bad" and (t.v == "[" or t.v == "{") then square(P, n, i) end
    local two = is(o, "(") and not o.gap and not is(p[i + 2], ")") and ends_value(P, p, i, scope, here)
    if t.t == "name" and not two and not P.language[t.v] and not is(p[i - 1], ".") and is(o, "(")
      and known(P, t.v, scope, here)
      and (not o.gap or is(p[i + 2], ")")) and called(P, n, i) then return end
  end
end

-- ---------------------------------------------------------------- the ones that are always asked
local function check(P, n, scope, here)
  local p, a, units = n.p, program.first(n), P.app.units
  text_in_text(P, n, scope, here, true)
  both_readings(P, n)
  if a == "each" and #p == 3 and p[2].t == "number" and not p[2].unit and name_at(p, 3)
    and (TIME_WORDS[p[3].v] or units[p[3].v])
    and not program.names_in(P, n.kids, p[3].v) then     -- `each 2 seconds`
    messages.remark(P, n.line, p[1].from, p[3].to, nil, "To do it again and again, write `every`: ",
      "every " .. amount(P, p[2].v, p[3].v)) end
  if program.word_at(p, 1).wants == "time" then
    if #p == 4 and p[2].t == "number" and not p[2].unit and p[2].tight
      and is(p[3], ",") and p[3].tight and p[4].t == "number" then
      right(n.line, "Tell writes a dot in a number: ", rewrite(P, n.line, { replace(p, 3, 3, ".") })) end
    if #p == 2 and name_at(p, 2) and units[p[2].v] and not mine(P, p[2].v, scope, here) then
      right(n.line, "A time needs a number: ", a .. " 1" .. p[2].v) end
  end
  if not n.text:find("[%(%[{]") then return end                      -- no bracket at all
  brackets(P, n, scope, here)
  local from, to, fix = side_by_side(P, n, scope, here)
  if from then
    messages.remark(P, n.line, from, to, nil, "A value right before a bracket is one, and what is in the bracket "
      .. "another. To multiply, write ", fix).alone = true end
end

-- `size 3, 5`, `x = 3 5`: a value every thing has is one number or one color, never a list
-- each a number or a name, with a comma, a space or `x` between
local function values_after(P, n, i, scope, here)
  local p, values = n.p, {}
  while p[i] do
    local from, back = i, p[i - 1]
    if is(p[i], "-") and p[i + 1] and p[i + 1].t == "number" and (#values == 0 or is(back, ",")) then
      i = i + 1 end                                                  -- `y - 10` and `y -10` are one value
    local w, b = p[i].v, p[i + 1]
    if p[i].t == "name" and not P.language[w] and not P.app.words[w] and not scope.words[w] and not P.main.words[w]
      and not unknown(P, p, i, scope, here) then
      while is(p[i + 1], ".") and name_at(p, i + 2) do i = i + 2 end
    elseif p[i].t ~= "number" and not (p[i].unit == "x" and b and b.t == "number") then return {} end      -- `3x5`
    values[#values + 1] = p[i].unit == "x" and p[i].v or raw(P, n.line, p, from, i)
    i = i + 1
    if is(p[i], ",") or p[i] and p[i + 1] and p[i].v == "x" and p[i - 1].t == "number" and p[i + 1].t == "number" then
      i = i + 1 end
  end
  return values
end
local NOT_ONE = letters.set "text time list"                         -- those that several values may be meant for
NOT_ONE["yes or no"] = true
-- sure_at: where the value's name stands, if it surely is one every thing has
local function several(P, n, scope, here, sure_at)
  local p, at, app = n.p, sure_at or 1, P.app
  if not sure_at and is(p[2], ".") and meaning.thing_before(P, p, 2, scope, here) then at = 3 end
  local v = name_at(p, at) and p[at].v
  local setting = v and app.settings[v]
  if not setting or not sure_at and (app.words[v] or here.vars[v]
    or at == 1 and not meaning.keeps_sort(P, v, scope, here)) then return end
  local kinds = meaning.kinds_of(P, v)
  for kind in pairs(NOT_ONE) do if meaning.may_be(P, v, kind) then return end end
  local values = values_after(P, n, (is(p[at + 1], "=") or name_at(p, at + 1, "is")) and at + 2 or at + 1, scope, here)
  if #values < 2 then return end
  local told = ("`%s` is one %s, and this line gives it %d."):format(v, table.concat(kinds, " or "), #values)
  local sides = setting.two
  if sides and #sides == #values then
    local lines, whose = {}, at > 1 and raw(P, n.line, p, 1, at - 1) or ""
    for k, side_name in ipairs(sides) do lines[k] = ("`%s%s = %s`"):format(whose, side_name, values[k]) end
    told = told .. " Write two lines: " .. table.concat(lines, " and ")
  end
  oops(n.line, told)
end

return { TIME_WORDS = TIME_WORDS, amount = amount, text_in_text = text_in_text, brackets = brackets, check = check,
  several = several, other_reading = other_reading, no_sign = no_sign }
end
