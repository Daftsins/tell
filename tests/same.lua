-- the three steps of same.sh, which says what they are for:
--   <lua> same.lua record main|long|longest|chance|hosted|slips OUT    in the folder of the old Tell: runs its suites, and keeps each program its compiler gets, and the answer
--   <lua> same.lua answer IN OUT                         in the folder of the new Tell: what differs, each program with this Tell's own app of that name
--   <lua> same.lua check LIST FILE NAME IN...            holds what differs against LIST ("" for none). FILE: writes all of it there ("" for not)
local step = arg[1]
local MORE = 9                                                       -- rounds of damaged programs besides the suite's own: 300 each
local unpack = table.unpack or unpack
local function write(path, text) local f = assert(io.open(path, "wb")); f:write(text); f:close() end

-- plain data as text in Lua, and nothing if there is a function or a table with a nature of its own in it
local function data(v)
  if type(v) == "string" then return ("%q"):format(v) end
  if type(v) ~= "table" then return type(v) ~= "function" and tostring(v) or nil end
  if getmetatable(v) then return nil end
  local r = {}
  for k, x in pairs(v) do
    local s = data(x); if not s then return nil end
    r[#r + 1] = "[" .. data(k) .. "]=" .. s
  end
  table.sort(r)
  return "{" .. table.concat(r, ",") .. "}"
end
local function keep(path, list)                                      -- each a function of its own: Lua 5.1 takes only so much in one
  local r = { "local r = {}" }
  for i, x in ipairs(list) do r[i + 1] = "r[#r + 1] = (function() return " .. data(x) .. " end)()" end
  r[#r + 1] = "return r"
  write(path, table.concat(r, "\n"))
end
-- What the compiler gets for an app: its vocabulary. In a Tell from before 2026-12-24 that was the runtime with all of it in it, under
-- other names, and a suite may have handed over such a table of its own: `bare`
local function brought(H, app)
  if H.vocabulary then return H.vocabulary(app) end
  return H.with(H.module("runtime")(), app)
end
local function app_name(v) return v.app or v.apps and v.apps[#v.apps] end
local function in_new_names(v)
  if v.props then
    if next(v.names) or next(v.props) then error("same.lua: a table of a suite has values or settings in it, in the old shape", 0) end
    v.values, v.settings, v.names, v.props = {}, {}, nil, nil
  end
  v.hints, v.given_hints = v.hints or {}, v.given_hints or {}
  return v
end
local function answer(ok, lua, line, text)                           -- as one text
  if not ok then return "it throws: " .. (type(lua) == "table" and tostring(lua.text) or tostring(lua):gsub("^[^%s]*:%d+: ", "")) end
  return lua or ("line %s: %s"):format(tostring(line), tostring(text))
end

if step == "record" then
  local part, to = arg[2], arg[3]
  local list, seen, plain, H = {}, {}, dofile, nil
  local found = {}                                                   -- can this Tell get that app by its name? A suite may have made it up for one check
  local function by_name(name)
    if found[name] == nil then found[name] = pcall(brought, H, name) end
    return found[name]
  end
  local function record(compile)
    return function(source, app, files)
      local r = { compile(source, app, files) }                      -- one that throws gets an app that is wrong on purpose: that is no program
      -- which app: its name, or all of it if it is a plain table
      local name = app_name(app)
      local bare = not name and (data(app) or error("same.lua: a program goes to the compiler with an app that has no name", 0)) or nil
      local shared = files and files.shared or app.shared
      local key = ("%s\0%s\0%s"):format(tostring(name or bare), tostring(shared), source)
      if not seen[key] and (bare or by_name(name)) then seen[key] = true; list[#list + 1] = { app = name, bare = bare, shared = shared, source = source, was = answer(true, unpack(r, 1, 3)) } end
      if r[1] and r[2] == nil then return r[1] elseif r[1] then return r[1], r[2] end
      return nil, r[2], r[3]
    end
  end
  local words = data(plain("language.lua"))
  -- One without the doubts, on purpose (tests/taken.lua), says less than this Tell: `scoer` is told. So the real one is asked about its programs
  local BARE = { words = {}, values = {}, settings = {}, units = {}, hints = {}, given_hints = {} }
  -- Since 1.2 a doubt is a remark and refuses nothing. So one without them takes that program and remarks nothing
  local function no_doubts(compile)
    local ok, lua, facts = pcall(compile, "score = 1\nscoer = 1\nn = score", BARE)
    return ok and lua ~= nil and #(facts.remarks or {}) == 0
  end
  function dofile(path)                                              -- every compiler anybody loads
    local file = plain(path)
    if not path:find("compiler%.lua$") then return file end
    return function(need)
      if data(need("language")) ~= words then return file(need) end  -- another language on purpose (tests/word.lua): nothing to compare
      local r = {}; for k, v in pairs(file(need)) do r[k] = v end; 
      local own = r.compile
      r.compile = no_doubts(own) and function(...) H.compiler.compile(...); return own(...) end or record(own)
      return r
    end
  end
  arg = { [0] = "same.lua" }
  H = plain("tests/host.lua")
  H.out = function(l) if l:find("^FAIL") then print("in the old Tell: " .. l) end end
  function H.tell() return dofile("tell.lua") end
  plain("tests/harness.lua")(H)
  local fine = H.run(part)
  if part == "main" then
    for _, folder in ipairs { "apps", "tests" } do for _, path in ipairs(H.files(folder, ".tell")) do
      H.compiler.compile(H.source(path), brought(H, H.app_of(path)))
    end end
    local seeded = H.seeded
    for round = 1, MORE do
      H.seeded = function(s) return seeded(s + round * 1000) end
      H.module("tests/shake").main(H)
    end
  end
  keep(to, list)
  os.exit(fine and #list > 0 and 0 or 1)
elseif step == "answer" then
  local from, to = arg[2], arg[3]
  arg = { [0] = "same.lua" }
  local H = dofile("tests/host.lua")
  H.out = print
  dofile("tests/harness.lua")(H)
  H.suites()                                                         -- so their stand-ins are there
  local apps, differs = {}, {}
  local function app_for(p)                                          -- the compiler only reads it, so one is enough
    if p.bare then return true, in_new_names((loadstring or load)("return " .. p.bare)()) end
    if not apps[p.app] then apps[p.app] = { pcall(brought, H, p.app) } end
    return unpack(apps[p.app], 1, 2)
  end
  local list = dofile(from)
  for _, p in ipairs(list) do
    local there, app = app_for(p)
    local now = there and answer(pcall(H.compiler.compile, p.source, app, p.shared and { shared = p.shared } or nil))
      or "this Tell has no such app: " .. tostring(app)
    if now ~= p.was then differs[#differs + 1] = { app = p.app or "a plain table", source = p.source, was = p.was, now = now } end
  end
  keep(to, { { count = #list, differs = differs } })
  os.exit(0)
end

-- LIST: for each program five marks, each on a line of its own, and what belongs to it under it. One more, `on`, if it differs on some
-- Luas only: their names, with a comma between
local MARKS = { "app", "program", "before", "after", "on", "cause" }
local FIELD = { app = "app", program = "source", before = "was", after = "now", on = "on", cause = "cause" }
local function shown(e)
  local r = {}
  for _, m in ipairs(MARKS) do if m ~= "on" or e.on then r[#r + 1] = "==== " .. m .. "\n" .. (e[FIELD[m]] or "") .. "\n" end end
  return table.concat(r)
end
local function read_list(text)
  local r, e, field = {}, nil, nil
  for l in text:gmatch("(.-)\n") do
    local m = l:match("^==== (%a+)$")
    if m == "app" then e = {}; r[#r + 1] = e end
    if m and FIELD[m] then field = FIELD[m]
    elseif e then e[field] = e[field] and e[field] .. "\n" .. l or l end
  end
  return r
end
local function key(e) return e.app .. "\0" .. e.source end
local function read(path)
  if path == "" then return {} end
  local f = io.open(path, "rb"); if not f then return nil end
  local s = f:read("*a"); f:close(); return read_list(s)
end

local LIST, FILE = arg[2], arg[3]
local listed, bad = {}, false
for _, e in ipairs(read(LIST) or error("There is no list " .. LIST, 0)) do listed[key(e)] = e end
local before = {}                                                    -- a cause somebody wrote stays, as long as both texts do
for _, e in ipairs(FILE ~= "" and read(FILE) or {}) do before[key(e)] = e end
local all, all_order, i, luas = {}, {}, 4, 0
while arg[i] do
  local name, count, there, new = arg[i], 0, {}, {}
  i = i + 1; luas = luas + 1
  local function here(e) return not e.on or (", " .. e.on .. ","):find(", " .. name .. ",", 1, true) ~= nil end
  while arg[i] and arg[i]:find("^/") do                              -- the files of this Lua
    local got = dofile(arg[i])[1]
    count = count + got.count
    for _, d in ipairs(got.differs) do
      local k, l = key(d), listed[key(d)]
      if not all[k] then all[k] = d; all_order[#all_order + 1] = d; d.names = {} end
      if not there[k] then table.insert(all[k].names, name) end
      if not there[k] and not (l and here(l) and l.was == d.was and l.now == d.now and (l.cause or "") ~= "") then new[#new + 1] = d end
      there[k] = true
    end
    i = i + 1
  end
  local n = 0; for _ in pairs(there) do n = n + 1 end
  print(("%s: %d programs, %d differ, %d of them without a cause in the list"):format(name, count, n, #new))
  if count == 0 then bad = true; print("FAIL " .. name .. ": nothing was compared") end
  if #new > 0 and not bad then for j = 1, #new do
    if j <= 10 then io.write(shown(new[j])) else print(("and app %s: %s"):format(new[j].app, new[j].source:gsub("\n.*", " ..."))) end
  end end
  if #new > 0 then bad = true end
  for k, e in pairs(listed) do if here(e) and not there[k] then
    bad = true; print(("FAIL %s: this stands in the list and doesn't differ:\n%s"):format(name, shown(e))) end end
end
if FILE ~= "" then
  local r = {}
  for j, d in ipairs(all_order) do
    local b = before[key(d)]
    if #d.names < luas then d.on = table.concat(d.names, ", ") end
    if b and b.was == d.was and b.now == d.now then d.cause = b.cause end
    r[j] = shown(d)
  end
  write(FILE, table.concat(r))
  assert(#read(FILE) == #all_order, "a program has a mark of the list in it")
  print(("wrote %d to %s"):format(#all_order, FILE))
end
os.exit(bad and 1 or 0)
