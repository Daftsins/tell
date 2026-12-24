#!/bin/bash
# bash write.sh <round> <writer> <first task> <last task>     from apps/window/tests/fresh/
# One new Claude gets the two pages and its tasks, writes, and its answer is kept as it came. Then each program is cut out of it.
cd "$(dirname "$0")" || exit 1
R=round$1; mkdir -p "$R"; to="$R/writer$2.txt"
[ ! -e "$to" ] || { echo "$to is there: nobody gets a second try" >&2; exit 1; }
{ cat ../../../../CARD.md; echo; cat ../../WORDS.md; echo; echo "# The tasks"; echo
  awk -v round="$1" -v a="$3" -v b="$4" '/^## Round /{r=$3} /^### /{n=$2} /^> / && r==round && n>=a && n<=b {print n ". " substr($0, 3)}' tasks.md; echo
  echo 'Write each program in Tell. Put `=== number` on a line above each program and nothing else around it.'; } > "$R/writer$2-asked.txt"
bash ask.sh "$(mktemp -d)/new" "You write small programs in Tell. All you know of Tell is on the two pages you get." < "$R/writer$2-asked.txt" > "$to"
awk -v d="$R" '/^=== *[0-9]+ *$/{gsub(/[^0-9]/, ""); f=sprintf("%s/%02d.tell", d, $0); printf "" > f; next} f && !/^```/{print > f}' "$to"
