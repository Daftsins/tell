#!/bin/bash
# everything there is to check, before a commit: bash tests/full.sh     some 25 minutes. Ends with 1 if one of them fails, and says which.
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
said() { [ "$2" -eq 0 ] && echo "ok   $1" || { bad=1; echo "FAIL $1"; grep -a 'FAIL\|FAULT\|never did\|died' "$D/$1" | head -8; }; }
bash tests/all.sh > "$D/all" 2>&1; said all $?                        # alone: it keeps every core busy, and its parts have time limits
lua5.5 tests/untold.lua > "$D/untold" 2>&1 & u=$!
bash tests/break.sh > "$D/break" 2>&1 & b=$!
wait $u; said untold $?; wait $b; said break $?
bash apps/window/tests/player.sh > "$D/player" 2>&1; said player $?
bash tests/shake.sh 15 > "$D/shake" 2>&1; said shake $?              # these two alone: they have time limits
bash apps/window/tests/window.sh > "$D/window" 2>&1; said window $?
bash shell/tests/shell.sh > "$D/blank" 2>&1; said blank $?           # the small window for examples, and then each of them
for f in apps/*/mac; do n=$(basename "$(dirname "$f")"); [ "$n" = window ] || { bash shell/tests/shell.sh "$n" > "$D/$n" 2>&1; said "$n" $?; }; done
for f in apps/*/tests/test.sh; do [ -f "$f" ] || continue; n=$(basename "$(dirname "$(dirname "$f")")"); bash "$f" > "$D/$n test" 2>&1; said "$n test" $?; done
bash apps/sound/tests/live.sh > "$D/sound live" 2>&1; said "sound live" $?      # alone: a part of it looks at the clock
for t in make release windows notice settings tune window same core page stop; do bash "plugin/tests/$t.sh" > "$D/plugin $t" 2>&1; said "plugin $t" $?; done      # one after the other: they share what they build
bash plugin/tests/reaper.sh > "$D/plugin reaper" 2>&1; x=$?; [ $x = 2 ] && sed 's/^/     plugin reaper: /' "$D/plugin reaper" || said "plugin reaper" $x      # 2: REAPER isn't here, or somebody works in it
bash tests/public.sh > "$D/public" 2>&1; said public $?
bash tests/hooks.sh > "$D/hooks" 2>&1; said hooks $?
[ $bad -eq 0 ] && echo "full: all ok" || echo "full: FAILED"
exit $bad
