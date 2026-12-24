-- What Lua says when something is too much for it. Each Lua has words of its own for that, and gives nothing but a
-- text, so here, and only here, one is looked through. Takes that text.
local function says(...)
  local all = { ... }
  return function(text)
    for _, w in ipairs(all) do if text:find(w, 1, true) then return true end end
    return false
  end
end
return {
  no_memory = says("not enough memory"),
  -- too many calls, one inside the other
  too_deep = says("stack overflow", "loop in gettable", "chain too long"),
  -- too much in one place of a text it loads: values, names, lines inside each other
  too_much = says("too many", "too complex", "more than", "limit", "overflow",
    "levels", "too long", "not enough memory"),
}
