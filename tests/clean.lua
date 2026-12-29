-- does Tell's own code read well? Five rules, for every file of the folders that are done. There is no list of exceptions.
local LETTERS, LINES, EQUAL = 120, 80, 4                             -- in one line, in one function, equal in a row: chosen 2026-12-24
local DONE = { "", "compiler", "kit", "apps", "plugin" }     -- "": the files at the top
local TESTS = "^apps/[^/]+/tests"                                    -- tables of programs and what these print, not code

-- A file in pieces: { v, line, is it a name or a word of Lua }, without texts and notes. Also its lines without notes.
local function read(source)
  local tokens, code, i, line = {}, {}, 1, 1
  local function take(to, keep)
    local s = source:sub(i, to)
    code[#code + 1] = keep and s or s:gsub("[^\n]", "")
    for _ in s:gmatch("\n") do line = line + 1 end
    i = to + 1
  end
  while i <= #source do
    local c = source:sub(i, i)
    local note, long = source:match("^%-%-", i), source:match("^%-?%-?%[(=*)%[", i)
    local name = source:match("^[%a_][%w_]*", i)
    if long and (note or c == "[") then
      local _, to = source:find("]" .. long .. "]", i, true)
      take(to or #source, not note)
    elseif note then take((source:find("\n", i, true) or #source + 1) - 1, false)
    elseif c == '"' or c == "'" then
      local to = i + 1
      while to < #source and source:sub(to, to) ~= c do to = to + (source:sub(to, to) == "\\" and 2 or 1) end
      take(to, true)
    elseif name then tokens[#tokens + 1] = { v = name, line = line, name = true }; take(i + #name - 1, true)
    else
      if c:find("%S") then tokens[#tokens + 1] = { v = c, line = line } end
      take(i, true)
    end
  end
  local lines = {}
  for l in (table.concat(code) .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l:match("^%s*(.-)%s*$") end
  return tokens, lines
end

-- Each rule gets a file and gives what is wrong with it, a text for each.
local function long_lines(source)
  local r, n = {}, 0
  for l in (source .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    local letters = #l:gsub("[\128-\191]", "")
    if letters > LETTERS then r[#r + 1] = ("line %d has %d letters"):format(n, letters) end
  end
  return r
end
local OPENS = { ["function"] = true, ["if"] = true, ["do"] = true, ["repeat"] = true }      -- `for` and `while` have a `do`
local function long_functions(_, tokens)                             -- what a file gives back is the file itself, so it isn't counted
  local r, open = {}, {}
  for i, t in ipairs(tokens) do
    local up = open[#open]
    if OPENS[t.v] then
      local file = t.v == "function" and (not up or up.file) and tokens[i - 1] and tokens[i - 1].v == "return"
      open[#open + 1] = { v = t.v, line = t.line, file = file }
    elseif t.v == "end" or t.v == "until" then
      local lines = t.line - up.line + 1
      if up.v == "function" and not up.file and lines > LINES then
        r[#r + 1] = ("the function on line %d has %d lines"):format(up.line, lines) end
      open[#open] = nil
    end
  end
  return r
end
local function unused(_, tokens)                                     -- a local whose name stands nowhere else in its file
  local r, times = {}, {}
  for _, t in ipairs(tokens) do if t.name then times[t.v] = (times[t.v] or 0) + 1 end end
  for i, t in ipairs(tokens) do if t.v == "local" then
    local k = tokens[i + 1].v == "function" and i + 2 or i + 1
    repeat
      local v = tokens[k].v
      if times[v] == 1 and v:sub(1, 1) ~= "_" then r[#r + 1] = ("`%s` on line %d is never used"):format(v, tokens[k].line) end
      k = k + 2
    until not tokens[k - 1] or tokens[k - 1].v ~= ","
  end end
  return r
end
local function equal_lines(_, _, lines, path, seen)                  -- seen: the lines of all files so far -> where they stand
  local r, code = {}, {}
  for n, l in ipairs(lines) do if l ~= "" and l ~= "end" then code[#code + 1] = { l, n } end end
  for i = 1, #code - EQUAL + 1 do
    local all = {}
    for k = 1, EQUAL do all[k] = code[i + k - 1][1] end
    local key = table.concat(all, "\n")
    if seen[key] then r[#r + 1] = ("%d lines from line %d on are also in %s"):format(EQUAL, code[i][2], seen[key]) end
    seen[key] = seen[key] or ("%s, line %d"):format(path, code[i][2])
  end
  return r
end
-- What differs from computer to computer, and chance, can be exchanged in one place
local THEIRS = {}
for name in ("sin cos tan asin acos atan atan2 exp log log10 sqrt pow random"):gmatch("%S+") do THEIRS[name] = true end
local function sums(_, tokens, _, path)
  local r = {}
  if path == "maths.lua" then return r end
  for i, t in ipairs(tokens) do
    local dot, name = tokens[i + 1], tokens[i + 2]
    local what = t.v == "^" and "^" or t.v == "math" and dot and dot.v == "." and name and THEIRS[name.v] and "math." .. name.v
    if what then r[#r + 1] = ("`%s` on line %d belongs in maths.lua"):format(what, t.line) end
  end
  return r
end

local RULES = {
  { "no long line", long_lines, wrong = 'x = "' .. ("á"):rep(116) .. '"', right = 'x = "' .. ("á"):rep(114) .. '"' },
  { "no long function", long_functions, wrong = "return function()\nlocal function f()" .. ("\n  x()"):rep(79) .. "\nend\nend",
    right = "return function()\nlocal function f()" .. ("\n  x()"):rep(78) .. "\nend" .. ("\ng()"):rep(99) .. "\nend" },
  { "nothing unused", unused, wrong = 'local a, b = 1, 2 -- b\nprint(a, "b")', right = "local a, _, b = 1, 2, 3\nprint(a, b)" },
  { "nothing twice", equal_lines, wrong = "a()\nb()\n-- note\nif c then\n  d()\nend\nx()\na()\nb()\nif c then -- c\n\nd()",
    right = "a()\nb()\nc()\nend\nx()\na()\nb()\nc()\nend" },
  { "sums and chance in one place", sums, wrong = 'local f = "2 ^ 3" -- 2 ^ 3\nreturn math.sin(f)', right = "return math.floor(maths.sin(1)), host.random(2)" },
}
local function main(H)
  local wrong = {}
  for i, rule in ipairs(RULES) do
    wrong[i] = {}
    for _, how in ipairs { "wrong", "right" } do
      local tokens, lines = read(rule[how])
      local n = #rule[2](rule[how], tokens, lines, how, {})
      H.check(("%s: a %s text"):format(rule[1], how), n == (how == "wrong" and 1 or 0), n .. " things were found")
    end
  end
  local files, seen = 0, {}
  for _, folder in ipairs(DONE) do for _, path in ipairs(H.files(folder, ".lua")) do if not path:find(TESTS) then
    files = files + 1
    local source = H.source(path)
    local tokens, lines = read(source)
    for i, rule in ipairs(RULES) do
      for _, w in ipairs(rule[2](source, tokens, lines, path, seen)) do table.insert(wrong[i], path .. ": " .. w) end
    end
  end end end
  for i, rule in ipairs(RULES) do H.check(rule[1], #wrong[i] == 0, table.concat(wrong[i], "\n  ")) end
  -- a suite that isn't in the list of harness.lua is never played, and nobody would notice. It is a file that gives a table with `main`
  local listed, there = {}, {}
  for i, name in ipairs(H.own_suites) do listed[i] = "tests/" .. name .. ".lua" end
  for _, path in ipairs(H.files("tests", ".lua")) do
    local source = "\n" .. H.source(path)
    if source:find("\nreturn {") and source:find("%f[%w]main = ") then there[#there + 1] = path end
  end
  table.sort(listed); table.sort(there)
  H.check("each suite is in the list", table.concat(listed, " ") == table.concat(there, " "), ("the list has %s\n  and the folder %s"):format(table.concat(listed, " "), table.concat(there, " ")))
  H.check("the files that are done", files > 30, files .. " files were read")
end
return { main = main }
