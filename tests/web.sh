#!/bin/bash
# one part of the tests in a web browser, in the folder bundle.lua made. Says what the page says, and ends with 0 only if nothing failed.
#   bash tests/web.sh BUNDLE main|long|longest|chance|hosted|slips [apps/NAME]
# Chrome is $CHROME, or the one that is here. It gets a new empty profile, so nobody's own is touched, and no network.
cd "$(dirname "$0")/.." || exit 1
BUNDLE=$1; PART=$2; ONLY=$3
LIMIT=160                                                            # seconds: ten times the slowest part, `main`, 16.0 s with all four side by side (M4 Pro, Chrome 159, 2026-12-24)
# Milliseconds of the page's own clock, which jumps ahead while nothing goes on: only so does Chrome wait for the page before it says what is in it.
BUDGET=1000000                                                       # six times LIMIT, so it never is what ends a page that works
[ -f "$BUNDLE/files.js" ] && [ -n "$PART" ] || { echo "Which part, and where is the bundle? bash tests/web.sh BUNDLE main"; exit 1; }
BUNDLE=$(cd "$BUNDLE" && pwd)
found=
for c in "$CHROME" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" google-chrome chromium; do
  [ -n "$c" ] && found=$(command -v "$c") && break
  [ -z "$c" ] || [ "$c" != "$CHROME" ] || { echo "There is no Chrome at $CHROME, where \$CHROME says."; exit 1; }
done
[ -n "$found" ] || { echo "Chrome is missing, so the tests can't say anything about web browsers. Get it from https://www.google.com/chrome, or say where one is: CHROME=... bash tests/all.sh"; exit 1; }

D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; mkdir "$D/page"
cp tests/web.html "$D/page/" && ln -s "$PWD/.luas/web/wasmoon.js" "$PWD/.luas/web/lua.js" "$BUNDLE/files.js" "$D/page/" || exit 1
# Chrome is many processes: they get a group of their own, and all of it ends when the time is up or somebody stops this
perl -e 'my $most = shift; my $pid = fork; if (!$pid) { setpgrp; exec @ARGV; exit 127 }
  sub over { kill "KILL", -$pid; exit shift } $SIG{ALRM} = sub { over(142) }; $SIG{INT} = $SIG{TERM} = sub { over(1) };
  alarm $most; waitpid $pid, 0; exit($? >> 8 || $? & 127)' "$LIMIT" "$found" --headless --user-data-dir="$D/profile" --no-first-run \
  --disable-background-networking --disable-component-update --disable-sync --use-mock-keychain \
  --virtual-time-budget=$BUDGET --dump-dom "file://$D/page/web.html#$PART${ONLY:+,$ONLY}" > "$D/dom" 2> "$D/noise"
code=$?
perl -0777 -ne 'if (/<pre>(.*?)<\/pre>/s) { $_ = $1; s/&nbsp;/\xc2\xa0/g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/&/g; print "$_\n" }' "$D/dom" > "$D/said"
if [ -s "$D/said" ]; then
  sed "1s/^on /on $("$found" --version | sed 's/ *$//'), /" "$D/said"
  [ $code = 0 ] || { echo "The page came, but Chrome ended with $code:"; tail -5 "$D/noise"; echo "$PART: Chrome ended with $code"; }
elif [ $code = 142 ]; then echo "The page didn't end in $LIMIT s."
else echo "Chrome gave no page (exit $code):"; tail -5 "$D/noise"; fi
[ $code = 0 ] && tail -1 "$D/said" | grep -qE "^$PART: [0-9]+ checks, 0 failed\$"
