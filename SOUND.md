# Sounds

Tell can work a sound out sample by sample: an echo, a filter, a tremble. You tune it while it plays, and `tell sound` makes C++ of it for a plugin. Then no Tell is in it any more. A whole plugin that you tune in your DAW: `plugin/README.md` in Tell's folder.

This page says all that a sound may have, one rule at a time, and what to write instead of what it can't have. Copy an example into the window of `sound` to hear it. The numbers below it are samples, 48,000 of them in a second.

# The sound itself

## the lines under every sample are done anew for each one

A second of sound is many thousands of numbers, the samples. `every sample` does its lines once for each of them. `sound` is the one that comes in, and what you give to `sound` goes out.

    every sample
      sound *= 0.5

Goes in: 1, 0.5, -1

Comes out: 0.5, 0.25, -0.5

What you don't change goes out as it came in. So a minus in front of `every sample` turns all of it off.

    - every sample
      sound *= 0.5

Goes in: 1, 0.5, -1

Comes out: 1, 0.5, -1

## a value at the left edge is kept

Give a name its first value at the left edge. Under `every sample` it still has what the sample before gave it.

    count = 0
    every sample
      count += 1
      sound = count

Goes in: 0, 0, 0

Comes out: 1, 2, 3

A name that begins under `every sample` begins anew for each one.

    every sample
      double = sound * 2
      sound = double + 1

Goes in: 1, 2

Comes out: 3, 5

Only first values can stand at the left edge, with `teach` and `use`.

    if 2 > 1
      x = 5
    every sample
      sound = 0

On line 1 Tell says: This line can't stand at the left edge of a sound. Only first values, like `x = 0`, and `teach` and `use` can. Put it under `every sample`.

What is only there while it plays can't be in a first value.

    first = sound
    every sample
      sound = first

On line 1 Tell says: `sound` is only there while the sound plays, so it can't be in a first value. Put this line under `every sample`.

## each side goes through the lines by itself

With `sound` the left and the right side are apart, and each has values of its own.

    total = 0
    every sample
      total += sound
      sound = total

Goes in left: 1, 1, 1

Goes in right: 5, 0, 0

Comes out left: 1, 2, 3

Comes out right: 5, 5, 5

## left and right are both sides at once

Write `left` and `right` in place of `sound`, and the lines are done once for both. Here they change places.

    every sample
      old = left
      left = right
      right = old

Goes in left: 1, 2

Goes in right: 3, 4

Comes out left: 3, 4

Comes out right: 1, 2

A sound has the one or the other.

    every sample
      sound *= 2
      left = 0

On line 3 Tell says: This sound has `sound` on line 2 and `left` here. Write `sound` for both sides alike, or `left` and `right` everywhere.

## a sound has one every sample

Put all lines under the same one.

    every sample
      sound *= 2
    every sample
      sound += 1

On line 3 Tell says: There is an `every sample` already, on line 1. A sound has only one, so put these lines under that one.

There is no other `every`. A time that has gone by is counted.

    every 2s
      x = 1
    every sample
      sound = 0

On line 1 Tell says: `every 2s` isn't possible in a sound: only `every sample` is. To know how much time went by, count it: `passed += sample`

## without every sample it is no sound

Then its words mean nothing.

    amount = knob 0.5 0 1

On line 1 Tell says: `knob` is only for a sound, and this program is none: it has no line `every sample` with lines under it.

# What you turn

## knob is a value to turn while it plays

Behind `knob` stand three values: where it begins, the least and the most. It can be a number, a part of a hundred or a time.

    amount = knob 50% 0% 200%
    every sample
      sound *= amount

Goes in: 1, 0.5

Comes out: 0.5, 0.25

## a knob gets there in 20ms

In a straight line, so it doesn't click. That is 960 samples, and here are the first of them. The first step is at the sample where it was turned.

    amount = knob 0 0 960
    every sample
      sound = amount

Goes in: 0, 0, 0, 0

Turned: `amount` to 960 at sample 2

Comes out: 0, 1, 2, 3

## a knob that is yes or no jumps

It is `yes` or `no`, and needs no least and no most.

    on = knob yes
    quiet = no
    every sample
      if on is quiet
        sound = 0

Goes in: 5, 5, 5

Turned: `on` to no at sample 2

Comes out: 5, 0, 0

## only a hand turns a knob

