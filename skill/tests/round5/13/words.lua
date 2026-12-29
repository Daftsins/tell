-- A game of falling things: the words of Tell's window, and two of its own on top of them. The picture and the events
-- are the window's.
return { name = "catch", kit = 3, goes_on = true, uses = { "window" }, without = { "print", "ask" },
  setup = function(app)
  local BOTTOM = 600                                                 -- of the screen: `screen.height` of the games
  -- in a second of the window. So `fall 4` is as fast there as `move down 4`, and just as fast with any other step
  local STEPS = 60
  app.setting { name = "gravity", kind = "number", start = 1, from = 0, whole = true,
    help = "How fast things fall: with 2 it is twice as fast." }
  -- One that got below the screen stays there until the next time, however fast it is: so a `when` can see it there
  app.word { name = "fall", help = "Moves down, `gravity` times as far. Once it is below the screen it is taken away.",
    example = "fall 4", takes = { { "far", "number", from = 0 } }, sets = { "y" },
    run = function(me, far)
      if me.y > BOTTOM + me.height then app.remove(me) return end
      me.y = me.y + far * app.program().gravity * app.step() * STEPS
    end }

  local RIGHT = 800                                                  -- of the screen: `screen.width` of the games
  -- It goes back only once all of it is out of sight, and then stands just left of the screen, also out of sight.
  -- As with `fall`, it stays past the edge until the next time, so a `when` can see it there
  app.word { name = "drift", help = "Moves to the right. Once it is past the right edge it comes back in from the left.",
    example = "drift 3", takes = { { "far", "number", from = 0 } }, sets = { "x" },
    run = function(me, far)
      local x, width = me.x, me.width
      local left = me.shape.name == "circle" and x - width / 2 or x  -- the `x` of a circle is its middle
      if left > RIGHT then x = x - RIGHT - width end
      me.x = x + far * app.step() * STEPS
    end }

  app.hint { names = "print", says = 'Write `show`, like: `show "score {score}"`' }
  app.hint { names = "ask", says = "There is no box to type in here. Ask for a key: `when key space`" }
end }
