-- by hand, on Lua 5.5: lua tests/untold.lua     which messages has no check ever seen? Runs all checks (not the slips and the shaking)
-- with every place that gives a message marked, and lists the places that never gave one. Ends with 1 if there is any.
local FILES = {}                                                     -- the files of Tell itself, see below
local places, seen, text_of = {}, {}, {}
function SEEN(id) seen[id] = true end                                -- gives nothing, so what stands behind `or` is used
local plain = dofile
local function marked(path)
  local n, out = 0, {}
  for raw in (io.open(path, "rb"):read("a") .. "\n"):gmatch("(.-)\n") do
    local l = raw; n = n + 1
    local k = 0
    if not l:find("^%s*%-%-") and not l:find("function [%w.]*oops%(") and not l:find("function [%w.]*fail%(") and not l:find("local function right%(")
      and not l:find("function [%w.]*remark%(") and not l:find("local function on_piece%(") then
      for _, name in ipairs { "oops", "right", "remark", "on_piece", "fail", "problem", "error" } do
        l = l:gsub("(%f[%w]" .. name .. "%()([^)])", function(call, after)
          if name == "problem" and after ~= '"' or name == "error" and after ~= "{" then return nil end
          k = k + 1
          local id = ("%s:%d.%d"):format(path, n, k)
          if not text_of[id] then places[#places + 1] = id; text_of[id] = l:match("^%s*(.-)%s*$") end
          return ("%sSEEN(%q) or %s"):format(call, id, after)
        end)
      end
    end
    out[n] = l
  end
  return assert(load(table.concat(out, "\n"), "@" .. path))
end
function dofile(path)
  local short = path:gsub("^%./", "")
  if FILES[short] or short:find("^apps/%w+/words%.lua$") or short:find("^apps/%w+/words/") then return marked(short)() end
  return plain(path)
end
local H = plain("tests/host.lua")
for _, path in ipairs(H.files("", ".lua")) do FILES[path] = true end
for _, folder in ipairs { "compiler", "kit" } do for _, path in ipairs(H.files(folder, ".lua")) do FILES[path] = true end end
local failed = {}
H.out = function(l) if l:find("^FAIL") then failed[#failed + 1] = l end end
local tests = plain("tests/harness.lua")(H)
local suites = tests.suites
H.suites = function(only) local r = {} for _, s in ipairs(suites(only)) do if s.path ~= "tests/shake" then r[#r + 1] = s end end return r end
H.run("main"); H.run("long"); H.run("longest"); H.run("chance"); H.run("hosted")
for _, l in ipairs(failed) do print(l) end
local n = 0
for _, id in ipairs(places) do if not seen[id] then n = n + 1; print(id .. "  " .. text_of[id]:sub(1, 230)) end end
print(("%d places give a message, %d of them never did"):format(#places, n))
os.exit(n + #failed == 0 and 0 or 1)
