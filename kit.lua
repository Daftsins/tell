-- The kit: the one way to bring words, values, settings and units into Tell. An app is a file that gives plain data and
-- one function, `{ name = "bells", kit = 1, uses = { "library" }, setup = function(app) ... end }`. Here is what loads
-- it: each app once, those it uses first. What they bring goes into the vocabulary of a runtime.
-- Mistakes in a description, and two apps that bring the same name, are told here to who writes the app, by throwing.
--   kit/describe.lua   what may be said about a word, a value, a setting, a unit, and is it said well?
--   kit/check.lua      the check of what a word gets, and every message about it
--   kit/surface.lua    `app`: what an app can use
--   kit/outside.lua    events, tells, offers: what stands between an app and whoever runs Tell
-- What it brought can be written down (vocabulary.lua): kit/page.lua in plain words, kit/list.lua as facts, and
-- kit/changes.lua says which of them programs count on.
return function(need)
local letters, limits, describe = need("letters"), need("limits"), need("kit/describe")
local check, surface, outside = need("kit/check"), need("kit/surface"), need("kit/outside")
local wrong, none, has, KIT = describe.wrong, describe.none, describe.has, need("version").kit
local came_with = describe.came_with
local unpack = table.unpack or unpack

-- ---------------------------------------------------------------- the vocabulary
-- All that apps bring, by name. It stands in the runtime (`T.vocabulary`); the compiler reads it and changes nothing.
-- `app` in an entry is who brings it, `says` its description. A field of the description keeps its name. The rest is
-- worked out here, once:
--   words: example ("For example: ..."), more (`hints.more`), parts (part -> its kinds), goes_under (what is told when
--       an `under` word stands elsewhere), run (with its checks before it)
--     takes, result: its values and what it gives, looked through (describe.lua): kinds as lists, not as a text;
--       phrase: what may stand there, in plain words. looked: of a value with a `check`, see `before` in check.lua
--     least, most: how many values. wants: what each one is, for a name nobody knows: "text", "thing", "list" ...
--     first_kind: it takes names, and its app is of kit 1 or 2: so a name gives way to all else that is called so
--     names, signs: the first value can only be one of these names, or any one sign. choices: names it takes beside
--       other kinds, or further on. Which value takes which stands in `takes`
--     lists: which values can only be a list. value: it gives something. gives_new: that is the thing it brings, so the
--       word may stand alone too, and lines may stand under it either way
--     sound: its role in a sound (roles.lua), also of a setting. Without one it isn't possible there
--     made_of: the header and the struct of the C++ part that works it out there, for the role `own part`
--     makes, live, by_name, own: its first value is a new thing, stays up to date, is a taught word, is one's own part
--   values: name, sort. sorts: sort -> the names of its values, in the order in which they were brought
--   settings: name, kinds, start, maybe, follows, work_out, whole,
--     moves_along, two, sound, phrase, fits (gives the value back, or tells). One that is `hidden` isn't here, only in
--     `T.settings`: so the compiler, the pages and the marks never see it
--     get, set: it is in the host. read: gives its value where a thing has none of it, which is so if it is in the host
--     or worked out. outside: the host may change it at any time, or one that it is worked out from
--   units: name, shown, seconds, goes_along; also in order, from 1 on
--   along: those of them that go along, in order. Missing if none does. look: its length, or nil and what is wrong
--   events, tells, offers: see kit/outside.lua. Not for the compiler
--   puts: app -> yes, if it puts things into a program (`who_puts`). Missing if none does
--   hints, given_hints: name -> what is told. apps: in order, used ones first, and each by its name: its description

-- what a name nobody knows was meant to be, by what may stand there: the first of these
local WANTS = { { "text", "text" }, { "shown", "text" }, { "live", "text" }, { "file", "text" },
  { "taught word", "text" }, { "thing", "thing" }, { "new thing", "thing" }, { "list", "list" }, { "number", "value" },
  { "time", "time" } }
local function wanted(takes)
  for _, x in ipairs(WANTS) do for _, t in ipairs(takes) do if has(t.kinds, x[1]) then return x[2] end end end
  return "value"
end
local function wants(w)
  local r = {}
  -- in any order each value may be any of them
  for i, t in ipairs(w.takes) do r[i] = wanted(w.described.any_order and w.takes or { t }) end
  return r