Lines can't. Give what they work out another name.

    amount = knob 0.5 0 1
    every sample
      amount = 1

On line 3 Tell says: `amount` is a knob, and only a hand turns it. For a value that these lines change, take another name: `now = amount`

## a knob stands at the left edge, with typed values

Straight behind the `=`, and with nothing else.

    every sample
      amount = knob 0.5 0 1

On line 2 Tell says: `knob` stands at the left edge and gives a name its first value, like: `amount = knob 0.5 0 1`

    amount = knob 0.5
    every sample
      sound *= amount

On line 1 Tell says: `knob` needs its first value, the least and the most, all typed and of one kind, like: `amount = knob 0.5 0 1`

    amount = knob 5 0 1
    every sample
      sound *= amount

On line 1 Tell says: This begins with 5, and that isn't between 0 and 1. First comes where it begins, then the least, then the most, like: `amount = knob 0.5 0 1`

# What was a while ago

## memory keeps what was put in, and ago looks back

`memory` says how long it keeps it. Put something in with `+=`. `ago` gives what was put in that long before now. Here that is two samples.

    tape = memory 1s
    every sample
      tape += sound
      sound = ago tape (sample * 2)

Goes in: 1, 2, 3, 4

Comes out: 0, 0, 1, 2

## an echo puts a part of itself in again

Look back first, and then put in.

    tape = memory 1s
    every sample
      old = ago tape (sample * 2)
      tape += sound + old * 50%
      sound += old

Goes in: 1, 0, 0, 0, 0, 0, 0

Comes out: 1, 0, 1, 0, 0.5, 0, 0.25

## between two samples ago goes in a straight line

One and a half samples ago is the middle of two.

    tape = memory 1s
    every sample
      tape += sound
      sound = ago tape (sample * 1.5)

Goes in: 4, 8, 0, 0

Comes out: 0, 2, 6, 4

## longer ago than it keeps is the oldest

The memory here is three samples long.

    tape = memory 0.0625ms
    every sample
      tape += sound
      sound = ago tape 1s

Goes in: 1, 2, 3, 4, 5

Comes out: 0, 0, 0, 1, 2

## less than a sample ago is the last one there

Before the line with `+=` that is the one of the sample before, and after it the one of now.

    tape = memory 1s
    every sample
      before = ago tape 0s
      tape += sound
      sound = before * 10 + ago tape 0s

Goes in: 1, 2, 3

Comes out: 1, 12, 23

## a memory gets one value for each sample

Its line with `+=` stands once, straight under `every sample`.

    tape = memory 1s
    every sample
      if sound > 0
        tape += sound

On line 4 Tell says: `tape += ...` stands once in a sound, straight under `every sample`, or it would miss a sample or get two. Work the value out first, and put it in there.

    tape = memory 1s
    every sample
      tape = sound

On line 3 Tell says: `tape` is a memory, and it takes only `+=`, like: `tape += sound`

A memory that gets nothing has nothing.

    tape = memory 1s
    every sample
      sound = ago tape 1s

Goes in: 1, 2, 3

Comes out: 0, 0, 0

On line 1 Tell remarks: Nothing is ever put into `tape`. Write a line under `every sample`, like: `tape += sound`

## a memory is at most 10s long

Write how long right behind it.

    tape = memory 1000s
    every sample
      tape += sound

On line 1 Tell says: `memory` needs a time typed right behind it, more than 0 and at most 10s, like: `tape = memory 1s`

## a memory is read with ago

Its name alone is no number.

    tape = memory 1s
    every sample
      tape += sound
      sound = tape

On line 4 Tell says: `tape` is a memory. What was in it a while ago is `ago`, like: `ago tape 300ms`

# Lines

## if, else, and, or and not

`if` and `else`, `and`, `or` and `not` are what they are in all of Tell, and `is` compares. Here `if` looks anew for each sample.

    every sample
      if sound > 1 and not (sound > 2)
        sound = 10
      else if sound < 0 or sound is 0
        sound = 20
      else
        sound = 30

Goes in: 1.5, 0, 3

Comes out: 10, 20, 30

## repeat does its lines as often as you say

Behind `repeat` stands a typed number. `stop` leaves it sooner.

    every sample
      x = 0
      repeat 10
        if x >= sound
          stop
        x += 1
      sound = x

Goes in: 3, 0, 50

