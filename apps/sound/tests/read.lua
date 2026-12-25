-- What of a Tell program can be read in a finished build? For release.sh, on Lua 5.4, from the top folder:
--   read.lua NAME PROGRAM.tell BUILDS FRAMES KIND...     each KIND is a file NAME-KIND in BUILDS, and frame-KIND in FRAMES: the same library with no sound in it.
--                                                        What is in that one too says nothing, so it is left out, and told
-- --parts FOLDER, before all of that: the folder of a plugin with words made of C++ (plugin/make.lua)
-- Looked for, as bytes and in UTF-16, and capitals don't matter: each line, name, text and note of the program and of those it uses, each message it can tell
-- and each word of these, and what would say that Tell or Lua is in it. A word of 3 or 4 letters (SHORT) is only looked for as a text of its own: by chance
-- three given letters stand in every 40th file of 50 KB (2^24 / 2^3 for capitals), five in one of 700,000. One or two (NONE) can't be told from chance even
-- then: a 0, two given letters and a 0 are only four bytes, and builds are full of zeros. They aren't looked for, and that is told.
-- The app's own words (`knob`, `memory`) are looked for in all but the builds with -g, whose names are those of the header, like `knobs`.
local SHORT, NONE = 4, 2
local H = dofile("tests/host.lua")
dofile("tests/harness.lua")(H)
local parts                                                                     -- the folder of a plugin with words made of C++
if arg[1] == "--parts" then parts = arg[2]; table.remove(arg, 1); table.remove(arg, 1) end
local name, path, builds, frames = arg[1], arg[2], arg[3], arg[4]
local app = parts and dofile(parts .. "/words.lua").name or "sound"
local function runtime()
  local function fetch(file) return dofile((file:match("^(.*)/") == app and parts or "apps/" .. file:match("^(.*)/")) .. "/" .. file:match("[^/]*$") .. ".lua") end
  return H.module("host").runtime({ apps = { app } }, fetch, function(_, why) error(why, 0) end)
end

-- ---------------------------------------------------------------- what to look for
local wanted, seen, small = {}, {}, {}                                          -- { text, what it is, a word of the app }
local function want(text, what, app)
  text = text:match("^%s*(.-)%s*$"):lower()
  if text ~= "" and not text:find("^%p+$") and not seen[text] then
    seen[text] = true
    if #text <= NONE then small[#small + 1] = text else wanted[#wanted + 1] = { text = text, what = what, app = app } end
  end
end
local ours, theirs = {}, {}
for word in pairs(H.compiler.language) do ours[word] = true end
do
  local v = runtime().vocabulary
  for _, list in ipairs { v.words, v.values, v.settings, v.units } do for word in pairs(list) do theirs[word:lower()] = true end end
end
local function program(file, done)
  if done[file] then return end
  done[file] = true
  for line in (H.source(file) .. "\n"):gmatch("(.-)\r?\n") do
    want(line, "line")
    local code, note = line, nil
    for text in line:gmatch('"([^"]*)"') do want(text, "text") end
    code = code:gsub('"[^"]*"', " ")
    if code:find("%-%-") then code, note = code:match("^(.-)%-%-(.*)$") end
    if note then want(note, "note"); want(line:match("^(.-)%-%-"), "line") end
    for word in code:gsub("%f[%w_]%d[%w.]*", " "):gmatch("[%a_\128-\255][%w_\128-\255]*") do
      if not ours[word:lower()] then want(word, "name", theirs[word:lower()]) end
    end
    local other = line:match('^[Uu][Ss][Ee]%s+"([^"]+)"')
    if other then program(H.file("tell").split(file) .. "/" .. other .. ".tell", done) end
  end
end
program(path, {})
local tell = H.file("tell")
local folder, own = tell.split(path)
local made = assert(tell.load(runtime(), H.source(path), { files = H.file("files").at(folder), name = own }))
for _, why in ipairs(assert(load(made.sound.lua))().why) do
  want(why, "message")
  for word in why:gmatch("%a+") do want(word, "word of a message") end
end
for _, text in ipairs { "lua_", "luaL_", "Lua 5", ".lua", "tell sound", "every sample", "tuning build, not for giving away" } do want(text, "sign of Tell or Lua") end

-- ---------------------------------------------------------------- looking
local function wide(text) return (text:gsub(".", "%0\0")) end
-- loose: it may also be the end of another word. A linker puts `out` into the end of `layout`, so that is how it is in the frame
local function has(all, text, loose)
  if #text > SHORT or text:find("^lua") or text == ".lua" then return all:find(text, 1, true) ~= nil or all:find(wide(text), 1, true) ~= nil end
  local at = 0
  for _, form in ipairs { text, wide(text) } do
    local ends = form == text and "^[%z\n]" or "^%z"
    repeat
      at = all:find(form, at + 1, true)
      if at and (loose or at == 1 or all:find("^[%z\n _]", at - 1)) and all:find(ends, at + #form) then return true end
    until not at
    at = 0
  end
  return false
end
local function is_list(all)                                          -- the 25 words of Tell, each as a word of its own
  for word in pairs(H.compiler.language) do if not all:find("%f[%a]" .. word .. "%f[%A]") then return false end end
  return true
end
local wrong, left, names = {}, {}, 0
for _, w in ipairs(wanted) do w.told = w.what == "name" and not w.app end
for i = 5, #arg do
  local kind = arg[i]
  -- what `nm` shows stands beside each build
  local function of(where, who) return (H.source(("%s/%s-%s"):format(where, who, kind)) .. "\0\n" .. H.source(("%s/%s-%s.nm"):format(where, who, kind)) .. "\n"):lower() end
  local all, frame = of(builds, name), of(frames, "frame")
  for _, w in ipairs(wanted) do
    if not (w.app and kind:find("%-g$")) then
      if has(frame, w.text, true) then
        w.told = false
        if not left[w.text] then left[w.text] = true; left[#left + 1] = w.text end
      elseif has(all, w.text) then wrong[#wrong + 1] = ("%s: the %s `%s`"):format(kind, w.what, w.text) end
    end
  end
  if is_list(all) then wrong[#wrong + 1] = kind .. ": the 25 words of Tell" end
end
for _, w in ipairs(wanted) do if w.told then names = names + 1 end end
if names == 0 then wrong[#wrong + 1] = "it has no name that isn't in every build, so nothing is proven" end
if #small > 0 then table.sort(small); print("not looked for, as they are too short: " .. table.concat(small, ", ")) end
if #left > 0 then table.sort(left); print("left out, as they are in every build: " .. table.concat(left, ", ")) end
print(("release %s %s"):format(name, #wrong == 0 and "ok" or "FAIL " .. table.concat(wrong, " | ")))
os.exit(#wrong == 0 and 0 or 1)
