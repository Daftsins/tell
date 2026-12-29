-- What the Lua is written into: `writer` has a text for each line of the program. And at the end the Lua text of the
-- whole program, and its map: where Tell's lines are in it.
-- Takes P and the blocks of begins.lua, { scope, nodes, gate, later, vars, rules, lines }, and what compiler.lua adds
-- to each at the end: given, words, unset, quiet, card, off. Gives the text and the map as a table. In the text stands
-- also what is known of each block, P.places among it.
-- Line i of the program is line `start + i` below the line of `run`, once for the rules and once for the lines of every
-- block.
return function(need)
local letters = need("letters")
local quoted, sorted, number_of = letters.quoted, letters.sorted, letters.number_of
local FORM = [[
T.kind(%q, %s, %q,
function(me, kind, it)
%s
end,
function(me, kind, it)
%s
end%s)]]

-- A writer also knows what is in its Lua (see `facts` in compiler/values.lua):
--   words: the app's words. did: a word that can change something: one that was taught, or one that brings a thing
--   host: it asks a value that the host may change. asks: the same three, for the tests of its rules
-- muted: for lines that are turned off. They are checked, and nothing stays. A line that has nothing yet has no text: a
-- program of 400 things has 800 of these
local NOTHING = { __index = function(_, line) if type(line) == "number" then return "" end end }
local function writer(muted)
  return setmetatable({ muted = muted, words = {}, did = false, host = false,
    asks = { words = {}, did = false, host = false } }, NOTHING)
end
local function note(into, facts)
  into.did, into.host = into.did or facts.did or false, into.host or facts.host or false
  for w in pairs(facts.words) do into.words[w] = true end
end
-- facts: of the values in `s`, if there are any
local function emit(out, line, s, facts)
  out[line] = out[line] .. s .. " "
  if facts then note(out, facts) end
end

-- ---------------------------------------------------------------- what replace.lua has to know
-- Two marks that stand in this Lua only until `whole`. A text of the program has neither: letters.quoted writes such a
-- letter as a number.
local ELSEWHERE, PLACE = "\1", "\2"
-- Lua that says how this block goes with the others. It is another one when they change, and these lines are the same
local function elsewhere(lua) return ELSEWHERE .. lua .. ELSEWHERE end
local function place(number) return PLACE .. number .. PLACE end     -- of a call in P.places
-- Without both: only what these lines mean by themselves
local function own(lua)
  return (lua:gsub("\1[^\1]*\1", ""):gsub("\2%d+\2", PLACE):gsub("%s+$", ""))
end
local function sum(text) return #text .. ":" .. ("%.0f"):format(number_of(text)) end

