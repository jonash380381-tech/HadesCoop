#!/usr/bin/env bash
# Start auf dem Raspberry Pi: klont oder aktualisiert alle drei Projekte
# und zeigt den Prompt für den lokalen Freebuff-Client.
# Nutzung: bash pi-start.sh [arbeitsordner]

set -euo pipefail

ROOT="${1:-$HOME/projekte}"
OWNER="jonash380381-tech"

mkdir -p "$ROOT"

clone_or_pull() {
  local repo="$1" branch="$2"
  if [ -d "$ROOT/$repo/.git" ]; then
    echo "== $repo: aktualisiere ($branch)"
    git -C "$ROOT/$repo" fetch origin "$branch"
    git -C "$ROOT/$repo" checkout "$branch"
    git -C "$ROOT/$repo" pull --ff-only origin "$branch"
  else
    echo "== $repo: klone ($branch)"
    git clone --branch "$branch" "https://github.com/$OWNER/$repo.git" "$ROOT/$repo"
  fi
}

clone_or_pull HadesCoop coop-0.5.0-test
clone_or_pull mycodex main
clone_or_pull booktracker main

echo
echo "Fertig. Projekte liegen in $ROOT."
if command -v node >/dev/null 2>&1; then
  echo "node: $(node --version)"
else
  echo "WARNUNG: node fehlt. Node 24 installieren."
fi
echo
echo "Nächster Schritt: Freebuff öffnen und schreiben:"
echo "  Lies $ROOT/HadesCoop/ANLEITUNG.md und richte dich danach ein."
echo "  Richte die drei Projekte in $ROOT ein, prüfe die Tests und melde den Stand."
