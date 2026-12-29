-- Tell for a Lua that has files and can load text: programs are given as text, `use` brings others from the same
-- folder, and apps stand in the folder `apps` beside this file.
--   local tell = dofile("tell.lua")
--   local run = tell.open { apps = { "library" }, folder = ".", name = "first", hears = { ... } }     see host.lua
--   tell.compile(options, source)     the program ready to begin (`T.run` in runtime.lua says what is in it), with its
--                                     Lua as `lua` and all its lines as `whole`, with those it uses. Nothing is done
--                                     yet. Or nil, the line and the text of a mistake. With an app that puts things
--                                     there, or saves, also `cards`: with which values each begins, and
--                                     `taught`: which words each has (compiler/card.lua), those of `Program`
--                                     too. And `remarks`, a list of { line, text,
--                                     from, to, once }: lines that can be done, but maybe weren't meant so. from and
--                                     to are the first and last letter it is about, if they are known. once: it only
--                                     holds if the test on that line says no at the start, and is told then
--   tell.look(T, source, at, options)     the words that fit where somebody types: `at` bytes stand before the caret.
--                                     Gives { from = the bytes before the word that is typed, comes = does the list
--                                     come by itself, list = { { name, kind, help, example }, ... } }, the likeliest
--                                     first (compiler/suggest.lua has the kinds). T: a runtime with the apps
--   tell.typing(options)              the same as a function of `source, at`, which keeps the words of the apps
--   tell.split(path)                  the folder of a program and its name
--   tell.SECOND, tell.patience        see host.lua
--   tell.ready(options, source)       the same program made ready ahead, as the text of a Lua file, see ready.lua. What
--                                     that gives goes to `run:start`, and there no compiler is needed. Behind the text
--                                     come the `remarks`, for you: whoever starts it hears none of them
--   tell.cpp(sound, name)             the C++ of a program that is a sound (its `sound`), see compiler/sound/to_cpp.lua
--   tell.version                      which Tell this is, see version.lua
-- Without files, or without `debug`: all of it stands in inside.lua, and this only finds its folder.
local here = debug and debug.getinfo and debug.getinfo(1, "S").source:match("^@(.*)[/\\]") or "."
-- As a text that does the file: so a file may give anything, also a text or nothing
local function get(name) return ("return dofile(%q)"):format(here .. "/" .. name .. ".lua") end
return dofile(here .. "/inside.lua")(get, dofile(here .. "/files.lua").at)
