-- The rows for what a person types itself: behind `wait ` a time like `2s` goes, and behind `size = ` a number.
-- What to type comes from what the app says already: the first value, then its own examples, else something plain that
-- is within the limits. What it is says the name of the value, its kinds and its limits (`phrase`, see kit.lua).
-- Takes a slot (place.lua). Gives rows: name, what is typed; help; example, a whole line.
return function(need)
local reader, program = need("compiler/pieces"), need("compiler/program")
local is, first, name_at, word_at = reader.is, program.first, program.name_at, program.word_at

-- The kinds that a person types, and which of them a text in quotes is
local TYPED = { ["number"] = "number", ["time"] = "time", ["text"] = "text", ["live"] = "text",
  ["taught word"] = "text" }
local PLAIN = { number = "5", time = "2s", text = '"hello"' }        -- nothing special about them
local EACH = { "number", "time", "text" }                            -- those of a setting, whatever order its app has
local function typed_kind(slot, k)                                   -- a file's name is one too, see `takes` there
  return TYPED[k] or slot.kinds and slot.kinds.text and k ~= "name" and #slot.take.kinds == 1 and "text" or nil
end

-- ---------------------------------------------------------------- a value as one types it
local function shown(v, kind)                                        -- a value an app gave, like a `start` or a limit
  if type(v) == "number" then return ("%.14g"):format(v) elseif type(v) == "boolean" then return v and "yes" or "no"
  elseif kind == "text" then return v ~= "" and '"' .. v .. '"' or PLAIN.text
  elseif kind == "list" then return "1, 2" end
  return type(v) == "table" and v.name or tostring(v)
end
local function kind_of(v)
  if type(v) == "number" then return "number" elseif type(v) == "string" then return v ~= "" and "text" or nil end
  return type(v) == "table" and not v.name and tostring(v):find("^%-?[%d.]+%a+$") and "time" or nil
end
-- What is shown as the first value of a setting. A table without a name that is no time is a list
local function first_value(s)
  if s.start == nil then return "nothing" end
  local kind, list = kind_of(s.start) or type(s.start) == "string" and "text", false
  for _, k in ipairs(s.kinds or {}) do list = list or k == "list" end
  if not kind and list and type(s.start) == "table" and not s.start.name then kind = "list" end
  return shown(s.start, kind)
end
local function plain(kind, t)                                        -- one within the limits of `t`
  local from, above, to = t.from, t.above, t.to
  if kind == "text" then return PLAIN.text end
  if kind == "time" then
    local n, unit = tostring(above or ""):match("^([%d.]+)(%a+)$")
    if n and tonumber(n) > 0 then return shown(tonumber(n) * 2) .. unit end
    return kind_of(from) == "time" and shown(from) or kind_of(to) == "time" and shown(to) or PLAIN.time
  end
  local n = tonumber(PLAIN.number)
  if type(from) == "number" and n < from then n = from end
  if type(above) == "number" and n <= above then n = above + 1 end
  if type(to) == "number" and n > to then n = type(above) == "number" and above + (to - above) / 2 or to end
  return shown(n)
end

-- ---------------------------------------------------------------- the examples of a word
local function kind_typed(p, i, j)                                   -- of one value in an example, if it is just typed
  if is(p[i], "-") then i = i + 1 end
  local t = p[i]
  if i ~= j then return nil elseif t.t == "number" then return t.unit and t.unit ~= "%" and "time" or "number" end
  if t.t == "text" and not t.v:find("{", 1, true) then return "text" end
  return (name_at(p, i, "yes") or name_at(p, i, "no")) and "yes or no" or nil
end
local function place_in_order(w, taken, x, v)                        -- in any order: which of its values is it?
  local free
  if w.live and not taken[1] then return 1 end                       -- the first one that is typed
  for i, t in ipairs(w.takes) do if not taken[i] then
    free = free or i
    for _, k in ipairs(t.kinds) do if k == x.kind then return i end end
    for _, c in ipairs(t.choices or {}) do if c == v then return i end end
  end end
  return free
end
-- The values that the word gets in this example: value -> { from, to, kind }. ends: where the last one ends
local function values_in(w, e, units)
  local p, r, i = reader.pieces(e, 1, units), {}, 1
  while p[i] and not name_at(p, i, w.name) do i = i + 1 end
  if not p[i] then return nil end
  r.ends, i = p[i].to, i + 1
  local n = 0
  while p[i] and (p[i].t ~= "op" or is(p[i], "(") or is(p[i], "-") and p[i].gap and p[i].tight)
    and not word_at(p, i).between do
    local j = program.one_value(p, i)
    local x = p[j] and { from = p[i].from, to = p[j].to, kind = kind_typed(p, i, j) }
    if not x then break end
    n = n + 1
    local at = w.says.any_order and place_in_order(w, r, x, first({ p = p }, i)) or n
    if at then r[at] = x end
    r.ends, i = x.to, j + 1
  end
  return r
