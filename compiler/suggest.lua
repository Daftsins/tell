-- The list while somebody types: the words that can stand at the caret, each with what it does and an example.
-- What stands there and what is wanted says place.lua. Here is which names fit, in which order, and what a row says.
-- Takes the program, the line, the text of that line up to the caret, and the vocabulary; files as for `compile`.
-- Gives the rows, or nothing where the list stays away; whether it comes by itself, or only when it is asked; and how
-- many bytes of the word are typed already.
-- A row: name; kind: "tell" (a word of Tell), "app" (of an app), "thing" (a thing of the program) or "own" (another
-- name of the program), or "typed" (no word, but how to type a value: `2s`, see typed.lua); help; example.
return function(need)
local language, parts, said = need("language"), need("parts"), need("compiler/parts_said")
local program, meaning, place = need("compiler/program"), need("compiler/meaning"), need("compiler/place")
local typed, wanted, steps = need("compiler/typed"), need("compiler/wanted"), need("compiler/sound/steps")
local ALWAYS = wanted.ALWAYS
local look, refused, letters = need("compiler/sound/look"), need("compiler/sound/refused"), need("letters")
local first, name_at, word_at, set_of = program.first, program.name_at, program.word_at, wanted.set_of
local set, sorted = letters.set, letters.sorted

-- The order (chosen 2026-12-25). In a group they go by the alphabet, but the names of a word stay as its app has them
local TYPED = -0.5                                                   -- what a person types itself, there
local ASKED, ASKED_THING, ALSO = 0, 0.5, 0.8                         -- below 1: the place asks for these by name
local LINES, IT, SCOPE, MAIN, THING, TAUGHT, SETTING = 1, 1.5, 2, 3, 4, 5, 6      -- the person's own, the nearest first
local APP, TELL = 7, 20                                              -- the open app, 8: those it uses, 9: theirs ...
local BY_PART, BETWEEN = 30, 70                                      -- behind all those that fit as a whole

