-- what the tests run for the keyboard: keys that are held, or only tapped, and that come at set times
local P = {
  held = 'n = 0\nwhile key space\n  n += 1\nwhen key a\n  print "a"\nwait 1s\nprint n',
  by_name = 'which = "K"\nwhen key (which)\n  print "k"\nwhen key 5\n  print "five"',
  tapped = 'n = 0\nwhen key a\n  n += 1',
  goes_on = 'n = 0\nwhile key space\n  n += 1\nwhen key a\n  print "a" (n > 20)', goes_on_then = 'n = 0\nwhile key space\n  n += 1\nwhen key a\n  print "b" (n > 20)',
  wrong = 'which = "spcae"\nwhen key (which)\n  print 1',
}
return {
  small = { ["apps/keys/tests"] = P },
  app = { name = "keys_and_print", kit = 1, uses = { "print", "keys" }, setup = function() end },
  main = function(H)
    local function play(source, options, seconds)
      local lines = {}
      local _, T, run = H.play("apps/keys/tests", source, function(l) lines[#lines + 1] = l end, seconds, options)
      return table.concat(lines, " | "), T, run
    end
    local function is(name, got, want) H.check("keys: " .. name, got == want, ("gives `%s` and should give `%s`"):format(got, want)) end
    is("held from 0.2 to 0.4 s, and tapped", play(P.held, { keys = "space@0.2-0.4,a@0.5" }, 1.2), "  0.53  a |   1.00  12")
    is("by a letter in a text, and a digit", play(P.by_name, { keys = "k@0.1,5@0.2" }, 0.5), "  0.13  k |   0.23  five")
    is("a key is still down when a program is replaced", (H.replaced("apps/keys/tests", { P.goes_on, P.goes_on_then }, 0.2, 0.5, function(r) r:send("down", "space"); r:go_to(0.2 * r.SECOND) end,
      function(r) r:go_to(0.6 * r.SECOND); r:send("down", "a") end)), "<taken> | print b yes")
    is("a key there is not", play(P.wrong, {}, 0.1), "! line 2: There is no key called `spcae`. Did you mean `space`?")
    local _, T, run = play(P.tapped, {}, 0)
    run:send("down", "a"); run:send("up", "a"); run:step(); run:step(); run:step()
    is("down and up between two steps still counts, once", T.text(T.main.n), "1")
  end,
}
