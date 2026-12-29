-- The Lua of a value. compiler/values.lua knows a value as a tree, and only here stands what that is in Lua.
-- Takes a node of such a tree and gives its Lua text. A node is a table with `k`, what it is. `a` is the value it is
-- about or the one at the left, `b` the one at the right, `v` a name, a sign or a number, always as typed:
--   number: v, unit ("%", or the name of a unit of time). text: its pieces from 1 on, texts and the nodes in { }
--   yes or no: v. fixed: v, another word of Tell that is always the same (language.lua). it. me: on
--   name: v, who (whose it is, see meaning.owner), maybe (not every way through may have given it), off
--     (the number in P.places of the line that gives it, if that is turned off and no other does)
--   word: v, w (what is known of it: `w.taught`, or it is of an app), on, and its values from 1 on. place: the number
--     of this call in P.places, if it has one. live: a, a value that its word keeps up to date
--   thing: v, kin (the one of its own family), all (how many of these there are is asked)
--   value: v, one of an app. own name: v, one that the word before it has. choice: v, one it takes further on
--   math: v (+ - * / ^), a, b. minus: a, typed (a number stands right behind it). bracket: a. list: its items from 1 on
--   compare: v (< > <= >=), a, b. same: a, b, no (`is not`), how (b is "yes", for `yes` or `no`, or a "number")
--   has: a, b. not: a. and, or: a, b
--   part: v, a, all (of all there are). item: v (which one), a. at: a, b (what tells which one)
-- on: whoever does it is under a line that these change (here.on)
return function(need)
local language, letters, write = need("language"), need("letters"), need("compiler/write")

-- Lua's own words, from the Lua 5.1 and 5.5 manuals together (`goto` came in 5.2, `global` in 5.5)
local LUA = letters.set [[and break do else elseif end false for function global goto if in local nil not or repeat
  return then true until while]]
local function at(base, name)
  return (LUA[name] or not name:find("^[%a_][%w_]*$")) and ("%s[%q]"):format(base, name) or base .. "." .. name
end
local function lua_name(name)                                        -- names have no capitals, so nothing clashes
  return "v_" .. name:gsub("[\128-\255]", function(c) return ("X%02X"):format(c:byte()) end)
end
local IN = { opened = "on", thing = "me", program = "G" }
local function place(v, who)                                         -- where a value is in Lua. who: see meaning.owner
  return who == "lines" and lua_name(v) or at(IN[who], v)
end
local function sum(a, sign, b) return ("T.math(%s,%q,%s)"):format(a, sign, b) end      -- of two that are Lua already

