# The rules of Tell
Here is exactly what Tell does, one rule at a time. Each rule has an example that you can copy into Tell's window, and what stands below it is what happens.
# Do
## one line does one thing, from top to bottom
Each line is done after the one above it.
    print "one"
    print "two"
It prints:
    one
    two
## lines moved in belong to the line above
Two spaces in front of a line put it under the line above. What isn't moved in goes on by itself.
    if no
      print "never"
    print "always"
It prints:
    always
## a word comes first and its values after it
The values stand behind the word, with spaces between them. A word that gives a value stands in brackets when it is among others.
    print 1 2 "three"
    print (rounded 2.7) 4
It prints:
    1 2 three
    3 4
## what takes time ends before the next line
`wait` takes as long as you say, and the line below it comes after that.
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
## a minus in front turns a line off
All the lines under it are off too.
    - if yes
      print "off"
    print "on"
It prints:
    on
Tell still checks a line that is off, so it works when you take the minus away.
    - prnt 5
    print "on"
On line 1 Tell says: There is no word `prnt`. Did you mean `print`?
## capitals don't matter in names
Names and Tell's own words may have big or small letters. It is the same name.
    Score = 1
    SCORE += 1
    Print score
It prints:
    2
## capitals do matter in texts
Two texts are the same only if each letter is.
    print ("Ann" is "ann")
    print ("Ann" is "Ann")
It prints:
    no
    yes
# Remember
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
## += never makes a text of a number
A text that is added to a number is a mistake. A number added to a text joins it.
    name = "a"
    name += 5
    print name
    total = 0
    total += "abc"
It prints:
    a5
On line 5 Tell says: The text "abc" can't be added to a number. If there is a number in it, `.number` gives it.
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
Begin with `nothing`. A name that stands in a value goes in brackets.
    price = nothing
    price."apple" = 5
    price."apple" += 1
    fruit = "apple"
    print price.(fruit)
It prints:
    6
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
And for values that are kept by a name.
    price = nothing
    price."fig" = 2
    other = price
    other."fig" = 9
    print price."fig" other."fig"
It prints:
    2 9
# React
## if looks once, now
`if` does its lines when its test is so. If not, `else if` gets its turn, and then `else`. Only one of them is done.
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
## when also happens if it is true at the start
`when` does its lines at once if its test is already so.
    score = 5
    when score is 5
      print "five"
It prints:
    five
## when happens each time it becomes true
While its test stays so, nothing happens. It has to stop being so before `when` can happen again.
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
It looks when they come to a `wait` or to their end. What was so only in between is not seen.
    light = no
    when light
      print "on"
    wait 1s
    light = yes
    light = no
    print "never seen"
It prints:
    never seen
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
When its lines are done and the test is still so, `while` does them again.
    n = 0
    while n < 3
      n += 1
      print n
It prints:
    1
    2
    3
It waits for its test too, and begins when that becomes so.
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
Also in the middle, here before `b` is printed.
    on = yes
    while on
      print "a"
      wait 1s
      print "b"
    wait 500ms
    on = no
It prints:
    a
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
## tests are joined with and, or and not
With `and` both have to be so, with `or` one is enough, and `not` turns it round.
    rain = yes
    cold = no
    print (rain and cold) (rain or cold)
    print (not rain) (not cold)
It prints:
    no yes
    no yes
## has looks inside a list
`has` is a test: is this in it?
    bag = "key", "map"
    print (bag has "key") (bag has "rope")
It prints:
    yes no
# Again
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
## repeat without a number goes on until stop
`stop` leaves the loop, and the line below the loop comes next.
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
`repeat while` goes on at full speed, and the line below it comes when its test isn't so any more. No time goes by.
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
## every does its lines again and again, with that time between
The first time comes after that time, not at once. `every` starts a new round also when the last one isn't finished. In a sound `every sample` has rules of its own: `SOUND.md`.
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
# Teach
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
## a word may stand above the line that teaches it
Tell reads all of the program before it begins.
    hello
    teach hello
      print "hi"
It prints:
    hi
## a word can do itself
Each time has values of its own.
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
## a word is done whole before the next line
Also when it takes time.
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
## use brings the words of another program
`use` stands at the left edge, with the name of the program in quotes. That program is in the same folder.
Save this as `tools` first:
    teach double n
      give n * 2

    use "tools"
    print (double 5)
It prints:
    10
