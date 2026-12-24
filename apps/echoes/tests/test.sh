#!/bin/bash
# the sound without speakers: builds the core alone, hears it at three rates in pieces of four sizes, looks what is in it, and tries what the compiler
# must refuse. Ends with 1 if anything is wrong. Takes some 20 s.   bash apps/echoes/tests/test.sh
cd "$(dirname "$0")/../../.." || exit 1
LUA=.luas/bin/lua5.4; [ -x "$LUA" ] || { echo "Lua 5.4 is missing. Run: bash tests/get-luas.sh"; exit 1; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
MAC=apps/echoes/mac; HERE=apps/echoes/tests; HOW=(-std=c++20 -target arm64-apple-macosx13.0 -Wall -Wextra -Wfunction-effects -Werror)
said() { if [ "$2" = 0 ]; then echo "ok   $1"; else bad=1; echo "FAIL $1"; [ -z "$3" ] || head -${4:-12} "$3"; fi; }
build() { local to=$1; shift; xcrun clang++ "${HOW[@]}" "$@" $MAC/core.cpp $MAC/parts.cpp $HERE/sound.cpp -o "$D/$to" > "$D/$to.txt" 2>&1; }

build sound -O2 & a=$!
build careful -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined & b=$!
build threads -O1 -g -fsanitize=thread & c=$!
wait $a; said "it builds without a warning" $? "$D/sound.txt"; wait $b; said "and with a look at its memory" $? "$D/careful.txt"; wait $c; said "and with a look at its threads" $? "$D/threads.txt"

jobs=(); runs=()
run() { local name=$1; shift; perl -e 'alarm 100; exec @ARGV' "$@" > "$D/$name.out" 2>&1 & jobs+=($!); runs+=("$name"); }
for rate in 44100 48000 96000; do for block in 1 64 511 512; do run "$rate-$block" "$D/sound" $rate $block; done; done
run "low rates" "$D/sound" low
run "every byte and every sum is right" "$D/careful" 44100 511
run "two threads never touch the same" "$D/threads" threads
for i in "${!jobs[@]}"; do wait "${jobs[$i]}"; code=$?; f="$D/${runs[$i]}.out"; name=$(grep -E 'checks, [0-9]+ failed$' "$f"); said "${name:-${runs[$i]}}" $code "$f"; done

# a core that doesn't leave its state to the host while it rests: would the look at the threads see it?
mkdir "$D/racy" && cp $MAC/*.h $MAC/parts.cpp "$D/racy" && sed 's/if (state.load(std::memory_order_acquire) != RESTS)/if (plan)/' $MAC/core.cpp > "$D/racy/core.cpp"
! cmp -s $MAC/core.cpp "$D/racy/core.cpp" && xcrun clang++ "${HOW[@]}" -O1 -g -fsanitize=thread -I$MAC "$D"/racy/*.cpp $HERE/sound.cpp -o "$D/racy/threads" > "$D/racy.txt" 2>&1 &&
  { (TSAN_OPTIONS=halt_on_error=1 perl -e 'alarm 20; exec @ARGV' "$D/racy/threads" threads > "$D/racy.out" 2>&1; true) 2> /dev/null; grep -q "data race" "$D/racy.out"; }; said "and two that do are seen" $? "$D/racy.txt"

# the table of the parts stands in mac/parts.cpp, and what a person reads of it in words.lua: they have to say the same
"$D/sound" facts | sort > "$D/core"; "$LUA" $HERE/facts.lua | sort > "$D/words"
diff "$D/core" "$D/words" > "$D/facts"; said "the parts and the words say the same" $? "$D/facts"

# by construction: nothing of Tell, Lua or this Mac's own languages is in the core
for f in core parts; do xcrun clang++ "${HOW[@]}" -O2 -c $MAC/$f.cpp -o "$D/$f.o" || bad=1; done
nm "$D/core.o" "$D/parts.o" | grep -iE 'lua_|luaL_|objc_|OBJC|swift|dispatch_|pthread_mutex' > "$D/names"; [ ! -s "$D/names" ]; said "the core knows no Lua, no Swift, no Objective-C and no lock" $? "$D/names"
echo 'extern "C" void objc_msgSend(); void f() { objc_msgSend(); }' | xcrun clang++ -x c++ -c - -o "$D/x.o"; nm "$D/x.o" | grep -q objc_; said "and that would be seen" $?

# what may not stand on the audio thread is refused, wherever it stands
refused() {                                                          # what it is, the file, a line of it, what goes before that line
  sed "s|^\( *\)$3|\1$4 &|" $MAC/$2 > "$D/broken-$2"; cmp -s $MAC/$2 "$D/broken-$2" && { said "$1: there is no line \`$3\` any more" 1; return; }
  xcrun clang++ "${HOW[@]}" -I$MAC -fsyntax-only "$D/broken-$2" > "$D/refused" 2>&1; [ $? -ne 0 ] && grep -q "Wfunction-effects" "$D/refused"; said "the compiler refuses $1" $? "$D/refused"
}
refused "malloc in a part" parts.cpp 'slide.now = slide.goal;' 'std::free(std::malloc(8));'
refused "a list that grows in a part" parts.cpp 'slide.now = slide.goal;' 'ring.push_back(0);'
refused "malloc in the core" core.cpp 'if (at < cross) at++;' 'std::free(std::malloc(8));'
refused "a log in the core" core.cpp 'if (at < cross) at++;' 'std::puts("x");'
[ $bad = 0 ] || { echo FAILED; exit 1; }
echo "echoes: all ok in $SECONDS s"
