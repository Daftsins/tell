-- Tell in, Lua out. It runs nothing and knows no app: what an app brings comes in as a table, and is only read.
-- Runs on Lua 5.1 to 5.5, LuaJIT and Luau. What it gives needs only the runtime (runtime.lua).
-- Here is the order of the steps, and what is done with a mistake. The steps stand in compiler/, one
-- file each: lines become pieces, a first look finds all names, each line is looked at as a whole (is it a way of
-- writing people bring from elsewhere?) and becomes Lua, and at the end come the doubts that only the whole program can
-- raise. A mistake may come with the person's own line put right; `compile` tries that line first.
-- Refused is only a line that breaks a rule, or that Tell can't do. A line that can be done but looks like a slip,
-- never gets its turn or changes nothing gets a remark (`remark` in messages.lua), and the program runs.
return function(need)
local limits, messages = need("limits"), need("compiler/messages")
local pieces, program, names = need("compiler/pieces"), need("compiler/program"), need("compiler/names")
local lines, begins, doubts, write = need("compiler/lines"), need("compiler/begins"), need("compiler/doubts"),
  need("compiler/write")
local card = need("compiler/card")
local steps, to_lua, to_cpp = need("compiler/sound/steps"), need("compiler/sound/to_lua"), need("compiler/sound/to_cpp")
local language, code, suggest = need("language"), messages.code, need("compiler/suggest")

local TOO_MUCH = "This is too much in one place for Tell. Split it up: teach a word for a part of it."

-- What whoever loads the Lua may ask about it. The test of a rule may become true while none of the program's lines
-- runs, if it asks something from outside: the time, a file, chance, a value that is in the host. Itself, or through a
-- word of the person's own.
local function facts_of(app, map, written)
  local all, asks = { words = {}, did = false, host = false }, { words = {}, did = false, host = false }
  for _, out in ipairs(written) do if not out.muted then write.note(all, out); write.note(asks, out.asks) end end
  local function outside(facts)
    for w in pairs(facts.words) do if app.words[w].changes then return true end end
    return facts.host
  end
  return { map = map, words = all.words, outside = outside(asks) or asks.did and outside(all) }
