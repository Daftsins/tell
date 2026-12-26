#!/bin/bash
# builds the window and lets it try itself: typing, saving, running, stopping, quitting. Ends with 1 if anything is wrong.
# Nothing of the owner's is touched: programs go to a new folder. Takes some 65 s, and MOST is only for one that hangs.
NAMES=("opens" "runs within a second" "mistake on its line" "mistake while running" "goes on" "slip while it runs" "starts over" "a save waits" "marks the letter" "remarks" "never ends" "hangs" "killed" "asks" "plays" "nothing lost" "files" "pages" "curly quotes" "colors"
  "suggests" "suggests nothing by force" "suggests with a mistake elsewhere" "suggests though its process dies" "suggests where there is room")
MOST=120                                                             # seconds for all of it: 54 to 67 measured in six runs (2026-12-26), and how far the cat has to walk is chance
cd "$(dirname "$0")/../../.." || exit 1
bash apps/window/mac/build.sh || exit 1
APP="$PWD/.build/Tell.app"; LS=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
D=$(mktemp -d "${TMPDIR:-/tmp}/tell-window.XXXXXX"); D=$(cd "$D" && pwd -P); mkdir "$D/home" "$D/one" "$D/two"
before=$(ls -ldT "$HOME/Tell" "$HOME/Library/Application Support/Tell" 2>&1; ls -lATR "$HOME/Tell" "$HOME/Library/Application Support/Tell" 2>&1)
mine() { pgrep -f "^$APP/Contents/MacOS/Tell .*$D"; }
finish() { mine | xargs kill -9 2>/dev/null; "$LS" -u "$APP" > /dev/null 2>&1; }      # and the Finder forgets the one in .build
trap finish EXIT
SECONDS=0
left() { [ $SECONDS -lt $MOST ]; }
start() { open -n -g -W "$APP" --stderr "$1/errors.txt" --args --home "$D/home" --check "$@" & opened=$!; }    # as a double-click does, in the background
over() { while kill -0 $opened 2>/dev/null; do left || return 1; sleep 0.05; done; }

bad=0
start "$D/one"
until [ -s "$D/one/end-me.txt" ]; do
  left || { echo "FAIL it took longer than $MOST s"; bad=1; break; }
  kill -0 $opened 2>/dev/null || { echo "FAIL the app ended by itself"; bad=1; break; }
  sleep 0.02
done
if [ $bad = 0 ]; then
  kill -TERM "$(cat "$D/one/end-me.txt")"
  over || { echo "FAIL it doesn't quit"; bad=1; }
  start "$D/two" --again; over || { echo "FAIL the second start took too long"; bad=1; }
fi
cat "$D"/*/results.txt > "$D/results.txt" 2>/dev/null; cat "$D/results.txt"
n=0
for name in "${NAMES[@]}"; do
  if grep -qE "^ok   $name(:|$)" "$D/results.txt"; then n=$((n + 1)); else bad=1; grep -q "^FAIL $name" "$D/results.txt" || echo "FAIL $name: it never ran"; fi
done
[ "$(grep -c . "$D/results.txt")" = ${#NAMES[@]} ] || { echo "FAIL not the ${#NAMES[@]} checks that are listed in window.sh"; bad=1; }
for e in "$D"/{one,two}/errors.txt; do [ ! -s "$e" ] || { bad=1; echo "FAIL who makes it is told:"; head -20 "$e"; }; done      # like a fault of typing.lua, which a person only sees as an empty list
.luas/bin/lua5.4 tests/shown.lua window "$D/one/shown.txt" || bad=1                       # the rows that were shown are those of Tell itself
[ "$before" = "$(ls -ldT "$HOME/Tell" "$HOME/Library/Application Support/Tell" 2>&1; ls -lATR "$HOME/Tell" "$HOME/Library/Application Support/Tell" 2>&1)" ] || { echo "FAIL the owner's own files changed"; bad=1; }
echo "window: $n of ${#NAMES[@]} ok in $SECONDS s. Pictures: $D/one"
[ $bad = 0 ] || { echo FAILED; exit 1; }
