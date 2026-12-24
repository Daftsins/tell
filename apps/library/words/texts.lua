-- Texts: big and small letters, pieces, and texts as numbers.
return function(app)
local TWO_NUMBERS = app.file("words/two_numbers")
local fail, what, items = app.fail, app.what, app.items
local alphabet = app.file("words/alphabet")
local TEXT = { "text", "text" }

app.word { name = "upper",
  help = "The text in big letters.",
  example = 'upper "hello"', takes = { TEXT }, gives = "text",
  run = function(_, s) return alphabet.cased(s, true) end }
app.word { name = "lower",
  help = "The text in small letters.",
  example = 'lower "HELLO"', takes = { TEXT }, gives = "text",
  run = function(_, s) return alphabet.cased(s) end }
app.word { name = "trimmed",
  help = "The text without the spaces before and after it.",
  example = 'trimmed " hello "', takes = { TEXT },
  gives = "text", run = function(_, s) return s:match("^%s*(.-)%s*$") end }
local function pieces(s, by)                                         -- plain, so a dot is a dot
  local r, from = {}, 1
  while true do
    local a, b = s:find(by, from, true)
    r[#r + 1] = s:sub(from, (a or 0) - 1)
    if not a then return r end
    from = b + 1
  end
end
app.word { name = "replaced", help = "The first text, with the third one in every place where the second one was.",
  example = 'replaced "one cat" "cat" "dog"', takes = { TEXT, { "old", "text" }, { "new", "text" } }, gives = "text",
  run = function(_, s, old, new)
    if old == "" then
      fail('Replace what? The second text is empty. For example: replaced "one cat" "cat" "dog"') end
    return table.concat(pieces(s, old), new)
  end }
app.word { name = "split",
  help = "Cuts a text into a list, wherever the second text stands in it.",
  example = 'split "a,b,c" ","',
  takes = { TEXT, { "by", "text" } }, gives = "list",
  run = function(_, s, by)
    if by == "" then fail("Split by what? The second text is empty. Each letter alone is `.letters`.") end
    return app.list(pieces(s, by))
  end }
app.word { name = "joined", help = "Makes one text of a list, with the second text between its items.",
  example = 'joined bag " + "', takes = { { "list", "list named" }, { "between", "text", start = "" } }, gives = "text",
  run = function(_, v, by)
    local r = {} for i, x in ipairs(items(v)) do r[i] = app.text(x) end
    return table.concat(r, by)
  end }
local LONG = 1e7                                                     -- letters: as long as a text may be (runtime.lua)
app.word { name = "repeated", help = "The text so many times, one after another.", example = 'repeated "ab" 3',
  takes = { TEXT, { "times", "number", from = 0, whole = true } }, gives = "text",
  run = function(_, s, n)
    if #s * n > LONG then fail("This text gets too long for the computer.") end
    return s:rep(n)
  end }
app.word { name = "filled", example = "filled 5 2", gives = "text",
  help = 'Makes it so many letters long: a number gets zeros before it, a text gets spaces after it. filled 5 '
    .. '2 is "05".',
  takes = { { "what", "number text" }, { "length", "number", from = 0, to = LONG, whole = true } },
  advice = TWO_NUMBERS,
  run = function(_, v, n)
    local s = app.text(v)
    local room = n - app.of(s, "count")
    if room <= 0 then return s elseif type(v) ~= "number" then return s .. (" "):rep(room) end
    return v < 0 and "-" .. ("0"):rep(room) .. s:sub(2) or ("0"):rep(room) .. s
  end }
app.word { name = "matches",
  help = 'A list of all pieces that look like the second text, which is a pattern as Lua has them: digits are '
    .. '"%d+", letters "%a+".',
  example = 'matches "a1 b22" "%d+"', takes = { TEXT, { "pattern", "text" } }, gives = "list",
  run = function(_, s, pattern)
    local r = {}
    local ok = pcall(function() for x in s:gmatch(pattern) do r[#r + 1] = x end end)
    if not ok then fail(("%s isn't a pattern. Digits are \"%%d+\", letters \"%%a+\"."):format(what(pattern))) end
    return app.list(r)
  end }

-- ---------------------------------------------------------------- as numbers
app.word { name = "bytes",
  help = "The bytes of a text, or of a file that was read, as a list of numbers.",
  example = 'bytes "abc"',
  takes = { TEXT }, gives = "list",
  run = function(_, s) local r = {} for i, c in s:gmatch("()(.)") do r[i] = c:byte() end return app.list(r) end }
app.word { name = "frombytes", help = "Makes a text of a list of bytes.", example = "frombytes bag",
  takes = { { "list", "list named", of = "number", from = 0, to = 255, whole = true } }, gives = "text",
  run = function(_, v)
    local r = {} for i, n in ipairs(items(v)) do r[i] = string.char(n) end
    return table.concat(r)
  end }
app.word { name = "code",
  help = 'The number that Unicode gives the first letter: code "a" is 97.',
  example = 'code "a"', takes = { { "letter", "text" } },
  gives = "number",
  run = function(_, s)
    if s == "" then fail('Whose code? The text is empty. For example: code "a"') end
    local b = s:byte()
    local n = b >= 240 and 4 or b >= 224 and 3 or b >= 194 and 2 or 1
    if n == 1 then return b end
    local r = b - (n == 4 and 240 or n == 3 and 224 or 192)
    for i = 2, n do r = r * 64 + (s:byte(i) or 128) - 128 end
    return r
  end }
app.word { name = "letter",
  help = 'The letter that has this number in Unicode: letter 97 is "a".',
  example = "letter 97", gives = "text",
  takes = { { "number", "number", from = 1, to = 0x10FFFF, whole = true } },      -- the last one of Unicode
  run = function(_, n) return alphabet.letter(n) end }
end
