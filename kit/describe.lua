-- What an app may say about its words, values, settings, units and hints, as data: FIELDS and KINDS. And the look at
-- whether it says that well. What is wrong is thrown, and it is said to who writes the app, never to the person.
-- Takes a description. Gives it back in one shape, with what was left out filled in. Changes nothing in the app's own.
return function(need)
local letters, language, roles = need("letters"), need("language"), need("roles")
local set, lower, near, mean = letters.set, letters.lower, letters.near, letters.mean

-- { a field, what stands in it, must it be there }. What may stand there: SORTS, below. since: the kit it came with
local FIELDS = {
  -- goes_on: its things may go on when a program is replaced (replace.lua). saves: it gives things and the program
  -- itself what they had reached before (cards.lua)
  app = { { "name", "a text", true }, { "kit", "a number", true }, { "uses", "names" }, { "without", "names" },
    { "goes_on", "true", since = 3 }, { "saves", "true", since = 4 }, { "setup", "a function", true } },
  word = { { "name", "a name", true }, { "help", "a text", true }, { "example", "examples" }, { "takes", "a list" },
    { "any_order", "true" }, { "gives", "a text" }, { "parts", "a table" }, { "finds", "true" },
    { "changes", "a change" }, { "takes_time", "true" }, { "sets", "names" }, { "opens", "a text" },
    { "under", "a text" }, { "hints", "a table" },
    { "advice", "a list" }, { "empty_until", "a name" }, { "sound", "a text" }, { "made_of", "a C++ part" },
    { "run", "a function", true } },
  -- a value a word takes. The first two have no names: `{ "loud", "number", from = 0 }`
  take = { { 1, "a name", true }, { 2, "a text", true }, { "from", "a limit" }, { "above", "a limit" },
    { "to", "a limit" }, { "whole", "true" }, { "choices", "names" }, { "signs", "true" }, { "start", "anything" },
    { "maybe", "true" }, { "many", "true" }, { "of", "a text" }, { "own", "true" },
    { "check", "a function" } },                                      -- looks at a text: see `looked` in kit/check.lua
  hints = { { "more", "a text" } },
  -- a way people write the word, and what to write instead: see compiler/advice.lua
  advice = { { "typed", "a text", true }, { "says", "a text", true }, { "write", "a text" } },
  value = { { "name", "a name", true }, { "sort", "a name" }, { "holds", "a table" } },
  sort = { { "name", "a name", true } },                             -- one that no value has, only what a word gives
  setting = { { "name", "a name", true }, { "kind", "a text", true }, { "help", "a text", true },
    { "start", "anything", true }, { "from", "a limit" }, { "above", "a limit" }, { "to", "a limit" },
    { "whole", "true" }, { "follows", "names" }, { "moves_along", "true" }, { "two", "names" },
    { "sound", "a text" }, { "hidden", "true" }, { "get", "a function" }, { "set", "a function" } },
  -- goes_along: if its length changes, so does what is left of each wait in it (`look_at_lengths` in runtime.lua)
  unit = { { "name", "a name", true }, { "shown", "a name" }, { "goes_along", "true" },
    { "seconds", "a function", true } },
  hint = { { "names", "a text", true }, { "says", "a text", true }, { "given", "true" } },
  -- Between an app and whoever runs Tell. An event comes from there; one that `lasts` says how it is from now on, like
  -- where the mouse is, so a program that begins later is told too. `tells` goes there. An offer is there to be read
  event = { { "name", "a name", true }, { "takes", "a list" }, { "lasts", "true" }, { "run", "a function", true } },
  tells = { { "name", "a name", true }, { "takes", "a list" } },
  offers = { { "name", "a name", true }, { "run", "a function", true } },
  -- what whoever runs it says: `tell.open { apps = { "bells" }, ... }`, see host.lua
  open = { { "apps", "names", true }, { "folder", "a text" }, { "name", "a text" }, { "hears", "a table" },
    { "files", "a table" }, { "calendar", "a function" }, { "maths", "a table" }, { "chance", "a function" },
    { "patience", "a table" }, { "step", "a number" } },
}
-- what Tell itself tells whoever runs it, so no app can (host.lua says what each means)
local OWN = set "problem remark bug again begins replaced changed"
local SINCE_3 = set "remark replaced changed"                                -- one of kit 1 or 2 may have such a name
-- each kind, as a message calls one of it and more of it. A sort that an app has (`color`) is a kind too
local KINDS = {
  ["number"] = { "a number", "numbers" }, ["text"] = { "a text", "texts" }, ["shown"] = { "a value", "values" },
  ["yes or no"] = { "yes or no", "yes or no" }, ["time"] = { "a time", "times" }, ["list"] = { "a list", "lists" },
  ["named"] = { "values kept by a name", "values kept by a name" }, ["thing"] = { "a thing", "things" },
  ["new thing"] = { "the name of a thing", "names of things" }, ["any"] = { "a value", "values" },
  ["live"] = { "a text", "texts" }, ["file"] = { "the name of a file in quotes", "names of files" },
  ["taught word"] = { "the name of a word in quotes", "names of words" }, ["name"] = { "a name", "names" },
  ["nothing"] = { "nothing", "nothing" },
}
local ALONE = set "shown any live"                                   -- whatever comes fits, so each stands alone
local TEXT_FITS = set "text name file shown any live"                -- where a text may stand; and a `taught word`
TEXT_FITS["taught word"] = true
local FIRST = { ["new thing"] = true, ["live"] = true, ["taught word"] = true }      -- only a word's first value
local SETS = { ["number"] = true, ["text"] = true, ["yes or no"] = true, ["time"] = true, ["list"] = true }

