#!/bin/bash
# from a Tell file to the headers of a plugin: plugin/make.lua on each Lua there is here, and plugin/lua.cmake, which builds the one that runs it. Some 15 s,
# and it needs the net once. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/../.." || exit 1
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; bad=0; n=0
for lua in .luas/bin/lua5.1 .luas/bin/lua5.4 lua5.5 luajit; do
  lua=$(command -v "$lua") || continue; n=$((n + 1)); mkdir -p "$D/a $n/out"                             # with a space, as in many a folder
  echo "$lua: $("$lua" plugin/tests/make.lua "$lua" "$D/a $n" 2>&1)" > "$D/said"; cat "$D/said"; grep -q ' checks, 0 failed$' "$D/said" || bad=1
done
[ $n -ge 2 ] || { echo "FAIL make: too few Luas are here. Run: bash tests/get-luas.sh"; bad=1; }

# the Lua it builds is the one the tests get, with the same sum
version=$(sed -nE 's/^ *set\(_tell_lua lua-([0-9.]+)\)$/\1/p' plugin/lua.cmake); sum=$(sed -nE 's/^ *set\(_tell_sum ([0-9a-f]{64})\)$/\1/p' plugin/lua.cmake)
[ -n "$version" ] && [ -n "$sum" ] && grep -q "^lua lua5.4 $version $sum\$" tests/get-luas.sh && echo "ok   the same Lua as in tests/get-luas.sh" || { echo "FAIL make: plugin/lua.cmake and tests/get-luas.sh have another Lua or sum"; bad=1; }
mkdir "$D/project"; cat > "$D/project/CMakeLists.txt" << END
cmake_minimum_required(VERSION 3.21)
project(one LANGUAGES CXX)
include("$PWD/plugin/lua.cmake")
add_custom_target(try ALL COMMAND "\${TELL_LUA_RUN}" -e "print('this is '.._VERSION)" DEPENDS \${TELL_LUA_NEEDS} VERBATIM)
END
export GSDF_CORE_FILE=/nonexistent/core.json
built() { rm -rf "$D/build"; cmake -S "$D/project" -B "$D/build" "$@" > "$D/said" 2>&1 && cmake --build "$D/build" >> "$D/said" 2>&1; }
said() { if grep -q "$2" "$D/said"; then echo "ok   $1"; else echo "FAIL make: $1"; tail -5 "$D/said"; bad=1; fi; }
built; said "a Lua of its own is built, and runs" "this is Lua 5.4"
built -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 -G "Unix Makefiles"; said "for both kinds of Mac, with make" "this is Lua 5.4"
built -DTELL_LUA="$PWD/.luas/bin/lua5.1"; said "the one of TELL_LUA" "this is Lua 5.1"
# a line that is dead: somebody takes the call and never says a word. And one that gives something else
mkdir "$D/other"; echo "not Lua" > "$D/other/lua-$version.tar.gz"
python3 -c 'import socket, time
s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(8); print(s.getsockname()[1], flush=True); time.sleep(120)' > "$D/port" & dead=$!
until [ -s "$D/port" ]; do sleep 0.05; done; from=$SECONDS
built -DTELL_LUA_FROM="http://127.0.0.1:$(cat "$D/port")" -DTELL_LUA_PATIENCE=1; said "a line that is dead is given up" "Lua can't be fetched from"; [ $((SECONDS - from)) -lt 20 ] && echo "ok   and soon" || { echo "FAIL make: that took $((SECONDS - from)) s"; bad=1; }; kill $dead; wait $dead 2> /dev/null
built -DTELL_LUA_FROM="file://$D/other"; said "another file isn't taken" "not the file we expected"
built -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_CXX_COMPILER_WORKS=1 -DCMAKE_OSX_ARCHITECTURES= ; said "for another system, one of this computer" "this is Lua"
built -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_CXX_COMPILER_WORKS=1 -DCMAKE_PROGRAM_PATH= -DTELL_LUA_NAMES=no-such-lua; said "for another system, and there is none" "Tell needs a Lua of this computer"
[ $bad = 0 ] && echo "make: all ok" || echo "make: FAILED"; exit $bad
