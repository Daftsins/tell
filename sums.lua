-- What is done with values: `+ - * / ^`, comparing, `is`, `has`, and the numbers that are meant as whole ones.
-- Takes the runtime, and of `inside` what values.lua gives, and `remark`. The sums of a computer are T.maths.
-- Gives `equal`, and adds T.minus, T.math, T.compare, T.same and the two like it, T.has, T.test, T.number, T.meant and
-- T.times to the runtime.
-- Keeps nothing between two moments.
return function(need)
local lower, floor = need("letters").lower, math.floor
return function(T, inside)
local maths, remark = T.maths, inside.remark
local plus, seconds, copy, each_amount, what = inside.plus, inside.seconds, inside.copy, inside.each_amount, inside.what
local function whole(n)                                              -- past 1.8e308 a number has no digits any more
  if n ~= n or n == math.huge or n == -math.huge then T.fail("This number got too big to count with.") end
  return n
end
function T.minus(v)
  if type(v) == "number" then return -v elseif T.is_time(v) then return each_amount(v, function(n) return -n end) end
  T.fail(("Can't take the minus of %s."):format(what(v)))
end
local function by_zero(n) if n == 0 then T.fail("Nothing can be divided by 0.") end return n end
-- For T.math, and apart from it: LuaJIT never compiles a function to its end if another is made in it, and all that a
-- program counts goes through T.math. Of two times a + k * b, and a time k times
local function both_amounts(a, k, b)
  local r = each_amount(a, function(n) return n end)
  for unit, n in pairs(b) do r[unit] = plus(r[unit] or 0, k * n) end
  return r
