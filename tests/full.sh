#!/bin/bash
# everything there is to check, before a commit: bash tests/full.sh     some 4 minutes. Ends with 1 if one of them fails, and says which.
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
said() { [ "$2" -eq 0 ] && echo "ok   $1" || { bad=1; echo "FAIL $1"; grep -a 'FAIL\|FAULT\|never did\|died' "$D/$1" | head -8; }; }
bash tests/all.sh > "$D/all" 2>&1 & a=$!
lua5.5 tests/untold.lua > "$D/untold" 2>&1 & u=$!
bash tests/break.sh > "$D/break" 2>&1 & b=$!
wait $a; said all $?; wait $u; said untold $?; wait $b; said break $?
bash apps/window/tests/player.sh > "$D/player" 2>&1; said player $?
bash tests/shake.sh 15 > "$D/shake" 2>&1; said shake $?              # these two alone: they have time limits
bash apps/window/tests/window.sh > "$D/window" 2>&1; said window $?
bash shell/tests/shell.sh > "$D/blank" 2>&1; said blank $?           # the small window for examples, and then each of them
for f in apps/*/mac; do n=$(basename "$(dirname "$f")"); [ "$n" = window ] || { bash shell/tests/shell.sh "$n" > "$D/$n" 2>&1; said "$n" $?; }; done
for f in apps/*/tests/test.sh; do [ -f "$f" ] || continue; n=$(basename "$(dirname "$(dirname "$f")")"); bash "$f" > "$D/$n test" 2>&1; said "$n test" $?; done
bash tests/public.sh > "$D/public" 2>&1; said public $?
[ $bad -eq 0 ] && echo "full: all ok" || echo "full: FAILED"
exit $bad
