-- Mistakes and remarks, in plain words, as data until the very end. One is a table: line, text, and what is known
-- besides:
--   fix: the person's line put right, and lead: what comes before it. rest: what goes on a line of its own under that
--   slip: the text names a word that was surely meant
--   only: it is told only if `fix` works
--   needs_lines: only lines under it are missing. above: the line the wrong ones stand under. late: the line is right
-- A text is a text, or a list of texts if there is something else in it: { line = 9 }, a line of the program, and
-- { typed = "..." }, taken from the program just as it stands. `finish` makes one text of it.
-- Takes texts and line numbers. Changes nothing, and knows nothing of what a program means.
return function(need)
local letters = need("letters")
local character, letters_to, lower, PART = letters.character, letters.letters_to, letters.lower, letters.PART

-- ---------------------------------------------------------------- a text with something else in it
local function typed(s) return { typed = s } end
local function code(s) return { typed = "`" .. s .. "`" } end
local function add(list, x)
  if type(x) == "table" and not x.typed and not x.line then for _, y in ipairs(x) do add(list, y) end
  elseif type(x) == "table" then list[#list + 1] = x
  elseif type(list[#list]) == "string" then list[#list] = list[#list] .. x
  else list[#list + 1] = tostring(x) end
end
local function join(...)                                             -- a plain text stays one
  local list = {}
  for i = 1, select("#", ...) do add(list, (select(i, ...))) end
  return type(list[1] or "") == "string" and #list < 2 and (list[1] or "") or list
end
local function say(form, ...)                                        -- as `form:format`: each %s may be any of these
  local list, k, from = {}, 0, 1
  for a, b in form:gmatch("()%%s()") do
    k = k + 1
    add(list, form:sub(from, a - 1)); add(list, (select(k, ...)))
    from = b
  end
  return join(list, form:sub(from))
end
-- "Write `give`: " as a sentence of its own. What makes no sense without the line behind it goes: "To give a value,
-- write " leaves nothing, and ", like: " is cut off
local function without_line(lead)
  local r = type(lead) == "string" and { lead } or { (table.unpack or unpack)(lead) }
  local last = r[#r]
  if type(last) == "string" then
    last = last:gsub(", like: $", ""):gsub("[^.]*, write $", ""):gsub("[:%s]*$", "")
    r[#r] = last ~= "" and not last:find("%.$") and last .. "." or last
  end
  return join(r)
end

-- ---------------------------------------------------------------- throwing one
local function oops(line, text, slip) error({ line = line, text = text, slip = slip ~= nil and slip ~= false }, 0) end
-- The same with the person's line put right. bare: the text if the line can't be given.
local function right(line, lead, fix, bare, rest)
  error({ line = line, lead = lead, fix = fix, text = bare or without_line(lead), rest = rest }, 0)
end
-- Not a mistake: the line can be done, but it may not do what was meant. The letters from..to are places in the line's
-- `text`. lead, fix: as in `right`, and then `text` is what is said if that line doesn't work. once: it only holds if
-- a test says no, see `said_no` in lines.lua. Gives it, for what is rare:
--   gets: a word that would get one value less with that line
--   only: it is told only if that line works. alone: if it doesn't, nobody says why
local function remark(P, line, from, to, text, lead, fix, once)
  local moved = P.root.lines[line].moved
  if P.root.lines[line].asleep then return {} end                    -- it does nothing, so it can't be meant otherwise
  P.remarks[#P.remarks + 1] = { line = line, from = from - moved, to = to - moved, text = text or without_line(lead),
    lead = lead, fix = fix, once = once }
  return P.remarks[#P.remarks]
end
-- An `if` that asks something that changes was meant as one of these. test: how it was typed
local BOTH = " Both go straight inside a thing or at the left edge."
local function instead_of_if(test) return code("when " .. test), code("while " .. test) end

-- ---------------------------------------------------------------- the one text at the end
-- lower case -> as it was typed: on that line, and anywhere
local function typed_names(source, line)
  local names, now, n = {}, {}, 0
  if not source:find("[A-Z\195]") then return names, now end
  for raw in (source .. "\n"):gmatch("(.-)\r?\n") do
    n = n + 1
    local i = 1
    while i <= #raw do
      local c, letter = character(raw, i)
      if letter then
        local e = letters_to(raw, i, true)
        local w = raw:sub(i, e)
        local l = lower(w)
        names[l] = names[l] or w
        if n == line then now[l] = now[l] or w end
        i = e + 1
      else i = i + #c end
    end
  end
  return names, now
end
-- In a message a name stands as the person typed it: on that line, or else where it comes first. `top` of `tube` is
-- told as `top`. where(n, at): how line n is called, seen from line `at`.
local function finish(text, source, line, where)
  local names, now = typed_names(source, line)
  local function names_in(s)
    local r, i = {}, 1
    while i <= #s do
      local c, letter = character(s, i)
      local e = i + #c - 1
      if c == '"' then e = s:find('"', i + 1, true) or #s elseif letter then e = letters_to(s, i, true) end
      local w = s:sub(i, e)
      r[#r + 1] = letter and (now[w] or names[w]) or w
      i = e + 1
    end
    return table.concat(r)
  end
  local r = {}
  for i, x in ipairs(type(text) == "table" and text or { text }) do
    if type(x) == "string" then
      x = x:gsub(PART .. "[%w_\128-\255]*", "")
      r[i] = next(names) and x:gsub("`([^`]*)`", function(s) return "`" .. names_in(s) .. "`" end) or x
    else r[i] = x.typed or where and where(x.line, line) or "line " .. x.line end
  end
  return table.concat(r)
end

-- the program with some lines put right. fixes: line -> { fix, rest }
local function put(source, fixes)
  local r, n = {}, 0
  for raw in (source .. "\n"):gmatch("(.-)\r?\n") do
    n = n + 1
    r[n] = raw
    if fixes[n] then
      local fix, rest = fixes[n][1], fixes[n][2]
      local indent = raw:match("^%s*")
      local off = raw:match("^%s*(%-%s*)[^%-%s]") or ""
      r[n] = indent .. off .. fix .. (rest and "\n" .. indent .. "  " .. rest or "")
    end
  end
  return table.concat(r, "\n")
end

return { typed = typed, code = code, join = join, say = say, oops = oops, right = right, remark = remark,
  BOTH = BOTH, instead_of_if = instead_of_if, finish = finish, put = put }
end
