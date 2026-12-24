-- the first 8 bars of five songs, note by note, against what the real Strudel plays (truth.txt, made by truth.mjs)
local ALL = 342                                                      -- notes in truth.txt: 40 + 32 + 64 + 176 + 30
return function(H)
  local truth, cur = {}, nil
  for l in H.source("apps/music/tests/strudel/truth.txt"):gmatch("(.-)\n") do
    local k = l:match("^== (%d)")
    if k then cur = {}; truth[tonumber(k)] = cur elseif cur then cur[#cur + 1] = l end
  end
  local total, of = 0, 0
  for _, path in ipairs(H.programs("apps/music/tests/strudel")) do
    local name = H.name(path)
    H.try(name, function()
      local k = tonumber(name:match("%d+$"))
      local run, T, hears = H.fresh(7, "music")
      local mine, bad, want = {}, nil, truth[k]
      hears.problem = function(l, s) bad = bad or ("line %s: %s"):format(tostring(l or "?"), s) end
      hears.sound = function(name, _, _, _, _, volume, bar, pan, filter)
        if bar < 8 - 1e-6 then
          local sound, n = name, ""
          if k == 5 then sound, n = "break", name:match(":(%d+)") end
          if k == 3 then sound = sound:sub(1, 1):upper() .. sound:sub(2) end
          mine[#mine + 1] = ("%.4f %s %s %s %s %s"):format(bar, sound, n, T.text(volume), T.text(k == 2 and 0.5 or pan), k == 2 and tostring(math.floor(filter + 0.5)) or "")
        end
      end
      local ok, l, t = H.begin(run, path)
      if not ok then H.check(name, false, ("line %d: %s"):format(l, t)) return end
      while T.now < 17 * T.SECOND do run:step() end                               -- 8 bars are 16 s
      table.sort(mine); table.sort(want)
      local same, first = 0, nil
      for i = 1, math.max(#mine, #want) do if mine[i] == want[i] then same = same + 1 else first = first or i end end
      total, of = total + same, of + #want
      H.check(name, not first and not bad, bad or first and ("%d of %d notes are the same, Tell made %d. First difference: Strudel `%s`, Tell `%s`"):format(same, #want, #mine, tostring(want[first]), tostring(mine[first])))
    end)
  end
  H.out(("notes: %d of %d the same as Strudel"):format(total, ALL))
  H.check("strudel notes", total == ALL and of == ALL, ("%d of %d notes are the same"):format(total, ALL))
end
