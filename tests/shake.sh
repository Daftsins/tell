#!/bin/bash
# by hand: damages programs at random and runs them, on four Luas, two processes each, all side by side.  bash tests/shake.sh [seconds] [seed]
# Says each kind of fault once, with its smallest program and seed. Ends with 1 if there is one. New seeds each time, unless said.
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
S=${1:-20}; SEED=${2:-$(date +%s)}; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); jobs=(); bad=0
for i in 0 1 2 3 4 5 6 7; do                                         # seeds a million apart, so no two processes try the same
  perl -e 'alarm shift; exec @ARGV' $((S + 15)) "${LUAS[$((i / 2))]}" tests/shake.lua "$S" $((SEED % 1000000000 + i * 1000000)) "$D/now$i" > "$D/$i" 2>&1 & jobs+=($!)
done
for i in 0 1 2 3 4 5 6 7; do
  wait "${jobs[$i]}"; code=$?; name="${NAMES[$((i / 2))]}"
  echo "$name: $(head -1 "$D/$i")"
  if ! grep -q '^tried' "$D/$i"; then bad=1; echo "FAULT $name died (exit $code) on seed $(cat "$D/now$i")"; tail -3 "$D/$i"
  elif [ $code -ne 0 ]; then bad=1; tail -n +2 "$D/$i"; fi
done
exit $bad