end
local function as_often(t, k) return each_amount(t, function(n) return whole(n * k) end) end
-- op `+=` is for `total += x`: a text never makes a text of a number (the owner, 2026-12-23). `"Points: " + 5` is
-- another thing: that is a text already
function T.math(a, op, b)
  local ta, tb = type(a), type(b)
  if ta == "number" and tb == "number" then
    -- Lua 5.3 and later wrap whole numbers round; this way all count alike
    a = a + 0.0
    if op == "+" then a = plus(a, b)
    elseif op == "-" then a = plus(a, -b)
    elseif op == "*" then a = a * b
    elseif op == "+=" then a = plus(a, b)
    elseif op == "/" then a = a / by_zero(b)
    else
      if a == 0 and b < 0 then by_zero(a) end
      if a < 0 and b ~= math.floor(b) then
        T.fail(("%s is below 0, so it only has whole powers, and this one is %s."):format(T.text(a), T.text(b))) end
      a = maths.power(a, b)
    end
    if a - a ~= 0 then whole(a) end
    return a
  end
  local adds = op == "+="
  if adds then
    if ta == "number" and tb == "string" then
      T.fail(("%s can't be added to a number. If there is a number in it, `.number` gives it."):format(what(b))) end
    op = "+"
  end
  if op == "^" then T.fail(("`^` is for two numbers, and this has %s."):format(what(ta == "number" and b or a))) end
  if T.is_time(a) and T.is_time(b) then
    if op == "/" then return seconds(a) / by_zero(seconds(b)) end
    local k = op == "+" and 1 or op == "-" and -1
    if k then return both_amounts(a, k, b) end
  end
  if op == "*" and ta == "number" and T.is_time(b) then a, b, tb = b, a, "number" end
  if T.is_time(a) and tb == "number" and (op == "*" or op == "/") then
    return as_often(a, op == "*" and b or 1 / by_zero(b))
  end
  if T.is_named(a) and op == "-" then                                -- by its name
    local r, gone = T.named({}, {}), T.text(b)
    for _, k in ipairs(a.order) do if k ~= gone then r.order[#r.order + 1] = k; r.by[k] = a.by[k] end end
    return r
  end
  if T.is_named(a) and op == "+" then T.fail("What goes in here needs a name, like: `prices.\"apple\" = 5`") end
  -- `n + 1` with nothing in n is no list of one
  if T.is_list(a) or a == T.nothing and (adds or op == "-" or tb ~= "number") then
    local r = T.list(copy(a))
    if op == "+" then r[#r + 1] = T.copy(b); return r end
    if op == "-" then for i, x in ipairs(r) do if T.same(x, b) then table.remove(r, i) break end end return r end
  end
  if op == "+" and (ta == "string" or tb == "string") and ta ~= "table" and tb ~= "table" then
    return T.text(a) .. T.text(b)
  end
  local counts = op ~= "+" and (ta == "string" or tb == "string") and ta ~= "table" and tb ~= "table"
  local hint = ""
  if counts then
    hint = " A text can't be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`"
  elseif ta == "string" or tb == "string" then hint = ' To join texts, put them in one: "{a} {b}"'
  elseif T.is_time(a) or T.is_time(b) then hint = " Give both a unit, like 2s." end
  T.fail(("Can't do %s %s %s.%s"):format(what(a), op, what(b), hint))
end
function T.compare(a, op, b)
  if type(a) ~= "number" or type(b) ~= "number" then                 -- numbers first: they are what loops compare
    if not (T.is_time(a) and T.is_time(b)) then
      T.fail(("Can't compare %s with %s using `%s`."):format(what(a), what(b), op)) end
    a, b = seconds(a), seconds(b)
  end
  if op == "<" then return a < b and not maths.level(a, b) end
  if op == ">" then return a > b and not maths.level(a, b) end
  if op == "<=" then return a <= b or maths.level(a, b) end
  return a >= b or maths.level(a, b)
end
local function yes_or_no(v) return type(v) == "string" and (lower(v) == "yes" or lower(v) == "no") end
function T.same(a, b)
  if T.is_kind(a) then a, b = b, a end
  if T.is_kind(b) and T.is_thing(a) then return a.Kind == b end
  if T.is_time(a) and T.is_time(b) then a, b = seconds(a), seconds(b) end
  if a == T.nothing or b == T.nothing then
    local o = a; if a == T.nothing then o = b end                    -- not `and … or`: b may be `no`
    return o == T.nothing or (T.is_list(o) and #o == 0) or (T.is_named(o) and #o.order == 0)
      or (T.is_thing(o) and o.Gone == true)
  end
  if T.is_named(a) and T.is_named(b) then
    if #a.order ~= #b.order then return false end
    for _, k in ipairs(a.order) do if b.by[k] == nil or not T.same(a.by[k], b.by[k]) then return false end end
    return true
  end
  if T.is_list(a) and T.is_list(b) then
    if #a ~= #b then return false end
    for i = 1, #a do if not T.same(a[i], b[i]) then return false end end
    return true
  end
  return a == b or type(a) == "number" and type(b) == "number" and maths.level(a, b)
end
-- `if answer is yes`, with `yes` or `no` typed right there. A text is never a yes or no, nor a number: that is an
-- answer, but maybe the quotes weren't meant
function T.same_yes(a, b)
  if yes_or_no(a) and type(b) == "boolean" then
    remark(("This is the text \"%s\", and a text needs quotes. Compare it with \"%s\"."):format(a, a)) end
  return T.same(a, b)
end
-- `if answer is "5"`, with a number or its text typed right there
function T.same_number(a, b)
  if type(a) == "number" and type(b) == "string" and T.text(a) == b then
    remark(("This is the number %s, and \"%s\" in quotes is a text. Leave out the quotes."):format(b, b)) end
  if type(a) == "string" and type(b) == "number" and T.text(b) == a then
    remark(("This is the text \"%s\", and %s without quotes is a number. Compare it with \"%s\"."):format(a, a, a)) end
  return T.same(a, b)
end
function T.has(a, b)
  if type(a) == "string" then return a:find(T.text(b), 1, true) ~= nil end
  if T.is_named(a) then return a.by[T.text(b)] ~= nil end
  if not (T.is_list(a) or a == T.nothing) then
    T.fail(("`has` looks inside a list, and this is %s."):format(what(a))) end
  for _, x in ipairs(a) do if T.same(x, b) then return true end end
  return false
end
function T.test(v)
  if v == true or v == false then return v end
  T.fail(("A test is a yes or no, and this is %s. Compare it with something, like: is, >, <"):format(what(v)))
end
function T.number(v)
  if type(v) ~= "number" then T.fail(("This needs a number, and it is %s."):format(what(v))) end
  return v
end
-- A number that goes into a word, says how often or which one: 28.999999999999996 is meant as 29, see maths.lua
function T.meant(x)
  if x == floor(x) then return x end
  local near = floor(x + 0.5)
  return math.abs(x - near) <= maths.slack(math.abs(x)) and near or x
end
function T.times(n) return T.meant(T.number(n)) end                  -- how often: `repeat 0.29 * 100` is 29 times
-- Two values, looked at closely: `lamp` the kind isn't a lamp, and two times that are as long in other units differ
local function equal(a, b)
  local nature = getmetatable(a)
  if type(a) ~= type(b) or nature ~= getmetatable(b) then return false end
  if type(a) == "number" then return T.same(a, b) end
  if a == b then return true end
  if T.is_named(a) then a, b = a.by, b.by elseif not (T.is_list(a) or T.is_time(a)) then return false end
  for k, v in next, a do if b[k] == nil or not equal(v, b[k]) then return false end end
  for k in next, b do if a[k] == nil then return false end end
  return true
end
inside.equal = equal
end
end
