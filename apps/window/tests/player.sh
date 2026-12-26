#!/bin/bash
# the player through a pipe, as the window talks to it, on the Lua the window ships. Ends with 1 if anything is wrong. Takes some 2 s.
cd "$(dirname "$0")/../../.." || exit 1
LUA="$PWD/.luas/bin/lua5.4"; [ -x "$LUA" ] || { echo "Lua 5.4 is missing. Run: bash tests/get-luas.sh"; exit 1; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
bad=0; n=0
play() {                                                             # program, what goes in -> $D/out. A hang is a failure
  printf '%b' "$1" > "$D/p.tell"
  printf '%b' "$2" | perl -e 'alarm 20; exec @ARGV' "$LUA" player.lua "$PWD" "$D/p.tell" window > "$D/out" 2> "$D/err"; code=$?
  [ $code -eq 0 ] && [ ! -s "$D/err" ] || { bad=1; echo "FAIL ended with $code: $(head -3 "$D/err")"; }
}
ok() { n=$((n + 1)); if [ "$2" = 0 ]; then echo "ok   $1"; else bad=1; echo "FAIL $1"; head -20 "$D/out"; fi; }
has() { local name=$1 l; shift; for l in "$@"; do grep -qxF -- "$l" "$D/out" || { ok "$name: \`$l\` isn't there" 1; return; }; done; ok "$name" 0; }
is() { [ "$(cat "$D/out")" = "$2" ]; ok "$1" $?; }

play 'background = blue\nshow "a {1 + 1}"\nsay "hi"\ncat\n  x = 100\n  color = red\n  shape = circle\n  size = 20\n  text = "Tom"\n  say "meow"\ndog\n  hidden = yes\n  say "no"\nbird\n  remove\n' 'step 1\n'
is "the picture, without what is hidden or gone" 'back 0.3 0.55 1
thing circle 100 300 20 20 1 0.25 0.3 Tom
show a 2
say - - hi
say 100 300 meow
end'
play 'say "hi"' 'step 119\nstep 3\n'
is "what is said goes away after 2 s" 'back 0 0 0
say - - hi
end
back 0 0 0
end'

play 'cat\n  while key right\n    move right 10\n  when clicked\n    text = "ouch"\n  when key space\n    print mouse.x mouse.y\n' 'step 1\ndown right\nstep 3\nup right\nstep 2\nclick 430 300\nstep 2\nmouse 5 6\ndown space\nup space\nstep 2\n'
has "keys and the mouse" "uses keys" "uses mouse" "thing square 430 300 40 40 1 1 1 " "thing square 430 300 40 40 1 1 1 ouch" "print 5 6"
[ "$(sed -n '/^end$/q;p' "$D/out" | grep -c '^uses')" = 2 ] && [ "$(grep -c '^uses' "$D/out")" = 2 ]; ok "uses comes once, before the first end" $?
play 'while mouse.down\n  print "held"\n' 'step 1\nclick 5 5\nstep 3\nfree\nstep 5\n'
[ "$(grep -c '^print held' "$D/out")" = 3 ]; ok "the mouse held for three ticks" $?
play 'teach key a\n  print "key {a}"\nkey 5\nprint "clicked"' 'step 1\n'
has "a word of its own called key" "print key 5"; ! grep -q '^uses' "$D/out"; ok "and that uses no keys" $?

play 'a = ask "How many?"\nprint a + 1\nb = ask "Who?\\nReally?"\nprint b' 'step 1\nanswer 12\nstep 2\nanswer Ann \\\\ Bob\\n!\nstep 2\n'
is "asking, a new line and a backslash" 'ask How many?
back 0 0 0
end
answered
print 13
ask Who?\\nReally?
back 0 0 0
end
answered
print Ann \\ Bob\n!
back 0 0 0
end'
play 'cat\n  name = ask "Cat?"\n  print name\ndog\n  name = ask "Dog?"\n  print name\nwait 100ms\neach cat\n  remove it' 'step 1\nstep 10\nanswer Rex\nstep 2\n'
[ "$(grep -E '^(ask|answered|print)' "$D/out" | tr '\n' ' ')" = "ask Cat? answered ask Dog? answered print Rex " ]; ok "a question whose thing is gone makes room for the next" $?

play 'cat\n  color = orang\n' 'step 1\nstep 1\n'
is "a mistake" 'mistake 2 There is no `orang` here. Did you mean `orange`?
back 0 0 0
end
back 0 0 0
end'
play 'x = 0\nshow "{5 / x}"\nprint "a"\ny = 5 / x\n' 'step 1\nstep 1\n'
has "problems" "problem 4 Nothing can be divided by 0." "problem 2 Nothing can be divided by 0." "print a"
play 'print "begin"\nwhen key r\n  restart\nx = ask "Name?"' 'step 1\ndown r\nstep 3\nstep 1\n'
[ "$(grep -E '^(ask|answered|print|again)' "$D/out" | tr '\n' ' ')" = "print begin ask Name? answered again print begin ask Name? " ]; ok "a restart" $?

play 'print "a"\nn = 0\nrepeat 100000\n  n += 1\n  print n\n' 'step 1\n'
[ "$(grep -c '^print' "$D/out")" = 1000 ] && [ "$(grep -c '^lost' "$D/out")" = 1 ] && last=$(grep '^print' "$D/out" | tail -1) && lost=$(sed -n 's/^lost //p' "$D/out") && [ "$last" = "print $((lost + 999))" ]
ok "a flood of print: the last 1000, and how many were lost" $?

steps=$(printf 'step 1\\n%.0s' {1..20}); from=$(perl -MTime::HiRes=time -e 'print time')
play 'n = 0\nrepeat while yes\n  n += 1\n' "$steps"
took=$(perl -MTime::HiRes=time -e 'printf "%.1f", time - $ARGV[0]' "$from")
[ "$(grep -c '^end$' "$D/out")" = 20 ] && perl -e 'exit !($ARGV[0] < 5)' "$took"; ok "a program without an end keeps answering: 20 steps in $took s" $?

mkdir "$D/rules"; perl -e 'alarm 20; exec @ARGV' "$LUA" apps/window/tests/rules.lua "$D/rules" > "$D/out" 2>&1; ok "RULES.md and EXAMPLES.md: $(tail -1 "$D/out") do in the window what the page says" $?

# the memory: the same player with the limit at 20 MB, because filling 1 GB takes too long here
sed 's/^local MEMORY = 1000000 /local MEMORY = 20000 /' player.lua > "$D/small.lua"; cmp -s "$D/small.lua" player.lua && ok "the limit is in the player" 1
printf 'all = nothing\nn = 0\nrepeat while yes\n  n += 1\n  if n < 40\n    all += "{n}{all}{all}"\n' > "$D/p.tell"
printf "$steps$steps" | perl -e 'alarm 20; exec @ARGV' "$LUA" "$D/small.lua" "$PWD" "$D/p.tell" window > "$D/out" 2>&1
{ grep -qx 'problem 0 This got too big for the computer. Something keeps growing.' "$D/out" && [ "$(grep -c '^end$' "$D/out")" -lt 40 ]; }; ok "too much memory ends it" $?

printf 'every 1s\n  print 1\n' > "$D/p.tell"; mkfifo "$D/in"
"$LUA" player.lua "$PWD" "$D/p.tell" window < "$D/in" > "$D/out" & pid=$!
exec 3> "$D/in"; echo 'step 1' >&3; sleep 0.3; kill -0 $pid 2>/dev/null; alive=$?; exec 3>&-
for _ in {1..50}; do kill -0 $pid 2>/dev/null || break; sleep 0.1; done; ! kill -0 $pid 2>/dev/null && [ $alive = 0 ]; ok "it lives while its input is open and ends with it" $?

# the file is saved while it runs: a right one, one with a mistake on a line, one with a problem in its first moment
mkfifo "$D/save"; printf 'n = 0\nask "Old?"\nevery 100ms\n  n += 1\n  print "old {n}"\n' | sed 's/^ask/x = ask/' > "$D/p.tell"
"$LUA" player.lua "$PWD" "$D/p.tell" window < "$D/save" > "$D/all" 2> "$D/err" & pid=$!
exec 4> "$D/save"
blocks() { for _ in {1..100}; do [ "$(grep -c '^end$' "$D/all")" -ge "$1" ] && return; sleep 0.05; done; }
saved() { printf '%b' "$1" > "$D/p.tell"; echo go-on >&4; echo 'step 6' >&4; blocks "$2"; grep -vE '^(back|end)' "$D/all" | tail -n +"$((seen + 1))" > "$D/out"; seen=$(grep -cvE '^(back|end)' "$D/all"); }
echo 'step 13' >&4; blocks 1; seen=$(grep -cvE '^(back|end)' "$D/all")
saved 'print 1\nprnt 2\n' 2; is "saved with a mistake: it is told, and the old one goes on" 'mistake 2 There is no word `prnt`. Did you mean `print`?
print old 3'
saved 'print 1\nx = 1 / 0\n' 3; is "saved with a problem in its first moment: the same, and nothing of it is heard" 'mistake 2 Nothing can be divided by 0.
print old 4'
saved 'print "new"\nx = ask "New?"\n' 4; is "saved right: the new one takes over" 'loaded
print new
answered
ask New?'
exec 4>&-; wait $pid; [ ! -s "$D/err" ]; ok "and nothing went wrong beside it" $?
printf 'print "a"\n' > "$D/p.tell"; printf 'step 1\njump high\nmouse 5\nstep 1\n' | "$LUA" player.lua "$PWD" "$D/p.tell" window > "$D/out" 2> "$D/err"
is "an event nobody knows: it goes on" 'print a
back 0 0 0
end
back 0 0 0
end'
[ "$(cat "$D/err")" = 'player.lua doesn'"'"'t know: jump high
games, event `mouse`: `mouse` needs a number as its `y`, and it got nothing.' ]; ok "and who talks to it reads why" $?
# the letters that are wrong, with an app that looks at its texts
printf 'n = "x"\nwhen n is 5\n  chime "c yy"\n' > "$D/p.tell"; printf 'step 1\n' | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
is "a mistake, and which letters are wrong" 'mistake 3 There is no bell `yy`. There are c, d, e, f, g, a and b.
marks 12 13
end'
printf 'n = "x"\nchime "c {n}"\n' > "$D/p.tell"; printf 'step 1\n' | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
is "a problem whose letters aren't known: no marks" 'problem 2 There is no bell `x`. There are c, d, e, f, g, a and b.
end'
# a remark: the program runs, and the letters it is about come behind it. One that shows while it runs has none
printf 'player1 = 0\nplayer2 = 0\na = "5"\nif a is 5\n  print 1\nprint player1\n' > "$D/p.tell"; { echo 'step 1'; sleep 0.5; printf 'go-on\nstep 1\nstart-over\nstep 1\n'; } | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
REMARK='remark 2 `player2` gets a value, but nothing ever uses it. Did you mean `player1`?
marks 1 7'; LATE='remark 4 This is the text "5", and 5 without quotes is a number. Compare it with "5".'
is "a remark, and it comes again with each new program" "$REMARK
$LATE
print 0
end
loaded
$REMARK
$LATE
end
again
$REMARK
$LATE
print 0
end"
printf 'x = 1\n' > "$D/p.tell"; { echo 'step 1'; sleep 0.5; printf 'chime "x"\n' > "$D/p.tell"; printf 'go-on\nstep 1\n'; } | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
is "saved with a wrong letter" 'end
mistake 1 There is no bell `x`. There are c, d, e, f, g, a and b.
marks 8 8
end'
# what nobody changed goes on over a save, also in the middle of a wait, and `start-over` begins all of it again
told() { grep -vE '^(back|end|thing|show|say)' "$D/all" | tail -n +"$((seen + 1))" > "$D/out"; seen=$(grep -cvE '^(back|end|thing|show|say)' "$D/all"); }
does() { printf '%s\n' "$@" >&4; ends=$((ends + 1)); blocks $ends; told; }          # the last of them is a step
game() { printf 'score = 0\nshow "score {score}"\ncat\n  wait 1s\n  print "cat {score}"\n  score += 5\n  wait 60s\ncoin\n  color = %s\n  print "coin {score}"\n' "$1" > "$D/p.tell"; }
game yellow; ends=0; seen=0
"$LUA" player.lua "$PWD" "$D/p.tell" window < "$D/save" > "$D/all" 2> "$D/err" & pid=$!
exec 4> "$D/save"
does 'step 31'; is "a game begins" 'print coin 0'
game red; does go-on 'step 28'; is "saved in the middle of a wait: what was changed begins anew" $'loaded\nprint coin 0'
does 'step 3'; is "and the wait ends when it would have" 'print cat 0'
game blue; does go-on 'step 1'; is "the score stays" $'loaded\nprint coin 5'; [ "$(grep '^show' "$D/all" | tail -1)" = "show score 5" ]; ok "and what shows it" $?
game "blu"; does go-on 'step 1'; is "a slip" 'mistake 9 There is no `blu` here. Did you mean `blue`?'
does start-over 'step 1'; is "from the beginning, with a slip: the old one goes on" 'mistake 9 There is no `blu` here. Did you mean `blue`?'; [ "$(grep '^show' "$D/all" | tail -1)" = "show score 5" ]; ok "with its score" $?
game green; does start-over 'step 59'; is "from the beginning" $'again\nprint coin 0'; [ "$(grep '^show' "$D/all" | tail -1)" = "show score 0" ]; ok "without the score" $?
does 'step 2'; is "and the wait is a whole one" 'print cat 0'
# wrong only when its first lines run: nothing of it is heard
printf 'print "lost"\nx = 1 / 0\n' > "$D/p.tell"; does start-over 'step 1'; is "from the beginning, with a problem in its first moment" 'mistake 2 Nothing can be divided by 0.'; [ "$(grep '^show' "$D/all" | tail -1)" = "show score 5" ]; ok "and the old one has its score" $?
rm "$D/p.tell"; does start-over 'step 1'; is "no file any more" "mistake 0 There is no file $D/p.tell"
exec 4>&-; wait $pid; [ ! -s "$D/err" ]; ok "and nothing went wrong beside it either" $?
printf 'prnt 1\n' > "$D/p.tell"; { echo 'step 1'; sleep 0.5; printf 'print 2\n' > "$D/p.tell"; printf 'start-over\nstep 1\n'; } | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
is "from the beginning, when the first one couldn't start" 'mistake 1 There is no word `prnt`. Did you mean `print`?
end
again
print 2
end'
printf 'x = 1\n' > "$D/p.tell"; { echo 'step 1'; sleep 0.5; printf 'print "é" 1\nchime "é"\n' > "$D/p.tell"; printf 'start-over\nstep 1\n'; } | "$LUA" player.lua "$PWD" "$D/p.tell" chimes > "$D/out" 2> "$D/err"
is "from the beginning with a wrong letter of two bytes" 'end
mistake 2 There is no bell `é`. There are c, d, e, f, g, a and b.
marks 8 9
end'
# what a host of 1.1 hears: each session of tests/promised/player with this player, held against what the player of 1.1 said. Among them an app with events and
# tells of all names there are in these lines, and `load`, which begins all of it anew. An app that tells `marks` itself gets none of Tell's in between
S=tests/promised/player; for s in $S/sessions/*.txt; do bash $S/play.sh . "$s" > "$D/$(basename "$s")" 2>&1 & done; wait
for s in $S/sessions/*.txt; do diff "${s%.txt}.out" "$D/$(basename "$s")" > "$D/out"; ok "as the player of 1.1: $(basename "$s" .txt)" $?; done
printf 'names\n= first\nplayer1 = 0\nplayer2 = 0\nprint player1\ntell_marks\n= wrong\nprnt 1\n= in\nstep 1\n@wrong\ngo-on\nstep 1\n' > "$D/marks.txt"; bash $S/play.sh . "$D/marks.txt" > "$D/out" 2>&1
is "an app that tells \`marks\` itself, and \`remark\`, so that of Tell goes to its errors" '> step 1
print 0
marks a\sb c d
size 5
seen nothing
end
> @wrong
> go-on
> step 1
mistake 1 There is no word `prnt`. Did you mean `print`?
size 5
seen nothing
end
ended with 0
! ? line 2: `player2` gets a value, but nothing ever uses it. Did you mean `player1`?'
echo "player: $n checks"; [ $bad = 0 ] || { echo FAILED; exit 1; }
