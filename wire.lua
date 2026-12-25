-- How values stand in a line, for processes that talk to each other in lines: player.lua and typing.lua. There is a
-- space between two values. In a text a `\` is `\\` and a new line is `\n`. The last value goes to the end of its line
-- and may be empty; in one before it a space is `\s`.
--   line(list)    the line of these values, without the end of the line
--   text(s)       a text as it was before it was written into a line
--   only_lines()  from now on `print` goes to stderr, so nothing but such lines goes out. They wait for a `flush`
local ESCAPE = { ["\\"] = "\\\\", ["\n"] = "\\n", [" "] = "\\s" }
local PLAIN = { ["\\\\"] = "\\", ["\\n"] = "\n", ["\\s"] = " " }
local function written(v, last)
  if type(v) == "boolean" then return v and "yes" or "no" end
  if type(v) == "number" then return ("%.14g"):format(v) end         -- as many digits as Lua itself shows
  return (v:gsub(last and "[\\\n]" or "[\\\n ]", ESCAPE))
end
local function line(list)
  local r = {}
  for i, v in ipairs(list) do r[i] = written(v, i == #list) end
  return table.concat(r, " ")
end
local function text(s) return (s:gsub("\\.", PLAIN)) end
local function only_lines()
  local stderr = io.stderr
  io.stdout:setvbuf("full")
  function print(...) stderr:write(table.concat({ ... }, " "), "\n") end
end
return { line = line, text = text, only_lines = only_lines }
