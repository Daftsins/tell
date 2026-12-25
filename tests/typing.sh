#!/bin/bash
# typing.lua through a pipe, as an editor talks to it, on four Luas side by side. Takes some 3 s. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
look() { perl -e '($n, $_) = @ARGV; $at = index $_, "|"; substr($_, $at, 1) = ""; s/\\/\\\\/g; s/\n/\\n/g; print "look $n $at $_\n"' "$@" >> "$D/in"; }   # its number, and the program with a | for the caret
say() { printf '%s\n' "$@" >> "$D/in"; }                             # a line as it is
ask() { perl -e 'alarm 20; exec @ARGV' "$LUA" typing.lua "${FROM:-$PWD}" "$@" < "$D/in" > "$D/out" 2> "$D/err"; code=$?; rm "$D/in"; }
ok() { n=$((n + 1)); [ "$2" = 0 ] || { bad=1; echo "FAIL $1"; head -20 "$D/out" "$D/err"; }; }
is() { [ "$(cat "$D/out")" = "$2" ] && [ $code = 0 ]; ok "$1" $?; }
quiet() { [ ! -s "$D/err" ]; ok "$1: nothing went wrong beside it" $?; }
names() { sed -n 's/^row [a-z]* \([^ ]*\) .*/\1/p' "$D/out" | tr '\n' ' '; }

