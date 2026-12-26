-- Files. Whoever runs Tell brings them: `app.host.files`, in the shape of files.lua.
return function(app)
local fail, kind = app.fail, app.kind
local json = app.file("words/json")(app)

-- ---------------------------------------------------------------- what goes wrong
-- the computer's reason, "/the/whole/path: No such file or directory", in Tell's words and without the path
local REASON = { ["No such file or directory"] = "There is no such file.",
  ["Permission denied"] = "The computer doesn't allow it.", ["Is a directory"] = "It's a folder.",
  ["Directory not empty"] = "It's a folder with something in it.", ["No space left on device"] = "The disk is full.",
  ["Operation not permitted"] = "The computer doesn't allow it.",
  ["Read-only file system"] = "The disk can only be read.", ["Not a directory"] = "There is no such folder." }
local function reason(why, missing)
  why = tostring(why or "The computer doesn't say why."):match("[^:]*$"):gsub("^%s+", "")
  if missing and why == "No such file or directory" then return missing end
  return REASON[why] or why
end
-- What whoever runs Tell brings may do less than all of it. Gives what does this, or tells the person what goes here
local DOES = { "read", "write", "delete", "rename" }
local function does(what)
  local files, can = app.host.files or {}, {}
  if files[what] then return files[what] end
  for _, name in ipairs(DOES) do if files[name] then can[#can + 1] = name end end
  if #can == 0 then fail("There are no files here.") end
  local last = table.remove(can)
  fail(("This program can %s files here, but not %s them.")
    :format((#can > 0 and table.concat(can, ", ") .. " and " or "") .. last, what))
end
local function read(name)
  local s, why = does("read")(name)
  if not s and why then fail(("The file \"%s\" can't be read. %s"):format(name, reason(why))) end
  return s
end
local function write(name, s, more)
  local ok, why = does("write")(name, s, more)
  if not ok then
    fail(("The file \"%s\" can't be written. %s")
      :format(name, reason(why or "The disk may be full.", "There is no such folder."))) end
end

-- ---------------------------------------------------------------- the words
-- `write "hello" to "a.txt"`: people name the file last
local FILE_FIRST = { { typed = "VALUE to|in|into|as VALUE END",
  says = "The name of the file comes first: ", write = "3 1" } }
local FILE = { "name", "file" }
local function as_text(v)                                            -- a list: each item on a line of its own
  if kind(v) ~= "list" and v ~= app.nothing then return app.text(v) end
  local r = {}
  for i, x in ipairs(app.items(v)) do r[i] = app.text(x) end
  return table.concat(r, "\n")
end
app.word { name = "read", help = "The text of a file, or `nothing` if there is no such file.",
  example = 'notes = read "notes.txt"', takes = { FILE }, gives = "text nothing", changes = "between",
  run = function(_, name) return read(name) or app.nothing end }
app.word { name = "write", help = "Writes a text into a file. What was in it before is gone.",
  example = 'write "notes.txt" "hello"', takes = { FILE, { "what", "any" } }, advice = FILE_FIRST,
  run = function(_, name, v) write(name, as_text(v)) end }
app.word { name = "append", help = "Writes one more line at the end of a file.",
  example = 'append "notes.txt" "one more line"', takes = { FILE, { "what", "any" } }, advice = FILE_FIRST,
  run = function(_, name, v)
    local before = read(name) or ""                                  -- on a line of its own
    write(name, ((before == "" or before:sub(-1) == "\n") and "" or "\n") .. as_text(v), true)
  end }
app.word { name = "delete", help = "Deletes a file.", example = 'delete "notes.txt"', takes = { FILE },
  run = function(_, name)
    local ok, why = does("delete")(name)
    if not ok then fail(("The file \"%s\" can't be deleted. %s"):format(name, reason(why))) end
  end }
app.word { name = "rename", help = "Gives a file another name.", example = 'rename "notes.txt" "old notes.txt"',
  takes = { FILE, { "new", "file" } },
  run = function(_, name, new)
    local ok, why = does("rename")(name, new)
    if not ok then fail(("The file \"%s\" can't be renamed. %s"):format(name, reason(why))) end
  end }

local function kept(name) return name:find("%.%w+$") and name or name .. ".json" end
app.word { name = "save", help = "Keeps a value in a file, for `load`.", example = 'save "score" score',
  takes = { FILE, { "what", "any" } }, advice = FILE_FIRST,
  run = function(_, name, v) write(kept(name), json.pack(v) .. "\n") end }
app.word { name = "load",
  help = "Gives what `save` kept. The second value is what you get as long as nothing was saved.",
  example = 'score = load "score" 0', takes = { FILE, { "first", "any", maybe = true } }, gives = "any",
  changes = "between", empty_until = "save",
  run = function(_, name, first)
    name = kept(name)
    local s = read(name)
    if not s then return first end
    local v = json.unpack(s)
    if v == nil then
      fail(("The file \"%s\" isn't one that `save` wrote. To get its text: read \"%s\""):format(name, name)) end
    return v
  end }
end
