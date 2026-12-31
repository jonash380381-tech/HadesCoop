---
name: hades-coop-test-verify
description: Run the verification that works without Hades on Windows for this co-op mod (Lua syntax, global access check, Lua test cases), report honest results, and route everything that needs the real game to J's in-game checklist.
---

# Verify the Hades Co-op Mod without the game

Use this after any Lua or C++ change in this repository, and before reporting a task done. Follow `AGENTS.md` for the project rules.

## 1. Run the checks

From the repo root, on any machine with bash and gcc:

```bash
bash tools/lua_check.sh
bash tests/run.sh
```

- `tools/lua_check.sh` must end with `Lua static analysis: OK` and pass the global access check.
- `tests/run.sh` builds the bundled Lua 5.2.2 from `libs/lua-5.2.2/src`, repeats the static checks, runs the global checker self-tests against both fixtures, then every `tests/cases/<area>/*.lua` case. A case passes when it exits 0.
- Read the real counts from the last lines of the output. Do not quote numbers from README or docs; they drift.

If gcc is missing, install nothing system-wide; report that the check could not run.

## 2. Judge coverage

- A Lua fix needs a regression case in `tests/cases/` that fails before the fix, or a documented reason from `docs/test-coverage.md` why the module needs the real game.
- Anything touching Hades rendering, game state, boons, duo boons, text boxes, respawn position, projectiles or menu fit stays UNKNOWN. Name the matching section in `docs/coop-test-checklist.md` or the step in `docs/test-sheet-0.5.0.md` instead of claiming a result.
- Check both players: read the Player 2 path of the code you changed, and say in the report that you did.

## 3. Optional steps

- Release packaging: `bash tools/package_release.sh` only works where `bin/HadesCoopGame.dll` exists (MSVC Windows build or the auto-build workflow). Never fake the DLL.
- Wiring check: if you added a menu option or config key, confirm it is in `config.lua`, in all 11 languages of `Localization.sjson`, in Safe mode and in the config dump.

## 4. Report

State what you changed, which commands you ran, their real exit codes and counts, the verification level of each claim (VERIFIED, LIKELY, UNKNOWN, DISPROVEN), and the exact in-game steps J still needs to run, if any.
