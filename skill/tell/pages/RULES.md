# The rules of Tell

The card has five ideas: they are what you can do in Tell. This page has seven rules: they are how Tell does it. If you know them, you can say what nearly every program does. First some words that you need to read them.

A value is a number, a text, a time, a yes or a no, or a list of these. `nothing` stands where there is none.

A name keeps a value for you. In `score = 5` the name is `score`.

A word does something. In `print score` the word is `print`, and it shows the 5.

A test is a question that has the answer yes or no, like `score > 5`.

A thing is a part of your program with a name of its own, like a cat or a door in a game.

# The seven rules

Rule 1: One line does one thing, from top to bottom.

Rule 2: A name has only one meaning.

Rule 3: A value stays as it is until a line changes it.

Rule 4: `if` asks its test once, `when` acts each time its test becomes true, and `while` goes on as long as its test is true.

Rule 5: A thing has its own lines, values and words.

Rule 6: A line that needs a value waits for it.

Rule 7: Tell never guesses, it says what is wrong and where.

Below, each rule has a part with all that follows from it. With rule 1 you also find how to do something many times and how to make words of your own, with rule 2 where a name counts, with rule 3 all kinds of values, and with rule 4 all about tests. At the end stand a few exceptions, each with its reason.

You don't have to read all of that. Come back when you want to know something exactly. You can copy each example into Tell's window, and what stands below it is what happens.

# Rule 1: one line does one thing

You read a program as Tell does it, line after line. Each line is done before the next one begins, also when it takes time or does something many times. With `teach` you make a word out of several lines, and then one line does them all.

Things, `when` and `every` don't hold up the lines below them, and neither does a `while` at the left edge or straight inside a thing. (A `while` inside other lines does: see rule 4.) They begin when the lines at the left edge come to a `wait`, to a question (`ask`) or to their end, and a thing also when a line asks for one of its values. That is why there is a `wait` in many examples.

## one line does one thing, from top to bottom

Each line is done after the one above it.

    print "one"
    print "two"

It prints:

    one
    two

## lines moved in belong to the line above

Two spaces more than the line above put a line under it. The next lines with the same number of spaces belong there too. A line with no spaces in front stands at the left edge, and belongs to no other line.

    if no
      print "never"
    print "always"

It prints:

    always

It can be more than two spaces. But lines that stand together under the same line need the same number of them.

    if yes
       print "three"
       if yes
         print "two more"

It prints:

    three
    two more

Here the second `print` has fewer spaces than the first, so Tell can't know where it belongs.

    if yes
        print "a"
      print "b"

On line 3 Tell says: This line is moved in by a different amount than the lines around it.

## a word comes first and its values after it

The values stand behind the word, with spaces between them. Some words give a value, like `rounded`. To use one in a line with others, put it and its values in brackets.

    print 1 2 "three"
    print (rounded 2.7) 4

It prints:

    1 2 three
    3 4

There is a space between a word and the bracket behind it. Only after a dot there is none, as in `bag.(n)`.

    print(5)

On line 1 Tell says: No brackets needed: `print 5`

## what takes time ends before the next line

`wait` takes as long as you say, and the line below it comes after that. `clock.passed` is how many seconds the program has been running. With `rounded` and a 1 at the end it has at most one digit after the point.

    print "a"
    wait 1s
    print (rounded clock.passed 1)

It prints:

    a
    1

## a note does nothing

What stands behind two dashes is a note for people.

    print "a" -- this is a note
    -- print "b"

It prints:

    a

An `if` may have only a note under it, and so may an `else`, a `when`, a `teach` or a loop. Then it does nothing, and a remark says so.

    if yes
      -- something comes here later
    print "on"

It prints:

    on

On line 1 Tell remarks: Only a note stands under this `if`, so it does nothing.

## a minus in front turns a line off

All the lines under it are off too.

    - if yes
      print "off"
    print "on"

It prints:

    on

A note may have a minus too, so you can put one in front of each line of a block.

    - -- twice, to be sure
    - print "a"
    - print "a"
    print "b"

It prints:

    b

Tell still checks a line that is off, so it works when you take the minus away.

    - prnt 5
    print "on"

On line 1 Tell says: There is no word `prnt`. Did you mean `print`?

So two things or two words can't have one name, also if one of them is off. Without the minus there would be two.

    - teach jump
      print "hop"
    teach jump
      print "hop hop"
    jump

On line 3 Tell says: `teach jump` is here twice.

A line that is off also gives no value.

    - low = 5
    print low

On line 2 Tell says: `low` has no value: line 1 gives it, and that line is off.

A word that is off can't be used, and a thing that is off isn't there. If you `tell` it something, nothing happens, and a remark says so.

    - cat
      teach jump
        print "hop"
    tell cat jump
    print "on"

It prints:

    on

On line 4 Tell remarks: The lines of `cat` are off, so there is no `cat` to do this.

## repeat does its lines as often as you say

`repeat` with a number does them that many times, one after the other.

    repeat 3
      print "hip"
    print "hooray"

It prints:

    hip
    hip
    hip
    hooray

