-- Which file a line is from, in a program made of several (`use`). parts: { name, before, asked, mark } for each file,
-- in their order: how many lines come before it, and the line of the program that asked for it. The program's own has
-- no name. mark: the one that some editors put at the very beginning was taken off its first line.
local MARK = 3                                                       -- bytes: \239\187\191
local function part_of(parts, line)
  for i = #parts, 1, -1 do if line > parts[i].before then return parts[i] end end
  return parts[1]
end
-- how a line of the whole is called in a message about line `at`: "line 5", or "line 5 of `tools`"
local function where(parts, line, at)
  local p = part_of(parts, line)
  if not p then return "line " .. line end
  return "line " .. line - p.before .. (p ~= part_of(parts, at) and p.name and (" of `%s`"):format(p.name) or "")
end
-- a line of the whole, and the first and last of some letters in it -> the line in its own file, the name of that file,
-- and these letters there
local function letters(parts, line, from, to)
  local p = part_of(parts, line)
  if not p then return line, nil, from, to end
  local own = line - p.before
  local more = p.mark and own == 1 and MARK or 0
  return own, p.name, from and from + more, to and to + more
end
-- A line of the whole and what is told about it -> the line in the person's file, and the text. And the letters it is
-- about, if they are known and in the person's own file
local function place(parts, line, text, from, to)
  local p = line and part_of(parts, line)
  if from and not (p and p.name) then
    local own, _, first, last = letters(parts, line, from, to)
    return own, text, first, last
  end
  if not p then return line, text end
  if not p.name then return line - p.before, text end
  return p.asked, ("In `%s`, line %d: %s"):format(p.name, line - p.before, text)
end
-- What the compiler remarks, each in the person's file. And those with `once` by their line of the whole
local function remarks(parts, all)
  local r, once = {}, {}
  for i, m in ipairs(all) do
    local line, text, from, to = place(parts, m.line, m.text, m.from, m.to)
    r[i] = { line = line, text = text, from = from, to = to, once = m.once }
    if m.once then once[m.line] = r[i] end
  end
  return r, once
end
-- the parts of a program that is all one file
local function one(source) return { { before = 0, mark = source:find("^\239\187\191") and true or nil } } end
return { one = one, where = where, place = place, letters = letters, remarks = remarks }
