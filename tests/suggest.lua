-- The list while somebody types (compiler/suggest.lua): is each word there where it can stand, and none that can't? Three ways to look:
--   places.lua: what somebody thought of
--   every program of the repo: each name in it has to be in the list at its place
--   every value of every word, and every setting: what stands in the list has to be of the right kind, as the descriptions say
-- Then: nothing that is typed ever ends in an error, and how much work it is.
local me = "tests/suggest"
local function nothing() end
local app = { name = "suggest", kit = 3, uses = { "library" }, setup = function(app)
  app.word { name = "row", help = "Begins a row.", example = "row", opens = "row", run = nothing }
  app.word { name = "quick", help = "Makes the row above it quicker.", example = "quick 2", under = "row", takes = { { "times", "number" } }, run = nothing }
  app.word { name = "after", help = "Has limits, for the values to type.", example = "after x", takes = { { "long", "time", above = app.time(5, "s") }, { "far", "number", from = 20, start = 20 } }, run = nothing }
  app.setting { name = "deep", kind = "number", start = 1, help = "How deep it lies." }
  -- of two kinds, in both orders, and a value that is a thing or a name. `reverb` and `level` are words too
  local gold = app.value { name = "gold", sort = "metal" }
  for name, d in pairs { tone_1 = { "number text", 7 }, tone_2 = { "text number", 7 }, note_1 = { "number text", "la" }, note_2 = { "text number", "la" }, skin_1 = { "number metal", gold }, skin_2 = { "metal number", gold },
    calm_1 = { "yes or no time", false }, calm_2 = { "time yes or no", false }, tune_1 = { "list text", app.list { 1, 2 } }, tune_2 = { "text list", app.list { 1, 2 } } } do
    app.setting { name = name, kind = d[1], start = d[2], help = "Of two kinds." } end
  app.word { name = "reverb", help = "Makes it echo.", example = "reverb 20%", takes = { { "much", "number" } }, run = nothing }
  app.word { name = "level", help = "How loud it is.", gives = "number", run = function() return 3 end }
  for i, kind in ipairs { "thing name", "name thing" } do
    local where = { "where", kind, choices = { "reverb", "delay", "level" } }
    app.word { name = "send_" .. i, help = "Sends it there.", example = "send_" .. i .. " reverb 20%", takes = { where, { "much", "number" } }, run = nothing }
    app.word { name = "mix_" .. i, help = "Mixes it.", example = "mix_" .. i .. " 20% reverb", any_order = true, takes = { where, { "much", "number" } }, run = nothing }
  end
  -- parts of what a word gives, and one whose first text stays up to date
  app.word { name = "on_screen", help = "Where it is seen.", example = "x = on_screen.x cat", takes = { { "who", "thing" } }, gives = "parts", parts = { x = "number", label = "text" }, run = nothing }
  app.word { name = "title", help = "Writes it on top.", example = 'title "a" 5', any_order = true, takes = { { "words", "live" }, { "wide", "number" } }, run = nothing }
  app.word { name = "set_to", help = "Sets it.", example = "set_to level", takes = { { "to", "number name", choices = { "reverb", "level" } } }, run = nothing }
end }
local LEAST = 9000                                                   -- places: 9630 were found on 2026-12-25. Fewer means that it isn't looking
local MARK = "|"

local vocabularies = {}
local function ask(H, app_name, source, at)                          -- at: so many bytes stand before the caret. Gives the rows by name too
  vocabularies[app_name] = vocabularies[app_name] or H.vocabulary(app_name)
  local head = source:sub(1, at)
  local rows, comes = H.compiler.suggest(source, select(2, head:gsub("\n", "")) + 1, head:match("[^\n]*$"), vocabularies[app_name])
  local by = {}
  for i, r in ipairs(rows or {}) do by[r.name] = i end
  return rows, by, comes
