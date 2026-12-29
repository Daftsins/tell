-- A program made ready ahead: the text of a Lua file that gives it as a table, so it starts without the compiler, and
-- where Lua can't load a text it comes as a file. No compiler in here, for whoever starts one hasn't got it.
-- The remarks about it aren't in it: whoever makes it hears them. So none is told
-- while it runs either about a test that said no (`T.said_no` in mistakes.lua).
-- What the table has (T.run in runtime.lua says what it does with it):
--   map, blocks, run, parts, words, outside
--   sound: { lua, knobs }, if it is one: what `app.sound()` in KIT.md has
--   made: { tell = "1.2", apps = { bells = MARK } }: by which Tell, and for the words of which apps
-- It fits only that Tell and those words, for the compiler went by them. `wrong` looks at that before it starts.
return function(need)
local letters, version = need("letters"), need("version")
local quoted, number_of = letters.quoted, letters.number_of

-- ---------------------------------------------------------------- the mark of an app
-- What only people read, and what is worked out from such: fields of an entry and of each value it takes. Deeper down
-- a key may be a name of the app's, like a part called `more`, so there all count. Of a function only that there is one
-- is seen, as with `check`. All else counts, so a field that is new one day does too. Of a description (`says`) most
-- stands in the entry itself, and SAID has the rest
local FOR_PEOPLE = letters.set "says help example more phrase advice goes_under hints before_a_part"
local SAID = { words = { "any_order" }, settings = { "from", "above", "to" } }
local LISTS = { "words", "values", "settings", "units" }

