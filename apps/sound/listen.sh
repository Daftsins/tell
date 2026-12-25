#!/bin/bash
# Recordings to compare by ear: each sound live, as C++, and the difference, with a page to play them from. Before that it looks whether they are the same, as
# apps/sound/tests/test.sh does. Some 20 s.
#   bash apps/sound/listen.sh [FOLDER]            all of programs/. FOLDER is .build/Sound recordings if there is none
#   bash apps/sound/listen.sh MY.tell [FOLDER]    one of your own, into `MY recordings` beside it
# Ends with 1 if something isn't as it should be, and with 2 if this computer has no C++ compiler.
FROM=$PWD; cd "$(dirname "$0")/../.." || exit 1
at() { case $1 in /*) echo "$1";; *) echo "$FROM/$1";; esac; }        # as it was meant where somebody typed it
if [ "$(uname)" = Darwin ]; then xcode-select -p > /dev/null 2>&1; else command -v xcrun > /dev/null; fi ||
  { echo "No sound recordings were made: there is no C++ compiler here (xcode-select --install)."; exit 2; }
. apps/sound/tests/build.sh
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; mkdir "$W/made" "$W/new"
case $1 in
  *.tell) set -- "$(at "$1")" "${2:-$(dirname "$1")/$(basename "$1" .tell) recordings}"; TO=$(at "$2"); set -- "$1"
    ./tell sound "$1" "$W/try.h" > "$W/said" 2>&1 || { cat "$W/said"; exit 1; };;
  *) if [ -n "$1" ]; then TO=$(at "$1"); else TO="$PWD/.build/Sound recordings"; fi; set -- apps/sound/programs/*.tell;;
esac
if [ -e "$TO" ] && [ -n "$(ls -A "$TO" 2>&1)" ] && ! grep -q '^<!-- made by apps/sound/listen.sh -->$' "$TO/index.html" 2> /dev/null; then
  echo "There is something else in $TO, so it stays as it is. Name a new folder."; exit 1; fi

"$LUA" $HERE/page.lua phrase "$W/phrase.raw" || exit 1
bash $HERE/test.sh --only "$W" "$@" > "$W/said" 2>&1; code=$?
[ $code = 0 ] || cat "$W/said"
[ -f "$W/table.txt" ] || exit 1
for f in "$@"; do n=$(name_of "$f"); mkdir "$W/new/$n"; at_once "$LUA" $HERE/page.lua waves "$W" "$W/new/$n" "$n" "$f" > "$W/$n.row"; done; wait
for f in "$@"; do cat "$W/$(name_of "$f").row"; done > "$W/rows"
[ "$(wc -l < "$W/rows")" -eq $# ] && "$LUA" $HERE/page.lua page "$W" "$W/rows" "$W/new/index.html" || exit 1
# what an older one of this left, and nothing else of that folder
mkdir -p "$TO" && rm -f "$TO"/*/{live,made,difference}.wav "$TO/index.html" && { rmdir "$TO"/*/ 2> /dev/null; cp -R "$W/new/" "$TO/"; } || exit 1
cut -f4 "$W/rows" | grep -qvx 0 && { echo "Live and C++ are NOT the same here, see the page."; code=1; }
echo "Made $TO: open index.html there."
exit $code
