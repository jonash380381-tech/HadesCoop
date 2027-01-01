# Handoff

## Current state

- Version: 0.5.0 (`game/scripts/meta.sjson`, `CMakeLists.txt`, `README.md`).
- Tests: 46 cases, all pass (`bash tests/run.sh`).
- Static checks: syntax + global access, both pass.

## Fixed since the last build

See `CHANGELOG.md` and `docs/release-notes-0.5.0.md`. Highlights: two-player audit fixes, player 2 keepsake, super meter and gun UI, invulnerability for both, audio routing, ReviveOnClear toggle, integration smoke test, C++ CreatePlayer fix reverted for safety.

## Two-player audit status

- Fixed and tested: player 2 keepsake, super meter, gun UI, invulnerability, audio, ReviveOnClear, chooser, death/respawn logic.
- Needs the game: in-game checks in `docs/coop-test-checklist.md` and `docs/test-sheet-0.5.0.md`.
- Deferred: WP11 C++ cleanup in `PlayerManagerExtension.cpp`.

## Open items that need the real game

- In-game checks in `docs/coop-test-checklist.md` sections 1-12.
- WP11 C++ cleanup in `PlayerManagerExtension.cpp` (raw delete) needs Hades symbol research.
- Enemy projectile and allied-summon scaling (unverified).
- `DestroyTextBox` with hero anchor (unverified).
- Label fit in the real menu (length guard is in place).

## Order for J

1. Build: `cmake -A x64 . -B build_msvc` then `cmake --build build_msvc --config Release`.
2. Package: `bash tools/package_release.sh` (produces `coop-0.5.0.zip`).
3. Copy the zip contents into the Hades folder (`BepInEx/plugins/Coop/`).
4. Run `docs/test-sheet-0.5.0.md`.
5. Run `lua tools/check_player_log.lua Player.log`.
6. Run `bash tools/collect_diagnostics.sh`.
7. Send the diagnostics zip and the step results back.