# What `library` brings

This page is made by `lua vocabulary.lua page library`, from what the app says about its words. To change it, change that.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

Where a word wants a text, a number will do too: it counts as its text.

## angle
The angle to a point, in degrees. The first number is how much further to the right it is, the second how much lower. It wants two numbers, and gives a number.

    angle 3 4

## append
Writes one more line at the end of a file. It wants the name of a file in quotes and then a value.

    append "notes.txt" "one more line"

## ask
Asks the person, and gives the answer: a number if it is one, else a text. It wants a value, and gives a text or a number. The next line waits until it is done.

    name = ask "What is your name?"

## biggest
The biggest number, text or time of a list. Of an empty list it is `nothing`. It wants a list, and gives a number, a text, a time or nothing. It is also possible in a sound.

    biggest bag

## bitand
The bits that are in both. It wants two whole numbers from 0 to 9007199254740992, and gives a number.

    bitand 6 3

## bitor
The bits that are in one of them or both. It wants two whole numbers from 0 to 9007199254740992, and gives a number.

    bitor 6 3

## bitxor
The bits that are in only one of them. It wants two whole numbers from 0 to 9007199254740992, and gives a number.

    bitxor 6 3

## bytes
The bytes of a text, or of a file that was read, as a list of numbers. It wants a text, and gives a list.

    bytes "abc"

## clock
The time and the date right now. `clock.passed` is how many seconds ago the program began. Say which part of it you want: `clock.day`, `clock.hour`, `clock.minute`, `clock.month`, `clock.passed`, `clock.second` and `clock.year` are numbers, `clock.weekday` is a text. That changes by itself, so a `when` can wait for it.

    print clock.hour

## code
The number that Unicode gives the first letter: code "a" is 97. It wants a text, and gives a number.

    code "a"

## cos
The cos of an angle in degrees. It wants a number, and gives a number. It is also possible in a sound.

    cos 45

## date
Today as a text, or the day so many days after today or after a date. You may give it a text and a whole number (without it: 0). Their order doesn't matter. It gives a text. The next time it may give another one.

    date
    date 7
    date "2026-12-24" 7

## days
How many days it is until a date, or from one date to another. It wants a text. You may add a text. It gives a number. The next time it may give another one.

    days "2026-12-24"

## delete
Deletes a file. It wants the name of a file in quotes.

    delete "notes.txt"

## deltatime
How long one step takes, in seconds: `y += 300 * deltatime` is 300 a second. It gives a number.

    x += 120 * deltatime

## dt
How long one step takes, in seconds: `y += 300 * deltatime` is 300 a second. It gives a number.

    x += 120 * dt

## fail
Says that something is wrong, in your own words. A `try` around it goes on with its `else`. It wants a value. The lines it stands in end there.

    fail "no such player"

## filled
Makes it so many letters long: a number gets zeros before it, a text gets spaces after it. filled 5 2 is "05". It wants a number or a text and then a whole number from 0 to 10000000, and gives a text.

    filled 5 2

## frombase
The number that a text in another base stands for: frombase "ff" 16 is 255. It wants a text and then a whole number from 2 to 36, and gives a number.

    frombase "ff" 16

## frombytes
Makes a text of a list of bytes. It wants a list of whole numbers from 0 to 255, and gives a text.

    frombytes bag

## inserted
The list with one more item, at the place you say. It wants a list, a whole number and then a value, and gives a list.

    bag = inserted bag 2 "key"

## joined
Makes one text of a list, with the second text between its items. It wants a list. You may add a text. It gives a text.

    joined bag " + "

## letter
The letter that has this number in Unicode: letter 97 is "a". It wants a whole number from 1 to 1114111, and gives a text.

    letter 97

## load
Gives what `save` kept. The second value is what you get as long as nothing was saved. It wants the name of a file in quotes. You may add a value. It gives a value. The next time it may give another one.

    score = load "score" 0

## log
How many times you multiply the second number by itself to get the first: log 8 2 is 3. It wants two numbers, and gives a number. It is also possible in a sound.

    log 8 2

## lower
The text in small letters. It wants a text, and gives a text.

    lower "HELLO"

## matches
A list of all pieces that look like the second text, which is a pattern as Lua has them: digits are "%d+", letters "%a+". It wants two texts, and gives a list.

    matches "a1 b22" "%d+"