Tell looks at the number once, before the first time. Here the line is done two times, though `n` changes.

    n = 2
    repeat n
      n += 5
    print n

It prints:

    12

With 2.5 the lines are done two times, and with less than 1 not at all.

    repeat 2.5
      print "hip"
    repeat 0.5
      print "never"

It prints:

    hip
    hip

## repeat without a number goes on until stop

Lines that are done again and again are a loop. `stop` leaves the loop, and the line below the loop comes next.

    n = 0
    repeat
      n += 1
      if n is 3
        stop
      print n
    print "out"

It prints:

    1
    2
    out

## repeat while is a fast calculation

`repeat while` does its lines again and again at full speed, and doesn't wait between the rounds. Time only goes by if a line in it takes time, like `wait`, or if it has very much to calculate. When its test isn't true any more, the line below comes next.

    n = 1
    repeat while n < 100
      n *= 2
    print n (rounded clock.passed 1)

It prints:

    128 0

## each does its lines for every item of a list

In them `it` is the item.

    bag = "key", "map"
    each bag
      print it

It prints:

    key
    map

You can give the item a name. `each` with `numbers` counts.

    each (numbers 1 3) n
      print n * 10

It prints:

    10
    20
    30

`each` goes through the list as it was at the beginning. Here its lines add two items, and those don't get a turn.

    bag = 1, 2
    each bag
      bag += it * 10
    print bag

It prints:

    1, 2, 10, 20

In an `each` and in a `repeat`, a value that one round gave is still there in the next. Here `last` is the number of the round before.

    each (1, 4, 9) n
      if n > 1
        print n - last
      last = n

It prints:

    3
    5

## stop leaves only the loop it is in

The loop around it goes on. Here `stop` ends the inner `each` two times.

    each (1, 2) n
      each (5, 6, 7) m
        if m is 6
          stop
        print n m

It prints:

    1 5
    2 5

## teach makes a word of your own

`teach` only says what the word does. Nothing happens until you use it.

    teach hello name
      print "hello {name}"
    print "first"
    hello "Ann"
    hello "Bob"

It prints:

    first
    hello Ann
    hello Bob

## give hands a value back and ends the word

After `give` no line of the word is done any more.

    teach size n
      if n > 10
        give "big"
      give "small"
    print (size 20) (size 3)

It prints:

    big small

## a word is done whole before the next line

This is so also when the word takes time.

    teach greet
      print "a"
      wait 1s
      print "b"
    greet
    print "c"

It prints:

    a
    b
    c

## a word can do itself

Each time has values of its own. Here `down 2` prints 2 and does `down 1`. When that is done, it goes on, and its `n` is still 2.

    teach down n
      if n > 0
        print n
        down (n - 1)
        print n
    down 2

It prints:

    2
    1
    1
    2

Something has to end it, like the `if` here. If it is sure that nothing does, Tell says so and doesn't begin.

    teach down n
      print n
      down (n - 1)
    down 3

On line 3 Tell says: `down` does itself again and again and never finishes. To go on and on, use `repeat`.

## use brings the words of another program

`use` stands at the left edge, with the name of the program in quotes. That program is in the same folder. Here are two programs. The first has the name `tools` and only the lines that teach a word. The second is a program of its own: it begins with `use`.

Save this as `tools` first:

    teach double n
      give n * 2

    use "tools"
    print (double 5)

It prints:

    10

# Rule 2: a name has only one meaning

The name of a value in your program means that value everywhere, but for names that a word or an `each` brings itself. A thing can have more names of its own, and so can a word that you teach. Those count only there. The values that a word gets, like `n` in `teach double n`, are always its own.

## a name is one word

It has letters, digits and `_`, and begins with a letter. There is no space in it, for a space ends a word, and no `-`, for that is a minus. With `_` you can put two words together.

    my_score = 5
    player2 = 7
    print my_score player2

It prints:

    5 7

This is two words, and Tell looks for a word called `my`.

    my score = 5

On line 1 Tell says: There is no word `my`.

## capitals don't matter in names

Names and Tell's own words may have big or small letters. It is the same name. That goes for the letters from a to z: `Š` and `š` are two.

    Score = 1
    SCORE += 1
    Print score

It prints:

    2

## a name is for one thing, word or value only

Two of them in the same place can't have the same name.

    score = 1
    teach score
      print 2
    print score

On line 2 Tell says: `score` is a value already, on line 1. Pick another name for the word.

    teach add
      print 1
    teach add
      print 2

On line 3 Tell says: `teach add` is here twice.

    cat
      lives = 9
    cat
      print 1

On line 3 Tell says: There are two `cat`. Put their lines together.

    cat
      lives = 9
    cat = 5

On line 3 Tell says: `cat` is a thing. Pick another name for this value.

    door
      open = no
    teach door
      print 1

On line 3 Tell says: `door` is a thing already. Pick another name for the word.

## the words of Tell itself can't be names

There are 25 of them, and no name can be one of them: `when` `while` `every` `teach` `if` `else` `try` `repeat` `each` `stop` `wait` `tell` `give` `use` `is` `not` `and` `or` `has` `it` `me` `everyone` `yes` `no` `nothing`. All other words come from the library or from the app you are in. The library is what every Tell brings along: `print`, `ask`, and words for numbers, lists, texts, dates and files.

    when = 3