end
local function set_of(list) return list and letters.set(table.concat(list, " ")) or nil end
local function only_names(t) return #t.kinds == 1 and t.kinds[1] == "name" end
local function other_choices(w)                                      -- `down` in `rounded 2.7 down`
  local r
  for i, t in ipairs(w.takes) do
    if t.choices and (i > 1 or w.described.any_order or not w.first_kind and not only_names(t)) then
      r = r or {}
      for _, c in ipairs(t.choices) do r[c] = true end
    end
  end
  return r
end
local LISTS = { ["list"] = true, ["named"] = true }
local function lists(w)                                              -- the values that can only be a list, by place
  local r
  if w.described.any_order then return nil end
  for i, t in ipairs(w.takes) do
    local only = true
    for _, k in ipairs(t.kinds) do only = only and LISTS[k] end
    if only then r = r or {}; r[i] = true end
  end
  return r
end
local function takes_into(w, r)
  local takes = w.takes
  local a, least = takes[1], 0
  for _, t in ipairs(takes) do if not t.maybe then least = least + 1 end end
  r.least, r.most = least, not (a and takes[#takes].many) and #takes or nil
  if not a then return end
  r.wants, r.lists, r.choices = wants(w), lists(w), other_choices(w)
  -- A bare word is always one of its own names only where nothing but a name can stand. One more stays as it was in kit
  -- 2: a first value that says `name` before its other kinds and has no `choices`. Any word may be meant there. An app
  -- of kit 1 or 2 counts on more of that: what stands first in its first value is what it is
  local named = only_names(a) or a.kinds[1] == "name" and (w.first_kind or not a.choices)
  if named and not w.described.any_order then r.names, r.signs = set_of(a.choices) or true, a.signs end
  local function may_be(kind)
    if w.first_kind then return a.kinds[1] == kind or nil end
    return has(a.kinds, kind) or nil
  end
  r.makes, r.live, r.by_name = may_be("new thing"), may_be("live"), may_be("taught word")
  r.own = a.own
end
-- before_a_part: how a word that takes values is written where a part of it is asked, `(on_screen player)`
local function word_entry(w, app, example)
  local d = w.described
  local r = { name = w.name, app = app, says = d, example = example, more = d.hints and d.hints.more, parts = w.parts,
    before_a_part = w.before_a_part,
    advice = d.advice, empty_until = d.empty_until, gives = d.gives, finds = d.finds, changes = d.changes,
    takes_time = d.takes_time, sets = d.sets, opens = d.opens, under = d.under, sound = d.sound, made_of = d.made_of }
  r.takes, r.result = w.takes, w.gives
  for _, t in ipairs(w.takes) do if t.choices then r.first_kind = w.first_kind or nil end end
  takes_into(w, r)
  r.value = w.gives ~= nil or w.parts ~= nil or d.finds or r.by_name
  -- in kit 1 and 2 one that gives something is only a value
  r.gives_new = r.makes and not w.first_kind and d.gives == "thing" or nil
  return r
end

-- ---------------------------------------------------------------- who brings what
-- Words, values and settings have one name between them, units their own. Two of one name are told: never does the
-- order decide.
local function claims()
  local owners = { name = {}, unit = {}, hint = {}, ["hint about a value"] = {}, event = {}, tells = {}, offers = {} }
  local function claim(app, what, name)
    local group = owners[what] or owners.name
    local was = group[name]
    group[name] = was or { app = app, what = what }
    if not was then return end
    if was.what ~= what then
      if was.app == app then
        wrong(app, ("`%s` is here twice, as a %s and as a %s."):format(name, was.what, what)) end
      error(("%s brings the %s `%s`, and %s the %s `%s`."):format(was.app, was.what, name, app, what, name), 0)
    end
    if was.app == app then wrong(app, ("the %s `%s` is here twice."):format(what, name)) end
    error(("%s and %s both bring the %s `%s`."):format(was.app, app, what, name), 0)
  end
  return claim, owners
end

-- ---------------------------------------------------------------- what happens, and who wants to know
local SLOTS = { ["start"] = "on_start", ["new"] = "on_new", ["before step"] = "before_step",
  ["after step"] = "after_step", ["stop"] = "on_stop", ["anew"] = "on_anew", ["gone"] = "on_gone",
  ["replaced"] = "on_replaced", ["held"] = "on_held" }
-- Does what an app has for something from outside its words, and gives back one value. A mistake in it is that app's:
-- all else goes on. what: "`stop`", for who wrote the app
local function guard(T, app, what, fn, ...)
  local found, count, given = nil, select("#", ...), { ... }
  local ok, r = T.unseen(xpcall, function() return fn(unpack(given, 1, count)) end,
    function(e) found = T.trace(); return e end)
  if ok then return r end
  limits.through(ok, r)
  T.nobody_does()
  local trace = found and found.trace or ""
  T.problem(T.mistake("told", T.broken(app, ("%s, %s: %s\n%s"):format(app, what, tostring(r), trace))), found)
end
local SINCE = { ["anew"] = 3, ["gone"] = 3, ["replaced"] = 3, ["held"] = 4 }      -- its kit, if not the first
local function hooks(T, kits)                                        -- gives on(app, when, fn)
  local all = {}
  for when, slot in pairs(SLOTS) do
    local list = {}
    all[when] = list
    T[slot] = function(a, b) for _, h in ipairs(list) do guard(T, h.app, "`" .. when .. "`", h.call, a, b) end end
  end
  -- One that goes before each app has heard its `new` ("early"): an app of kit 4 hears of it behind that `new`
  -- ("late"), or nothing if none comes. An older one hears it at once, as it was: it may have noted what it put there
  function T.on_gone(me, how)
    for _, h in ipairs(all["gone"]) do if not how or (kits[h.app] >= 4) == (how == "late") then
      guard(T, h.app, "`gone`", h.call, me)
    end end
  end
  return function(app, when, fn)
    if not all[when] then none(app, "moment", tostring(when), all) end
    local since = SINCE[when] or 1
    if kits[app] < since then came_with(app, ("`app.on(\"%s\")`"):format(when), since) end
    if type(fn) ~= "function" then wrong(app, ("`app.on(\"%s\")` needs a function."):format(when)) end
    table.insert(all[when], { app = app, call = fn })
  end
end

-- Which things does an app put into a program? Gives puts(app, fn, late). The compiler goes by `puts` in the
-- vocabulary, app -> yes: then nobody can be sure how many of a thing there are, and with which values it begins. The
-- runtime asks `T.puts` about each thing at the left edge, for each program
local function who_puts(T, kits)
  local all = {}
  return function(app, fn, late)
    if type(fn) ~= "function" then wrong(app, "`app.puts` needs a function that says yes or no for a name.") end
    if kits[app] < 3 then came_with(app, "`app.puts`", 3) end
    if late then wrong(app, "`app.puts` belongs in `setup`: a program is read by what it says.") end
    all[#all + 1] = { app = app, says = fn }
    T.vocabulary.puts = T.vocabulary.puts or {}
    T.vocabulary.puts[app] = true
    function T.puts(name)
      local yes = false
      for _, a in ipairs(all) do yes = guard(T, a.app, "`puts`", a.says, name) and true or yes end
      return yes
    end
  end
end

-- ---------------------------------------------------------------- what an app brings, one by one
-- `K` is one Tell with its apps: T, the runtime; vocabulary, its own; fetch, gives a file; checks (check.lua); app_for
-- (surface.lua); guard, for this T; on, see `hooks`; puts, see `who_puts`; claim and owners, see `claims`; sorts:
-- sort -> its first value; loaded; kits: app -> its kit; uses: app -> the apps it uses; left: word -> who left it out;
-- with: app -> the words
-- a program gets with it; wanted: word -> an app that was asked for and has it.
local function who_is(app, what, name) return ("%s, %s `%s`"):format(app, what, tostring(name)) end

local ADD = {}
function ADD.value(K, app, d)
  describe.value(who_is(app, "value", d.name), d)
  K.claim(app, "value", d.name)
  local v = { name = d.name, sort = d.sort }
  for k, x in pairs(d.holds or {}) do v[k] = x end
  if d.sort then K.sorts[d.sort] = K.sorts[d.sort] or v end
  K.T.names[d.name] = v
  if d.sort then
    local all = K.vocabulary.sorts
    all[d.sort] = all[d.sort] or {}
    table.insert(all[d.sort], d.name)
  end
  K.vocabulary.values[d.name] = { name = d.name, app = app, says = d, sort = d.sort }
  return v
end
function ADD.sort(K, app, d)                                         -- one that only words give, like a place
  describe.sort(who_is(app, "sort", d.name), d)
  K.sorts[d.name] = K.sorts[d.name] or { name = d.name, sort = d.name }
end
function ADD.unit(K, app, d)
  local T, who, units = K.T, who_is(app, "unit", d.name), K.vocabulary.units
  describe.unit(who, d)
  if d.goes_along and K.kits[app] < 4 then came_with(who, "`goes_along`", 4) end
  local shown = d.shown or d.name
  K.claim(app, "unit", d.name)
  if shown ~= d.name then K.claim(app, "unit", shown) end
  local u = { name = d.name, shown = shown, app = app, says = d, goes_along = d.goes_along }
  local function wrong_length(ok, n)
    return ("%s: `seconds` has to give a number above 0, and it %s."):format(who,
      ok and "gave " .. T.what(n) or "says: " .. tostring(n))
  end
  function u.seconds()                                               -- asked each time it is used
    local ok, n = limits.through(pcall(d.seconds))
    if ok and type(n) == "number" and n > 0 then return n end
    T.fail(T.broken(d.name, wrong_length(ok, n)))
  end
  units[d.name], units[shown], units[#units + 1] = u, u, u
  if not u.goes_along then return end
  function u.look()                                                  -- the same, and nothing is told
    local ok, n = pcall(d.seconds)
    if ok and type(n) == "number" and n > 0 then return n end
    limits.through(ok, n)
    return nil, wrong_length(ok, n)
  end
  -- What an app does before a step may stop its clock. Only with such a unit, for a step is on the way of all others
  if not K.vocabulary.along then
    local own = T.before_step
    function T.before_step() own(); T.stepped() end
  end
  K.vocabulary.along = K.vocabulary.along or {}
  table.insert(K.vocabulary.along, u)
end
local function used_by(K, app, other)                                -- also through one that it uses
  for _, name in ipairs(K.uses[app] or {}) do if name == other or used_by(K, name, other) then return true end end
  return false
end
-- In an app a word may be wrong for another reason than in one it uses, so its own hint takes the place of that one
function ADD.hint(K, app, d)
  describe.hint(who_is(app, "hint", d.names), d)
  local list = d.given and K.vocabulary.given_hints or K.vocabulary.hints
  local what = d.given and "hint about a value" or "hint"
  for name in d.names:gmatch("%S+") do
    local was = K.owners[what][name]
    if was and used_by(K, app, was.app) then K.owners[what][name] = nil end
    K.claim(app, what, name)
    list[name] = d.says
  end
end

-- What takes values waits until all of its app is said: it may take a sort that comes further down.
-- "a number from 0 to 9". Nobody is asked to give nothing
local function said_kinds(K, t, kinds)
  local r = {}
  for _, k in ipairs(kinds) do if k ~= "nothing" then r[#r + 1] = k end end
  return #r > 0 and K.checks.phrase(t, r, false) or nil
end
local LATER = { event = outside.event, tells = outside.tells, offers = outside.offers }
function LATER.setting(K, app, d)
  local who, name = who_is(app, "setting", d.name), d.name
  local s = describe.setting(who, d, K.sorts)
  for _, new in ipairs { "hidden", "get", "set" } do
    if d[new] and K.kits[app] < 3 then came_with(who, "`" .. new .. "`", 3) end end
  K.claim(app, "setting", name)
  local maybe, start = d.start == K.T.nothing or nil, d.start
  if d.follows then start = nil end                                  -- it comes at the end, in `first_values`
  if start ~= nil and not maybe then
    local bad, fitted = K.checks.wrong_start(s, start)
    if bad then wrong(who, bad) end
    start = fitted
  end
  local entry = { name = name, app = app, says = d, kinds = s.kinds,
    fits = K.checks.setting(s), start = start, maybe = maybe, follows = d.follows, work_out = d.follows and d.start,
    whole = d.whole, moves_along = d.moves_along, two = d.two, sound = d.sound,
    phrase = said_kinds(K, s, s.kinds), get = d.get, set = d.set }
  entry.read = d.get and function(t) return K.T.host_value(t, name, entry) end or entry.work_out
  K.T.settings[name] = entry
  if not d.hidden then K.vocabulary.settings[name] = entry end
  return s
end
function LATER.word(K, app, d)
  local who = who_is(app, "word", d.name)
  local w = describe.word(who, d, K.sorts, K.kits[app] < 3)
  w.app = app
  for _, t in ipairs(w.takes) do
    if t.check and K.kits[app] < 3 then came_with(("%s, value `%s`"):format(who, t.name), "`check`", 3) end
    t.phrase = said_kinds(K, t, t.kinds)
    if t.start ~= nil then
      local bad, fitted = K.checks.wrong_start(t, t.start)
      if bad then wrong(("%s, value `%s`"):format(who, t.name), bad) end
      t.start = fitted
    end
  end
  K.claim(app, "word", d.name)
  local r = word_entry(w, app, K.checks.example_of(w))
  w.later = K.kits[app] >= 4
  r.run = K.checks.word(w)
  K.vocabulary.words[d.name] = r
end

-- What names other things that apps bring: is it there?
local function under(K, who, d)                                      -- and where a word like `fast` goes
  local open, opens = {}, {}
  for name, x in pairs(K.vocabulary.words) do if x.opens and not x.under then
    opens[x.opens] = true
    if x.opens == d.under then open[#open + 1] = "`" .. name .. "`" end
  end end
  if #open == 0 then none(who, "word that opens", d.under, opens) end
  table.sort(open)
  K.vocabulary.words[d.name].goes_under = ("`%s` goes under a %s line, moved in.")
    :format(d.name, table.concat(open, " or "))
end
local function names_there(K, app, said)
  local settings, words = K.T.settings, K.vocabulary.words
  local function there(who, field, names)
    for _, name in ipairs(names or {}) do
      if not settings[name] then none(("%s, `%s`"):format(who, field), "setting", name, settings) end end
  end
  for _, d in ipairs(said.setting) do
    for _, field in ipairs { "follows", "two" } do there(who_is(app, "setting", d.name), field, d[field]) end end
  for _, d in ipairs(said.word) do
    there(who_is(app, "word", d.name), "sets", d.sets)
    if d.empty_until and not words[d.empty_until] then
      none(who_is(app, "word", d.name) .. ", `empty_until`", "word", d.empty_until, words) end
    if d.under then under(K, who_is(app, "word", d.name), d) end
  end
end
-- A setting that is worked out begins with what that gives for a thing nobody gave anything yet.
local function first_values(K, app, said, shapes)
  local settings = K.T.settings
  local fresh = setmetatable({}, { __index = function(t, k)
    local s = settings[k]
    if s and s.work_out then return s.work_out(t) end
    return s and s.start
  end })
  for i, d in ipairs(said.setting) do if d.follows then
    local who = who_is(app, "setting", d.name)
    local ok, v = pcall(d.start, fresh)
    if not ok then wrong(who, "its `start` can't work it out for a new thing: " .. tostring(v)) end
    local bad, fitted = K.checks.wrong_start(shapes[i], v)
    if bad then wrong(who, bad) end
    settings[d.name].start = fitted
  end end
end
local function from_outside(K, said)                                 -- one may follow another that comes further down
  local settings, more = K.T.settings, nil
  repeat
    more = false
    for _, d in ipairs(said.setting) do
      local s, yes = settings[d.name], d.get ~= nil
      for _, name in ipairs(d.follows or {}) do yes = yes or settings[name].outside end
      if yes and not s.outside then s.outside, more = true, true end
    end
  until not more
end

-- ---------------------------------------------------------------- loading
local function setup(K, folder, d)
  local app, said, add, ready = d.name, {}, {}, false
  for what in pairs(LATER) do said[what] = {} end
  local function taken(what, fn)
    add[what] = function(x)
      if type(x) ~= "table" then wrong(app, ("`app.%s` takes a table, like { name = \"ring\" }"):format(what)) end
      return fn(x)
    end
  end
  for what, fn in pairs(ADD) do taken(what, function(x) return fn(K, app, x) end) end
  for what, list in pairs(said) do taken(what, function(x) list[#list + 1] = x end) end
  function add.on(when, fn) K.on(app, when, fn) end
  function add.tell(name, ...)                                       -- also one of an app that it uses
    local t = K.vocabulary.tells[name] or none(app, "`tells`", tostring(name), K.vocabulary.tells)
    t.tell(...)
  end
  function add.look(name)                                            -- an offer, also of an app that it uses
    local o = K.vocabulary.offers[name] or none(app, "offer", tostring(name), K.vocabulary.offers)
    return o.look()
  end
  function add.call(name, me, ...)                                   -- a word, also of an app that it uses
    local w = K.vocabulary.words[name] or none(app, "word", tostring(name), K.vocabulary.words)
    return K.T.unseen(w.run, me, ...)
  end
  function add.puts(fn) K.puts(app, fn, ready) end
  local files = {}
  local function file(path)                                          -- each file once
    if files[path] == nil then files[path] = K.fetch(folder .. "/" .. path) end
    return files[path]
  end
  d.setup(K.app_for(app, add, file, d.kit))
  ready = true
  local shapes = {}
  for i, x in ipairs(said.setting) do shapes[i] = LATER.setting(K, app, x) end
  for _, what in ipairs { "word", "event", "tells", "offers" } do
    for _, x in ipairs(said[what]) do LATER[what](K, app, x) end end
  names_there(K, app, said)
  first_values(K, app, said, shapes)
  from_outside(K, said)
end
local function leave_out(K, app, names)                              -- `without`: words of the apps it uses
  local words = K.vocabulary.words
  for _, name in ipairs(names) do
    if not words[name] and not K.left[name] then none(app .. ", `without`", "word", name, words) end
    words[name], K.owners.name[name], K.left[name] = nil, nil, K.left[name] or app
  end
end
-- the words a program gets with this app: its own and those of the apps it uses, but for what it leaves out
local function words_with(K, d)
  local r = {}
  for _, other in ipairs(d.uses or {}) do for w in pairs(K.with[other]) do r[w] = true end end
  for _, w in ipairs(d.without or {}) do r[w] = nil end
  for w, x in pairs(K.vocabulary.words) do if x.app == d.name then r[w] = true end end
  return r
end
-- An app that whoever runs Tell asked for has all its words, or it is told: another one may have left one out for all
local function asked_for(K, name)
  for w in pairs(K.with[name]) do K.wanted[w] = K.wanted[w] or name end
  local gone = {}
  for w in pairs(K.wanted) do if not K.vocabulary.words[w] then gone[#gone + 1] = w end end
  table.sort(gone)
  local w = gone[1]
  if w then wrong(K.left[w], ("it leaves out `%s`, and %s needs that word. The two can't run together.")
    :format(w, K.wanted[w])) end
end
local function load_app(K, name)
  if K.loaded[name] then return end
  if K.loaded[name] == false then wrong(name, "it uses an app that uses it again.") end
  K.loaded[name] = false
  local d = K.fetch(name .. "/words")
  -- first of all: a newer kit may have fields that nobody knows here
  if type(d) == "table" and type(d.kit) == "number" and d.kit > KIT then
    wrong(name, ("it needs kit %d, and this Tell has kit %d. A newer Tell can run it."):format(d.kit, KIT)) end
  describe.fields(name, "app", d)
  for _, f in ipairs(describe.FIELDS.app) do
    if f.since and d[f[1]] and d.kit < f.since then came_with(d.name, "`" .. f[1] .. "`", f.since) end end
  -- the compiler goes by it, as by `puts`: then nobody can be sure with which values the left edge begins
  if d.saves then K.vocabulary.saves = true end
  for _, other in ipairs(d.uses or {}) do load_app(K, other) end
  K.uses[d.name], K.kits[d.name] = d.uses or {}, d.kit
  if d.kit >= 4 then K.T.holds = true end                            -- this one may hold a thing (held.lua)
  if d.kit >= 4 then K.vocabulary.holds = true end                   -- and the compiler knows (compiler/lines.lua)
  leave_out(K, d.name, d.without or {})
  setup(K, name, d)
  K.loaded[name], K.with[name] = true, words_with(K, d)
  table.insert(K.vocabulary.apps, name)
  K.vocabulary.apps[name] = d
end

-- T: a runtime. fetch(path): what a file in the folder of the apps gives, like "bells/words". Gives bring(name), which
-- fills T.vocabulary.
local function open(T, fetch)
  local claim, owners = claims()
  local kits = {}
  local K = { T = T, vocabulary = T.vocabulary, fetch = fetch, checks = check(T), app_for = surface(T),
    on = hooks(T, kits), claim = claim, owners = owners, sorts = {}, loaded = {}, left = {}, with = {}, uses = {},
    kits = kits, wanted = {} }
  K.puts = who_puts(T, K.kits)
  function K.guard(...) return guard(T, ...) end
  function K.bring(name) load_app(K, name); asked_for(K, name) end
  return K.bring
end
return { open = open }
end
