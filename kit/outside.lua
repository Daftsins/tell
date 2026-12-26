-- What stands between an app and whoever runs Tell, by its name: events come from there, `tells` go there, offers are
-- there to be read. Each value goes through the same check as that of a word. Who gives a wrong one is who made the
-- program around Tell, or the app, never the person: so it is thrown as a plain error, at whoever gave it.
return function(need)
local describe = need("kit/describe")
local function checked(K, app, what, d)                              -- gives the values as they were meant
  local who = ("%s, %s `%s`"):format(app, what, tostring(d.name))
  local m = describe.message(who, what, d, K.sorts, K.kits[app] < 3)
  local values = K.checks.message(m)
  local function through(ok, ...)
    if not ok then error(who .. ": " .. tostring((...)), 0) end
    return ...
  end
  return m.takes, function(...) return through(pcall(values, ...)) end
end

local ADD = {}
-- name -> { takes, lasts, values(...), run(...) }. values: gives them checked. run: takes those
function ADD.event(K, app, d)
  local takes, values = checked(K, app, "event", d)
  K.claim(app, "event", d.name)
  K.vocabulary.events[d.name] = { name = d.name, app = app, takes = takes, lasts = d.lasts, values = values,
    run = function(...) K.guard(app, "event `" .. d.name .. "`", d.run, ...) end }
end
function ADD.tells(K, app, d)                                        -- name -> { takes, tell(...) }
  local takes, values = checked(K, app, "tells", d)
  K.claim(app, "tells", d.name)
  -- one of kit 1 or 2 may have a name that Tell tells itself by now: then host.lua knows whose it is
  local name = describe.OWN[d.name] and "app " .. d.name or d.name
  K.vocabulary.tells[d.name] = { name = d.name, app = app, takes = takes,
    tell = function(...) K.T.hear(name, values(...)) end }
end
function ADD.offers(K, app, d)                                       -- name -> { look() }
  describe.offers(("%s, offers `%s`"):format(app, tostring(d.name)), d)
  K.claim(app, "offers", d.name)
  K.vocabulary.offers[d.name] = { name = d.name, app = app,
    look = function() return K.guard(app, "offers `" .. d.name .. "`", d.run) end }
end
return ADD
end
