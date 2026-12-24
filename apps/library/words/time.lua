-- Time: the clock, dates, and how long a step takes.
return function(app)
local fail = app.fail
local function whole(n) return math.floor(n) end

-- The number of a day and back: Howard Hinnant, "chrono-Compatible Low-Level Date Algorithms". Day 0 is 1970-01-01.
local function day_number(y, m, d)
  if m <= 2 then y = y - 1 end
  local era = whole(y / 400)
  local yoe, doy = y - era * 400, whole((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
  return era * 146097 + yoe * 365 + whole(yoe / 4) - whole(yoe / 100) + doy - 719468
end
local function day_text(z)
  z = z + 719468
  local era = whole(z / 146097)
  local doe = z - era * 146097
  local yoe = whole((doe - whole(doe / 1460) + whole(doe / 36524) - whole(doe / 146096)) / 365)
  local doy = doe - (365 * yoe + whole(yoe / 4) - whole(yoe / 100))
  local mp = whole((5 * doy + 2) / 153)
  local m = mp + (mp < 10 and 3 or -9)
  return ("%04d-%02d-%02d"):format(yoe + era * 400 + (m <= 2 and 1 or 0), m, doy - whole((153 * mp + 2) / 5) + 1)
end
local function day_of(v)
  local y, m, d = v:match("^%s*(%d%d%d%d)%-(%d%d?)%-(%d%d?)%s*$")
  local n = y and day_number(tonumber(y), tonumber(m), tonumber(d))
  if not n or day_text(n) ~= ("%04d-%02d-%02d"):format(y, m, d) then
    fail(('A date is a text like "2026-12-24", and this is %s.'):format(app.what(v))) end
  return n
end
local function today()
  local t = os.date("*t", app.host.calendar())
  return day_number(t.year, t.month, t.day), t
end

-- how long one step takes, in seconds, always the same: `y += 300 * deltatime` in a `while` is 300 a second at any step
-- rate
for _, name in ipairs { "deltatime", "dt" } do
  app.word { name = name, help = "How long one step takes, in seconds: `y += 300 * deltatime` is 300 a second.",
    example = "x += 120 * " .. name, gives = "number", run = app.step }
end
local WEEK = { "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday" }
app.word { name = "clock",
  help = "The time and the date right now. `clock.passed` is how many seconds ago the program began.",
  example = "print clock.hour", gives = "any",
  changes = "always",
  parts = { year = "number", month = "number", day = "number", weekday = "text", hour = "number", minute = "number",
    second = "number", passed = "number" },
  run = function()
    local n, t = today()
    return { name = ("%s %02d:%02d"):format(day_text(n), t.hour, t.min), year = t.year, month = t.month, day = t.day,
      weekday = WEEK[(n + 3) % 7 + 1], hour = t.hour, minute = t.min, second = t.sec, passed = app.now() }
  end }
app.word { name = "date",
  help = "Today as a text, or the day so many days after today or after a date.",
  any_order = true, gives = "text",
  example = { "date", "date 7", 'date "2026-12-24" 7' }, changes = "between",
  takes = { { "day", "text", maybe = true }, { "later", "number", whole = true, start = 0 } },
  run = function(_, day, later) return day_text((day and day_of(day) or today()) + later) end }
app.word { name = "days", help = "How many days it is until a date, or from one date to another.", gives = "number",
  example = 'days "2026-12-24"', changes = "between", takes = { { "day", "text" }, { "to", "text", maybe = true } },
  run = function(_, a, b)
    if b == nil then return day_of(a) - (today()) end
    return day_of(b) - day_of(a)
  end }
end
