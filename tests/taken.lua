-- Is each row of the list right where it stands (compiler/suggest.lua)? In the programs of this folder and of SOUND.md each row is taken, at each
-- place of each line, the line is completed as little as needed, and the compiler says what it thinks of it. So the program's own names, those of
-- apps, Tell's own and the values to type are all tried, each among the others. tests/suggest.lua does it with one row of many.
--   lua tests/taken.lua [WHICH]     by hand, from the top folder: every row (minutes). WHICH: only programs with that in their app or name
-- What comes behind the line is left out, or it would complain first. The doubts at the end are too: what is never used says nothing about a row.
local LINES = "zz_kid = 1"                                           -- goes under a line that needs lines
local TYPED = { ["number"] = "1", ["text"] = '"a"', ["shown"] = "1", ["any"] = "1", ["live"] = '"a"', ["file"] = '"a"', ["taught word"] = '"a"', ["yes or no"] = "yes",
  ["time"] = "1s", ["list"] = "(1, 2)", ["named"] = "(1, 2)" }
local ENDS = { "", " 1", " 1s", ' "a"', " yes", " (1, 2)", " > 1", " > 1s", " is yes", " 0 1", " 9999", " 1ms 1s", " 9s", " 1 1" }
local CLOSED = { "", " 1", " 1s", " = 1" }                            -- and behind a bracket      -- what a word around it may still need, or a test
-- a name that fits by a part of it, in a sum or in a test
local PARTS = { "%s", "%s.count", "%s.first", "%s / 1s", "%s * 1s", "%s > 0", "%s > 0s", '"" + %s', "%s + 1", "(%s)" }

-- What the compiler says of a right row, for something else is missing or was there: { a part of the message, why the row is right }
local RIGHT = {
  { "zz_none", "the program has none of what this word wants yet: a line above has to give it first" },
  { "does itself again and again", "under an `if` a word may do itself" },
  { "is a memory. What was in it", "a value of a taught word may be a memory: only who does the word knows" },
  { "Can't do a number / a time", "a value of a taught word may be a time: only who does the word knows" },
  { "looks only once, right at the start", "the message says to write `when`, and that helps more than a word that isn't there" },
  { "can only begin right at the start", "the message says to write `while`, and that helps more than a word that isn't there" },
  { "This is too much for one sample", "each line alone is right, and there are too many" },
}

local function a_compiler(H)                                         -- one without the doubts
  return H.file("need")(function(name)
    local file = H.file(name)
    if name ~= "compiler/doubts" then return file end
    return function(need)
      local r = {}
      for k, v in pairs(file(need)) do r[k] = v end
      r.look = function() end
      return r
    end
  end)("compiler")
