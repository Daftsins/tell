-- What is surely wrong wherever it stands: a text in a text, a bracket as in other languages, two values for what every
-- thing has one of. `check` is asked about every line, `several` about every value given to such a setting, and
-- judge.lua asks for the same things. No right program has one of these.
-- Takes P, a line `n`, its scope and `here` (see here.lua). Gives nothing back and changes nothing, or throws a
-- mistake.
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
-- `"She said "hi""`, `"You have "lives" lives"`, `"{f "a"}"`
local function text_in_text(P, n, scope, here, only_sure)
  local p, last = n.p, #n.p
  for k = 2, last - 1 do if p[k].t == "text" and p[k].tight and (p[k + 1].t == "name" or p[k + 1].t == "text") then
    if p[k].v:find("{[^}]*$") then
      oops(n.line, "Between { and } in a text there can't be a \". "
        .. "Give that text a name first, and put the name there.") end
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
      local fix = rewrite(P, n.line, { replace(p, k, to, '"' .. s:gsub('"', "'") .. '"') })
      if has_value then right(n.line, "A value goes in a text between { and }: ", fix)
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
local function brackets(P, n, scope, here)
  local p = n.p
  for i = 1, #p do
    local t, o = p[i], p[i + 1]
    if t.t == "bad" and (t.v == "[" or t.v == "{") then square(P, n, i) end
    if t.t == "name" and not P.language[t.v] and not is(p[i - 1], ".") and is(o, "(") and known(P, t.v, scope, here)
      and (not o.gap or is(p[i + 2], ")")) and called(P, n, i) then return end
  end
end

-- ---------------------------------------------------------------- the ones that are always asked
local function check(P, n, scope, here)
  local p, a, units = n.p, program.first(n), P.app.units
  text_in_text(P, n, scope, here, true)
  if a == "each" and #p == 3 and p[2].t == "number" and not p[2].unit and name_at(p, 3)
    and (TIME_WORDS[p[3].v] or units[p[3].v])
    and not program.names_in(P, n.kids, p[3].v) then     -- `each 2 seconds`
    right(n.line, "To do it again and again, write `every`: ", "every " .. amount(P, p[2].v, p[3].v)) end
  if program.word_at(p, 1).wants == "time" then
    if #p == 4 and p[2].t == "number" and not p[2].unit and p[2].tight
      and is(p[3], ",") and p[3].tight and p[4].t == "number" then
      right(n.line, "Tell writes a dot in a number: ", rewrite(P, n.line, { replace(p, 3, 3, ".") })) end
    if #p == 2 and name_at(p, 2) and units[p[2].v] and not mine(P, p[2].v, scope, here) then
      right(n.line, "A time needs a number: ", a .. " 1" .. p[2].v) end
  end
  brackets(P, n, scope, here)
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
  if NOT_ONE[setting.kind] then return end
  local values = values_after(P, n, (is(p[at + 1], "=") or name_at(p, at + 1, "is")) and at + 2 or at + 1, scope, here)
  if #values < 2 then return end
  local told = ("`%s` is one %s, and this line gives it %d."):format(v, setting.kind, #values)
  local sides = setting.two
  if sides and #sides == #values then
    local lines, whose = {}, at > 1 and raw(P, n.line, p, 1, at - 1) or ""
    for k, side_name in ipairs(sides) do lines[k] = ("`%s%s = %s`"):format(whose, side_name, values[k]) end
    told = told .. " Write two lines: " .. table.concat(lines, " and ")
  end
  oops(n.line, told)
end

return { TIME_WORDS = TIME_WORDS, amount = amount, text_in_text = text_in_text, brackets = brackets, check = check,
  several = several }
end
