-- plays each program in these folders and checks it does what its task asked, and that it does it the way it did before.
-- tests: { ["1_name"] = function(T) return whether it did, what it shows end }; prepare(T, hears) comes before the program begins,
-- T.pass(seconds, each_step) lets time go by, until the program wants to begin again
return function(H, folders, tests, prepare)
  for _, folder in ipairs(folders) do
    local here = {}
    for _, path in ipairs(H.programs(folder)) do
      local name = H.name(path)
      local test = tests[name:match("[^/]*$")]
      here[name:match("[^/]*$")] = true
      if not test then H.check(name, false, "there is no check for it")
      else H.try(name, function()
        local run, T, hears = H.fresh(3, H.app_of(path))
        local probs, again = {}, false
        hears.again = function() again = true end
        hears.problem = function(l, s) probs[#probs+1] = tostring(l or "?") .. ": " .. s end
        local passed = 0                                             -- seconds, added up step by step, as when the results were written down
        T.pass = function(s, fn) local e = passed + s; while passed < e and not again do if fn then fn() end run:step(); passed = passed + run.length / run.SECOND end end
        prepare(T, hears)
        local begun, l, t = H.begin(run, path)
        if not begun then H.check(name, false, "line " .. l .. ": " .. t) return end
        local ran, yes, note = pcall(test, T)
        if not ran then yes, note = false, "checker: " .. tostring(yes) end
        local good = yes and #probs == 0
        H.check(name, good, note .. (#probs > 0 and "  PROBLEM line " .. probs[1] or ""))
        if not (good and H.known[name]) then                         -- one that works at last has nothing right written down yet
          local same, where = H.result(path, note .. "\n")
          H.check(name .. " (what it shows)", same, where)
        end
      end) end
    end
    for name in pairs(tests) do if not here[name] then H.check(folder .. "/" .. name, false, "there is no such program") end end
  end
end
