# What test.sh and release.sh both need. From the top folder: . apps/sound/tests/build.sh
LUA=.luas/bin/lua5.4; HERE=apps/sound/tests; CPUS=$(sysctl -n hw.ncpu 2> /dev/null || echo 4)
[ -x "$LUA" ] || { echo "Lua 5.4 is missing. Run: bash tests/get-luas.sh"; exit 1; }
at_once() { while [ "$(jobs -rp | wc -l)" -ge "$CPUS" ]; do sleep 0.02; done; "$@" & }    # beside the others, and never more than there are cores. Then: wait
name_of() { basename "$1" .tell | LC_ALL=C sed 's/[^A-Za-z0-9]/_/g'; }                     # what a program is called in the files and lines of the tests
struct_of() { sed -n 's/^struct \(.*\) {$/\1/p' "$1"; }                                    # what `tell sound` called it in a header
headers() {                                                          # the header of each program, into that folder
  local to=$1 f; shift; mkdir -p "$to" || return 1
  for f in "$@"; do ./tell sound "$f" "$to/$(name_of "$f").h" > /dev/null || return 1; done
}
programs() {                                                         # all that play.cpp includes, into that folder: programs.h, and sound/ with a header of each program
  local to=$1 f n names=(); shift; mkdir -p "$to" || return 1; for f in "$@"; do names+=("$(name_of "$f")"); done
  # tiny: numbers that a processor may take for 0 are heard in it. None of the others hears a difference then
  printf 'every sample\n  sound = sound * 10 ^ 155 * 10 ^ 155\n' > "$to/tiny.tell"
  headers "$to/sound" "$@" "$to/tiny.tell" || return 1
  { for n in "${names[@]}" tiny; do echo "#include \"sound/$n.h\""; done
    printf '#define PROGRAMS(X)'; for n in "${names[@]}"; do printf ' X(%s, "%s")' "$(struct_of "$to/sound/$n.h")" "$n"; done
    printf '\n#define EXTRA(X) X(%s, "tiny")\n' "$(struct_of "$to/sound/tiny.h")"; } > "$to/programs.h"
}
windows_compiler() {                                                 # the one there is for Windows, or nothing
  if command -v x86_64-w64-mingw32-g++ > /dev/null; then echo x86_64-w64-mingw32-g++
  elif command -v zig > /dev/null; then echo "zig c++ -target x86_64-windows-gnu"; fi
}
