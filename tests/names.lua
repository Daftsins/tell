-- any name works, in every place a name can stand, whatever Lua, Tell or an app calls its own things. And capitals don't matter.
local LUA = "break do elseif end false for function global goto in local nil return then true until"
local MORE = "it_ on kind rules gone name words all vars line lines count first last number letters program t g v_a self end for to loop forever whale beach elsa größe key jump out2 say placed"
local me = "tests/names"
local app = { name = "names", kit = 1, setup = function(app)
  local held
  app.event { name = "down", takes = { { "which", "name" } }, run = function(name) held = name end }
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, ...) outs[#outs + 1] = table.concat({ ... }, " ") end }
  app.word { name = "key", help = "Is that one held down?", example = "key space", takes = { { "which", "name" } },
    gives = "yes or no", changes = "always", run = function(_, k) return held == k end }
  app.word { name = "jump", help = "Notes who did it.", example = "jump 5", takes = { { "high", "any", maybe = true } },
    run = function(who) who.Up = true end }
end }
local names
local function all(H)                                                -- also each field of a fresh Tell, its things, kinds and tasks: a new one is here by itself
  if names then return names end
  local r, seen, language = {}, {}, H.compiler.language
  local function add(v) if type(v) == "string" then v = v:lower(); if not seen[v] and not language[v] and v:find("^[%a_\195][%w_\128-\255]*$") and v ~= "out" and v ~= "cat" then seen[v] = true; r[#r + 1] = v end end end
  for w in (LUA .. " " .. MORE):gmatch("%S+") do add(w) end
  local T = H.module("runtime")()
  T.run { map = { 0, 1 }, run = function(U) U.kind("Program", false, "", function(who, _) U.rule_when(who, function() return true end, function() U.wait(U.time(1, "s")) end) end, function() end) end }
  for _, t in ipairs { T, T.main, T.main.Kind, T.main.Rules[1], T.tasks[1] } do for k in pairs(t) do add(k) end end
  table.sort(r); names = r
  return r
end
local P = {}
P["a value of the program"] = function(n) return ("%s = 1\n%s += 1\nout \"%s {%s}\"\n"):format(n, n, n, n) end
P["a value a word gets"] = function(n, i) return ("teach word_%d %s\n  %s += 1\n  give %s\nout \"%s {word_%d 1}\"\n"):format(i, n, n, n, n, i) end
P["a taught word"] = function(n) return ("teach %s given\n  give given + 1\nout \"%s {%s 1}\"\n"):format(n, n, n) end
P["a thing"] = function(n) return ("%s\n  in_it = 1\n%s.in_it += 1\nout \"%s {%s.in_it}\"\n"):format(n, n, n, n) end
P["a value of a thing"] = function(n) return ("  %s = 1\n"):format(n), ("cat.%s += 1\nout \"%s {cat.%s}\"\n"):format(n, n, n) end
local function program(H, make)
  local a, b = {}, {}
  for i, n in ipairs(all(H)) do a[i], b[i] = make(n, i) end
  return (b[1] and "cat\n" or "") .. table.concat(a) .. table.concat(b)
end
-- { name, program, what it says }
local CAPITALS = {
  { "Score is score", 'Score = 1\nscore += 1\nIf SCORE is 2\n  Out "{SCORE} {Score + 1}"', "2 3" },
  { "a text keeps its capitals", 'Name = "Ann B"\nout "Hi {NAME}"', "Hi Ann B" },
  { "units", 'out 2S 50% 500MS', "2s 0.5 0.5s" },
  { "after a dot", 'bag = 3, 4\nout bag.Count bag.LAST', "2 4" },
  { "a thing and its word", 'Cat\n  Lives = 9\n  Teach Purr\n    lives -= 1\n    out "{LIVES}"\ntell CAT purr', "8" },
  { "letters with a sign on them", 'GRÖßE = 4\nÉTÉ = "é"\nout "{größe}" été.count été', "4 1 é" },
  { "a name in a text, after a dot", 'cat\n  lives = 9\nwhich = "LIVES"\nout cat.(which)', "9" },
  { "a thing called key, and its word", 'key\n  teach turn\n    out "turned"\ntell key turn', "turned" },
  { "a count of its own", 'coin\n  count = 7\ncat\n  x = 1\nout coin.count cat.count cat.x', "7 1 1" },
}
local PLANTED = {
  { "the word of an app, hidden by a thing", 'key\n  lives = 1\ncat\n  when key space\n    out key.lives', "line 4: Here `key` is your own thing, so the word `key` can't be used. Give your thing another name.", why = "the name is the person's to pick" },
  { "one value twice", 'teach f a a\n  out a\nf 1 2', "line 1: `teach f` has `a` twice.", why = "the name is the person's to pick" },
  { "a loop is no thing by itself", 'loop\n  out "x"', "remark line 1: `loop` is a thing here, so its lines run once. Write `repeat`.", fix = { "repeat" } },
  { "otherwise at the left edge", 'otherwise\n  out "x"', "remark line 1: `otherwise` is a thing here, so its lines run once. Write `else`.", why = "there is no `if` above it" },
  { "always at the left edge", 'always\n  out "x"', "remark line 1: `always` is a thing here, so its lines run once. Write `repeat`.", fix = { "repeat" } },
  { "esle at the left edge", 'if yes\n  out "x"\nesle\n  out "y"', "remark line 3: `esle` is a thing here. Did you mean `else`?", fix = { "else" } },
  { "x for times", 'a = 5\nout a x 3', "line 2: To multiply, write `*`: `out a * 3`", fix = { "out a * 3" } },
  { "a name as it was typed", 'Score = 1\nout "{Scroe} {Score}"', "line 2: There is no `Scroe` here. Did you mean `Score`?", why = "only the name is wrong" },
}
return { app = app,
  small = function(H)
    local r = {}
    for what, make in pairs(P) do r[what] = program(H, make) end
    for _, c in ipairs(CAPITALS) do r[c[1]] = c[2] end
    return { [me] = r }
  end,
  main = function(H)
    local list = all(H)
    H.check("names: there are enough of them", #list > 100, "only " .. #list)
    local kinds = {} for what in pairs(P) do kinds[#kinds + 1] = what end
    table.sort(kinds)
    for _, what in ipairs(kinds) do
      H.try("names: " .. what, function()
        local T, told = H.small(me, program(H, P[what]), 2)
        local wrong = told ~= "" and told or nil
        for i, n in ipairs(list) do if not wrong and T.look("outs")[i] ~= n .. " 2" then wrong = ("`%s` says `%s`"):format(n, tostring(T.look("outs")[i])) end end
        H.check("names: " .. what, not wrong, wrong)
      end)
    end
    for _, c in ipairs(CAPITALS) do
      H.try("names: " .. c[1], function()
        local T, told = H.small(me, c[2], 2)
        local got = table.concat(T.look("outs"), " | ")
        H.check("names: " .. c[1], got == c[3] and told == "", ("gives `%s`, problems `%s`"):format(got, told))
      end)
    end
    local taken = {}
    for w in pairs(H.compiler.language) do taken[#taken + 1] = w end
    table.sort(taken)
    for _, w in ipairs(taken) do
      local want = ("line 1: `%s` is one of Tell's own words. Pick another name."):format(w)
      local ok, line, text = H.compiler.compile(w .. " = 1\nout " .. w, H.vocabulary(me))
      H.check(("names: `%s` is taken"):format(w), not ok and ("line %d: %s"):format(line, text) == want, tostring(text))
    end
    H.planted(me, PLANTED)
  end }