## numbers
A list of all numbers from the first to the second, one by one. It wants two numbers, and gives a list.

    numbers 1 10

## piece
A piece of a text or a list, from one place to another: piece "hello" 2 4 is "ell". A place below 0 counts from the end. It wants a text or a list and then a whole number. You may add a whole number (without it: -1). It gives a text or a list.

    piece "hello" 2 4

## position
The place where something is in a text or a list, or `nothing` if it isn't in it: position "hello" "l" is 3. It wants a text or a list and then a value, and gives a number or nothing.

    position "hello" "l"
    position bag "key"

## positive
The number without its minus. It wants a number, and gives a number. It is also possible in a sound.

    positive -5

## print
Writes texts and values on a line. It wants as many values as you like.

    print "hello"

## random
A number by chance, or one item of a list. It wants a number or a list. You may add a number. It gives a value. The next time it may give another one. To pick one of several, put them in a list: `bag = 2, 5, 9`, then `random bag`

    random 1 6

## read
The text of a file, or `nothing` if there is no such file. It wants the name of a file in quotes, and gives a text or nothing. The next time it may give another one.

    notes = read "notes.txt"

## remainder
What is left over after dividing. It wants two numbers, and gives a number. It is also possible in a sound.

    remainder 7 3

## removed
The list without the item at the place you say. It wants a list and then a whole number, and gives a list.

    bag = removed bag 2

## rename
Gives a file another name. It wants two names of files.

    rename "notes.txt" "old notes.txt"

## repeated
The text so many times, one after another. It wants a text and then a whole number from 0 up, and gives a text.

    repeated "ab" 3

## replaced
The first text, with the third one in every place where the second one was. It wants three texts, and gives a text.

    replaced "one cat" "cat" "dog"

## reversed
The list the other way round, the last one first. It wants a list, and gives a list.

    reversed bag

## root
The number that gives this one when you multiply it by itself: root 9 is 3. It wants a number, and gives a number. It is also possible in a sound.

    root 9

## rounded
Rounds a number to the nearest whole one, or to so many digits behind the dot. `down` and `up` say which way. It wants a number. You may add a whole number from 0 to 9 (without it: 0) and `down` or `up`. Their order doesn't matter. It gives a number. It is also possible in a sound.

    rounded 2.718 2
    rounded 2.7 down

## run
Does a taught word by its name, so that name can stand in a value. It wants the name of a word in quotes. You may add as many values as you like. The next line waits until it is done.

    run "jump"
    x = run "double" 5

## save
Keeps a value in a file, for `load`. It wants the name of a file in quotes and then a value.

    save "score" score

## shifted
Moves the bits of a number to the left, or with a number below 0 to the right: shifted 1 4 is 16. It wants a whole number from 0 to 9007199254740992 and then a whole number, and gives a number.

    shifted 1 4

## shuffled
The same list in an order by chance, like cards. It wants a list, and gives a list.

    shuffled bag

## sin
The sin of an angle in degrees. It wants a number, and gives a number. It is also possible in a sound.

    sin 45

## smallest
The smallest number, text or time of a list. Of an empty list it is `nothing`. It wants a list, and gives a number, a text, a time or nothing. It is also possible in a sound.

    smallest bag

## sorted
The list in order: numbers from small to big, texts by the alphabet. A text or a number behind it says which part of each item to go by. It wants a list. You may add a text or a number. It gives a list.

    sorted bag
    sorted people "age"

## split
Cuts a text into a list, wherever the second text stands in it. It wants two texts, and gives a list.

    split "a,b,c" ","

## sum
All numbers of a list added up. It wants a list of numbers, and gives a number.

    sum bag

## tan
The tan of an angle in degrees. It wants a number, and gives a number.

    tan 45

## tobase
The number written in another base: tobase 255 16 is "ff". It wants a whole number from 0 to 9007199254740992 and then a whole number from 2 to 36, and gives a text.

    tobase 255 16

## trimmed
The text without the spaces before and after it. It wants a text, and gives a text.

    trimmed " hello "

## upper
The text in big letters. It wants a text, and gives a text.

    upper "hello"

## write
Writes a text into a file. What was in it before is gone. It wants the name of a file in quotes and then a value.

    write "notes.txt" "hello"
