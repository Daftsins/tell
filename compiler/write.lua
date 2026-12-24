-- What the Lua is written into: `writer` has a text for each line of the program. And at the end the Lua text of the
-- whole program, and its map: where Tell's lines are in it.
-- Takes P and the blocks of begins.lua: { scope, gate, vars, rules, lines }. Gives the text and the map as a table.
-- Line i of the program is line `start + i` below the line of `run`, once for the rules and once for the lines of every
-- block.
return function()
local FORM = [[
T.kind(%q, %s, %q,
function(me, kind, it)
%s
end,
function(me, kind, it)
%s
end%s)]]

-- A writer also knows what is in its Lua (see `facts` in values.lua):
--   words: the app's words. did: a word that can change something: one that was taught, or one that brings a thing
--   asks: the same two, for the tests of its rules
-- muted: for lines that are turned off. They are checked, and nothing stays
local function writer(P, muted)
  local out = { muted = muted, words = {}, did = false, asks = { words = {}, did = false } }
  for i = 1, P.root.count do out[i] = "" end
  return out
end
local function note(into, facts)
  into.did = into.did or facts.did or false
  for w in pairs(facts.words) do into.words[w] = true end
end
-- facts: of the values in `s`, if there are any
local function emit(out, line, s, facts)
  out[line] = out[line] .. s .. " "
  if facts then note(out, facts) end
end

local function whole(P, blocks)
  local calls, map, below = {}, {}, 0
  for _, b in ipairs(blocks) do
    local scope = b.scope
    local outer, waits = scope.outer, P.made[scope.name] ~= nil or scope.node and scope.node.off or false
    local more = (outer or b.gate ~= "") and ", " .. (outer and ("%q"):format(outer.name) or "nil") .. b.gate or ""
    calls[#calls + 1] = FORM:format(scope.name, tostring(waits), b.vars, b.rules, b.lines, more)
    -- two lines before each: `T.kind(` or `end,`, and `function`
    for _ = 1, 2 do
      map[#map + 1] = below + 2; map[#map + 1] = P.root.count
      below = below + 2 + P.root.count
    end
    below = below + 1                                                -- the last `end)`
  end
  return ("return { map = { %s }, run = function(T, G)  -- made by Tell\n%s\nend }\n"):format(table.concat(map, ", "),
    table.concat(calls, "\n")), map
end

return { writer = writer, note = note, emit = emit, whole = whole }
end
