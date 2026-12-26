-- the tests on Luau, in the folder bundle.lua makes:  luau luau.lua -a main|long|longest|chance|hosted|slips [apps/NAME]
-- The Luau inside apps can't load text, so every program was built ahead of time and comes in with `require`.
local part, rest = ...
local index = require("./index")
local H, files, programs, paths = { out = print }, {}, {}, {}
for i, f in ipairs(index.files) do files[f[1]], paths[i] = f[2], f[1] end
for _, p in ipairs(index.programs) do programs[p.app .. "\0" .. p.source] = p end

function H.source(path) return files[path] or error("There is no file " .. path .. " in the bundle", 0) end
function H.expected(path) return files[path] end
function H.file(path) return require("./lua/" .. path:gsub("/", "_")) end
H.files = H.file("tests/listed")(paths)
local function known(app, source) return programs[app .. "\0" .. source] or error("bundle.lua didn't build this program:\n" .. source, 0) end
function H.make(T, source, _, app)
  local p = known(app or T.vocabulary.apps[#T.vocabulary.apps], source)
  if not p.built then return nil, p.line, p.text end
  -- what inside.lua does with a program it has compiled
  local _, facts = H.compiler.compile(source, T.vocabulary)
  local line, text, from, to = H.module("typed_texts")(T, facts.typed, H.module("sources").one(source))
  if line then return nil, line, text, from, to end
  local ready, program = H.module("ready"), require("./" .. p.built)
  local wrong = ready.wrong(program, ready.marks(T))                 -- made on another Lua, and the words are the same here
  if wrong then error(p.name .. ": " .. wrong, 0) end
  local r = {}
  for k, v in pairs(program) do r[k] = v end
  r.remarks, r.once = H.module("sources").remarks(program.parts, facts.remarks)      -- one that was made ready has none, and this stands for the text
  return r
end
function H.ready(app, source, files)
  if not files then return require("./" .. known(app, source).built) end
  for _, p in ipairs(index.with_files) do if p.app == app and p.source == source then return require("./" .. p.built) end end
  error("bundle.lua didn't make this program ready:\n" .. source, 0)
end
function H.program(app, source) return require("./" .. known(app, source).built) end
function H.sound(app, source) return require("./" .. known(app, source).sound) end
H.from_file = H.program                                              -- here they all come from files

local only = rest and rest:match("^apps/([^/]+)/?$")
if part ~= "main" and part ~= "long" and part ~= "longest" and part ~= "chance" and part ~= "hosted" and part ~= "slips" or rest and not only then error("Say what to run: main, long, longest, chance, hosted or slips", 0) end
H.file("tests/harness")(H)
local fine = H.run(part, only)
if part == "main" then                                               -- the compiler makes the same here, letter by letter
  local n, apps, ready = 0, {}, H.module("ready")
  for _, p in ipairs(index.programs) do if not only or p.app == only then
    if not apps[p.app] then local T = H.runtime(p.app); apps[p.app] = { T = T, marks = ready.marks(T) } end
    local app = apps[p.app]
    local lua, line, text = H.compiler.compile(p.source, app.T.vocabulary)
    local same
    if p.sound then same = lua ~= nil and line.sound.lua == p.sound_lua and H.compiler.cpp(line.sound, "Echo") == p.cpp
    elseif p.built then same = lua ~= nil and lua == p.lua else same = lua == nil and line == p.line and text == p.text end
    -- and so is all of it when it is made ready: also the marks of the words
    if same and lua then
      local program = { lua = lua, parts = H.module("sources").one(p.source), words = line.words, outside = line.outside, sound = line.sound }
      same = H.sum(ready.text(app.T, program, app.marks)) == p.ready
    end
    if same then n = n + 1 else fine = false; print(("FAIL %s  Luau turns it into something else%s"):format(p.name, text and (": line %d: %s"):format(line, text) or "")) end
  end end
  if n == 0 then fine = false; print("FAIL texts  nothing was compared") end
  print(("texts: %d programs become the same Lua on Luau"):format(n))
end
if not fine then error("something failed", 0) end
