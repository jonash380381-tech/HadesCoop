# Changelog

## 0.5.0 - 2026-12-27

### Added

- Adjustable enemy scaling presets (Easy/Normal/Hard) via `ScalingPresets.lua`, off by default.
- Revive timer: dead player revives after N seconds if partner stays alive, via `ReviveTimer.lua`, off by default (instant revive stays the default).
- Shared health pool: both players share one health bar, via `SharedHealthPool.lua`, off by default (separate bars stay the default).
- Per-player keepsake selection: let Player 2 pick a different keepsake, via `KeepsakeSelection.lua`, off by default.
- Wiring audit test added: every feature module must be required and toggled in the menu.
- Menu quality: settings grouped into Co-op and Difficulty sections; label-fit test per language; toggle logging.
- Two-player audit document added; two-player choice test added.
- Keepsake selection now wired into CoopPlayers: player 2 can get a different keepsake.
- Two-player debug log mode (off by default) and `tools/check_two_player_log.lua` to verify choice balance from a log.
- Logged events: boon_offered, keepsake_picked, charon_open, chamber_reward. boon_picked and duo_boon_offered are not reachable from Lua and need manual verification.
- Fixed player 2 super meter and gun UI to use player 2 data instead of player 1.
- Fixed invulnerability: now applies to all players, not only player 1.
- Added tests for VulnerabilityHooks and SecondPlayerUI player 2 values.
- Added tests for RunHooks death/respawn and LootRoomDuplicated chooser (mocked).
- Added ReviveOnClear module with config, menu toggle, and 11-language label.
- Fixed audio: player 2 actions now play at player 2 position; added AudioRouter with per-frame cap.
- Added config dump and safe mode switch.
- Added integration smoke test covering combined features.
- WP11 C++ cleanup: `PlayerManagerExtension::RemovePlayer` no longer calls raw `delete` on a game-owned player. The slot is cleared only; the Player object leaks. Needs Windows build and game check.

## 0.4.4

### Fixed

- Enemy armor (HealthBuffer) scaling added in `EnemyAiHooks.ScaleEnemyHealth`.
- Hook double-install: installing the same hook twice no longer runs its body twice.
- Missing hook targets: a hook whose target is absent in this Hades version is skipped with a clear log line instead of an error.
- Save version handling: `CoopPlayers` now tracks `COOP_SAVE_VERSION`; missing/wrong-type/older saved hero data loads with safe defaults; a newer-version save logs a clear line and keeps the old run data instead of half-loading.
- Player leave and rejoin: `CoopPlayers.RemovePlayer` clears state; rejoin creates a fresh hero with no leftover buffs or hooks.
- Config clamping: bad config values (multiplier 0, negative, very large, text) are clamped to safe defaults with one log line per bad value.
- Loot guards: `SpawnRoomReward` skips missing/nil room or reward table with a log line instead of throwing.
- C++ safety: null checks added in `CoopContext` and `PlayerManagerExtension` (see `docs/cpp-review.md`).
- Per-frame hot path: `CoopCamera.Update` reuses cached tables; `IsAIActiveHook` avoids a per-call table allocation.

### Changed

- Localization: settings labels, info text, errors, and log messages now use `GetDisplayName` keys across all 11 languages.
- Enemy scaling uses the shared `ScalingUtils` helper in `EnemyAiHooks`, `DamageHooks`, and `CoopMenu`.

### Added

- Static analysis: `tools/lua_check.sh` (syntax + global access) runs in `tests/run.sh` and CI.
- Release packaging: `tools/package_release.sh` builds `coop-<version>.zip`.
- Docs: `docs/in-game-test-session.md`, `docs/cpp-review.md`, `docs/test-coverage.md`, `docs/release-notes-0.4.4.md`.

### Tests

- 26 Lua test cases pass (`bash tests/run.sh`).

### Not done (needs the real game)

- In-game checks in `docs/coop-test-checklist.md` sections 1-12 remain unrun.
- WP11 C++ cleanup in `PlayerManagerExtension.cpp` (RemovePlayer raw delete) needs Hades symbol research.