-- What the Lua of each is made of, one after another: texts that are Lua already, and nodes
local function between(front, list, joint, back)
  local r = { front }
  for i, x in ipairs(list) do
    if i > 1 then r[#r + 1] = joint end
    r[#r + 1] = x
  end
  r[#r + 1] = back
  return r
end
local function always(n) return { language[n.v].value[1] } end
local function who(n) return n.on and "on" or "me" end
-- What the person calls the value of this node, for when it is nothing: `my_lamp`, `door.my_lamp`. Nothing for one that
-- has no name, like `bag.1`
local function called(n)
  if n.k == "me" or n.k == "it" then return n.k
  elseif n.k == "name" or n.k == "thing" then return (n.v:gsub(letters.PART .. ".*", ""))
  elseif n.k ~= "part" then return nil end
  local whose = called(n.a)
  return (whose and whose .. "." or "") .. n.v
end
local NEVER_NOTHING = { ["me"] = true, ["thing"] = true }
local function its_name(n)                                           -- the same as the last value of a call
  local name = not NEVER_NOTHING[n.k] and called(n)
  return name and (",%q"):format(name) or ""
end
local function joined(n) return { "(T.test(", n.a, ") " .. n.k .. " T.test(", n.b, "))" } end
local SAME = { yes = "T.same_yes(", number = "T.same_number(" }
local PARTS = {
  ["yes or no"] = always, ["fixed"] = always, ["and"] = joined, ["or"] = joined,
  ["it"] = function() return { "it" } end,
  ["me"] = function(n) return { who(n) } end,
  ["number"] = function(n)
    if n.unit == "%" then return { "(" .. n.v .. "/100)" } end
    return { n.unit and ("T.time(%s,%q)"):format(n.v, n.unit) or n.v }
  end,
  ["text"] = function(n)
    local r = {}
    for i, x in ipairs(n) do
      if i > 1 then r[#r + 1] = ".." end
      if type(x) == "string" then r[#r + 1] = letters.quoted(x)
      else r[#r + 1] = "T.text("; r[#r + 1] = x; r[#r + 1] = ")" end
    end
    return #n == 1 and r or between("(", r, "", ")")
  end,
  ["name"] = function(n)
    if not n.maybe then return { place(n.v, n.who) } end
    return { ("T.own(%s,%q%s)"):format(lua_name(n.v), n.v, n.off and "," .. write.place(n.off) or "") }
  end,
  ["word"] = function(n)
    local front = n.place and ("T.call_at(%s,%q,%s,"):format(who(n), n.v, write.place(n.place))
      or ("T.call(%s,%q%s"):format(who(n), n.v, #n > 0 and "," or "")
    return between(front, n, ",", ")")
  end,
  -- It stands in brackets: without them it is a tail call, and Lua forgets which line it was on
  ["live"] = function(n) return { "function() return (", n.a, ") end" } end,
  ["thing"] = function(n)
    return { n.kin and ("T.kin(me, %q%s)"):format(n.v, n.all and ", true" or "") or at("T.kinds", n.v) } end,
  ["value"] = function(n) return { at("T.names", n.v) } end,
  ["own name"] = function(n) return { ("%q"):format(n.v) } end,
  ["choice"] = function(n) return { ("T.name(%q)"):format(n.v) } end,
  ["math"] = function(n) return { "T.math(", n.a, (",%q,"):format(n.v), n.b, ")" } end,
  ["minus"] = function(n) return { n.typed and "(-" or "T.minus(", n.a, ")" } end,
  ["bracket"] = function(n) return { "(", n.a, ")" } end,
  ["list"] = function(n) return between("T.list({", n, ",", "})") end,
  ["compare"] = function(n) return { "T.compare(", n.a, (",%q,"):format(n.v), n.b, ")" } end,
  ["same"] = function(n)
    return { (n.no and "(not " or "") .. (SAME[n.how] or "T.same("), n.a, ",", n.b, n.no and "))" or ")" } end,
  ["has"] = function(n) return { "T.has(", n.a, ",", n.b, ")" } end,
  ["not"] = function(n) return { "(not T.test(", n.a, "))" } end,
  ["part"] = function(n) return { n.all and "T.all_of(" or "T.part(", n.a, (",%q%s)"):format(n.v, its_name(n.a)) } end,
  ["item"] = function(n) return { "T.part(", n.a, "," .. n.v .. ")" } end,
  ["at"] = function(n) return { "T.at(", n.a, ",", n.b, ")" } end,
}
-- `1 + 1 + 1 ...` may go on for thousands, and Lua can't call that deep: what is still to be written stands in a list
local function lua(node)
  local r, left = {}, { node }
  while #left > 0 do
    local x = table.remove(left)
    if type(x) == "string" then r[#r + 1] = x
    else
      local parts = PARTS[x.k](x)
      for i = #parts, 1, -1 do left[#left + 1] = parts[i] end
    end
  end
  return table.concat(r)
end
local function test(n) return "T.test(" .. lua(n) .. ")" end
local function live(n) return lua({ k = "live", a = n }) end         -- for a value that stays up to date

return { lua = lua, test = test, live = live, sum = sum, lua_name = lua_name, place = place,
  called = called, its_name = its_name }
end
