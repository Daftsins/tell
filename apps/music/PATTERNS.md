# Patterns
What stands in the quotes behind `play` and `loop`. The words themselves are on the page about `music`, and how lines work is on Tell's card.
Every thing in a song is an instrument, and all of them play at the same time. `play` plays its pattern for one bar, and then comes the next line. `loop` plays it again and again.
At first a song has 120 beats a minute, so a bar takes 2 seconds. The examples say what is heard, and at which second.
## One after another
The names share the bar evenly. `bd` `sd` `hh` `oh` `cp` are drums: bass drum, snare, closed and open hi-hat, clap. Which sounds there are is up to who plays the song.
    drums
      play "bd sd hh cp"
It plays:
    0 bd
    0.5 sd
    1 hh
    1.5 cp
## Notes
A letter from `a` to `g`, then `#` or `b` if it needs one, then the octave.
    bass
      play "c2 eb2 f#2 g2"
It plays:
    0 c2
    0.5 eb2
    1 f#2
    1.5 g2
## A rest
`~` is silent.
    drums
      play "bd ~ ~ sd"
It plays:
    0 bd
    1.5 sd
## Several in one place
`[ ]` puts several into the room of one.
    drums
      play "bd [sd cp]"
It plays:
    0 bd
    1 sd
    1.5 cp
## More often in its place
`*2` plays it twice in the room of one.
    drums
      play "bd hh*2"
It plays:
    0 bd
    1 hh
    1.5 hh
## Several places
`!3` is the same as writing it three times.
    drums
      play "bd!3 sd"
It plays:
    0 bd
    0.5 bd
    1 bd
    1.5 sd
## Longer
`@3` takes the room of three.
    lead
      play "c3@3 g3"
It plays:
    0 c3
    1.5 g3
## Taking turns
`< >` plays one of them in each bar.
    bass
      repeat 2
        play "<c2 g2>"
It plays:
    0 c2
    2 g2
## At the same time
A comma starts another row, which shares the bar anew.
    drums
      play "bd sd, hh*4"
It plays:
    0 bd
    0 hh
    0.5 hh
    1 hh
    1 sd
    1.5 hh
## Spread out
`(3,8)` spreads 3 hits over 8 places, as evenly as it goes.
    drums
      play "bd(3,8)"
It plays:
    0 bd
    0.75 bd
    1.5 bd
## Numbers of a scale
With `scale` under it the pattern is numbers, counted from 0.
    lead
      play "0 2 4 7"
        scale "c4 minor"
It plays:
    0 c4
    0.5 eb4
    1 g4
    1.5 c5
## Chords
With `chords` under it each name is a chord.
    keys
      play "Cm7 F"
        chords
It plays:
    0 bb3
    0 c3
    0 eb3
    0 g3
    1 a3
    1 c4
    1 f3
## Another one in some bars
The lines under a pattern are looked at again for every bar, so an `if` works there.
    drums
      repeat 2
        play "bd"
          if bar > 1
            fast 2
It plays:
    0 bd
    2 bd
    3 bd
## Every so many bars
`every 2bars` under a pattern is for every second bar.
    drums
      repeat 4
        play "bd"
          every 2bars
            fast 2
It plays:
    0 bd
    2 bd
    3 bd
    4 bd
    6 bd
    7 bd
## The parts of a song
Give the part a name at the left edge, and let each instrument play while its part is on. So the form of the song stands in one place.
    part = "verse"
    wait 1bar
    part = "chorus"
    wait 1bar
    part = "end"
    drums
      while part is not "end"
        play "bd"
    lead
      while part is "chorus"
        play "c4"
It plays:
    0 bd
    2 bd
    2 c4
## By chance
`hh?` is heard about half the time. To choose another share, write `if chance 30%` under the pattern.
