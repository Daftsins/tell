-- Files on the disk, for a Lua that has them. `at(folder)` gives those of a folder, in the shape in which whoever runs
-- a program may give others:
--   read(name)                                         the text, or nil if there is no such file, or nil and why
--   write(name, text, more), delete(name), rename(name, new)   yes, or nil and why. more: behind what is there
-- Any of them may be missing there: a program that needs it is told that this can't be done here

-- also if it may not be read: only "no such file" (2, ENOENT) means that it isn't there
local function there(path)
  local f, _, code = io.open(path, "rb")
  if f then f:close() end
  return f ~= nil or code ~= 2
end
local function free(path)                                            -- nobody's file is ever written over
  local to, i = path .. ".new", 1
  while there(to) do i = i + 1; to = path .. ".new" .. i end
  return to
end
local function read(path)
  local f, why, code = io.open(path, "rb")
  if not f then if code == 2 then return nil end return nil, why end      -- 2: ENOENT, there is no such file
  local s, bad = f:read("*a")
  f:close()
  if not s then return nil, bad or "it can't be read" end
  return s
end
local function put(to, how, s)
  local f, why = io.open(to, how)
  if not f then return nil, why end
  local ok, bad = f:write(s)
  local closed, late = f:close()
  return ok and closed and true or nil, bad or late
end
-- all of it first beside the old one, so a full disk never leaves half of one
local function write(path, s, more)
  if more then return put(path, "ab", s) end
  if not there(path) then                                            -- a new one: nothing can be lost
    local ok, why = put(path, "wb", s)
    if not ok then os.remove(path) end
    return ok, why
  end
  local f, why = io.open(path, "r+b")                                -- may it be changed at all? This writes nothing
  if not f then return nil, why end
  f:close()
  local aside = free(path)
  local room = io.open(aside, "wb")
  if room then                                                       -- does all of it fit on the disk?
    room:close()
    local ok, bad = put(aside, "wb", s)
    if not ok then os.remove(aside) return nil, bad end
  end                                                                -- no new files in this folder: then without
  -- into the same file, so it keeps who may read it, and a link stays a link
  local ok, bad = put(path, "wb", s)
  if ok and room then os.remove(aside) end                           -- if not, the new text is still there beside it
  return ok, bad
end
local function delete(path)
  local f = io.open(path, "rb")
  if f then
    local _, _, code = f:read(1)
    f:close()
    if code == 21 then return nil, "It's a folder." end              -- 21: EISDIR
  end
  return os.remove(path)
end
local function rename(from, to)
  if not there(to) then return os.rename(from, to) end
  -- `a.txt` to `A.txt`: on most Macs that is the same file. Out of the way first, then look again
  if from:lower() == to:lower() and from ~= to then
    local aside = free(from)
    local ok, why = os.rename(from, aside)
    if not ok then return nil, why end
    if not there(to) then return os.rename(aside, to) end
    os.rename(aside, from)
  end
  return nil, "There is a file with that name already."
end

local function at(folder)
  local function path_of(name) return (name:find("^/") or name:find("^%a:")) and name or folder .. "/" .. name end
  return { read = function(name) return read(path_of(name)) end,
    delete = function(name) return delete(path_of(name)) end,
    write = function(name, s, more) return write(path_of(name), s, more) end,
    rename = function(name, new) return rename(path_of(name), path_of(new)) end }
end
-- "tools/first.tell" -> "tools", "first": the folder a program is in, and its name
local function split(path)
  return path:match("^(.*)[/\\]") or ".", (path:match("[^/\\]*$"):gsub("%.tell$", ""))
end
return { at = at, read = read, split = split }