-- ---------------------------------------------------------------- the rows
-- L: W, what stands at the caret; rows; seen: name -> it is there, for the first one of a name is the one it means;
-- depth: app -> how far it is from the one that is open
local function add(L, name, rank, kind, say)                         -- say(): its help and its example
  if L.seen[name] or name:find(place.HERE, 1, true) then return end
  L.seen[name] = true
  if name:sub(1, #L.W.typed) ~= L.W.typed then return end
  L.rows[#L.rows + 1] = { name = name, kind = kind, rank = name == L.W.typed and -1 or rank, at = #L.rows, say = say }
end
local function depths(app)                                           -- open are those that no other one uses
  local r, used = {}, {}
  for _, name in ipairs(app.apps or {}) do for _, x in ipairs(app.apps[name].uses or {}) do used[x] = true end end
  local function go(name, n)
    if r[name] and r[name] <= n then return end
    r[name] = n
    for _, x in ipairs(app.apps[name] and app.apps[name].uses or {}) do go(x, n + 1) end
  end
  for _, name in ipairs(app.apps or {}) do if not used[name] then go(name, 0) end end
  return r
end
local function by_app(L, x) return APP + math.min(L.depth[x.app] or 0, TELL - APP - 1) end

-- ---------------------------------------------------------------- what a row says
local KIND = { ["yes or no"] = "Yes or no.", ["nothing"] = "Nothing.", ["any"] = "A value.",
  ["named"] = "Values kept by a name." }
local function a_kind(k) return KIND[k] or (k:find("^[aeiou]") and "An " or "A ") .. k .. "." end
local function example_of(w)
  local e = w.says and w.says.example
  return type(e) == "table" and e or { e }
end
local function of_app(w, L) return function()
  local turn = L and L.W.slots[1] and L.W.slots[1].turn              -- `every sample`
  return w.says and w.says.help, turn and "every " .. w.name or example_of(w)[1]
end end
local function of_tell(L, v) return function()
  local l, P = language[v], L.W.P
  -- in a sound there is only one such line
  local turn = L.W.sound and v == "every" and refused.with_role(P.app.words, "turn")
  return l.help, turn and v .. " " .. turn or l.example or l.like
end end
local function where(L, line)
  return L.files and L.files.where and L.files.where(line, L.W.line) or "line " .. line
end
local function on_line(L, form, line) return function()              -- form: %s is the line
  return form:format(where(L, line)), place.typed_line(L.W.P, line)
end end
local function of_setting(s) return function()
  return s.says.help, s.name .. " = " .. typed.first_value(s)
end end
-- `color = red`, or `move left` if no setting has that sort
local function of_value(L, x) return function()
  local app, best = L.W.P.app, nil
  for _, v in ipairs(sorted(app.settings)) do
    local s = app.settings[v]
    local fits = set_of(s.kinds or {})[x.sort]
    if fits and (not best or v == x.sort or best.whole and not s.whole and best.name ~= x.sort) then best = s end
  end
  if best then return a_kind(x.sort), best.name .. " = " .. x.name end
  for _, v in ipairs(sorted(app.words)) do
    for _, t in ipairs(app.words[v].takes or {}) do for _, k in ipairs(t.kinds) do
      if k == x.sort then return a_kind(k), v .. " " .. x.name end end end
  end
  return a_kind(x.sort), x.name
end end
-- An example of the word that has one of its names, with this one in its place: `rounded 2.7 down`
local function of_choice(c, x) return function()
  local help = ("One of the names that go with `%s`."):format(x.word.name)
  for _, e in ipairs(example_of(x.word)) do for _, other in ipairs(x.names) do
    local r, n = e:gsub("%f[%w_]" .. other .. "%f[^%w_]", c)
    if n > 0 then return help, r end
  end end
  return help, x.word.name .. " " .. c
end end
local function of_part(name) return function() return said[name].help, said[name].example end end

-- ---------------------------------------------------------------- does it fit?
-- What may come out of a part: `bag.first` may be anything, of a text there are only numbers and lists
local OF_PART = { thing = {} }
for sort, list in pairs(parts) do
  for _, gives in pairs(list) do
    OF_PART[sort] = OF_PART[sort] or {}
    OF_PART[sort][gives == "item" and "any" or gives] = true
  end
end
OF_PART.thing.any, OF_PART.named.any = true, true                    -- a thing has any values, and so do names
-- unsure: in a sound a value that a taught word gets may be of an app's sort
local function meets(kinds, x, unsure)
  if not x.kinds then return true elseif not kinds then return not x.strict or unsure and not x.by_name end
  for k in pairs(kinds) do
    if x.kinds[k] or k == "any" and not x.strict then return true end end
  return false
end
local function by_part(kinds, x)
  if x.strict then return false end
  for k in pairs(kinds) do if OF_PART[k] and meets(OF_PART[k], x) then return true end end
  return false
end
-- A sum makes another kind of it: `gap / 1ms` is a number, `"a" + n` a text, `n > 5` a yes or no
local function by_sum(kinds, x)
  local k = x.kinds
  if x.strict or x.tight and not x.bracket then return false end
  -- behind an `is` no second test may stand
  return k.text or k["yes or no"] and not x.one_test or (k.number or k.time) and (kinds.number or kinds.time)
end
-- The kinds fit one of the slots: 0, and what it is then. Only by a part of it, or in a sum: BY_PART
local function fit(L, kinds, parted, summed, unsure)
  local later
  for _, x in ipairs(L.W.slots) do
    if meets(kinds, x, unsure) then return 0, x end
    if kinds and not L.W.sound and parted and by_part(kinds, x) or kinds and summed and by_sum(kinds, x) then
      later = BY_PART end
  end
  return later
end

-- ---------------------------------------------------------------- in a sound
local function role_of(W, v)                                         -- `gap = knob ...`: the role of that word
  local n = W.given[v] and W.given[v][1]
  local w = n and name_at(n.p, 3) and W.P.app.words[n.p[3].v]
  return w and w.sound
end
local function word_in_sound(W, w)
  if not W.sound then return true end
  for _, x in ipairs(W.slots or {}) do if x.turn then return w.sound == "turn" end end
  if look.LEFT_EDGE[w.sound] then return W.edge and W.straight and not W.again end
  return w.sound ~= nil and not (W.edge and steps.PLAYS[w.sound])
end
-- Does this sound go by the other sides already? Both isn't possible
local function other_sides(W, role)
  local app, yes = W.P.app, false
  local function look_at(nodes)
    for _, n in ipairs(nodes) do if not n.off then
      program.each_name(W.P, n.p, function(t)
        local s = app.settings[t.v]
        if s and s.sound and not W.P.main.vars[t.v] and steps.both_ways(s.sound, role) then yes = true end
      end)
      look_at(n.kids)
    end end
  end
  look_at(W.P.root.kids)
  return yes
end
local function setting_there(W, v)                                   -- does the name mean the setting here, and may it?
  local s = W.P.app.settings[v]
  if not wanted.setting_here(W, v) then return false elseif not W.sound then return true end
  return s.sound ~= nil and not (W.edge and steps.PLAYS[s.sound]) and not other_sides(W, s.sound)
end
-- Something is put into a store on one line, straight under that of the `every`
local function put_there(W, v)
  if #W.path ~= 1 or W.here.word or W.here.loop or first(W.path[1]) ~= "every" then return false end
  for i = 1, W.P.root.count do
    local n = W.P.root.lines[i]
    if n and i ~= W.line and first(n) == v and first(n, 2) == "+=" then return false end
  end
  return true
end
-- In a sound no word does itself, also not through another one
local function does_itself(W, v)
  local P, seen = W.P, {}
  local function leads(from)
    if from == W.here.word then return true elseif seen[from] or not P.main.words[from] then return false end
    seen[from] = true
    for w in pairs(P.main.words) do
      if program.names_in(P, P.main.words[from].node.kids, w) and leads(w) then return true end end
    return false
  end
  return W.sound and W.here.word ~= nil and leads(v)
end
local function tell_there(W, v)
  if W.sound and look.NEVER[v] then return false end
  if v == "it" then return W.here.it end
  return v ~= "me" or W.scope ~= W.P.main or W.here.on or W.here.word
end

-- ---------------------------------------------------------------- the names of the program
local function own_values(L)                                         -- fn(name, its line, the scope, its rank) for each
  local W, P, r = L.W, L.W.P, {}
  local locals = meaning.values_here(P, W.scope, W.here)
  for _, v in ipairs(sorted(locals)) do r[#r + 1] = { v = v, line = W.unsure[v], scope = W.scope, rank = LINES } end
  for _, scope in ipairs { W.scope, W.scope ~= P.main and P.main or nil } do
    for _, v in ipairs(sorted(scope.vars)) do
      r[#r + 1] = { v = v, line = scope.vars[v], scope = scope, rank = scope == P.main and MAIN or SCOPE } end
  end
  return r
end
local function say_value(L, x)
  local W = L.W
  local n = W.unsure[x.v] and W.P.root.lines[x.line]
  if n and first(n) == "each" then return on_line(L, "What the `each` on %s hands out, one by one.", x.line) end
  if n then return on_line(L, "What `" .. tostring(first(n, 2)) .. "` gets, on %s.", x.line) end
  local line = x.line
  for _, k in ipairs(not line and W.given[x.v] or {}) do if not line or k.line < line then line = k.line end end
  return on_line(L, "Your value, first on %s.", line)
end
local function add_thing(L, k, rank) add(L, k.shown, rank, "thing", on_line(L, "Your thing, from %s.", k.node.line)) end
local function add_taught(L, words, rank, values)                    -- values: only those that give what is wanted
  for _, v in ipairs(sorted(words)) do
    local how = not values and 0 or words[v].value and fit(L, wanted.taught_kinds(L.W.P, L.W, words[v]), true, true)
    if how and not does_itself(L.W, v) then
      add(L, v, rank + how, "own", on_line(L, "Your word, taught on %s.", words[v].line)) end
    L.seen[v] = true                                                 -- it takes the place of one of the app
  end
end

-- ---------------------------------------------------------------- a line begins
local function else_there(W)                                         -- is there an `if` or a `try` right above?
  local n = W.last
  if not n then return false end
  for _, v in ipairs(language["else"].goes_with) do if first(n) == v then return true end end
  return first(n) == "else" and word_at(n.p, 1).followed_by == first(n, 2)
end
local function begins(W, v)                                          -- may a line here begin with that word of Tell?
  local l, here = language[v], W.here
  if not l.line or not tell_there(W, v) or W.sound and W.edge and not look.EDGE[v]
    or W.lines and not l.opens and v ~= "tell" then return false end      -- lines stand under it already
  if l.goes_with then return else_there(W) elseif v == "stop" then return here.loop elseif v == "give" then
    return here.word ~= nil elseif v == "use" then return W.edge end
  if W.sound and v == "every" then return W.edge end
  return l.line ~= "rule" or W.top or v == "while" or v == "every" and here.on
end
local function command_there(W, w)                                   -- a word of the app that does something here
  if not (program.does(w) or w.by_name) or W.lines and not (w.opens or w.makes) then return false end
  return not w.under or W.here.on or W.here.word ~= nil
end
local LIST = {}
function LIST.line(L)
  local W, P = L.W, L.W.P
  for _, x in ipairs(own_values(L)) do
    local role = W.sound and role_of(W, x.v)
    if not (wanted.setting_here(W, x.v) or role == "control" or role == "store" and not put_there(W, x.v)
      or W.lines) then
      add(L, x.v, x.rank, "own", say_value(L, x)) end
  end
  if not W.sound and not W.lines and not (W.giving and not W.dotted) then
    -- in its own lines a thing hardly ever needs its name
    for _, k in ipairs(P.order) do
      local has = next(k.vars) or next(P.app.settings) or false      -- else nothing of it can be changed here
      for _, x in ipairs(P.order) do has = has or x.outer == k end
      if has then add_thing(L, k, k == W.scope and BY_PART or THING) end
    end
    if W.here.it then add(L, "it", TELL, "tell", of_tell(L, "it")) end
    -- in a thing its values need no `me`, but in a word at the left edge nothing else says whose they are
    if W.scope == P.main and tell_there(W, "me") then add(L, "me", TELL, "tell", of_tell(L, "me")) end
  end
  for _, v in ipairs(sorted(P.app.settings)) do
    if setting_there(W, v) and not W.lines then add(L, v, SETTING, "app", of_setting(P.app.settings[v])) end end
  if W.giving then return end
  if not (W.sound and W.edge) then
    if not W.lines then
      add_taught(L, W.scope.words, TAUGHT)
      add_taught(L, P.main.words, TAUGHT)
    end
    for _, v in ipairs(sorted(P.app.words)) do
      local w = P.app.words[v]
      if command_there(W, w) and word_in_sound(W, w) then add(L, v, by_app(L, w), "app", of_app(w)) end
    end
  end
  for _, v in ipairs(sorted(language)) do if begins(W, v) then add(L, v, TELL, "tell", of_tell(L, v)) end end
end

-- ---------------------------------------------------------------- a value is wanted
local function tell_values(L)
  local W = L.W
  for _, v in ipairs(sorted(meaning.AS_VALUE)) do if tell_there(W, v) then
    local kinds = ALWAYS[v]
    local how, x = fit(L, kinds, v == "me")
    if v == "not" then how = W.no and 0 or nil
    elseif v == "nothing" then
      for _, y in ipairs(W.slots) do
        if W.after_is or y.empty or y.kinds and (y.kinds.list or y.kinds.named) and not y.names then how = 0 end end
    elseif v == "everyone" and not (x and x.kinds) then how = nil end      -- nobody keeps it as a value
    local asked = how == 0 and x and x.kinds and x.kinds["yes or no"] and kinds and kinds["yes or no"]
    if how then add(L, v, asked and ASKED or v == "it" and IT or TELL + how, "tell", of_tell(L, v)) end
  end end
end
-- A word that gives a value. One with parts fits through them: `mouse.x` is a number. With values of its own it needs
-- brackets before a part of what it gives can be asked: `(split name " ").count`
local function word_fits(L, w)
  local gives = w.finds and ALWAYS.yes or w.result and set_of(w.result) or nil
  if not w.parts then
    local how = fit(L, gives, (w.most or 1) == 0)
    for _, x in ipairs(L.W.slots) do if not how and gives and x.bracket and by_part(gives, x) then how = BY_PART end end
    return how
  end
  local how = gives and not gives.any and fit(L, gives)
  for _, kinds in pairs(not how and w.parts or {}) do
    local through = fit(L, set_of(kinds))
    if through then how = L.W.slots[1].kinds and BY_PART or 0 end
  end
  return how
end
local function app_values(L)
  local W, app = L.W, L.W.P.app
  for _, v in ipairs(sorted(app.settings)) do if setting_there(W, v) then
    local how = fit(L, set_of(app.settings[v].kinds), true)
    if how then add(L, v, SETTING + how, "app", of_setting(app.settings[v])) end
  end end
  for _, v in ipairs(sorted(app.words)) do
    local w = app.words[v]
    -- a test is asked again and again, so nobody brings a thing in one
    local how = w.value and not (w.gives_new and W.test) and word_in_sound(W, w) and word_fits(L, w)
    local only = W.slots[1] and W.slots[1].turn                       -- nothing else can stand there
    if how then add(L, v, only and ASKED or by_app(L, w) + how, "app", of_app(w, L)) end
  end
  for _, v in ipairs(sorted(W.sound and {} or app.values)) do
    local x = app.values[v]
    local how, wants = fit(L, x.sort and { [x.sort] = true })
    if how and x.sort then add(L, v, wants.kinds and ASKED or by_app(L, x), "app", of_value(L, x)) end
  end
end
-- How to type what is wanted, as long as nothing is typed yet. In any order what may be left out comes after the rest
local function typed_rows(L)
  local W, must = L.W, {}
  if W.typed ~= "" then return end
  for _, x in ipairs(W.slots) do if x.word and not x.maybe then must[x.word] = true end end
  for _, x in ipairs(W.slots) do if not (x.maybe and must[x.word]) and not x.bracket then
    for _, r in ipairs(typed.rows(x, W.P.app.units)) do
      add(L, r.name, TYPED, "typed", function() return r.help, r.example end) end
  end end
end
-- Would the name mean something else here? What the person made goes first, and a word whose value fits stays the word
local function else_meant(W, x, v)
  if x.at == 1 and x.word.names then return false end                -- only its own names can stand there
  local P = W.P
  local own = W.scope.words[v] or P.main.words[v]
  if P.kinds[v] or meaning.is_value(P, v, W.scope, W.here) or own and own.value then return true end
  return P.app.words[v] ~= nil and not meaning.name_first(P, W.scope, x.word, x.at, v)
end
function LIST.value(L)
  local W, P = L.W, L.W.P
  typed_rows(L)
  if W.slots[1] and W.slots[1].only then                             -- `knob 300ms 1ms 1s`: no names, all typed
    for _, v in ipairs { "yes", "no" } do
      if meets(ALWAYS[v], W.slots[1]) and W.slots[1].at == 1 then
        add(L, v, ASKED, "tell", function() return language[v].help, typed.yes_or_no(W.slots[1], v, P.app.units) end)
      end end
    return
  end
  for _, x in ipairs(W.slots) do
    for i, c in ipairs(x.names or {}) do if not else_meant(W, x, c) then
      add(L, c, ASKED + i / 1000, "app", of_choice(c, x)) end end end
  for _, v in ipairs(W.also or {}) do add(L, v, ALSO, "tell", of_tell(L, v)) end
  for _, x in ipairs(own_values(L)) do
    local role = W.sound and role_of(W, x.v)
    local how, slot = fit(L, wanted.own_kinds(P, W, x.v, x.scope), true, true, W.unsure[x.v])
    -- a store goes only where one is wanted, or into a taught word
    if role == "store" and not (slot and (slot.kinds or slot.word)) or role == "control" and W.edge
      or x.line == W.line and not W.given[x.v] or wanted.setting_here(W, x.v)
      or W.sound and W.edge and x.line >= W.line                     -- there one comes after the other
      or W.slots[1] and W.slots[1].turn then how = nil end
    if how then add(L, x.v, x.rank + how, "own", say_value(L, x)) end
  end
  if #W.slots > 0 and not W.sound then
    for _, k in ipairs(P.order) do
      local how, x = fit(L, { ["thing"] = true, ["new thing"] = true }, true)
      if how then add_thing(L, k, x and x.kinds and ASKED_THING or THING + how) end
    end
  end
  if #W.slots > 0 and not W.slots[1].turn then
    add_taught(L, W.scope.words, TAUGHT, true)
    add_taught(L, P.main.words, TAUGHT, true)
  end
  app_values(L)
  tell_values(L)
  if not W.between then return end
  for _, v in ipairs(sorted(language)) do if language[v].between and tell_there(W, v)
    and not (v == "has" and W.left and not (W.left.list or W.left.named or W.left.text or W.left.any))
    -- a whole test stands on each side of these
    and (language[v].wants or W.tested or not W.left or W.left["yes or no"] or W.left.any) then
    add(L, v, BETWEEN, "tell", of_tell(L, v)) end end
end

-- ---------------------------------------------------------------- behind a dot, and a word for who is told
local function of_thing(L, k)                                        -- what a thing has. k: nothing if any may be meant
  local W, P = L.W, L.W.P
  for _, x in ipairs(k and { k } or P.order) do
    for _, v in ipairs(sorted(x.vars)) do if not P.app.settings[v] then
      add(L, v, SCOPE, "own", on_line(L, "Of `" .. x.shown .. "`, first on %s.", x.vars[v])) end end
  end
  for _, x in ipairs(P.order) do if x.outer and (not k or x.outer == k) then add_thing(L, x, THING) end end
  for _, v in ipairs(sorted(P.app.settings)) do
    local s = P.app.settings[v]
    if not s.whole then add(L, v, SETTING, "app", of_setting(s)) end
  end
  if not W.giving then add(L, "count", TELL, "tell", of_part("count")) end
end
function LIST.part(L)
  local W, of = L.W, L.W.of
  if W.sound then return end
  if of.word then
    for _, v in ipairs(sorted(of.word.parts)) do
      add(L, v, by_app(L, of.word), "app", function()
        local typed = of.word.before_a_part or of.word.name
        return a_kind(of.word.parts[v][1]) .. " " .. of.word.says.help, typed .. "." .. v end)
    end
    return
  end
  for _, k in ipairs(of.things or {}) do of_thing(L, k) end
  if of.things then return end
  local any = not of.kinds or of.kinds.any
  if (any or of.kinds.thing) and #W.P.order > 0 then of_thing(L) end
  for _, sort in ipairs(sorted(W.giving and {} or parts)) do if any or of.kinds[sort] then
    for _, v in ipairs(sorted(parts[sort])) do add(L, v, TELL, "tell", of_part(v)) end end end
end
function LIST.word(L)
  local W, P = L.W, L.W.P
  if W.sound then return end
  for _, k in ipairs(W.who and { W.who } or P.order) do add_taught(L, k.words, W.who and ASKED or SCOPE) end
  add_taught(L, P.main.words, TAUGHT)
  for _, v in ipairs(sorted(P.app.words)) do
    local w = P.app.words[v]
    if program.does(w) and not w.under then add(L, v, by_app(L, w), "app", of_app(w)) end
  end
end

local function by_order(a, b)
  if a.rank ~= b.rank then return a.rank < b.rank end
  if a.rank < 1 and a.at ~= b.at then return a.at < b.at end
  return a.name < b.name
end
local function suggest(source, line, before, app, files)
  local W = place.look(source, line, before, app, files)
  if not W then return nil, false, 0 end
  local L = { W = W, rows = {}, seen = {}, depth = depths(app), files = files }
  LIST[W.what](L)
  table.sort(L.rows, by_order)
  local r, asked = {}, false
  for i, x in ipairs(L.rows) do
    local help, example = x.say()
    r[i] = { name = x.name, kind = x.kind, help = help or "", example = example or x.name }
    asked = asked or x.rank < ALSO
  end
  return r, #r > 0 and (W.typed ~= "" or W.what == "part" or W.gap and asked) or false, #W.typed
end
return suggest
end
