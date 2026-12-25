#!/bin/bash
# Does GSDF hand the example over to be tuned, keep a person's line, and wait with the release for their yes? With the gsdf of ../GSDF and the commands of its
# plugin preset, in a copy of the example outside of this repo and with a home of its own, so nothing goes into your plugin folders. A minute.
# Ends with 1 if anything is wrong. Lua comes from lua.org, so it needs the net.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
G=$(cd ../GSDF 2> /dev/null && pwd) || { echo "GSDF is missing. It belongs beside Tell: ../GSDF"; exit 1; }
release && host || exit 1                                            # only to listen to what comes out
D=$(mktemp -d) || exit 1; D=$(cd "$D" && pwd -P); trap 'rm -rf "$D"' EXIT; TOP=$PWD; LUA="$TOP/$LUA"
export HOME="$D/home" CMAKE_BUILD_PARALLEL_LEVEL=$CPUS PATH="$D/bin:$PATH"; mkdir "$HOME" "$D/bin"; ln -s "$G/bin/gsdf" "$D/bin/gsdf"; command -v ninja > /dev/null && export CMAKE_GENERATOR=Ninja
mkdir "$D/tell"; rsync -a --exclude '/.*' --exclude /plugin/example/build ./ "$D/tell/"; ln -s "$(cd ../gsdf-sdk && pwd)" "$D/gsdf-sdk"
"$LUA" "$HERE/input.lua" 48000 "$D/in" || exit 1
cd "$D/tell/plugin/example" && P=".plan""ning" && mkdir "$P" && echo '{}' > "$P/config.json" || exit 1; FILE="$PWD/src/sound.tell"
is "this is the gsdf beside Tell, and it asks about this project" "$(readlink "$(command -v gsdf)")" "$G/bin/gsdf"
for k in rebuild release; do
  c=$("$LUA" - "$G/.claude/skills/gsdf-templates/presets/plugin/config.json" $k <<< 'for l in io.lines(arg[1]) do local v = l:match("^%s*\"" .. arg[2] .. "\": \"(.*)\",?$") if v then print((v:gsub("\\(.)", "%1"))) end end')
  is "the preset has a command for $k" "$(echo "$c" | grep -c 'cmake --build .* && gsdf kit install')" 1; gsdf cfg $k "$c" > /dev/null || fail "gsdf cfg $k"
done
gsdf cfg tune src/sound.tell > /dev/null || fail "gsdf cfg tune"
P="$HOME/Library/Audio/Plug-Ins"; plugin() { find "$P" -name "${1:-SmallEcho.clap}" 2> /dev/null | head -1; }
play() { "$HOST" play "$(plugin "$2")" 48000 512 2 "$D/in" none "$D/$1" || bad=1; }
hook() {                                                             # what Claude Code does before an edit: old text, new text
  "$LUA" - "$PWD" "$FILE" "$1" "$2" <<< 'print(("{\"cwd\": %q, \"tool_name\": \"Edit\", \"tool_input\": {\"file_path\": %q, \"old_string\": %q, \"new_string\": %q}}"):format(arg[1], arg[2], arg[3], arg[4]))' | gsdf hook tune 2>&1; }

said=$(gsdf rebuild 2>&1); is "gsdf rebuild" "$? $(echo "$said" | tail -1 | cut -d: -f1)" "0 ready to tune"
is "the tuning build is installed" "$(LC_ALL=C grep -c 'tuning build, not for giving away' "$(plugin)/Contents/MacOS/SmallEcho" 2> /dev/null)" 1
said=$(gsdf rebuild --release 2>&1); is "a release without a yes" "$? $(echo "$said" | grep -c '^no release: nobody said yes') $(ls -d build 2> /dev/null)" "1 1 "

# a person changes a line, in another editor
play before; sed -i '' 's/^  sound += darker \* amount$/  sound += darker * amount * 2/' "$FILE"; play tuned
cmp -s "$D/before" "$D/tuned" && fail "the change isn't heard" || ok "the change is heard"
said=$(hook "sound += darker * amount * 2" "sound += darker"); is "an edit of their line is stopped" "$? $(echo "$said" | grep -cF 'The person changed this line: `sound += darker * amount * 2`. Ask them first.')" "2 1"
said=$(hook "tapeloop = memory 1s" "tapeloop = memory 2s"); is "one of another line isn't" "$? $said" "0 "
said=$(gsdf rebuild --release 2>&1); is "still no release" "$? $(echo "$said" | grep -c '^no release')" "1 1"
is "their yes" "$(gsdf tune yes > /dev/null 2>&1; echo $?)" 0; cp "$FILE" "$D/agreed"
said=$(gsdf rebuild --release 2>&1); is "and now the release" "$? $(echo "$said" | grep -c 'no release')" "0 0"
is "it is the release that is installed" "$(LC_ALL=C grep -c 'tuning build, not for giving away' "$(plugin)/Contents/MacOS/SmallEcho")" 0
for f in "${FORMATS[@]}"; do play release "$f"; cmp -s "$D/tuned" "$D/release" && ok "$f: the bits that were tuned" || fail "$f: another sound than the one that was tuned"; done
said=$(gsdf rebuild 2>&1); is "the next round" "$? $(echo "$said" | tail -1 | cut -d: -f1)" "0 ready to tune"
is "it begins with that same file" "$(cmp "$D/agreed" "$FILE" && echo same)" same; play next; cmp -s "$D/tuned" "$D/next" && ok "and that same sound" || fail "it begins with another sound"
said=$(hook "sound += darker * amount * 2" "sound += darker"); is "and the line is still theirs" "$?" 2
[ $bad = 0 ] && echo "plugin stop: all ok in $SECONDS s" || echo "plugin stop: FAILED"; exit $bad
