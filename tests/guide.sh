#!/bin/bash
# does KIT.md work? Does all it says in a new copy of Tell, on four Luas side by side, and then breaks the page in some ways: each has to be noticed.
# Takes some 14 s. Ends with 1 if anything is wrong.   bash tests/guide.sh
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
NAMES=("Lua 5.1" "Lua 5.4" "Lua 5.5" "LuaJIT"); LUAS=("$LUA51" "$LUA54" "$LUA55" "$LUAJIT"); jobs=(); broken=()
BREAKS=("a changed result" "a missing file" "a removed field" "a row of 1.2 is gone" "a field there is not" "a function of maths is gone" "a heading of 1.2 is gone" "a heading of 1.2 is deeper")
follow() {                                                           # name of the folder, a Lua, and how to break the page, if at all
  local to="$D/$1" lua=$2; shift 2
  mkdir -p "$to/bin" "$to/tell/apps" && ln -s "$lua" "$to/bin/lua" && cp -R ./*.lua ./*.md compiler kit tests "$to/tell/" && cp -R apps/library "$to/tell/apps/" || return 2
  PATH="$to/bin:$PATH" perl -e 'alarm 60; exec @ARGV' lua tests/guide.lua "$to/tell" "$@" > "$to/said" 2>&1
}
for i in "${!LUAS[@]}"; do follow "$i" "${LUAS[$i]}" & jobs+=($!); done
for how in "${BREAKS[@]}"; do follow "$how" "$LUA54" "$how" & broken+=($!); done
for i in "${!LUAS[@]}"; do
  wait "${jobs[$i]}" || { bad=1; echo "FAIL ${NAMES[$i]}:"; grep -v '^guide: ' "$D/$i/said"; }
  echo "${NAMES[$i]}: $(tail -1 "$D/$i/said")"
done
for i in "${!BREAKS[@]}"; do
  wait "${broken[$i]}"; f="$D/${BREAKS[$i]}/said"
  grep -q '^FAIL guide: ' "$f" && grep -q '^guide: [0-9]* checks' "$f" || { bad=1; echo "FAIL ${BREAKS[$i]} isn't noticed:"; tail -3 "$f"; }
done
exit $bad