try() {                                                              # all of it, on $LUA
  bad=0; n=0
  look 1 'p|'; look 2 $'score = 0\nif sc|'; look 3 'print "|'; look 4 'wait |'; ask window
  is "one place after the other" 'list 1 0 yes
row app print Writes\stexts\sand\svalues\son\sa\sline. print "hello"
end
list 2 13 yes
row own score Your\svalue,\sfirst\son\sline\s1. score = 0
row app screen How\sbig\sthe\sscreen\sis. x = screen.width / 2
end
list 3 7 no
end
list 4 5 yes
row typed 2s How\slong\sto\swait:\sa\stime,\slike\s`2s`\sor\s`500ms`. wait 2s
row app biggest The\sbiggest\snumber,\stext\sor\stime\sof\sa\slist.\sOf\san\sempty\slist\sit\sis\s`nothing`. biggest bag
row app load Gives\swhat\s`save`\skept.\sThe\ssecond\svalue\sis\swhat\syou\sget\sas\slong\sas\snothing\swas\ssaved. score = load "score" 0
row app random A\snumber\sby\schance,\sor\sone\sitem\sof\sa\slist. random 1 6
row app run Does\sa\staught\sword\sby\sits\sname,\sso\sthat\sname\scan\sstand\sin\sa\svalue. run "jump"
row app smallest The\ssmallest\snumber,\stext\sor\stime\sof\sa\slist.\sOf\san\sempty\slist\sit\sis\s`nothing`. smallest bag
end'
  quiet "one place after the other"
  look 7 $'say_it = "a \\ b\\nc"\nsa|'; ask library                     # in the text a \, and an n behind another one: no new line
  is "quotes and backslashes" 'list 7 20 yes
row own say_it Your\svalue,\sfirst\son\sline\s1. say_it = "a \\ b\\nc"
row app save Keeps\sa\svalue\sin\sa\sfile,\sfor\s`load`. save "score" score
end'
  look 1 $'café = "é"\nprint "é" caf|'; ask library                     # é is two bytes
  is "letters of two bytes before the caret" 'list 1 24 yes
row own café Your\svalue,\sfirst\son\sline\s1. café = "é"
end'

  mkdir -p "$D/one" "$D/other folder"; printf 'teach double n\n  give n * 2\n' > "$D/one/tools.tell"; printf 'teach dance\n  print 1\n' > "$D/other folder/tools.tell"
  say "program $D/one/a.tell"; look 1 $'use "tools"\nprint do|'; say "program $D/other folder/a.tell"; look 2 $'use "tools"\nda|'; look 3 $'use "nowhere"\ncat = 1\nprint ca|'; look 4 'use "tools"|'; ask library
  is "what a program uses, another program, and a file that isn't there" 'list 1 18 yes
row own double Your\sword,\staught\son\sline\s1\sof\s`tools`. teach double n
end
list 2 12 yes
row own dance Your\sword,\staught\son\sline\s1\sof\s`tools`. teach dance
end
list 3 28 yes
row own cat Your\svalue,\sfirst\son\sline\s2. cat = 1
end
list 4 11 no
end'
  quiet "what a program uses"
  say 'jump high' 'look one 2 x' '' 'look 1 99 pri' 'look 2 0 '; ask library
  [ "$(grep -c '^end$' "$D/out")" = 2 ] && grep -q '^row app print ' "$D/out" && [ "$(grep -c "^typing.lua doesn't know: " "$D/err")" = 3 ] && [ $code = 0 ]; ok "a wrong line is told, and it goes on" $?
  # a fault of Tell itself, here an app whose help throws: the answer is empty, it is told, and the next one is right
  mkdir -p "$D/broken/apps"; ln -sf "$PWD"/*.lua "$PWD/kit" "$D/broken/"; cp -R compiler "$D/broken/"; ln -sfn "$PWD/apps/library" "$D/broken/apps/library"
  perl -pi -e 's/^local function suggest\(source, line, before, app, files\)$/$&\n  if before == "oh" then error("broken") end/' "$D/broken/compiler/suggest.lua"
  look 1 'oh|'; look 2 'pri|'; FROM="$D/broken" ask
  [ "$(head -2 "$D/out" | tr '\n' ' ')" = "list 1 2 no end " ] && grep -q broken "$D/err" && [ "$(names)" = "print " ]; ok "a fault of Tell: an empty list, and it goes on" $?

  for i in {1..200}; do echo "look $i $((i % 9 + 9)) score = 0\\nprint sco"; done > "$D/in"; ask window
  [ "$(sed -n 's/^list \([0-9]*\) .*/\1/p' "$D/out" | tr '\n' ' ')" = "$(seq 200 | tr '\n' ' ')" ] && [ "$(grep -c '^end$' "$D/out")" = 200 ]; ok "200 one after the other" $?

  # one new word through the kit, in a folder of its own: it is in the list, and all else is as before
  mkdir -p "$D/new/apps/mine"; ln -sf "$PWD"/*.lua "$PWD/compiler" "$PWD/kit" "$D/new/"; ln -sfn "$PWD/apps/library" "$D/new/apps/library"
  printf '%s\n' 'return { name = "mine", kit = 1, uses = { "library" }, setup = function(app)' '  app.word { name = "greet", help = "Says hello to somebody.", example = "greet \"Ann\"", takes = { { "who", "text" } }, run = function() end }' 'end }' > "$D/new/apps/mine/words.lua"
  look 1 '|'; ask library; cp "$D/out" "$D/before"
  look 1 '|'; FROM="$D/new" ask mine
  grep -qxF 'row app greet Says\shello\sto\ssomebody. greet "Ann"' "$D/out" && [ "$(sed -n 2p "$D/out" | cut -d' ' -f3)" = greet ]; ok "a new word of an app is in the list, first" $?
  [ "$(grep -v '^row app greet ' "$D/out")" = "$(cat "$D/before")" ]; ok "and nothing else is changed" $?

  # shown.lua: right rows, a wrong one, and none
  look 1 'when ke|'; ask window; { echo 'at 7 when ke'; grep '^row' "$D/out"; } > "$D/shown"
  "$LUA" tests/shown.lua window "$D/shown" > "$D/out" 2>&1; ok "shown.lua: the same rows" $?
  sed 's/key/kex/' "$D/shown" > "$D/wrong"; "$LUA" tests/shown.lua window "$D/wrong" > "$D/out" 2>&1; [ $? = 1 ]; ok "shown.lua: another row is noticed" $?
  echo 'at 7 when ke' > "$D/wrong"; "$LUA" tests/shown.lua window "$D/wrong" > "$D/out" 2>&1; [ $? = 1 ]; ok "shown.lua: a missing row is noticed" $?
  : > "$D/wrong"; "$LUA" tests/shown.lua window "$D/wrong" > "$D/out" 2>&1; [ $? = 1 ]; ok "shown.lua: no place at all is noticed" $?
  mkdir -p "$D/parts"; printf '%s\n' 'return { name = "my parts", kit = 2, uses = { "sound" }, setup = function(app)' '  app.word { name = "warm", help = "Rounds off.", example = "sound = warm sound", takes = { { "number", "number" } }, gives = "number",' '    sound = "own part", made_of = "warm.h Warm", run = function() end }' 'end }' > "$D/parts/words.lua"
  printf '%s\n' 'at 25 every sample\n  sound = wa' 'row app warm Rounds\soff. sound = warm sound' > "$D/shown"
  "$LUA" tests/shown.lua sound "$D/shown" "$D/parts" > "$D/out" 2>&1; ok "shown.lua: the parts of a plugin" $?

  mkfifo "$D/pipe"; "$LUA" typing.lua "$PWD" < "$D/pipe" > "$D/out" 2> "$D/err" & pid=$!
  exec 3> "$D/pipe"; echo 'look 1 1 p' >&3
  for _ in {1..50}; do grep -q '^end$' "$D/out" && break; sleep 0.1; done; grep -q '^end$' "$D/out" && kill -0 $pid 2>/dev/null; alive=$?; exec 3>&-
  for _ in {1..50}; do kill -0 $pid 2>/dev/null || break; sleep 0.1; done; ! kill -0 $pid 2>/dev/null && [ $alive = 0 ]; ok "it answers while its input is open, and ends with it" $?
  echo "typing: $n checks"; return $bad
}
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); jobs=(); all=0; TOP=$D
for i in "${!LUAS[@]}"; do ( trap - EXIT; LUA=${LUAS[$i]}; D="$TOP/$i"; mkdir "$D"; try ) > "$TOP/said$i" 2>&1 & jobs+=($!); done
for i in "${!LUAS[@]}"; do wait "${jobs[$i]}" || all=1; sed "s/^FAIL/FAIL ${NAMES[$i]}:/; s/^typing: /${NAMES[$i]}: typing: /" "$TOP/said$i"; done
[ $all = 0 ] || { echo FAILED; exit 1; }
