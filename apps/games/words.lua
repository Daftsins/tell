-- Words for small games, as an example of an app. None of this is the language: every app brings its own like these.
-- Most values can come in any order: each one shows what it is (a direction, a time, a color, a thing, a number).
-- The words stand in words/, one file for each part. places.lua there brings no words: it says where things are.

-- what people bring from other languages, and what it is here
local HINTS = {
  ["destroy die kill"] = "Write `remove`.",
  ["hide"] = "Write `hidden = yes`",
  ["create new spawn"] = "Write `make`, like: `make coin`",
  ["collides collide collision hits hit"] = "Write `touches`, like: `when touches coin`",
  ["click pressed"] = "Write `clicked`, like: `when clicked`",
  ["center centre middle"] =
    "The middle of the screen is `screen.width / 2` across and `screen.height / 2` down.",
  ["screenwidth"] = "Write `screen.width`.",
  ["screenheight"] = "Write `screen.height`.",
  ["goto teleport"] = "To put it somewhere: `x = 100` and `y = 200`",
  ["at"] = "To say where, put lines under the `make`, moved in: `x = 100` and `y = 200`",
  ["rotate turn"] = "Things can't turn.",
  ["bounce"] = "Turn its speed around: `speed = -speed`",
}
-- values people give a thing, which do nothing here
local GIVEN = {
  ["visible"] = "To hide it: `hidden = yes`",
  ["position"] = "Its place is `x = 100` and `y = 200`",
  ["image sprite"] = "Things have no pictures, only a `color` and a `shape`.",
  ["rotation"] = "Things can't turn.",
  ["screen"] = "The color of the screen is `background = blue`",
}
return { name = "games", kit = 3, goes_on = true, uses = { "library", "keys" }, setup = function(app)
  for names, says in pairs(HINTS) do app.hint { names = names, says = says } end
  for names, says in pairs(GIVEN) do app.hint { names = names, says = says, given = true } end
  local places, colors = app.file("words/things")(app)
  for _, part in ipairs { "moving", "touching", "mouse" } do app.file("words/" .. part)(app, places) end
  app.file("words/screen")(app, places, colors)
end }
