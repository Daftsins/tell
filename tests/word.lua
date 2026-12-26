-- How far away is a 26th word? One entry in language.lua and one writer in DO of compiler/lines.lua have to be enough: the lists, the
-- messages and the colors all ask the entry. Here a compiler of its own gets `until`, and `ever`, a loop without an end, and nothing else.
local me = "tests/word"
local app = { name = "word", kit = 1, setup = function(app)
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5", takes = { { "values", "shown", many = true } },
    run = function(_, ...) outs[#outs + 1] = table.concat({ ... }, " ") end }
end }
local UNTIL = { line = "rule", opens = true, wants = "test", example = "until score > 5", loops = true, for_ever = "no", takes_time = "always" }
local EVER = { line = "run", opens = true, alone = true, loops = true, for_ever = "alone", takes_time = "always" }
-- as `while`, with a `not` before the test
local function until_so(DO) return function(P, n, ...)
  local p = {}
  for i, t in ipairs(n.p) do
    if i == 2 then p[2] = { t = "name", v = "not", line = n.line, gap = true, from = t.from, to = t.from - 1 } end
    p[#p + 1] = t
  end
  return DO["while"](P, setmetatable({ p = p }, { __index = n }), ...)
end end

-- { what, program, what is told, and what it does (nothing if it doesn't start) }
local CASES = {
  { "at the left edge", 'n = 0\nuntil n > 2\n  n += 1\n  out n\nwait 200ms\nout "end"', "", "1 | 2 | 3 | end" },
  { "in a thing", 'cat\n  n = 0\n  until n > 1\n    n += 1\n    out n', "", "1 | 2" },
  { "in other lines", 'teach f\n  n = 0\n  until n > 1\n    n += 1\n  out n\nf', "", "2" },
  { "with a colon", 'n = 0\nuntil n > 2:\n  n += 1', "line 2: No `:` needed: `until n > 2`" },
  { "with nothing after it", 'until\n  out 1', "line 1: Something is missing after `until`. For example: `until score > 5`" },
  { "with a number", 'until 5\n  out 1', "line 1: A test is a yes or no, and this is the number 5. Compare it with something, like: is, >, <" },
  { "without lines under it", 'n = 0\nuntil n > 2', "line 2: `until` needs lines under it, moved in." },
  { "as a value", 'x = until', "line 1: `until` is in a strange place." },
  { "a value of that name", 'until = 5', "line 1: `until` is one of Tell's own words. Pick another name." },
  { "a word of that name", 'teach until\n  out 1', "line 1: `until` is one of Tell's own words. Pick another name for the word." },
  { "with a slip", 'n = 0\nuntl n > 3\n  n += 1', "line 2: There is no word `untl`. Did you mean `until`?" },
  { "a sign from elsewhere in its test", 'n = 0\nuntil n == 3\n  n += 1', "line 2: To compare, write `is`: `until n is 3`" },
  { "after one that never ends", 'teach f\n  until no\n    wait 1s\n  out 1\nf', "remark line 4: This line never gets its turn: the `until` on line 2 goes on forever." },
  { "after another loop without an end", 'ever\n  wait 1s\nout 1', "remark line 3: This line never gets its turn: the `ever` on line 1 goes on forever." },
  { "after one that a stop ends", 'n = 0\never\n  n += 1\n  if n is 3\n    stop\nout n', "", "3" },
  { "the first lines are over after it", 'ever\n  wait 1s\n  if no\n    stop\nif 1 is 2\n  out 1', "", "" },
}
return { app = app, main = function(H)
  local function file(name)                                          -- the two files, each with something more in it
    if name ~= "language" and name ~= "compiler/lines" then return H.file(name) end
    return function(need)
      local r, given = {}, H.file(name)
      if type(given) == "function" then given = given(need) end
      for k, v in pairs(given) do r[k] = v end
      if name == "language" then r["until"], r.ever = UNTIL, EVER
      else r.DO["until"], r.DO.ever = until_so(r.DO), r.DO["repeat"] end
      return r
    end
  end
  local need = H.file("need")(file)
  local compiler = need("compiler")
  for _, c in ipairs(CASES) do
    H.try("a new word: " .. c[1], function()
      local lua, line, text = compiler.compile(c[2], H.vocabulary(me))
      local told = lua and not line.remarks[1] and "" or H.verdict(lua, line, text)
      H.check("a new word: " .. c[1], told == c[3], ("tells `%s` and should tell `%s`"):format(told, c[3]))
      if not (lua and c[4]) then return end
      if not H.load then return H.check("a new word does it: " .. c[1], true) end      -- Luau can't load text, so there it is only compiled
      -- made by that compiler, so it is no program for `start`
      local T = H.runtime(me, function(name, l, t) if name == "problem" then told = told .. ("line %s: %s"):format(tostring(l), t) end end)
      T.run(H.load(lua, "=tell")())
      for _ = 1, 30 do T.step() end
      local outs = T.vocabulary.offers.outs.look()
      H.check("a new word does it: " .. c[1], table.concat(outs, " | ") == c[4] and told == "", table.concat(outs, " | ") .. told)
    end)
  end
  H.try("a new word: the list has it, though nobody said what it does", function()
    local rows = compiler.suggest("n = 0\nunt", 2, "unt", H.vocabulary(me))
    H.check("a new word: the list has it, though nobody said what it does", rows and #rows == 1 and rows[1].name == "until" and rows[1].help == "" and rows[1].example == UNTIL.example,
      rows and #rows .. " rows" or "no list")
  end)
  local function brings(name)                                        -- an app with a word of that name
    return { name = "bells", kit = 1, setup = function(a) a.word { name = name, help = "Made up.", run = function() end } end }
  end
  local _, why = pcall(need("kit").open(need("runtime")(), function() return brings "until" end), "bells")
  H.check("a new word: an app can't bring one of that name", why == "bells, word `until`: that is one of Tell's own words. Pick another name.", tostring(why))
  H.check("a new word: it is on the list for the colors", need("language")["until"] ~= nil and compiler.language["until"] ~= nil, "it is missing")
  H.check("the real Tell has none of it", H.compiler.language["until"] == nil and H.file("language").ever == nil, "it got into the real one")
  local _, _, still = H.compiler.compile("until 5\n  out 1", H.vocabulary(me))
  H.check("there it is a word from elsewhere", tostring(still):find("Write `while not`", 1, true) ~= nil, tostring(still))
end }