On line 1 Tell says: `when` is one of Tell's own words. Pick another name.

## your word takes the place of one of the library

In this program the word is yours, and that is its only meaning.

    teach rounded n
      give "mine"
    print (rounded 2.7)

It prints:

    mine

## a name belongs to the program or to things

If the program has the name, it means that one everywhere, also in a thing.

    score = 1
    cat
      score += 1
      when score is 2
        score = 10
    wait 1s
    print score

It prints:

    10

If not, each thing has its own, and others write the thing in front.

    cat
      lives = 9
    dog
      lives = 3
    wait 1s
    print cat.lives dog.lives

It prints:

    9 3

A line in a thing can also change a value of the program, here under an `if`.

    winner = nothing
    ann
      points = 7
      if points > 5
        winner = "ann"
    wait 1s
    print winner

It prints:

    ann

A line straight under a thing can't give a value with `=` to a name that the program has already.

    lives = 3
    cat
      lives = 9

On line 3 Tell says: The program has a `lives` already, on line 1. Pick another name for the one of `cat`.

    best = 5
    player
      best = best + 1

On line 3 Tell says: The program has a `best` already, on line 1. To change it, write `best += 1`

What an app gives to every thing, like `color` in Tell's window, is always the thing's own: `color = red` straight under `cat` is right, also if the program has a `color`.

A name that begins under an `if` or a `repeat` at the left edge is the program's too.

    if yes
      gift = "kite"
    cat
      print gift

It prints:

    kite

## the value a word gets leaves yours alone

Inside the word `n` is its own, so there too it has only one meaning. The same goes for the name in an `each`.

    n = 1
    teach show_it n
      n += 1
      print n
    show_it 5
    each (7, 8) n
      print n
    print n

It prints:

    6
    7
    8
    1

## a value that begins inside a word stays inside

One that was there before is changed.

    total = 1
    teach work
      total = 2
      extra = 3
      print extra
    work
    print total

It prints:

    3
    2

Outside of the word there is no such value.

    teach work
      extra = 3
      print extra
    work
    print extra

On line 5 Tell says: There is no `extra` here. If it's text, it needs quotes: `print "extra"`

The same goes for a value that begins in a `when`, a `while` or an `every`.

    when yes
      extra = 3
      print extra
    wait 1s
    print extra

On line 5 Tell says: There is no `extra` here. If it's text, it needs quotes: `print "extra"`

Such a value also begins anew each time. If the next round of a `while` needs it, give it a value above the `while`.

    n = 0
    while n < 3
      n += 1
      if n > 1
        print last
      last = n

On line 5 Tell says: `last` has no value yet. Give it one first: `last = 0`

# Rule 3: a value stays as it is

A number stays a number and a text stays a text, also when they look the same. You can work out new values from the ones you have. The old ones don't change by that.

## a name keeps a value

`=` gives a value to a name. Giving it another one takes the place of the first.

    score = 5
    print score
    score = "none"
    print score

It prints:

    5
    none

## a name keeps what was worked out, not how

`b` was worked out when its line was done, so it doesn't follow `a`.

    a = 1
    b = a + 1
    a = 10
    print b

It prints:

    2

## a sign with = changes a value

`+=` adds, `-=` takes away, `*=` times, `/=` divided by, `^=` to the power of.

    n = 10
    n += 2
    print n
    n -= 4
    print n
    n *= 3
    print n
    n /= 6
    print n
    n ^= 2
    print n

It prints:

    12
    8
    24
    4
    16

## maths goes as in school

Times and divided come before plus and minus. Brackets go first.

    print 2 + 3 * 4
    print (2 + 3) * 4
    print 2 ^ 3 10 / 4 7 - 9

It prints:

    14
    20
    8 2.5 -2

`^` comes first of all, also before a minus in front. If there are two, the right one goes first, so the second line here is 2 ^ 9.

    print -2 ^ 2
    print 2 ^ 3 ^ 2

It prints:

    -4
    512

## a number is shown exactly, with 12 digits

A number that needs more than 12 digits is rounded to 12. Write `rounded` to make it shorter.

    print 10 / 4 10 / 3
    print (rounded (10 / 3) 2)

It prints:

    2.5 3.33333333333
    3.33

## a time has s or ms behind it, and % is a part of 1

A second is 1000ms, and 50% is half.

    print (2s is 2000ms) 200 * 50%

It prints:

    yes 100

If you add 2s and 500ms, you get a time. If you divide 2s by 500ms, you get a number, because 500ms fits into 2s four times.

    print 2s + 500ms
    print 2s / 500ms

It prints:

    2.5s
    4

## a text stands in quotes, and { } puts a value in it

What stands between { and } is worked out.

    score = 3
    print "score" "{score} and {score + 1}"

It prints:

    score 3 and 4

In the value there can be a text of its own, like the `" and "` here. The value then begins right behind the `{`.

    bag = "key", "map"
    print "all: {joined bag " and "}"

It prints:

    all: key and map