# Things
## a name with lines under it is a thing
Its lines run once. What they give with `=` belongs to it, and others write the name of the thing in front.
    cat
      lives = 9
      print "meow"
    wait 1s
    print cat.lives
It prints:
    meow
    9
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
## tell doesn't wait for the word to end
The word is done at once up to its first `wait`. Then the line below `tell` goes on, and the rest comes later.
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
There a `when` is a mistake.
    if yes
      when yes
        print 1
On line 2 Tell says: `when` stands on its own, not inside other lines. To check something right now, use `if`.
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
# Order
## the lines of the program itself go first
They go on until their first `wait` or their end. Then come the things, and then each `when`, `while` and `every`.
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
A thing, a `when`, a `while` or an `every` begins when each value that it uses has been given. The dog uses none, so it doesn't wait.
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
The same goes for a value that a thing asks for itself. A line that uses it waits right there.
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
Then there is a value from the start, so nothing waits, and you can ask for it.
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
## a value that can't come any more is told
When no line can give it from here on, Tell says so.
    score = 3
    if score > 5
      prize = "car"
    cat
      print "the prize is {prize}"
On line 5 Tell says: `prize` has no value yet. If it may be missing, begin with `prize = nothing`.
A line of the program itself doesn't wait for a name of the program. The lines above it had their turn.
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
# Names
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
A line under an `if` in a thing can give it too.
    winner = nothing
    ann
      points = 7
      if points > 5
        winner = "ann"
    wait 1s
    print winner
It prints:
    ann
Never both. If the first lines of a thing would give it one of its own, Tell says so.
    lives = 3
    cat
      lives = 9
On line 3 Tell says: The program has a `lives` already, on line 1. Pick another name for the one of `cat`.
    best = 5
    player
      best = best + 1
On line 3 Tell says: The program has a `best` already, on line 1. To change it, write `best += 1`
## its own word comes before the one at the left edge
The dog has none of its own, so it does the one that all have.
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
## your value comes before a value of the library
A name you give is yours. Here `print` is both, your value and the word.
    print = 5
    print print
It prints:
    5
If a name can only be meant as the word, Tell says so.
    random = 5
    print (random 1 1)
On line 2 Tell says: Here `random` is your own value, so the word `random` can't be used. Give your value another name.
## your word takes the place of one of the library
In this program the word is yours.
    teach rounded n
      give "mine"
    print (rounded 2.7)
It prints:
    mine
## the value a word gets leaves yours alone
Inside the word `n` is its own. The same goes for the name in an `each`.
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
The same goes for a value that begins in a `when`.
    when yes
      extra = 3
      print extra
    wait 1s
    print extra
On line 5 Tell says: There is no `extra` here. If it's text, it needs quotes: `print "extra"`
## the words of Tell itself can't be names
There are 25 of them, and they always mean the same.
    when = 3
On line 1 Tell says: `when` is one of Tell's own words. Pick another name.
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
# Values
## a text stands in quotes, and { } puts a value in it
What stands between { and } is worked out.
    score = 3
    print "score" "{score} and {score + 1}"
It prints:
    score 3 and 4
## maths goes as in school
Times and divided come before plus and minus. Brackets go first.
    print 2 + 3 * 4
    print (2 + 3) * 4
    print 2 ^ 3 10 / 4 7 - 9
It prints:
    14
    20
    8 2.5 -2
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
## a number is shown exactly, with 12 digits
Write `rounded` to make it shorter.
    print 10 / 4 10 / 3
    print (rounded (10 / 3) 2)
It prints:
    2.5 3.33333333333
    3.33
## numbers that are shown the same are the same
Ten times 0.1 is 1.
    n = 0
    repeat 10
      n += 0.1
    print n (n is 1)
It prints:
    1 yes
## a time has s or ms behind it, and % is a part of 1
A second is 1000ms, and 50% is half.
    print (2s is 2000ms) 200 * 50%
It prints:
    yes 100
# Mistakes
## with a mistake that can be seen, nothing begins
Tell looks at all of the program first, so not even the first line is done.
    print "a"
    prnt "b"
On line 2 Tell says: There is no word `prnt`. Did you mean `print`?
## in a test, the same is written is
`=` only gives a value.
    x = 5
    if x = 5
      print "five"
On line 2 Tell says: `=` gives a value. To compare, write `is`: `if x is 5`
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
