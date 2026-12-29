-- The page about what an app brings, in plain words, from its own descriptions: apps/APP/REFERENCE.md. Only what the
-- window draws: `# `, `## `, `- `, paragraphs on one line, and code moved in by four spaces.
-- Takes a runtime with the app in it. Gives a function of the app's name that gives the text.
return function(need)
local check, list, KINDS = need("kit/check"), need("kit/list"), need("kit/describe").KINDS
local sorted, own = list.sorted, list.own
local function code(s) return "`" .. s .. "`" end
local function one_after_another(list, joint)                        -- "a, b and c"
  if #list < 2 then return list[1] or "" end
  return table.concat(list, ", ", 1, #list - 1) .. " " .. joint .. " " .. list[#list]
end

return function(T)
local phrase, typed = check(T).phrase, list.typed(T)
local COUNT = { "one", "two", "three", "four", "five" }
local function asked(kinds)                                          -- nobody is asked to give nothing
  local r = {}
  for _, k in ipairs(kinds) do if k ~= "nothing" then r[#r + 1] = k end end
  return r
end
local function wants(w)
  local must, may, equal = {}, {}, true
  for _, t in ipairs(w.takes) do
    local said = phrase(t, asked(t.kinds), t.many)
    if t.many then said = "as many " .. said .. " as you like" end
    if t.start ~= nil and t.start ~= "" then said = said .. " (without it: " .. typed(t.start) .. ")" end
    local list = t.maybe and may or must
    if not t.maybe then equal = equal and said == (must[1] or said) end
    list[#list + 1] = said == list[#list] and said:gsub("^an? ", "another ") or said
  end
  local r = ""
  if #must > 1 and equal then
    r = ("It wants %s %s"):format(COUNT[#must], phrase(w.takes[1], asked(w.takes[1].kinds), true))
  elseif #must > 0 then r = "It wants " .. one_after_another(must, "and then") end
  local gives = w.result and not w.gives_new and " gives " .. phrase({}, w.result, false) or ""
  if #must > 0 and #may == 0 then return r .. (gives ~= "" and ", and" .. gives or "") .. "." end
  if #must > 0 then r = r .. ". " end
  if #may > 0 then
    r = r .. (#must > 0 and "You may add " or "You may give it ") .. one_after_another(may, "and") .. "." end
  if w.says.any_order then r = r .. " Their order doesn't matter." end
  return r .. (gives ~= "" and " It" .. gives .. "." or "")
end
local function parts(w)
  local by, all, r = {}, {}, {}
  for _, name in ipairs(sorted(w.parts)) do
    local kinds = table.concat(w.parts[name], " ")
    if not by[kinds] then by[kinds] = { kinds = w.parts[name] }; all[#all + 1] = by[kinds] end
    table.insert(by[kinds], code((w.before_a_part or w.name) .. "." .. name))
  end
  for i, same in ipairs(all) do
    r[i] = ("%s %s %s"):format(one_after_another(same, "and"), #same > 1 and "are" or "is",
      phrase({}, same.kinds, #same > 1)) end
  return table.concat(r, ", ") .. "."
end
local function gives(w)
  local r = {}
  if w.finds then r[1] = "It gives yes or no, and `it` is the one it found."
  elseif w.gives == "never" then return "The lines it stands in end there."
  elseif w.parts then r[1] = "Say which part of it you want: " .. parts(w)
  elseif w.result and #w.takes == 0 then r[1] = ("It gives %s."):format(phrase({}, w.result, false)) end
  if w.changes == "always" then r[#r + 1] = "That changes by itself, so a `when` can wait for it."
  elseif w.changes then r[#r + 1] = "The next time it may give another one." end
  if w.takes_time then r[#r + 1] = "The next line waits until it is done." end
  return table.concat(r, " ")
end
local function lines_under(w)
  local r, there = {}, {}
  if w.gives_new then
    local e = w.says.example
    e = type(e) == "table" and e[1] or e
    if not e:find("=", 1, true) then e = "mine = " .. e end
    r[1] = ("It may stand alone, or give you the new one to keep: %s."):format(code(e))
  end
  if w.makes then r[#r + 1] = "Lines moved in under it are about the new one." end
  for _, name in ipairs(sorted(T.vocabulary.words)) do
    if w.opens and T.vocabulary.words[name].under == w.opens then there[#there + 1] = code(name) end end
  if #there > 0 then r[#r + 1] = ("Moved in under it may stand %s."):format(one_after_another(there, "and")) end
  if w.under then r[#r + 1] = "It" .. w.goes_under:sub(#code(w.name) + 1) end
  return table.concat(r, " ")
end
local IN_SOUND = "It is also possible in a sound."
local function in_sound(w)
  if not w.sound then return "" end
  return IN_SOUND .. (w.made_of and (" There the C++ part `%s` works it out."):format(w.made_of) or "")
end
local function word_page(w)
  local r, takes = {}, #w.takes > 0 and wants(w) or ""
  for _, s in ipairs { w.says.help, takes, gives(w), lines_under(w), in_sound(w), w.more or "" } do
    if s ~= "" then r[#r + 1] = s end end
  local examples = w.says.example
  if type(examples) == "table" then examples = table.concat(examples, "\n    ") end
  local shown = examples and "\n\n    " .. examples or ""
  return ("## %s\n%s%s"):format(w.name, table.concat(r, " "), shown)
end
-- What can't be seen in the examples, for they are only a piece of a line
local ALONE = "A word that gives something is a value, and a value can't stand alone on a line. "
  .. "Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets."
-- As `ways` in kit/check.lua has it
local NUMBER_TOO = "Where a word wants a text, a number will do too: it counts as its text."
local function wants_text(w)
  for _, t in ipairs(w.takes) do
    local kinds = {}
    for _, k in ipairs(t.kinds) do kinds[k] = true end
    if kinds.text and not kinds.number then return true end
  end
  return false
end
local function words_page(names)
  local r, any, texts = {}, false, false
  for i, name in ipairs(names) do
    local w = T.vocabulary.words[name]
    r[i], any = word_page(w), any or w.value and not w.gives_new and not w.by_name
    texts = texts or wants_text(w)
  end
  if texts then table.insert(r, 1, NUMBER_TOO) end
  if any then table.insert(r, 1, ALONE) end
  return r
end
local function values_page(app, names)
  local by, order, r = {}, {}, {}
  for _, name in ipairs(names) do
    local sort = T.vocabulary.values[name].sort or ""
    if not by[sort] then by[sort] = {}; order[#order + 1] = sort end
    table.insert(by[sort], code(name))
  end
  for i, sort in ipairs(order) do
    local more = #by[sort] > 1
    local said = sort ~= "" and phrase({}, { sort }, more)
      or more and "names that a word knows" or "a name that a word knows"
    r[i] = ("- %s %s %s."):format(one_after_another(by[sort], "and"), more and "are" or "is", said)
  end
  -- what only words give, like a place on the screen
  local from = {}
  for _, name in ipairs(own(T.vocabulary.words, app)) do
    for _, k in ipairs(T.vocabulary.words[name].result or {}) do if not KINDS[k] and not by[k] then
      from[k] = from[k] or {}
      table.insert(from[k], code(name))
    end end
  end
  for _, k in ipairs(sorted(from)) do
    r[#r + 1] = ("- %s give%s you %s."):format(one_after_another(from[k], "and"), #from[k] > 1 and "" or "s",
      phrase({}, { k }, false)) end
  return r
end
local ALONG = " If one gets longer or shorter while a line waits, so does what is left of the wait."
local function setting_page(s)
  local limits = { from = s.says.from, above = s.says.above, to = s.says.to }
  local r = { code(s.name) .. " is " .. phrase(limits, s.kinds, false) }
  if s.maybe then r[1] = r[1] .. ", or nothing, as at first"
  elseif not s.follows then r[1] = r[1] .. ", and at first it is " .. typed(s.start) end
  r[1] = r[1] .. "."
  r[2] = s.says.help
  if s.follows then
    local by = {}
    for i, name in ipairs(s.follows) do by[i] = code(name) end
    r[#r + 1] = ("Until you give it, Tell works it out from %s."):format(one_after_another(by, "and"))
  end
  if s.whole then r[#r + 1] = "There is only one, for the whole program." end
  if s.sound then r[#r + 1] = IN_SOUND end
  return "- " .. table.concat(r, " ")
end
return function(app)
  local V, says = T.vocabulary, T.vocabulary.apps[app]
  local r = { ("# What `%s` brings"):format(app), ("This page is made by `lua vocabulary.lua page %s`, from what the "
    .. "app says about its words. To change it, change that."):format(app) }
  local function add(title, all, between)
    if #all == 0 then return end
    r[#r + 1] = "# " .. title
    r[#r + 1] = table.concat(all, between)
  end
  local function each(list, fn)
    local all = {}
    for i, name in ipairs(own(list, app)) do all[i] = fn(list[name]) end
    return all
  end
  if says.uses then
    local used, out = {}, {}
    for i, name in ipairs(says.uses) do used[i] = code(name) end
    for i, name in ipairs(says.without or {}) do out[i] = code(name) end
    r[#r + 1] = ("It also has the words of %s%s. They stand on a page of their own.")
      :format(one_after_another(used, "and"), #out > 0 and ", but not " .. one_after_another(out, "and") or "")
  end
  add("Words", words_page(own(V.words, app)), "\n\n")
  add("Values", values_page(app, own(V.values, app)), "\n")
  add("What every thing has", each(V.settings, setting_page), "\n")
  local units = {}
  for _, u in ipairs(V.units) do if u.app == app then
    units[#units + 1] = ("- `1%s` and `4%s` are times.%s"):format(u.name, u.shown, u.goes_along and ALONG or "") end end
  add("Times", units, "\n")
  return table.concat(r, "\n\n") .. "\n"
end
end
end
