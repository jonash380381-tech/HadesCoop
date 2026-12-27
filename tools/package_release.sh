#!/usr/bin/env bash
# Builds a release zip: coop-<version>.zip containing BepInEx/plugins/Coop/...
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
META="$ROOT/game/scripts/meta.sjson"
VERSION="$(grep -E 'Version[[:space:]]*=' "$META" | sed -E 's/.*=[[:space:]]*"([^"]+)".*/\1/' | head -n1)"
if [ -z "$VERSION" ]; then
    echo "ERROR: could not read Version from $META" >&2
    exit 1
fi

DLL="$ROOT/bin/HadesCoopGame.dll"
if [ ! -f "$DLL" ]; then
    echo "ERROR: missing required file: $DLL" >&2
    exit 1
fi
for f in meta.sjson Localization.sjson config.lua; do
    if [ ! -f "$ROOT/game/scripts/$f" ]; then
        echo "ERROR: missing required file: $ROOT/game/scripts/$f" >&2
        exit 1
    fi
done

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
PLUGIN="$STAGE/BepInEx/plugins/Coop"
mkdir -p "$PLUGIN"
cp "$DLL" "$PLUGIN/HadesCoopGame.dll"
cp -r "$ROOT/game/scripts/." "$PLUGIN/"

ZIP="$ROOT/coop-$VERSION.zip"
rm -f "$ZIP"
(cd "$STAGE" && zip -r "$ZIP" BepInEx >/dev/null)
echo "Created $ZIP (version $VERSION)"