-- lua typing.lua FOLDER [APP]     the words that fit while somebody types, in a process of its own, for an editor in
-- any language that talks to it in lines. FOLDER has tell.lua and apps/ in it; without APP it has Tell's library. It
-- runs nothing of the program, and only answers when asked. Closing its input ends it. In:
--   program PATH            the file somebody types in: `use` looks in its folder. May come again, for another one
--   look NUMBER AT TEXT     what fits in this program? AT is how many bytes stand before the caret. NUMBER is any
--                           number: the answer has it too, so an editor knows which text it is for
-- Out, for each `look`:
--   list NUMBER FROM COMES  FROM: so many bytes stand before the word that is being typed. A row takes its place.
--                           COMES, yes or no: does the list come by itself, or only when somebody asks for it?
--   row KIND NAME HELP EXAMPLE    one for each word that fits, the likeliest first. KIND: `tell`, a word of Tell;
--                           `app`, of an app; `thing`, a thing of the program; `own`, another name of the
--                           program; `typed`, how to type a value that belongs there, like `2s`: NAME is that,
--                           and may have a space
--   end                     no row before it: nothing fits, or no list belongs there
-- How values stand in a line: wire.lua. What is wrong goes to stderr, and the answer is an empty list then.
local folder, app = arg[1], arg[2] or "library"
if not folder then
  io.stderr:write("Which folder? lua typing.lua FOLDER\n")
  os.exit(1)
end
local wire = dofile(folder .. "/wire.lua")
wire.only_lines()
local stdout, stderr = io.stdout, io.stderr
local tell = dofile(folder .. "/tell.lua")
local look = tell.typing { apps = { app } }

local function answer(number, at, text)
  local ok, r = pcall(look, wire.text(text), at)
  if not ok then
    stderr:write(type(r) == "table" and tostring(r.text) or tostring(r), "\n")
    r = { from = at, comes = false, list = {} }
  end
  stdout:write(wire.line { "list", number, r.from, r.comes }, "\n")
  for _, x in ipairs(r.list) do stdout:write(wire.line { "row", x.kind, x.name, x.help, x.example }, "\n") end
  stdout:write("end\n"); stdout:flush()
end
for line in io.stdin:lines() do
  local path = line:match("^program (.+)$")
  local number, at, text = line:match("^look (%d+) (%d+) ?(.*)$")
  if path then
    local where, name = tell.split(wire.text(path))
    look = tell.typing { apps = { app }, folder = where, name = name }
  elseif number then answer(tonumber(number), tonumber(at), text)
  else stderr:write("typing.lua doesn't know: ", line, "\n") end
end
