#!/bin/bash
# all of Tell in a process that has only what KIT.md says Tell needs of Lua, on four Luas side by side. Takes some 2 s. Ends with 1 if anything is wrong.
# The files are read first. Then every global goes away, and whoever asks for one gets it only if it is on the list: anything else is an error with its name.
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
find . -name '*.lua' -maxdepth 1 | sed 's|^\./||' > "$D/files"; find compiler kit apps -name '*.lua' >> "$D/files"
find apps tests/plain -name '*.tell' | LC_ALL=C sort > "$D/programs"
cat > "$D/bare.lua" <<'LUA'
local files, programs, bare = {}, {}, {}
local function read(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
for path in io.lines(arg[1] .. "/files") do files[path:gsub("%.lua$", "")] = read(path) end
for path in io.lines(arg[1] .. "/programs") do programs[#programs + 1] = { path, read(path) } end
-- { Lua: which of its globals }: all have to be asked for, and nothing else may be
local NEEDS = "coroutine error getmetatable ipairs math next os pairs pcall print rawget rawset select setmetatable string table tonumber tostring type xpcall"
local OF_OS = "clock date time"
local TEXTS = _VERSION == "Lua 5.1" and "loadstring" or "load"
local MAY_MISS = { debug = true, load = true, loadstring = true, unpack = true }      -- asked for, and it goes without them
local page = read("KIT.md")
local write, exit, out = io.write, os.exit, {}
local function say(s) out[#out + 1] = s end

local real, asked, os_asked, may = {}, {}, {}, {}
for w in (NEEDS .. " " .. TEXTS):gmatch("%S+") do may[w] = true end
if not table.unpack then may.unpack = true end
local pairs, setmetatable, error, rawset, tostring, pcall, type, sort, concat, next = pairs, setmetatable, error, rawset, tostring, pcall, type, table.sort, table.concat, next
local all_of_them = _G
for k, v in pairs(all_of_them) do real[k] = v end
for k in pairs(real) do all_of_them[k] = nil end
real.print = function() end                                          -- what nobody hears is printed: not here
local os_only = setmetatable({}, { __index = function(_, k) os_asked[k] = true; return (" " .. OF_OS .. " "):find(" " .. k .. " ", 1, true) and real.os[k] or error("Tell asked for os." .. k, 2) end })
setmetatable(all_of_them, { __index = function(_, k)
  if may[k] then asked[k] = true; if k == "os" then return os_only end return real[k] end
  if MAY_MISS[k] then return nil end
  return error("Tell asked for the global " .. tostring(k), 2)
end, __newindex = function(_, k) error("Tell gave a value to the global " .. tostring(k), 2) end })

local bad, played = 0, 0
local function check(name, ok, why) if not ok then bad = bad + 1; say("FAIL " .. name .. ": " .. tostring(why)) end end
local function try(name, fn) local ok, why = pcall(fn); check(name, ok, type(why) == "table" and why.text or why) end
local no_compiler = false
local function get(name) if no_compiler and name:find("^compiler") then return nil end return files[name] end
try("all of Tell", function()
  local start = real.assert((real.loadstring or real.load)(files.inside, "=inside.lua"))()
  local tell = start(get)
  local function play(app, source, tell)
    local run = tell.open { apps = { app }, hears = { bug = function(detail) error(detail, 0) end,
      problem = function() end } }
    local ok, line, text = run:start(source)
    if not ok then return nil, text end
    if run.events.answer then run:send("answer", "5") end
    for _ = 1, 40 do run:step(); if run.offers.picture then run:look("picture") end end
    run:stop()
    return true
  end
  local ready = start(function(name) if name:find("^compiler") then error("asked for " .. name, 0) end return files[name] end)
  local load_text = real.loadstring or real.load
  for _, p in real.ipairs(programs) do
    local app, source = p[1]:match("^apps/([^/]+)/") or "library", p[2]
    try(p[1], function()
      local text = tell.ready({ apps = { app }, hears = { bug = function(detail) error(detail, 0) end } }, source)            -- one that slips is no matter here: its message is made too
      if not text then return end
      real.assert(play(app, source, tell)); real.assert(play(app, load_text(text, "=ready")(), ready))
      played = played + 1
    end)
  end
  try("mistakes, all told", function()
    local run = tell.open { apps = { "library" } }                   -- nobody hears it, so it is printed
    real.assert(run:start('print clock.year\nx = 1 / 0'))
    tell.typing { apps = { "games" } }("cat\n  mo", 8)
    local sound = tell.compile({ apps = { "sound" } }, "every sample\n  sound *= 0.5").sound
    tell.cpp(sound, "Half")
  end)
end)
local function list(t) local r = {}; for k in pairs(t) do r[#r + 1] = k end sort(r); return concat(r, " ") end
local all = {}; for k in pairs(asked) do if k ~= TEXTS and k ~= "unpack" then all[k] = true end end
check("the globals it asks for", list(all) == NEEDS, list(all))
check("what it asks `os` for", list(os_asked) == OF_OS, list(os_asked))
check("the text of a program is loaded", asked[TEXTS], TEXTS .. " was never asked for")
check("enough is played", played > 100, played .. " programs")
local function code(s) return "`" .. s:gsub(" ", "`, `") .. "`" end
check("KIT.md says the same", page:find(code(NEEDS), 1, true) and page:find(code(OF_OS), 1, true), code(NEEDS))
say(("inside: %d programs with nothing else, %d failed"):format(played, bad))
write(concat(out, "\n"), "\n"); exit(bad == 0 and 0 or 1)
LUA
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); jobs=(); bad=0
for i in "${!LUAS[@]}"; do perl -e 'alarm 60; exec @ARGV' "${LUAS[$i]}" "$D/bare.lua" "$D" > "$D/$i" 2>&1 & jobs+=($!); done
for i in "${!LUAS[@]}"; do wait "${jobs[$i]}" || bad=1; sed "s/^FAIL/FAIL ${NAMES[$i]}:/; s/^inside: /${NAMES[$i]}: inside: /" "$D/$i"; done
exit $bad
