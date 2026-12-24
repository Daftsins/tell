-- What may stand after a dot, and what sort that has, for the compiler and the runtime alike: `bag.count`,
-- `name.words`. "item" is one of what is in it. How a part is worked out stands in runtime.lua (T.part).
return {
  list = { count = "number", first = "item", last = "item" },
  text = { count = "number", letters = "list", words = "list", lines = "list", number = "number" },
  named = { count = "number", names = "list" },                      -- values kept by a name: `prices."apple"`
  thing = { count = "number" },                                      -- `cat.count`: how many there are
}
