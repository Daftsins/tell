-- Whatever is cut off anywhere is told in Tell's words, and never breaks Tell itself: somebody is always in the middle of typing. Only compiled, nothing runs.
-- Each program of the tests is cut off after each piece of each line, once with the lines below it and once without them. And each word of each app stands at each
-- place where a value may stand, cut off after each piece of its example.
--   by hand, all of them (18 minutes on 14 cores):   for i in $(seq 14); do .luas/bin/lua5.4 tests/cut.lua $i 14 & done; wait
-- Here a part of them by chance, always the same one.
local CUTS, WORDS = 6000, 6000                                       -- as many as take some 10 s on Lua 5.1, by themselves (M4 Pro, 2026-12-26)
-- `#` is the word with its values. The lines above bring what it may be about
local ABOVE = "bag = 1, 2\nn = 1\ncat\n  n = 1\n  mine = nothing\n  teach go a\n    n = a\n"
local PLACES = { "#", "mine = #", "n += #", "cat.n = #", "bag.1 = #", "print #", "if #\n  n = 2", "if n is #\n  n = 2", "if not #\n  n = 2", "if n > 1 and #\n  n = 2", "when #\n  n = 2", "while #\n  n = 2", "repeat #\n  n = 2",
  "repeat while #\n  n = 2", "wait #", "every #\n  n = 2", "each #\n  n = 2", "each # one\n  n = 2", "tell cat #", "tell # go 1", "tell cat go #", "tell cat\n  n = #", "n = (#", "n = 1, #", "n = 1 + #", "n = - #", "n = # + 1", "n = #.n", "n = \"{#}\"",
  "bag = bag has #", "- n = #", "teach f\n  give #", "door\n  n = #", "door\n  when #\n    n = 2", "door\n  - n = #", "door\n  part\n    n = #", "try\n  n = #\nelse\n  n = 2" }

-- Where a line may end: behind each word, number and sign, also in a text
local function ends(source)
  local r, i = {}, 1
  while i <= #source do
    local _, to = source:find("^[%w_\128-\255]+", i)
    to = to or i
    if not source:find("^%s", i) then r[#r + 1] = to end
    i = to + 1
  end
  return r
end
local function cut(source, at, alone)                                -- alone: without the lines below
  return source:sub(1, at) .. (alone and "" or source:sub(source:find("\n", at + 1, true) or #source + 1))
end
local function looks(H)                                              -- gives look(app, source), and what broke so far
  local bad, seen, known = {}, {}, {}
  return function(app, source)
    known[app] = known[app] or H.vocabulary(app)
    local ok, err = pcall(H.compiler.compile, source, known[app])
    if ok then return end
    err = tostring(type(err) == "table" and err.text or err)
    if not seen[err] then seen[err] = true; bad[#bad + 1] = err .. " in " .. app .. ":\n" .. source end
  end, bad
end
local function all_programs(H)                                       -- { app, source }, each once and in the same order everywhere
  local r, seen = {}, {}
  local function add(app, source)
    if type(source) == "string" and not seen[app .. "\0" .. source] then seen[app .. "\0" .. source] = true; r[#r + 1] = { app, source } end
  end
  for _, s in ipairs(H.suites()) do
    local apps = {}
    for app in pairs(s.suite.small or {}) do apps[#apps + 1] = app end
    table.sort(apps)
    for _, app in ipairs(apps) do
      local names = {}
      for name in pairs(s.suite.small[app]) do names[#names + 1] = tostring(name) end
      table.sort(names)
      for _, name in ipairs(names) do add(app, s.suite.small[app][name] or s.suite.small[app][tonumber(name)]) end
    end
  end
  for _, folder in ipairs { "apps", "tests" } do for _, path in ipairs(H.files(folder, ".tell")) do add(H.app_of(path), H.source(path)) end end
  return r
end
local function all_words(H)                                          -- { app, one line with that word }, with every place
  local r, apps = {}, H.apps()
  for _, own in ipairs { "tests/cards", "tests/kit", "tests/mistakes" } do if H.module(own).app then apps[#apps + 1] = own end end
  for _, app in ipairs(apps) do
    local words, all = H.vocabulary(app).words, {}
    for w in pairs(words) do all[#all + 1] = w end
    table.sort(all)
    for _, w in ipairs(all) do
      local like = words[w].says.example or w
      like = type(like) == "table" and like[1] or like
      like = like:match("%f[%w_]" .. w .. "%f[^%w_].*$") or w        -- `n = half 4`: from the word on
      for _, place in ipairs(PLACES) do for _, to in ipairs(ends(like)) do
        local before, after = place:match("^(.-)#(.*)$")
        r[#r + 1] = { app, ABOVE .. before .. like:sub(1, to) .. after }
      end end
    end
  end
  return r
end

local function main(H)
  local look, bad = looks(H)
  local random, programs, words = H.seeded(17), all_programs(H), all_words(H)
  for i = 1, CUTS do
    local p = programs[random(1, #programs)]
    local at = ends(p[2])
    if #at > 0 and #p[2] < 2000 then look(p[1], cut(p[2], at[random(1, #at)], i % 2 == 0)) end      -- a long one takes as long as a hundred others
  end
  H.check("cut off: programs", #bad == 0, table.concat(bad, "\n\n"))
  look, bad = looks(H)
  for _ = 1, WORDS do local p = words[random(1, #words)]; look(p[1], p[2]) end
  H.check("cut off: each word at each place", #bad == 0, table.concat(bad, "\n\n"))
  H.check("cut off: enough of them", #programs > 5000 and #words > 15000, #programs .. " programs, " .. #words .. " lines")
end

if arg and tostring(arg[0]):find("cut%.lua$") then
  arg[0] = "by hand"                                                  -- it is loaded once more, as one of the suites
  local H = dofile("tests/host.lua")
  dofile("tests/harness.lua")(H)
  local mine, of, n, i = tonumber(arg[1] or 1), tonumber(arg[2] or 1), 0, 0
  local look, bad = looks(H)
  for _, p in ipairs(all_programs(H)) do
    i = i + 1
    if i % of == mine % of then for _, at in ipairs(ends(p[2])) do look(p[1], cut(p[2], at)); look(p[1], cut(p[2], at, true)); n = n + 2 end end
  end
  for _, p in ipairs(all_words(H)) do i = i + 1; if i % of == mine % of then look(p[1], p[2]); n = n + 1 end end
  print(("%d cut off, %d ways to break Tell"):format(n, #bad))
  for _, b in ipairs(bad) do print(b, "\n") end
  os.exit(#bad == 0 and 0 or 1)
end
return { long = "slips", main = main, slips = main }                -- in that part there is time left
