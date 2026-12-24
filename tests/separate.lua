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
end }
local P = {
  works = 'n = 2\nout "{n * 21} {50%} {500ms}"\ncat\n  out "meow"\n  wait 1s\n  out n',
  breaks = 'n = 2\ncat\n  x = "a"\n\n  -- a note\n  wait 100ms\n  if x > n\n    out x\nwhen n > 5\n  out n',
  alone = 'cat\n  deep = 5',
  mistake = 'n = 2\nout n\notu n',
}
local me = "tests/separate"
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
return { app = app, small = { [me] = { works = P.works, breaks = P.breaks, alone = P.alone } }, main = main }
