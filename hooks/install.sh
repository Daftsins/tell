#!/bin/bash
# links Tell's two hooks into the .git/hooks of this clone, so git runs them before each commit: bash hooks/install.sh
# If others are there it stops and changes nothing. Then it tries in a clone of its own whether git runs them, for git can be told of one folder of hooks
# for all repos (core.hooksPath), and that one has to go on to these.
top=$(cd "$(dirname "$0")/.." && pwd -P) && cd "$top" || exit 1
to=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)/hooks || exit 1
HOOKS=(pre-commit commit-msg)
for h in "${HOOKS[@]}"; do
  [ -e "$to/$h" ] || [ -L "$to/$h" ] || continue
  [ "$to/$h" -ef "hooks/$h" ] || { echo "Nothing was changed: there is another $h already, $to/$h. If this one takes its place, move it away and run this again."; exit 1; }
done
chmod +x "${HOOKS[@]/#/hooks/}" && mkdir -p "$to" || exit 1
for h in "${HOOKS[@]}"; do
  if [ "$to" = "$top/.git/hooks" ]; then ln -sfn "../../hooks/$h" "$to/$h"; else ln -sfn "$top/hooks/$h" "$to/$h"; fi || exit 1      # so the folder can be moved
done
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; git init -q "$D/try"; mkdir -p "$D/try/.git/hooks"
for h in "${HOOKS[@]}"; do printf '#!/bin/sh\n: > "%s/%s"\n' "$D" "$h" > "$D/try/.git/hooks/$h"; chmod +x "$D/try/.git/hooks/$h"; done
set -- -c user.name=try -c user.email=try@example.org -c commit.gpgsign=false
all=$(git config core.hooksPath) && set -- "$@" -c "core.hooksPath=$all"
git -C "$D/try" "$@" commit -q --allow-empty -m try > /dev/null 2>&1
for h in "${HOOKS[@]}"; do [ -e "$D/$h" ] || { echo "They are linked, but git doesn't run $h: the folder of hooks for all repos (${all:-none}) has to go on to .git/hooks/$h"; exit 1; }; done
echo "A commit with a private name in it is stopped here now."
[ -r "$HOME/.config/tell/private-names" ] || echo "The list is missing, and until it is there no commit goes through: ~/.config/tell/private-names, one name on each line."
