-- lua watch.lua PROGRAM APP     a program in a terminal with the words of an app. It may be changed while it runs:
-- once it is saved the new one takes over, or its mistake is told and the old one goes on.
local here = arg[0]:match("^(.*)[/\\]") or "."
local tell, read = dofile(here .. "/tell.lua"), dofile(here .. "/files.lua").read
local path, app = arg[1], arg[2]
if not path or not app then io.stderr:write("Which program, and which app?\n") os.exit(1) end
local source = read(path)
if not source then io.stderr:write("There is no program " .. path .. "\n") os.exit(1) end
local folder, name = tell.split(path)
local function open(hears) return tell.open { apps = { app }, folder = folder, name = name, hears = hears } end
local seen = source
local function saved()                                               -- no file for a moment: somebody is writing it
  local now = read(path)
  if now and now ~= seen then seen = now; return now end
end
math.randomseed(os.time())
os.exit(dofile(here .. "/terminal.lua")(open, source, saved) and 1 or 0)
