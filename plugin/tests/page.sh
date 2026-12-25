#!/bin/bash
# Does plugin/README.md lead from an empty folder to a plugin? Types every command that stands on it between ```sh and ```, in the order of the page, in an empty
# folder and with an empty home. Three minutes. Ends with 1 if anything is wrong. Lua comes from lua.org, as the page says, so it needs the net.
# Only the two addresses lead elsewhere: to clones of Tell and of the SDK as their files are now, committed or not. The commands themselves stay as they are.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
release && host || exit 1                                            # only to listen to what the page makes
TOP=$PWD; LUA="$TOP/$LUA"; PAGE="$TOP/plugin/README.md"; D=$(mktemp -d) || exit 1; D=$(cd "$D" && pwd -P)
trap 'x=$?; [ $x = 0 ] || [ $bad = 1 ] || { echo "a command of the page failed:"; tail -25 "$(ls -t "$D/said "* | head -1)"; }; rm -rf "$D"' EXIT
export HOME="$D/home" GIT_CONFIG_GLOBAL="$D/home/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir "$HOME" "$D/github" "$D/empty"; unset CMAKE_GENERATOR
git config --global user.name try; git config --global user.email try@example.org; git config --global advice.detachedHead false; git config --global "url.file://$D/github/.insteadOf" https://github.com/Daftsins/
published() {                                                        # a repo as it is now, but the planning, under the name it has there
  local to="$D/github/$2.git"; mkdir "$to"
  ( cd "$1" && git ls-files -z -co --exclude-standard | while IFS= read -r -d '' f; do case $f in .plan''ning/*) ;; *) { [ -e "$f" ] || [ -L "$f" ]; } && printf '%s\0' "$f";; esac; done | rsync -a --from0 --files-from=- ./ "$to/" ) &&
    git -C "$to" init -q && git -C "$to" add -A && git -C "$to" commit -qm "as it is now"
}
published . tell && published ../gsdf-sdk gsdf-sdk || exit 1
version=$(sed -nE 's/^#define GSDF_SDK_VERSION_STRING "([^"]*)".*/\1/p' "$SDK/include/gsdf/version.h"); git -C "$D/github/gsdf-sdk.git" tag "v$version"

# ---------------------------------------------------------------- the commands of the page, one block after the other, in one shell
awk -v to="$D/block " '/^```sh$/ { n++; f = to n; next } /^```$/ { f = "" } f { print > f }' "$PAGE"
is "blocks of commands on the page" "$(ls "$D/block "* | wc -l | tr -d ' ')" 7
type_in() { local n; for n in "$@"; do set -e; . "$D/block $n" > "$D/said $n" 2>&1; set +e; done; }      # the first command that fails ends it all
cd "$D/empty" || exit 1
type_in 1 2 3
made() { local n=0 f; for f in "${@:2}"; do [ -e "$1/$f" ] && n=$((n + 1)); done; echo $n; }
P="$HOME/Library/Audio/Plug-Ins"; is "the three are where a DAW looks" "$(made "$P" "CLAP/${FORMATS[0]}" "VST3/${FORMATS[1]}" "Components/${FORMATS[2]}")" 3
( cd "$TOP" && "$LUA" "$HERE/input.lua" 48000 "$D/in" ) || exit 1
play() { "$HOST" play "$1" 48000 512 2 "$D/in" gap@0=50,again@0=80 "$D/$2" || bad=1; }      # with a short gap: `warm`, which a core may bring, is only in what comes the second time
play "$P/CLAP/${FORMATS[0]}" before
cp src/sound.tell "$D/first"; sed -i '' '/^  sound += /s/\* amount/* amount * 2/' src/sound.tell; is "the change that the page asks for" "$(diff "$D/first" src/sound.tell | grep -c '^>   sound += darker \* amount \* 2$')" 1
play "$P/CLAP/${FORMATS[0]}" tuned; cmp -s "$D/before" "$D/tuned" && fail "it isn't heard" || ok "it is heard, without building again"
sed 's/^  sound += darker/  sound += darkre/' src/sound.tell > "$D/wrong.tell"; mkdir "$D/out"
is "the mistake on the page is what Tell says" "$("$LUA" "$TOP/plugin/make.lua" "$D/wrong.tell" src/settings.txt "$D/out" --parts parts 2>&1 | sed 's/^[^:]*:[0-9]*: //')" "$(sed -n 's/^      \(There is no .*\)/\1/p' "$PAGE")"
type_in 4
is "the release, as the page names it" "$(made build/release "${FORMATS[@]}" SmallEchoApp)" 4
for f in "${FORMATS[@]}"; do play "$PWD/build/release/$f" release; cmp -s "$D/tuned" "$D/release" && ok "$f: the bits that were tuned" || fail "$f: another sound"; done
is "it is for both kinds of Mac" "$(lipo -archs build/release/SmallEcho.clap/Contents/MacOS/SmallEcho | tr ' ' '\n' | sort | paste -sd ' ' -)" "arm64 x86_64"
is "the licences are inside" "$(ls build/release/SmallEcho.clap/Contents/Resources/licences | grep -c .)" 4

# ---------------------------------------------------------------- one of one's own, with the names in the table
type_in 5
grep -E '^\| `' "$PAGE" | sed -E 's/^\| `([^`]*)` \| `([^`]*)`.*/\1	\2/' > "$D/names"; is "names in the table" "$(grep -c . "$D/names")" 7
for f in my-delay/CMakeLists.txt my-delay/src/plugin.cpp my-delay/src/sound.tell my-delay/parts/words.lua; do NAMES="$D/names" perl -i -pe 'BEGIN { open my $h, "<", $ENV{NAMES}; while (<$h>) { chomp; push @n, [split /\t/] } } for my $n (@n) { s/\Q$n->[0]\E/$n->[1]/g }' "$f"; done
type_in 6
is "nothing in it is called like the example" "$(grep -rilE 'small ?echo|smec' my-delay/CMakeLists.txt my-delay/src my-delay/parts)" ""
is "it is a plugin of its own" "$(made my-delay/build/tuning MyDelay.clap MyDelayVST3.vst3 MyDelayAU.component MyDelayApp) $(plutil -extract CFBundleIdentifier raw my-delay/build/tuning/MyDelayAU.component/Contents/Info.plist | grep -c mydelay)" "4 1"
is "its settings.txt has begun" "$(grep -cE '^(gap|again|bright|amount) ' my-delay/src/settings.txt)" 4
type_in 7
play "$PWD/with-a-core/SmallEcho.clap" core; [ -s "$D/core" ] && ! cmp -s "$D/core" "$D/release" && ok "with the made-up core it sounds otherwise" || fail "the made-up core isn't heard"
[ $bad = 0 ] && echo "plugin page: all ok in $SECONDS s" || echo "plugin page: FAILED"; exit $bad
