-- the line shown has to do what was meant, not only compile
local me = "tests/meant"
local app = { name = "meant", kit = 1, setup = function(app)
  local outs = {}
  app.offers { name = "outs", run = function() return outs end }
  app.word { name = "out", help = "Keeps what it gets, for the test.", example = "out 5",
    takes = { { "values", "shown", many = true } },
    run = function(_, first) outs[#outs + 1] = first end }
end }
-- the lines above it, what was typed, the line shown, the lines below it, and what the right program puts out
local MEANT = {
  { "n = 5", "x = double(n / 2)", "x = double (n / 2)", "out x", "5" },
  { "n = 5", "x = double(n + 1) * 10", "x = (double (n + 1)) * 10", "out x", "120" },
  { "n = 5", "x = both(1, n - 1)", "x = both 1 (n - 1)", "out x", "14" },
  { "n = 5", "x = both(n - 1, 1)", "x = both (n - 1) 1", "out x", "41" },
  { "n = 5", "x = both(n - 1, 1) + 1", "x = (both (n - 1) 1) + 1", "out x", "42" },
  { "n = 5", "x = double(double 3)", "x = double (double 3)", "out x", "12" },
  { "n = 5", "x = double((n + 1))", "x = double (n + 1)", "out x", "12" },
  { "bag = 1, 2", "x = both(bag.count, -1)", "x = both bag.count -1", "out x", "19" },
  { "n = 5", "out(n + 1)", "out n + 1", "", "6" },
  { "n = 5", "n * 2 + 1", "n = n * 2 + 1", "out n", "11" },
  { "n = 5", "n - 1 + 2", "n = n - 1 + 2", "out n", "6" },
  { "n = 12", "n / 2 * 3", "n = n / 2 * 3", "out n", "18" },
  { "n = 5", "n + 1 - 2", "n += 1 - 2", "out n", "4" },
  { "n = 5", "n * (2 + 1)", "n *= (2 + 1)", "out n", "15" },
  { "n = 1\nbag = 2, 3", "if n + 1 in bag", "if bag has n + 1", "  out 1", "1" },
  { "n = 1", "if n + 1 is between 2 and 6", "if n + 1 >= 2 and n + 1 <= 6", "  out 1", "1" },
  { "n = 9", "if not n is between 1 and 6", "if not (n >= 1 and n <= 6)", "  out 1", "1" },
  -- these two can be done as they are typed, so that is a remark
  { "lives = 3", 'out "You have "lives" lives"', 'out "You have {lives} lives"', "", "You have 3 lives" },
  { "bag = 1, 2", 'out "You have "bag.count" things"', 'out "You have {bag.count} things"', "", "You have 2 things" },
  { "n = 1", "if n is 1 and n + 1 is between 2 and 6", "if n is 1 and n + 1 >= 2 and n + 1 <= 6", "  out 1", "1" },
}
local WORDS = { double = "teach double a\n  give a * 2\n", both = "teach both a b\n  give a * 10 + b\n" }
local typed, shown, small = {}, {}, {}
for i, c in ipairs(MEANT) do
  local function program(line) return (WORDS[c[2]:match("double") or c[2]:match("both")] or "") .. c[1] .. "\n" .. line .. "\n" .. c[4] end
  typed[i], shown[i] = program(c[2]), program(c[3])
  small[#small + 1] = typed[i]; small[#small + 1] = shown[i]
end
return { app = app, small = { [me] = small }, main = function(H)
  for i, c in ipairs(MEANT) do
    H.try(c[2], function()
      local _, told = H.small(me, typed[i], 0)
      H.check("the line shown for " .. c[2], told:sub(-#c[3] - 3) == " `" .. c[3] .. "`", ("tells `%s`"):format(told))
      local T, wrong = H.small(me, shown[i], 1)
      H.check("what it does: " .. c[3], table.concat(T.look("outs"), " ") == c[5] and wrong == "", ("puts out `%s` %s"):format(table.concat(T.look("outs"), " "), wrong))
    end)
  end
end }
