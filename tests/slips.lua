-- one spelling slip (two letters swapped, or one dropped) at every name; is it caught before the program runs? It is if the program is refused,
-- or gets a remark that it didn't have without the slip.
-- by hand: <lua> tests/host.lua slips some.tell some.lua     lists the ones that got through. For any app: its tests.lua calls this.
local function names(src) local r, i = {}, 1
  while i <= #src do
    if src:match('^%-%-', i) then i = (src:find("\n", i) or #src) + 1
    elseif src:match('^["\']', i) then local q = src:sub(i,i); local e = src:find(q, i+1, true) or #src; i = e + 1
    else local w = src:match("^[%a_][%w_]*", i)
      if w then if #w >= 3 then r[#r+1] = { i, w } end i = i + #w
      else local n = src:match("^%d[%w%.]*", i); i = i + (n and #n or 1) end end
  end return r end
local function slip(w, k) if k == 1 then return w:sub(1,1)..w:sub(3,3)..w:sub(2,2)..w:sub(4) end return w:sub(1,#w-2)..w:sub(-1) end
-- group: { name, folders, floor = { caught, total }, named = how many messages name the right word, through = file }. The file lists
-- the slips that get through, one a line, with how often behind it if more than once. One that isn't on it is a failure.
-- Without folders: { name, paths }, and it lists what got through. `host.lua slips apps/NAME list` prints a new list for that file.
return function(H, group)
  local function try(path, sum)                                      -- adds one program's slips to the sum
    local src, tell = H.source(path), path:match("%.tell$")
    local app = tell and H.vocabulary(H.app_of(path))
    local function compile(s) return H.compiler.compile(s, app) end
    local before = {}
    if tell then
      local ok, facts, text = compile(src); if not ok then H.check(path, false, "it doesn't compile: " .. text) return end
      for _, r in ipairs(facts.remarks) do before[r.line .. r.text] = true end
    end
    local function new_ones(facts)                                   -- all in one text, or nothing
      local r = {}
      for _, m in ipairs(facts.remarks) do if not before[m.line .. m.text] then r[#r + 1] = m.text end end
      return r[1] and table.concat(r, " ")
    end
    for _, n in ipairs(names(src)) do for k = 1, 2 do
      local bad = slip(n[2], k)
      if bad ~= n[2] then
        local m = src:sub(1, n[1]-1) .. bad .. src:sub(n[1]+#n[2])
        sum.total = sum.total + 1
        local good, e
        if tell then
          local fine, lua, facts, text = pcall(compile, m)
          text = fine and lua and new_ones(facts) or text
          good, e = fine and text == nil, fine and { text = text } or lua
        else good, e = H.load(m) end
        if good then sum.missed[#sum.missed+1] = path:match("[^/]*$") .. ": " .. n[2] .. " -> " .. bad
        else
          sum.caught = sum.caught + 1
          if tell and type(e) ~= "table" then H.check(path, false, ("`%s` for `%s` breaks Tell itself: %s"):format(bad, n[2], tostring(e)))
          elseif tell and e.text:find("`"..n[2].."`", 1, true) then sum.named = sum.named + 1 end
        end
      end
    end end
  end
  local function say(name, sum) H.out(("slips in %s: %d of %d caught before running (%.1f%%), %d of them name the right word"):format(name, sum.caught, sum.total, 100*sum.caught/sum.total, sum.named)) end
  local sum = { total = 0, caught = 0, named = 0, missed = {} }
  for _, path in ipairs(group.paths or {}) do try(path, sum) end
  for _, folder in ipairs(group.folders or {}) do for _, path in ipairs(H.programs(folder)) do try(path, sum) end end
  say(group.name, sum)
  if group.paths then for _, m in ipairs(sum.missed) do H.out("  missed  " .. m) end return end
  local now, was, names_now = {}, {}, {}
  for _, m in ipairs(sum.missed) do if not now[m] then names_now[#names_now + 1] = m end now[m] = (now[m] or 0) + 1 end
  table.sort(names_now)
  if H.list then for _, m in ipairs(names_now) do H.out("  " .. m .. (now[m] > 1 and "  " .. now[m] or "")) end end
  for l in H.source(group.through):gmatch("[^\n]+") do local m, n = l:match("^(.-)  (%d+)$"); was[m or l] = tonumber(n or 1) end
  local new = {}
  for _, m in ipairs(names_now) do if now[m] > (was[m] or 0) then new[#new + 1] = m end end
  H.check("slips that get through in " .. group.name, #new == 0, "not on " .. group.through .. ": " .. table.concat(new, ", "))
  local caught = {}
  for m, n in pairs(was) do if (now[m] or 0) < n then caught[#caught + 1] = m end end
  table.sort(caught)
  for _, m in ipairs(caught) do H.out(("%s is caught now: take it off %s"):format(m, group.through)) end
  H.check("the right word in slips in " .. group.name, sum.named >= group.named, ("%d messages name it, and it was %d"):format(sum.named, group.named))
  H.check("slips in " .. group.name, sum.total > 0 and sum.caught * group.floor[2] >= group.floor[1] * sum.total, ("%d of %d are caught, and it was %d of %d"):format(sum.caught, sum.total, group.floor[1], group.floor[2]))
end