With a space behind the `{`, the text always ends at the next quote, and the `{` is only a sign. If the other way would make sense too, a remark says how Tell took it.

    print "{ " 5 " }"

It prints:

    {  5  }

## capitals do matter in texts

A text stays just as you write it. Two texts are the same only if each letter is.

    print ("Ann" is "ann")
    print ("Ann" is "Ann")

It prints:

    no
    yes

## a plus between texts joins them

    print "rain" + "bow"

It prints:

    rainbow

## a text can be counted and taken apart

`letters`, `words` and `lines` are lists. `number` is the number that a text of digits stands for.

    name = "Ann Lee"
    print name.count name.letters.first
    print name.words.last name.lines.count
    price = "5"
    print price.number + 1

It prints:

    7 A
    Lee 1
    6

## a number and a text are never the same

The 5 in quotes is a text.

    a = 5
    b = "5"
    print (a is b) (a is b.number)

It prints:

    no yes

## a list is values with commas between them

`count` is how many there are, and an item goes by its number. A number that is worked out stands in brackets.

    bag = "key", "map", "rope"
    print bag.count bag.first bag.last
    print bag.2
    n = 3
    print bag.(n)

It prints:

    3 key rope
    map
    rope

You can change an item by its number. The next number after the last one adds an item. A number after that is a mistake.

    bag = "key", "map"
    bag.1 = "cup"
    bag.3 = "rope"
    print bag
    bag.9 = "hat"

It prints:

    cup, map, rope

On line 5 Tell says: This list has 3 items, so there is no number 9 to change.

## on a list += adds one and -= takes one out

The new one comes last.

    bag = "key", "map"
    bag += "rope"
    print (joined bag " ")
    bag -= "key"
    print (joined bag " ")

It prints:

    key map rope
    map rope

`-=` takes out only one, the first that is the same. If there is none, nothing happens.

    bag = "key", "map", "key"
    bag -= "key"
    print bag
    bag -= "rope"
    print bag

It prints:

    map, key
    map, key

## += adds one item, also when that is a list

A list that is added becomes one item of the other, so here there are 4 and not 5.

    bag = 3, 1, 2
    bag += 4, 5
    print bag.count
    print bag

It prints:

    4
    3, 1, 2, (4, 5)

## nothing is no value, and a list with nothing in it

A list that is empty at first begins with `nothing`.

    bag = nothing
    print bag.count
    bag += "key"
    print bag.count bag.first

It prints:

    0
    1 key

An item that isn't there is `nothing` too, in any list.

    bag = "key", "map"
    empty = nothing
    print bag.5 empty.1

It prints:

    nothing nothing

You can ask if there is a value.

    best = nothing
    if best is nothing
      print "no best yet"

It prints:

    no best yet

## a value can be kept by a name in quotes

Here `price` keeps a number for each fruit. Begin with `nothing`. Here `fruit` keeps the text "apple". To use the text that a name keeps, put the name in brackets.

    price = nothing
    price."apple" = 5
    price."apple" += 1
    fruit = "apple"
    print price.(fruit)

It prints:

    6

## each takes one value alone, too

You often don't know how many there are, one or more. So `each` takes a value that isn't a list as if it were a list of one. It stays one value all the same: `fruit.first` would be a mistake here.

    fruit = "fig"
    each fruit
      print it

It prints:

    fig

And `+=` after `nothing` makes a list, because `nothing` is an empty list. If you want to add numbers, begin with 0.

    list = nothing
    list += 1
    list += 1
    print list
    total = 0
    total += 1
    total += 1
    print total

It prints:

    1, 1
    2

## a list is copied when it gets another name

After that a change to one leaves the other as it is.

    bag = "key", "map"
    mine = bag
    mine += "rope"
    print bag.count mine.count

It prints:

    2 3

The same goes for a list that you hand to a word.

    teach grow list
      list += "x"
      give list.count
    mine = "key", "map"
    print (grow mine) mine.count

It prints:

    3 2

And for values that are kept by a name in quotes.

    price = nothing
    price."fig" = 2
    other = price
    other."fig" = 9
    print price."fig" other."fig"

It prints:

    2 9

# Rule 4: if, when and while

All three have a test behind them. If its answer is yes, the test is true. `if` asks once, and `when` and `while` ask again and again. `every` is here too, for it looks at the clock.

## if looks once, now

`if` does its lines when its test is true. If not, `else if` gets its turn, and then `else`. Only one of them is done.

    score = 7
    if score > 10
      print "great"
    else if score > 5
      print "good"
    else
      print "go on"

It prints:

    good

## an if at the left edge doesn't look again

The value becomes 1 a second time, and only `when` sees that.

    n = 1
    if n is 1
      print "if"
    when n is 1
      print "when"
    wait 1s
    n = 2
    wait 1s
    n = 1

It prints:

    if
    when
    when

If it seems that you wanted a `when`, Tell says so in a remark. The program runs all the same.

    if clock.passed > 1
      print "one second"

On line 1 Tell remarks: This `if` looks only once, right at the start. To do it each time it happens: `when clock.passed > 1`. To do it for as long as it lasts: `while clock.passed > 1`

## when also happens if it is true at the start

