-- Tell in, Lua out. It runs nothing and knows no app: what an app brings comes in as a table, and is only read.
-- Runs on Lua 5.1 to 5.5, LuaJIT and Luau. What it gives needs only runtime.lua.
-- Here is the order of the steps, and what is done with a mistake. The steps stand in compiler/, one
-- file each: lines become pieces, a first look finds all names, each line is looked at as a whole (is it a way of
-- writing people bring from elsewhere?) and becomes Lua, and at the end come the doubts that only the whole program can
-- raise. A mistake may come with the person's own line put right; `compile` tries that line first.
return function(need)
local limits, messages = need("limits"), need("compiler/messages")
local pieces, program, names = need("compiler/pieces"), need("compiler/program"), need("compiler/names")
local lines, begins, doubts, write = need("compiler/lines"), need("compiler/begins"), need("compiler/doubts"),
  need("compiler/write")
local steps, to_lua, to_cpp = need("compiler/sound/steps"), need("compiler/sound/to_lua"), need("compiler/sound/to_cpp")
local language, code, suggest = need("language"), messages.code, need("compiler/suggest")

local TOO_MUCH = "This is too much in one place for Tell. Split it up: teach a word for a part of it."

-- What whoever loads the Lua may ask about it. The test of a rule may become true while none of the program's lines
-- runs, if it asks something from outside: the time, a file, chance. Itself, or through a word of the person's own.
local function facts_of(app, map, written)
  local all, asks = { words = {}, did = false }, { words = {}, did = false }
  for _, out in ipairs(written) do if not out.muted then write.note(all, out); write.note(asks, out.asks) end end
  local function outside(words)
    for w in pairs(words) do if app.words[w].changes then return true end end
    return false
  end
  return { map = map, words = all.words, outside = outside(asks.words) or asks.did and outside(all.words) }
end
-- All lines read, and each made to Lua: P, the blocks for write.lua, and all writers
local function read(source, app, files, guess)
  local P = program.new(pieces.tree(source, app.units), app, guess, files and files.shared or 0)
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
  return P, blocks, written
end
-- A sound is done by its own Lua and never by the runtime, so the program itself does nothing then. What it became
-- stands in its facts
local function silent(app)
  local P, blocks = read("", app)
  return write.whole(P, blocks)
end
-- files: see `compile`. guess: the line that is surely wrong, where a better message may be found
local function turn(source, app, files, guess)
  local P, blocks, written = read(source, app, files, guess)
  local sound = steps.sound_of(P, function(sums) return (read(sums.text, sums.app)) end)
  local lua, map
  if sound then lua, map = silent(app) else lua, map = write.whole(P, blocks) end
  local facts = facts_of(app, map, written)
  if sound then
    sound.lua = to_lua.whole(sound)
    facts.sound, facts.outside = sound, false
  end
  return { lua = lua, facts = facts }
end

-- What the person may have meant is only asked about a line that surely is wrong, so no right program is ever refused
-- by a guess.
local function attempt(source, app, files)                           -- gives yes and what it became, or no and why
  local ok, r = pcall(turn, source, app, files)
  if ok or type(r) ~= "table" then return ok, r end
  if r.late then return false, r end                                 -- that line itself is right
  -- above: the line the wrong ones are under, like `bag = [`
  local _, better = pcall(turn, source, app, files, r.above or r.line)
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
    local fine, other = attempt(messages.put(source, m.line, fix, rest), app, files)
    if fine or type(other) == "table" and (other.line ~= m.line or other.needs_lines or other.late) then
      return messages.join(m.lead, code(fix), rest and ", and under it " or "", rest and code(rest) or ""), true end
    if type(other) ~= "table" then break end
    if not other.fix then text = messages.join(text, text ~= "" and " " or "", other.text) end
    fix, rest = other.fix, other.rest or rest
  end
  return text, false
end
-- app: the vocabulary, plain data (kit.lua says what stands in it). It is only read.
-- files: what whoever put a program together from several files knows of it. shared: so many lines at the top come from
-- others. where(line, at): how a line is called in a message about line `at`. Without `files` it is all one file.
-- Gives the Lua text and facts about it: map (where Tell's lines are in it), words (the app's words it has) and outside
-- (a rule of it may become true while nothing of it runs). A program with a line `every sample` is a sound, and has
-- `sound` too: what steps.lua gives, and as `lua` the text that plays it (compiler/sound/to_lua.lua). Or nil, the
-- line and the text of a mistake in the program. A bug in Tell itself is thrown.
local function compile(source, app, files)
  local ok, m = attempt(source, app, files)
  if ok then return m.lua, m.facts end
  if type(m) ~= "table" then
    if limits.too_deep(tostring(m)) then return nil, 1, TOO_MUCH end
    error(m, 0)
  end
  local text, works = try_fix(m, source, app, files)
  -- the guess leads nowhere, and the first message knows the right word
  if m.first and not works and m.first.slip then m, text = m.first, m.first.text end
  return nil, m.line, messages.finish(text, source, m.line, files and files.where)
end
-- cpp(facts.sound, "Echo"): the same sound as a C++ header with a struct of that name
-- suggest(source, line, before, app, files): the words that can stand at the caret, see compiler/suggest.lua
return { language = language, compile = compile, suggest = suggest, cpp = to_cpp.cpp, TOO_MUCH = TOO_MUCH }
end