-- `{ ["a"] = 1, ... }`, in a fixed order, so the same program gives the same text on every Lua
local function named(t, form)
  local r = {}
  for i, k in ipairs(sorted(t)) do r[i] = ("[%s] = %s"):format(quoted(k), form(t[k])) end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function place_text(p)                                         -- `{ line = 2, [1] = { 7, 9 } }`
  local which, r = {}, { "line = " .. p.line .. (p.off and ", off = " .. quoted(p.off) or "") }
  for k in pairs(p) do if type(k) == "number" then which[#which + 1] = k end end
  table.sort(which)
  for _, k in ipairs(which) do r[#r + 1] = ("[%d] = { %s }"):format(k, table.concat(p[k], ", ")) end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function rows_text(rows)                                       -- of a card, see `cards` in card.lua
  local r = {}
  for i, x in ipairs(rows) do
    local row = { ("name = %s, line = %d"):format(quoted(x.name), x.line) }
    if x.kind then row[#row + 1] = "kind = " .. quoted(x.kind) end
    if x.typed then
      row[#row + 1] = ("typed = %s, start = function(T) return %s end"):format(quoted(x.typed), x.lua) end
    r[i] = "{ " .. table.concat(row, ", ") .. " }"
  end
  return "{ " .. table.concat(r, ", ") .. " }"
end
local function taught_text(rows)
  local r = {}
  for i, x in ipairs(rows) do
    local takes = {}
    for k, v in ipairs(x.takes) do takes[k] = quoted(v) end
    r[i] = ("{ name = %s, line = %d, takes = { %s } }"):format(quoted(x.name), x.line, table.concat(takes, ", "))
  end
  return "{ " .. table.concat(r, ", ") .. " }"
end
-- What the Lua says about one block, as `T.run` in runtime.lua has it. Its places are counted by themselves, in the
-- order of its Lua, so a text more in another block changes nothing here. Gives also its Lua, without the marks
local function used(b)                                               -- the lines that it has something for, in order
  local r, seen = {}, {}
  for _, out in ipairs { b.rules, b.lines } do for line in pairs(out) do
    if type(line) == "number" and not seen[line] then seen[line] = true; r[#r + 1] = line end end end
  table.sort(r)
  return r
end
local function facts_of(P, b)
  local same, at, places, there = {}, {}, {}, used(b)
  for _, i in ipairs(there) do
    local rules, lines = own(b.rules[i]), own(b.lines[i])
    if rules .. lines ~= "" then same[#same + 1] = rules .. ELSEWHERE .. lines; at[#at + 1] = i end
  end
  local function plain(out)                                          -- one line for each of the program
    local r, before = {}, 1
    for _, i in ipairs(there) do if out[i] ~= "" then
      r[#r + 1] = ("\n"):rep(i - before)
      r[#r + 1] = out[i]:gsub(ELSEWHERE, ""):gsub("\2(%d+)\2", function(number)
        places[#places + 1] = place_text(P.places[tonumber(number)])
        return ("kind.places[%d]"):format(#places)
      end)
      before = i
    end end
    return table.concat(r) .. ("\n"):rep(P.root.count - before)
  end
  local rules, lines = plain(b.rules), plain(b.lines)
  local facts = { same = quoted(sum(table.concat(same, "\n"))), at = "{ " .. table.concat(at, ", ") .. " }",
    gives = named(b.given.gives, function(lua) return quoted(sum(own(lua))) end),
    begins = named(b.given.begins, tostring), words = named(b.words, tostring),
    places = "{ " .. table.concat(places, ", ") .. " }" }
  if next(b.unset) then facts.unset = named(b.unset, tostring) end
  if next(b.quiet) then facts.quiet = named(b.quiet, tostring) end
  if b.card then facts.card, facts.off = rows_text(b.card), b.off and "true" or nil end
  if b.taught then facts.taught = taught_text(b.taught) end
  return named(facts, tostring), rules, lines
end

local function whole(P, blocks)
  local calls, map, facts, below = {}, {}, {}, 0
  for _, b in ipairs(blocks) do
    local scope = b.scope
    local outer, waits = scope.outer, P.made[scope.name] ~= nil or scope.node and scope.node.off or false
    local text, rules, lines = facts_of(P, b)
    facts[scope.name] = text
    local gate = b.gate:gsub(ELSEWHERE, "")
    if b.later then gate = (gate == "" and ", nil" or gate) .. ", " .. b.later end
    local more = (outer or gate ~= "") and ", " .. (outer and ("%q"):format(outer.name) or "nil") .. gate or ""
    calls[#calls + 1] = FORM:format(scope.name, tostring(waits), b.vars, rules, lines, more)
    -- two lines before each: `T.kind(` or `end,`, and `function`
    for _ = 1, 2 do
      map[#map + 1] = below + 2; map[#map + 1] = P.root.count
      below = below + 2 + P.root.count
    end
    below = below + 1                                                -- the last `end)`
  end
  return ("return { map = { %s }, blocks = %s, run = function(T, G)  -- made by Tell\n%s\nend }\n")
    :format(table.concat(map, ", "), named(facts, tostring), table.concat(calls, "\n")), map
end

return { writer = writer, note = note, emit = emit, whole = whole, elsewhere = elsewhere,
  place = place }
end
