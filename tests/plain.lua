-- programs with only Tell and `print`, against results worked out by hand from what each program says
return { main = function(H) H.module("tests/programs")(H, { "tests/plain" }, { ["plain/doors"] = { 2 }, ["plain/clock"] = { 3 } }) end }
