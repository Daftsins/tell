-- damages programs in one or two places and looks at what Tell does then: it may say no, but never throw, hang or talk Lua.
-- As a suite it only compiles 300 of them, always the same. By hand it also runs them: bash tests/shake.sh [seconds], or one again:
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
local function programs(H)                                           -- { app, source } of all there are
  local r = {}
  for _, folder in ipairs { "apps", "tests" } do for _, path in ipairs(H.files(folder, ".tell")) do r[#r + 1] = { H.app_of(path), H.source(path) } end end
  for _, path in ipairs(H.files("tests/small", ".lua")) do for _, c in ipairs(H.module((path:gsub("%.lua$", "")))) do r[#r + 1] = { "print", c[2] } end end
  return r
end
local function make(H, list, seed)
  local random = H.seeded(seed)
  for _ = 1, 5 do random() end                                       -- seeds side by side begin alike
  local p = list[random(#list)]
  return p[1], damage(p[2], random)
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
if arg and arg[0] and arg[0]:find("shake%.lua$") then
  local H = dofile("tests/host.lua"); dofile("tests/harness.lua")(H)
  local list = programs(H)
  if arg[1] == "one" then
    local app, source = make(H, list, tonumber(arg[2]))
    print("-- " .. app); print(source); print("-- " .. tostring(look(H, app, source, true))); os.exit(0)
  end
  local seconds, seed, now = tonumber(arg[1]), tonumber(arg[2]), assert(io.open(arg[3], "w"))
  local kinds, n, stop = {}, 0, os.time() + seconds
  while os.time() < stop do
    seed = seed + 1; n = n + 1
    now:seek("set"); now:write(("%-12d\n"):format(seed)); now:flush()      -- the one that is on, should this process die
    local app, source = make(H, list, seed)
    local wrong = look(H, app, source, true)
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
return { main = function(H)
  local list, wrong = programs(H), nil
  for i = 1, 300 do
    local app, source = make(H, list, 1000 + i)
    local w = look(H, app, source, false)
    if w and not wrong then wrong = ("seed %d: %s"):format(1000 + i, w) end
  end
  H.check("300 damaged programs, only compiled", #list > 250 and not wrong, wrong or "there are only " .. #list .. " programs to damage")
end }