-- Byte by byte: `<` goes by the language that the host has set for its computer
local function before(a, b)
  for i = 1, math.min(#a, #b) do
    local x, y = a:byte(i), b:byte(i)
    if x ~= y then return x < y end
  end
  return #a < #b
end
local function sorted(t)                                             -- its keys that are names
  local r = {}
  for k in pairs(t) do if type(k) == "string" then r[#r + 1] = k end end
  table.sort(r, before)
  return r
end
local function text_of(s) return #s .. ":" .. s end                  -- its length first, so no two run together
-- Anything that stands in the vocabulary, as a text into `out`: the same text for the same, on every Lua. what: "entry"
-- and "value" have fields for people, "values" is a list of the last, and nothing is anything else
local fields
local function write(T, out, v, what)
  local lua = type(v)
  if lua == "number" then out[#out + 1] = ("n%.17g;"):format(v)      -- 17 digits: no two doubles have the same
  elseif lua == "string" then out[#out + 1] = "t" .. text_of(v)
  elseif lua == "boolean" then out[#out + 1] = v and "yes;" or "no;"
  elseif lua == "function" then out[#out + 1] = "f;"
  -- of Tell: a time is its amounts, a list its items. Not as a text, for that rounds, and asks the host's `maths`
  elseif getmetatable(v) then
    out[#out + 1] = "v" .. text_of(T.kind_of(v))
    fields(T, out, v)
  -- of an app: what it holds is that one's own matter
  elseif T.names[v.name] == v or type(v.sort) == "string" then
    out[#out + 1] = "v" .. text_of(T.kind_of(v)) .. text_of(v.name or "")
  else fields(T, out, v, what) end
end
function fields(T, out, t, what)
  local people = what == "entry" or what == "value"
  out[#out + 1] = "{"
  for _, x in ipairs(t) do write(T, out, x, what == "values" and "value" or nil) end
  for _, k in ipairs(sorted(t)) do if not (people and FOR_PEOPLE[k]) then
    out[#out + 1] = text_of(k) .. "="
    write(T, out, t[k], what == "entry" and k == "takes" and "values" or nil)
  end end
  out[#out + 1] = "}"
end
local function mark(T, d)                                            -- d: the app, as its words.lua gives it
  local V, out = T.vocabulary, {}
  fields(T, out, { uses = d.uses, without = d.without, puts = V.puts and V.puts[d.name], saves = d.saves })
  for _, list in ipairs(LISTS) do for _, name in ipairs(sorted(V[list])) do
    local e = V[list][name]
    if e.app == d.name then
      out[#out + 1] = list .. " " .. text_of(name)
      fields(T, out, e, "entry")
      for _, k in ipairs(SAID[list] or {}) do if e.says[k] ~= nil then
        out[#out + 1] = text_of(k) .. "="
        write(T, out, e.says[k])
      end end
    end
  end end
  return number_of(table.concat(out))
end
local function marks(T)                                              -- of each app that is here: its name -> its mark
  local r = {}
  for _, path in ipairs(T.vocabulary.apps) do
    local d = T.vocabulary.apps[path]
    r[d.name] = mark(T, d)
  end
  return r
end

-- ---------------------------------------------------------------- making it
-- In a fixed order, so the same program gives the same text, on every Lua
local function each(t, form)                                         -- `{ ["a"] = 1, ... }`
  local r = {}
  for i, name in ipairs(sorted(t)) do r[i] = ("[%s] = %s"):format(quoted(name), form(t[name])) end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function one_each_line(list, form)
  local r = {}
  for i, x in ipairs(list) do r[i] = "  " .. form(x) end
  return "{\n" .. table.concat(r, ",\n") .. " }"
end
local function part(p)
  return ("{ name = %s, before = %d, asked = %s%s }"):format(p.name and quoted(p.name) or "nil", p.before,
    p.asked and ("%d"):format(p.asked) or "nil", p.mark and ", mark = true" or "")
end
local function knob(k)
  -- a whole one with `.0`, as the compiler has it where Lua knows both. A yes or no is 1 or 0
  local function number(n)
    local s = ("%.17g"):format(n)
    return k.kind ~= "yes or no" and not s:find("[.e]") and s .. ".0" or s
  end
  return ("{ name = %s, kind = %s, percent = %s, start = %s, from = %s, to = %s }"):format(quoted(k.name),
    quoted(k.kind), tostring(k.percent), number(k.start), number(k.from), number(k.to))
end
-- T: a runtime with its apps. program: what the compiler made, as `tell.compile` gives it. here: `marks`, if they are
-- worked out already
local function text(T, program, here)
  local r = { ("-- Made ready by Tell %s. Change the program that it was made from, not this one.")
    :format(version.text), "local program = (function()", program.lua .. "end)()" }
  local function add(name, lua) r[#r + 1] = ("program.%s = %s"):format(name, lua) end
  add("parts", one_each_line(program.parts, part))
  add("words", each(program.words, tostring))
  add("outside", tostring(program.outside))
  local sound = program.sound
  if sound then
    add("sound", ("{ knobs = %s,\nlua = %s }"):format(one_each_line(sound.knobs, knob), quoted(sound.lua))) end
  add("made", ("{ tell = %s, apps = %s }"):format(quoted(version.text),
    each(here or marks(T), function(n) return ("%.0f"):format(n) end)))
  return table.concat(r, "\n") .. "\nreturn program\n"
end

-- ---------------------------------------------------------------- does it fit?
local function named(apps)                                           -- "`a`, `b` and `c`"
  local r = {}
  for i, name in ipairs(sorted(apps)) do r[i] = "`" .. name .. "`" end
  local last = table.remove(r)
  return (#r > 0 and table.concat(r, ", ") .. " and " or "") .. tostring(last)
end
-- Why this one can't start here, in plain words, or nothing. here: `marks` of the apps that are here
local function wrong(program, here)
  local made = program.made
  if type(made) ~= "table" or type(made.tell) ~= "string" or type(made.apps) ~= "table"
    or type(program.run) ~= "function" then return "This isn't a program that Tell made ready." end
  if made.tell ~= version.text then
    return ("This program was made ready by Tell %s, and this is Tell %s. It has to be made ready again from its text.")
      :format(made.tell, version.text) end
  local same = true
  for name in pairs(made.apps) do same = same and here[name] ~= nil end
  for name in pairs(here) do same = same and made.apps[name] ~= nil end
  if not same then
    return ("This program was made ready with the apps %s, and here are %s. It has to be made ready again with these.")
      :format(named(made.apps), named(here)) end
  for _, name in ipairs(sorted(here)) do if made.apps[name] ~= here[name] then
    return ("The words of `%s` aren't the ones this program was made ready for. "
      .. "It has to be made ready again from its text."):format(name) end end
end
return { text = text, marks = marks, wrong = wrong }
end
