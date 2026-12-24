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
saved() { printf '%b' "$1" > "$D/p.tell"; echo load >&4; echo 'step 6' >&4; blocks "$2"; grep -vE '^(back|end)' "$D/all" | tail -n +"$((seen + 1))" > "$D/out"; seen=$(grep -cvE '^(back|end)' "$D/all"); }
echo 'step 13' >&4; blocks 1; seen=$(grep -cvE '^(back|end)' "$D/all")
saved 'print 1\nprnt 2\n' 2; is "saved with a mistake: it is told, and the old one goes on" 'mistake 2 There is no word `prnt`. Did you mean `print`?
print old 3'
saved 'print 1\nx = 1 / 0\n' 3; is "saved with a problem in its first moment: the same, and nothing of it is heard" 'mistake 2 Nothing can be divided by 0.
print old 4'
saved 'print "new"\nx = ask "New?"\n' 4; is "saved right: the new one takes over" 'answered
loaded
print new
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
echo "player: $n checks"; [ $bad = 0 ] || { echo FAILED; exit 1; }
