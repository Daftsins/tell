-- are the rows that an editor showed those of Tell itself? For the editors' own tests, from the top folder:
--   <lua> tests/shown.lua APP FILE [FOLDER]      FOLDER has a words.lua of its own, like the parts of a plugin: then that is the app, whatever APP says
-- FILE has for each place a line `at AT TEXT`, AT bytes before the caret, and below it a line for each row that was shown, as typing.lua writes
-- them: `row KIND NAME HELP EXAMPLE`. Says where they differ, and ends with 1 then. Also if there is no place in it: then nothing was tried.
local app, path, folder = arg[1], arg[2], arg[3]
if not path then print("Which app, and which file? lua tests/shown.lua window shown.txt"); os.exit(1) end
local need = dofile("need.lua")(function(name) return dofile(name .. ".lua") end)
local tell, wire = dofile("tell.lua"), need("wire")
local own = folder and dofile(folder .. "/words.lua")
local T = need("host").runtime({ apps = { own and own.name or app } }, function(asked)
  local name, file = asked:match("^([^/]*)/(.*)$")
  return dofile((own and name == own.name and folder or "apps/" .. name) .. "/" .. file .. ".lua")
end)

local places, bad = {}, 0
for l in io.lines(path) do
  local at, text = l:match("^at (%d+) ?(.*)$")
  if at then places[#places + 1] = { at = tonumber(at), text = wire.text(text), rows = {} }
  elseif l:find("^row ") and #places > 0 then table.insert(places[#places].rows, l)
  else bad = bad + 1; print("FAIL shown: this line belongs to no place: " .. l) end
end
for i, p in ipairs(places) do
  local want = tell.look(T, p.text, p.at, {}).list
  local where = ("place %d, after `%s`"):format(i, p.text:sub(1, p.at):match("[^\n]*$"))
  local function wrong(...) bad = bad + 1; print(("FAIL shown: %s: %s"):format(where, (...):format(select(2, ...)))) end
  for k = 1, math.max(#want, #p.rows) do
    local x = want[k]
    local row = x and wire.line { "row", x.kind, x.name, x.help, x.example }
    if row ~= p.rows[k] then wrong("row %d is `%s` and should be `%s`", k, p.rows[k] or "(none)", row or "(none)") break end
  end
end
if #places == 0 then bad = bad + 1; print("FAIL shown: there is no place in " .. path) end
print(("shown: %d places, %d wrong"):format(#places, bad))
os.exit(bad == 0 and 0 or 1)
