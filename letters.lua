-- Letters and names, for the compiler, the runtime and the kit alike. Capitals don't matter in a name.

-- `top` in `tube` has the name top PART tube inside Tell. This mark is from Unicode's private use, so nobody types it,
-- and every Lua's %q leaves it.
local PART = "\238\128\128"
local function set(s) local r = {} for w in s:gmatch("%S+") do r[w] = true end return r end

local function lower(s)
  if not s:find("[A-Z\195]") then return s end
  s = s:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)
  -- Unicode's Latin-1 table: À to Þ, without ×, have their small ones 32 further. Other alphabets keep their capitals.
  return (s:gsub("\195([\128-\158])", function(c)
    if c ~= "\151" then return "\195" .. string.char(c:byte() + 32) end
  end))
end

-- Unicode's blocks of punctuation, signs and pictures: Latin-1 signs, × and ÷, 2000 to 2BFF, 3000 to 303F, from 1F000;
-- and FE00 to FE0F, which only say how the one before looks
local function is_sign(code)
  return code <= 0xBF or code == 0xD7 or code == 0xF7 or code >= 0x2000 and code <= 0x2BFF
    or code >= 0x3000 and code <= 0x303F or code >= 0x1F000 or code >= 0xFE00 and code <= 0xFE0F
end
-- the whole character that begins at i; is it a letter?
local function character(s, i)
  local b = s:byte(i)
  if not b then return "", false end
  if b < 128 then local c = s:sub(i, i); return c, c:match("[%a_]") ~= nil end
  local n = b >= 240 and 4 or b >= 224 and 3 or b >= 194 and 2 or 1
  local c = s:sub(i, i + n - 1)
  if n == 1 or #c < n or not c:find("^[\194-\244][\128-\191]+$") then return s:sub(i, i), false end
  local code = b - (n == 4 and 240 or n == 3 and 224 or 192)
  for k = 2, n do code = code * 64 + c:byte(k) - 128 end
  return c, not is_sign(code)
end
local function letters_to(s, i, digits)                              -- where the name that begins at i ends
  while i <= #s do
    local c, letter = character(s, i)
    if not (letter or digits and c:match("%d")) then break end
    i = i + #c
  end
  return i - 1
end

local function stem(w)                                               -- `touching`, `touches` and `touched` have one
  for _, e in ipairs { "ing$", "ed$", "es$", "s$", "e$" } do if w:find(e) then w = w:gsub(e, ""); break end end
  return #w >= 3 and w
end
-- how many: a letter wrong, missing, too many, or two swapped
local function slips(a, b)
  local d = {}
  for i = 0, #a do d[i] = { [0] = i } end
  for j = 0, #b do d[0][j] = j end
  for i = 1, #a do for j = 1, #b do
    local c = a:sub(i, i) == b:sub(j, j) and 0 or 1
    d[i][j] = math.min(d[i-1][j] + 1, d[i][j-1] + 1, d[i-1][j-1] + c)
    if i > 1 and j > 1 and a:sub(i, i) == b:sub(j-1, j-1) and a:sub(i-1, i-1) == b:sub(j, j) then
      d[i][j] = math.min(d[i][j], d[i-2][j-2] + 1)
    end
  end end
  return d[#a][#b]
end
-- The name in these lists that was surely meant, and how many slips away it is: up to two, for a word long enough. `pn`
-- is `pan` with one left out. Two slips in a short word are another word: `hello`, `yellow`.
-- Gives that name, the others that are just as near (`fal` is `fail` or `fall`), and how many slips away they are.
local function near(word, ...)
  local own_stem = stem(word)
  local best, score, as_near = nil, 3, {}
  for _, list in ipairs { ... } do for w in pairs(list) do if type(w) == "string" then
    local n = slips(word, w)
    local same_stem = own_stem and stem(w) == own_stem
    if n >= 2 and same_stem then n = 2 end
    local fits = n < #word / 2 and (n < 2 or #word > 5 or same_stem) or n == 1 and #word == 2 and #w == 3
    -- as close: a letter left out is likelier than one too many
    if fits and (n < score or n == score and best and #w > #best) then best, score, as_near = w, n, { [w] = true }
    elseif fits and best and n == score and #w == #best then as_near[w] = true end
  end end end
  if not best then return nil end
  local all = {}
  for w in pairs(as_near) do all[#all + 1] = w end
  table.sort(all)
  return table.remove(all, 1), all, score
end
-- the same but for two letters side by side that changed places
local function two_swapped(a, b)
  if #a ~= #b or #a < 3 or a == b then return false end
  for i = 1, #a - 1 do
    if a:sub(1, i - 1) .. a:sub(i + 1, i + 1) .. a:sub(i, i) .. a:sub(i + 2) == b then return true end
  end
  return false
end
-- others: those that were as near
local function mean(w, others)
  if not w then return "" end
  local all = { w }
  for _, x in ipairs(others or {}) do all[#all + 1] = x end
  local last = table.remove(all)
  local before = #all > 0 and "`" .. table.concat(all, "`, `") .. "` or " or ""
  return " Did you mean " .. before .. "`" .. last .. "`?"
end

local function sorted(t)                                             -- the names in a table, by the alphabet
  local r = {}
  for k in pairs(t) do if type(k) == "string" then r[#r + 1] = k end end
  table.sort(r)
  return r
end

-- A text as Lua writes it, the same on each: `%q` writes a `\r` in three ways, and Lua 5.1 leaves other such letters
local function quoted(s)
  return '"' .. s:gsub('[%z\1-\31\127"\\]', function(c)
    if c == "\n" or c == '"' or c == "\\" then return "\\" .. c end
    return ("\\%03d"):format(c:byte())
  end) .. '"'
end

-- A text as one number, to see whether two are the same. 257: more than a byte has values. 2147483647 is 2^31 - 1, a
-- prime: Park and Miller take it too, see `seeded` in tests/harness.lua. The product stays below 2^40, so a double has
-- it exactly.
local function number_of(text)
  local h = 0
  for i = 1, #text do h = (h * 257 + text:byte(i)) % 2147483647 end
  return h
end

return { PART = PART, set = set, quoted = quoted, number_of = number_of, sorted = sorted, lower = lower,
  character = character, letters_to = letters_to, near = near, two_swapped = two_swapped, mean = mean }
