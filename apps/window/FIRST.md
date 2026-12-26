# The first 10 minutes

Nine small steps to a game of your own. Type each one yourself: that is how it stays in your head.

## 1 · Do something

Type this line and save with cmd-S. Saving also runs the program, and if it runs already, it goes on with what you changed. `say` is a word that does something, and what it says stands in quotes.

    say "hello"

What should happen: `hello` stands at the bottom of the screen and goes away after 2 seconds. That was a program.

## 2 · Make a thing

Take the first line away and type these three. A name at the left edge with lines under it is a thing. The lines under it begin with two spaces: that is how they belong to the cat. `color` is a name that every thing here has, and `orange` is the value it gets. The names of colors need no quotes.

    cat
      color = orange
      say "meow"

What should happen: an orange square stands in the middle and says `meow`.

## 3 · Make a mistake

Take the `e` off `orange` and save. Everybody makes mistakes, and this one is on purpose.

    cat
      color = orang
      say "meow"

What should happen: a message stands under line 2 and asks if you meant `orange`. Nothing is broken: the cat you had goes on. Put the `e` back and save, and the message is gone.

## 4 · As long as

`while` does its lines over and over, as long as something is so. Here that is `key right`: the right arrow key is down. `move right 5` moves the cat a little, and `left` works the same way.

    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5

What should happen: hold the right or the left arrow key. The cat walks, and stops when you let go.

## 5 · At the moment

`when` does its lines once, at the moment something becomes so; `while` goes on as long as it is so. `key space` is the long key at the bottom, and `jump` is a word like `say`.

    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5
      when key space
        jump

What should happen: press space. The cat jumps once, also if you keep the key down.

## 6 · Remember

`score = 0` remembers a number under the name `score`, and `score += 1` adds one to it. Now there is a second thing, a `yellow` coin. `show` keeps a text on the screen up to date, and `{score}` in a text is the value itself. `x` is how far to the right a thing is, from 0 to 800. `touches cat` is so when the coin meets the cat, and `random 50 750` is a number between those two.

    score = 0
    show "score {score}"
    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5
      when key space
        jump
    coin
      color = yellow
      x = 600
      when touches cat
        score += 1
        x = random 50 750

What should happen: walk to the yellow coin. The score goes up by one and the coin is somewhere else.

## 7 · Again

`every 3s` does its lines again and again, every 3 seconds. `shape = circle` makes the coin round.

    score = 0
    show "score {score}"
    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5
      when key space
        jump
    coin
      color = yellow
      shape = circle
      x = 600
      when touches cat
        score += 1
        x = random 50 750
      every 3s
        x = random 50 750

What should happen: the coin is round, and every 3 seconds it goes to another place by itself. Your score is still there: a save lets everything go on that you didn't change.

## 8 · Teach a word

The same line stood there twice. `teach hop` makes a word of your own, and `hop` in both places does what stands under it. Now it needs changing in one place only, so `say "here!"` is there just once.

    score = 0
    show "score {score}"
    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5
      when key space
        jump
    coin
      color = yellow
      shape = circle
      x = 600
      teach hop
        x = random 50 750
        say "here!"
      when touches cat
        score += 1
        hop
      every 3s
        hop

What should happen: the coin says `here!` each time it goes to another place: when the cat meets it, and every 3 seconds.

## 9 · An end

`is` asks if two values are the same. This `when` stands at the left edge, so it belongs to the whole program.

    score = 0
    show "score {score}"
    when score is 5
      say "You win!"
    cat
      color = orange
      say "meow"
      while key right
        move right 5
      while key left
        move left 5
      when key space
        jump
    coin
      color = yellow
      shape = circle
      x = 600
      teach hop
        x = random 50 750
        say "here!"
      when touches cat
        score += 1
        hop
      every 3s
        hop

What should happen: press cmd-R. That runs your program from the beginning, with a score of 0. At 5 points `You win!` stands at the bottom of the screen. You made a game, and it is yours.

Three things to try: another number after `right`, another color for the coin, and a `-` in front of `every 3s`, which turns it off with the line under it.

Those were the five ideas of Tell: do, remember, react, again, teach. They are what you can do, and all of it is on the card. How Tell does it, rule by rule, is under rules, and everything the window can do is under words. All three are at the top of this window.
