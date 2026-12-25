-- Lists: each word gives a new one and leaves the old one as it was. Where a list may stand, values kept by a name may
-- too.
return function(app)
local TWO_NUMBERS = app.file("words/two_numbers")
local fail, what, kind, items = app.fail, app.what, app.kind, app.items
local key, maths = app.file("words/alphabet").key, app.maths
local function named(v) return kind(v) == "named" end
local function new_list(l) return app.copy(app.list(l)) end
local function new_named(order, v) return app.copy(app.named(order, v.by)) end
local LIST = { "list", "list named" }

-- numbers from small to big, texts by the alphabet. Equal ones stay as they came. of: what an item goes by
local SORTS = { number = "numbers", text = "texts", time = "times" }
local function in_order(all, of)
  local sort, k = nil, {}
  for i, x in ipairs(all) do
    local v = x; if of then v = of(x) end
    local s = SORTS[kind(v)] or fail(("Only numbers, times and texts have an order, and this is %s."):format(what(v)))
    if sort and s ~= sort then fail(("This has %s and %s in it, so it has no order."):format(sort, s)) end
    sort = s
    local first, second = v, 0
    if s == "texts" then first, second = key(v) elseif s == "times" then first = app.seconds(v) end
    k[i] = { first, second, i, x }
  end
  table.sort(k, function(a, b)
    if a[1] ~= b[1] then return a[1] < b[1] elseif a[2] ~= b[2] then return a[2] < b[2] end
    return a[3] < b[3]
  end)
  local r = {} for i, e in ipairs(k) do r[i] = e[4] end
  return r
end
app.word { name = "sorted",
  help = "The list in order: numbers from small to big, texts by the alphabet. A text or a number behind it "
    .. "says which part of each item to go by.",
  example = { "sorted bag", 'sorted people "age"' }, takes = { LIST, { "by", "text number", maybe = true } },
  gives = "list named",
  run = function(_, v, by)
    -- each item keeps values by a name, or is a list: `sorted people "age"`, `sorted rows 2`
    local function of(x)
      local k
      if named(x) then k = x.by[app.text(by)] elseif kind(x) == "list" and type(by) == "number" then k = x[by] end
      if k == nil then
        fail(("`sorted` looks for %s in each one, and %s hasn't got it."):format(what(by), what(x))) end
      return k
    end
    of = by ~= nil and of or nil
    if not named(v) then return new_list(in_order(v, of)) end
    return new_named(in_order(v.order, function(k) if of then return of(v.by[k]) end return v.by[k] end), v)
  end }
app.word { name = "reversed",
  help = "The list the other way round, the last one first.",
  example = "reversed bag", takes = { LIST },
  gives = "list named",
  run = function(_, v)
    local l, r = named(v) and v.order or v, {}
    for i = #l, 1, -1 do r[#r + 1] = l[i] end
    return named(v) and new_named(r, v) or new_list(r)
  end }
app.word { name = "shuffled",
  help = "The same list in an order by chance, like cards.",
  example = "shuffled bag", takes = { LIST },
  gives = "list named",
  run = function(_, v)
    local r = {}
    for i, x in ipairs(named(v) and v.order or v) do r[i] = x end
    for i = #r, 2, -1 do local j = maths.chance(i); r[i], r[j] = r[j], r[i] end
    return named(v) and new_named(r, v) or new_list(r)
  end }

-- ---------------------------------------------------------------- by place
-- places count from 1, and from the end below 0: -1 is the last
local function at(n, count, most)
  local i = n < 0 and count + 1 + n or n
  if i < 1 or i > (most or count) then
    fail(("There is no place %s here. There are %d."):format(app.text(n), count)) end
  return i
end
local PLACE = { "place", "number", whole = true }
app.word { name = "piece",
  help = 'A piece of a text or a list, from one place to another: piece "hello" 2 4 is "ell". A place below 0 '
    .. 'counts from the end.',
  example = 'piece "hello" 2 4', gives = "text list",
  takes = { { "of", "text list" }, { "from", "number", whole = true }, { "to", "number", whole = true, start = -1 } },
  run = function(_, v, from, to)
    local is_list = kind(v) == "list"
    local l, r = is_list and v or app.of(v, "letters"), {}
    if from < 0 then from = #l + 1 + from end
    if to < 0 then to = #l + 1 + to end
    for i = math.max(from, 1), math.min(to, #l) do r[#r + 1] = l[i] end
    return is_list and new_list(r) or table.concat(r)
  end }
app.word { name = "position",
  help = 'The place where something is in a text or a list, or `nothing` if it isn\'t in it: position "hello" '
    .. '"l" is 3.',
  example = { 'position "hello" "l"', 'position bag "key"' }, takes = { { "in", "text list" }, { "what", "any" } },
  gives = "number nothing",
  run = function(_, v, x)
    if kind(v) == "list" then
      for i, y in ipairs(v) do if app.same(y, x) then return i end end
      return app.nothing
    end
    if kind(x) ~= "text" and kind(x) ~= "number" then
      fail(("In a text there are only texts to look for, and this is %s."):format(what(x))) end
    local a = v:find(app.text(x), 1, true)
    return a and app.of(v:sub(1, a - 1), "count") + 1 or app.nothing
  end }
app.word { name = "inserted",
  help = "The list with one more item, at the place you say.",
  example = 'bag = inserted bag 2 "key"',
  takes = { LIST, PLACE, { "what", "any" } }, gives = "list",
  run = function(_, v, n, x)
    local r = items(v)
    table.insert(r, at(n, #r, #r + 1), x)
    return new_list(r)
  end }
app.word { name = "removed", help = "The list without the item at the place you say.", example = "bag = removed bag 2",
  takes = { LIST, PLACE }, gives = "list named",
  run = function(_, v, n)
    local r = items(named(v) and app.list(v.order) or v)
    table.remove(r, at(n, #r))
    return named(v) and new_named(r, v) or new_list(r)
  end }

-- ---------------------------------------------------------------- all of it
local MANY = 1e6                                                     -- as many as a list may hold, see runtime.lua
app.word { name = "numbers",
  help = "A list of all numbers from the first to the second, one by one.",
  example = "numbers 1 10",
  takes = { { "from", "number" }, { "to", "number" } }, gives = "list",
  advice = TWO_NUMBERS,
  run = function(_, a, b)
    if math.abs(b - a) >= MANY then fail("These are more numbers than a list can hold.") end
    local r = {} for n = a, b do r[#r + 1] = n end
    return app.list(r)
  end }
app.word { name = "sum", help = "All numbers of a list added up.", example = "sum bag",
  takes = { { "list", "list named", of = "number" } }, gives = "number",
  run = function(_, v) local n = 0 for _, x in ipairs(items(v)) do n = app.plus(n, x) end return n end }
-- numbers, texts or times, in the order `sorted` has
local ENDS = { smallest = function() return 1 end, biggest = function(l) return #l end }
local IN_SOUND = { smallest = "least", biggest = "most" }
for name, place in pairs(ENDS) do
  app.word { name = name, example = name .. " bag",
    help = ("The %s number, text or time of a list. Of an empty list it is `nothing`."):format(name),
    takes = { LIST }, gives = "number text time nothing", sound = IN_SOUND[name],
    run = function(_, v) local l = in_order(items(v)); return l[place(l)] or app.nothing end }
end
end
