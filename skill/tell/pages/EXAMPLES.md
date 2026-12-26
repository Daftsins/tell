# Every word, with an example

These words are in every Tell program. Copy any example into your program and save: it does what stands below it.

# Say and ask

The words here are `print` and `ask`.

## print writes a line

`print` takes texts, numbers and other values, with a space between them.

    print "two and two is" 2 + 2

It prints:

    two and two is 4

## ask waits for an answer

`ask` gives back what was typed. Digits are a number, so you can count with them.

    name = ask "Your name?"
    age = ask "How old are you?"
    print "{name} will be {age + 1}"

When it asks, type `Ann`, then `11`.

It prints:

    Ann will be 12

# Lists

The words here are `sorted`, `reversed`, `shuffled`, `piece`, `position`, `inserted`, `removed`, `sum`, `smallest`, `biggest`, `random` and `numbers`.

## sorted puts a list in order

`sorted` gives a new list, from small to big or by the alphabet. The old list stays as it was.

    bag = 3, 1, 10, 2
    print (sorted bag)
    print bag
    print (sorted ("pear", "Fig", "apple"))

It prints:

    1, 2, 3, 10
    3, 1, 10, 2
    apple, Fig, pear

Things that keep values by a name are put in order by one of them.

    ann = nothing
    ann."name" = "Ann"
    ann."age" = 30
    tom = nothing
    tom."name" = "Tom"
    tom."age" = 9
    people = ann, tom
    each (sorted people "age") p
      print p."name" p."age"

It prints:

    Tom 9
    Ann 30

## reversed turns a list round

With `reversed` the last one comes first.

    print (reversed (1, 2, 3))
    print (reversed (sorted (3, 1, 2)))

It prints:

    3, 2, 1
    3, 2, 1

## shuffled mixes a list

`shuffled` gives the same items in an order that nobody knows. Here they are sorted again, so you can see that all are there.

    cards = shuffled (numbers 1 5)
    print cards.count
    print (sorted cards)

It prints:

    5
    1, 2, 3, 4, 5

## piece takes some items out of the middle

`piece` goes from one place to another. With one place it goes on to the end, and `-2` is the second from the end.

    bag = "a", "b", "c", "d", "e"
    print (piece bag 2 4)
    print (piece bag 4)
    print (piece bag -2)

It prints:

    b, c, d
    d, e
    d, e

## position says where an item stands

`position` is `nothing` if it isn't there.

    bag = "map", "key"
    print (position bag "key")
    print (position bag "rope")

It prints:

    2
    nothing

## inserted and removed give a list with one more or one less

`inserted` puts an item at a place, and the others move on. `removed` leaves out the one at that place.

    bag = "map", "rope"
    bag = inserted bag 2 "key"
    print bag
    bag = removed bag 1
    print bag

It prints:

    map, key, rope
    key, rope

## sum adds up a list

`sum` is for numbers.

    prices = 2, 5, 3
    print (sum prices)
    print (sum prices) / prices.count

It prints:

    10
    3.33333333333

## smallest and biggest pick one

`smallest` and `biggest` also work for texts, by the alphabet.

    bag = 4, 9, 2
    print (smallest bag) (biggest bag)
    print (smallest ("pear", "fig"))

It prints:

    2 9
    fig

## random picks any item

With a list `random` gives one of its items.

    bag = "red", "green"
    one = random bag
    print (bag has one)

It prints:

    yes

## numbers is a list to count with

`numbers` goes from the first to the last, and `each` takes them one by one.

    print (numbers 3 6)
    each (numbers 1 3) n
      print n * n

It prints:

    3, 4, 5, 6
    1
    4
    9

# Values by a name

Begin with `nothing`. Then a name in quotes finds its value.

## a name in quotes keeps a value

A name that stands in a value goes in brackets. `names` are all the names.

    price = nothing
    price."apple" = 5
    price."fig" = 2
    fruit = "fig"
    print price."apple" price.(fruit)
    print price.names

It prints:

    5 2
    apple, fig

## has finds a name and -= takes it out

`has` looks at the names here, not at the values.

    price = nothing
    price."apple" = 5
    price."fig" = 2
    price -= "fig"
    print (price has "apple")
    print (price has "fig")
    print (price has 5)

It prints:

    yes
    no
    no

## += 1 counts by a name

A name that isn't there yet begins at 0.

    count = nothing
    each ("fig", "pear", "fig") fruit
      count.(fruit) += 1
    print count."fig" count."pear"

It prints:

    2 1

# Texts

The words here are `upper`, `lower`, `trimmed`, `replaced`, `piece`, `position`, `repeated`, `filled`, `split`, `joined`, `matches`, `code` and `letter`.

## upper and lower change the size of the letters

