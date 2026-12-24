#!/bin/bash
# the `tell` command as a person types it: run, check, build, and what was built on every Lua there is. Takes some 8 s. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/.." || exit 1
N="$PWD"; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0; n=0
is() { n=$((n + 1)); [ "$2" = "$3" ] || { bad=1; echo "FAIL command: $1 gives \`$2\` and should give \`$3\`"; }; }
tell() { perl -e 'alarm 20; exec @ARGV' "$N/tell" "$@" 2>&1; }
printf 'use "tools"\nname = ask "Name?"\nprice = ask "Price?"\nprint "hi {name}, {double price}"\nwait 300ms\nprint "done"\n' > "$D/a.tell"
printf 'teach double n\n  give n * 2\n' > "$D/tools.tell"
printf 'print hello\n' > "$D/wrong.tell"; printf 'print 1\nx = 1 / 0\n' > "$D/breaks.tell"; printf 'print 1\n' > "$D/own.tell"; echo mine > "$D/own.lua"
is "a program with questions" "$(printf 'Tom\n92,5\n' | tell "$D/a.tell"; echo $?)" $'Name? Price? hi Tom, 185\ndone\n0'
is "nobody answers" "$(printf 'Tom\n' | tell "$D/a.tell")" "Name? Price? "
VERSION=$(echo 'print(dofile(arg[1]).text)' | "$N/.luas/bin/lua5.4" - "$N/version.lua")
is "which Tell" "$(tell --version; echo $?)" "Tell $VERSION"$'\n0'
is "the help names it" "$(tell help | grep -c '^tell --version ')" "1"
printf 'print "mine"\n' > "$D/version.tell"; is "a program called version" "$(cd "$D"; tell version; echo $?)" $'mine\n0'
is "check" "$(tell check "$D/a")" "No mistakes."
is "check with a mistake" "$(tell check "$D/wrong.tell"; echo $?)" $'line 1: There is no `hello` here. If it\'s text, it needs quotes: `print "hello"`\n1'
is "a mistake while it runs" "$(tell "$D/breaks.tell"; echo $?)" $'1\nline 2: Nothing can be divided by 0.\n1'
is "no such program" "$(tell nope; echo $?)" $'There is no program nope\n1'
is "somebody's own .lua stays" "$(tell build "$D/own.tell" > /dev/null; cat "$D/own.lua")" "mine"
printf 'cat\n  say "hi"\n' > "$D/game.tell"
is "a program for the window" "$(tell "$D/game.tell"; echo $?)" $'This program is for Tell\'s window. Open it there.\n1'
is "check a program for the window" "$(tell check "$D/game.tell"; echo $?)" $'No mistakes. This program is for Tell\'s window.\n0'
# real files: nobody's file is written over
mkdir "$D/files"; printf mine > "$D/files/w.txt.new"; echo keep > "$D/files/keep.txt"; echo n > "$D/files/n.txt"; echo a > "$D/files/a.txt"; chmod 000 "$D/files/keep.txt"
printf 'write "w.txt" "hello"\nwrite "w.txt" "again"\nteach go a b\n  try\n    rename a b\n    print "ok"\n  else\n    print it\ngo "n.txt" "keep.txt"\ngo "a.txt" "A.txt"\ngo "none.txt" "x.txt"\ngo "n.txt" "w.txt"\n' > "$D/files/f.tell"
is "renaming" "$(tell "$D/files/f.tell")" $'The file "n.txt" can\'t be renamed. There is a file with that name already.\nok\nThe file "none.txt" can\'t be renamed. There is no such file.\nThe file "n.txt" can\'t be renamed. There is a file with that name already.'
chmod 644 "$D/files/keep.txt"; is "what is in the files" "$(cd "$D/files"; cat w.txt; echo; cat w.txt.new; echo; cat keep.txt n.txt A.txt; ls | wc -l | tr -d ' ')" $'again\nmine\nkeep\nn\na\n6'
echo old > "$D/files/ro.txt"; chmod 444 "$D/files/ro.txt"; echo old > "$D/files/mine.txt"; chmod 600 "$D/files/mine.txt"; echo old > "$D/files/real.txt"; ln -s real.txt "$D/files/link.txt"; mkdir "$D/files/box"
printf 'teach go f\n  try\n    write f "new"\n  else\n    print it\ngo "ro.txt"\ngo "mine.txt"\ngo "link.txt"\ntry\n  delete "box"\nelse\n  print it\n' > "$D/files/r.tell"
is "locked, private and linked files, and a folder" "$(tell "$D/files/r.tell"; cd "$D/files"; ls -l mine.txt link.txt | cut -c1-10; cat ro.txt real.txt; ls -d box)" $'The file "ro.txt" can\'t be written. The computer doesn\'t allow it.\nThe file "box" can\'t be deleted. It\'s a folder.\nlrwxr-xr-x\n-rw-------\nold\nnewbox'
printf 'use "b1"\nteach fa\n  print "fa"\nfb\n' > "$D/a1.tell"; printf 'use "a1"\nteach fb\n  fa\n' > "$D/b1.tell"; is "two files that use each other" "$(tell "$D/a1.tell")" "fa"
printf 'cat\n  while key left\n    x -= 1\n  mvoe left 5\n' > "$D/g2.tell"; is "a mistake in a game" "$(tell "$D/g2.tell")" 'line 4: There is no word `mvoe`. Did you mean `move`?'
# a program goes on as long as something from outside may change, and not longer
printf 'print "start"\nwhen (read "flag.txt") is "go"\n  print "went"\n  delete "flag.txt"\n  y = 1 / 0\n' > "$D/files/wait.tell"; (sleep 0.6; printf go > "$D/files/flag.txt") &
is "waiting for a file" "$(perl -e 'alarm 3; exec @ARGV' "$N/tell" "$D/files/wait.tell" 2>/dev/null)" $'start\nwent'
printf 'n = random 1 5\nwhen n is 9\n  print n\nprint "done"\n' > "$D/files/ends.tell"; is "chance only at the start" "$(tell "$D/files/ends.tell"; echo $?)" $'done\n0'
perl -e 'print "x = ", join(" + ", (1) x 60000), "\nprint x\n"' > "$D/files/long.tell"
is "check a line that is too much" "$(tell check "$D/files/long.tell")" "line 1: This is too much in one place for Tell. Split it up: teach a word for a part of it."
ln -s "$N/tell" "$D/link"; is "through a link" "$("$D/link" check "$D/a.tell")" "No mistakes."
tell build "$D/a.tell" > /dev/null; tell build "$D/a.tell" > /dev/null
is "a built program says which Tell is in it" "$(sed -n 1p "$D/a.lua")" "-- made by \`tell build\` of Tell $VERSION from a.tell. Change that one, not this one."
is "a built program has the whole licence in it" "$(sed -n '4,/^local T/p' "$D/a.lua" | sed '$d; s/^-- \{0,1\}//')" "$(cat LICENSE)"
for lua in "$N/.luas/bin/lua5.1" "$N/.luas/bin/lua5.4" lua5.5 luajit; do
  is "built, on $(basename "$lua")" "$(cd /; printf 'Tom\n4\n' | "$lua" "$D/a.lua"; echo $?)" $'Name? Price? hi Tom, 8\ndone\n0'
  is "built, a mistake in the other file, on $(basename "$lua")" "$(cd /; printf 'Tom\nx\n' | "$lua" "$D/a.lua" 2>&1 | grep -c 'In `tools`, line 2')" "1"
