#!/bin/bash
# the quiz as a person starts it: put in a new folder, opened from another one with no Lua on the path, answered through a pipe, and saved while a question waits.
# Takes some 8 s. Ends with 1 if anything is wrong. Nothing of the owner's is touched: its home is a new folder.   bash apps/quiz/tests/test.sh
cd "$(dirname "$0")/../../.." || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0; n=0
is() { n=$((n + 1)); [ "$2" = "$3" ] || { bad=1; echo "FAIL quiz: $1 gives \`$2\` and should give \`$3\`"; }; }
MINE="$D/home/Tell examples/quiz.tell"; AGAIN="Press return to play again, or close this window. "
quiz() { (cd / && exec env -i HOME="$D/home" PATH=/usr/bin:/bin TERM=xterm perl -e 'alarm 30; exec { $ARGV[0] } @ARGV' "$D/put here/quiz.command" 2>&1); }
seen() { for _ in {1..200}; do grep -qF -- "$1" "$D/out" && return; sleep 0.05; done; echo "FAIL quiz: \`$1\` never came" >&2; }      # 10 s at most
mkdir "$D/home"; bash shell/command.sh quiz "$D/put here" > /dev/null || { echo "FAIL quiz: it can't be put in place"; exit 1; }
is "there is no Lua on the path" "$(env -i PATH=/usr/bin:/bin /bin/bash -c 'command -v lua luajit lua5.4')" ""

is "the first start, three right and two wrong" "$(printf '7\n d \n4\nA\n\n' | quiz)" "How many semitones are in a fifth? Right!
Which note is a fourth above A? Right!
How many semitones are in a minor third? No, it's 3.
Which note is a fifth above D? Right!
How many semitones are in an octave? No, it's 12.
3 of 5

$AGAIN"
is "the program is the person's own now" "$(cat "$MINE")" "$(cat apps/quiz/program.tell)"

# a save while a question waits: `answers` types only when the question is there
asks() { printf 'teach question text answer\n  given = ask text\n  give right given answer\nquestion "%s" %s\nresults\n' "$1" "$2"; }
answers() { seen "Old?"; asks "New?" 2 > "$MINE"; echo 1; seen "New?"; echo 2; }
asks "Old?" 1 > "$MINE"; : > "$D/out"; answers | quiz > "$D/out"
is "a save while a question waits" "$(cat "$D/out")" "Old? -- saved. what you didn't change goes on. ctrl-C and return: from the beginning
New? Right!
1 of 1

$AGAIN"
answers() { seen "Old?"; printf 'reslts\n' > "$MINE"; echo 1; seen "$AGAIN"; }
asks "Old?" 1 > "$MINE"; : > "$D/out"; answers | quiz > "$D/out"
is "a wrong save" "$(cat "$D/out")" "Old? line 1: There is no word \`reslts\`. Did you mean \`results\`? If it is a thing, put its lines under it, moved in. The old one goes on.
Right!
1 of 1

$AGAIN"
is "the wrong one, opened again" "$(quiz < /dev/null)" "line 1: There is no word \`reslts\`. Did you mean \`results\`? If it is a thing, put its lines under it, moved in.

$AGAIN"
# in a terminal of its own (`script` makes one) right and wrong have colors, and with NO_COLOR they don't
asks "Old?" 1 > "$MINE"
answers() { seen "Old?"; echo 1; seen "$AGAIN"; }                    # then nobody types any more, and it ends
shows() {
  : > "$D/out"
  answers | (cd / && env -i HOME="$D/home" PATH=/usr/bin:/bin TERM=xterm "$@" perl -e 'alarm 30; exec { $ARGV[0] } @ARGV' script -q /dev/null "$D/put here/quiz.command") > "$D/out" 2>&1
  grep -c $'\e\[32mRight!' "$D/out"
}
is "how many answers are green in a terminal" "$(shows)" 1
is "how many are with NO_COLOR" "$(shows NO_COLOR=1)" 0
# the question stays when something else is saved, and gets its answer. After ctrl-C while it waits, return begins again
other() { printf 'one\n  a = ask "Who?"\n  print "it is {a}"\ntwo\n  print "%s"\n' "$1"; }
answers() { seen "Who?"; other "new" > "$MINE"; echo Ann; seen "it is Ann"; }
other "old" > "$MINE"; : > "$D/out"; answers | quiz > "$D/out"
is "a save of something else while a question waits" "$(head -4 "$D/out")" "Who? old
-- saved. what you didn't change goes on. ctrl-C and return: from the beginning
new
it is Ann"
answers() { seen "Who?"; printf '\003'; seen "Press return to begin again, or close this window. "; echo; for _ in {1..200}; do [ "$(grep -o 'Who?' "$D/out" | wc -l)" -ge 2 ] && break; sleep 0.05; done; echo Bob; seen "it is Bob"; seen "$AGAIN"; }
other "old" > "$MINE"; shows > /dev/null
is "ctrl-C while a question waits" "$(grep -c 'interrupted' "$D/out") $(grep -o 'Who?' "$D/out" | wc -l | tr -d ' ') $(grep -c 'it is Bob' "$D/out")" "0 2 1"
echo "quiz: $n checks"; exit $bad
