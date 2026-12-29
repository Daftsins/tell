-- What stands behind a dot: asking for it (T.part, T.at), and changing it (T.set, T.put). By what stands before
-- the dot:
--   a thing: its values, and its parts by their name
--   a kind: `count`, and all else of its one thing. `coin.x = 5` changes all of them,
--     but for what lies deeper (`coin.bag.1 = 5`) there has to be only one
--   a list: `count`, `first`, `last`, or the number of an item
--   what is kept by names: `count`, `names`, or one of those names in quotes. A number is a name there too
--   a text: `count`, `letters`, `words`, `lines`, `number`
--   nothing: its `count` is 0, and any item of it is nothing
--   a value of an app: what the app put into it
-- parts.lua has the names of the parts of a text and of a list, for the compiler too.
-- Takes the runtime, and of `inside` what values.lua gives, `value_of` and `changes_in` of own.lua, and the two that
-- wait: `until_begun` and `until_given`.
-- Gives nothing to `inside`, and adds T.part, T.all_of, T.at, T.put_in, T.put and T.set to the runtime.
-- Keeps nothing between two moments.
return function(need)
local letters, parts = need("letters"), need("parts")
local lower, PART = letters.lower, letters.PART
return function(T, inside)
local settings, copy, what = T.settings, inside.copy, inside.what
local value_of, changes_in = inside.value_of, inside.changes_in
local until_begun, until_given = inside.until_begun, inside.until_given

-- ---------------------------------------------------------------- asking for it
local function single(k)
  local l = T.live(k)
  if #l == 0 then T.fail(("There is no `%s` right now."):format(k.shown)) end
  if #l > 1 then T.fail(("There are %d `%s`s. Which one? Use `each %s`, or `it`."):format(#l, k.shown, k.shown)) end
  return l[1]
