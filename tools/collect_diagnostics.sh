#!/usr/bin/env bash
# Collects diagnostic files into coop-diagnostics-<timestamp>.zip (read-only).
set -u

OUT="coop-diagnostics-$(date +%Y%m%d-%H%M%S).zip"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

SYS="$STAGE/system.txt"
: > "$SYS"
echo "Mod version: $(grep -E 'Version[[:space:]]*=' game/scripts/meta.sjson 2>/dev/null | sed -E 's/.*=[[:space:]]*\"([^\"]+)\".*/\1/' | head -n1)" >> "$SYS"
echo "OS: $(uname -a)" >> "$SYS"
echo "Date: $(date)" >> "$SYS"

copy_if_exists() {
    local src="$1"
    local dst="$2"
    if [ -f "$src" ]; then
        mkdir -p "$(dirname "$STAGE/$dst")"
        cp "$src" "$STAGE/$dst"
        echo "included: $src" >> "$SYS"
    else
        echo "missing: $src" >> "$SYS"
    fi
}

# Player.log: J can pass a path as first arg
PLAYER_LOG="${1:-}"
if [ -n "$PLAYER_LOG" ]; then
    copy_if_exists "$PLAYER_LOG" "Player.log"
else
    # try common locations
    for cand in \
        "$HOME/.steam/steam/steamapps/compatdata/1145360/pfx/drive_c/users/steamuser/AppData/LocalLow/Supergiant Games/Hades/Player.log" \
        "$HOME/AppData/LocalLow/Supergiant Games/Hades/Player.log"; do
        if [ -f "$cand" ]; then
            copy_if_exists "$cand" "Player.log"
            break
        fi
    done
    if [ ! -f "$STAGE/Player.log" ]; then
        echo "missing: Player.log (pass path as argument)" >> "$SYS"
    fi
fi

# config + meta
copy_if_exists "game/scripts/config.lua" "config.lua"
copy_if_exists "game/scripts/meta.sjson" "meta.sjson"

# coop save file (best effort)
for cand in \
    "$HOME/.steam/steam/steamapps/compatdata/1145360/pfx/drive_c/users/steamuser/AppData/LocalLow/Supergiant Games/Hades/*.sav" \
    "$HOME/AppData/LocalLow/Supergiant Games/Hades/*.sav"; do
    for f in $cand; do
        [ -f "$f" ] && copy_if_exists "$f" "save/$(basename "$f")"
    done
done

# game path hint
if [ -n "${HADES_PATH:-}" ]; then
    echo "HADES_PATH=$HADES_PATH" >> "$SYS"
fi

(cd "$STAGE" && zip -r "$OLDPWD/$OUT" . >/dev/null 2>&1 || zip -r "$OUT" . >/dev/null 2>&1)
echo "Created $OUT"