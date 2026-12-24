#!/bin/bash
# bash ask.sh <new folder> <system text>     asks a Claude that has nothing but what comes in here: no tools, no files, no memory, no
# CLAUDE.md. The question comes in, the answer goes out. All asking for fresh/ goes through this, so nobody gets more than it says.
# 300 s is far more than an answer takes; only a hang gets there.
[ -n "$2" ] || { echo "bash ask.sh <new folder> <system text>" >&2; exit 1; }
[ -z "$(ls -A "$1" 2>/dev/null)" ] || { echo "$1 has to be new, or empty" >&2; exit 1; }
mkdir -p "$1" && cd "$1" || exit 1
exec perl -e 'alarm 300; exec @ARGV' claude -p --restricted --safe-mode --tools "" --strict-mcp-config --disable-slash-commands \
  --no-session-persistence --model opus --system-prompt "$2"
