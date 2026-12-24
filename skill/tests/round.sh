#!/bin/bash
# bash round.sh ROUND TASK...     from anywhere. Asks a new Claude for each task (tasks.md), at most four at a time, and keeps what came in
# roundN/NN/: answer.txt and did.txt (ask.sh), and its mine.tell, or words.lua and clouds.tell. Nobody gets a second try: it never writes
# over an answer. Each call is a line in asked.txt. One that brought no answer has the reason there, and may be asked again.
cd "$(dirname "$0")" || exit 1
HERE=$PWD
question() { awk -v n="$1" '/^### /{k=$2} k==n && /^> /{print substr($0, 3)}' tasks.md; }
one() {
  local n=$1 round=$2 two to work code why f
  two=$(printf %02d "$n"); to=$HERE/round$round/$two; work=$(mktemp -d)
  [ ! -f "tasks/$two.tell" ] || cp "tasks/$two.tell" "$work/mine.tell"
  if [ "$n" = 13 ]; then mkdir -p "$work/apps/catch" && cp ../../apps/catch/{words.lua,program.tell,vocabulary.txt,REFERENCE.md} "$work/apps/catch/"; fi
  why=$(question "$n" | bash ask.sh "$work" "$to" 2>&1); code=$?
  echo "$(date '+%Y-%m-%d %H:%M:%S')  round $round  task $two  $([ $code = 0 ] && echo answered || echo "nothing counts: ${why//$'\n'/ }")" >> asked.txt
  if [ $code = 0 ]; then
    [ ! -f "$work/mine.tell" ] || cp "$work/mine.tell" "$to/"
    if [ "$n" = 13 ]; then
      cp "$work/apps/catch/words.lua" "$to/"
      f=$(find "$work" -name clouds.tell | head -1); [ -z "$f" ] || cp "$f" "$to/clouds.tell"
    fi
  fi
  rm -rf "$work"; echo "$two: $([ $code = 0 ] && echo answered || echo "nothing: $why")"
}
if [ "$1" = one ]; then one "$3" "$2"; exit; fi
round=$1; shift
[ -n "$round" ] && [ $# -gt 0 ] || { echo "bash round.sh ROUND TASK..." >&2; exit 1; }
for n in "$@"; do
  [ -n "$(question "$n")" ] || { echo "there is no task $n" >&2; exit 1; }
  [ ! -e "round$round/$(printf %02d "$n")" ] || { echo "round$round/$(printf %02d "$n") is there: nobody gets a second try" >&2; exit 1; }
done
mkdir -p "round$round"
printf '%s\n' "$@" | xargs -P 4 -n 1 bash "$HERE/round.sh" one "$round"
