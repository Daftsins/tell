-- damages programs in one or two places and looks at what Tell does then: it may say no, but never throw, hang or talk Lua.
-- As a suite it only compiles 300 of them, always the same, and gives some to a program that runs, in its place (`replace`). By hand it also runs
-- them: bash tests/shake.sh [seconds], or one again:
--   lua tests/shake.lua one 123456
local ANY = { "0", '"a"', "nothing", "yes", "2s", "-1", "it", "everyone" }
local LUAS = { "attempt", "nil", "overflow", "upvalue", "local", "global", "field", "metatable", "function", "coroutine", "argument" }
local function words_of(line)                                        -- a line in pieces that put together again give the same line
  local r, i = {}, 1
  while i <= #line do
    local w = line:match("^%s+", i) or line:match('^"[^"]*"?', i) or line:match("^%d[%w%.%%]*", i) or line:match("^[%a_\128-\255][%w_\128-\255]*", i) or line:sub(i, i)
    r[#r + 1] = w; i = i + #w
  end
  return r
end
local function solid(ws) local r = {} for i, w in ipairs(ws) do if not w:find("^%s") then r[#r + 1] = i end end return r end
local function damage(source, random)
  local lines = {}
  for l in (source .. "\n"):gmatch("(.-)\r?\n") do lines[#lines + 1] = l end
  local all = {}
  for _, l in ipairs(lines) do for _, w in ipairs(words_of(l)) do if not w:find("^%s") then all[#all + 1] = w end end end
  for _ = 1, random(2) do
    local n = random(#lines)
    for _ = 1, 20 do if lines[n]:find("%S") then break end n = random(#lines) end
    local how, ws = random(8), words_of(lines[n])
    local at = solid(ws)
    local k = #at > 0 and at[random(#at)] or 1
    if how == 1 then ws[k] = ""
    elseif how == 2 then ws[k] = (ws[k] or "") .. " " .. (ws[k] or "")
    elseif how == 3 then local j = #at > 0 and at[random(#at)] or 1; ws[k], ws[j] = ws[j], ws[k]
    elseif how == 4 then ws[k] = all[random(#all)] or ""
    elseif how == 5 then ws[k] = ANY[random(#ANY)]
    elseif how == 7 then table.insert(ws, 1, "  ")
    elseif how == 8 then if ws[1] and ws[1]:find("^%s%s") then ws[1] = ws[1]:sub(3) end end
    lines[n] = table.concat(ws)
    if how == 6 and #lines > 1 then table.remove(lines, n) end
  end
  return table.concat(lines, "\n")
end
local function programs(H)                                           -- { app, source, a number for the text } of all there are
  local r = {}
  for _, folder in ipairs { "apps", "tests" } do for _, path in ipairs(H.files(folder, ".tell")) do r[#r + 1] = { H.app_of(path), H.source(path) } end end
  for _, path in ipairs(H.files("tests/small", ".lua")) do for _, c in ipairs(H.module((path:gsub("%.lua$", "")))) do r[#r + 1] = { "print", c[2] } end end
  for _, p in ipairs(r) do p[3] = H.sum(p[1] .. "\n" .. p[2]) end
  return r
end
-- Which one a seed picks: each program draws a lot of its own from its text and the seed, and the lowest has it. So one more program, or one less, changes only
-- the picks that it gets or had itself, and all others stay as they were
local PRIME = 2147483647                                             -- as in `H.seeded`
local function lot(text, seed)
  local x = (text + seed * 7919) % PRIME * 16807 % PRIME
  for _ = 1, 2 do x = (x + (x % 65536) * math.floor(x / 65536)) % PRIME * 16807 % PRIME end      -- its halves times each other, or lots would lie in one row for each seed
  return x
end
local function pick(list, seed)
  local best, lowest
  for _, p in ipairs(list) do
    local x = lot(p[3], seed)
    if not lowest or x < lowest then best, lowest = p, x end
  end
  return best
end
local function make(H, list, seed)
  local random = H.seeded(seed)
  for _ = 1, 5 do random() end                                       -- seeds side by side begin alike
  local p = pick(list, seed)
  return p[1], damage(p[2], random), p[2]
end
local function foul(text)                                            -- Lua's words, outside what the person typed
  local s = " " .. text:gsub('"[^"]*"', ""):gsub("`[^`]*`", ""):lower() .. " "
  for _, w in ipairs(LUAS) do if s:find("%f[%a]" .. w .. "%f[%A]") then return w end end
  return s:find(".lua:", 1, true) and ".lua:" or nil
end
-- what is wrong with how Tell takes this program, or nil
local function look(H, app, source, runs)
  local ok, lua, line, text = pcall(H.compiler.compile, source, H.vocabulary(app))
  if not ok then return "the compiler throws: " .. tostring(lua) end
  if not lua then
    if type(line) ~= "number" or type(text) ~= "string" then return "a mistake without a line or a text: " .. tostring(text) end
    if text == "" or text:find(", write%.") or text:find(", like%.") then return "half a sentence: " .. text end
    local w = foul(text); return w and ("it says `%s`: %s"):format(w, text) or nil
  end
  if not runs then return end
  local told, problems, wrong, bug = {}, 0, nil, nil
  local run, T, hears = H.open(app, { chance = H.seeded(3), patience = H.ticking(0.02) })      -- so an endless calculation ends
  hears.bug = function(detail) bug = bug or tostring(detail) end
  hears.problem = function(l, t)
    problems = problems + 1
    local key = tostring(l) .. t
    if type(l) ~= "number" then wrong = wrong or "a problem without a line: " .. t end
    if told[key] then wrong = wrong or "the same is told twice: " .. t end
    told[key] = true
    local w = foul(t); if w then wrong = wrong or ("it says `%s`: %s"):format(w, t) end
  end
  local typed, remarked = {}, {}
  for l in (source .. "\n"):gmatch("(.-)\r?\n") do typed[#typed + 1] = l end
  hears.remark = function(l, t, a, b)                                -- once for a line, in Tell's words, and its letters are there
    local key = tostring(l) .. " " .. tostring(a) .. " " .. t
    if type(l) ~= "number" or not typed[l] then wrong = wrong or "a remark without a line: " .. t return end
    if remarked[key] then wrong = wrong or "the same is remarked twice: " .. t end
    remarked[key] = true
    if a and not (a >= 1 and a <= b and b <= #typed[l] and typed[l]:sub(a, a):find("%S") and typed[l]:sub(b, b):find("%S")) then
      wrong = wrong or ("letters %d to %d aren't in line %d: %s"):format(a, b, l, t) end
    if t == "" or t:find(", write%.") or t:find(", like%.") then wrong = wrong or "half a sentence: " .. t end
    local w = foul(t); if w then wrong = wrong or ("it remarks `%s`: %s"):format(w, t) end
  end
  local from = os.clock()
  local fine, err = pcall(function()
    local fine, _, why = run:start(source)
    if not fine then error("it doesn't load: " .. why, 0) end
    for _ = 1, 60 do run:step(); if T.shown then T.shown() end end
  end)
  if not fine then return "it throws: " .. tostring(err) end
  if bug then return "a fault of Tell: " .. bug:gsub("\n.*", "") end
  if wrong then return wrong end
  if problems > 20 then return "more than 20 problems from one program" end
  if os.clock() - from > 2 then return "it takes more than 2 s" end
end
-- The program as it was runs, and the damaged one is to take its place: nothing is thrown, and no fault of Tell. If it is turned down, the old one
-- goes on like a twin that nobody asked. Gives what is wrong, or nil, and how it went
local function in_its_place(H, app, whole, damaged)
  if app == "print" then app = "library" end                         -- that one knows of no replacing
  local function open()
    local chance, told, asked = H.seeded(3), {}, { 0 }
    local run, _, hears = H.open(app, { patience = H.module("patience").by_rounds(1000, 20000), chance = function(...) asked[1] = asked[1] + 1; return chance(...) end })
    for name in pairs(run.tells) do hears[name] = function(...)
      local r = { name }
      for i = 1, select("#", ...) do r[i + 1] = tostring((select(i, ...))) end
      told[#told + 1] = table.concat(r, " ")
    end end
    hears.bug = function(detail) error("a fault of Tell: " .. tostring(detail):gsub("\n.*", ""), 0) end
    hears.problem = function(line, text) told[#told + 1] = tostring(line) .. " " .. text end
    hears.remark = function(line, text) told[#told + 1] = "remark " .. tostring(line) .. " " .. text end
    return run, told, asked
  end
  local function go(run, steps) for _ = 1, steps do run:step(); if run.offers.shows then run:look("shows") end end end
  local how
  local fine, wrong = pcall(function()
    local a, told_a = open()
    if not a:start(whole) then how = "none" return end
    local b, told_b, asked = open()
    b:start(whole); go(a, 20); go(b, 20)
    local before = asked[1]
    local ok, _, text = b:replace(damaged)
    how = ok and "taken" or "turned down"
    local chance_is_used = asked[1] ~= before
    go(b, 30)
    if ok then return end
    if type(text) ~= "string" or foul(text) then return "a mistake without a text, or in Lua's words: " .. tostring(text) end
    if chance_is_used then return end                                -- then it may go on in another way (KIT.md)
    go(a, 30)
    if table.concat(told_a, "\n") ~= table.concat(told_b, "\n") then return "the old one doesn't go on as it would have" end
  end)
  return (not fine or wrong) and tostring(wrong) or nil, how
end
if arg and arg[0] and arg[0]:find("shake%.lua$") then
  local H = dofile("tests/host.lua"); dofile("tests/harness.lua")(H)
  local list = programs(H)
  if arg[1] == "one" then
    local app, source, whole = make(H, list, tonumber(arg[2]))
    print("-- " .. app); print(source); print("-- " .. tostring(look(H, app, source, true) or in_its_place(H, app, whole, source))); os.exit(0)
  end
  local seconds, seed, now = tonumber(arg[1]), tonumber(arg[2]), assert(io.open(arg[3], "w"))
  local kinds, n, stop = {}, 0, os.time() + seconds
  while os.time() < stop do
    seed = seed + 1; n = n + 1
    now:seek("set"); now:write(("%-12d\n"):format(seed)); now:flush()      -- the one that is on, should this process die
    local app, source, whole = make(H, list, seed)
    local wrong = look(H, app, source, true) or in_its_place(H, app, whole, source)
    if wrong then
      local kind = wrong:gsub('"[^"]*"', '""'):gsub("`[^`]*`", "``"):gsub("%d+", "0")
      if not kinds[kind] or #source < #kinds[kind].source then kinds[kind] = { source = source, seed = seed, wrong = wrong, app = app } end
    end
  end
  print(("tried %d"):format(n))
  local bad = false
  for _, k in pairs(kinds) do bad = true; print(("FAULT %s\n  seed %d, app %s\n    %s"):format(k.wrong, k.seed, k.app, (k.source:gsub("\n", "\n    ")))) end
  os.exit(bad and 1 or 0)
end
local PLACED = 150                                                   -- of these 300 are given to one that runs
return { long = "longest", small = function(H)
  local list, r = programs(H), {}
  for i = 1, PLACED do
    local app, source, whole = make(H, list, 1000 + i)
    if app == "print" then app = "library" end
    r[app] = r[app] or {}
    r[app]["damaged " .. i], r[app]["whole " .. i] = source, whole
  end
  return r
end, main = function(H)
  local list, wrong = programs(H), nil
  for i = 1, 300 do
    local app, source = make(H, list, 1000 + i)
    local w = look(H, app, source, false)
    if w and not wrong then wrong = ("seed %d: %s"):format(1000 + i, w) end
  end
  H.check("300 damaged programs, only compiled", #list > 250 and not wrong, wrong or "there are only " .. #list .. " programs to damage")
  local count, first = { none = 0, taken = 0, ["turned down"] = 0 }, nil
  for i = 1, PLACED do
    local app, source, whole = make(H, list, 1000 + i)
    local w, how = in_its_place(H, app, whole, source)
    if how then count[how] = count[how] + 1 end
    if w and not first then first = ("seed %d: %s"):format(1000 + i, w) end
  end
  H.check("damaged programs in the place of one that runs", not first and count.taken > 20 and count["turned down"] > 50, first or ("%d taken, %d turned down"):format(count.taken, count["turned down"]))
end }