If its test is true from the start, `when` does its lines too, right at the beginning.

    score = 5
    when score is 5
      print "five"

It prints:

    five

## when happens each time it becomes true

While its test stays true, nothing more happens. It has to stop being true before `when` can happen again.

    n = 1
    when n > 0
      print "now {n}"
    wait 1s
    n = 2
    wait 1s
    n = 0
    wait 1s
    n = 3

It prints:

    now 1
    now 3

## when looks after the lines that run now

It looks when they come to a `wait` or to their end. What was true only in between is not seen.

    light = no
    when light
      print "on"
    wait 1s
    light = yes
    light = no
    print "never seen"

It prints:

    never seen

`when` and `while` ask their test again and again. If there is a word in the test, all its lines are done each time.

    looks = 0
    teach look
      looks += 1
      give no
    when look
      print "never"
    wait 1s
    print (looks > 1)

It prints:

    yes

## a when starts again while its last time still goes on

The first time isn't stopped by the second. Both see the value that `n` has now.

    n = 0
    when n > 0
      print "start {n}"
      wait 2s
      print "end {n}"
    n = 1
    wait 500ms
    n = 0
    wait 500ms
    n = 2

It prints:

    start 1
    start 2
    end 2
    end 2

## while goes round as long as its test is so

When its lines are done and the test is still true, `while` does them again.

    n = 0
    while n < 3
      n += 1
      print n

It prints:

    1
    2
    3

It waits for its test too, and begins when that becomes true.

    on = no
    while on
      print "lit"
      wait 2s
    wait 1s
    print "now"
    on = yes
    wait 500ms
    on = no

It prints:

    now
    lit

## while goes on beside the rest, repeat while ends first

At the left edge a `while` doesn't hold up the lines below it.

    n = 0
    while n < 2
      n += 1
      print n
    print "after"

It prints:

    after
    1
    2

The lines below a `repeat while` wait until it is over.

    n = 0
    repeat while n < 2
      n += 1
      print n
    print "after"

It prints:

    1
    2
    after

## a while that ends stops its lines at once

When its test isn't true any more, its lines stop at a `wait`, also in the middle. Here `b` is never printed.

    on = yes
    while on
      print "a"
      wait 1s
      print "b"
    wait 500ms
    on = no

It prints:

    a

Like `when`, it looks when its lines come to a `wait` or to their end. What stands above that `wait` is still done.

    on = yes
    while on
      on = no
      print "still done"
      wait 1s
      print "never done"

It prints:

    still done

## a while that ends undoes nothing

What the lines of a `while` changed stays as they left it. The lamp doesn't go back to off.

    on = yes
    lamp = "off"
    while on
      lamp = "lit"
      wait 1s
    print lamp
    wait 1500ms
    print lamp
    on = no
    wait 500ms
    print on lamp

It prints:

    off
    lit
    no lit

## every does its lines again and again, with that time between

`every 1s` waits one second first, and then does its lines for the first time. `every` starts a new round also when the last one isn't finished. (Making sounds has a page of its own, `SOUND.md`.)

    n = 0
    every 1s
      n += 1
      if n < 3
        print "go" (rounded clock.passed 1)
        wait 1500ms
        print "end" (rounded clock.passed 1)

It prints:

    go 1
    go 2
    end 2.5
    end 3.5

The time may change from round to round. Here the first round comes after 1 s, and the second one 2 s later.

    pause = 1s
    every pause
      if pause < 3s
        print (rounded clock.passed 1)
        pause += 1s

It prints:

    1
    3

## when, while, every and teach stand side by side

They go at the left edge or straight inside a thing.

    cat
      lives = 2
      when lives is 0
        print "oh no"
    wait 1s
    cat.lives = 0

It prints:

    oh no

Only `while` may also go inside other lines.

    n = 0
    if n is 0
      while n < 2
        n += 1
        print n

It prints:

    1
    2

There the line below it waits until it is over.

    n = 0
    if n is 0
      while n < 2
        n += 1
        print n
      print "after"

It prints:

    1
    2
    after

There a `when` is a mistake.

    if yes
      when yes
        print 1

On line 2 Tell says: `when` stands on its own, not inside other lines. To check something right now, use `if`.

## a test is a yes or a no

`is`, `is not`, `<`, `>`, `<=` and `>=` compare two values and give `yes` or `no`.

    print (3 is 3) (3 is not 3)
    print (2 < 3) (2 > 3)
    print (3 <= 3) (2 >= 3)

It prints:

    yes no
    yes no
    yes no

A value that is `yes` or `no` is a test by itself.

    ready = yes
    tired = no
    if ready and not tired
      print "go"

It prints:

    go

## in a test, the same is written is

`=` only gives a value.

    x = 5
    if x = 5
      print "five"

On line 2 Tell says: `=` gives a value. To compare, write `is`: `if x is 5`

## tests are joined with and, or and not

With `and` both have to be true, with `or` one is enough, and `not` turns it round.

    rain = yes
    cold = no
    print (rain and cold) (rain or cold)
    print (not rain) (not cold)

It prints:

    no yes
    no yes