`upper` makes all of them big, `lower` makes them small.

    print (upper "Hello") (lower "Hello")

It prints:

    HELLO hello

## trimmed takes off the spaces around a text

`trimmed` leaves the ones in the middle.

    name = trimmed "  Ann Lee  "
    print "[{name}]"

It prints:

    [Ann Lee]

## replaced puts one text in the place of another

`replaced` does it everywhere in the text.

    print (replaced "banana" "a" "o")

It prints:

    bonono

## piece and position work on a text too

`piece` goes from one letter to another. `position` says where a text begins in another.

    print (piece "hello" 2 4)
    print (position "hello" "l")
    print (position "hello" "x")

It prints:

    ell
    3
    nothing

## repeated writes a text many times

`repeated` puts them one after the other.

    print (repeated "ab" 3)
    print (repeated "-" 10)

It prints:

    ababab
    ----------

## filled makes all as long as each other

`filled` puts zeros before a number, and spaces after a text.

    print (filled 5 2) (filled 12 2)
    a = filled "fig" 6
    print "{a}2"
    b = filled "apple" 6
    print "{b}5"

It prints:

    05 12
    fig   2
    apple 5

## a time like 2:05

`remainder` gives the seconds that are left over, and `filled` puts the 0 in front.

    seconds = 125
    rest = remainder seconds 60
    minutes = (seconds - rest) / 60
    print "{minutes}:{filled rest 2}"

It prints:

    2:05

## a price with two digits, like 4.50

Count in cents. `rounded` and `remainder` make the two parts.

    price = 4.5
    cents = rounded (price * 100)
    whole = rounded (cents / 100) down
    rest = remainder cents 100
    print "{whole}.{filled rest 2}"

It prints:

    4.50

## split makes a list of a text

`split` cuts it at each text that you name.

    bag = split "fig,pear,plum" ","
    print bag.count bag.2

It prints:

    3 pear

## joined makes a text of a list

`joined` puts the second text between the items. Without one there is nothing between them.

    bag = "a", "b", "c"
    print (joined bag " and ")
    print (joined bag)

It prints:

    a and b and c
    abc

## matches finds all that look like a pattern

`matches` gives a list. The pattern `%d+` is some digits, and `%a+` is some letters.

    print (matches "a1 bc22" "%d+")
    print (matches "a1 bc22" "%a+")

It prints:

    1, 22
    a, bc

## code and letter turn a letter into a number and back

Each letter has a number. `code` gives it, and `letter` goes the other way.

    print (code "a") (letter 98)
    n = code "a"
    print (letter (n + 2))

It prints:

    97 b
    c

# Numbers

The words here are `random`, `rounded`, `remainder`, `positive`, `root`, `log`, `sin`, `cos`, `tan`, `angle`, `tobase`, `frombase`, `bitand`, `bitor`, `bitxor`, `shifted`, `bytes` and `frombytes`.

## random is like a die

`random` gives a whole number from the first to the last, and both can come.

    n = random 1 6
    print (n >= 1 and n <= 6)
    seen = nothing
    repeat 200
      n = random 1 2
      if not (seen has n)
        seen += n
    print (sorted seen)

It prints:

    yes
    1, 2

## rounded makes a number whole

`rounded` goes to the nearest one, or `down` or `up` if you say so. With a number behind it, it keeps that many digits.

    print (rounded 2.7) (rounded 2.2)
    print (rounded 2.7 down)
    print (rounded 2.2 up)
    print (rounded 2.718 2)

It prints:

    3 2
    2
    3
    2.72

## remainder is what is left over

`remainder` is 0 if it can be divided without a rest.

    print (remainder 7 3) (remainder 6 3)

It prints:

    1 0

## positive takes the minus away

`positive` leaves other numbers as they are.

    print (positive -5) (positive 5)

It prints:

    5 5

## root and log undo a power

`3 ^ 2` is 9, so `root 9` is 3. `2 ^ 3` is 8, so `log 8 2` is 3.

    print (root 9) (log 8 2)
    print 3 ^ 2 2 ^ 3

It prints:

    3 3
    9 8

## sin, cos and tan count in degrees

A whole turn is 360. `sin` is how high a point on a circle is, `cos` how far to the side, and `tan` is the one divided by the other.

    print (sin 90) (cos 90) (sin 30)
    print (rounded (tan 45) 5)

It prints:

    1 0 0.5
    1

## angle is the way to a point

`angle` takes how far it is to the right and how far down. To the right is 0, and straight down is 90.

    print (angle 5 0) (angle 0 5)
    print (rounded (angle 4 4))

It prints:

    0 90
    45

## tobase and frombase write numbers another way

`tobase` with 2 writes only 0 and 1, and with 16 as colors are written. `frombase` reads that again.

    print (tobase 5 2) (tobase 255 16)
    print (frombase "101" 2)
    print (frombase "ff" 16)