end
local function all_parts(sort)                                       -- "`count`, `first` and `last`"
  local r = {}
  for name in pairs(sort) do r[#r + 1] = "`" .. name .. "`" end
  table.sort(r)
  return table.concat(r, ", ", 1, #r - 1) .. " and " .. r[#r]
end
-- name: what the person calls it, if it has a name
local function is_nothing(name, key, more)
  T.fail(("%s is nothing, so it has no `%s`%s."):format(name and "`" .. name .. "`" or "This", T.text(key), more or ""))
end
function T.part(v, key, name)
  if T.is_kind(v) then
    -- a thing may have a `count` of its own
    if key == "count" and not (" " .. v.vars .. " "):find(" count ", 1, true) then return #T.live(v) end
    v = single(v)
  end
  if T.is_thing(v) and type(key) == "string" then
    key = lower(key)
    if v.Kind.idle then until_begun(v) end
    until_given(v, key)
    local k = rawget(T.kinds, key .. PART .. v.Kind.name)
    if k and value_of(v, key) == nil then                            -- `it.top`: its own part
      local p = T.own_part(v, k.name)
      if not p then T.fail(("This `%s` has no `%s` right now."):format(v.Kind.shown, key)) end
      return p
    end
  end
  if v == T.nothing then
    -- an item that isn't there, as in Lua (the owner, 2026-12-23)
    if key == "count" then return 0 end
    if type(key) == "number" or key == "first" or key == "last" then return T.nothing end
    is_nothing(name, key)
  end
  if T.is_list(v) then
    if key == "count" then return #v elseif key == "first" then key = 1 elseif key == "last" then key = #v end
    if type(key) ~= "number" then
      T.fail(("A list has no `%s`. It has %s, and each item goes by its number.")
        :format(T.text(key), all_parts(parts.list)))
    end
    local r = v[key]; if r == nil then return T.nothing end return r
  end
  if T.is_named(v) then
    if type(key) == "number" then local x = v.by[T.text(key)]; if x == nil then return T.nothing end return x end
    if key == "count" then return #v.order elseif key == "names" then return T.list(copy(v.order)) end
    T.fail(("What is kept by a name is found with quotes: `.\"%s\"`. All the names are `.names`, "
      .. "how many there are is `.count`."):format(T.text(key)))
  end
  if type(v) == "string" then
    if key == "count" or key == "letters" then
      local l = T.list {} for c in v:gmatch("[%z\1-\127\194-\244][\128-\191]*") do l[#l + 1] = c end
      if key == "count" then return #l end return l
    elseif key == "words" then local l = T.list {} for c in v:gmatch("%S+") do l[#l + 1] = c end return l
    elseif key == "lines" then
      local l = T.list {}
      for c in (v:sub(-1) == "\n" and v or v .. "\n"):gmatch("(.-)\r?\n") do l[#l + 1] = c end
      return l
    -- only what a person calls a number: some Luas read `inf` and `0x10` too
    elseif key == "number" then
      local n = v:match("^%s*(%-?%d+%.?%d*)%s*$") or v:match("^%s*(%-?%.%d+)%s*$")
      -- 92,5 as half of Europe writes it. 1,000 may be a thousand, so that stays a text
      local a, b = v:match("^%s*(%-?%d+),(%d+)%s*$")
      if a and #b ~= 3 then n = a .. "." .. b end
      return n and tonumber(n) or T.nothing
    end
  end
  -- an answer of only digits
  if type(v) == "number" and parts.text[key] and key ~= "number" then
    T.fail(("%s has no `%s`. A text has one, so put it in a text first, like: `code = \"{code}\"`")
      :format(what(v), key)) end
  if type(v) ~= "table" or T.is_time(v) then T.fail(("%s has no `%s`."):format(what(v), T.text(key))) end
  local r = v[key]
  -- the second: a part an app keeps for itself
  if r == nil or type(r) == "table" and not getmetatable(r) and not r.name then
    T.fail(("`%s` has no `%s`."):format(T.text(v), T.text(key)))
  end
  return r
end
-- `b.wheel.count`: all wheels of `b`, also if it's one or none
function T.all_of(v, key, name)
  local k = T.is_thing(v) and rawget(T.kinds, key .. PART .. v.Kind.name)
  if k and value_of(v, key) == nil then return (T.own_part(v, k.name, true)) end
  return T.part(v, key, name)
end
-- `bag.first`, `bag.last`, and a number that was counted together from parts
local function place_in(l, key)
  if key == "first" then return 1 elseif key == "last" then return math.max(#l, 1) end
  return type(key) == "number" and T.meant(key) or key
end
function T.at(v, key)                                                -- `prices."apple"`, `prices.(name)`, `bag.(2)`
  if T.is_named(v) then local r = v.by[T.text(key)]; if r == nil then return T.nothing end return r end
  if v == T.nothing and type(key) == "string" and key ~= "count" then return T.nothing end
  return T.part(v, T.is_list(v) and type(key) == "number" and place_in(v, key) or key)
end

-- ---------------------------------------------------------------- changing it
-- `box."a".(k)."b" = x`: named: is that key the name of a value of a thing? Gives back what the first one is in now.
-- name: what v is called
function T.put_in(v, keys, named, op, x, name)
  local function go(v, i, name)
    local k = keys[i]
    if i == #keys then return T.put(v, k, op, x) end
    local old
    if named[i] then old = T.part(v, k, name) else old = T.at(v, k) end
    local new = go(old, i + 1, named[i] and (name and name .. "." or "") .. k or nil)
    -- what was read from the host is a copy, so it has to go back
    local s = type(k) == "string" and not T.is_named(v) and settings[lower(k)]
    if new ~= old or s and s.get then if named[i] then T.set(v, k, "=", new) else v = T.put(v, k, "=", new) end end
    return v
  end
  changes_in(v)
  return go(v, 1, name)
end
-- the same, given a value. Gives back what it is in now
function T.put(v, key, op, x)
  -- `times.(3) += 1` counts by the number 3
  if v == T.nothing or T.is_list(v) and #v == 0 then
    v = (type(key) == "string" or op ~= "=") and T.named() or T.list {} end
  if T.is_list(v) and type(key) == "string" then
    T.fail(("This is a list, so its items go by number, like `.1`, and not by \"%s\"."):format(key)) end
  if not T.is_named(v) then T.set(v, key, op, x) return v end
  key = T.text(key)
  local was = T.at(v, key)
  -- `count.(word) += 1` counts from 0; what was given as `nothing` is a list
  if v.by[key] == nil and (op == "+" or op == "-") and type(x) == "number" then was = 0 end
  local new = op == "=" and T.copy(x) or op ~= "=" and T.math(was, op == "+" and "+=" or op, x)
  if v.by[key] == nil then v.order[#v.order + 1] = key end
  v.by[key] = new
  return v
end
function T.set(v, key, op, x, name)
  local targets = T.is_kind(v) and T.live(v) or { v }
  for _, t in ipairs(targets) do
    if T.is_named(t) then T.part(t, key) T.fail(("`%s` can't be changed. It follows what is in here."):format(key)) end
    if t == T.nothing and name then is_nothing(name, key, " to change") end
    if not (T.is_thing(t) or T.is_list(t)) then T.fail(("%s has no `%s` to change."):format(what(t), T.text(key))) end
    if T.is_list(t) then key = place_in(t, key); changes_in(t) end
    if T.is_list(t) and (type(key) ~= "number" or key < 1 or key > #t + 1 or key ~= math.floor(key)) then
      T.fail(("This list has %d items, so there is no number %s to change."):format(#t, T.text(key))) end
    local mine = T.is_thing(t)
    if mine and t.Kind.idle then until_begun(t) end
    if mine and type(key) == "string" then key = lower(key) end
    local new = op == "=" and T.copy(x) or op ~= "=" and T.math(T.part(t, key), op == "+" and "+=" or op, x)
    if mine and settings[key] then new = T.fits_on(t, key, new) end
    t[key] = new
  end
end
end
end
