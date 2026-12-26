-- the tests on the Lua of a web browser. web.html has put all files into a file system of its own, and `arg` says what to run, as for host.lua:
--   main|long|longest|chance|hosted|slips [apps/NAME]
-- All is as on a computer (host.lua): programs are compiled and loaded while they run. Only a browser has no `find`, so files.txt lists the files.
-- What is said goes into said.txt, and the page shows it.
local said = assert(io.open("said.txt", "wb"))
local function say(...) said:write(table.concat({ ... }, "\t"), "\n"); said:flush() end
print = say
say("on " .. _VERSION)
local H, paths = dofile("tests/host.lua"), {}
for path in io.lines("files.txt") do paths[#paths + 1] = path end
H.out, H.files = say, dofile("tests/listed.lua")(paths)
dofile("tests/harness.lua")(H).run(arg[1], arg[2] and arg[2]:match("^apps/([^/]+)/?$"))
