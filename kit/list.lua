-- What an app brings as a list of facts, one on each line: apps/APP/vocabulary.txt. A fact is what it is about, and
-- then what is said about that, so all facts of one thing stand together. `word filled takes 2 from 0`: the second
-- value of the word `filled` goes from 0 up. Also the names an editor draws in color.
-- Takes a runtime with the app in it. Gives each as a function that gives the text.
return function(need)
local language, sorted = need("language"), need("letters").sorted
local function own(list, app)                                        -- the names of what this app itself brings
  local r = {}
  for _, name in ipairs(sorted(list)) do if list[name].app == app then r[#r + 1] = name end end
  return r
end
-- how a person types a value
local function typed(T) return function(v) return type(v) == "string" and '"' .. v .. '"' or T.text(v) end end

local function facts(T, app)
  local V, as_typed, r = T.vocabulary, typed(T), {}
  local function fact(...) r[#r + 1] = table.concat({ ... }, " ") end
  local function limits(t, ...)                                      -- of a value a word takes, or of a setting
    for _, f in ipairs { "from", "above", "to" } do if t[f] ~= nil then fact(..., f, as_typed(t[f])) end end
  end
  for _, name in ipairs(V.apps[app].uses or {}) do fact("uses", name) end
  for _, name in ipairs(V.apps[app].without or {}) do fact("without", name) end
  for _, name in ipairs(own(V.words, app)) do
    local w = V.words[name]
    local about = "word " .. name
    fact(about)
    for i, t in ipairs(w.takes) do
      local at = ("%s takes %d"):format(about, i)
      fact(at, t.name, w.says.takes[i][2])
      limits(t, at)
      if t.of then fact(at, "of", w.says.takes[i].of) end
      for _, c in ipairs(t.choices or {}) do fact(at, "choice", c) end
      if t.start ~= nil then fact(at, "start", as_typed(t.start)) elseif t.maybe then fact(at, "maybe") end
      for _, f in ipairs { "whole", "signs", "many" } do if t[f] then fact(at, f) end end
    end
    if w.says.any_order then fact(about, "any_order") end
    if w.gives then fact(about, "gives", w.gives) end
    if w.gives_new then fact(about, "alone") end                     -- it needn't be a value
    for _, part in ipairs(sorted(w.parts or {})) do fact(about, "part", part, w.says.parts[part]) end
    for _, f in ipairs { "finds", "takes_time" } do if w[f] then fact(about, f) end end
    for _, f in ipairs { "changes", "opens", "under", "sound", "made_of" } do if w[f] then fact(about, f, w[f]) end end
  end
  for _, name in ipairs(own(V.values, app)) do fact("value", name, V.values[name].sort) end
  for _, name in ipairs(own(V.settings, app)) do
    local s = V.settings[name]
    local about = "setting " .. name
    fact(about, s.says.kind)
    limits(s.says, about)
    if s.follows then fact(about, "follows", table.concat(s.follows, " "))
    else fact(about, "start", as_typed(s.start)) end
    if s.whole then fact(about, "whole") end
    if s.sound then fact(about, "sound", s.sound) end
  end
  for _, name in ipairs(own(V.units, app)) do fact("unit", name) end
  return table.concat(r, "\n") .. "\n"
end

local function colors(T)                                             -- of the app and all it uses
  local V, r = T.vocabulary, {}
  for w in pairs(language) do r[#r + 1] = "tell " .. w end
  for what, names in pairs { app = V.words, value = V.values, setting = V.settings, unit = V.units } do
    for _, name in ipairs(sorted(names)) do r[#r + 1] = what .. " " .. name end end
  table.sort(r)
  return table.concat(r, "\n") .. "\n"
end

return { sorted = sorted, own = own, typed = typed, facts = facts, colors = colors }
end
