# sourced from the top folder: finds every Lua the tests run on, by asking each what it is. One missing stops everything.
ASK=$(mktemp -d); echo 'print(_VERSION .. (type(jit) == "table" and " jit" or ""))' > "$ASK/ask.lua"   # Luau has no -e
find_lua() {                                                         # variable, what it must answer, its name for people, commands
  local var=$1 is=$2 name=$3 c found=; shift 3
  for c in "$PWD/.luas/bin/$1" "$@"; do
    c=$(command -v "$c") && { found=$c; break; }
  done
  if [ -z "$found" ] || [ "$("$found" "$ASK/ask.lua" 2>/dev/null)" != "$is" ]; then
    local get="bash tests/get-luas.sh"
    case $var in LUA55) get="brew install lua";; LUAJIT) get="brew install luajit";; esac
    echo "$name is missing, so the tests can't say anything about it. Run: $get"; rm -r "$ASK"; exit 1
  fi
  printf -v "$var" %s "$found"
}
find_lua LUA51 "Lua 5.1" "Lua 5.1" lua5.1
find_lua LUA54 "Lua 5.4" "Lua 5.4" lua5.4
find_lua LUA55 "Lua 5.5" "Lua 5.5" lua5.5 lua
find_lua LUAJIT "Lua 5.1 jit" LuaJIT luajit
find_lua LUAU "Luau" Luau luau
rm -r "$ASK"
