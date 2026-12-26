-- A game of falling things: the words of Tell's window, and two of its own on top of them. The picture and the events
-- are the window's.
return { name = "catch", kit = 3, goes_on = true, uses = { "window" }, without = { "print", "ask" },
  setup = function(app)
  local BOTTOM = 600                                                 -- of the screen: `screen.height` of the games
  -- in a second of the window. So `fall 4` is as fast there as `move down 4`, and just as fast with any other step
  local STEPS = 60
  local RIGHT = 800                                                  -- and `screen.width`
  app.setting { name = "gravity", kind = "number", start = 1, from = 0, whole = true,
    help = "How fast things fall: with 2 it is twice as fast." }
  -- One that got below the screen stays there until the next time, however fast it is: so a `when` can see it there
  app.word { name = "fall", help = "Moves down, `gravity` times as far. Once it is below the screen it is taken away.",
    example = "fall 4", takes = { { "far", "number", from = 0 } }, sets = { "y" },
    run = function(me, far)
      if me.y > BOTTOM + me.height then app.remove(me) return end
      me.y = me.y + far * app.program().gravity * app.step() * STEPS
    end }
  -- A `when` can see it past the edge: it only comes back the next time
  app.word { name = "drift", help = "Moves to the right, as far as `fall` moves down with a gravity of 1. "
      .. "Once it is past the right edge it comes in again from the left.",
    example = "drift 3", takes = { { "far", "number", from = 0 } }, sets = { "x" },
    run = function(me, far)
      if me.x > RIGHT then me.x = -me.width end
      me.x = me.x + far * app.step() * STEPS
    end }

  app.hint { names = "print", says = 'Write `show`, like: `show "score {score}"`' }
  app.hint { names = "ask", says = "There is no box to type in here. Ask for a key: `when key space`" }
end }
