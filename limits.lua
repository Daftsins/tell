-- What Lua says when something is too much for it. Each Lua has words of its own for that, and gives nothing but a
-- text, so here, and only here, one is looked through. Takes that text.
local function says(...)
  local all = { ... }
  return function(text)
    for _, w in ipairs(all) do if text:find(w, 1, true) then return true end end
    return false
  end
end
-- A person stopped it: `laction` in the lua.c of each Lua, after ctrl-C. LuaJIT says no place before it
local function stopped(text)
  return type(text) == "string" and (text == "interrupted!" or text:find(":%d+: interrupted!$") ~= nil)
end
-- Around a pcall: that is nobody's mistake, so it goes on to whoever runs the program
local function through(ok, bad, ...)
  if not ok and stopped(bad) then error(bad, 0) end
  return ok, bad, ...
end
return {
  stopped = stopped, through = through,
  no_memory = says("not enough memory"),
  -- too many calls, one inside the other
  too_deep = says("stack overflow", "loop in gettable", "chain too long"),
  -- too much in one place of a text it loads: values, names, lines inside each other
  too_much = says("too many", "too complex", "more than", "limit", "overflow",
    "levels", "too long", "not enough memory"),
}
