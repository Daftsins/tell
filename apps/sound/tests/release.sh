#!/bin/bash
# Can anything of the Tell program be read in what is shipped? Builds a small finished library from each header, stripped and with -g, for both kinds of Mac
# and for Windows, and looks (read.lua says for what). Then it plants a name, a note and Lua itself, and each has to be found. Some 15 s.
#   bash apps/sound/tests/release.sh                       all of programs/. Ends with 1 if anything is found
#   bash apps/sound/tests/release.sh --only PROGRAM.tell   that one alone, and nothing planted
cd "$(dirname "$0")/../../.." || exit 1
. apps/sound/tests/build.sh
ONLY=; [ "$1" = --only ] && { ONLY=1; shift; }
[ $# -gt 0 ] || set -- apps/sound/programs/*.tell
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
mkdir "$D/frame" "$D/made"; headers "$D/sound" "$@" || exit 1

KINDS=(arm64 arm64-g x86_64 x86_64-g); windows=$(windows_compiler); windows_nm=$(command -v x86_64-w64-mingw32-nm || echo nm); [ -n "$windows" ] && KINDS+=(windows windows-g) || echo "not built for Windows: neither mingw nor zig is here"
library() {                                                          # folder, name, kind, and what else the compiler gets. Not a word if it goes well
  local to="$1/$2-$3" kind=$3; shift 3
  { case $kind in
    windows*) if [ "$kind" = windows ]; then set -- -s "$@"; else set -- -g "$@"; fi
      $windows -std=c++17 -O2 -DNDEBUG -ffp-contract=off -shared -static "$@" "$HERE/library.cpp" -o "$to.dll" && mv "$to.dll" "$to" && { $windows_nm -a "$to" 2> /dev/null || true; } > "$to.nm";;
    *-g) xcrun clang++ -std=c++17 -target "${kind%-g}-apple-macosx13.0" -O2 -DNDEBUG -g -fvisibility=hidden -dynamiclib -install_name @rpath/one.dylib "$@" "$HERE/library.cpp" -o "$to.dylib" &&
      cat "$to.dylib" "$to.dylib.dSYM"/Contents/Resources/DWARF/* > "$to" && nm -a "$to.dylib" > "$to.nm";;
    *) xcrun clang++ -std=c++17 -target "$kind-apple-macosx13.0" -O2 -DNDEBUG -fvisibility=hidden -dynamiclib -install_name @rpath/one.dylib "$@" "$HERE/library.cpp" -o "$to" &&
      strip -x "$to" && nm -a "$to" > "$to.nm";;
  esac; } > "$to.txt" 2>&1 || { echo "$2 can't be built for $kind"; head -5 "$to.txt"; touch "$D/failed"; }
}
for kind in "${KINDS[@]}"; do at_once library "$D/frame" frame "$kind"; done
for f in "$@"; do n=$(name_of "$f"); for kind in "${KINDS[@]}"; do at_once library "$D/made" "$n" "$kind" "-DHEADER=\"$D/sound/$n.h\"" "-DSOUND=$(struct_of "$D/sound/$n.h")"; done; done
wait; [ ! -e "$D/failed" ] || exit 1
look() { "$LUA" "$HERE/read.lua" "$1" "$2" "$D/made" "$D/frame" "${KINDS[@]}" > "$D/$1.said" 2>&1 || touch "$D/found"; }
for f in "$@"; do at_once look "$(name_of "$f")" "$f"; done
wait; cat "$D"/*.said | grep -v '^release' | sort -u; for f in "$@"; do grep '^release' "$D/$(name_of "$f").said" || cat "$D/$(name_of "$f").said"; done
[ ! -e "$D/found" ] || bad=1

if [ -z "$ONLY" ]; then                                              # would it be found?
  planted() {                                                        # what it is, the kinds, what read.lua has to say, and what else the compiler gets
    local what=$1 kinds=$2 says=$3 kind; shift 3; mkdir "$D/$what"
    for kind in $kinds; do library "$D/$what" echo "$kind" "$@"; done
    "$LUA" "$HERE/read.lua" echo apps/sound/programs/echo.tell "$D/$what" "$D/frame" $kinds > "$D/$what.said" 2>&1
    if grep -q "^release echo FAIL .*$says" "$D/$what.said"; then echo "ok   planted, and found: $what"; else echo "FAIL planted, and not found: $what"; cat "$D/$what.said"; fi > "$D/$what.planted"
  }
  text() {                                                           # the header of `echo` with a text in it
    awk -v text="$2" '{ print } /^  void reset\(\) noexcept \{$/ { print "    static const auto *volatile hidden = " text "; (void)hidden;"; n++ } END { exit n != 1 }' "$D/sound/echo.h" > "$D/$1.h" ||
      { echo "FAIL there is no reset() in the header any more"; bad=1; }
  }
  text name '"canyonWidth"'; text wide 'u"canyonwidth"'; text note '"Each sound comes again and again, quieter each time."'
  at_once planted "a name" "${KINDS[*]}" 'arm64: the name `canyonwidth`.*x86_64-g: the name `canyonwidth`' "-DHEADER=\"$D/name.h\"" -DSOUND=Echo
  at_once planted "a name in UTF-16" "arm64 x86_64" 'the name `canyonwidth`' "-DHEADER=\"$D/wide.h\"" -DSOUND=Echo
  at_once planted "a note" "arm64 x86_64" 'the note `each sound comes again' "-DHEADER=\"$D/note.h\"" -DSOUND=Echo
  lua=$(ls .luas/lua5.4/liblua.a "$(brew --prefix lua 2> /dev/null)/lib/liblua.a" 2> /dev/null | head -1)
  if [ -n "$lua" ]; then
    case $lua in .luas/*) open=(-DLUA_OPEN='luaL_openlibs(void *)' -DLUA_CALL='luaL_openlibs(L)');; *) open=(-DLUA_OPEN='luaL_openselectedlibs(void *, int, int)' -DLUA_CALL='luaL_openselectedlibs(L, ~0, 0)');; esac
    at_once planted "Lua itself" "$(uname -m)" 'the sign of Tell or Lua `lua 5`' "-DHEADER=\"$D/sound/echo.h\"" -DSOUND=Echo -DWITH_LUA "${open[@]}" "$lua"
  else bad=1; echo "FAIL there is no liblua.a to plant. bash tests/get-luas.sh, or: brew install lua"; fi
  wait; cat "$D"/*.planted; ! grep -q '^FAIL' "$D"/*.planted || bad=1
fi
[ $bad = 0 ] || { echo FAILED; exit 1; }
echo "release: nothing of a program can be read in ${#KINDS[@]} builds of each, ${KINDS[*]}, in $SECONDS s"
