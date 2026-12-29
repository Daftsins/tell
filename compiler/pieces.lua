-- Text to pieces, and lines to a tree: which lines belong to which.
-- Takes the program's text and the app's units. Gives the tree, and small questions about one piece.
-- A piece: t (number, text, name, op or bad), v, where it stands in the line (from, to), line, gap (a space before it)
-- and tight (nothing after it). A `bad` one has `why`, told when its line has its turn; so no line with one can ever
-- become Lua.
-- A line: p (its pieces), kids (the lines under it), up (the line it stands under, or the tree), line (its number),
-- indent, text, and off when it is turned off. note: right under it, and moved in, stands a note. moved: so many bytes
-- further than as typed all of it stands in `text`, where each tab before it is two spaces.
return function(need)
local letters = need("letters")
local set, lower, character, letters_to = letters.set, letters.lower, letters.character, letters.letters_to
local oops, elsewhere = need("compiler/messages").oops, need("compiler/elsewhere")

-- units of time Tell knows itself; the others come from the app
local OWN = set "s ms"
local COMPARE = set "< > <= >="
local SIGNS = set "+= -= *= /= ^= <= >="
local SAME = { ["≥"] = ">=", ["≤"] = "<=" }                          -- a Mac types these with one key and Option

-- a sign, never a text that looks like one
local function is(t, sign) return t ~= nil and t.t == "op" and t.v == sign end