end
-- does an example go with the values that stand there already? got: their kinds, as far as somebody knows
local function goes_with(r, got)
  for i, kinds in ipairs(got or {}) do
    if kinds and r[i] and r[i].kind and not kinds[r[i].kind] and not kinds.any then return false end end
  return true
end
local function examples_of(slot, units)
  local e, all = slot.word.says.example, {}
  for _, x in ipairs(type(e) == "table" and e or { e }) do
    local r = values_in(slot.word, x, units)
    if r and goes_with(r, slot.got) then r.line = x; all[#all + 1] = r end
  end
  return all
end
local function with(all, at, name, w)                                -- the best example, with this value in it
  local best
  for _, r in ipairs(all) do if not best or r[at] and not best[at] then best = r end end
  if not best then return w.name .. " " .. name end
  local x = best[at]
  if x then return best.line:sub(1, x.from - 1) .. name .. best.line:sub(x.to + 1) end
  return best.line:sub(1, best.ends) .. " " .. name .. best.line:sub(best.ends + 1)
end

-- ---------------------------------------------------------------- the rows
-- The least and the most of what somebody turns lie around where it begins: `knob 9 0 9`
local function around(slot, name)
  local function size(s)
    local n, unit = s:match("^(%-?[%d.]+)([%a%%]*)$")
    return tonumber(n) and tonumber(n) * (unit == "ms" and 0.001 or unit == "%" and 0.01 or 1)
  end
  local begins, this = slot.only and slot.begins and size(slot.begins), size(name)
  if begins and this and (slot.at == 2 and this > begins or slot.at == 3 and this < begins) then return slot.begins end
  return name
end
local function of_word(slot, units)
  local w, t, at = slot.word, slot.take, slot.at
  local all, r, seen, fallback = examples_of(slot, units), {}, {}, nil
  local function add(name, line, kind)
    -- those that are all typed are of one kind, and none may be missing
    local help = ("`%s`: %s."):format(t.name, not slot.only and t.phrase or "a " .. kind)
    if t.start ~= nil and t.start ~= "" then help = help .. " Without it: " .. shown(t.start, kind_of(t.start)) .. "."
    elseif t.maybe and not slot.only then help = help .. " You may leave it out." end
    help = help .. " " .. (w.says.help:match("^(.-%.) ") or w.says.help)      -- its name alone may say too little
    if not seen[name] then r[#r + 1] = { name = name, help = help, example = line } end
    seen[name] = true
  end
  for _, k in ipairs(t.kinds) do
    local kind = typed_kind(slot, k)
    fallback = fallback or kind
    if kind and kind == kind_of(t.start) then add(shown(t.start, kind), with(all, at, shown(t.start, kind), w), kind)
    elseif kind then
      for _, x in ipairs(all) do if x[at] and x[at].kind == kind then
        local name = around(slot, x.line:sub(x[at].from, x[at].to))
        add(name, with({ x }, at, name, w), kind)
        break
      end end
    end
  end
  if #r == 0 and fallback then add(plain(fallback, t), with(all, at, plain(fallback, t), w), fallback) end
  return r
end
local function of_setting(s)
  local r, there, starts = {}, {}, kind_of(s.start)
  for _, k in ipairs(s.kinds or {}) do there[k] = true end
  local function add(kind, name)
    r[#r + 1] = { name = name, help = s.says.help .. " It is " .. (s.phrase or "a " .. kind) .. ".",
      example = s.name .. " = " .. name }
  end
  if there[starts] then add(starts, shown(s.start, starts)) else starts = nil end      -- the first value goes first
  for _, k in ipairs(EACH) do if there[k] and k ~= starts then add(k, plain(k, s.says)) end end
  return r
end
local function of_tell(l, units)                                     -- `wait`, `every`, `repeat`: from their example
  local e = l.example or l.like
  local p = reader.pieces(e, 1, units)
  return { { name = e:sub(p[2].from, p[2].to), help = l.asks, example = e } }
end
local function rows(slot, units)
  if slot.setting then return of_setting(slot.setting) elseif slot.asks then return of_tell(slot.asks, units) end
  return slot.take and of_word(slot, units) or {}
end
-- an example of the word with a `yes` there: `on = knob yes`
local function yes_or_no(slot, v, units)
  for _, x in ipairs(examples_of(slot, units)) do
    local at = x[slot.at]
    if at and at.kind == "yes or no" then return x.line:sub(1, at.from - 1) .. v .. x.line:sub(at.to + 1) end
  end
  return slot.word.name .. " " .. v
end
return { rows = rows, first_value = first_value, yes_or_no = yes_or_no }
end
