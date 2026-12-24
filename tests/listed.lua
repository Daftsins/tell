-- `H.files` (see harness.lua) out of a list of paths, for a Lua that can't look into a folder: Luau, and the one in a web browser
return function(paths)
  return function(folder, ending)
    local r = {}
    for _, path in ipairs(paths) do
      local inside = folder == "" and not path:find("/", 1, true) or path:sub(1, #folder + 1) == folder .. "/"
      if inside and (ending == "" or path:sub(-#ending) == ending) then r[#r + 1] = path end
    end
    table.sort(r); return r
  end
end
