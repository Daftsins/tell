#!/bin/bash
# bash round.sh ROUND TASK...     from anywhere. Asks a new Claude for each task (tasks.md), at most four at a time, and keeps what came in
# roundN/NN/: answer.txt and did.txt (ask.sh), its mine.tell, and each file that it wrote or changed. Nobody gets a second try: it never writes
# over an answer. Each call is a line in asked.txt. One that brought no answer has the reason there, and may be asked again.
cd "$(dirname "$0")" || exit 1
HERE=$PWD
question() { awk -v n="$1" '/^### /{k=$2} k==n && /^> /{print substr($0, 3)}' tasks.md; }
given() {                                                            # what of Tell is in the folder from the start, besides mine.tell
  case $1 in
    13) echo apps/catch/{words.lua,program.tell,vocabulary.txt,REFERENCE.md} ;;
    14|15) echo tell.lua apps/library/{words.lua,words,vocabulary.txt,REFERENCE.md,WORDS.md,EXAMPLES.md} ;;
  esac
}
one() {
  local n=$1 round=$2 two to work code why f name
  two=$(printf %02d "$n"); to=$HERE/round$round/$two; work=$(mktemp -d)
  [ ! -f "tasks/$two.tell" ] || cp "tasks/$two.tell" "$work/mine.tell"
  for f in $(given "$n"); do mkdir -p "$work/$(dirname "$f")" && cp -R "../../$f" "$work/$f"; done
  why=$(question "$n" | bash ask.sh "$work" "$to" 2>&1); code=$?
  echo "$(date '+%Y-%m-%d %H:%M:%S')  round $round  task $two  $([ $code = 0 ] && echo answered || echo "nothing counts: ${why//$'\n'/ }")" >> asked.txt
  if [ $code = 0 ]; then
    [ ! -f "$work/mine.tell" ] || cp "$work/mine.tell" "$to/"
    # by its place in the folder of the app, or in the whole one if it stands in none
    while IFS= read -r f; do
      [ "$f" != mine.tell ] && ! cmp -s "$work/$f" "../../$f" || continue
      name=$(sed -E 's|^apps/[^/]+/||' <<< "$f"); mkdir -p "$to/$(dirname "$name")" && cp "$work/$f" "$to/$name"
    done < <(cd "$work" && find . -type f | sed 's|^\./||')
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
