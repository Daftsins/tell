-- All of Tell for whoever hands over its files: from a disk (tell.lua), from inside of another program, or out of a
-- table. Give `inside` a function, and it gives what `dofile("tell.lua")` gives (tell.lua says what is in that). It
-- touches no disk and asks for nothing of Lua that is about files.
--   local tell = inside(get)
--   get(name)    a file of Tell or of an app by its name without `.lua`: "need", "compiler/pieces", "apps/bells/words".
--                It gives the text of the file, or, where Lua can't load a text, what the file gives. Each is asked for
--                when it is needed: those of the compiler only if there is something to read.
-- files_at(folder), if there is one: the files of that folder in the shape of files.lua, for a host that brings none
return function(get, files_at)
local load_text = loadstring or load
local function file(name)
  local text = get(name)
  if text == nil then error(("Tell needs its file `%s`, and the function it was given has none."):format(name), 0) end
  if type(text) ~= "string" or not load_text then return text end
  local chunk, why = load_text(text, "=" .. name .. ".lua")
  if not chunk then error(why, 0) end
  return chunk()
end
local new_need = file("need")
local need = new_need(file)
local limits, sources, files, host = need("limits"), need("sources"), need("files"), need("host")
local ready, version, typed_texts = need("ready"), need("version"), need("typed_texts")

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
    local lines, bare, marks = {}, text:gsub("^\239\187\191", "")
    for l in (bare .. "\n"):gmatch("(.-)\r?\n") do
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
    parts[#parts + 1] = { name = from, before = count, asked = asked, mark = marks > 0 or nil }
    count = count + #lines
    all[#all + 1] = table.concat(lines, "\n")
    return true
  end
  local ok, line, wrong = add(nil, source)
  if not ok then return nil, line, wrong end
  return #parts == 1 and source or table.concat(all, "\n"), parts
end

-- What Lua calls each text that is loaded: `tell`, `tell2`. A program that was replaced may still have lines that go
-- on, and by this name a trace says whose line it means
local loaded = 0
local function next_name()
  loaded = loaded + 1
  return loaded == 1 and "tell" or "tell" .. loaded
end
-- The line of the Lua where there was too much for it. Lua 5.4 and 5.5 don't say where: then it is the first line that
-- is too much when it ends there. name: what this text is called
local function too_much_at(lua, said, name)
  local mark = "^" .. name .. ":(%d+):"
  local at = tonumber(said:match(mark))
  if at then return at end
  local ends, low = {}, 1
  for i in lua:gmatch("()\n") do ends[#ends + 1] = i end
  at = #ends
  while low < at do
    local half = math.floor((low + at) / 2)
    local _, e = load_text(lua:sub(1, ends[half]), "=" .. name)
    if e and not e:find(mark) then at = half else low = half + 1 end
  end
  return at
end
-- What the compiler makes of a program, and `run`, if this Lua can load that. Or nil, the line and the text of a
-- mistake, and the first and last wrong letter if they are known.
-- `cards`, if an app says `puts` or `saves`: with which values each thing at the left edge begins, or only the program,
-- and `taught`: the words of each.
-- T: the runtime with the apps, for their words, and for telling a fault of Tell. options: `name` and `files`
local function compiled(T, source, options)
  local compiler, read = need("compiler"), options.files and options.files.read or function() end
  local whole, parts, wrong = together(source, options.name, read)
  if not whole then return nil, parts, wrong end
  local shared = { shared = parts[#parts].before, where = function(...) return sources.where(parts, ...) end }
  local ok, lua, facts, text = limits.through(pcall(compiler.compile, whole, T.vocabulary, shared))
  if not ok then return nil, 1, T.fault(tostring(lua)) end
  if not lua then return nil, sources.place(parts, facts, text) end
  local at, wrong_text, from, to = typed_texts(T, facts.typed, parts)
  if at then return nil, at, wrong_text, from, to end
  local program = { lua = lua, whole = whole, map = facts.map, parts = parts, words = facts.words,
    outside = facts.outside, sound = facts.sound, cards = facts.cards,
    taught = facts.taught }
  program.remarks, program.once = sources.remarks(parts, facts.remarks)
  for _, all in ipairs { facts.cards or {}, facts.taught or {} } do for _, rows in pairs(all) do
    for _, x in ipairs(rows) do x.line, x.file = sources.letters(parts, x.line) end end end
  if not load_text then return program end
  local name = next_name()
  local chunk, err = load_text(lua, "=" .. name)
  if not chunk then
    local below = too_much_at(lua, err, name) - 1
    -- it may stop just past the last line of a block
    while below > 0 and not T.line_of(facts.map, below) do below = below - 1 end
    return nil, sources.place(parts, T.line_of(facts.map, below) or 1,
      limits.too_much(err) and compiler.TOO_MUCH or T.fault(err))
  end
  local made = chunk()
  program.run, program.blocks = made.run, made.blocks
  return program
end
local function load_program(T, source, options)
  local program, line, text, from, to = compiled(T, source, options)
  if program and not program.run then
    error("This Lua can't load a text, so it only starts a program that was made ready.", 0) end
  return program, line, text, from, to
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
  local rows, comes, letters = need("compiler").suggest(whole, line, typed, T.vocabulary,
    { shared = before, where = function(...) return sources.where(parts, ...) end })
  return { from = #mark + at - letters, comes = comes, list = rows or {} }
end


local function fetch_apps()                                          -- each file once: a new program needs them again
  return new_need(function(path) local app = file("apps/" .. path); return function() return app end end)
end
local function with_files(options)
  local r = {}
  for k, v in pairs(options) do r[k] = v end
  r.files = r.files or files_at and files_at(r.folder or ".")
  return r
end
local function open(options)
  options = with_files(options)
  return host.open(options, fetch_apps(), function(T, source) return load_program(T, source, options) end)
end
local function runtime(options)                                      -- one that is only asked about its words
  local hears = options.hears or {}
  local function hear(name, detail) if name == "bug" then (hears.bug or print)(detail) end end
  return host.runtime(options, fetch_apps(), hear)
end
local function compile(options, source)
  options = with_files(options)
  return load_program(runtime(options), source, options)
end
local function make_ready(options, source)
  options = with_files(options)
  local T = runtime(options)
  local program, line, text, from, to = compiled(T, source, options)
  if not program then return nil, line, text, from, to end
  return ready.text(T, program), program.remarks
end
local function typing(options)
  options = with_files(options)
  local T = host.runtime(options, fetch_apps())
  return function(source, at) return look(T, source, at, options) end
end
return { open = open, compile = compile, ready = make_ready, load = load_program, look = look, typing = typing,
  split = files.split, SECOND = host.SECOND, patience = host.patience, version = version,
  cpp = function(...) return need("compiler").cpp(...) end }
end