-- Is the text from { to a quote the beginning of a value with a text in it? Something stands right behind the {, there
-- is a space, a dot, a bracket or a comma right before the quote, and none of `: ; # '` between. So `"body { color: "`
-- isn't one. That is all of the rule, and who meant the other gets a remark (`readings` in every_line.lua).
local function before_text(s)
  if s:find("^%s") or s:find("[:;#{']") then return false end
  return s:find("^%s*[%w_(\128-\255-]") and s:find("[%s%.(,]$")
end
-- Where the next { } of a text is, from `i` on. A text may stand in it: `"{joined bag ", "}"`. Its quote comes where a
-- value is wanted, after something and a space, a dot, a bracket or a comma. So `"{" name "}"` stays three pieces.
local function braces(s, i, to)
  local a = s:find("{", i, true)
  while a and a <= to do
    local k, quoted = a + 1, false
    while k <= to do
      local c = s:sub(k, k)
      if c == '"' then
        if not quoted and not before_text(s:sub(a + 1, k - 1)) then break end
        quoted = not quoted
      elseif c == "}" and not quoted then return a, k end
      k = k + 1
    end
    a = s:find("{", a + 1, true)
  end
end

-- Each of these fills in the piece `t` that begins at i, and gives where the next one may begin.
local function read_text(t, s, i, to)
  local e = s:find('"', i + 1, true)
  local a, b = braces(s, i + 1, to)
  while e and a and a < e do                                         -- a quote between { and } doesn't end the text
    if b > e then e = s:find('"', b + 1, true) end
    a, b = braces(s, b + 1, to)
  end
  if e and e <= to then t.t, t.v = "text", s:sub(i + 1, e - 1); return e + 1 end
  t.t, t.v, t.open, t.why = "bad", s:sub(i, to), true, 'This text has no closing ".'
  return to + 1
end
local function read_number(t, s, i, to, units, after_dot)
  local n = s:match(after_dot and "^%d+" or "^%d+%.?%d*", i)
  if i + #n - 1 > to then n = s:sub(i, to) end
  i = i + #n
  local e = letters_to(s, i)
  local u = s:sub(i, i) == "%" and i <= to and "%" or e >= i and s:sub(i, math.min(e, to)) or nil
  i = i + #(u or "")
  u = u and lower(u)
  t.t, t.v, t.unit = "number", n, u
  if u and not (OWN[u] or units[u] or u == "%") then
    local all = "`s`, `ms`"
    for _, x in ipairs(units) do all = all .. ", `" .. x.shown .. "`" end
    t.t, t.why = "bad", ("There is no unit `%s` here. Tell knows only %s and `%%`."):format(u, all)
  elseif tonumber(n) == math.huge then t.t, t.why = "bad", "This number is too big to count with." end
  return i
end
-- a picture may be several characters that stand for one
local function joined_picture(s, i)
  return s:match("^\239\184[\128-\143]", i) or s:match("^\240\159\143[\187-\191]", i)
    or s:match("^\226\128\141[\194-\244][\128-\191]+", i)
end
local function read_sign(t, s, i, c)
  local three, two = s:sub(i, i + 2), s:sub(i, i + 1)
  t.v = elsewhere.sign(three) and three or (elsewhere.sign(two) or SIGNS[two]) and two or c
  t.t = "op"; i = i + #t.v
  t.v = SAME[t.v] or t.v
  local theirs = elsewhere.sign(t.v)
  if theirs and theirs.says then t.t, t.why = "bad", ("`%s` isn't Tell. %s"):format(t.v, theirs.says)
  elseif c == "%" then t.t, t.why = "bad", "`%` goes right after a number, without a space: `50%`"
  elseif not ("+-*/^<>=(),."):find(t.v:sub(1, 1), 1, true) then
    t.t, t.why = "bad", ("`%s` isn't Tell."):format(c)
    if #c == 1 and c:byte() >= 128 then t.why = "There is a sign on this line that Tell can't read. Type it again." end
    local more = joined_picture(s, i)
    while more do
      t.v = t.v .. more; i = i + #more
      t.why = ("`%s` isn't Tell."):format(t.v)
      more = joined_picture(s, i)
    end
  end
  return i
end
-- of a whole line, or of what stands from i to `to`
local function pieces(s, line, units, i, to)
  local out = {}
  i, to = i or 1, to or #s
  while true do
    local a = s:match("^%s*()", i)
    local gap = a > i; i = a
    if i > to or s:match("^%-%-", i) then break end
    local t = { gap = gap or #out == 0, from = i, line = line }
    local c, letter = character(s, i)
    if c == '"' then i = read_text(t, s, i, to)
    elseif c:match("%d") then i = read_number(t, s, i, to, units, is(out[#out], "."))
    elseif letter then
      local e = math.min(letters_to(s, i, true), to)
      t.t, t.v = "name", lower(s:sub(i, e)); i = e + 1
    else i = read_sign(t, s, i, c) end
    t.to = i - 1
    t.tight = i <= to and not s:match("^%s", i)
    out[#out + 1] = t
  end
  return out
end

-- The whole program: kids has the lines at the left edge, lines each line by its number, count how many there are.
-- loosely: a line moved in by another amount still belongs to the one above it. For a program somebody is typing in.
local function tree(source, units, loosely)
  local root = { kids = {}, indent = -1, line = 0, lines = {} }
  local stack, n = { root }, 0
  source = source:gsub("^\239\187\191", "")                          -- the mark some editors put at the very beginning
  for raw in (source .. "\n"):gmatch("(.-)\r?\n") do
    n = n + 1
    local text = raw:gsub("^%s+", function(w) return (w:gsub("\t", "  ")) end)
    local p = pieces(text, n, units)
    local off = is(p[1], "-") and (#p > 1 or text:find("^%s*%-%-", p[1].to + 1) ~= nil)
    if off then table.remove(p, 1) end                               -- a note that is off is a note
    if #p > 0 then
      local node = { off = off, p = p, kids = {}, line = n, indent = #text:match("^%s*"), text = text,
        moved = #text - #raw }
      while stack[#stack].indent >= node.indent do stack[#stack] = nil end
      local up = stack[#stack]
      if not loosely and up.kids[1] and up.kids[1].indent ~= node.indent then
        oops(n, "This line is moved in by a different amount than the lines around it.") end
      node.up = up
      up.kids[#up.kids + 1], stack[#stack + 1], root.lines[n] = node, node, node
    elseif off or text:find("^%s*%-%-") then
      local above = stack[#stack]
      above.note = above.note or #text:match("^%s*") > above.indent
    end
  end
  root.count = n
  return root
end

-- one plain piece: its sort and its value. Nothing if it is more
local function plain(p, i, j)
  local minus = is(p[i], "-") and i < j
  if minus then i = i + 1 end
  local t = p[i]
  if i ~= j or not t then return nil end
  if t.t == "number" then
    if t.unit and t.unit ~= "%" then return "time" end
    return "number", (minus and -1 or 1) * tonumber(t.v) / (t.unit == "%" and 100 or 1)
  end
  if minus then return nil elseif t.t == "text" then return "text", t.v end
  if t.t == "name" and (t.v == "yes" or t.v == "no") then return "yesno", t.v == "yes" end
  if t.t == "name" and t.v == "nothing" then return "nothing" end
end

return { OWN = OWN, COMPARE = COMPARE, is = is, braces = braces, before_text = before_text, pieces = pieces,
  tree = tree, plain = plain }
end
