-- What each part in parts.lua is, for the list while somebody types (suggest.lua): what a row says of it, and an
-- example. As plain data. tests/suggest.lua fails if the two files don't have the same names.
return {
  count = { help = "How many there are: items, letters or things.", example = "n = bag.count" },
  first = { help = "The first one in the list.", example = "next = bag.first" },
  last = { help = "The last one in the list.", example = "newest = bag.last" },
  letters = { help = "A list of the letters in the text.", example = "all = name.letters" },
  words = { help = "A list of the words in the text.", example = "all = name.words" },
  lines = { help = "A list of the lines in the text.", example = "all = note.lines" },
  number = { help = "The number that a text of digits stands for.", example = "n = answer.number" },
  names = { help = "A list of the names that values are kept by.", example = "all = price.names" },
}
