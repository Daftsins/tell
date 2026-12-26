-- <lua> tests/bundle.lua <folder>     from the top folder: puts there all that luau.lua needs, with every program built ahead of time,
-- and files.js for the page web.html: the same files. It loads programs while it runs, so nothing is built for it.
-- The Lua files stand side by side in lua/, because Luau won't take a tests.lua next to a folder tests.
-- index.lua holds the files (sources, expected results, lists) and, for every app, which program became which built file.
local to = arg[1] or error("Bundle to which folder?", 0)
local H = dofile("tests/host.lua")
H.out = function() end
dofile("tests/harness.lua")(H)
local made = {}
local function write(path, text)
  local folder = to .. "/" .. (path:match("^(.*)/") or "")
  if not made[folder] then os.execute(("mkdir -p '%s'"):format(folder)); made[folder] = true end
  local f = assert(io.open(to .. "/" .. path, "wb")); f:write(text); f:close()
end

local index, files = { "return { files = {" }, {}
for _, path in ipairs(H.language()) do files[#files + 1] = path end
for _, path in ipairs(H.files("", ".md")) do files[#files + 1] = path end
for _, path in ipairs(H.files("tests", "")) do files[#files + 1] = path end
for _, ending in ipairs { ".lua", ".tell", ".txt", ".md" } do         -- all a suite can read. An app may have more: pictures, fonts, a window
  for _, path in ipairs(H.files("apps", ending)) do files[#files + 1] = path end
end
-- As bytes, since not every file is right UTF-8: each letter of these texts is one of them
local function bytes(s) return '"' .. s:gsub('[^ !#-%[%]-~]', function(c) return ("\\x%02x"):format(c:byte()) end) .. '"' end
local js = {}
for i, path in ipairs(files) do js[i] = ("[%s, %s]"):format(bytes(path), bytes(H.source(path))) end
write("files.js", "const FILES = [\n" .. table.concat(js, ",\n") .. "\n]\n")

for _, path in ipairs(files) do
  local text = H.source(path)
  if path:find("%.lua$") then write(path == "tests/luau.lua" and "luau.lua" or "lua/" .. path:gsub("/", "_"), text) end
  index[#index + 1] = ("{ %q, %q },"):format(path, text)
end

index[#index + 1] = "}, programs = {"
local n, seen, wrong = 0, {}, {}
local apps = {}                                                      -- each only once: the compiler reads it and changes nothing
local function known(app)
  if not apps[app] then local T = H.runtime(app); apps[app] = { T = T, marks = H.module("ready").marks(T) } end
  return apps[app]
end
local function build(app, name, source)
  if seen[app .. "\0" .. source] then return end
  seen[app .. "\0" .. source] = true
  local lua, line, text = H.compiler.compile(source, known(app).T.vocabulary)
  local how
  if lua then
    n = n + 1
    local program = { lua = lua, parts = H.module("sources").one(source), words = line.words, outside = line.outside, sound = line.sound }
    local ready = H.module("ready").text(known(app).T, program, known(app).marks)
    how = ("built = %q, lua = %q, ready = %d"):format("built/" .. n, lua, H.sum(ready)); write("built/" .. n .. ".lua", ready)
    if line.sound then                                               -- the Lua that plays it, and the C++, to compare
      how = how .. (", sound = %q, sound_lua = %q, cpp = %q"):format("built/sound" .. n, line.sound.lua, H.compiler.cpp(line.sound, "Echo"))
      write("built/sound" .. n .. ".lua", line.sound.lua)
    end
  else how = ("line = %d, text = %q"):format(line, text) end
  index[#index + 1] = ("{ app = %q, name = %q, source = %q, %s },"):format(app, name, source, how)
  if not lua and name:find("%.tell$") and not H.known[H.name(name)] then wrong[#wrong + 1] = ("FAIL %s  line %d: %s"):format(name, line, text) end
end
local with_files = {}                                                -- those that `use` others: only made ready, for the text alone is no whole program
for _, s in ipairs(H.suites()) do
  for _, p in ipairs(s.suite.ready or {}) do
    local name = "built/files" .. #with_files + 1
    with_files[#with_files + 1] = ("{ app = %q, source = %q, built = %q },"):format(p[1], p[2], name); write(name .. ".lua", H.made_ready(p[1], p[2], p[3]))
  end
  for app, list in pairs(s.suite.small or {}) do for name, source in pairs(list) do build(app, s.path .. ": " .. name, source) end end
end
for _, path in ipairs(files) do if path:find("%.tell$") then build(H.app_of(path), path, H.source(path)) end end
index[#index + 1] = "}, with_files = {" .. table.concat(with_files, "\n") .. "} }\n"
write("index.lua", table.concat(index, "\n"))
if #wrong > 0 then print(table.concat(wrong, "\n")); os.exit(1) end    -- a program nobody expects to be wrong, played by a test or not
