#!/bin/bash
# builds and installs all a person opens: Tell itself into ~/Applications, and every example (an app with a program.tell) into "Tell examples" there, with recordings of the sounds beside them.
cd "$(dirname "$0")" || exit 1
TO="$HOME/Applications/Tell examples"
bash apps/window/mac/build.sh install || exit 1
for f in apps/*/program.tell; do
  [ -f "$f" ] || continue
  NAME=$(basename "$(dirname "$f")")
  if [ -f "apps/$NAME/terminal" ]; then bash shell/command.sh "$NAME" "$TO" || exit 1
  else bash shell/build.sh "$NAME" && bash shell/put.sh ".build/$NAME.app" "$TO" || exit 1; fi
done
bash apps/sound/listen.sh "$TO/Sound recordings" || [ $? = 2 ] || exit 1    # 2: there is no C++ compiler here, and it said so
