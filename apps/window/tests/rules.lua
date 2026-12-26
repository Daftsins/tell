-- <lua 5.4> apps/window/tests/rules.lua <folder>     from the top folder: plays every example of RULES.md and EXAMPLES.md with the window's own player, which is what
-- happens when one is copied into the window, and compares. player.sh runs it. The examples come from tests/rules.lua.
local folder = arg[1] or error("Which folder may the programs stand in?", 0)
local examples = dofile("tests/rules.lua").examples
local bad, count = 0, 0
local PLAIN = { ["\\\\"] = "\\", ["\\n"] = "\n" }
local here                                                           -- a new empty folder for each, because the files are real ones
local function write(name, text) local f = assert(io.open(here .. "/" .. name, "wb")); f:write(text); f:close() end
for _, path in ipairs { "RULES.md", "apps/library/EXAMPLES.md" } do
  local all, wrong = examples(assert(io.open(path, "rb")):read("a"))
  bad = bad + #wrong
  for _, why in ipairs(wrong) do print(path .. " " .. why) end      -- no examples at all is one of these
  for _, e in ipairs(all) do
    count = count + 1; here = folder .. "/" .. count; os.execute(("mkdir '%s'"):format(here))
    write("example.tell", e.program)
    if e.other then write(e.other.name .. ".tell", e.other.code) end
    local says = "step 60\n"
    for _, a in ipairs(e.answers) do says = says .. "answer " .. a .. "\nstep 60\n" end
    write("in", says .. "step 600\n")
    local p = assert(io.popen(("'%s' player.lua . '%s/example.tell' window < '%s/in' 2>&1"):format(arg[-1], here, here)))
    local printed, told, remarks, other = {}, {}, {}, nil
    for l in p:lines() do
      local kind, rest = l:match("^(%a+) ?(.*)$")
      rest = (rest or ""):gsub("\\.", PLAIN)
      if kind == "print" then printed[#printed + 1] = rest
      elseif kind == "mistake" or kind == "problem" then told[#told + 1] = rest
      elseif kind == "remark" then remarks[#remarks + 1] = rest
      elseif not (kind == "back" or kind == "end" or kind == "ask" or kind == "answered" or kind == "thing" or kind == "uses" or kind == "marks") then other = l end
    end
    local function want(list) local r = {} for i, t in ipairs(list) do r[i] = t.line .. " " .. t.text end return table.concat(r, "\n") end
    local ended = p:close()
    if other or not ended or table.concat(printed, "\n") ~= (e.prints or "") or table.concat(told, "\n") ~= want(e.tells) or table.concat(remarks, "\n") ~= want(e.remarks) then
      bad = bad + 1
      print((path .. ": %s %d (line %d) prints `%s`, tells `%s`%s"):format(e.rule, e.number, e.at, table.concat(printed, " / "), table.concat(told, " / "), other and ", and says " .. other or ""))
    end
  end
end
print(count .. " examples")
os.exit(bad == 0 and count > 0 and 0 or 1)
