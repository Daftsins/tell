-- the compiler without the runtime, and what it made without the compiler. The vocabulary is plain data here.
local plain = { words = { out = { least = 1, wants = { "text" } } }, values = {}, settings = {}, units = {}, hints = {}, given_hints = {} }
local app = { name = "separate", kit = 1, setup = function(app)
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, first) outs[#outs + 1] = first end }
  app.setting { name = "deep", kind = "number", start = 1, help = "How deep it lies." }
  app.word { name = "depth", help = "How deep the water is.", gives = "number", changes = "between", run = function() return 3 end }
  app.word { name = "says", help = "A text that stays up to date.", example = 'x = says "a" 5', gives = "text", takes = { { "words", "live" }, { "n", "number", maybe = true } },
    run = function(_, words) return words() end }
end }
local P = {
  works = 'n = 2\nout "{n * 21} {50%} {500ms}"\ncat\n  out "meow"\n  wait 1s\n  out n',
  breaks = 'n = 2\ncat\n  x = "a"\n\n  -- a note\n  wait 100ms\n  if x > n\n    out x\nwhen n > 5\n  out n',
  alone = 'cat\n  deep = 5',
  mistake = 'n = 2\nout n\notu n',
}
local me = "tests/separate"

-- What the compiler keeps of the values it read, for whoever writes something else than Lua (P.trees). A compiler of its own hands over its `P`.
-- A node in short: what it is, then all it has. { a program, line, the name at the left or "", then each value of that line in order }
local TREES = {
  { "n = 2\nn += 3 * 50%", 2, "name(v=n who=program)", "math(a=number(v=3) b=number(unit=% v=50) v=*)" },
  { 'n = 2\nout "{n} of {5}" -4', 2, "", "text(name(v=n who=program) ' of ' number(v=5))", "minus(a=number(v=4) typed=true)" },
  { "x = 500ms", 1, "name(v=x who=program)", "number(unit=ms v=500)" },
  { "n = 1\nif not n is not 2 and yes or n <= 3\n  out 1", 2, "",
    "or(a=and(a=not(a=same(a=name(v=n who=program) b=number(v=2) how=number no=true)) b=yes or no(v=yes)) b=compare(a=name(v=n who=program) b=number(v=3) v=<=))" },
  { "teach half x\n  y = (x / 2)\n  give y\nout (half 3)", 2, "name(v=y who=lines)", "bracket(a=math(a=name(v=x who=lines) b=number(v=2) v=/))" },
  { "teach half x\n  give x\nout (half 3)", 3, "", "bracket(a=word(number(v=3) v=half w=taught))" },
  { "x = depth", 1, "name(v=x who=program)", "word(v=depth w=depth)" },
  { 'n = 2\nx = says "a" n\nout (says (n))', 2, "name(v=x who=program)", "word(live(a=text('a')) name(v=n who=program) place=1 v=says w=says)" },
  { 'n = 2\nx = says "a" n\nout (says (n))', 3, "", "bracket(a=word(live(a=bracket(a=name(v=n who=program))) v=says w=says))" },
  { "bag = 1, nothing\nbag.1 = bag.count", 1, "name(v=bag who=program)", "list(number(v=1) fixed(v=nothing))" },
  { "bag = 1, 2\nbag.1 = bag.count", 2, "name(v=bag who=program)", "name(v=bag who=program)", "part(a=name(v=bag who=program) v=count)" },
}
local function short(x)
  if type(x) ~= "table" then return type(x) == "string" and "'" .. x .. "'" or tostring(x) end
  local all, fields = {}, {}
  for _, y in ipairs(x) do if y ~= "" then all[#all + 1] = short(y) end end
  for k in pairs(x) do if type(k) == "string" and k ~= "k" and x[k] then fields[#fields + 1] = k end end
  table.sort(fields)
  for _, k in ipairs(fields) do
    local v = x[k]
    all[#all + 1] = k .. "=" .. (k == "w" and (v.taught and "taught" or v.name) or type(v) == "table" and short(v) or tostring(v))
  end
  return x.k .. "(" .. table.concat(all, " ") .. ")"
end
local function trees(H)
  local P
  local need = H.file("need")(function(name)
    local file = H.file(name)
    if name ~= "compiler/doubts" then return file end
    return function(inner)
      local r = file(inner)
      local look = r.look
      function r.look(p) P = p; return look(p) end
      return r
    end
  end)
  local compile, vocabulary = need("compiler").compile, H.vocabulary(me)
  for i, c in ipairs(TREES) do H.try("trees " .. i, function()
    local ok, line, why = compile(c[1], vocabulary)
    local got, there = {}, ok and P.trees[c[2]] or {}
    got[1] = there.left and short(there.left) or ""
    for _, piece in ipairs(ok and P.root.lines[c[2]].p or {}) do if there[piece] then got[#got + 1] = short(there[piece]) end end
    local all, want = table.concat(got, " | "), table.concat(c, " | ", 3)
    H.check("trees " .. i, ok and all == want, ok and ("gives `%s` and should give `%s`"):format(all, want) or ("line %s: %s"):format(tostring(line), tostring(why)))
  end) end
end
-- Which blocks are the same in two programs, so replacing the first by the second leaves them alone. { what, the first, the second, those that
-- are another one: `Program` is the left edge. Then, if it matters, the values whose lines are another }
local CAT, DOG = 'n = 2\ncat\n  lives = 9\n  out "a  b" n\n  when lives < n\n    out "low"\n', 'dog\n  size = 5\n  out "wuff"\n'
local BLOCKS = {
  { "nothing", CAT, CAT, "" },
  { "a note, empty lines and more spaces", CAT, '-- up\n\n' .. (CAT:gsub("lives = 9", "lives   =  9   -- a note\n\n  -- one more")), "" },
  { "a text and a thing above", CAT, 'bird\n  out "tweet"\n' .. CAT, "" },
  { "a text at the left edge", CAT, (CAT:gsub("^n = 2", 'n = 2\nout "x" "y"')), "Program" },
  { "a line that is off", CAT, (CAT:gsub("  when", '  - out "off"\n  when')), "" },
  { "a thing below that is off: its lines are the same, but only a line may bring it", CAT .. DOG, CAT .. (DOG:gsub("^", "-")), "" },
  { "another number", CAT, (CAT:gsub("9", "8")), "cat", "lives" },
  { "spaces in a text", CAT, (CAT:gsub("a  b", "a b")), "cat" },
  { "another number at the left edge", CAT, (CAT:gsub("n = 2", "n = 3")), "Program", "n" },
  { "a name that was a thing is a value now", 'bird\n  size = 1\ncat\n  mine = bird\n', 'bird = 1\ncat\n  mine = bird\n', "Program cat", "mine" },
  { "a value that is somebody else's now", 'cat\n  if 1 > 2\n    lives = 1\n', 'lives = 0\ncat\n  if 1 > 2\n    lives = 1\n', "Program cat" },
  { "the left edge gives a value later", CAT, (CAT:gsub("^n = 2", "wait 1s\nn = 2")), "Program" },
  { "a rule gives it too", CAT, CAT .. 'when depth > 9\n  n = 5\n', "Program" },
  { "a `repeat` without an end, and what its word gives", 'teach go\n  n = 1\n  wait 1s\nn = 0\ncat\n  repeat\n    go\n', 'teach go\n  m = 1\n  wait 1s\nn = 0\nm = 0\ncat\n  repeat\n    go\n', "Program" },
  { "a part", 'car\n  size = 1\n  wheel\n    turns = 0\n', 'car\n  size = 1\n  wheel\n    turns = 1\n', "wheel in car", "turns" },
  { "what is around a part", 'car\n  size = 1\n  wheel\n    turns = 0\n', 'car\n  size = 2\n  wheel\n    turns = 0\n', "car", "size" },
  { "two lines that give it, the second is another", 'n = 0\nn += 5\nm = 1', 'n = 0\nn += 6\nm = 1', "Program", "n" },
  { "one line more under the same `if`", 'n = 0\nif depth > 2\n  n = 5\n', 'n = 0\nif depth > 2\n  n = 5\n  out 1\n', "Program" },
  { "a word that its first lines do gives it, and is another", 'n = 0\nteach go\n  n += 5\ngo\n', 'n = 0\nteach go\n  n += 6\ngo\n', "Program", "n" },
  { "a rule changes it too", 'n = 0\nwhen depth > 2\n  n = 5\n', 'n = 0\nwhen depth > 2\n  n = 6\n', "Program" },
  { "a value under `tell cat` is the cat's", 'n = 1\ncat\n  n2 = 1\ntell cat\n  n2 = 5\n', 'n = 1\ncat\n  n2 = 1\ntell cat\n  n2 = 6\n', "Program" },
}
local COUNTED = 'x = 1\n\ncat\n  n = 0\n  repeat while n < 5\n    n += 1\n  t = 0\n  repeat while t < 5\n    wait 1s\n    t += 1\n  when n > 6\n    t = 1\n  out "a"\n'
local GIVES = {                                                      -- a program, and what its first lines give, also in the words they do
  { "n = 0\nm = 0\nteach go\n  repeat while n < 5\n    n += 1\n    k = 1\ngo\nout n m", "m n" },
  { "teach go\n  k = 1\ngo\nn = 0", "n" },
  { "n = 0\nteach go\n  if n < 5\n    n += 1\n    go\ngo", "n" },
  { "n = 0\nif n > 1\n  a = 1\nelse\n  b = 2\nrepeat\n  c = 3\n  out a b c", "a b c n" },
  { "n = 0\n- m = 5\ncat\n  k = 5\n", "n" },
}
local function blocks(H)
  local function of(source)
    local lua, line, why = H.compiler.compile(source, H.vocabulary(me))
    if not lua then error(("line %d: %s in\n%s"):format(line, why, source), 0) end
    return H.program(me, source).blocks
  end
  local PART = H.module("letters").PART
  for _, c in ipairs(BLOCKS) do H.try("blocks: " .. c[1], function()
    local a, b, others, values = of(c[2]), of(c[3]), {}, {}
    for name, x in pairs(a) do if b[name] then
      if x.same ~= b[name].same then others[#others + 1] = (name:gsub(PART, " in ")) end
      for v, sum in pairs(x.gives) do if b[name].gives[v] and b[name].gives[v] ~= sum then values[#values + 1] = v end end
    end end
    table.sort(others); table.sort(values)
    local got, want = table.concat(others, " ") .. " | " .. table.concat(values, " "), c[4] .. " | " .. (c[5] or "")
    H.check("blocks: " .. c[1], got == want, ("gives `%s` and should give `%s`"):format(got, want))
  end) end
  local p = of(COUNTED).cat
  H.check("blocks: its lines", table.concat(p.at, " ") == "4 5 6 7 8 9 10 11 12 13", table.concat(p.at, " "))
  H.check("blocks: given at the beginning", p.begins.n and p.begins.t and p.gives.t ~= nil, "it isn't so")
  for i, c in ipairs(GIVES) do
    local names = {}
    for v in pairs(of(c[1]).Program.begins) do names[#names + 1] = v end
    table.sort(names)
    local got = table.concat(names, " ")
    H.check("blocks: what the first lines give, " .. i, got == c[2], ("gives `%s` and should give `%s`"):format(got, c[2]))
  end
  H.check("blocks: where a text stands", #p.places == 1 and p.places[1].line == 13 and p.places[1][1][1] == 8, "it isn't so")
end
local function main(H)
  local function size(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
  local text = H.compiler.compile(P.works, plain)
  H.check("a program becomes text with plain data as the vocabulary", type(text) == "string" and text:find("^return { map = ") ~= nil, tostring(text))
  local empty = size(plain.values) + size(plain.settings) + size(plain.units) + size(plain.hints) + size(plain.given_hints)
  H.check("the compiler changes nothing in the vocabulary", size(plain) == 6 and size(plain.words) == 1 and size(plain.words.out) == 2 and size(plain.words.out.wants) == 1 and empty == 0, "something was added")
  H.check("an app with real words gives the same text", text == H.compiler.compile(P.works, H.vocabulary(me)), "it differs")
  local no, line, why = H.compiler.compile(P.mistake, plain)
  H.check("a mistake comes back as a line and a text", no == nil and line == 3 and why == "There is no word `otu`. Did you mean `out`?", ("%s %s %s"):format(tostring(no), tostring(line), tostring(why)))

  local made_up = { a = function(need) return need("b") end, b = function(need) return { need("c"), need("a") } end, c = {} }
  local _, round = pcall(H.file("need")(function(name) return made_up[name] end), "a")
  H.check("files that need each other are named", round == "These files need each other: a -> b -> a", tostring(round))

  trees(H)
  blocks(H)
  local function facts(source)
    local lua, f, more = H.compiler.compile(source, H.vocabulary(me))
    if not lua then return ("line %d: %s"):format(f, more) end
    local words = {}
    for w in pairs(f.words) do words[#words + 1] = w end
    table.sort(words)
    return table.concat(words, " ") .. (f.outside and ", outside" or "")
  end
  for _, c in ipairs {
    { "the words of the app", 'out 1\nx = depth\nprint = 5\nout print', "depth out" },
    { "a word on a line that is off", '- x = depth\nout 1', "out" },
    { "a word of one's own with that name", 'teach depth\n  give 5\nout depth', "out" },
    { "a word in a text", 'out "T.call(me,\'depth\') {depth}"', "depth out" },
    { "a when that asks something from outside", 'when depth > 5\n  out 1', "depth out, outside" },
    { "through a word of one's own", 'teach deep\n  give depth > 5\nwhen deep\n  out 1', "depth out, outside" },
    { "only its lines ask it", 'n = 1\nwhen n > 5\n  out depth', "depth out" },
    { "a rule that is off", '- when depth > 5\n  out 1\nout 2', "out" },
    { "a text that looks like it", 'out "T.rule_when( T.call(me,\'depth\')"', "out" },
  } do H.check("facts: " .. c[1], facts(c[2]) == c[3], ("gives `%s` and should give `%s`"):format(facts(c[2]), c[3])) end

  do                                                                 -- built, and then run where the app is missing
    local T, told = H.module("runtime")(), {}
    function T.hear(name, l, t) if name == "problem" then told[#told + 1] = ("line %s: %s"):format(tostring(l), t) end end
    T.run(H.program(me, P.works))
    H.check("a program without its app", told[1] == "line 2: There is no word `out` here.", tostring(told[1]))
    T.run(H.program(me, P.alone))
    H.check("a program without the settings of its app", told[#told] == "line 2: There is no `deep` here.", tostring(told[#told]))
  end
  local function run(name, program)
    local told = {}
    local T = H.runtime(me, function(what, l, t) if what == "problem" then told[#told + 1] = ("line %s: %s"):format(tostring(l), t) end end)
    if T.compile or T.start then told[1] = "there is a compiler in the runtime" end
    T.run(program)
    while T.now < 1.5 * T.SECOND do T.step() end
    local got = table.concat(T.vocabulary.offers.outs.look(), ", ") .. " | " .. table.concat(told, " | ")
    local want = name == "works" and "42 0.5 0.5s, meow, 2 | " or ' | line 7: Can\'t compare the text "a" with the number 2 using `>`.'
    return got == want, got
  end
  for _, name in ipairs { "works", "breaks" } do
    H.check("a loaded program without the compiler: " .. name, run(name, H.program(me, P[name])))
    H.check("a program built into a file: " .. name, run(name, H.from_file(me, P[name])))
  end
end
local small = { works = P.works, breaks = P.breaks, alone = P.alone, lines = COUNTED }
for i, c in ipairs(GIVES) do small["gives " .. i] = c[1] end
for i, c in ipairs(BLOCKS) do small["blocks " .. i], small["blocks " .. i .. ", then"] = c[2], c[3] end
return { app = app, small = { [me] = small }, main = main }