Comes out: 3, 0, 10

A sound has to be ready in time, so nobody may have to guess how often.

    rounds = 3
    every sample
      repeat rounds
        sound *= 2

On line 3 Tell says: In a sound `repeat` needs a number typed right behind it, like `repeat 4`, so it is always done in time. To end it sooner, write `stop` under an `if`.

    every sample
      repeat while sound > 1
        sound /= 2

On line 2 Tell says: `repeat while` isn't possible in a sound: nobody knows how long it takes. Write how often at most, like `repeat 4`, and leave it with `stop`.

## teach makes a word of your own

`teach` says what the word does. It gives a value back with `give`, or only does its lines. A memory can go into it too.

    tape = memory 1s
    teach blend a b
      give (a + b) / 2
    teach before what
      give ago what sample
    every sample
      tape += sound
      sound = blend sound (before tape)

Goes in: 4, 8, 0

Comes out: 2, 6, 4

A word can't do itself.

    teach down n
      if n > 1
        down (n - 1)
    every sample
      down 3

On line 3 Tell says: `down` does itself, and in a sound no word can. To do lines several times: `repeat 4`

Each way through it has to end with a `give`, and always of the same kind.

    teach loud n
      if n > 1
        give 1
    every sample
      sound = loud sound

On line 5 Tell says: `loud` may end without a `give`, and then it has no value. End it with a line like `give 0`.

    teach loud n
      if n > 1
        give yes
      give 0
    every sample
      sound = loud sound

On line 4 Tell says: `loud` gives a yes or no on line 3 and a number here. In a sound a word always gives the same kind.

## use brings words from another program

`use` names a file beside this one.

Save this as `tools` first:

    teach half n
      give n / 2

    use "tools"
    every sample
      sound = half sound

Goes in: 1, 3

Comes out: 0.5, 1.5

## nothing waits

A line that waits would hold up the sound.

    every sample
      wait 1s

On line 2 Tell says: `wait` isn't possible in a sound. Its lines are done anew for each sample, so none of them can wait. For what was a while ago, write `ago`, like: `old = ago tape 300ms`

## when and while are if here

The lines are done for each sample anyway.

    every sample
      sound *= 2
    when 2 > 1
      x = 1

On line 3 Tell says: `when` isn't possible in a sound. Its lines are done anew for each sample, so write `if` under `every sample`.

    every sample
      while sound > 1
        sound = 0

On line 2 Tell says: `while` isn't possible in a sound. Its lines are done anew for each sample, so write `if` under `every sample`.

## there is no each and no try

There are no lists to go through, and nothing stops that could be tried.

    every sample
      each (1, 2)
        sound += it

On line 2 Tell says: `each` isn't possible in a sound: there are no lists in it. To do lines several times: `repeat 4`

    every sample
      try
        sound = 1 / 0
      else
        sound = 0

On line 2 Tell says: `try` isn't possible in a sound: nothing stops in it, and what can't be worked out is 0. Leave out `try` and its `else`.

## there are no things

So nobody can be told something either.

    box
      size = 1
    every sample
      sound = 0

On line 1 Tell says: `box` is a thing, and there are none in a sound. Its first values go to the left edge, and its other lines under `every sample`.

    teach hush
      sound = 0
    every sample
      tell everyone hush

On line 4 Tell says: `tell` isn't possible in a sound: there are no things in it. Teach a word at the left edge, and write its name on a line.

    teach hush
      x = me
    every sample
      hush

On line 2 Tell says: `me` isn't possible in a sound: there are no things in it. Write only the name, without `me`.

## sums that are only done when something new comes in

Some sums cost a lot, and what they are made of changes only now and then, like a knob. Keep the last reading at the left edge, and put the sums under an `if` that asks whether this one is another. Lines under an `if` that isn't so take no time.

    strength = knob 9 0 100
    last = -1
    times = 0
    every sample
      if strength is not last
        last = strength
        times = root strength
      sound *= times

Goes in: 1, 2, 3

Turned: `strength` to 9 at sample 2

Comes out: 3, 6, 9

Begin with a reading that never comes, so the sums are done for the first sample. Here one counts how often they are done.

    last = -1
    done = 0
    every sample
      if sound is not last
        last = sound
        done += 1
      sound = done

Goes in: 5, 5, 5, 7, 7, 5

