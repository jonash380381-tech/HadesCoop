#!/usr/bin/env bash
# Builds the bundled Lua 5.2.2 interpreter into a temp folder and runs every
# tests/cases/<area>/*.lua script with the repo root as the working directory.
# A case passes when it exits with code 0.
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

# Static analysis: syntax-check every Lua file before running cases.
SYNTAX_FAIL=0
while IFS= read -r -d '' f; do
    rel="${f#"$ROOT"/}"
    if ! (cd "$ROOT" && "$TMP_DIR/lua522" -e "assert(loadfile('$rel'))" >/dev/null 2>&1); then
        echo "SYNTAX FAIL: $rel"
        (cd "$ROOT" && "$TMP_DIR/lua522" -e "assert(loadfile('$rel'))") 2>&1 | sed 's/^/    /'
        SYNTAX_FAIL=1
    fi
done < <(find "$ROOT/game/scripts" "$ROOT/tests" -type f -name '*.lua' -print0)
if [ "$SYNTAX_FAIL" -ne 0 ]; then
    echo ""
    echo "Lua static analysis: FAIL"
    exit 1
fi
echo "Lua static analysis: OK"
echo ""

# Global access check.
if ! "$TMP_DIR/lua522" "$ROOT/tools/lua_globals_check.lua" "$ROOT"; then
    echo "Lua global check: FAIL"
    exit 1
fi
echo ""

# Self-test the global checker on fixture folders.
if ! "$TMP_DIR/lua522" "$ROOT/tools/lua_globals_check.lua" "$ROOT/tests/fixtures/globalcheck_good" >/dev/null 2>&1; then
    echo "Global checker self-test (good fixture) FAILED (expected pass)"
    exit 1
fi
echo "Global checker self-test (good fixture): OK"
if "$TMP_DIR/lua522" "$ROOT/tools/lua_globals_check.lua" "$ROOT/tests/fixtures/globalcheck_bad" >/dev/null 2>&1; then
    echo "Global checker self-test (bad fixture) FAILED (expected fail)"
    exit 1
fi
echo "Global checker self-test (bad fixture): OK (failed as expected)"
echo ""

# Player log checker self-test.
if ! "$TMP_DIR/lua522" "$ROOT/tools/check_player_log.lua" "$ROOT/tests/fixtures/playerlog_good/player.log" >/dev/null 2>&1; then
    echo "Player log checker self-test (good fixture) FAILED (expected pass)"
    exit 1
fi
echo "Player log checker self-test (good fixture): OK"
if "$TMP_DIR/lua522" "$ROOT/tools/check_player_log.lua" "$ROOT/tests/fixtures/playerlog_bad/player.log" >/dev/null 2>&1; then
    echo "Player log checker self-test (bad fixture) FAILED (expected fail)"
    exit 1
fi
echo "Player log checker self-test (bad fixture): OK (failed as expected)"
echo ""

# Meta-check: every case must contain at least one assertion.
META_FAIL=0
shopt -s nullglob
CASES=("$ROOT"/tests/cases/*/*.lua)
for case_file in "${CASES[@]}"; do
    if ! grep -qE 'assert[[:space:]]*\(' "$case_file"; then
        echo "META FAIL: no assertion in $case_file"
        META_FAIL=1
    fi
done
if [ "$META_FAIL" -ne 0 ]; then
    echo ""
    echo "Test meta-check: FAIL"
    exit 1
fi
echo "Test meta-check: OK"
echo ""
if [ "${#CASES[@]}" -eq 0 ]; then
    echo "ERROR: no test cases found under tests/cases/*/*.lua" >&2
    exit 1
fi

PASSED=0
FAILED=0
FAILED_FILES=()

for case_file in "${CASES[@]}"; do
    rel="${case_file#"$ROOT"/}"
    output=$(cd "$ROOT" && "$TMP_DIR/lua522" "$case_file" 2>&1)
    status=$?
    if [ "$status" -eq 0 ]; then
        PASSED=$((PASSED + 1))
        echo "PASS $rel"
    else
        FAILED=$((FAILED + 1))
        FAILED_FILES+=("$rel")
        echo "FAIL $rel (exit $status)"
        if [ -n "$output" ]; then
            printf '%s\n' "$output" | sed 's/^/    /'
        fi
    fi
done

echo ""
echo "Tests: $((PASSED + FAILED)) total, $PASSED passed, $FAILED failed"

if [ "$FAILED" -ne 0 ]; then
    echo "Failed cases:"
    for failed in "${FAILED_FILES[@]}"; do
        echo "  - $failed"
    done
    exit 1
fi

exit 0
