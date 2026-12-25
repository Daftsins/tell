#!/bin/bash
# puts the Luas the tests need and this Mac may not have in .luas/bin, one to build into an app in .luas/lua5.4, and the one for a web browser in .luas/web. Nothing is installed on the system.
set -e
cd "$(dirname "$0")/.."
BIN="$PWD/.luas/bin"; mkdir -p "$BIN"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

fetch() {                                                            # name, address, sha256: a checked download in its own folder
  mkdir -p "$W/$1"
  curl -sSfL --retry 3 --connect-timeout 20 --speed-limit 1 --speed-time 20 -o "$W/$1/archive" "$2"
  local got; got=$(shasum -a 256 "$W/$1/archive" | cut -d' ' -f1)
  if [ "$got" != "$3" ]; then echo "$2 is not the file we expected, so it wasn't opened. Its sum is $got"; exit 1; fi
}
lua() {                                                              # name, version, sha256 (both on https://www.lua.org/ftp/)
  if [ -x "$BIN/$1" ]; then echo "$1 is here already"; return; fi
  fetch "$1" "https://www.lua.org/ftp/lua-$2.tar.gz" "$3"
  tar -xzf "$W/$1/archive" -C "$W/$1"
  make -s -C "$W/$1/lua-$2" posix CC=cc
  cp "$W/$1/lua-$2/src/lua" "$BIN/$1"; echo "$1 is ready"
}
lua lua5.1 5.1.5 2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333
lua lua5.4 5.4.9 2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6

LIB="$PWD/.luas/lua5.4"                                              # that Lua to build into an app: the window of apps/sound plays with it (shell/build.sh)
if [ "$(uname)" != Darwin ]; then :
elif [ -f "$LIB/liblua.a" ] && [ -f "$LIB/lua.hpp" ]; then echo "Lua 5.4 to build in is here already"
else
  fetch lib https://www.lua.org/ftp/lua-5.4.9.tar.gz 2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6
  tar -xzf "$W/lib/archive" -C "$W/lib"; S="$W/lib/lua-5.4.9/src"
  # posix: with it Lua's own calls use _setjmp, and the usual setjmp of a Mac asks the system each time, which an audio thread may not
  make -s -C "$S" liblua.a CC="cc -arch arm64 -mmacosx-version-min=13.0" SYSCFLAGS=-DLUA_USE_POSIX
  mkdir -p "$LIB"; cp "$S"/{lua.h,luaconf.h,lualib.h,lauxlib.h,lua.hpp} "$LIB/"; cp "$S/liblua.a" "$LIB/"; echo "Lua 5.4 to build in is ready"
fi

if [ -x "$BIN/luau" ]; then echo "luau is here already"
elif [ "$(uname)" != Darwin ]; then echo "This only knows the Mac's Luau. Put luau in $BIN by hand."; exit 1
else                                                                 # the sum is the digest GitHub's release API gives
  fetch luau https://github.com/luau-lang/luau/releases/download/0.751/luau-macos.zip 446153455a46a700fd7edecb3b73df98e773735d4fb8fee7bc50c6af308d7091
  unzip -q "$W/luau/archive" luau -d "$W/luau"
  cp "$W/luau/luau" "$BIN/luau"; chmod +x "$BIN/luau"; echo "luau is ready"
fi

WEB="$PWD/.luas/web"                                                 # wasmoon: Lua from lua.org, compiled for browsers. For the tests only, Tell has nothing of it in it
if [ -f "$WEB/wasmoon.js" ] && [ -f "$WEB/lua.js" ] && [ -f "$WEB/LICENSE" ] && [ -f "$WEB/NOTE.txt" ]; then echo "the Lua for a web browser is here already"
else                                                                 # the sum is that of the file whose sha512 npm gives
  fetch wasmoon https://registry.npmjs.org/wasmoon/-/wasmoon-1.16.0.tgz 7a07cb6d39af10911fabd50740833477b18b47b6f03148f15218edf474c8af56
  tar -xzf "$W/wasmoon/archive" -C "$W/wasmoon"
  P="$W/wasmoon/package"; mkdir -p "$WEB"
  cp "$P/dist/index.js" "$WEB/wasmoon.js"; cp "$P/LICENSE" "$WEB/LICENSE"
  # a page that was opened from a file may not read another file, only load scripts: so the wasm comes in one
  { printf 'const LUA_WASM = "data:application/wasm;base64,'; base64 < "$P/dist/glue.wasm" | tr -d '\n'; echo '"'; } > "$WEB/lua.js"
  cat > "$WEB/NOTE.txt" << 'END'
wasmoon 1.16.0, from https://registry.npmjs.org/wasmoon/-/wasmoon-1.16.0.tgz
sha256 7a07cb6d39af10911fabd50740833477b18b47b6f03148f15218edf474c8af56
Its source: https://github.com/ceifa/wasmoon, commit 87c783a. MIT, see LICENSE.
In it is Lua 5.4 from https://www.lua.org. MIT too.
wasmoon.js is its dist/index.js, unchanged. lua.js holds its dist/glue.wasm.
For the tests of Tell only.
END
  echo "the Lua for a web browser is ready"
fi