Comes out: 1, 1, 1, 2, 2, 3

# Values

## there are numbers, times, and yes and no

A time divided by a time is a number. `sample` is the time from one sample to the next, so `passed` is how long the sound plays.

    passed = 0s
    every sample
      passed += sample
      sound = passed / 1ms * 48

Goes in: 0, 0, 0

Comes out: 1, 2, 3

Behind a time stands `s` or `ms`. A unit that some app has, like `2laps`, isn't possible.

## sums go as everywhere in Tell

What is the same has a difference of 0: ten times 0.1 taken from 1 leaves nothing.

    every sample
      x = 1
      repeat 10
        x -= 0.1
      if x is 0
        sound = 2 + 3 * 2 ^ 2

Goes in: 0

Comes out: 14

A time and a number don't go together.

    every sample
      x = 1s + 2

On line 2 Tell says: Can't do a time + a number. Give both a unit, like 2s.

    every sample
      if sound < 2s
        sound = 0

On line 2 Tell says: Can't compare a number with a time. Both have to be of one kind.

## a test is a yes or a no

A number alone is none.

    every sample
      x = sound * 2
      if x
        sound = 0

On line 3 Tell says: A test is a yes or no, and this is a number. Compare it with something, like: is, >, <

## a name keeps its kind

A number stays a number.

    on = 1
    every sample
      on = yes

On line 3 Tell says: `on` was a number before, on line 1, and here it gets a yes or no. In a sound a name keeps its kind, so take another name for this.

## a side is always a number

Divide a time by a time, and it is a number: `gap / 1s`.

    gap = knob 300ms 1ms 1s
    every sample
      sound *= gap

On line 3 Tell says: `sound` is always a number, and here it gets a time.

## a name needs a value before it is used

On each way to that line.

    every sample
      if sound > 1
        x = 1
      sound = x

On line 4 Tell says: `x` may have no value yet when this line is done. Give it one first, at the left edge or right under `every sample`: `x = 0`

There is no `nothing` here.

    last = nothing
    every sample
      last = sound

On line 1 Tell says: `nothing` isn't possible in a sound: there each name always has a value. Begin with 0, like `x = 0`.

## there are no texts and no lists

So a value has no parts either.

    every sample
      x = "loud"

On line 2 Tell says: A text isn't possible in a sound: there are only numbers, times, and yes or no. For a note write `--` in front of it.

    bag = 1, 2
    every sample
      sound = 0

On line 1 Tell says: A list isn't possible in a sound: there are only numbers, times, and yes or no. To keep what comes in, write `memory`, like: `tape = memory 1s`

    every sample
      if sound has 1
        sound = 0

On line 2 Tell says: `has` isn't possible in a sound: there are no lists in it. Compare with each one: `x is 1 or x is 2`

    every sample
      sound = sound.count

On line 2 Tell says: `.count` isn't possible in a sound: a number, a time, and a yes or no have no parts. Give it a name of its own, like `x = 0`.

# Words

## follow lets through what is low

Go only a part of the way to `sound` in each sample, and what is above so many Hz gets quieter. `follow` says which part. With a small number the sound gets dull.

    last = 0
    every sample
      last += (sound - last) * (follow 1000)
      sound = last

Goes in: 1, 1, 1

Comes out: 0.122694231, 0.230334588, 0.324768093

## soft rounds off what is loud

`soft` is the hyperbolic tangent: small numbers stay nearly as they are, and none gets beyond 1.

    every sample
      sound = soft sound

Goes in: 0, 0.1, 1, 100, -100

Comes out: 0, 0.0996679946, 0.761594156, 1, -1

## noise is a number by chance

`noise` goes from -1 to 1, another one each time. The sound begins with the same one each time, and each side has its own.

    every sample
      sound = noise

Goes in: 0, 0, 0

Comes out left: 0.161647869, 0.815732327, 0.0132233189

Comes out right: -0.852955485, 0.377168743, -0.924942285

## sin and cos take an angle in degrees

`sin` and `cos` are 0 and 1 at the angle 0. A wave is a `sin` whose angle goes on a little with each sample.

    every sample
      sound = (sin sound) * 10 + cos sound

Goes in: 0, 90, 180, 270

Comes out: 1, 10, -1, -10

## root, positive and log

