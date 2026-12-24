return {
{ "capitals don't matter", 'Score = 5\nscore += 1\nPrint SCORE', '6' },
{ "a value called kind", 'kind = "cat"\nprint "a {kind}"', 'a cat' },
{ "a value called end", 'end = 10\nn = 8\nrepeat while n < end\n  n += 1\n  print n', '9\n10' },
{ "a value called count", 'count = 3\nbag = 1, 2\nprint count bag.count', '3 2' },
{ "a thing and its value with one name", 'bell\n  bell = 5\n  print bell', 'line 2: `bell` is a thing. Pick another name for this value.' },
{ "a value called time", 'time = 2s\nprint time * 2', '4s' },
{ "names with a digit or a line in them", 'player_2 = "Bob"\nx1 = 5\nprint player_2 x1', 'Bob 5' },
{ "names in other alphabets", 'größe = 180\nимя = "Anna"\nprint "{имя}: {größe}"', 'Anna: 180' },
{ "a word called repeat_it", 'teach repeat_it what\n  print what what\nrepeat_it "ho"', 'ho ho' },
{ "a value called function", 'function = 1\nreturn = 2\nprint function + return', '3' },
{ "a word with capitals", 'teach SayHi Name\n  print "Hi {name}"\nsayhi "Ann B"', 'Hi Ann B' },
}
