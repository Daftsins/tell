#!/bin/bash
# builds an example with a window and lets it try itself: the window around it (opens, saves, starts over, quits), and then what its own view checks. Ends with 1 if
# anything is wrong. Nothing of the owner's is touched: its program goes to a new folder.   bash shell/tests/shell.sh [NAME]     without a name: blank
NAME=${1:-blank}; MOST=60                                            # seconds for all of it
NAMES=("opens" "a right save takes over" "a wrong save keeps the old one, and shows the line" "a save from outside" "both changed it, and nothing is lost" "cmd-S right after somebody else's save"
  "opened again after somebody else's save" "starts over" "a save waits while it is busy" "a wrong save after it stopped by itself" "and a right one begins" "a remark beside its line" "the words that fit come, and tab takes one" "escape gives the keys to the other side" "quits and keeps the text")
cd "$(dirname "$0")/../.." || exit 1
bash shell/build.sh "$NAME" || exit 1
APP="$PWD/.build/$NAME.app"; LS=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
D=$(mktemp -d "${TMPDIR:-/tmp}/tell-$NAME.XXXXXX"); D=$(cd "$D" && pwd -P); mkdir "$D/home"
theirs() { ls -lATR "$HOME/Tell examples" "$HOME/Library/Application Support/Tell examples" 2>&1; }
before=$(theirs)
finish() { pgrep -f "^$APP/Contents/MacOS/$NAME .*$D" | xargs kill -9 2>/dev/null; "$LS" -u "$APP" > /dev/null 2>&1; }      # and the Finder forgets the one in .build
trap finish EXIT
SECONDS=0; bad=0
open -n -g -W "$APP" --stderr "$D/errors.txt" --args --home "$D/home" --check "$D" & opened=$!      # as a double-click does, in the background
until [ -s "$D/end-me.txt" ]; do
  [ $SECONDS -lt $MOST ] || { echo "FAIL it took longer than $MOST s"; bad=1; break; }
  kill -0 $opened 2>/dev/null || { echo "FAIL the app ended by itself"; bad=1; break; }
  sleep 0.05
done
if [ $bad = 0 ]; then
  kill -TERM "$(cat "$D/end-me.txt")"; for _ in {1..60}; do kill -0 $opened 2>/dev/null || break; sleep 0.05; done
  if kill -0 $opened 2>/dev/null; then echo "FAIL quits and keeps the text: it doesn't quit"
  elif tail -1 "$D/home/support/unsaved/$NAME.tell" 2>/dev/null | grep -qx -- '-- not saved'; then echo "ok   quits and keeps the text"
  else echo "FAIL quits and keeps the text: what wasn't saved is gone"; fi >> "$D/results.txt"
fi
cat "$D/results.txt" 2>/dev/null
grep -q '^FAIL' "$D/results.txt" && bad=1
for name in "${NAMES[@]}"; do grep -qxF "ok   $name" "$D/results.txt" || { bad=1; grep -qF "FAIL $name" "$D/results.txt" || echo "FAIL $name: it never ran"; }; done
.luas/bin/lua5.4 tests/shown.lua "$NAME" "$D/shown.txt" $([ -d "apps/$NAME" ] || echo "shell/tests/$NAME") || bad=1                      # the rows that were shown are those of Tell itself
[ ! -s "$D/errors.txt" ] || { bad=1; echo "FAIL who makes it is told:"; head -20 "$D/errors.txt"; }
[ "$before" = "$(theirs)" ] || { bad=1; echo "FAIL the owner's own files changed"; }
echo "$NAME: $(grep -c '^ok' "$D/results.txt") ok in $SECONDS s. Pictures: $D"
[ $bad = 0 ] || { echo FAILED; exit 1; }