end
-- All lines read, and each made to Lua: P, the blocks for write.lua, and all writers
local function read(source, app, files, how)
  local P = program.new(pieces.tree(source, app.units), app, how or {}, files and files.shared or 0)
  names.look(P)
  local blocks, written = {}, {}
  local function add(nodes, scope)
    doubts.whiles(P, nodes, scope)
    local rules, others = lines.whole(P, nodes, scope)
    written[#written + 1] = rules; written[#written + 1] = others
    blocks[#blocks + 1] = begins.block(P, nodes, scope, rules, others)
  end
  add(P.root.kids, P.main)
  for _, k in ipairs(P.order) do add(k.node.kids, k) end             -- an outer thing before its parts
  doubts.look(P)                                                     -- needs the notes of all lines
  local cards = card.cards(P, blocks)
  for _, b in ipairs(blocks) do
    b.given, b.words, b.card, b.off = begins.given(P, b), card.words(b.scope), cards[b.scope], card.is_off(b.scope)
    b.taught, b.unset = b.card and card.taught(b.scope), begins.unset(P, b.scope)
    b.quiet = begins.quiet(b.scope)
  end
  return P, blocks, written
end
-- A sound is done by its own Lua and never by the runtime, so the program itself does nothing then. What it became
-- stands in its facts
local function silent(app)
  local P, blocks = read("", app)
  return write.whole(P, blocks)
end
-- For whoever has no program running: each thing at the left edge that is there, and `Program`, with its rows
local function cards_of(P, blocks)
  local r = {}
  for _, b in ipairs(blocks) do
    if b.card and not b.scope.outer and not b.off then r[b.scope.name] = card.shown(P, b) end end
  return r
end
-- The same for the words that were taught. A part has its own, as `lamp.bulb`
local function taught_of(blocks)
  local r = {}
  local function called(scope) return scope.outer and called(scope.outer) .. "." .. scope.shown or scope.name end
  for _, b in ipairs(blocks) do if not b.off then r[called(b.scope)] = b.taught end end
  return r
end
local function in_order(typed)                                       -- as they stand in the program
  table.sort(typed, function(a, b)
    if a.line ~= b.line then return a.line < b.line end
    return a.from < b.from
  end)
  return typed
end
-- files: see `compile`. how: { guess, others, tried }, see `new` in compiler/program.lua
local function turn(source, app, files, how)
  local P, blocks, written = read(source, app, files, how)
  local sound = steps.sound_of(P, function(sums) return (read(sums.text, sums.app)) end)
  local lua, map
  if sound then lua, map = silent(app) else lua, map = write.whole(P, blocks) end
  local facts = facts_of(app, map, written)
  facts.typed, facts.remarks = in_order(P.typed), P.remarks
  if app.puts or app.saves then
    facts.cards, facts.taught = sound and {} or cards_of(P, blocks), sound and {} or taught_of(blocks) end
  if sound then
    sound.lua = to_lua.whole(sound)
    facts.sound, facts.outside = sound, false
  end
  return { lua = lua, facts = facts }
end

-- What the person may have meant is only asked about a line that surely is wrong, so no right program is ever refused
-- by a guess. others: see `new` in compiler/program.lua
local function attempt(source, app, files, others)                   -- gives yes and what it became, or no and why
  local ok, r = limits.through(pcall(turn, source, app, files))
  if ok or type(r) ~= "table" then return ok, r end
  if r.late then return false, r end                                 -- that line itself is right
  -- above: the line the wrong ones are under, like `bag = [`
  local how = { guess = { [r.above or r.line] = true }, others = others }
  local _, better = limits.through(pcall(turn, source, app, files, how))
  if type(better) == "table" and better.fix and not r.fix then better.first = r end
  return false, better
end
-- Is the line that m shows right? One line may need more than one thing, and what is still wrong after it is said too.
-- gives the text of the message, and whether the line works
local function try_fix(m, source, app, files)
  local text, fix, rest, seen, tries = m.text, m.fix, m.rest, {}, 0
  -- no line in any test needs more than 2 tries (measured 2026-12-23)
  while fix and not seen[fix] and tries < 10 do
    tries = tries + 1
    seen[fix] = true
    local fine, other = attempt(messages.put(source, { [m.line] = { fix, rest } }), app, files)
    if fine or type(other) == "table" and (other.line ~= m.line or other.needs_lines or other.late) then
      return messages.join(m.lead, code(fix), rest and ", and under it " or "", rest and code(rest) or ""), true end
    if type(other) ~= "table" or other.line ~= m.line then break end
    if not other.fix then text = messages.join(text, text ~= "" and " " or "", other.text) end
    fix, rest = other.fix, other.rest or rest
  end
  return text, false
end
-- Many lines put right, each on a line of its own: which of them work? All are read in one go, and a second time for
-- the better messages about those that don't, for each reading costs as much as the whole program. Only if one of them
-- makes another line wrong they are read in two halves. fixes: line -> a list with the line put right. Gives line ->
-- yes, or its mistake, or no if nobody knows it
local function try_all(fixes, source, app, files)
  local lines, said = {}, {}
  for line in pairs(fixes) do lines[#lines + 1] = line end
  table.sort(lines)
  local function all(guess, which)                                   -- gives what the readers of these lines found
    local tried, some = { lines = {}, wrong = {}, right = {} }, {}
    for _, line in ipairs(which) do tried.lines[line], some[line] = true, fixes[line] end
    local how = { guess = guess, tried = tried }
    local ok, r = limits.through(pcall(turn, messages.put(source, some), app, files, how))
    -- it was wrong before the lines were read one by one
    if not ok and type(r) == "table" and tried.lines[r.line] then tried.wrong[r.line], ok = r, true end
    return ok and tried or nil
  end
  local function go(which)
    if not which[1] then return end
    local tried = all(nil, which)
    if not tried then
      if not which[2] then said[which[1]] = false return end
      local half, a, b = math.floor(#which / 2), {}, {}
      for i, line in ipairs(which) do table.insert(i <= half and a or b, line) end
      go(a); go(b)
      return
    end
    local wrong, left, guess = {}, {}, {}
    for _, line in ipairs(which) do
      local m = tried.wrong[line]
      said[line] = m or tried.right[line]
      if m and not m.late then wrong[#wrong + 1] = line; guess[m.above or line] = true
      elseif said[line] == nil then left[#left + 1] = line end
    end
    local better = wrong[1] and all(guess, wrong)
    for _, line in ipairs(better and wrong or {}) do said[line] = better.wrong[line] or said[line] end
    if #left < #which then go(left) else for _, line in ipairs(left) do said[line] = false end end
  end
  go(lines)
  return said
end
-- The same for remarks with a line put right: like `try_fix` for each, but all of them together. Gives the texts
local function fixed(remarks, source, app, files)
  local texts, left = {}, {}
  for _, m in ipairs(remarks) do
    texts[m] = m.text
    if m.fix then left[#left + 1] = { m = m, fix = m.fix, seen = {} } end
  end
  while left[1] do
    local fixes, now, later = {}, {}, {}
    for _, x in ipairs(left) do                                      -- a line may have two remarks
      local first = not fixes[x.m.line]
      if first then fixes[x.m.line] = { x.fix } end
      table.insert(first and now or later, x)
    end
    local said = try_all(fixes, source, app, files)
    for _, x in ipairs(now) do
      local m, other = x.m, said[x.m.line]
      x.seen[x.fix] = true
      if other == true then texts[m] = messages.join(m.lead, code(x.fix))
      elseif m.only then texts[m] = nil
      elseif m.alone then                                            -- it has its text already
      elseif type(other) == "table" and other.fix and not other.rest and not x.seen[other.fix] then
        x.fix = other.fix
        later[#later + 1] = x
      elseif type(other) == "table" and not other.fix then
        texts[m] = messages.join(texts[m], texts[m] ~= "" and " " or "", other.text) end
    end
    left = later
  end
  return texts
end
-- P.remarks as they are told: { line, text, from, to, once }, by their lines and then by their letters, the same one
-- only one time
local function told(remarks, source, app, files)
  local texts, r, seen = fixed(remarks, source, app, files), {}, {}
  for _, m in ipairs(remarks) do if texts[m] then
    local text = messages.finish(texts[m], source, m.line, files and files.where)
    local key = ("%d %d %d %s"):format(m.line, m.from, m.to, text)
    if not seen[key] then
      r[#r + 1] = { line = m.line, text = text, from = m.from, to = m.to, once = m.once } end
    seen[key] = true
  end end
  table.sort(r, function(a, b)
    for _, k in ipairs { "line", "from", "to" } do if a[k] ~= b[k] then return a[k] < b[k] end end
    return a.text < b.text
  end)
  return r
end
-- app: the vocabulary, plain data (kit.lua says what stands in it). It is only read.
-- files: what whoever put a program together from several files knows of it. shared: so many lines at the top come from
-- others. where(line, at): how a line is called in a message about line `at`. Without `files` it is all one file.
-- Gives the Lua text and facts about it: map (where Tell's lines are in it), words (the app's words it has), outside
-- (a rule of it may become true while nothing of it runs), and typed: the texts typed as values of words of apps, from
-- top to bottom, also on lines that are off (`typed` in program.lua says what each has), and remarks: a list of { line,
-- text, from, to, once }, what may not be meant though it can be done, with the first and last letter in that line.
-- once: it is about a test that is looked at right at the start, and holds only if that says no, while it runs.
-- A program with a line `every sample` is a sound, and has `sound` too: what steps.lua gives, and as `lua` the text
-- that plays it (compiler/sound/to_lua.lua). With an app that says `puts` or `saves` there are also `cards`: thing ->
-- with which values it begins, and `taught`: thing -> its words (compiler/card.lua). Both have `Program` too. Or nil,
-- the line and the text of a mistake in the program. A bug in Tell itself is thrown.
local function compile(source, app, files)
  local ok, m = attempt(source, app, files)
  if ok then
    m.facts.remarks = told(m.facts.remarks, source, app, files)
    return m.lua, m.facts
  end
  if type(m) ~= "table" then
    if limits.too_deep(tostring(m)) then return nil, 1, TOO_MUCH end
    error(m, 0)
  end
  local text, works = try_fix(m, source, app, files)
  if m.only and not works then
    m = select(2, attempt(source, app, files, true))
    text, works = try_fix(m, source, app, files)
  end
  -- the guess leads nowhere, and the first message knows the right word
  if m.first and not works and m.first.slip then m, text = m.first, m.first.text end
  return nil, m.line, messages.finish(text, source, m.line, files and files.where)
end
-- cpp(facts.sound, "Echo"): the same sound as a C++ header with a struct of that name
-- suggest(source, line, before, app, files): the words that can stand at the caret, see compiler/suggest.lua
return { language = language, compile = compile, suggest = suggest, cpp = to_cpp.cpp, TOO_MUCH = TOO_MUCH }
end
