-- the 25 words, and no app in the language
local WORDS = "when while every teach if else try repeat each wait tell give is not and or has it yes no nothing everyone me stop use"
local APPS = "beat beats bar bars tempo pattern patterns show make music song game games"        -- not in the language, comments too
local TESTS = "beat beats bar bars tempo music strudel"                                          -- not in tests/, which is for Tell alone
local EXCEPT = { ["tests/language.lua"] = true, ["tests/units.lua"] = true }                     -- the lists above, and `wait 4beats` without an app
local OURS = "remove loop run"                                       -- `bag.remove 5` from other languages, a field of `here`, a sort of line
-- What Lua code calls by its name: a text between double quotes that is only that, and what a message shows as code. Not plain English
-- ("Write a plain `-`"), and not the notes.
local function called(source)
  local r = {}
  for line in (source .. "\n"):gmatch("(.-)\n") do
    for text in line:gsub("%s%-%-%s.*", ""):gmatch('"([^"]*)"') do
      if text:find("^[%a_][%w_]*$") then r[#r + 1] = text end
      for code in text:gmatch("`([^`]*)`") do for w in code:gmatch("[%a_][%w_]*") do r[#r + 1] = w end end
    end
  end
  return r
end
local function set(s) local r = {} for w in s:gmatch("%S+") do r[w] = true end return r end
local function sorted(t) local r = {} for w in pairs(t) do r[#r + 1] = w end table.sort(r) return r end

local function main(H)
  local want, wrong = set(WORDS), {}
  for _, w in ipairs(sorted(H.compiler.language)) do if not want[w] then wrong[#wrong + 1] = "`" .. w .. "` was added" end end
  for _, w in ipairs(sorted(want)) do if not H.compiler.language[w] then wrong[#wrong + 1] = "`" .. w .. "` is gone" end end
  H.check("the words of the language", #wrong == 0 and #sorted(want) == 25, table.concat(wrong, ", "))

  local used = {}
  for _, path in ipairs(H.programs("tests/plain")) do
    for line in (H.source(path) .. "\n"):gmatch("(.-)\n") do
      for w in line:gsub('"[^"]*"', '""'):gsub("%-%-.*", ""):gmatch("[%a_][%w_]*") do used[w] = true end
    end
  end
  used.use = H.source("apps/library/tests/use.lua"):find('use "tools"', 1, true) ~= nil      -- it needs a second file, which Luau can't read
  for _, w in ipairs(sorted(want)) do H.check("a plain program uses `" .. w .. "`", used[w], "none in tests/plain does") end

  local only = H.vocabulary("print")
  H.check("without an app the only word is `print`", table.concat(sorted(only.words), " ") == "print", table.concat(sorted(only.words), " "))
  H.check("without an app there are no values, settings or units", next(only.values) == nil and next(only.settings) == nil and next(only.units) == nil, "there are some")

  local function clean(path, words)
    local bad, n = {}, 0
    for line in (H.source(path) .. "\n"):gmatch("(.-)\n") do
      n = n + 1
      for w in line:gmatch("[%a_][%w_]*") do if words[w:lower()] then bad[#bad + 1] = ("`%s` on line %d"):format(w, n) end end
    end
    H.check("no app in " .. path, #bad == 0, table.concat(bad, ", "))
  end
  for _, path in ipairs(H.language()) do                             -- not the command: it brings the library, and says what is for the window
    if path ~= "cli.lua" then clean(path, set(APPS)) end
  end
  -- what the compiler says or looks for is never about one word of an app: that word says it itself (`advice`, `empty_until`, `hint`)
  local theirs, found = { file = true }, {}
  for _, app in ipairs(H.apps()) do for w in pairs(H.vocabulary(app).words) do theirs[w] = true end end
  for w in pairs(set(OURS)) do theirs[w] = nil end
  for _, path in ipairs(H.files("compiler", ".lua")) do for _, w in ipairs(called(H.source(path))) do
    if theirs[w:lower()] then found[#found + 1] = ("%s: `%s`"):format(path, w) end
  end end
  H.check("no word of an app in the compiler", #found == 0 and theirs.random ~= nil and theirs.fail ~= nil, table.concat(found, "\n  "))
  for _, path in ipairs(H.files("tests", "")) do if not EXCEPT[path] then clean(path, set(TESTS)) end end
end
return { main = main }