Tell goes from left to right and stops when the answer is clear. Here `x is 0` is true already, so it doesn't divide by 0.

    x = 0
    if x is 0 or 5 / x > 1
      print "ok"

It prints:

    ok

## has looks inside a list

`has` is a test: is this in it?

    bag = "key", "map"
    print (bag has "key") (bag has "rope")

It prints:

    yes no

# Rule 5: a thing has its own lines, values and words

What stands under the name of a thing belongs to that thing. Two things can have the same names in them and don't get in each other's way. The rest of the program can ask for these values, and tell the thing to do its words.

## a name with lines under it is a thing

Its lines run once. A new name in these lines belongs to the thing, and others write the name of the thing in front.

    cat
      lives = 9
      print "meow"
    wait 1s
    print cat.lives

It prints:

    meow
    9

Others can change a value of a thing.

    cat
      lives = 9
    cat.lives = 8
    print cat.lives

It prints:

    8

But they can't add a name that the thing doesn't have, like `food` here. Only its own lines can do that.

    cat
      lives = 9
    cat.food = 5

On line 3 Tell says: `cat` has no `food`.

## a thing is never copied

A list is copied when it gets another name, but a thing is not. Here is only one cat, and it has two names.

    cat
      lives = 9
    pet = cat
    pet.lives = 8
    print cat.lives

It prints:

    8

## me is the thing itself

With `me` a thing can hand itself to a word.

    teach feed who
      who.food += 1
    cat
      food = 0
      feed me
      print food

It prints:

    1

In a word at the left edge, `me` is the thing that does the word.

    teach hurt
      me.lives -= 1
    cat
      lives = 9
      hurt
      print lives

It prints:

    8

## tell makes a thing do a word it knows

`tell` comes first, then the thing, then the word and its values.

    door
      open = no
      teach unlock key
        if key is "gold"
          open = yes
    tell door unlock "tin"
    print door.open
    tell door unlock "gold"
    print door.open

It prints:

    no
    yes

If one thing has to do several words, put them under `tell` and its name. The thing does them one after the other. Unlike a `tell` in one line, this one holds up the line below until all of them are done.

    door
      teach knock
        wait 1s
        print "knock"
      teach open_up
        print "open"
    tell door
      knock
      open_up
    print "after"

It prints:

    knock
    open
    after

## tell everyone reaches all things that know the word

`everyone` is every thing. One that doesn't know the word does nothing.

    cat
      teach hello
        print "meow"
    dog
      teach hello
        print "woof"
    rock
      weight = 5
    tell everyone hello
    print rock.weight

It prints:

    meow
    woof
    5

The program itself is not a thing, so here it is said two times and not three.

    teach hello
      print "hi"
    cat
      lives = 9
    dog
      lives = 1
    tell everyone hello
    print cat.lives dog.lives

It prints:

    hi
    hi
    9 1

## its own word comes before the one at the left edge

So a thing can do a word in its own way. The dog has none of its own, so it does the one that all have.

    teach hello
      print "hi"
    cat
      teach hello
        print "meow"
      hello
    dog
      hello

It prints:

    meow
    hi

## a thing inside a thing is its part

It comes with the thing it is in, and it is found through that one.

    car
      print "car"
      wheel
        size = 5
        print "wheel"
    wait 1s
    print car.wheel.size

It prints:

    car
    wheel
    5

As long as only one thing has a part of that name, and no other thing is called so, `wheel.size` means the same. If there are more, Tell asks whose you mean.

    car
      wheel
        size = 5
    print wheel.size
    bus
      wheel
        size = 6

On line 4 Tell says: There are 2 things called `wheel`. Say whose: `car.wheel` or `bus.wheel`

The part is a thing too. To ask for a value of the thing around it, it writes the name in front, as all others do.

    house
      rooms = 4
      door
        print house.rooms

It prints:

    4

Without the name it is a mistake.

    house
      rooms = 4
      door
        print rooms

On line 4 Tell says: `rooms` belongs to `house`: `print house.rooms`

# Rule 6: a line that needs a value waits for it

Some values come later, like the answer to a question. The lines that need such a value wait until it is there. You don't have to do anything for that. If a value can't come at all, Tell says so: see rule 7.

## asking for a value of a thing lets it begin first

The thing does its first lines, up to a `wait` in them, before the line that asks goes on.

    print "one"
    cat
      print "cat"
      lives = 9
    print cat.lives
    print "two"

It prints:

    one
    cat
    9
    two

## what uses an answer waits for that answer

`ask` shows a question and gives what the person types. A thing, a `when`, a `while` or an `every` begins when each value of the program that it uses has been given. The dog uses none, so it doesn't wait.

    name = ask "Who?"
    print "hello {name}"
    cat
      print "cat of {name}"
    dog
      print "dog"
    when name is "Ann"
      print "it is Ann"

When it asks, type `Ann`.

It prints:

    dog
    hello Ann
    cat of Ann
    it is Ann

What uses a thing waits as long as that thing does.

    name = ask "Who?"
    hero
      title = "Sir {name}"
    board
      print hero.title

When it asks, type `Bob`.

It prints:

    Sir Bob

