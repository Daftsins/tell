-- Words for music, as an example of an app. None of this is the language.
-- `play` is one bar of a pattern and takes that bar; `loop` goes on; `sound` is one hit, right now.
--   words/patterns.lua   what a pattern is, and making a new one from an old one
--   words/notes.lua      from the name of a note to a note, scales and chords
--   words/playing.lua    the words
return { name = "music", kit = 3, goes_on = true, uses = { "library", "keys" }, setup = function(app)
  app.file("words/playing")(app, app.file("words/patterns")(app), app.file("words/notes"))
end }
