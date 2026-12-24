-- What a word of the app says itself about ways people write it: `random 1, 6`, `move to 100 200`. Each is
-- { typed, says, write }, plain data from its description (kit/describe.lua):
--   typed: the pieces behind the word. NUMBER, TEXT, VALUE (one value: `5`, `-n`, `bag.count`, `(n + 1)`), END of the
--     line, a sign or a number just as it is, or words with | between: `to|in`
--   write: which of these come behind the word instead, by their numbers: "3 1". Without it there is only `says`
-- Takes P, the pieces p, where the word stands, the word, the line's number, its scope and `here`. Gives nothing back
-- and changes nothing, or throws the first one that fits.
return function(need)
local messages, meaning, program = need("compiler/messages"), need("compiler/meaning"), need("compiler/program")
local raw = program.raw

local PIECE = {}                                                     -- where it ends, if one begins at i
function PIECE.NUMBER(p, i) return p[i] and p[i].t == "number" and i end
function PIECE.TEXT(p, i) return p[i] and p[i].t == "text" and i end
function PIECE.VALUE(p, i) return p[i] and program.one_value(p, i) end
function PIECE.END(p, i) return not p[i] and i end
-- from where to where each piece goes, or nothing if they don't fit
local function fitting(P, p, i, typed, scope, here)
  local r = {}
  for want in typed:gmatch("%S+") do
    local to
    if PIECE[want] then to = PIECE[want](p, i)
    elseif not p[i] or p[i].t == "text" then return nil
    elseif want:find("%a") then
      to = ("|" .. want .. "|"):find("|" .. p[i].v .. "|", 1, true) and not meaning.mine(P, p[i].v, scope, here) and i
    else to = p[i].v == want and i end
    if not to then return nil end
    r[#r + 1] = { i, to }
    i = to + 1
  end
  return r
end

return function(P, p, at, w, line, scope, here)
  for _, a in ipairs(w.advice or {}) do
    local parts = fitting(P, p, at + 1, a.typed, scope, here)
    if parts and not a.write then messages.oops(line, a.says) end
    if parts then
      local new, last = {}, 0
      for k in a.write:gmatch("%d+") do local x = parts[tonumber(k)]; new[#new + 1] = raw(P, line, p, x[1], x[2]) end
      for _, x in ipairs(parts) do if p[x[2]] then last = x[2] end end
      local edit = { p[at + 1].from, p[last].to, table.concat(new, " ") }
      messages.right(line, a.says, program.rewrite(P, line, { edit }))
    end
  end
end
end
