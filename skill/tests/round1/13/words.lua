-- A game of falling things: the words of Tell's window, and three of its own on top of them. The picture and the events
-- are the window's.
return { name = "catch", kit = 1, uses = { "window" }, without = { "print", "ask" }, setup = function(app)
  local BOTTOM = 600                                                 -- of the screen: `screen.height` of the games
  local RIGHT = 800                                                  -- and its `screen.width`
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
  -- `x` is the left edge, but of a circle the middle. Half a width past the right edge both are out of sight, and so
  -- they are a whole width before the left one
  app.word { name = "drift", help = "Moves to the right. Once it is past the right edge it comes back in from the left.",
    example = "drift 3", takes = { { "far", "number", from = 0 } }, sets = { "x" },
    run = function(me, far)
      local out = RIGHT + me.width / 2
      if me.x > out then me.x = me.x - out - me.width end
      me.x = me.x + far * app.step() * STEPS
    end }

  app.hint { names = "print", says = 'Write `show`, like: `show "score {score}"`' }
  app.hint { names = "ask", says = "There is no box to type in here. Ask for a key: `when key space`" }
end }