end
local function lines_of(source) local r = {} for l in (source .. "\n"):gmatch("(.-)\n") do r[#r + 1] = l end return r end

-- What the program has to give a word: { memory, thing, words: how many values each taught word gets }
local function known(source, V, language)
  local r = { words = {}, sorts = {}, has = {} }
  for v, x in pairs(V.values) do if x.sort and (not r.sorts[x.sort] or v < r.sorts[x.sort]) then r.sorts[x.sort] = v end end
  for name, w in source:gmatch("%f[^\n%z]([%a_]+) = ([%a_]+)") do
    local x = V.words[w]
    if x and x.sound == "store" then r.sorts[x.result[1]] = name end
  end
  for v, x in source:gmatch("%f[^\n%z]([%a_][%w_]*)\n  ([%a_][%w_]*) =") do r.has[v] = x end
  local function counts(x) for _, k in ipairs(x.kinds) do if k == "number" then return true end end end
  for v, x in pairs(V.settings) do if counts(x) and not x.whole and (not r.number or v < r.number) then r.number = v end end
  r.things = {}
  for v in source:gmatch("%f[^\n%z]([%a_][%w_]*)\n  ") do if not language[v] then r.things[#r.things + 1] = v end end
  r.thing = r.things[1]
  for name, gets in source:gmatch("teach ([%a_][%w_]*)([^\n]*)") do r.words[name] = select(2, gets:gsub("%-%-.*", ""):gsub("[^%s]+", "")) end
  return r
end
local function arguments(V, w, own)
  local r = ""
  for _, t in ipairs(w.takes) do if not t.maybe then
    local k = t.kinds[1]
    r = r .. " " .. (TYPED[k] or t.choices and t.choices[1] or own.sorts[k] or (k == "thing" or k == "new thing") and own.thing or "zz_none")
  end end
  return r
end
-- The ways to go on behind a row at the beginning of a line: what stands there, and whether lines go under it
local function line_forms(H, V, row, own, setting)
  local v, l = row.name, H.compiler.language[row.name]
  if row.kind == "tell" then
    if v == "it" or v == "me" then return { v .. ".zz_far = 1" } end
    local wants = l.wants
    if v == "use" or wants == "thing" and v ~= "each" and not own.thing then return nil end      -- tell.lua does it, or nobody is there to tell
    if v == "each" then return { "each (1, 2)" }, true end
    if wants == "thing" then return { v .. " " .. own.thing }, true end
    local turn
    for name, w in pairs(V.words) do if w.sound == "turn" then turn = name end end
    if wants == "time" then return { v .. " " .. (v == "every" and turn or "1s") }, l.opens end
    if wants == "new name" then return { v .. " zz_new" }, true end
    return { wants == "test" and v .. " 1 > 0" or (v == "give" or v == "repeat") and v .. " 1" or v, (wants or v == "repeat") and v .. " yes" or false, (wants or v == "repeat") and v .. " 1s" or false }, l.opens
  elseif row.kind == "thing" then
    local has = own.has[v]
    return { v .. "." .. (has or "zz_far") .. " = 1", v .. "." .. (own.number or has or "zz_far") .. " = 1", v .. ".zz_far = 1" }
  elseif own.words[v] then return { v .. (" 1"):rep(own.words[v]), v .. (own.sorts.memory and " " .. own.sorts.memory or "") .. (" 1"):rep(own.words[v] - 1), v .. (" 1s"):rep(own.words[v]) }
  elseif row.kind == "own" or V.settings[v] then
    return { V.settings[v] and row.example or false, v .. " += 1", v .. " += 1s", v .. " = yes", v .. ' = "a"', v .. " = 1", v .. " = 1s" }
  end
  return { v .. arguments(V, V.words[v], own) }, V.words[v].opens ~= nil
end
local function value_forms(V, row, own, setting, telling)
  local v, w = row.name, V.words[row.name]
  if row.kind == "typed" then return { v } end
  if row.kind == "tell" and V.words[v] == nil and (v == "is" or v == "has" or v == "and" or v == "or") then return { v .. " 1", v .. " 1s", v .. " yes", v .. ' "a"', v .. " " .. (own.thing or "1") } end
  if v == "not" then return { "not yes", "not 1", "not 1s", 'not "a"' } end
  if v == "while" then return { "while 1 > 0" } end
  if v == "if" then return { "if 1 > 0" } end
  if row.kind == "app" and w and w.parts then
    local r = {}
    for part in pairs(w.parts) do r[#r + 1] = v .. "." .. part end
    table.sort(r)
    r[#r + 1] = v
    return r
  end
  local names = {}
  if telling then                                                    -- behind `tell `: then comes a word it knows
    local r = {}
    for w, n in pairs(own.words) do r[#r + 1] = v .. " " .. w .. (" 1"):rep(n) end
    for w, x in pairs(V.words) do if not x.value and not x.under then r[#r + 1] = v .. " " .. w .. arguments(V, x, own) end end
    if w and #w.takes > 0 then for i, x in ipairs(r) do r[i] = x:gsub("^" .. v, "(" .. v .. arguments(V, w, own):gsub("%%", "%%%%") .. ")") end end
    table.sort(r)
    r[#r + 1] = v
    return r
  end
  if row.kind == "app" and w and #w.takes > 0 then
    local given = arguments(V, w, own)
    names = { "(" .. v .. given .. ")", "(" .. v .. given:gsub("%(1, 2%)", "(1s, 2s)") .. ")", v .. given, v }
    if w.sound == "control" then names = { v .. " 1 0 2" } end
  elseif own.words[v] and row.kind == "own" then
    names = { "(" .. v .. (" 1"):rep(own.words[v]) .. ")", "(" .. v .. (own.sorts.memory and " " .. own.sorts.memory or "") .. (" 1"):rep(own.words[v] - 1) .. ")", "(" .. v .. (" 1s"):rep(own.words[v]) .. ")", v }
  else names = { v } end
  local r = {}
  for _, form in ipairs(PARTS) do for _, name in ipairs(names) do r[#r + 1] = (form:gsub("%%s", (name:gsub("%%", "%%%%")))) end end
  if setting then r[#r + 1] = v .. "." .. setting end
  return r
end

-- fn(row, whether it was taken, or nil if nobody can say, the line, and what the compiler says) for each place and row that `pick` wants, with `tries` at most
local function rows_of(H, compiler, app, V, name, source, pick, fn)
  local reader = H.file("need")(H.file)("compiler/pieces")
  local lines, own = lines_of(source), known(source, V, H.compiler.language)
  local root = reader.tree(source, V.units)
  local turn
  for v, w in pairs(V.words) do if w.sound == "turn" then turn = v end end
  local function try(n, head, row, begins)
    for _, v in ipairs(own.things) do if v ~= lines[n.line] then own.thing = v break end end
    local setting = head:match("([%a_]+) = [^=]*$")
    local forms, under
    if begins then forms, under = line_forms(H, V, row, own) else forms = value_forms(V, row, own, V.settings[setting or ""] and setting, head:find("^%s*[Tt]ell $")) end
    if not forms then return end
    local open = select(2, head:gsub("%(", "")) - select(2, head:gsub("%)", ""))
    local before, pad = table.concat(lines, "\n", 1, n.line - 1), head:match("^%s*")
    local later = table.concat(lines, "\n", n.line + 1)
    local said, unclear, tries = nil, nil, 0
    -- Gives yes if the line is right, or no and what is said of that very line, or of another one. all: with the lines below, which may complain
    -- because they counted on what stood here. Without them those above may miss a name
    local function look(line, all)
      local kid = (under or #n.kids > 0) and "\n" .. pad .. "  " .. LINES or ""
      if begins and row.name == "try" then kid = kid .. "\n" .. pad .. "else\n" .. pad .. "  " .. LINES end
      if #n.kids > 0 and all then kid = "" end
      local text = (n.line > 1 and before .. "\n" or "") .. line .. kid .. (all and "\n" .. later or "")
      if turn and not text:lower():find("every " .. turn, 1, true) then text = text .. "\nevery " .. turn .. "\n  zz_kid = 1" end      -- else it is no sound yet
      local lua, at, why = compiler.compile(text, V)
      if lua or why:find("^Nothing is ever put into") then return true end      -- this is told at the very end, when all lines are right
      local here = at == n.line or at == n.line + 1 and why:find("doesn't take lines under it", 1, true)
      if here then return false, why end
      return at > n.line and not all, nil, ("line %d: %s"):format(at, why)
    end
    for _, form in ipairs(forms) do if form then
      for _, e in ipairs(begins and { "" } or ENDS) do
        for k = 1, open > 0 and #CLOSED or 1 do
        local line = head .. form .. e .. (")"):rep(math.max(open, 0)) .. CLOSED[k]
        local fine, why, more = look(line, false)
        tries = tries + 1
        if not fine and form:find("zz_none", 1, true) then
          if not (why or more):find("zz_none", 1, true) then         -- it may be a name from below that is missing
            local _, other, rest = look(line, true); why = other or rest or why end
          return fn(row, false, line, why or more)
        end
        if not fine and tries > (pick.tries or math.huge) then return fn(row, nil, head .. "[" .. row.name .. "]", "tried often enough") end
        if not fine and row.name ~= "try" then                       -- it may need a name from below
          local below, other, rest = look(line, true)
          fine = below
          if other then why = other elseif not below then why = nil; unclear = unclear or rest or more end
        end
        if fine then return fn(row, true, line) end
        if why and (not said or why:find("does itself", 1, true)) then said = why end      -- that one says why no way of going on helps
        end
        if row.kind == "tell" and e ~= "" and form ~= "not yes" then break end
      end
    end end
    if said and not unclear then return fn(row, false, head .. "[" .. row.name .. "]", said) end
    fn(row, nil, head .. "[" .. row.name .. "]", unclear)
  end
  local function look(nodes, off)
    for _, n in ipairs(nodes) do
      local raw = lines[n.line]
      if not (off or n.off or raw:find("\t") or raw:find("^%s*[Uu]se ")) then
        for i, t in ipairs(n.p) do if t.gap and t.t ~= "op" and pick.place() then
          local head = raw:sub(1, t.from - 1)
          local text = (n.line > 1 and table.concat(lines, "\n", 1, n.line - 1) .. "\n" or "") .. head .. (n.line < #lines and "\n" .. table.concat(lines, "\n", n.line + 1) or "")
          local rows
          for _, row in ipairs(H.compiler.suggest(text, n.line, head, V) or {}) do if pick.row() then try(n, head, row, i == 1) end end
        end end
        look(n.kids, false)
      end
    end
  end
  look(root.kids, false)
end
-- programs: { app, name, source }. Gives how many rows were taken, tried without an answer, and refused: message -> { how many, an example, why it is right }
local function all_of(H, programs, pick)
  local compiler, V = a_compiler(H), {}
  local count, unclear, refused = 0, {}, {}
  for _, g in ipairs(programs) do
    V[g[1]] = V[g[1]] or H.vocabulary(g[1])
    rows_of(H, compiler, g[1], V[g[1]], g[2], g[3], pick, function(row, taken, line, said)
      count = count + 1
      if taken then return end
      local key = tostring(said):gsub("`[^`]*`", "`_`"):gsub("%d+", "#")
      local list = taken == nil and unclear or refused
      list[key] = list[key] or { 0, ("%s: %s  %s"):format(g[2], line, tostring(said)) }
      list[key][1] = list[key][1] + 1
      for _, x in ipairs(RIGHT) do if tostring(said):find(x[1]) and (not x.row or x.row(row, line)) then list[key][3] = x[2] end end
    end)
  end
  return count, refused, unclear
end
-- the programs of Tell and its apps, and the examples of a page: { app, name, source }
local function programs(H, which)
  local r = {}
  local function add(app, name, source)
    if (app .. " " .. name):find(which or "", 1, true) and H.compiler.compile(source, H.vocabulary(app)) then r[#r + 1] = { app, name, source } end
  end
  for _, folder in ipairs { "tests", "apps" } do
    for _, path in ipairs(H.files(folder, ".tell")) do add(H.app_of(path), path, (H.source(path):gsub("\r\n", "\n"))) end end
  local code, n = {}, 0
  for l in (H.source("SOUND.md") .. "\n\n"):gmatch("(.-)\n") do
    n = n + 1
    local c = l:match("^    (.*)$")
    if c then code[#code + 1] = c elseif #code > 0 then add("sound", "SOUND.md, line " .. n - #code, table.concat(code, "\n")); code = {} end
  end
  return r
end

if arg and arg[0] and arg[0]:find("taken%.lua$") then
  local H = dofile("tests/host.lua")
  dofile("tests/harness.lua")(H)
  local count, refused, unclear = all_of(H, programs(H, arg[1]), { place = function() return true end, row = function() return true end })
  for what, list in pairs { refused = refused, ["can't be told"] = unclear } do
    local keys, sum, right = {}, 0, 0
    for k, x in pairs(list) do keys[#keys + 1] = k; sum = sum + x[1]; right = right + (x[3] and x[1] or 0) end
    table.sort(keys, function(a, b) if list[a][1] ~= list[b][1] then return list[a][1] > list[b][1] end return a < b end)
    print(("%d rows, %s: %d, and %d of these are right"):format(count, what, sum, right))
    for _, k in ipairs(keys) do print(("%6d  %s\n        %s"):format(list[k][1], list[k][2], list[k][3] or "WRONG")) end
  end
end
return { all_of = all_of, programs = programs }
