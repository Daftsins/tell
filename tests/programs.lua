-- plays each program in these folders and compares everything it did with what is written in tests/expected.
-- more: { ["hard/name"] = { seconds, and options for the app } }, for those that need more than a second
local SECONDS = 1                                                    -- enough to show something
return function(H, folders, more)
  local used = {}
  for _, folder in ipairs(folders) do
    for _, path in ipairs(H.programs(folder)) do
      local name = H.name(path)
      used[name] = true
      H.try(name, function()
        local lines, m = {}, more[name] or { SECONDS }
        local bad = H.play(H.app_of(path), H.source(path), function(l) lines[#lines + 1] = l .. "\n" end, m[1], m)
        local same, where = H.result(path, table.concat(lines))
        H.check(name, same and not bad, where or "it reports a problem")
      end)
    end
  end
  for name in pairs(more) do if not used[name] then H.check(name, false, "there is a time for it, but there is no such program") end end
end