-- ---------------------------------------------------------------- what stands in a field
local function a_table(v) return type(v) == "table" and getmetatable(v) == nil end
local function texts(v)
  if not a_table(v) or #v == 0 then return false end
  for _, x in ipairs(v) do if type(x) ~= "string" then return false end end
  return true
end
local function a_list(v) return a_table(v) and (#v > 0 or next(v) == nil) end
local function is(what) return function(v) return type(v) == what end end
local function a_text(v) return type(v) == "string" and v ~= "" end
-- "warm.h Warm", "parts/warm.h plumtree::Warm": the header, a space, and the struct, which may have a namespace
local function a_part(v)
  local header, struct = tostring(v):match("^(%S+) (%S+)$")
  if type(v) ~= "string" or not header or header:find("[^%w_%-%./]") then return false end
  local name = "[%a_][%w_]*"
  return (header:find("[%w_]%.h$") or header:find("[%w_]%.hpp$")) ~= nil
    and struct:gsub(name .. "::", ""):find("^" .. name .. "$") ~= nil
end
local SORTS = {
  ["a text"] = a_text, ["a name"] = is "string",
  ["a number"] = is "number", ["a function"] = is "function", ["true"] = function(v) return v == true end,
  ["a table"] = a_table, ["a list"] = a_list,
  ["names"] = texts, ["examples"] = function(v) return a_text(v) or texts(v) end,
  ["a change"] = function(v) return v == "always" or v == "between" end,
  ["a limit"] = function(v) return type(v) == "number" or type(v) == "table" and getmetatable(v) ~= nil end,
  ["a C++ part"] = a_part,
  ["anything"] = function() return true end,
}
local SAID = { ["names"] = "a list of names, like { \"one\", \"two\" }", ["examples"] = "a text, or a list of texts",
  ["a change"] = "\"always\" or \"between\"", ["a limit"] = "a number or a time",
  ["a C++ part"] = "a header and a struct, like \"warm.h Warm\"" }
local IN_LUA = { string = "a text", number = "a number", ["function"] = "a function", table = "a table" }

local function wrong(who, text) error(who .. ": " .. text, 0) end
-- An app that says an older kit works with an older Tell, and there it would break
local function came_with(who, what, kit)
  wrong(who, ("%s came with kit %d, so it needs `kit = %d`."):format(what, kit, kit)) end
local function all_of(t)                                             -- their names, to choose from
  local r = {}
  for k in pairs(t) do if type(k) == "string" then r[#r + 1] = k end end
  table.sort(r)
  return "`" .. table.concat(r, "`, `") .. "`"
end
-- there is none of that name in `t`: the one that was meant, or all there are
local function none(who, what, name, t)
  local slip, others = near(name, t)
  local there = next(t) == nil and "" or " There are: " .. all_of(t) .. "."
  wrong(who, ("there is no %s `%s`.%s"):format(what, name, slip and mean(slip, others) or there))
end
local function fields(who, sort, d)
  if not a_table(d) then wrong(who, "it is described by a table, like { name = \"ring\" }") end
  local known = {}
  for _, f in ipairs(FIELDS[sort]) do known[f[1]] = f end
  for k, v in pairs(d) do
    if not known[k] then none(who, "field", tostring(k), known) end
    local want = known[k][2]
    if v == "" and (want == "a text" or want == "examples") then
      wrong(who, ("`%s` has to be a text with something in it."):format(k)) end
    if not SORTS[want](v) then
      local is = type(v) == "table" and getmetatable(v) and "a table with a metatable" or IN_LUA[type(v)] or tostring(v)
      wrong(who, ("`%s` has to be %s, and it is %s."):format(k, SAID[want] or want, is))
    end
  end
  for _, f in ipairs(FIELDS[sort]) do
    if f[3] and d[f[1]] == nil then
      if f[1] == 1 then wrong(who, "its name is missing. It comes first, like { \"loud\", \"number\" }") end
      if f[1] == 2 then wrong(who, "its kind is missing. It comes second, like { \"loud\", \"number\" }") end
      wrong(who, ("`%s` is missing."):format(f[1]))
    end
  end
end
local function good_name(who, name)
  if name ~= lower(name) then
    wrong(who, ("there is a capital in its name. Names in Tell are lower case: `%s`"):format(lower(name))) end
  if letters.letters_to(name, 1, true) ~= #name or not select(2, letters.character(name, 1)) then
    wrong(who, "a name is one word of letters, and numbers after them.") end
  if language[name] then wrong(who, "that is one of Tell's own words. Pick another name.") end
end

-- What it is in a sound: one of those in roles.lua. what: "word" or "setting"
local ROLES = { word = {}, setting = {} }
for what, list in pairs(roles) do for _, r in ipairs(list) do ROLES[what][r[1]] = r[2] end end
local function role(who, what, d)
  if d.sound and not ROLES[what][d.sound] then none(who .. ", `sound`", "role", d.sound, ROLES[what]) end
end

-- ---------------------------------------------------------------- kinds
-- "list named" -> { "list", "named" }. sorts: those that apps have
local function kinds_of(who, text, sorts)
  local r, all = {}, " " .. text .. " "
  -- those of more than one word go through as one piece
  for kind in pairs(KINDS) do all = all:gsub(" " .. kind .. " ", " " .. kind:gsub(" ", "_") .. " ") end
  for piece in all:gmatch("%S+") do
    local k = piece:gsub("_", " ")
    if not KINDS[k] and not sorts[k] then
      local there = {}
      for _, t in ipairs { KINDS, sorts } do for x in pairs(t) do there[x] = true end end
      none(who, "kind", k, there)
    end
    r[#r + 1] = k
  end
  if #r == 0 then wrong(who, "its kind is empty.") end
  for _, k in ipairs(r) do if ALONE[k] and #r > 1 then
    wrong(who, ("the kind `%s` stands alone: whatever comes fits it."):format(k)) end end
  return r
end
local function has(kinds, kind)
  for _, k in ipairs(kinds) do if k == kind then return true end end
  return false
end
local function limits(who, t)                                        -- do `from`, `to` and the like fit the kind?
  local of = t.of or t.kinds
  local counts, choices = has(of, "number"), t.choices
  if t.whole and not counts then wrong(who, "`whole` is for a number.") end
  if t.from and t.above then wrong(who, "it has `from` and `above`. Only one of them can be where it begins.") end
  if t.signs and not choices then wrong(who, "`signs` goes with `choices`: any one sign is right too.") end
  for _, f in ipairs { "from", "above", "to" } do
    local want = type(t[f]) == "number" and "number" or "time"
    if t[f] ~= nil and not has(of, want) then wrong(who, ("`%s` is a %s, and its kind isn't."):format(f, want)) end
  end
  if choices and not has(t.kinds, "name") then wrong(who, "`choices` are for the kind `name`.") end
  for _, c in ipairs(choices or {}) do good_name(who .. (", choice `%s`"):format(c), c) end
end

-- ---------------------------------------------------------------- one value a word takes, and all of them
local function take(who, t, i, sorts)
  fields(who .. (", value %d"):format(i), "take", t)
  who = who .. (", value `%s`"):format(t[1])
  good_name(who, t[1])
  local r = { name = t[1], from = t.from, above = t.above, to = t.to, whole = t.whole, start = t.start,
    many = t.many, own = t.own, check = t.check, choices = t.choices, signs = t.signs,
    maybe = t.maybe or t.start ~= nil }
  r.kinds = kinds_of(who, t[2], sorts)
  if t.of then
    r.of = kinds_of(who, t.of, sorts)
    if not has(r.kinds, "list") then wrong(who, "`of` says what is in a list, and its kind isn't one.") end
  end
  limits(who, r)
  for _, k in ipairs(r.kinds) do
    if FIRST[k] and i > 1 then wrong(who, ("only the first value can be a `%s`."):format(k)) end end
  if t.maybe and t.start ~= nil then
    wrong(who, "it has `maybe` and `start`. With a `start` it may be left out already.") end
  if t.own and not has(r.kinds, "thing") then wrong(who, "`own` is for a thing.") end
  if t.check and not has(r.kinds, "text") then wrong(who, "`check` looks at a text, and its kind has no `text`.") end
  if t.check and has(r.kinds, "name") and not t.choices then
    wrong(who, "it has a `check` and may be a name, so `choices` has to say which names.") end
  return r
end
-- In any order nobody could say before the program runs which value a text is meant for
local function only_text(who, all)
  for _, a in ipairs(all) do for _, b in ipairs(a.check and all or {}) do for _, kind in ipairs(b.kinds) do
    if a ~= b and TEXT_FITS[kind] then
      wrong(who .. (", value `%s`"):format(a.name), ("it has a `check`, and `%s` may be a text too. "
        .. "In any order nobody knows then which one is meant."):format(b.name)) end
  end end end
end
local function takes(who, d, sorts)
  local r, seen, left_out = {}, {}, nil
  for i, t in ipairs(d.takes or {}) do
    local one = take(who, t, i, sorts)
    local at = who .. (", value `%s`"):format(one.name)
    if seen[one.name] then wrong(at, "there are two of that name.") end
    if one.many and (i < #d.takes or d.any_order) then wrong(at, "only the last value can be `many`, in order.") end
    if left_out and not one.maybe and not d.any_order then
      wrong(at, ("it must be given, and `%s` before it may be left out. Which one is meant then?")
        :format(left_out)) end
    left_out = left_out or one.maybe and one.name
    seen[one.name], r[i] = true, one
  end
  if d.any_order and #r < 2 then wrong(who, "`any_order` is for two values or more.") end
  if d.any_order then only_text(who, r) end
  return r
end

-- ---------------------------------------------------------------- a word
local function examples(who, d)                                      -- each one uses the word
  local all = type(d.example) == "table" and d.example or { d.example }
  for _, e in ipairs(all) do
    local used, i = false, 1
    while i <= #e do
      local c, letter = letters.character(e, i)
      local to = letter and letters.letters_to(e, i, true) or i + #c - 1
      used = used or lower(e:sub(i, to)) == d.name
      i = to + 1
    end
    if not used then wrong(who, ("its example doesn't use it: %s"):format(e)) end
  end
  return all
end
-- For a word that takes values, and what it gives has parts. An app may still have `x = on_screen.x player`, and nobody
-- can write that: the part goes behind brackets, `(on_screen player).x`. So each example is shown that way. Gives them,
-- and how the word is shown before a part: `(on_screen player)`
local TYPED = { '^%s+()"[^"]*"()', "^%s+()%b()()", "^%s+()%-?[%w_\128-\255][^%s,()]*()" }
local NO_VALUE = set "is and or has not"
local function values_end(e, at, most)                               -- where the values end that begin behind `at`
  for _ = 1, most do
    local from, to
    for _, typed in ipairs(TYPED) do if not from then from, to = e:match(typed, at + 1) end end
    if not from or NO_VALUE[e:sub(from, to - 1)] then break end
    at = to - 1
  end
  return at
end
local function before_a_part(d, all, takes, parts)
  local r, shown, names = {}, nil, {}
  for name in pairs(parts) do names[#names + 1] = name end
  table.sort(names)
  for i, e in ipairs(all) do
    r[i] = e
    local from, to = lower(e):find("%f[%w_]" .. d.name .. "%f[^%w_]")
    local part, behind = e:match("^%.([%w_]+)()", (to or 0) + 1)
    local first = part and behind - 1 or to
    local last = to and values_end(e, first, takes[#takes].many and #e or #takes)
    if to and last > first then
      local own = "(" .. e:sub(from, to) .. e:sub(first + 1, last) .. ")"
      shown = shown or own
      if not part and d.gives == "parts" and not e:find("^[%s)]*%)%.", last + 1) then part = names[1] end
      if part then r[i] = e:sub(1, from - 1) .. own .. "." .. part .. e:sub(last + 1) end
    end
  end
  return r, shown
end
local function result(who, d, sorts)                                 -- the kinds of what it gives, and of its parts
  if d.finds and d.gives then wrong(who, "`finds` gives yes or no already, so leave out `gives`.") end
  if d.parts and not d.gives then wrong(who, "it has `parts`, so it needs `gives` too: \"any\" or \"parts\".") end
  if d.gives == "parts" and not d.parts then wrong(who, "it gives \"parts\", and `parts` is missing.") end
  if d.changes and not (d.gives or d.finds) then
    wrong(who, "`changes` is about what it gives, and it gives nothing.") end
  local parts = d.parts and {}
  for name, kind in pairs(d.parts or {}) do
    if type(name) ~= "string" or type(kind) ~= "string" then
      wrong(who, "`parts` has each part with its kind, like { year = \"number\" }") end
    good_name(who .. (", part `%s`"):format(name), name)
    parts[name] = kinds_of(who .. (", part `%s`"):format(name), kind, sorts)
  end
  local plain = d.gives and d.gives ~= "never" and d.gives ~= "parts"
  return plain and kinds_of(who .. ", `gives`", d.gives, sorts) or nil, parts
end
local PIECES = set "NUMBER TEXT VALUE END"
local function advice(who, d)                                        -- are its pieces ones there are?
  for i, a in ipairs(d.advice or {}) do
    local at, n = who .. (", advice %d"):format(i), 0
    fields(at, "advice", a)
    for piece in a.typed:gmatch("%S+") do
      n = n + 1
      if piece:find("%u") and not PIECES[piece] then none(at, "piece", piece, PIECES) end
    end
    for k in (a.write or ""):gmatch("%S+") do
      if not tonumber(k) or not a.typed:match(("%S+%s+"):rep(tonumber(k) - 1) .. "%S") then
        wrong(at, ("`write` has the numbers of pieces in `typed`, from 1 to %d, and this is `%s`."):format(n, k)) end
    end
  end
end
-- A word that a C++ part works out in a sound. Its struct gets plain numbers, as many each time, and gives one
local function own_part(who, d, r)
  if d.made_of and d.sound ~= "own part" then
    wrong(who, "`made_of` goes with the role of a C++ part, so write `sound = \"own part\"` too.") end
  if d.sound ~= "own part" then return end
  if not d.made_of then
    wrong(who, "it is an `own part` in a sound, so `made_of` has to say which one, like \"warm.h Warm\".") end
  if #r.takes < 1 or #r.takes > 4 or d.any_order then
    wrong(who, "a C++ part takes one to four values, in one order.") end
  for i, t in ipairs(d.takes) do
    local plain = t[2] == "number" or t[2] == "time"
    for f in pairs(t) do plain = plain and (f == 1 or f == 2) end
    if not plain then wrong(who .. (", value `%s`"):format(r.takes[i].name),
      "a C++ part gets each value as a number, whatever it is. So say only its name and `number` or `time`.") end
  end
  if d.gives ~= "number" or d.finds then
    wrong(who, "a C++ part gives a number, so write `gives = \"number\"`.") end
end
-- first_kind: the app is of kit 1 or 2, where only the first kind of its first value said what that one is
local function word(who, d, sorts, first_kind)
  fields(who, "word", d)
  good_name(who, d.name)
  if d.hints then fields(who .. ", `hints`", "hints", d.hints) end
  advice(who, d)
  role(who, "word", d)
  if d.empty_until and not d.gives then wrong(who, "`empty_until` is about what it gives, and it gives nothing.") end
  local r = { described = d, name = d.name, run = d.run, takes = takes(who, d, sorts), examples = examples(who, d),
    first_kind = first_kind }
  if #r.takes > 0 and #r.examples == 0 then
    wrong(who, "`example` is missing. Every message about its values has it.") end
  r.gives, r.parts = result(who, d, sorts)
  if r.parts and #r.takes > 0 then
    r.examples, r.before_a_part = before_a_part(d, r.examples, r.takes, r.parts)
    r.described = {}
    for k, v in pairs(d) do r.described[k] = v end                   -- the app's own table stays as it is
    r.described.example = r.examples
  end
  own_part(who, d, r)
  local first = r.takes[1] and r.takes[1].kinds or {}
  if first_kind then first = { first[1] } end
  if has(first, "taught word") and (d.gives or d.finds) then
    wrong(who, "it gives what the taught word gives, so leave out `gives` and `finds`.") end
  if has(first, "live") and d.opens then wrong(who, "a word with a `live` value can't open lines.") end
  return r
end

-- ---------------------------------------------------------------- the rest
-- What Tell keeps on a thing for itself, see new_thing in own.lua. A field that came after kit 3 has a capital
-- in its middle, as no setting may: else an app that has a setting called so would be refused all at once
local KEPT = set "Card Gone Kind Lines Never Outer Own Parts Rare Rules Since Stays Then"
-- One that only its app knows. A name in a program is lower case, so with a capital it is never one of those
local function hidden_name(who, name)
  local begins, rest = name:match("^(%u)(.*)$")
  if not begins then
    wrong(who, "it is `hidden`, so its name begins with a capital: no program can have such a name.") end
  if KEPT[name] then wrong(who, "Tell keeps something by that name itself. Pick another one.") end
  good_name(who, lower(begins) .. rest)
end
local function setting(who, d, sorts)
  fields(who, "setting", d)
  if d.hidden then hidden_name(who, d.name) else good_name(who, d.name) end
  if d.hidden and (d.sound or d.two) then wrong(who, "it is `hidden`, so `sound` and `two` say nothing.") end
  role(who, "setting", d)
  local kinds = kinds_of(who, d.kind, sorts)
  for _, k in ipairs(kinds) do if not (SETS[k] or sorts[k]) then
    wrong(who, "a setting is a number, a text, yes or no, a time, a list or one of the app's sorts.") end end
  local works_out = type(d.start) == "function"
  if d.follows and not works_out then
    wrong(who, "it has `follows`, so `start` is a function of the thing that works it out.") end
  if works_out and not d.follows then
    wrong(who, "its `start` is a function, so `follows` has to say which settings it depends on.") end
  if d.two and #d.two ~= 2 then wrong(who, "`two` has two names of settings.") end
  if d.moves_along and not has(kinds, "number") then wrong(who, "`moves_along` is for a number.") end
  if d.whole and (d.follows or d.moves_along) then
    wrong(who, "there is one for the whole program, so it can't follow or move along with a thing.") end
  if (d.get == nil) ~= (d.set == nil) then
    wrong(who, ("it has `%s`, so `%s` is missing. A value that is in the host is read there and written there.")
      :format(d.get and "get" or "set", d.get and "set" or "get")) end
  if d.get and d.moves_along then
    wrong(who, "with `get` it is the host that has the place, so the host moves the parts along, and `moves_along` "
      .. "can't. What a part belongs to says `app.outer`.") end
  local r = { described = d, name = d.name, kinds = kinds, from = d.from, above = d.above, to = d.to }
  limits(who, r)
  return r
end
local function good_sort(who, name)
  good_name(who, name)
  if KINDS[name] then
    wrong(who, ("`%s` is a kind of Tell's own, so a sort can't be called that."):format(name)) end
end
local function sort(who, d) fields(who, "sort", d); good_sort(who, d.name) end
local function value(who, d)
  fields(who, "value", d)
  good_name(who, d.name)
  if d.sort then good_sort(who, d.sort) end
  for _, k in ipairs { "name", "sort" } do
    if d.holds and d.holds[k] ~= nil then
      wrong(who, ("`holds` can't have a `%s`: the value has one."):format(k)) end
  end
end
local function unit(who, d)
  fields(who, "unit", d)
  for _, name in ipairs { d.name, d.shown } do
    good_name(who, name)
    if name == "s" or name == "ms" then wrong(who, ("`%s` is Tell's own unit."):format(name)) end
  end
end
-- An event or a `tells`, in the shape in which check.lua takes a word. before_3: the app is of kit 1 or 2
local function message(who, what, d, sorts, before_3)
  fields(who, what, d)
  good_name(who, d.name)
  if what == "tells" and OWN[d.name] and not (before_3 and SINCE_3[d.name]) then
    wrong(who, "Tell tells that itself. Pick another name.") end
  local list = takes(who, d, sorts)
  for _, t in ipairs(list) do if t.check then
    wrong(who .. (", value `%s`"):format(t.name), "only a value of a word can have a `check`.") end end
  for _, t in ipairs(list) do for _, kind in ipairs(t.kinds) do
    if FIRST[kind] then wrong(who, ("only a word can take a `%s`."):format(kind)) end end end
  return { described = d, name = d.name, takes = list, examples = {} }
end
local function offers(who, d) fields(who, "offers", d); good_name(who, d.name) end
local function hint(who, d)
  fields(who, "hint", d)
  for name in d.names:gmatch("%S+") do good_name(who .. (", name `%s`"):format(name), name) end
end

return { FIELDS = FIELDS, KINDS = KINDS, ROLES = ROLES, OWN = OWN, wrong = wrong, came_with = came_with, none = none,
  fields = fields, has = has, word = word, setting = setting, value = value, sort = sort, unit = unit, hint = hint,
  message = message, offers = offers }
end
