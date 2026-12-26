-- the tests on a Lua that has files, from the top folder:
--   <lua> tests/host.lua main|long|longest|chance|hosted|slips [apps/NAME]     all of it in six parts (`long`, `longest`, `chance` and `hosted`: the suites that take long), or only what belongs to that app
--   <lua> tests/host.lua main tests/names           only that one of Tell's own
--   <lua> tests/host.lua slips some.tell some.lua   which spelling slips get through
--   <lua> tests/host.lua record d/1_fizz            writes down what a program does now. Read it against the task before you believe it.
-- bundle.lua uses it too, for the files.
local H = { out = print }
local function read(path) local f = io.open(path, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
function H.source(path) return read(path) or error("There is no file " .. path, 0) end
H.expected = read
function H.files(folder, ending)                                     -- everything in it that ends like this, in order. "": only what lies at the top
  local r, find = {}, folder == "" and "find * -maxdepth 0 -type f" or ("find '%s' -type f 2>/dev/null"):format(folder)
  local p = io.popen(find .. " | LC_ALL=C sort")
  for l in p:lines() do if l:sub(-#ending) == ending or ending == "" then r[#r + 1] = l end end
  p:close(); return r
end
local kept = {}
function H.file(path) if kept[path] == nil then kept[path] = dofile(path .. ".lua") end return kept[path] end
H.load = loadstring or load
function H.make(T, source, options) return H.file("tell").load(T, source, options) end
local function made(app, source)
  local lua, facts, text = H.compiler.compile(source, H.vocabulary(app))
  return assert(lua, text), facts
end
function H.sound(app, source)                                         -- what the made Lua of a sound gives, loaded
  local _, facts = made(app, source)
  return assert(H.load(assert(facts.sound, "this is no sound").lua, "=sound"))()
end
function H.program(app, source) return assert(H.load(made(app, source), "=tell"))() end
function H.made_ready(app, source, files)                            -- its text
  local T = H.runtime(app)
  local program, line, text = H.file("tell").load(T, source, { files = files and { read = function(name) return files[name] end } })
  return H.module("ready").text(T, program or error(("line %s: %s"):format(tostring(line), text), 0))
end
function H.ready(app, source, files) return assert(H.load(H.made_ready(app, source, files), "=ready"))() end
function H.from_file(app, source)
  local path = os.tmpname()
  local f = assert(io.open(path, "wb")); f:write((made(app, source))); f:close()
  local program = dofile(path); os.remove(path); return program
end
if not arg[0]:find("host%.lua$") then return H end

local part, rest = arg[1], arg[2]
local only = rest and (rest:match("^apps/([^/]+)/?$") or part == "main" and rest:match("^tests/[%w_]+$"))
if part == "record" then
  H.record = rest or error("Record which one? For example: record d/1_fizz", 0)
  local wrote
  function H.write(path, text)
    if read(path) then error(path .. " is there already. An expected result only changes when a person takes it away first.", 0) end
    os.execute(("mkdir -p '%s'"):format(path:match("^(.*)/")))
    local f = assert(io.open(path, "wb")); f:write(text); f:close(); wrote = path
  end
  H.out = function() end
  dofile("tests/harness.lua")(H).run("main")
  print(wrote and "wrote " .. wrote or "Nothing written: " .. H.record .. " has a result already, doesn't run, or doesn't exist.")
  os.exit(wrote and 0 or 1)
elseif part == "slips" and rest and not only then
  dofile("tests/harness.lua")(H)
  H.module("tests/slips")(H, { name = "these", paths = { (table.unpack or unpack)(arg, 2) } })
  os.exit(0)
elseif part ~= "main" and part ~= "long" and part ~= "longest" and part ~= "chance" and part ~= "hosted" and part ~= "slips" or rest and not only then print("Say what to run: main, long, longest, chance, hosted, slips or record"); os.exit(1) end
H.list = arg[3] == "list"
os.exit(dofile("tests/harness.lua")(H).run(part, only) and 0 or 1)