`root` of 9 is 3, `positive` leaves out the minus, and `log 8 2` says how many times 2 makes 8.

    every sample
      x = root (positive sound)
      sound = x + log 8 2

Goes in: 9, -16

Comes out: 6, 7

A word wants what it wants everywhere.

    every sample
      sound = root 2s

On line 2 Tell says: `root` needs a number here, and this is a time. For example: `root 9`

## remainder and rounded

`remainder` is what is left over, and `rounded` gives the nearest whole number.

    every sample
      sound = rounded sound + remainder 7 3

Goes in: 2.4, 2.5, -2.6

Comes out: 3, 4, -2

In a sound `rounded` takes only the number.

    every sample
      sound = rounded sound 2

On line 2 Tell says: In a sound `rounded` takes only one value. To round to tenths: `(rounded (x * 10)) / 10`

## smallest and biggest of a list typed there

Behind `smallest` and `biggest` is the one place where a list can stand.

    every sample
      x = biggest (sound, 0.5)
      sound = smallest (x, 1, 3)

Goes in: 0, 0.75, 2

Comes out: 0.5, 0.75, 1

    level = 2
    every sample
      sound = biggest level

On line 3 Tell says: In a sound `biggest` needs its list right there, in brackets: `biggest (x, 1)`

## no other word

What writes, reads or asks has no place in a sound.

    every sample
      print sound

On line 2 Tell says: `print` isn't possible in a sound. These words are: `ago`, `biggest`, `cos`, `follow`, `knob`, `log`, `memory`, `noise`, `positive`, `remainder`, `root`, `rounded`, `sample`, `sin`, `smallest`, `soft`.

    every sample
      sound = ask "how loud?"

On line 2 Tell says: `ask` isn't possible in a sound: a sound can't wait for a person. For something to change while it plays, use a knob: `amount = knob 0.5 0 1`

An app can bring words that are made of C++, and the app `sound` has none. Such a word goes on from the sample before, as a filter does. Under an `if` it stands still while that isn't so. But it can't stand in a `repeat`: it remembers what came before, and each round would count as a sample. `KIT.md` says how to make one.

# When it can't be worked out

## nothing stops, and the value is 0

While you tune it, Tell says so on that line. The sound goes on.

    every sample
      sound = 1 / sound + 5

Goes in: 0, 1

Comes out: 5, 6

On line 2 Tell says: Nothing can be divided by 0. Here it is 0 instead.

The same goes for a root, a power and a `log` that nobody can work out.

    every sample
      a = root sound
      b = sound ^ 0.5
      c = log sound 2
      sound = a + b + c

Goes in: -1, 4

Comes out: 0, 6

On line 2 Tell says: A number below 0 has no root. Here it is 0 instead.

On line 3 Tell says: This power can't be worked out: a number below 0 has only whole ones, and 0 none below 0. Here it is 0 instead.

On line 4 Tell says: This needs numbers above 0, and the second one can't be 1. Here it is 0 instead.

A pitch for `follow` and a time for `ago` can't be below 0 either.

    tape = memory 1s
    last = 0
    every sample
      tape += sound
      old = ago tape (sound * 1ms)
      last += (old - last) * (follow sound)
      sound = old + last

Goes in: -1

Comes out: -1

On line 5 Tell says: Nothing can be less than no time ago. Here it is 0s instead.

On line 6 Tell says: A pitch can't be below 0. Here it is 0 instead, and nothing gets through.

## a value that runs away begins again at 0

That is at 1,000,000,000,000,000. An echo that gets louder each time does that.

    x = 1
    every sample
      x *= 100000
      sound = x

Goes in: 0, 0, 0, 0

Comes out: 100000, 10000000000, 0, 0

On line 3 Tell says: This got too big to count with, so it begins again at 0. Is something added to itself again and again?

## nearly nothing is 0

A kept value that is nearer to 0 than a millionth of a millionth of a hundred millionth is 0. Nobody hears it, and it is not told.

    x = 1
    every sample
      x /= 100000000000
      sound = x * 100000000000

Goes in: 0, 0, 0

Comes out: 1, 0, 0

## there is only so much time

A computer has to do all lines 48,000 times in a second, for each side. What is far too much is told.

    every sample
      repeat 5000
        sound *= 0.99

On line 3 Tell says: This is too much for one sample: here the sound gets to 5001 steps, and a computer has time for 1200. Take away lines, or let `repeat` go round less often.