done
# the shopping list just as it stands on the library's page, first and second time, and built
mkdir "$D/shop"; sed -n '/^## A whole program/,$s/^    //p' apps/library/WORDS.md > "$D/shop/shop.tell"
is "the shopping list is on the page" "$([ -s "$D/shop/shop.tell" ] && echo yes)" "yes"
Q="What do you need? "
is "a shopping list, the first time" "$(printf 'milk\n5\n\n' | tell "$D/shop/shop.tell"; echo $?)" "$Q$Q$Q"0
is "a shopping list, the second time" "$(cd /; printf 'tea\n\n' | tell "$D/shop/shop.tell"; echo $?)" $'milk\n5\n'"$Q$Q"0
tell build "$D/shop/shop.tell" > /dev/null
is "a shopping list, built" "$(cd /; echo | "$N/.luas/bin/lua5.4" "$D/shop/shop.lua"; echo $?)" $'milk\n5\ntea\n'"$Q"0
printf 'write "made.txt" "x"\n' > "$D/made.tell"; is "check runs nothing" "$(tell check "$D/made.tell"; ls "$D" | grep -c made.txt)" $'No mistakes.\n0'
printf 'print 1\nprnt 2\nprint 3\nx = 3 +\n' > "$D/two_wrong.tell"
is "check names the first mistake" "$(tell check "$D/two_wrong.tell"; echo $?)" $'line 2: There is no word `prnt`. Did you mean `print`?\n1'
sed -i.old 's/prnt/print/' "$D/two_wrong.tell"; is "and then the next one" "$(tell check "$D/two_wrong.tell" | cut -d: -f1)" "line 4"
printf 'use "two"\nprint (double 2)\n' > "$D/one.tell"; printf 'teach double n\n  prnt n\n  give n * 2\n' > "$D/two.tell"
for how in "" check; do is "a mistake in the second file $how" "$(tell $how "$D/one.tell"; echo $?)" $'line 1: In `two`, line 2: There is no word `prnt`. Did you mean `print`?\n1'; done
# saved while it runs, for a program with an app of its own (watch.lua)
lua="$N/.luas/bin/lua5.4"; watched() { perl -e 'alarm 20; exec @ARGV' "$lua" "$N/watch.lua" "$D/s.tell" library 2>&1; }
printf 'print "one"\nwait 4s\nprint "too late"\n' > "$D/s.tell"; (sleep 0.7; printf 'print "tw\n' > "$D/s.tell"; sleep 1; printf 'print "two"\nwait 100ms\nprint "end"\n' > "$D/s.tell") &
is "a wrong save, then a right one" "$(watched; echo $?)" $'one\nline 1: This text has no closing ": `print "tw"` The old one goes on.\n-- saved: here is the new one\ntwo\nend\n1'
printf 'a = ask "Old?"\nprint a\n' > "$D/s.tell"
is "saved while a question waits" "$({ sleep 0.5; printf 'b = ask "New?"\nprint "new {b}"\n' > "$D/s.tell"; echo first; echo second; } | watched)" $'Old? -- saved: here is the new one\nNew? new second'
printf 'x = ask "Time?"\nprint clock.passed >= 1\n' > "$D/w.tell"
is "time goes on while a question waits" "$({ sleep 2.5; echo; } | tell "$D/w.tell")" "Time? yes"
echo "command: $n checks"; exit $bad