It prints:

    101 ff
    5
    255

## bitand, bitor, bitxor and shifted work bit by bit

In 0 and 1, 6 is 110 and 3 is 011. `bitand` keeps what both have, `bitor` what one has, `bitxor` what only one has. `shifted` moves it to the left.

    print (bitand 6 3)
    print (bitor 6 3)
    print (bitxor 6 3)
    print (shifted 1 4) (tobase 16 2)

It prints:

    2
    7
    5
    16 10000

## bytes and frombytes are for files that aren't text

`bytes` gives the numbers a text is made of in a file, from 0 to 255. `frombytes` makes a text of them again.

    print (bytes "abc")
    print (frombytes (104, 105))

It prints:

    97, 98, 99
    hi

# Time

The words here are `date`, `days`, `clock`, `deltatime` and `dt`.

## date is today, or a day before or after another

`date` alone is today, and `date 7` is a week later. With a day in front it counts from that one.

    print (date "2026-12-24" 7)
    print (date "2026-03-01" -1)
    print (days date) (days (date 7))

It prints:

    2026-12-31
    2026-02-28
    0 7

## days counts from one day to another

`days` with one date counts from today. With two it counts from the first to the second.

    print (days "2026-12-01" "2026-12-24")
    print (days (date 30))

It prints:

    23
    30

## clock is the time now

The parts are `clock.hour`, `clock.minute`, `clock.second`, `clock.day`, `clock.month`, `clock.year` and `clock.weekday`.

    print (clock.hour < 24)
    print (clock.minute < 60)
    print (clock.second <= 60)
    print (clock.day <= 31)
    print (clock.month <= 12)
    print (clock.year > 2000)
    print (clock.weekday.count > 5)

It prints:

    yes
    yes
    yes
    yes
    yes
    yes
    yes

## clock.passed is how long the program has run

`clock.passed` counts the seconds of waiting and answering. A long calculation isn't counted in full.

    start = clock.passed
    wait 1500ms
    print (rounded (clock.passed - start) 1)

It prints:

    1.5

## deltatime is how long one step takes

A program goes on in steps, 60 in each second. `deltatime` is the time of one, and `dt` is the same.

    print (rounded (1 / deltatime))
    print (deltatime is dt)

It prints:

    60
    yes

# Files

The words here are `save`, `load`, `write`, `read`, `append`, `rename` and `delete`. The files are in the folder of the program and stay there, so what stands below is what happens the first time.

## save keeps a value and load gives it back

`save` keeps it under a name, also when the program ends. `load` finds it, and before the first time it is `nothing`.

    print (load "score")
    save "score" 12
    print (load "score") + 1

It prints:

    nothing
    13

What stands behind the name is what you get the first time.

    visits = load "visits" 0
    visits += 1
    save "visits" visits
    print visits

It prints:

    1

A list can be kept too.

    save "bag" ("key", "map")
    bag = load "bag"
    print bag.count bag.last

It prints:

    2 map

## write makes a text file and read gives its text

`write` begins the file anew each time. `read` is `nothing` if there is no such file.

    print (read "notes.txt")
    write "notes.txt" "one"
    write "notes.txt" "two"
    print (read "notes.txt")

It prints:

    nothing
    two

## append adds a line to a file

`append` puts it at the end, and `lines` are the lines of the text.

    append "list.txt" "milk"
    append "list.txt" "bread"
    notes = read "list.txt"
    print notes.lines.count notes.lines.2

It prints:

    2 bread

## rename and delete change the files themselves

`rename` gives a file another name, and `delete` takes it away.

    write "a.txt" "hello"
    rename "a.txt" "b.txt"
    print (read "a.txt") (read "b.txt")
    delete "b.txt"
    print (read "b.txt")

It prints:

    nothing hello
    nothing

# When something goes wrong

The word here is `fail`. It goes well with `try`.

## fail makes something go wrong

What you say after `fail` is what `it` says under the `else` of a `try`.

    teach half n
      if n < 0
        fail "no minus please"
      give n / 2
    try
      print (half 8)
      print (half -8)
    else
      print "it said: {it}"

It prints:

    4
    it said: no minus please

Without a `try` it is told, and the lines end there.

    print "a"
    fail "no such player"
    print "b"

It prints:

    a

On line 2 Tell says: No such player

# Words by their name

The word here is `run`.

## run does a word by its name

With `run` the name of a word can come from a list.

    teach hop
      print "hop"
    teach sing
      print "la la"
    each ("hop", "sing", "hop") what
      run what

It prints:

    hop
    la la
    hop

What stands behind the name goes to the word, and `run` gives back what the word gives.

    teach double n
      give n * 2
    x = run "double" 5
    print x

It prints:

    10
