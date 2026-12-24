-- small programs, each about one thing, in the voice of someone learning. What each prints was worked out by hand from what it
-- says, before it ran. tests/small/*.lua: { name, program, what it prints, seconds (1 if not said) }. A mistake is `! line 3: ...`.
local function all(H)
  local r = {}
  for _, path in ipairs(H.files("tests/small", ".lua")) do
    for _, c in ipairs(H.module((path:gsub("%.lua$", "")))) do r[#r + 1] = { path:match("([^/]+)%.lua$") .. ": " .. c[1], c[2], c[3], c[4] or 1 } end
  end
  return r
end
return {
  long = "long",
  small = function(H) local r = {} for _, c in ipairs(all(H)) do r[c[1]] = c[2] end return { print = r } end,
  main = function(H)
    local list, seen = all(H), {}
    H.check("small programs: 200 or more", #list >= 200, "only " .. #list)
    for _, c in ipairs(list) do
      H.try(c[1], function()
        local lines = {}
        H.play("print", c[2], function(l) lines[#lines + 1] = l:gsub("^%s*[%d.]+  ", "") end, c[4])
        local got, want = table.concat(lines, "\n"), c[3]
        local note = seen[c[1]] and "there are two of that name" or nil
        seen[c[1]] = true
        if got ~= want and not note then
          local a, b, n = (want .. "\n"):gmatch("(.-)\n"), (got .. "\n"):gmatch("(.-)\n"), 0
          while not note do
            n = n + 1
            local x, y = a(), b()
            if x ~= y then note = ("line %d should be `%s` and is `%s`"):format(n, x or "(the end)", y or "(the end)") end
          end
        end
        H.check(c[1], not note, note)
      end)
    end
  end,
}
