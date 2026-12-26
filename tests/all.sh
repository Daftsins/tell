#!/bin/bash
# every check on every Lua and in a web browser, side by side. Ends with 0 only when all of it ran and nothing failed.
#   bash tests/all.sh               Tell's own checks and those of every app
#   bash tests/all.sh apps/NAME     only that app's
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT" "Luau" "Web browser"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); PARTS=(main long longest chance hosted slips)
bad=0; fail() { echo "FAIL $*"; bad=1; }

# As many at once as there are cores. More, and each waits for the others most of its time: then a limit says nothing about a hang
CORES=$(getconf _NPROCESSORS_ONLN)
turn() { while [ "$(jobs -rp | wc -l)" -ge "$CORES" ]; do sleep 0.05; done; }
# 60 s for each: the slowest, `main` on Luau, takes 35 s with all the others beside it (M4 Pro, 2026-12-26). One that comes near 60 s goes into two parts
jobs=(); uses=()
for i in "${!LUAS[@]}"; do for p in "${PARTS[@]}"; do
  turn; perl -e 'alarm 60; exec @ARGV' "${LUAS[$i]}" tests/host.lua $p "$@" > "$D/$i.$p" 2>&1 & jobs+=($!)
done; done
for i in "${!LUAS[@]}"; do turn; perl -e 'alarm 60; exec @ARGV' "${LUAS[$i]}" apps/library/tests/use.lua > "$D/$i.use" 2>&1 & uses+=($!); done
perl -e 'alarm 60; exec @ARGV' "$LUA55" tests/bundle.lua "$D/bundle" > "$D/built" 2>&1 || { fail "not every program could be built:"; tail -20 "$D/built"; }
i=${#LUAS[@]}                                                        # Luau can't read files or load text: it gets everything built ahead
for p in "${PARTS[@]}"; do turn; ( cd "$D/bundle" && exec perl -e 'alarm 60; exec @ARGV' "$LUAU" luau.lua -a $p "$@" ) > "$D/$i.$p" 2>&1 & jobs+=($!); done
i=$((i + 1))                                                         # the browser gets the same files. It has a time limit of its own
for p in "${PARTS[@]}"; do turn; bash tests/web.sh "$D/bundle" $p "$@" > "$D/$i.$p" 2>&1 & jobs+=($!); done
n=0; first=
for i in "${!NAMES[@]}"; do
  sum=0
  for p in "${PARTS[@]}"; do
    wait "${jobs[$n]}"; code=$?; n=$((n + 1)); f="$D/$i.$p"
    checks=$(sed -nE "s/^$p: ([0-9]+) checks, [0-9]+ failed\$/\\1/p" "$f")
    [ -n "$checks" ] || { fail "${NAMES[$i]}: $p stopped before its end (exit $code). Its last words:"; tail -3 "$f"; }
    [ $code -eq 0 ] || { bad=1; grep '^FAIL' "$f" | sed "s/^FAIL/FAIL ${NAMES[$i]}:/"; [ -z "$checks" ] || grep -q '^FAIL' "$f" || { fail "${NAMES[$i]}: $p ended with $code. Its last words:"; tail -3 "$f"; }; }
    sum=$((sum + ${checks:-0}))
  done
  : "${first:=$sum}"
  [ "$sum" = "$first" ] || fail "${NAMES[$i]} ran $sum checks and ${NAMES[0]} ran $first"
  echo "${NAMES[$i]}: $sum checks$(sed -n 's/^on /, on /p' "$D/$i.main")" >> "$D/counts"
done
for i in "${!LUAS[@]}"; do wait "${uses[$i]}" || { bad=1; echo "FAIL ${NAMES[$i]}: programs in several files:"; tail -5 "$D/$i.use"; }; done
if [ $# = 0 ]; then "$LUA54" tests/work.lua > "$D/work" 2>&1 || { fail "a big game is too much work for one frame:"; cat "$D/work"; }; fi
bash tests/guide.sh > "$D/guide" 2>&1 & guide=$!
skill=; if [ $# = 0 ]; then bash skill/make.sh check > "$D/skill" 2>&1 & skill=$!; fi
bash tests/typing.sh > "$D/typing" 2>&1 & typing=$!
bash tests/inside.sh > "$D/inside" 2>&1 & inside=$!
bash tests/command.sh > "$D/command" || { bad=1; cat "$D/command"; }
wait $typing || { bad=1; cat "$D/typing"; }
wait $inside || { bad=1; cat "$D/inside"; }
wait $guide || { bad=1; cat "$D/guide"; }
[ -z "$skill" ] || wait $skill || { bad=1; cat "$D/skill"; }
grep -h ' now: take it off' "$D"/*.{main,slips} | LC_ALL=C sort -u
[ $bad -eq 0 ] || { echo FAILED; exit 1; }
cat "$D/counts"
[ $# -gt 0 ] || cat "$D/work"
grep -h -e '^known ' -e '^notes: ' -e '^texts: ' "$D"/*.main | LC_ALL=C sort -u     # one line, because every Lua says the same
grep -h '^slips in ' "$D"/*.slips | LC_ALL=C sort -u