A thing can ask too. Then the others begin, and only a line that uses the answer waits, right where it stands.

    cat
      name = ask "Cat's name?"
    dog
      print "I know {cat.name}"
    print "it is {cat.name}"
    print "end"

When it asks, type `Tom`.

It prints:

    I know Tom
    it is Tom
    end

## what may be missing begins with nothing

Give the name `nothing` first, and it has a value from the start. So no line has to wait, and you can ask for it.

    cat
      name = nothing
      wait 1s
      name = "Tom"
    if cat.name is nothing
      print "no name yet"
    when cat.name is "Tom"
      print "it is Tom"

It prints:

    no name yet
    it is Tom

## a value that is there already isn't waited for

Everything begins as soon as each value it uses has been given once. `total` is there from the start, so the bill doesn't wait for the answer.

    total = 0
    total += ask "Price?"
    bill
      print "bill {total}"
    print "the program {total}"

When it asks, type `5`.

It prints:

    bill 0
    the program 5

What has to happen after the answer goes below the question, or in a `when`.

    total = 0
    total += ask "Price?"
    done = yes
    bill
      when done
        print "bill {total}"

When it asks, type `5`.

It prints:

    bill 5

# Rule 7: Tell never guesses, it says what is wrong

If a line can't be done, Tell says so, and in which line. If it can be done but may not be what you wanted, Tell does it, and a remark says so.

## with a mistake that can be seen, nothing begins

Tell looks at all of the program first, so not even the first line is done.

    print "a"
    prnt "b"

On line 2 Tell says: There is no word `prnt`. Did you mean `print`?

## what only looks like a slip runs, with a remark

The program does what stands there. The remark only says where to look, if it isn't what you wanted.

    player1 = 0
    player2 = 0
    print player1

It prints:

    0

On line 2 Tell remarks: `player2` gets a value, but nothing ever uses it. Did you mean `player1`?

A remark never stops anything. It goes away when you change the line so that it can't be a slip any more: here, when a line uses `player2`, or when you take the line out or turn it off. If you meant it so, leave it as it is.

    player1 = 0
    - player2 = 0
    print player1

It prints:

    0

## a value that can't come any more is told

When no line can give it from here on, Tell says so.

    score = 3
    if score > 5
      prize = "car"
    cat
      print "the prize is {prize}"

On line 5 Tell says: `prize` has no value yet. If it may be missing, begin with `prize = nothing`.

A line at the left edge can't wait for a value that only a line below it gives, for that line comes later.

    print prize
    prize = "car"

On line 1 Tell says: `prize` has no value yet. If it may be missing, begin with `prize = nothing`.

Two that wait for each other are told too.

    ann
      wait 1s
      print bob.age
      age = 5
    bob
      wait 1s
      print ann.age
      age = 7

On line 7 Tell says: `bob` waits for `ann.age`, and `ann` waits for `bob`. One of them has to go first.

On line 3 Tell says: `bob.age` has no value yet. If it may be missing, begin with `age = nothing` in `bob`.

## after a mistake its lines stop and the others go on

What went wrong while the program runs ends only the lines it stands in.

    x = 0
    when yes
      print 5 / x
      print "not this"
    when yes
      print "goes on"

It prints:

    goes on

On line 3 Tell says: Nothing can be divided by 0.

After a mistake a `when` still does its lines the next time.

    n = 0
    when n < 5
      print 6 / n
    wait 1s
    n = 9
    wait 1s
    n = 2

It prints:

    3

On line 3 Tell says: Nothing can be divided by 0.

A `while` doesn't. As long as its test is true it would do its lines again and again, many times a second, and they would go wrong each time. So it has ended for good, also when its test becomes true once more.

    n = 0
    while n < 5
      print 6 / n
      wait 100ms
    wait 1s
    n = 9
    wait 1s
    n = 2
    print "nothing more"

It prints:

    nothing more

On line 3 Tell says: Nothing can be divided by 0.

## what doesn't come to an end is stopped

A few things could go on for ever, or keep everything else from its turn. For these there are limits.

A word may do itself 1000 times, one inside the other. After that it is a mistake.

    teach count n
      if n < 5000
        count (n + 1)
    count 1

