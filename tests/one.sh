#!/bin/bash
# one of Tell's own suites, or an app's, on four Luas side by side (Luau only comes with all.sh). Says what failed, ends with 1 if any did.
#   bash tests/one.sh tests/names     bash tests/one.sh apps/games
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
[ -n "$1" ] || { echo "Which one? For example: bash tests/one.sh tests/names"; exit 1; }
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); jobs=(); bad=0
for i in "${!LUAS[@]}"; do perl -e 'alarm 60; exec @ARGV' "${LUAS[$i]}" tests/host.lua main "$1" > "$D/$i" 2>&1 & jobs+=($!); done
for i in "${!LUAS[@]}"; do
  wait "${jobs[$i]}" || { bad=1; grep '^FAIL' "$D/$i" | sed "s/^FAIL/FAIL ${NAMES[$i]}:/"; }
  echo "${NAMES[$i]}: $(tail -1 "$D/$i")"
done
exit $bad
