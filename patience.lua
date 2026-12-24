-- How long a calculation may go on while everything else waits. It is asked now and then, with when the calculation
-- began, and says one of three things: nothing (go on), "give way" (let the others go first) or "give up" (it has no
-- end). A patience has: worked(n), told each time so many more rounds were done; now(), what it counts by; ask(began,
-- can): can it give way here? Where it can, it is never given up. most: when it gives up, in words.
local function patience(now, worked, way, up, unit)
  local function ask(began, can)
    local gone = now() - began
    if gone > way and can then return "give way" end
    if gone > up then return "give up" end
  end
  return { now = now, worked = worked, ask = ask, most = up .. unit }
end
-- By the clock of the processor. So a slow computer gives way earlier than a fast one, and what a long calculation does
-- beside the rest differs. clock: how many seconds it has worked. Three steps of 1/60 s, and as long as a person waits
-- before they think that nothing happens any more; chosen 2026-12-23.
local WAY, UP = 0.05, 5
local function by_clock(clock) return patience(clock, function() end, WAY, UP, " seconds") end
-- By rounds: the same on every computer, however long it takes there. way, up: after how many. Only with this one do
-- programs with a long calculation do the same things at the same times everywhere.
local function by_rounds(way, up)
  local done = 0
  return patience(function() return done end, function(n) done = done + n end, way, up, " rounds")
end
return { by_clock = by_clock, by_rounds = by_rounds }
