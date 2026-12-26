-- What may change in an app, and what would break programs that were right before. Takes two lists of facts
-- (kit/list.lua), the old one and the new one. Gives a text for each change that breaks some.
return function(need)
local sorted = need("kit/list").sorted
local function read(text)                                            -- the list, as tables again
  local r = { word = {}, value = {}, setting = {}, unit = {}, uses = {}, without = {} }
  local function put(t, f, rest)                                     -- one fact about a value or a setting
    if f == "choice" then t.choice = t.choice or {}; t.choice[rest] = true else t[f] = rest == "" and true or rest end
  end
  for line in text:gmatch("[^\n]+") do
    local what, name, rest = line:match("^(%S+) (%S+) ?(.*)$")
    local f, more = rest:match("^(%S*) ?(.*)$")
    if what == "word" then
      local w = r.word[name] or { takes = {}, part = {} }
      r.word[name] = w
      local i, g, x = more:match("^(%d+) (%S+) ?(.*)$")
      if f == "takes" then
        i = tonumber(i)
        if w.takes[i] then put(w.takes[i], g, x) else w.takes[i] = { name = g, kinds = x } end
      elseif f == "part" then local part, kinds = more:match("^(%S+) (.*)$"); w.part[part] = kinds
      elseif f ~= "" then w[f] = more == "" and true or more end
    elseif what == "setting" and r.setting[name] then put(r.setting[name], f, more)
    elseif what == "setting" then r.setting[name] = { kinds = rest }
    else r[what][name] = { sort = rest } end
  end
  return r
end
local function lacks(old, new)                                       -- a kind that was fine and isn't any more
  for _, kind in ipairs { "yes or no", "new thing", "taught word" } do
    old, new = old:gsub(kind, (kind:gsub(" ", "_"))), new:gsub(kind, (kind:gsub(" ", "_"))) end
  for kind in old:gmatch("%S+") do
    if not (" " .. new .. " "):find(" " .. kind .. " ", 1, true) then return (kind:gsub("_", " ")) end end
end
local function size(s) local n, unit = s:match("^(%-?[%d.]+)(.*)$"); return tonumber(n), unit end      -- "0.6s"
-- Does one end let in less than before? Both as they are typed, or nothing. way: 1 for where it begins, else -1
local function tighter(new, old, way)
  if not new or new == old then return false end
  if not old then return true end
  local n, unit = size(new)
  local was, was_unit = size(old)
  return unit ~= was_unit or (n - was) * way > 0
end
local function narrower(old, new)                                    -- the end that lets in less than before
  local from, was = new.above or new.from, old.above or old.from
  if tighter(from, was, 1) or from and from == was and new.above and not old.above then return "from" end
  if tighter(new.to, old.to, -1) then return "to" end
end
local function pickier(old, new)                                     -- the same for all else a value has to be
  if new.whole and not old.whole then return "whole" end
  if new.of and (not old.of or lacks(old.of, new.of)) then return "of" end
  for _, f in ipairs { "many", "signs" } do if old[f] and not new[f] then return f end end
  if new.choice and not old.choice then return "choices" end
  for c in pairs(new.choice and old.choice or {}) do if not new.choice[c] then return "`" .. c .. "`" end end
end
local function takes_broken(tell, old, new)
  local place = {}
  for i, t in ipairs(new.takes) do place[t.name] = i end
  for i, was in ipairs(old.takes) do
    local at = old.any_order and place[was.name] or i
    local t = new.takes[at]
    if not t then tell(("no longer takes `%s`"):format(was.name))
    elseif not old.any_order and t.name ~= was.name and place[was.name] then
      tell(("takes `%s` at another place"):format(was.name))
    else
      local kind, less = lacks(was.kinds, t.kinds), narrower(was, t) or pickier(was, t)
      if kind then tell(("takes no %s as `%s` any more"):format(kind, was.name)) end
      if less then tell(("takes less as `%s` than before (%s)"):format(was.name, less)) end
      if (was.maybe or was.start) and not (t.maybe or t.start) then tell(("must be given `%s` now"):format(was.name))
      elseif (was.maybe or was.start) and was.start ~= t.start then
        tell(("begins with another `%s`"):format(was.name)) end
    end
  end
  if old.any_order and not new.any_order then tell("takes its values in one order now") end
  for i, t in ipairs(new.takes) do
    local before = old.takes[i]
    local there = before and not old.any_order and not place[before.name]      -- it only has another name now
    for _, was in ipairs(old.takes) do there = there or was.name == t.name end
    if not there and not (t.maybe or t.start) then tell(("must be given `%s` now"):format(t.name)) end
  end
end
local function other_in_sound(tell, old, new)                        -- a word or a setting
  if not old.sound or old.sound == new.sound and old.made_of == new.made_of then return end
  tell(new.sound and "is something else in a sound" or "isn't possible in a sound any more")
end
local function word_broken(tell, old, new)
  takes_broken(tell, old, new)
  -- one that gave nothing could only stand alone, and one that hands out the thing it brings still may
  local still = not old.gives and new.alone
  if old.gives ~= new.gives and not still or old.finds ~= new.finds then tell("gives another kind") end
  for _, part in ipairs(sorted(old.part)) do
    if not new.part[part] then tell(("has no part `%s` any more"):format(part))
    elseif new.part[part] ~= old.part[part] then tell(("has another kind of `%s`"):format(part)) end
  end
  if old.opens and old.opens ~= new.opens then tell("opens no such lines any more") end
  if old.under ~= new.under then tell("goes under other lines") end
  other_in_sound(tell, old, new)
end
-- Only what is more, wider or may be left out is fine.
return function(old, new)
  local r, was, now = {}, read(old), read(new)
  for _, what in ipairs { "word", "value", "setting", "unit", "uses" } do for _, name in ipairs(sorted(was[what])) do
    local a, b = was[what][name], now[what][name]
    local function tell(text) r[#r + 1] = ("%s `%s` %s"):format(what, name, text) end
    if not b then tell("is gone")
    elseif what == "word" then word_broken(tell, a, b)
    elseif what == "setting" then
      if lacks(a.kinds, b.kinds) then tell("is of another kind") end
      if narrower(a, b) then tell("takes less than before") end
      if a.start ~= b.start or a.follows ~= b.follows then tell("begins with something else") end
      if a.whole ~= b.whole then tell("belongs to somebody else") end
      other_in_sound(tell, a, b)
    elseif a.sort ~= b.sort then tell("is of another kind") end
  end end
  for _, name in ipairs(sorted(now.without)) do
    if not was.without[name] then r[#r + 1] = ("word `%s` is gone"):format(name) end end
  return r
end
end
