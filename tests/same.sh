#!/bin/bash
# does every program still become the same Lua, or get the same message, letter by letter, as with another Tell? Two whole Tells are compared,
# each with its own apps. For work on the inside, where nothing should come out differently. First keep how it is:
#   rsync -a --exclude .build --exclude .git --exclude .luas ./ .build/before/
#   bash tests/same.sh .build/before                 this Tell with that one: nothing may differ
#   bash tests/same.sh .build/before LIST            but what stands in LIST, with both texts and a cause; and all of that has to differ
#   bash tests/same.sh .build/before --write FILE    writes all that differs to FILE, in the shape of LIST. Causes that stand there already stay
# The programs are those the other Tell's own suites give to its compiler, its .tell files and 3000 damaged ones. On four Luas side by side; all.sh compares Luau with Lua 5.5.
cd "$(dirname "$0")/.." || exit 1
[ -f "$1/tell.lua" ] || { echo "Compare with which folder? For example: bash tests/same.sh .build/before"; exit 1; }
. tests/luas.sh
NEW="$PWD"; OLD=$(cd "$1" && pwd); LIST=; FILE=
if [ "$2" = --write ]; then FILE="${3:?Write to which file?}"; else LIST="$2"; fi
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); PARTS=(main long longest chance hosted slips); jobs=(); bad=0; all=()
for i in "${!LUAS[@]}"; do for p in "${PARTS[@]}"; do
  ( cd "$OLD" && perl -e 'alarm 200; exec @ARGV' "${LUAS[$i]}" "$NEW/tests/same.lua" record $p "$D/$i.$p" &&
    cd "$NEW" && perl -e 'alarm 200; exec @ARGV' "${LUAS[$i]}" "$NEW/tests/same.lua" answer "$D/$i.$p" "$D/$i.$p.differs" ) > "$D/$i.$p.said" 2>&1 & jobs+=($!)
done; done
n=0
for i in "${!LUAS[@]}"; do
  all+=("${NAMES[$i]}")
  for p in "${PARTS[@]}"; do
    wait "${jobs[$n]}" || { bad=1; echo "FAIL ${NAMES[$i]}, $p:"; tail -3 "$D/$i.$p.said"; }
    n=$((n + 1)); [ -f "$D/$i.$p.differs" ] && all+=("$D/$i.$p.differs")
  done
done
"$LUA55" tests/same.lua check "$LIST" "$FILE" "${all[@]}" || bad=1
[ $bad -eq 0 ] && echo "same: all others are the same" || echo "same: FAILED"
exit $bad
