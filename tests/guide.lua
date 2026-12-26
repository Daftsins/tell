-- KIT.md, followed to the letter: every file and command on it, in order, in a copy of Tell. guide.sh runs it, on four Luas.
--   <lua> guide.lua FOLDER            FOLDER is such a copy, with the page in it, and `lua` on the path is the Lua to try
--   <lua> guide.lua FOLDER NAME       first breaks the page in one way (BREAKS). Then this has to fail
-- The page: ``Save this as `PATH`:``, then code. `Type:`, then a command. Behind that `It prints:` and `It says:`, each with code: all that comes
-- out, and all that is told, without the traces Lua adds. What the page doesn't say must not come.
-- `## NAME: ...` with rows ``- `a`, `b`: ...`` is a list of all there is of that name. KNOWN asks Tell the same.
-- tests/promised/KIT.md is the page of 1.1. What stands in a list there is promised, so it has to stand in the same list now.
local folder, how = arg[1], arg[2]
local PAGE = folder .. "/KIT.md"
local checks, bad = 0, 0
local function check(what, wrong)
  checks = checks + 1
  if wrong then bad = bad + 1; print(("FAIL guide: %s: %s"):format(what, wrong)) end
end
local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a"); f:close(); return s
end
local function write(path, s) local f = assert(io.open(path, "wb")); f:write(s); f:close() end
local function quoted(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

-- ---------------------------------------------------------------- the page
-- Gives { save = path, code, at } and { type = command, prints, says, at } in order, and { name -> { row -> its line } }
local function page_of(source)
  local steps, lists, lines = {}, {}, {}
  for l in (source .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
  local function code_after(i)                                       -- blank lines inside belong to it
    local r, blank = {}, 0
    for k = i + 1, #lines do
      local c = lines[k]:match("^    (.*)$")
      if c then
        for _ = 1, #r > 0 and blank or 0 do r[#r + 1] = "" end
        r[#r + 1], blank = c, 0
      elseif lines[k] == "" then blank = blank + 1 else break end
    end
    if #r == 0 then error(("line %d of the page: code has to follow"):format(i), 0) end
    return table.concat(r, "\n") .. "\n"
  end
  local list
  for i, l in ipairs(lines) do
    local path, last = l:match("^Save this as `([^`]+)`:$"), steps[#steps]
    if path then steps[#steps + 1] = { save = path, code = code_after(i), at = i }
    elseif l == "Type:" then steps[#steps + 1] = { type = code_after(i), at = i }
    elseif l == "It prints:" or l == "It says:" then
      local what = l:match("(%l+):$")
      if not last or not last.type or last[what] then error(("line %d of the page: this belongs to no command"):format(i), 0) end
      last[what] = code_after(i)
    elseif l:find("^#") then
      local name = l:match("^## (%l+): ")
      list = name and {} or nil
      if name then lists[name] = list end
    elseif list and l:find("^%- `") then
      for name in l:match("^%- (.-): "):gmatch("`([^`]+)`") do list[name:match("^[^(]*")] = i end
    end
  end
  return steps, lists, lines
end

-- ---------------------------------------------------------------- its steps
local function without_traces(s)                                     -- each is one line, and then lines that begin with a tab
  local r, trace = {}, false
  for l in s:gmatch("([^\n]*)\n") do
    if l == "stack traceback:" then trace = true elseif not l:find("^\t") then trace = false end
    if not trace then r[#r + 1] = l .. "\n" end
  end
  return table.concat(r)
end
local function differs(got, want)
  if got ~= want then return ("gives `%s` and should give `%s`"):format(got, want or "") end
end
-- What the makers of editors copy, in ordinary use: a program that is refused, a thing whose lines come later, a line that gets another name. The app of
-- "Many objects" as the page has it, and what comes out worked out by hand.
local ORDINARY = [[
local tell = dofile("tell.lua")
local P = 'bell\n  tone = "c"\n  times = 1\n  teach strike\n    repeat times\n      print tone\n  teach where\n    print x\nrope\n  my_bell = nothing\n  teach pull\n    tell my_bell strike\n'
local function but(from, to) local r, n = P:gsub(from, to); assert(n > 0, from); return r end
local function open(program)
  local level = { { name = "rope", x = 0, card = { my_bell = { object = 3 } } }, { name = "bell", x = 10, card = {} }, { name = "bell", x = 20, card = { tone = "e" } } }
  local run = tell.open { apps = { "level" }, hears = { print = print, problem = function(_, text) print("! " .. text) end, bug = function(text) print("BUG " .. text) end } }
  run:send("level", level)
  assert(run:start(program))
  return function(...) run:send(...); run:step(); run:step() end, function(how, source) print(how, (run[how](run, source))); run:step(); run:step() end, level
end
print("-- refused")
local send, take, level = open(P)
for _, how in ipairs { "reload", "replace" } do
  take(how, but("tone = ", "x = 99\n  print 1 / 0\n  tone = "))
  send("let", 1, "pull"); send("edit", 3, "tone", "f"); send("let", 1, "pull"); send("edit", 3, "tone", "e"); send("let", 3, "where")
end
print(level[3].x, level[3].card.tone)
take("reload", but("print tone", 'print "new" tone')); send("let", 1, "pull")
print("-- missing")
send, take = open(but("bell\n", "bel\n"))
send("edit", 3, "tone", "g"); send("let", 3, "strike"); send("show", 3)
take("replace", P); send("let", 1, "pull"); send("let", 3, "where")
take("replace", but("  tone", "  x = 40\n  tone")); send("let", 3, "where"); take("replace", P); send("let", 3, "where")
take("replace", but("bell\n", "bel\n")); send("let", 3, "strike"); take("replace", P); send("let", 1, "pull")
print("-- another name")
send, take = open(P)
take("replace", but("tone", "sound"))
send("edit", 3, "times", 2); send("let", 1, "pull"); send("edit", 3, "tone", "f")
take("replace", P); send("let", 1, "pull")
send("edit", 3, "weight", 99); send("let", 1, "pull")
]]
local ORDINARY_PRINTS = [[
-- refused
reload	nil
e
f
20
replace	nil
e
f
20
20	e
reload	true
new e
-- missing
The program has no lines for this object.
The program has no lines for this object.
The program has no lines for this object.
replace	true
e
20
replace	true
40
replace	true
20
replace	true
This `bell` isn't there any more.
replace	true
e
-- another name
No line straight in `bell` gives `tone` a value.
replace	true
No line straight in `bell` gives `tone` a value.
c
c
No line straight in `bell` gives `tone` a value.
replace	true
f
f
`weight` is always a number from 1 to 50, and this is the number 99.
f
f
]]
-- The host of "Inside your program", as an editor has it: remarks stand beside their lines, one that is refused leaves them there, and the next program
-- that is taken takes them away. `every` goes on, so what is taken is told as `replaced`, and all of it as `begins`.
local EDITOR = [[
local tell = dofile("tell.lua")
local beside, run = {}, nil
local function told(...) print(...) end
local function forget(what) return function() beside = {}; print(what) end end
run = tell.open { apps = { "bells" }, hears = { print = print, problem = told, begins = forget("begins"), replaced = forget("replaced"),
  remark = function(line, text, from, to) beside[#beside + 1] = ("%d %d-%d %s"):format(line, from, to, text:match("^`%a+`")) end } }
local REST = "\ntower\n  n = 0\n  every 1s\n    n += 1\n    print n\n"
local function take(how, source)
  local ok, line, text = run[how](run, source .. REST)
  print(how, ok, line or "-", text and text:match("^[^.]*") or "-")
  run:go_to(run:reached() + tell.SECOND)
  print("beside: " .. table.concat(beside, ", "))
end
take("start", "loudnes = 8\nring")
take("replace", "loudnes = 8\nrign")
take("replace", "loudnes = 8\nring\nprint 1 / 0")
take("replace", "ring\nloudnes = 3")
take("replace", "loudness = 8\nring")
take("reload", "loudnes = 8\nring")
take("reload", "ring")
]]
local EDITOR_PRINTS = [[
begins
ding 5
start	true	-	-
beside: 1 1-7 `loudnes`
replace	nil	2	There is no word `rign`
1
beside: 1 1-7 `loudnes`
replace	nil	3	Nothing can be divided by 0
2
beside: 1 1-7 `loudnes`
replaced
ding 5
replace	true	-	-
3
beside: 2 1-7 `loudnes`
replaced
ding 8
replace	true	-	-
4
beside: 
begins
ding 5
reload	true	-	-
beside: 1 1-7 `loudnes`
begins
ding 5
reload	true	-	-
beside: 
]]
-- behind which command of the page each is tried, for the app has to stand there by then
local USES = { ["lua apps/level/host.lua\n"] = { "the app of \"Many objects\"", ORDINARY, ORDINARY_PRINTS },
  ["lua apps/bells/tower.lua\n"] = { "remarks in an editor", EDITOR, EDITOR_PRINTS } }
local function ordinary(use)
  use.tried = true
  write(folder .. "/ordinary.lua", use[2])
  os.execute(("cd %s && lua ordinary.lua > printed 2>&1 < /dev/null"):format(quoted(folder)))
  check(use[1] .. " in ordinary use", differs(read(folder .. "/printed"), use[3]))
end

local function follow(steps)                                         -- gives the programs that ran without a mistake: path -> what is in it
  local files, ran = {}, {}
  for _, s in ipairs(steps) do
    local at = "line " .. s.at
    if s.save then
      check(at, (s.save:find("^/") or s.save:find("..", 1, true)) and "only files in Tell's folder" or nil)
      os.execute("mkdir -p " .. quoted(folder .. "/" .. (s.save:match("^(.*)/") or "")))
      write(folder .. "/" .. s.save, s.code)
      files[s.save] = s.code
    else
      check(at, not (s.prints or s.says) and "it doesn't say what comes out" or nil)
      local out, err = folder .. "/printed", folder .. "/said"
      os.execute(("cd %s && ( %s ) > printed 2> said < /dev/null"):format(quoted(folder), s.type:gsub("\n$", "")))
      local printed, said = read(out), without_traces(read(err))
      check(at .. ", what is printed", differs(printed, s.prints or ""))
      check(at .. ", what is told", differs(said, s.says or ""))
      os.remove(out); os.remove(err)
      if USES[s.type] then ordinary(USES[s.type]) end
      for path in s.type:gmatch("[%w_/]+%.tell") do if files[path] and said == "" then ran[path] = files[path] end end
    end
  end
  return ran
end

-- ---------------------------------------------------------------- what Tell knows
local function kit(name)
  return assert(loadfile(folder .. "/need.lua"))()(function(path) return dofile(folder .. "/" .. path .. ".lua") end)(name)
end
local NOBODY = "zzzzzzzz"                                            -- no name is one slip away from it
local function all_there_are(ask)                                    -- asked for something it hasn't got, the kit tells all it has
  local r, _, why = {}, pcall(ask)
  for name in tostring(why):match("There are: (.*)$"):gmatch("`([^`]+)`") do r[name] = true end
  return r
end
local function inside_app()                                          -- the names in `app`, in `app.host`, the moments, and what `open` gives
  local parts, host, moments
  local run = kit("host").open({ apps = { "asks" } }, function()
    return { name = "asks", kit = 1, setup = function(app)
      parts = all_there_are(function() return app[NOBODY] end)
      host = all_there_are(function() return app.host[NOBODY] end)
      moments = all_there_are(function() app.on(NOBODY, print) end)
    end }
  end)
  local does = {}
  for name, v in pairs(getmetatable(run).__index) do if type(v) == "function" then does[name] = true end end
  return parts, host, moments, does
end
local function known()                                               -- name of a list -> the names that have to be in it
  local describe, r = kit("kit/describe"), {}
  for name, fields in pairs(describe.FIELDS) do
    r[name] = {}
    for _, f in ipairs(fields) do r[name][tostring(f[1])] = true end
  end
  r.kind, r.own, r.role = describe.KINDS, describe.OWN, {}
  for _, roles in pairs(describe.ROLES) do for name in pairs(roles) do r.role[name] = true end end
  r.inside, r.host, r.moment, r.run = inside_app()
  r.tell = {}
  for name in pairs(dofile(folder .. "/tell.lua")) do r.tell[name] = true end
  r.tell.load, r.tell.look = nil, nil                                -- for the inside of Tell
  return r
end
local function compare(lists)
  local all = known()
  for name, there in pairs(all) do
    check("a list called " .. name, not lists[name] and "it isn't on the page" or nil)
    for x in pairs(there) do check(name .. " " .. x, lists[name] and not lists[name][x] and "it isn't on the page" or nil) end
  end
  for name, list in pairs(lists) do
    check("the list " .. name, not all[name] and "Tell has no such list" or nil)
    for x, at in pairs(list) do check(("line %d, %s"):format(at, x), all[name] and not all[name][x] and "Tell has no such thing" or nil) end
  end
end

-- What was promised once, and isn't on the page any more: also if Tell itself doesn't know it any longer
local function promised(lists)
  local _, old = page_of(read(folder .. "/tests/promised/KIT.md"))
  local rows = 0
  for name, list in pairs(old) do for x in pairs(list) do
    rows = rows + 1
    check(("promised in 1.1, %s %s"):format(name, x), not (lists[name] and lists[name][x]) and "it isn't on the page any more" or nil)
  end end
  check("the page of 1.1", rows == 0 and "it has no lists" or nil)
end

-- The app of the page brings a word, a setting and a unit, and one program that ran well uses all three.
local function used_together(steps, ran)
  local name
  for _, s in ipairs(steps) do name = name or s.save and s.save:match("^apps/([^/]+)/words%.lua$") end
  if not name then check("the app of the page", "there is none") return end
  local V = kit("host").runtime({ apps = { name } }, function(path) return dofile(folder .. "/apps/" .. path .. ".lua") end).vocabulary
  local found
  for path, source in pairs(ran) do
    local uses = {}
    for _, what in ipairs { "words", "settings" } do
      for w in source:gmatch("%f[%a]%a+") do if V[what][w] and V[what][w].app == name then uses[what] = true end end end
    for u in source:gmatch("%d(%a+)") do if V.units[u] and V.units[u].app == name then uses.units = true end end
    if uses.words and uses.settings and uses.units then found = path end
  end
  check("its word, value and unit in one program", not found and "no program that ran well has all three" or nil)
end

-- `[A unit](#a-unit)`: is there such a heading? As GitHub makes the names: small letters, `-` for a space, no other signs
local function links(all)
  local there = {}
  for _, l in ipairs(all) do
    local heading = l:match("^#+ (.*)$")
    if heading then there[heading:lower():gsub("[^%w%- ]", ""):gsub(" ", "-")] = true end
  end
  for i, l in ipairs(all) do for to in l:gmatch("%]%(#([^)]*)%)") do
    check(("line %d, the link to %s"):format(i, to), not there[to] and "no heading is called so" or nil)
  end end
end

-- ---------------------------------------------------------------- does this test notice it?
-- Each changes the lines of the page
local BREAKS = {}
BREAKS["a changed result"] = function(steps, _, lines)
  for _, s in ipairs(steps) do if s.prints then
    local i = s.at
    while lines[i] ~= "It prints:" do i = i + 1 end
    repeat i = i + 1 until lines[i]:find("%S")
    lines[i] = lines[i] .. "x"
    return
  end end
end
BREAKS["a missing file"] = function(steps, _, lines) lines[steps[1].at] = "Here is a file:" end
BREAKS["a removed field"] = function(_, lists, lines) local _, at = next(lists.word); table.remove(lines, at) end
BREAKS["a row of 1.1 is gone"] = function(_, lists, lines) table.remove(lines, lists.run.reload) end
BREAKS["a field there is not"] = function(_, lists, lines) local _, at = next(lists.word); table.insert(lines, at, "- `" .. NOBODY .. "`: no.") end

local steps, lists, lines = page_of(read(PAGE))
if how then
  BREAKS[how](steps, lists, lines)
  steps, lists = page_of(table.concat(lines, "\n"))
end
local ran = follow(steps)
compare(lists)
promised(lists)
used_together(steps, ran)
for _, use in pairs(USES) do check(use[1], not use.tried and "nobody tried it" or nil) end
links(lines)
print(("guide: %d checks, %d failed"):format(checks, bad))
os.exit(bad == 0 and 0 or 1)
