-- Which line of the program is being done? Lua knows only the lines of the Lua that the compiler made, so here is all
-- that Tell asks `debug` for while a program runs.
-- Takes the runtime, and of `inside` only `kept`. Gives W, and adds T.line_of and T.trace to the runtime.
-- Keeps `programs` between two moments.
return function()
local floor = math.floor
return function(T, inside)
local kept, W = inside.kept, {}
kept.programs = {}
-- A Lua may have no `debug`, or only a part: then a mistake while it runs has no line, and who wrote the app gets no
-- trace. Nothing else is missing.
local function trace_of(co)                                          -- of a task, or of here
  if not (debug and debug.traceback) then return "" end
  if co then return debug.traceback(co) end
  return debug.traceback()
end
local function source_of(fn)                                         -- what its text is called, and its first line
  if debug and debug.info then return debug.info(fn, "s"), debug.info(fn, "l") end
  if not (debug and debug.getinfo) then return nil end
  local i = debug.getinfo(fn, "S")
  return i.short_src, i.linedefined
end
-- kept.programs: those whose lines may still run, { program, source, line }. source: what its text is called, line: its
-- first one. The one that runs is the last. The others were replaced, and some of their things go on
local function known(program)
  local source, line = source_of(program.run)
  return { program = program, source = source, line = line }
end
-- a line below `run` of what the compiler made -> the line of the program
function T.line_of(map, below)
  for i = 1, #map, 2 do
    local line = below - map[i]
    if line >= 1 and line <= map[i + 1] then return line end
  end
end
-- a line of a program that was replaced -> the line it is now, in the one that runs. Nothing if its block is another
local function moved_to(old, line)
  for name, b in pairs(old.blocks) do
    local now = T.program.blocks[name]
    for i, l in ipairs(b.at) do if l == line then return now and now.same == b.same and now.at[i] or nil end end
  end
end
-- A line below `run` of one of kept.programs -> yes, and the line it is now, in the program that runs. That isn't known
-- if its block was replaced: a taught word may still go on for a thing that wasn't
local function line_now(p, below)
  local line = T.line_of(p.program.map, below)
  if not line or p.program == T.program then return line ~= nil, line end
  return true, moved_to(p.program, line)
end
-- Two programs that were made ready may be called the same. Then a line only counts if both say the same: `said` is
-- what the ones before said, and `line` that of the next one
local function agreed(said, line)
  if said == nil or said.line == line then return { line = line } end
  return { unsure = true }
end
-- `line` of the text that Lua calls `source`: nothing if it isn't of a program, or a table with the line it is now
local function line_at(source, line)
  local said
  for _, p in ipairs(line and kept.programs or {}) do if p.source == source then
    local yes, now = line_now(p, line - p.line)
    if yes then said = agreed(said, now) end
  end end
  return said
end
local function begins(fn)                                            -- the line where these lines begin
  local said = line_at(source_of(fn))
  return said and said.line
end
-- What is being done that many functions further out: what its text is called, and the line. Nothing if there is none.
-- co: a task that went wrong, and then 0 is where it did
local function place_at(level, co)
  if debug and debug.info then
    if co then return debug.info(co, level, "sl") end
    return debug.info(level + 1, "sl")
  end
  local ask, i = debug and debug.getinfo, nil
  if not ask then return nil end
  if co then i = ask(co, level, "Sl") else i = ask(level + 1, "Sl") end
  if i then return i.short_src, i.currentline end
end
-- The line of the program that is being done here, or was in that task: the innermost one, or the outermost. Never from
-- a traceback: Lua writes only the 10 innermost levels and the 11 outermost into one. Lua counts to a level from the
-- innermost each time, so 10000 of them take 0.07 s (Lua 5.4, measured 2026-12-26). There may be 200000, if a word of
-- an app does itself without an end. Then the first 10000 are looked at, and the last 100: each task begins with a line
-- of the program, and a test with a few of Tell's around it
local function line_in(co, outermost)
  local level, r, there, said, near = 0, nil, nil, nil, nil
  local function look(at_level)
    local source, at = place_at(at_level, co)
    there, said = source ~= nil, source and line_at(source, at)
    if said and (said.unsure or said.line) and (outermost or not r) then r = said end
    return there
  end
  while look(level) and level < 10000 and (outermost or not r) do level = level + 1 end
  if there and (outermost or not r) then
    local last, over = level, level * 2
    while look(over) do last, over = over, over * 2 end
    while over - last > 1 do
      local middle = floor((last + over) / 2)
      if look(middle) then last = middle else over = middle end
    end
    near, r = r, nil                                                 -- looking for the last one may have come by a line
    for i = math.max(level, last - 100), last do look(i) end
  end
  r = r or near
  return r and r.line
end
-- Where something went wrong, asked right there, or later of the task it was in: { line, trace }. The second is for who
-- wrote the app or Tell, so what the person did wrong has none
local function where(bad, co, outermost)
  return { line = line_in(co, outermost), trace = type(bad) ~= "table" and trace_of(co) or nil }
end
function T.trace() return where() end
W.known, W.moved_to, W.line_at, W.begins = known, moved_to, line_at, begins
W.place_at, W.line_in, W.where = place_at, line_in, where
return W
end
end
