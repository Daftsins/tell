#!/bin/bash
# by hand: do the tests notice? Breaks each program in its own copy of Tell, and each time the tests must fail and name it
cd "$(dirname "$0")/.." || exit 1
. tests/luas.sh
export LUA55 W; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
one() {
  name=$(echo "$1" | sed -E 's|^(.*/)?([^/]+/[^/]+)\.tell$|\2|'); d="$W/$(echo "$name" | tr / _)"
  mkdir "$d"; cp -R ./*.lua ./*.md compiler kit apps tests "$d"
  printf '\nnosuchword\n' >> "$d/$1"
  only=$(echo "$1" | sed -nE 's|^(apps/[^/]+)/.*|\1|p')                # those of its app: each program is played there and nowhere else
  out=$(cd "$d" && perl -e 'alarm 60; exec @ARGV' "$LUA55" tests/host.lua main $only 2>&1); code=$?
  if [ $code -ne 0 ] && echo "$out" | grep -qF "FAIL $name "; then echo "noticed $name"; else echo "MISSED $name (exit $code)"; fi
  rm -r "$d"
}
export -f one
known=$(sed -E 's/ -- .*//' tests/known-failures.txt)
echo "left out, because they fail already:" $known
echo "left out, because the tests only play them by hand: written/f and g"
echo "left out, because the ones that work are played from written/: the window's tests/fresh/"
find apps tests -name '*.tell' | grep -v -e '/tests/written/[fg]/' -e '/tests/fresh/' | grep -vF "$(echo "$known" | sed 's/$/.tell/')" | LC_ALL=C sort > "$W/list"
tr '\n' '\0' < "$W/list" | xargs -0 -P 8 -I{} bash -c 'one "$1"' _ {} > "$W/said"
grep MISSED "$W/said"
echo "$(grep -c '^noticed' "$W/said") of $(grep -c . "$W/list") broken programs were noticed"
[ "$(grep -c '^noticed' "$W/said")" -gt 0 ] && [ "$(grep -c '^noticed' "$W/said")" = "$(grep -c . "$W/list")" ]
