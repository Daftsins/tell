-- One word, `print`, for the programs that are about Tell alone. The suites know it as the app "print".
return { name = "print", kit = 1, setup = function(app)
  app.tells { name = "print", takes = { { "text", "text" } } }
  app.word { name = "print", help = "Puts texts and values on a line.", example = 'print "hello"',
    takes = { { "values", "shown", many = true } },
    run = function(_, ...) app.tell("print", table.concat({ ... }, " ")) end }
end }