end
local function each_word(list) return (list or ""):gmatch("%S+") end
local function set(list) local r = {} for _, k in ipairs(list or {}) do r[k] = true end return r end
local function sorted(t) local r = {} for k in pairs(t) do if type(k) == "string" then r[#r + 1] = k end end table.sort(r); return r end
local function plural(n, what) return ("%d %s"):format(n, what) end

-- ---------------------------------------------------------------- the table
local function place(H, c)
  local at = c.at_start and 1 or c[2]:find(MARK, 1, true)
  local rows, by, comes = ask(H, c[1], c[2]:sub(1, at - 1) .. c[2]:sub(at + 1), at - 1)
  local wrong = {}
  local function bad(...) wrong[#wrong + 1] = (...):format(select(2, ...)) end
  if c.quiet ~= nil and (rows == nil) ~= c.quiet then bad(c.quiet and "it isn't quiet" or "it is quiet") end
  if not c.quiet and not rows then bad("there is no list") end
  for w in each_word(c.must) do if not by[w] then bad("`%s` is missing", w) end end
  for w in each_word(c.never) do if by[w] then bad("`%s` can't be there", w) end end
  if c.only then
    local want = {}
    for w in each_word(c.only) do want[w] = true; if not by[w] then bad("`%s` is missing", w) end end
    for w in pairs(by) do if not want[w] then bad("`%s` can't be there", w) end end
  end
  if c.typed then
    local all = {}
    for _, r in ipairs(rows or {}) do if r.kind == "typed" then all[#all + 1] = r.name end end
    if table.concat(all, " ") ~= c.typed then bad("to type there is `%s`, and not `%s`", table.concat(all, " "), c.typed) end
  end
  local top, last = rows and rows[1] or {}, 0
  for w in each_word(c.order) do
    if (by[w] or 0) <= last then bad("`%s` isn't behind what comes before it", w) end
    last = by[w] or last
  end
  if c.first and top.name ~= c.first then bad("`%s` is on top, and not `%s`", tostring(top.name), c.first) end
  if c.comes ~= nil and comes ~= c.comes then bad(c.comes and "it doesn't come by itself" or "it comes by itself") end
  if c.says and not (top.help or ""):find(c.says, 1, true) then bad("it says `%s`", tostring(top.help)) end
  if c.like and top.example ~= c.like then bad("its example is `%s`", tostring(top.example)) end
  for _, r in ipairs(rows or {}) do
    if type(r.help) ~= "string" or r.help == "" or type(r.example) ~= "string" or r.example == "" then bad("`%s` says nothing", r.name) end end
  return table.concat(wrong, ", ")
end

-- ---------------------------------------------------------------- every program
-- fn(app, name, source) for each program that is right: files, and pieces of the pages
local function programs(H, fn)
  local function right(app_name, name, source)
    vocabularies[app_name] = vocabularies[app_name] or H.vocabulary(app_name)
    if not H.compiler.compile(source, vocabularies[app_name]) then return false end
    fn(app_name, name, source)
    return true
  end
  for _, folder in ipairs { "tests", "apps" } do
    for _, path in ipairs(H.files(folder, ".tell")) do right(H.app_of(path), path, (H.source(path):gsub("\r\n", "\n"))) end end
  local pages = {}
  for _, path in ipairs(H.files("", ".md")) do pages[#pages + 1] = { path, "window", "sound" } end
  for _, path in ipairs(H.files("apps", ".md")) do if not path:find("/fresh/") and not path:find("REFERENCE") then pages[#pages + 1] = { path, H.app_of(path) } end end
  for _, page in ipairs(pages) do
    local code, n = {}, 0
    for l in (H.source(page[1]) .. "\n\n"):gmatch("(.-)\n") do
      n = n + 1
      local c = l:match("^    (.*)$")
      if c then code[#code + 1] = c elseif #code > 0 then
        for i = 2, #page do if right(page[i], ("%s, line %d"):format(page[1], n - #code), table.concat(code, "\n")) then break end end
        code = {}
      end
    end
  end
end
-- fn(line, piece) for each name that isn't given there for the first time
local function names_in(H, app_name, source, fn)
  local need = H.file("need")(H.file)
  local reader, program = need("compiler/pieces"), need("compiler/program")
  local root = reader.tree(source, vocabularies[app_name].units)
  local P = { root = root, app = vocabularies[app_name] }
  local function look(nodes, off)
    for _, n in ipairs(nodes) do
      local a = program.first(n)
      program.each_name(P, n.p, function(t, i, p, in_text)
        if off or n.off then return end
        local new = not in_text and (a == "teach" and i > 1 or a == "each" and i == #p and program.item_name(p) ~= nil
          or i == 1 and program.sign_at(p) == 2 or i == 1 and #p == 1 and #n.kids > 0)
        if not new then fn(n.line, t, p, i) end
      end)
      look(n.kids, off or n.off)
    end
  end
  look(root.kids, false)
end
local function lines_of(source) local r = {} for l in (source .. "\n"):gmatch("(.-)\n") do r[#r + 1] = l end return r end
local function all_there(H)
  local places, signs, count, on_top, missing = 0, 0, 0, 0, {}
  local letters = H.file("letters")
  programs(H, function(app_name, name, source)
    count = count + 1
    local lines, starts, at = lines_of(source), {}, 0
    for i, l in ipairs(lines) do starts[i] = at; at = at + #l + 1 end
    names_in(H, app_name, source, function(line, t, p, i)
      local before = p[i - 1] and vocabularies[app_name].words[p[i - 1].v]
      if lines[line]:find("\t") then return end
      if before and before.signs and #t.v == 1 then signs = signs + 1 return end
      local cut = starts[line] + t.from - 1 + #letters.character(lines[line], t.from)
      for _, rest in ipairs { starts[line] + t.to, starts[line] + #lines[line] } do
        places = places + 1
        local _, by = ask(H, app_name, source:sub(1, cut) .. source:sub(rest + 1), cut)
        if not by[t.v] then missing[#missing + 1] = ("%s, line %d: `%s` in `%s`"):format(name, line, t.v, lines[line])
        elseif by[t.v] <= 5 then on_top = on_top + 1 end
      end
    end)
  end)
  H.check("each word of each program is in the list", #missing == 0, plural(#missing, "missing:\n  ") .. table.concat(missing, "\n  ", 1, math.min(#missing, H.many or 20)))
  H.check("there were places enough", places >= LEAST, ("only %d places in %d programs"):format(places, count))
  H.out(("suggest: %d places in %d programs, %d of them among the first five, and %d single signs left out"):format(places, count, on_top, signs))
end

-- ---------------------------------------------------------------- every value of every word
-- Only from the descriptions: which kinds are wanted, and which each name has
local ANY = { any = true, shown = true, live = true }
local AS_TEXT = { ["file"] = true, ["taught word"] = true }
local PARTS = { list = true, named = true, thing = true, text = true }
local function meet(wanted, kinds)
  for k in pairs(wanted) do
    if ANY[k] or kinds.any or kinds[AS_TEXT[k] and "text" or k] then return true end end
  return false
end
local function through_parts(kinds) for k in pairs(kinds) do if PARTS[k] then return true end end return false end
local TYPED = { ["number"] = "1", ["text"] = '"a"', ["shown"] = "1", ["any"] = "1", ["live"] = '"a"', ["file"] = '"a"', ["taught word"] = '"a"', ["yes or no"] = "yes",
  ["time"] = "1s", ["list"] = "(1, 2)", ["named"] = "(1, 2)", ["thing"] = "cat", ["new thing"] = "cat" }
local function typed(V, t)                                           -- a right value for it
  local k = t.kinds[1]
  if k == "name" then return t.choices and t.choices[1] end
  if TYPED[k] then return TYPED[k] end
  for _, v in ipairs(sorted(V.values)) do if V.values[v].sort == k then return v end end
  for _, v in ipairs(sorted(V.words)) do local w = V.words[v]; if w.sound == "store" and set(w.result)[k] then return "tape" end end
  return "x"
end
local function compared(H, app_name, program, wanted, names, side)   -- names: those the word itself takes. side: the role of the setting that the line gives
  local V = vocabularies[app_name]
  local at = program:find(MARK, 1, true)
  local rows, by = ask(H, app_name, program:sub(1, at - 1) .. program:sub(at + 1), at - 1)
  local wrong, sound = {}, false
  if not rows then return "there is no list" end
  for _, w in pairs(V.words) do sound = sound or w.sound == "turn" end
  local alone = true                                                 -- only one of its own names, or a new thing, can stand here
  for k in pairs(wanted) do alone = alone and (k == "name" or k == "new thing") end
  local function is(v, there, kinds, parted)
    if names[v] then return end
    local fits = there and not alone and meet(wanted, kinds)
    if fits and not by[v] then wrong[#wrong + 1] = "`" .. v .. "` is missing"
    elseif by[v] and not fits and not (there and not alone and not sound and parted) then wrong[#wrong + 1] = "`" .. v .. "` can't be there" end
  end
  for v, w in pairs(V.words) do
    local kinds, parted = set(w.finds and { "yes or no" } or w.result), false
    if w.parts then
      kinds.any = nil
      for _, list in pairs(w.parts) do parted = parted or meet(wanted, set(list)) end
      if ANY[next(wanted)] then kinds.any = true end
    elseif (w.most or 1) == 0 then parted = through_parts(kinds) end
    if w.by_name then kinds.any = true end
    is(v, w.value and (not sound or w.sound and w.sound ~= "control" and w.sound ~= "store"), kinds, parted)
  end
  for v, s in pairs(V.settings) do is(v, not sound or s.sound and (not side or (s.sound == "each side") == (side == "each side")), set(s.kinds), through_parts(set(s.kinds))) end
  for v, x in pairs(V.values) do if not V.words[v] then is(v, x.sort and not sound, { [x.sort or ""] = true }) end end
  table.sort(wrong)
  return table.concat(wrong, ", ")
end
local function around(V, w)                                          -- what stands above a line with that word
  if not w.under then return "cat\n  " end
  for _, v in ipairs(sorted(V.words)) do
    local o = V.words[v]
    if o.opens == w.under and not o.under then
      local line = v
      for _, t in ipairs(o.takes) do if not t.maybe then line = line .. " " .. typed(V, t) end end
      return "cat\n  " .. line .. "\n    "
    end
  end
end
-- The rows that show how to type a value: is one there for each value that is typed, and is it right?
local TYPES = { ["number"] = true, ["time"] = true, ["text"] = true, ["live"] = true, ["file"] = true, ["taught word"] = true }
local function size(V, v)                                            -- of a time in seconds, or of a number
  if type(v) == "number" then return v end
  local n, unit = tostring(v):match("^(%-?[%d.]+)(%a*)$")
  local seconds = unit == "s" and 1 or unit == "ms" and 0.001 or V.units[unit or ""] and V.units[unit].seconds() or 1
  return n and tonumber(n) * seconds
end
local function typed_rows(H, app_name, w, at, line, rest)            -- line: up to that value. rest: what has to come after it
  local V, takes = vocabularies[app_name], {}
  for k = at, w.says.any_order and not (w.live and at == 1) and #w.takes or at do takes[#takes + 1] = w.takes[k] end
  local must = false
  for _, t in ipairs(takes) do must = must or not t.maybe end
  local wanted = 0
  for _, t in ipairs(takes) do if not (must and t.maybe) then
    local any = false
    for _, k in ipairs(t.kinds) do any = any or TYPES[k] end
    if any then wanted = wanted + 1 end
  end end
  local rows, by = ask(H, app_name, line, #line)
  local found = 0
  for _, r in ipairs(rows or {}) do if r.kind == "typed" then
    found = found + 1
    if #r.help > 174 then return "`" .. r.name .. "` says more than fits: " .. r.help end      -- the longest help of an app, and an editor has room for that
    local lua, n, why = H.compiler.compile(line .. r.name .. rest, V)
    if not lua then return ("with `%s` it says: line %s: %s"):format(r.name, tostring(n), tostring(why)) end
    local fits = false
    for _, t in ipairs(takes) do
      local n = size(V, r.name)
      fits = fits or not n or not ((t.from and n < size(V, t.from)) or (t.above and n <= size(V, t.above)) or (t.to and n > size(V, t.to)) or (t.whole and n % 1 ~= 0))
    end
    if not fits then return "`" .. r.name .. "` is outside of its limits" end
    if not (" " .. r.example .. " "):find(r.name, 1, true) then return ("the example `%s` hasn't got `%s`"):format(r.example, r.name) end
  end end
  if found < wanted or wanted == 0 and found > 0 then return ("%d rows to type, and %d values are typed"):format(found, wanted) end
  return ""
end
-- One whose values are all typed: each row is taken in turn, and then those behind it, until there is none. Then the line has to be right
local function all_the_way(H, app_name, line, tail, depth)
  local more = false
  for _, r in ipairs(ask(H, app_name, line, #line) or {}) do
    more = true
    local why = depth < 9 and all_the_way(H, app_name, line .. r.name .. " ", tail, depth + 1) or depth >= 9 and "it never ends" or ""
    if why ~= "" then return why end
  end
  if more then return "" end
  local lua, n, why = H.compiler.compile(line .. tail, vocabularies[app_name])
  return lua and "" or ("`%s`: line %s: %s"):format(line, tostring(n), tostring(why))
end
local function all_typed(H, app_name)
  local V, wrong, n, turn = vocabularies[app_name], {}, 0, nil
  for v, w in pairs(V.words) do if w.sound == "turn" then turn = v end end
  local function look(what, ...)
    n = n + 1
    local ok, why = pcall(...)
    if why ~= "" or not ok then wrong[#wrong + 1] = what .. ": " .. tostring(why) end
  end
  for _, v in ipairs(sorted(V.words)) do
    local w = V.words[v]
    local left_edge = w.sound == "control" or w.sound == "store"
    local start = not turn and around(V, w) or left_edge and "x = 0\n" or "x = 0\ntape = memory 1s\nevery " .. turn .. "\n  tape += 1\n  "
    local line = start .. (w.value and not w.by_name and "it_is = " or "") .. v
    local tail = left_edge and "\nevery " .. turn .. "\n  " .. (w.sound == "store" and "it_is += 1" or "y = it_is") or ""
    if not turn or w.sound then for i, t in ipairs(w.takes) do
      local rest = ""
      for k = i + 1, #w.takes do if not w.takes[k].maybe then rest = rest .. " " .. typed(V, w.takes[k]) end end
      if w.sound == "control" then
        if i == 1 then look(v, all_the_way, H, app_name, line .. " ", tail, 0) end
      elseif not turn or not t.maybe then look(v .. ", value " .. i, typed_rows, H, app_name, w, i, line .. " ", rest .. tail) end
      line = line .. " " .. (typed(V, t) or "a")
    end end
  end
  for _, v in ipairs(sorted(V.settings)) do
    local s = V.settings[v]
    if not turn or s.sound then look(v .. " = ", typed_rows, H, app_name, { takes = { { kinds = s.kinds, from = s.says.from, above = s.says.above, to = s.says.to, whole = false } }, says = {} }, 1,
      (turn and "every " .. turn or "cat") .. "\n  " .. v .. " = ", "") end
  end
  H.check("in " .. app_name .. " each value to type is shown, and right", #wrong == 0 and n > 0, table.concat(wrong, "\n  "))
end
local function all_fit(H, app_name)
  vocabularies[app_name] = vocabularies[app_name] or H.vocabulary(app_name)
  local V, wrong, n, turn = vocabularies[app_name], {}, 0, nil
  for v, w in pairs(V.words) do if w.sound == "turn" then turn = v end end
  local function look(program, wanted, names, side)
    n = n + 1
    local ok, why = pcall(compared, H, app_name, program, wanted, names, side)
    if why ~= "" or not ok then wrong[#wrong + 1] = ("%s: %s"):format(program:gsub("\n", "/"), tostring(why)) end
  end
  for _, v in ipairs(sorted(V.words)) do
    local w = V.words[v]
    local start = turn and "tape = memory 1s\nevery " .. turn .. "\n  " or around(V, w)
    local line = start .. (w.value and not w.by_name and "it_is = " or "") .. v
    local left_edge = w.sound == "control" or w.sound == "store"
    if turn and not left_edge and w.sound or not turn then for i, t in ipairs(w.takes) do if not (turn and t.maybe) then
      local wanted, names = set(t.kinds), set(t.choices)
      if w.says.any_order and not (w.makes and i == 1) then
        for k = i, #w.takes do if not (turn and w.takes[k].maybe) then for _, kind in ipairs(w.takes[k].kinds) do wanted[kind] = true end for _, c in ipairs(w.takes[k].choices or {}) do names[c] = true end end end end
      look(line .. " " .. MARK, wanted, names)
      line = line .. " " .. (typed(V, t) or "a")
    end end end
  end
  for _, v in ipairs(sorted(V.settings)) do
    local s = V.settings[v]
    if not turn or s.sound then look((turn and "every " .. turn or "cat") .. "\n  " .. v .. " = " .. MARK, set(s.kinds), {}, s.sound) end
  end
  H.check("in " .. app_name .. " each name fits", #wrong == 0, table.concat(wrong, "\n  "))
  H.check("in " .. app_name .. " there was something to look at", n > 0, "nothing")
end

-- ---------------------------------------------------------------- whatever is typed
local function never_an_error(H)
  local n, seen, first = 0, 0, nil
  local function try(app_name, name, source, at)
    seen = seen + 1
    local ok, why = pcall(ask, H, app_name, source, at)
    if not ok then first = first or ("%s, after %d letters: %s"):format(name, at, type(why) == "table" and tostring(why.text) or tostring(why)) end
  end
  programs(H, function(app_name, name, source)
    n = n + 1
    if n % 5 ~= 0 and #source > 100 then return end                  -- every fifth, and all the small ones
    for at = 0, #source do try(app_name, name, source:sub(1, at), at) end
    local lines, at = lines_of(source), 0
    for i in ipairs(lines) do                                        -- without that line, and the caret where the next one begins
      local r = {}
      for k, l in ipairs(lines) do if k ~= i then r[#r + 1] = l end end
      try(app_name, name, table.concat(r, "\n"), math.min(at, #table.concat(r, "\n")))
      at = at + #lines[i] + 1
    end
  end)
  H.check("nothing that is typed ends in an error", first == nil and seen > 1000, first or seen .. " places")
end

-- ---------------------------------------------------------------- how much work
-- An answer is felt at once within 100 ms (Nielsen 1993, "Response times"). A quarter of that is for Tell, the rest for the editor and the way there.
-- One of Lua's own instructions takes 3.79 ns (tests/work.lua): 25 ms are 6.6 million. Counted, it says the same on a busy computer
local MOST, EVERY, LINES = 6600000, 1000, 1000
local function long_program(H)
  local source, parts, n = H.source("apps/games/examples/coin_rush.tell"), {}, 0
  local words = vocabularies.games or H.vocabulary("games")
  local names = {}
  for a in ("\n" .. source):gmatch("\n([%a_]+)\n") do if not words.words[a] then names[a] = true end end
  for a in ("\n" .. source):gmatch("\n([%a_]+) = ") do if not words.settings[a] then names[a] = true end end
  while n < LINES do
    local part = source:gsub("[%a_]+", function(w) return names[w] and w .. "_" .. (("x"):rep(#parts % 26) .. "y") or w end)
    parts[#parts + 1] = part
    n = n + select(2, part:gsub("\n", ""))
  end
  return table.concat(parts, "\n") .. "\n"
end
local function work(H)
  local long = long_program(H)
  for _, c in ipairs { { "right", "" }, { "with a mistake", "els\n  print 5\n" } } do
    local source, looks = c[2] .. long .. "print sc", 0
    ask(H, "games", source, #source)
    local can = _VERSION == "Lua 5.4" and debug and debug.sethook
    if can then
      debug.sethook(function() looks = looks + 1 end, "", EVERY)
      ask(H, "games", source, #source)
      debug.sethook()
    end
    local from, rows = os.clock(), nil
    for _ = 1, 5 do rows = ask(H, "games", source, #source) end
    H.check("the long program " .. c[1] .. " has a list", rows ~= nil and #rows >= 20, rows and #rows or "none")
    H.check("the list in a long program " .. c[1] .. " is quick", looks * EVERY <= MOST, ("%d instructions, and %d are allowed"):format(looks * EVERY, MOST))
    H.out(("suggest: a program of %d lines %s: %.1f ms%s"):format(select(2, source:gsub("\n", "")) + 1, c[1], (os.clock() - from) / 5 * 1000,
      can and (", %d instructions"):format(looks * EVERY) or ""))
  end
end

-- One row of many, taken in real programs and in those of SOUND.md: the compiler has to take it (tests/taken.lua, which does all of them by hand)
local SMALL = 1500                                                   -- bytes: each row is compiled some times
local PLACES, ONE_OF = 7, { sound = 2, other = 53 }                  -- of all places, and of the rows at one: so it takes a few seconds
local function one_of(many) local n = 0; return function() n = n + 1; return n % many == 0 end end
local function taken(H)
  local how, all = H.file("tests/taken"), { sound = {}, other = {} }
  for _, g in ipairs(how.programs(H)) do if #g[3] <= SMALL then table.insert(all[g[1] == "sound" and "sound" or "other"], g) end end
  for _, what in ipairs { "sound", "other" } do
    local count, refused = how.all_of(H, all[what], { place = one_of(PLACES), row = one_of(ONE_OF[what]), tries = 100 })
    local wrong = {}
    for _, x in pairs(refused) do if not x[3] then wrong[#wrong + 1] = ("%d times: %s"):format(x[1], x[2]) end end
    table.sort(wrong)
    H.check("the compiler takes the rows of the list, " .. what, #wrong == 0 and count > 150, count .. " rows\n  " .. table.concat(wrong, "\n  "))
    H.out(("suggest: %d rows taken in programs, %s"):format(count, what == "sound" and "sounds" or "all others"))
  end
end
local function main(H)
  local list = H.file("tests/places")
  for i, c in ipairs(list) do
    local name = ("place %d: %s: %s"):format(i, c[1], (c[2]:gsub("\n", "/"):gsub("\r", "")))
    H.try(name, function() local wrong = place(H, c); H.check(name, wrong == "", wrong) end)
  end
  local said, there, wrong = H.file("compiler/parts_said"), {}, {}
  for _, l in pairs(H.file("parts")) do for part in pairs(l) do if part ~= "item" then there[part] = true end end end
  for part in pairs(there) do if not (said[part] and said[part].help and said[part].example) then wrong[#wrong + 1] = part end end
  for part in pairs(said) do if not there[part] then wrong[#wrong + 1] = part end end
  H.check("each part after a dot says what it is", #wrong == 0, table.concat(wrong, ", "))
  all_there(H)
  for _, name in ipairs(H.apps()) do all_fit(H, name) end
  all_fit(H, me)
  for _, name in ipairs(H.apps()) do all_typed(H, name) end
  all_typed(H, me)
  taken(H)
  never_an_error(H)
  work(H)
end
return { app = app, main = main, long = "long" }
