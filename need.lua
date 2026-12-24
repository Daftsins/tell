-- How a file of Tell gets another one. A file that needs others is `return function(need) ... end`, and
-- `need("letters")` in it gives what letters.lua gives, loaded once. Not Lua's own `require`: that looks in
-- `package.path`, and Luau's takes other paths. Takes load(name), the way whoever loads gets a file by its name
-- ("letters", "compiler/pieces"). Gives `need`, and the names it has loaded, each after those it needs. Files that need
-- each other in a circle are told, with the way round.
return function(load)
  local loaded, names, open = {}, {}, {}
  local function need(name)
    if loaded[name] == nil then
      for i, other in ipairs(open) do if other == name then
        error("These files need each other: " .. table.concat(open, " -> ", i) .. " -> " .. name, 0) end end
      open[#open + 1] = name
      local file = load(name)
      loaded[name] = type(file) == "function" and file(need) or file
      open[#open] = nil
      names[#names + 1] = name
    end
    return loaded[name]
  end
  return need, names
end
