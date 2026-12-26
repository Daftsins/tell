-- What the lines around a line bring for it: `here`. Every one is made here, so this file says which fields there are,
-- and what lines under each kind of line take over. Nobody sets a field afterwards. What stands in `vars` and `used`
-- changes, and a `try` notes in its own table what its lines do.
--   vars: value -> "later" (no line gave it yet), "maybe" (not every way through gives it) or "set". A body of its own
--     sees the names around it, and keeps its own
--   off: value of these -> the first line that gives it, if all that do are turned off
--   used: the values of these that somebody asked for
--   body: these lines are the ones with values of their own, not lines further in
--   it: there is an `it`. on: under a line that these change. word: the taught word around it
--   loop: there is a loop around it for `stop`. leaves: the `try` inside that loop. returns: the `try` inside this word
--   under: they stand under another line. top: they belong to the left edge
--   rule: under a rule, or in its test
--   at_start: among the first lines of their scope, and no line before them took time
return function()
local NO = false
-- kind -> what it takes over from around it, and what it begins with. Whoever makes one may add to that.
local KINDS = {
  -- the lines of the program or a thing, and those that aren't rules
  scope = { "", {} },
  first = { "vars off used top", { at_start = true, body = true } },
  -- the same body. later: after a wait. test: of a rule. same: `if`, `else`, `try`
  later = { "vars off used body it on word loop leaves returns under top rule", { at_start = NO } },
  test = { "vars off used body it on word loop leaves returns under top at_start", { rule = true } },
  same = { "vars off used it on word loop leaves returns top rule at_start", { under = true } },
  loop = { "vars off used it on word returns top rule", { under = true, loop = true, at_start = NO } },
  -- a body of its own
  item = { "used on word returns rule at_start", { it = true, loop = true } },      -- of an `each`
  rule = { "used it on", { rule = true, at_start = NO } },
  during = { "used on rule", { it = true, at_start = NO } },         -- a `while` in other lines
  word = { "used on", { rule = true, at_start = NO } },
  opened = { "used it rule", { on = true, at_start = NO } },
  about = { "used it on rule at_start", {} },                        -- under `tell cat`, or a word that brings one
}
for _, how in pairs(KINDS) do
  local fields = {}
  for field in how[1]:gmatch("%S+") do fields[#fields + 1] = field end
  how[1] = fields
end
local OWN = { item = true, rule = true, during = true, word = true, opened = true, about = true }

return function(kind, around, more)
  local r = {}
  for _, field in ipairs(KINDS[kind][1]) do r[field] = around[field] end
  for field, v in pairs(KINDS[kind][2]) do r[field] = v end
  for field, v in pairs(more or {}) do r[field] = v end
  if kind == "scope" then r.vars, r.off, r.used, r.body = {}, {}, {}, true
  elseif OWN[kind] then
    r.off = setmetatable({}, { __index = around.off })
    r.vars, r.body, r.under = setmetatable({}, { __index = around.vars, owner = around }), true, true end
  return r
end
end
