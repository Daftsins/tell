-- Which file a line is from, in a program made of several (`use`). parts: { name, before, asked } for each file, in
-- their order: how many lines come before it, and the line of the program that asked for it. The program's own has no
-- name.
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
-- a line of the whole and what is told about it -> the line in the person's file, and the text
local function place(parts, line, text)
  local p = line and part_of(parts, line)
  if not p then return line, text end
  if not p.name then return line - p.before, text end
  return p.asked, ("In `%s`, line %d: %s"):format(p.name, line - p.before, text)
end
return { where = where, place = place }
