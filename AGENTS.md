# AGENTS.md — Hades Co-op Mod

Instructions for coding agents working in this repository. Read this first, then `docs/handoff.md` for current state. When this file and the code disagree, the code and the test output win.

## What this is

A local two-player co-op mod for Hades (Steam and Epic Games Store versions, Windows x64). Both players share one PC: Player 1 uses keyboard and mouse, Player 2 uses a gamepad. Remote play works through Parsec or a similar streaming tool. This fork continues TheNormalnij's co-op mod; the current focus is making sure both players get their own game state (health, super meter, ammo, boons, keepsakes, audio, UI).

- Version: 0.5.0 test build (`game/scripts/meta.sjson`, `CMakeLists.txt`, `README.md`).
- Working branch: `coop-0.5.0-test`. This fork's only active branch. Do not rename it or create parallel long-lived branches.
- License: MIT (`LICENSE.txt`).

## Layout

- `game/scripts/` — all Lua scripts loaded by Hades. `init.lua` is the entry. `config.lua` holds defaults. `meta.sjson` holds name and version. `Localization.sjson` holds UI labels in 11 languages.
- `game/include/HadesModApi.h` and the C++ sources in `game/` — the DLL that talks to the game through the mod loader. Built to `bin/HadesCoopGame.dll`.
- `tests/` — Lua test cases in `tests/cases/<area>/*.lua`, run by `tests/run.sh` with a bundled Lua 5.2.2 interpreter. `tests/fixtures/` holds self-test fixtures for the global checker.
- `tools/` — `lua_check.sh` (syntax + global check), `lua_globals_check.lua`, `package_release.sh` (release zip), `check_player_log.lua`, `check_two_player_log.lua`, `collect_diagnostics.sh`, `cpp_syntax_check.md`.
- `docs/` — see the document map at the end.
- `libs/` — submodules, including Lua 5.2.2 sources.

## What can be verified where

Run these anywhere a C compiler and bash exist (Linux cloud sandbox included):

- `bash tools/lua_check.sh` — Lua syntax check on every script plus the global access check. Must print `Lua static analysis: OK` and pass the global check.
- `bash tests/run.sh` — builds the bundled Lua 5.2.2, runs the static checks, the global checker self-tests and every case in `tests/cases/`. A case passes when it exits 0. Use the real pass count from the output; docs numbers drift.

The Windows DLL build needs MSVC and CMake on Windows (`cmake -A x64 . -B build_msvc`, then `cmake --build build_msvc --config Release`), or the GitHub `Auto-build` workflow. Do not claim a DLL build or a run in the game from a Linux box.

In-game behaviour can only be verified on J's Windows PC with Hades running. That covers boon and duo-boon picks for Player 2, text box layout, Player 2 respawn position, enemy projectile and summon scaling, label fit in the real menu, and everything else that touches Hades rendering or game state. Those checks live in `docs/coop-test-checklist.md` and `docs/test-sheet-0.5.0.md`. Mark such items UNKNOWN until J runs them.

## Rules that decide whether a change is correct

- Everything must work for both players. Whenever you touch a hook, a getter, an UI element, a menu option or an audio path, check the Player 2 path too. A fix that only works for Player 1 is incomplete.
- New options are off by default, so a default run behaves like plain co-op. Safe mode must keep turning every optional feature off; if you add an option, wire it into Safe mode and the config dump.
- Menu changes apply to the next run and are saved in `game/scripts/CoopUserConfig.txt`; `config.lua` holds the defaults. The file can be deleted to reset saved settings.
- Keep existing config keys and table layout in `config.lua`. Change values only; add new keys with a default that keeps the game unchanged.
- Menu labels must exist in all 11 languages in `Localization.sjson`. A length guard checks that labels fit on screen; new or longer labels need that check to stay green.
- Lua is 5.2. Do not add new globals. `tools/lua_globals_check.lua` enforces this; existing globals are listed there.
- Follow `.clang-format` for C++.
- Prefer improving existing features over adding new ones. Small, targeted fixes with a clear cause and a test come first.

## Testing requirements

- Every Lua change needs a regression case under `tests/cases/` that fails before the fix and passes after, or a clear note why the module cannot be mocked (see `docs/test-coverage.md`).
- After any change run `bash tools/lua_check.sh` and `bash tests/run.sh` and report the real output.
- Before a release, run `bash tools/package_release.sh` on a machine that has `bin/HadesCoopGame.dll`. The zip is `coop-<version>.zip`.
- Report results with the labels VERIFIED, LIKELY, UNKNOWN, DISPROVEN. Static checks and Lua tests are VERIFIED at most; in-game claims stay UNKNOWN until J tests them.

## Prohibited changes

- No rewrite of the fork, no parallel long-lived branches, no force-push, no history rewrite.
- No version bump, release zip, tag or APK-style release without J asking for it.
- Do not remove or bypass Safe mode, the global access check, or existing config defaults that keep a plain run unchanged.
- No new dependencies beyond the Lua 5.2.2 and mod-loader pieces already here without a concrete reason.
- Do not claim in-game behaviour is verified when it has not been run in Hades.

## Current status

0.5.0 test build on branch `coop-0.5.0-test`. Library-level work is in decent shape; what remains is mostly in-game checks that need J's PC. Authoritative history: `docs/handoff.md` (state, open items, order for J), `CHANGELOG.md` and `docs/release-notes-0.5.0.md`, `docs/two-player-audit.md`, `docs/test-coverage.md`. Status changes go into the handoff and changelog; keep this section short.

## Document map

- `README.md` — player guide, configuration table, install and load steps, troubleshooting.
- `AGENTS.md` — this file: rules for coding agents.
- `docs/handoff.md` — current state, open items, the exact order for J.
- `docs/test-sheet-0.5.0.md` — short in-game test steps for 0.5.0.
- `docs/coop-test-checklist.md` — full in-game checklist per area.
- `docs/two-player-audit.md` — the two-player audit findings and what is fixed or deferred.
- `docs/test-coverage.md` — what Lua tests cover and what needs the real game.
- `docs/cpp-review.md`, `tools/cpp_syntax_check.md` — C++ notes and limits.
- `.agents/skills/hades-coop-test-verify/SKILL.md` — short checklist for running the cloud-safe verification.
