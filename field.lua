-- What an app says about the value in a row of a card, so that an editor knows which field it needs: how far a slider
-- goes, and which names there are to pick from. For the rows of a program that runs (cards.lua) and for those that
-- `tell.compile` gives.
--   of(row, V, main)   V: the vocabulary. main: is it a row of the left edge? There the name of a setting is a value
--     of the person's own, but for one that is `whole`. Gives a table with `from`, `above` and `to` as the app has
--     them, if it is a setting that has them, and `choices`: the names of the values of an app that it may be, in the
--     order in which they were brought
return function()
local function of(row, V, main)
  local s, r = V.settings[row.name:match("[^.]*$")], {}
  if s and (s.whole or not main) then r.from, r.above, r.to = s.says.from, s.says.above, s.says.to end
  for kind in (row.kind or ""):gmatch("%S+") do for _, name in ipairs(V.sorts[kind] or {}) do
    r.choices = r.choices or {}
    r.choices[#r.choices + 1] = name
  end end
  return r
end
return { of = of }
end
