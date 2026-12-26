-- Reads a sound for a plugin: when it is built (make.lua), and in a tuning build after each save (tune.cpp).
--   local take = dofile("take.lua")(TOP, { "parts", ... })
-- TOP: the folder of Tell. Then the folders with words made of C++, see make.lua. A wrong one is thrown, as a text.
--   take.sound(path, source, read)   the program, as tell.lua gives it, with its `remarks`. Or nil, the line and the
--                                    text of a mistake, and its first and last wrong letter if they are known: bytes
--                                    from 1 in that line, as it was typed. No line: it isn't about one. read(name):
--                                    for what it `use`s, or its folder is asked
--   take.place(program, line, text)  a line of it, as the person has it, and the text
--   take.tuned(path, source)         the same as `sound`, as plain data for C++. A mistake: { line, text, from, to }
--   take.parts()                     each word made of C++: { made_of, header, struct, count }, count: of its values
--   take.colors()                    the names an editor draws in color, one on each line (kit/list.lua)
--   take.look(path, source, at)      the words that fit where somebody types, see `tell.look`. Runs nothing of it
--   take.low(name)                   a name as it is compared
return function(top, parts)
local need = dofile(top .. "/need.lua")(function(name) return dofile(top .. "/" .. name .. ".lua") end)
local tell, files, sources = dofile(top .. "/tell.lua"), need("files"), need("sources")

local names, app_at = {}, {}                                         -- the apps of the parts, beside Tell's own
for i, folder in ipairs(parts) do
  local app = dofile(folder .. "/words.lua")
  if type(app) ~= "table" or type(app.name) ~= "string" then
    error(folder .. "/words.lua has to give an app: "
      .. "return { name = ..., kit = 2, uses = { \"sound\" }, setup = ... }", 0)
  end
  names[i], app_at[app.name] = app.name, folder
end
if #names == 0 then names[1] = "sound" end

local function fetch(path)
  local app, file = path:match("^([^/]*)/(.*)$")
  return dofile((app_at[app] or top .. "/apps/" .. app) .. "/" .. file .. ".lua")
end
local function runtime(asked)
  local bug
  local function hear(what, detail) if what == "bug" then bug = tostring(detail) end end
  asked.apps = names
  local ok, T = pcall(need("host").runtime, asked, fetch, hear)
  if not ok then return nil, type(T) == "table" and T.text or tostring(T) end
  return T, function() return bug end
end
local function there(header)
  for _, folder in ipairs(parts) do if files.read(folder .. "/" .. header) then return true end end
  return false
end
local function sound(path, source, read)
  local folder, name = tell.split(path)
  local asked = { folder = folder, name = name, files = read and { read = read } or files.at(folder) }
  local T, bug = runtime(asked)
  if not T then return nil, nil, bug end
  local program, line, text, from, to = tell.load(T, source, asked)
  if bug() then return nil, nil, bug() end
  if not program then return nil, line or 1, text, from, to end
  if not program.sound then return nil, 1, "This is no sound: it has no line `every sample` with lines under it." end
  for _, x in ipairs(program.sound.parts) do                         -- said here, or it is a long tale of the compiler
    if not there(x.header) then
      return nil, nil, ("There is no %s in %s."):format(x.header, table.concat(parts, " or ")) end
  end
  return program
end
local function place(program, line, text) return sources.place(program.parts, line, text) end
local function low(name) return name:lower() end

-- { line, text, from, to }, or { lua, whole, knobs = { name, low, kind, start, line },
-- remarks = { line, text, from, to } }. used: what it `use`s,
-- { path, text } for each, also in a mistake. No text: there is no such file
local function tuned(path, source)
  local folder, used = tell.split(path), {}
  local disk = files.at(folder)
  local program, line, text, from, to = sound(path, source, function(name)
    local s, why = disk.read(name)
    used[#used + 1] = { path = (name:find("^/") and "" or folder .. "/") .. name, text = s }
    return s, why
  end)
  if not program then return { line = line or 0, text = text, from = from, to = to, used = used } end
  local knobs = {}
  for i, k in ipairs(program.sound.knobs) do
    knobs[i] = { name = k.name, low = low(k.name), kind = k.kind, start = k.start,
      line = place(program, k.line, "") }
  end
  return { lua = program.sound.lua, whole = program.whole, knobs = knobs, remarks = program.remarks, used = used }
end

local function vocabulary()
  local T, why = runtime({})
  if not T then error(why, 0) end
  return T
end
local words                                                          -- those of the parts too, loaded once
local function look(path, source, at)
  words = words or vocabulary()
  local folder, name = tell.split(path)
  return tell.look(words, source, at, { files = files.at(folder), name = name })
end
local function made_of_parts()
  local r, seen, words = {}, {}, vocabulary().vocabulary.words
  for _, name in ipairs(need("kit/list").sorted(words)) do
    local w = words[name]
    if w.made_of and not seen[w.made_of] then
      local header, struct = w.made_of:match("^(%S+) (%S+)$")
      seen[w.made_of] = true
      r[#r + 1] = { made_of = w.made_of, header = header, struct = struct, count = #w.takes }
    end
  end
  return r
end
return { sound = sound, place = place, tuned = tuned, parts = made_of_parts, look = look, low = low, tell = tell,
  files = files,
  colors = function() return need("kit/list").colors(vocabulary()) end }
end
