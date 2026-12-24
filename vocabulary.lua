-- What apps bring, written down from their own descriptions, so it stands in one place. From the top folder:
--   lua vocabulary.lua page APP      apps/APP/REFERENCE.md: each word, value and setting in plain words (kit/page.lua)
--   lua vocabulary.lua list APP      shows each fact about them on a line of its own (kit/list.lua)
--   lua vocabulary.lua release APP   writes that list to apps/APP/vocabulary.txt: from now on programs count on it. Not
--                                    if it breaks programs that were right before (kit/changes.lua)
--   lua vocabulary.lua colors APP    the names an editor draws in color, for apps/window/mac/Tint.swift
-- tests/vocabulary.lua fails if a page is an old one, or if something changed that programs count on.
local function stop(text) io.stderr:write(text, "\n") os.exit(1) end
local read = dofile("files.lua").read
local function write(path, text)
  local f = io.open(path, "wb") or stop(("%s can't be written."):format(path))
  f:write(text)
  f:close()
  print("wrote " .. path)
end
local what, app = arg[1], arg[2] or ""
if not read("apps/" .. app .. "/words.lua") then
  stop("Which app? For example: lua vocabulary.lua page library") end
local need = dofile("need.lua")(function(name) return dofile(name .. ".lua") end)
local T = need("host").runtime({ apps = { app } }, function(path) return dofile("apps/" .. path .. ".lua") end)
local list = need("kit/list")

if what == "page" then write(("apps/%s/REFERENCE.md"):format(app), need("kit/page")(T)(app))
elseif what == "list" then io.write(list.facts(T, app))
elseif what == "colors" then io.write(list.colors(T))
elseif what == "release" then
  local path, new = ("apps/%s/vocabulary.txt"):format(app), list.facts(T, app)
  local old = read(path)                                             -- none yet: nobody counts on anything
  local wrong = old and need("kit/changes")(old, new) or {}
  if #wrong > 0 then
    stop("Programs that were right would break, so nothing was written:\n  " .. table.concat(wrong, "\n  ")) end
  write(path, new)
else stop("Do what? page, list, release or colors") end
