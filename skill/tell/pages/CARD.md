# Tell on one card
One line does one thing, from top to bottom. Lines moved in by two spaces belong to the line above. `--` starts a note. Capitals don't matter in names: `Score` is `score`. The words that do things come from the app you are in and are on the app's own page.
## 1 · Do
- A word, then its values, with spaces between: `wait 2s`. What takes time ends before the next.
- `-` in front of a line turns it off, with all under it. Take it away and the line is back.
## 2 · Remember
    score = 0
    score += 1
    bag = "key", "map"
    bag += "rope"
- `+=` `-=` `*=` `/=` `^=` change a value. On a list `+=` adds one and `-=` takes one out.
- `bag.count` `bag.first` `bag.last` `bag.2` `bag.(n)`. `nothing` is an empty list or no value.
- `price."apple" = 5` keeps a value by a name. Begin with `price = nothing`.
- A list of one: `bag = nothing`, `bag += "key"`. After `mine = bag` a change to one leaves the other.
## 3 · React
- `if score > 5` looks now, once. After it may come `else if` and `else`.
- `when score is 5` does its lines each time that becomes true, also at the start, and also if those of the last time aren't finished.
- `while score < 5` does its lines over and over as long as that is so, beside the rest. When it ends, its lines stop at once, and nothing is undone.
- An `if` at the left edge or straight inside a thing looks only once, at the start. For anything that happens later, write `when` or `while`.
- Tests: `is` `is not` `<` `>` `<=` `>=` (or `≤` `≥`), `bag has "key"`, `ready` for a yes or no. Join them with `and`, `or`, `not`. In a test `a = b` is written `a is b`.
- `try`: if one of its lines goes wrong, those under its `else` run, and `it` says why.
## 4 · Again
- `repeat 4`, `repeat` (forever), `repeat while n > 1` (the lines below wait), `every 2s`.
- `each bag` does its lines for each one in the list, and `it` is that one. `each bag item` calls it `item`. `stop` leaves a loop early.
## 5 · Teach
    teach add a b
      give a + b
    total = add 2 3
- `add` is a word like any other now. `a` and `b` are its values, and `give` hands one back. `use "tools"` brings the words of your program `tools`.
## Things
    door
      open = no
      teach unlock
        open = yes
        wait 3s
        open = no
    tell door unlock
- A name alone at the left edge, with lines under it, is a thing. Its lines run once.
- A thing straight inside another is its part, and comes and goes with it.
- `tell door unlock`: the door does it. `tell everyone unlock`: all who know it do.
- A name the program has means the program's, everywhere. Any other is the thing's own. Others write `door.open`. `me` is the thing itself.
- `when`, `while`, `every` and `teach` stand at the left edge or straight inside a thing, side by side. Only `while` may also go inside other lines.
## Values
- `3` `2s` `500ms` `50%` `yes` `no` `"a text with {score} in it"`. Every text needs quotes.
- Maths: `+` `-` `*` `/`, and `2 ^ 3` is 2 * 2 * 2. Brackets group: `(a + b) * 2`, and a word with its values among others: `add (add 1 2) 3`.
- A text has `name.count` `name.letters` `name.words` `name.lines`, and `name.number` if it is one.
