-- A word that does itself: may something end it? Only if surely nothing can, the program is refused, or gets a remark
-- if time goes by. All others run, and end by themselves or at the limit of 1000 (`DEEP` in runtime.lua). What can end
-- one: `give`; a word of an app that ends its lines (`gives = "never"`), or that may take the thing away that does it;
-- and a mistake, for an `else` may wait for that. It may stand in another taught word too. What went well once and gets
-- values of the same sort goes well again, so `n - 1` ends nothing, and `6 / n` may. Takes P. Changes nothing, and
-- gives yes or no.
return function(need)
local program, meaning, reader = need("compiler/program"), need("compiler/meaning"), need("compiler/pieces")
local is, first, name_at, closing = reader.is, program.first, program.name_at, program.closing

-- `s` is what is asked: P, word (the name of the one that does itself), scope (whose lines these are), seen (the words
-- that were looked at), inner (another word's lines: a `give` there ends only those), and always: names that are the
-- same each time round, if only those may be used. Then nothing can come out another way, whatever is done with them.
local lines_end
local function shows_only(w)                                         -- like `print`: whatever comes fits
  for _, t in ipairs(w.takes) do if t.kinds[1] ~= "shown" and t.kinds[1] ~= "any" then return false end end
  return #w.takes > 0
end
local function app_word_ends(s, w, p, i, to)
  if w.gives == "never" then return true elseif w.live then return false end
  if not w.value then return not shows_only(w) end
  for k = i + 1, to do                                               -- what is typed is right each time, or never
    local t = p[k]
    if t.t == "text" and t.v:find("{", 1, true) or t.t == "name" and not (s.always and s.always[t.v]) then
      return true end
  end
  return false
end
local function name_ends(s, p, i, to)
  local P, v = s.P, p[i].v
  if P.language[v] or v == s.word or is(p[i - 1], ".") or name_at(p, 1, "teach") then return false end
  local taught = s.scope.words[v] or P.main.words[v]
  if taught then
    if s.seen[taught] then return false end
    s.seen[taught] = true
    return lines_end({ P = P, word = s.word, scope = s.scope, seen = s.seen, inner = true }, taught.node.kids)
  end
  if meaning.is_value(P, v, s.scope) or P.kinds[v] then return s.always ~= nil and not s.always[v] end
  if P.app.words[v] then return app_word_ends(s, P.app.words[v], p, i, to) end
  return s.always ~= nil and not s.always[v]
end
local ENDS = { ["*"] = true, ["/"] = true, ["^"] = true, ["*="] = true, ["/="] = true, ["^="] = true }
local function pieces_end(s, p, from, to)                            -- a value of these pieces
  for i = from, to do
    local t = p[i]
    if t.t == "bad" or is(t, ".") or t.t == "op" and ENDS[t.v] and not s.always then return true
    elseif t.t == "name" and name_ends(s, p, i, to) then return true
    elseif t.t == "text" then
      for _, q in ipairs(program.inside(s.P, t)) do if pieces_end(s, q, 1, #q) then return true end end
    end
  end
  return false
end
local function line_ends(s, n)
  local a, sign = first(n), program.sign_at(n.p)
  if n.off then return false end
  if a == "give" and not s.inner and not s.always or a == "tell" then return true end
  return pieces_end(s, n.p, sign == 2 and 2 or 1, #n.p) or lines_end(s, n.kids)
end
function lines_end(s, nodes)
  for _, n in ipairs(nodes) do if line_ends(s, n) then return true end end
  return false
end

-- May this line end `word`, one of `scope`, whose lines these are?
local function may_end(P, n, word, scope)
  return line_ends({ P = P, word = word, scope = scope, seen = {} }, n)
end
-- May what comes before the word on the line where it does itself end it, or what it gets there? again: its piece
local function may_end_before(P, n, again, word, scope)
  local s, p, at = { P = P, word = word, scope = scope, seen = {} }, n.p, nil
  for i, t in ipairs(p) do if t == again then at = i end end
  if not at then return pieces_end(s, p, 1, #p) end                  -- in a text
  local before = at - 1
  while is(p[before], "(") do before = before - 1 end
  local t = p[before]
  -- `n * (f ...)`: that comes when `f` is done
  if t and t.t == "op" and (ENDS[t.v] or t.v == "+" or t.v == "-") then before = before - 1 end
  local to = is(p[at - 1], "(") and closing(p, at - 1, "(", ")") or #p + 1
  local sign = program.sign_at(p)
  return pieces_end(s, p, sign == 2 and 3 or 1, before) or pieces_end(s, p, at + 1, to - 1)
end
-- The same values go into it once more, params: does it surely come here again?
local function may_differ(P, node, params, word, scope)
  local always = {}
  for i = 3, #params do always[params[i].v] = true end
  local function own(nodes) for _, n in ipairs(nodes) do
    local v = first(n)
    if is(n.p[2], "=") and not scope.vars[v] and not P.main.vars[v] then always[v] = true end
    for name in pairs(program.names_of(n)) do always[name] = true end
    own(n.kids)
  end end
  own(node.kids)
  return lines_end({ P = P, word = word, scope = scope, seen = {}, always = always }, node.kids)
end

return { may_end = may_end, may_end_before = may_end_before, may_differ = may_differ }
end
