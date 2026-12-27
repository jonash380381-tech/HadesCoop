#!/usr/bin/env bash
# Static analysis for Lua files: syntax check every .lua file with the bundled
# Lua 5.2.2 interpreter. Exits non-zero on the first syntax error.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LUA_SRC="$ROOT/libs/lua-5.2.2/src"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if ! command -v gcc >/dev/null 2>&1; then
    echo "ERROR: gcc is needed to build the bundled Lua 5.2.2 interpreter" >&2
    exit 1
fi

LUA_SOURCES=$(ls "$LUA_SRC"/*.c | grep -v '/luac\.c$')
# shellcheck disable=SC2086
if ! gcc -O1 -w -DLUA_USE_POSIX -I"$LUA_SRC" $LUA_SOURCES -o "$TMP_DIR/lua522" -lm -ldl; then
    echo "ERROR: failed to build Lua 5.2.2" >&2
    exit 1
fi

FAIL=0
while IFS= read -r -d '' f; do
    rel="${f#"$ROOT"/}"
    if ! (cd "$ROOT" && "$TMP_DIR/lua522" -e "assert(loadfile('$rel'))" >/dev/null 2>&1); then
        echo "SYNTAX FAIL: $rel"
        (cd "$ROOT" && "$TMP_DIR/lua522" -e "assert(loadfile('$rel'))") 2>&1 | sed 's/^/    /'
        FAIL=1
    fi
done < <(find "$ROOT/game/scripts" "$ROOT/tests" -type f -name '*.lua' -print0)

if [ "$FAIL" -ne 0 ]; then
    echo "Lua static analysis: FAIL"
    exit 1
fi

echo "Lua static analysis: OK"
echo ""
# Global access check
if ! "$TMP_DIR/lua522" "$ROOT/tools/lua_globals_check.lua" "$ROOT"; then
    echo "Lua global check: FAIL"
    exit 1
fi
echo ""
exit 0