On line 3 Tell says: `count` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`.

The word in the message is the one that came too much. If a word does others on its way round, it may be one of those: here `f` goes round, and `half` is named.

    teach half n
      give n / 2
    teach f n
      if (half n) > 0
        f (n - 1)
    f 5000

On line 4 Tell says: `half` does itself more than 1000 times, one inside the other, and that is too deep. To do something many times, use `repeat`.

When lines start each other again and again and no time goes by, Tell stops them after about 1000 rounds. A `when` that was stopped like this doesn't look again.

    a = 0
    b = 0
    when a > b
      b += 1
    when b is a
      a += 1
    wait 1s
    print "goes on"

It prints:

    goes on

On line 3 Tell says: This `when` happens again and again and no time goes by. Put a `wait` in it.

A long calculation in lines of its own may take as long as it needs: every now and then it lets the others have a turn. But a word in the test of a `when` or a `while`, or in a text that stays up to date, holds up everything. After 5 seconds Tell gives up on it and says: This has been going round for 5 seconds without an end. The rest goes on, and a `when` or `while` with such a test doesn't look again. A program around Tell may set another limit.

## try does something else when it goes wrong

If a line under `try` goes wrong, the ones after it are left out, and those under `else` are done. There `it` says why. Then the program goes on.

    x = 0
    try
      print "before"
      print 5 / x
      print "not this"
    else
      print "oh: {it}"
    print "goes on"

It prints:

    before
    oh: Nothing can be divided by 0.
    goes on

If nothing goes wrong, `else` is left out.

    try
      print 6 / 2
    else
      print "oh"

It prints:

    3

`try` undoes nothing. What changed before the mistake stays so.

    n = 1
    try
      n = 2
      n = 5 / 0
    else
      print n

It prints:

    2

A mistake in a word that you use under `try` counts too. But what you `tell` a thing to do, the thing does by itself. A mistake in that doesn't stop the lines under `try`.

    cat
      teach jump
        print 5 / 0
    try
      tell cat jump
      print "goes on"
    else
      print "never"

It prints:

    goes on

On line 3 Tell says: Nothing can be divided by 0.

# Exceptions

Here Tell does something that you wouldn't expect from the seven rules. Each one says why.

## a word may stand above the line that teaches it

Tell reads all of the program before it begins, so you don't have to put your words in order as rule 1 would want it.

    hello
    teach hello
      print "hi"

It prints:

    hi

## tell doesn't wait for the word to end

By rule 1 the next line would wait. But whoever tells somebody to do something goes on with their own work. This goes for `tell cat greet` in one line. With the words under it, as rule 5 shows, `tell` waits. The word is done at once up to its first `wait`. Then the line below `tell` goes on, and the rest comes later.

    cat
      teach greet
        print "a"
        wait 1s
        print "b"
    tell cat greet
    print "c"

It prints:

    a
    c
    b

## the lines of the program itself go first

By rule 1 a thing that stands above them would go first. But these lines say how everything begins. They go on until their first `wait` or their end. Then come the things, then each `when` whose test is true, and then each `while`. An `every` waits for its time first. Later it is the same: if a `when` and a `while` become true in the same moment, the `when` goes first.

    print "one"
    cat
      print "cat"
    when yes
      print "when"
    print "two"
    wait 500ms
    print "three"

It prints:

    one
    two
    cat
    when
    three

It is the same with several `when` that become true in the same moment. First come those of the program, then those of the things.

    go = no
    cat
      when go
        print "cat"
    when go
      print "program"
    wait 1s
    go = yes

It prints:

    program
    cat

## a loop that may go on forever lets the others have a turn

`repeat 30`, `each` and `repeat while` do all their rounds one right after the other. A `while` and a `repeat` without a number may go on forever, and then nothing else would ever get its turn. So they do one round, let the others have theirs, and do the next: 60 rounds in a second. A `wait` in their lines makes a round longer.

    n = 0
    while n < 2
      n += 1
      print "a" n
    m = 0
    while m < 2
      m += 1
      print "b" m

It prints:

    a 1
    b 1
    a 2
    b 2

## 5 -3 is two values, and 5 - 3 is one

Values stand side by side with spaces between them, so behind a word the spaces say what a minus means. If it touches only the number behind it, it belongs to that number.

    print 5 -3
    print 5 - 3
    print 5-3

It prints:

    5 -3
    2
    2

Where only one value can stand, like behind a `=` or in brackets of its own, it is always a minus.

    n = 5 -3
    print n (5 -3)

It prints:

    2 2

## your value comes before a value of the library

The library has many words, and more may come. So you don't have to know them all, and a name you give is yours. Here `print` is both, your value and the word.

    print = 5
    print print

It prints:

    5

If a name can only be meant as the word, Tell says so.

    random = 5
    print (random 1 1)

On line 2 Tell says: Here `random` is your own value, so the word `random` can't be used. Give your value another name.

## a thing may have the name of a word

By rule 2 this would be a mistake. But you can't know every word that there is when you look for a name. So a name with lines under it is a thing, also if the library or the app has a word with that name. With a word that you teach yourself it stays a mistake. It only needs a value or a `when` of its own, or a line that uses it as a thing.

    print
      copies = 5
    wait 1s
    print print.copies

It prints:

    5

## += never makes a text of a number

With a plus, `5 + "a"` is a text. But a total that turned into a text would only be noticed much later. So with `+=` a text that is added to a number is a mistake. A number added to a text joins it.

    name = "a"
    name += 5
    print name
    total = 0
    total += "abc"

It prints:

    a5

On line 5 Tell says: The text "abc" can't be added to a number. If there is a number in it, `.number` gives it.

## numbers that are shown the same are the same

A computer can't keep every number exactly, not even 0.1. The last digits come out a tiny bit wrong, and Tell looks past that: ten times 0.1 is 1.

    n = 0
    repeat 10
      n += 0.1
    print n (n is 1)

It prints:

    1 yes

That goes for numbers that need no more than the 12 digits that are shown. If one needs more, two can look the same and still differ.

    n = 123456789.0001
    print n (n is 123456789)

It prints:

    123456789 no
