-- The words of this plugin that are worked out by a C++ part: KIT.md, "A word made of C++".
return { name = "small echo", kit = 2, uses = { "sound" }, setup = function(app)
  app.word { name = "warm", help = "Rounds off what is loud, a little more on one side than on the other.",
    example = "sound = warm sound", takes = { { "number", "number" } }, gives = "number",
    sound = "own part", made_of = "warm.h Warm", run = function() end }
end }
