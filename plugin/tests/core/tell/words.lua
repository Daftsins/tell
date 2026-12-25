-- The word that plumtree brings. The words of the plugin stay, and its warm.h is played in the place of theirs.
return { name = "plumtree", kit = 2, uses = { "sound" }, setup = function(app)
  app.word { name = "plum", help = "Folds what is loud back down.",
    example = "sound = plum sound", takes = { { "number", "number" } }, gives = "number",
    sound = "own part", made_of = "plum.h Plum", run = function() end }
end }
