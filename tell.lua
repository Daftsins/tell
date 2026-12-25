-- Tell for a Lua that has files and can load text: programs are given as text, `use` brings others from the same
-- folder, and apps stand in the folder `apps` beside this file.
--   local tell = dofile("tell.lua")
--   local run = tell.open { apps = { "library" }, folder = ".", name = "first", hears = { ... } }     see host.lua
--   tell.compile(options, source)     the program ready to begin (`T.run` in runtime.lua says what is in it), with its
--                                     Lua as `lua` and all its lines as `whole`, with those it uses. Nothing is done
--                                     yet. Or nil, the line and the text of a mistake
--   tell.look(T, source, at, options)     the words that fit where somebody types: `at` bytes stand before the caret.
--                                     Gives { from = the bytes before the word that is typed, comes = does the list
--                                     come by itself, list = { { name, kind, help, example }, ... } }, the likeliest
--                                     first (compiler/suggest.lua has the kinds). T: a runtime with the apps
--   tell.typing(options)              the same as a function of `source, at`, which keeps the words of the apps
--   tell.split(path)                  the folder of a program and its name
--   tell.SECOND, tell.patience        see host.lua
--   tell.cpp(sound, name)             the C++ of a program that is a sound (its `sound`), see compiler/sound/to_cpp.lua
--   tell.version                      which Tell this is, see version.lua
local here = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") or "."
local function file(name) return dofile(here .. "/" .. name .. ".lua") end
local need = file("need")(file)
local compiler, limits, sources = need("compiler"), need("limits"), need("sources")
local files, host = need("files"), need("host")
local load_text = loadstring or load

-- `use "tools"` at the left edge: the lines of tools.tell go before the program's own, each file once. Gives all of it,
-- and whose the lines are (sources.lua). name: that of the program, so one that is used by what it uses comes only once
local function together(source, name, read)
  local all, parts, count, seen = {}, {}, 0, { [name or false] = true }
  local function fetch(other, from, at)                              -- its text, or nil and what is wrong
    local text, why = read(other .. ".tell")
    if text then return text end
    return nil, (from and ("In `%s`, line %d: "):format(from, at) or "")
      .. (why and ("`%s` can't be read: %s"):format(other, why)
        or ("There is no program called `%s` in this folder."):format(other))
  end
  local function add(from, text, asked)
    local lines = {}
    for l in (text:gsub("^\239\187\191", "") .. "\n"):gmatch("(.-)\r?\n") do
      lines[#lines + 1] = l
      local other = l:match('^[Uu][Ss][Ee]%s+"([^"]+)"%s*$') or l:match('^[Uu][Ss][Ee]%s+"([^"]+)"%s*%-%-.*$')
      if other then lines[#lines] = "" end
      if other and not seen[other] then
        seen[other] = true
        local s, wrong = fetch(other, from, #lines)
        if not s then return nil, asked or #lines, wrong end
        local ok, line, text = add(other, s, asked or #lines)
        if not ok then return nil, line, text end
      end
    end
    parts[#parts + 1] = { name = from, before = count, asked = asked }
    count = count + #lines
    all[#all + 1] = table.concat(lines, "\n")
    return true
  end
  local ok, line, wrong = add(nil, source)
  if not ok then return nil, line, wrong end
  return #parts == 1 and source or table.concat(all, "\n"), parts
end

-- The line of the Lua where there was too much for it. Lua 5.4 and 5.5 don't say where: then it is the first line that
-- is too much when it ends there
local function too_much_at(lua, said)
  local at = tonumber(said:match("^tell:(%d+):"))
  if at then return at end
  local ends, low = {}, 1
  for i in lua:gmatch("()\n") do ends[#ends + 1] = i end
  at = #ends
  while low < at do
    local half = math.floor((low + at) / 2)
    local _, e = load_text(lua:sub(1, ends[half]), "=tell")
    if e and not e:find("^tell:%d+:") then at = half else low = half + 1 end
  end
  return at
end
-- T: the runtime with the apps, for their words, and for telling a fault of Tell. options: `name` and `files`
local function load_program(T, source, options)
  local read = options.files and options.files.read or function() end
  local whole, parts, wrong = together(source, options.name, read)
  if not whole then return nil, parts, wrong end
  local shared = { shared = parts[#parts].before, where = function(...) return sources.where(parts, ...) end }
  local ok, lua, facts, text = pcall(compiler.compile, whole, T.vocabulary, shared)
  if not ok then return nil, 1, T.fault(tostring(lua)) end
  if not lua then return nil, sources.place(parts, facts, text) end
  local chunk, err = load_text(lua, "=tell")
  if not chunk then
    local below = too_much_at(lua, err) - 1
    -- it may stop just past the last line of a block
    while below > 0 and not T.line_of(facts.map, below) do below = below - 1 end
    return nil, sources.place(parts, T.line_of(facts.map, below) or 1,
      limits.too_much(err) and compiler.TOO_MUCH or T.fault(err))
  end
  local program = chunk()
  program.lua, program.parts, program.words, program.outside = lua, parts, facts.words, facts.outside
  program.sound, program.whole = facts.sound, whole
  return program
end
-- A program that is `use`d and can't be read is left out: the list has the words of all the others
local function look(T, source, at, options)
  local files = options.files
  local function read(name) return files and files.read(name) or "" end
  at = math.max(0, math.min(at, #source))
  local mark = source:match("^\239\187\191") or ""                   -- some editors put it at the very beginning
  source, at = source:sub(#mark + 1), math.max(0, at - #mark)
  local whole, parts = together(source, options.name, read)
  local head, before = source:sub(1, at), parts[#parts].before
  local line, typed = before + select(2, head:gsub("\n", "")) + 1, head:match("[^\n]*$")
  local rows, comes, letters = compiler.suggest(whole, line, typed, T.vocabulary,
    { shared = before, where = function(...) return sources.where(parts, ...) end })
  return { from = #mark + at - letters, comes = comes, list = rows or {} }
end

local function fetch_apps()                                          -- each file once: a new program needs them again
  return file("need")(function(path) local app = file("apps/" .. path); return function() return app end end)
end
local function with_files(options)
  local r = {}
  for k, v in pairs(options) do r[k] = v end
  r.files = r.files or files.at(r.folder or ".")
  return r
end
local function open(options)
  options = with_files(options)
  return host.open(options, fetch_apps(), function(T, source) return load_program(T, source, options) end)
end
local function compile(options, source)
  options = with_files(options)
  local hears = options.hears or {}
  local function hear(name, detail) if name == "bug" then (hears.bug or print)(detail) end end
  return load_program(host.runtime(options, fetch_apps(), hear), source, options)
end
local function typing(options)
  options = with_files(options)
  local T = host.runtime(options, fetch_apps())
  return function(source, at) return look(T, source, at, options) end
end
return { open = open, compile = compile, load = load_program, look = look, typing = typing,
  split = files.split, SECOND = host.SECOND, patience = host.patience, version = need("version"), cpp = compiler.cpp }
