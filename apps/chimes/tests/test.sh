#!/bin/bash
# the chimes as a person starts them: put in a new folder, opened from another one with no Lua on the path, and saved while they play. The mark has to stand just under
# the wrong letter. Takes some 30 s. Ends with 1 if anything is wrong. Nothing of the owner's is touched: its home is a new folder.   bash apps/chimes/tests/test.sh
cd "$(dirname "$0")/../../.." || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0; n=0
is() { n=$((n + 1)); [ "$2" = "$3" ] || { bad=1; echo "FAIL chimes: $1 gives \`$2\` and should give \`$3\`"; }; }
MINE="$D/home/Tell examples/chimes.tell"; AGAIN="Press return to play again, or close this window. "
chimes() { (cd / && exec env -i HOME="$D/home" PATH=/usr/bin:/bin TERM=xterm perl -e 'alarm 60; exec { $ARGV[0] } @ARGV' "$D/put here/chimes.command" 2>&1); }
seen() { for _ in {1..200}; do grep -qF -- "$1" "$D/out" && return; sleep 0.05; done; echo "FAIL chimes: \`$1\` never came" >&2; }      # 10 s at most
no_bell() { echo "There is no bell \`$1\`. There are c, d, e, f, g, a and b.$2"; }
mkdir "$D/home"; bash shell/command.sh chimes "$D/put here" > /dev/null || { echo "FAIL chimes: they can't be put in place"; exit 1; }
is "there is no Lua on the path" "$(env -i PATH=/usr/bin:/bin /bin/bash -c 'command -v lua luajit lua5.4')" ""

# the first start: its program is the person's own now, and a wrong letter is saved while it plays
: > "$D/out"; ( seen "ding g"; sed 's/"f d \. c"/"f x . c"/' apps/chimes/program.tell > "$MINE"; seen "goes on"; printf 'chime "a"\n' > "$MINE" ) &
chimes < /dev/null > "$D/out"; wait
is "the first start" "$(head -6 "$D/out")" $'reverb 60%\n20% to the reverb\n40% to your thing hall\nding c\nding e\nding g'
is "a wrong letter, marked" "$(grep -A2 '^line' "$D/out")" "line 10: $(no_bell x " The old one goes on.")"$'\n  chime "f x . c"\n           ^'
is "the old one goes on, and then comes a right one" "$(sed '1,/^ *^$/d' "$D/out" | grep -v '^ding [cdefg]$')" $'-- saved. what you didn\'t change goes on. ctrl-C and return: from the beginning\nding a\n\n'"$AGAIN"

# opened with something wrong in it: the program, its line, the bell, and what stands below it
marks() { printf '%b' "$2" > "$MINE"; is "$1" "$(chimes < /dev/null)" "line $3: $(no_bell "$4")"$'\n'"$(printf '%b' "$5")"$'\n\n'"$AGAIN"; }
marks "at the left edge" 'chime "c x e"\n' 1 x 'chime "c x e"\n         ^'
marks "under a when that never happens" 'n = 1\nhall\n  when n > 5\n    chime "h"\n' 4 h '    chime "h"\n           ^'
marks "more than one letter" 'chime "c eg"\n' 1 eg 'chime "c eg"\n         ^^'
marks "moved in by tabs" 'if yes\n\tif yes\n\t\tchime "c x"\n' 3 x '\t\tchime "c x"\n\t\t         ^'
marks "a tab in the text" 'chime "c\tx"\n' 1 x 'chime "c\tx"\n        \t^'
marks "a letter of two bytes before it" 'é = "c"  \n- chime "é x"\n' 2 é '- chime "é x"\n         ^'
marks "a letter of two bytes before it" 'é\n  size = 5\n  print size\ntell é chime "x"\n' 4 x 'tell é chime "x"\n              ^'
marks "a letter that is two wide before it" '鐘\n  size = 5\n  print size\ntell 鐘 chime "x"\n' 4 x 'tell 鐘 chime "x"\n               ^'
marks "a letter with its accent beside it" 'chime "e\xcc\x81 c"\n' 1 "$(printf 'e\xcc\x81')" 'chime "e\xcc\x81 c"\n       ^'
marks "the mark some editors put at the beginning" '\xef\xbb\xbfchime "x"\r\n' 1 x 'chime "x"\n       ^'
FIVE="c d e f g "; LONG="$FIVE$FIVE$FIVE$FIVE$FIVE$FIVE$FIVE$FIVE$FIVE$FIVE"       # 100 letters
marks "in a long line, 80 wide" "chime \"${LONG}x $LONG\"\n" 1 x "...${LONG:60:40}x ${LONG:0:32}...\n$(printf '%43s')^"
marks "at the beginning of a long line" "chime \"x $LONG\"\n" 1 x "chime \"x ${LONG:0:65}...\n       ^"

# in a terminal of its own (`script` makes one, and hands on ctrl-C as the byte 3): what wasn't changed goes on over a save, in the middle of its pattern, and what was
# begins anew. ctrl-C and return begin all of it again, with the file as it is by then, and nobody is asked twice.
two() { printf 'left\n  chime "%s"\n  wait 60s\nright\n  print "%s"\n' "$1" "$2"; }
times() { for _ in {1..200}; do [ "$(grep -cF -- "$1" "$D/out")" -ge "$2" ] && return; sleep 0.05; done; echo "FAIL chimes: \`$1\` didn't come $2 times" >&2; }
ASKS="Press return to begin again, or close this window. "
terminal() { : > "$D/out"; "$1" | (cd / && env -i HOME="$D/home" PATH=/usr/bin:/bin TERM=xterm perl -e 'alarm 60; exec { $ARGV[0] } @ARGV' script -q /dev/null "$D/put here/chimes.command") > "$D/out" 2>&1
  LC_ALL=C sed -e 's/\^C//g' -e $'s/[\r\b]//g' -e $'s/\e\\[[0-9;?]*[a-zA-Z]//g' "$D/out"; }
person() {
  seen "ding e"; two "c d e f g a b" "two" > "$MINE"; seen "two"                                          # the right one is another one now, the left one isn't
  seen "ding g"; two "c d e f g a b" "three" > "$MINE"; seen "three"; seen "ding b"
  two "g" "four" > "$MINE.new"; printf '\003'; seen "$ASKS"; mv "$MINE.new" "$MINE"; echo; seen "four"; times "ding g" 2      # changed while it asks
  printf 'prnt\n' > "$MINE"; printf '\003'; times "$ASKS" 2; echo; seen "The old one goes on."              # wrong by now: it is told
  printf '\003'; times "$ASKS" 3; }
two "c d e f g a b" "one" > "$MINE"
got=$(terminal person)
is "a pattern goes on over two saves" "$(sed '/^Press/,$d' <<< "$got" | grep '^ding')" $'ding c\nding d\nding e\nding f\nding g\nding a\nding b'
is "and what was changed begins anew" "$(sed '/^Press/,$d' <<< "$got" | grep -v '^ding' | grep .)" $'one\n-- saved. what you didn\'t change goes on. ctrl-C and return: from the beginning\ntwo\n-- saved\nthree'
is "ctrl-C and return begin again" "$(sed '1,/^Press/d' <<< "$got" | sed '/^Press/,$d' | grep .)" $'ding g\nfour'
is "with a wrong one the old one goes on" "$(grep -c 'line 1: There is no word .*The old one goes on\.$' <<< "$got")" 1
is "nobody is asked twice" "$(grep -c '^Press return' <<< "$got") $(grep -c 'play again' <<< "$got")" "3 0"
echo "chimes: $n checks"; exit $bad
