#!/bin/bash
# puts an app that is built into a folder of the person. One that is open keeps its text, quits and comes back.
#   bash shell/put.sh .build/NAME.app FOLDER
APP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; TO=$2; NAME=$(basename "$APP" .app)
stop() { echo "$NAME wasn't installed: $1"; exit 1; }
HERE="$TO/$NAME.app"; NEXT="$TO/.$NAME-new.app"; OLD="$TO/.$NAME-old.app"
mkdir -p "$TO" && rm -rf "$NEXT" "$OLD" && ditto "$APP" "$NEXT" && codesign -v "$NEXT" || stop "it couldn't be copied to $TO."
open_now() { pgrep -f "^$HERE/Contents/MacOS/$NAME"; }
was_open=$(open_now)
if [ -n "$was_open" ]; then                                          # it keeps the text and quits
  kill -TERM $was_open; for _ in {1..30}; do open_now > /dev/null || break; sleep 0.1; done
  if open_now > /dev/null; then rm -rf "$NEXT"; stop "the open $NAME doesn't quit. Quit it and do this again."; fi
fi
[ ! -e "$HERE" ] || mv "$HERE" "$OLD" || stop "the old one couldn't be moved away."
mv "$NEXT" "$HERE" || { [ ! -e "$OLD" ] || mv "$OLD" "$HERE"; stop "the new one couldn't be put in $TO. The old one is back."; }
rm -rf "$OLD"
LS=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LS" -u "$APP" > /dev/null 2>&1; "$LS" -f "$HERE"                   # so the Finder knows this one, not the one in .build
[ -z "$was_open" ] || open -g "$HERE"
echo "$NAME is in $TO"
