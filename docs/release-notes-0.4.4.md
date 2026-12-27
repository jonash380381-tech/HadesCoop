# Release Notes 0.4.4

## What changed since the last build

- Enemy armor scaling added.
- Hook install is safe against double install and missing targets.
- Save version handling and broken-save safety added.
- Player leave and rejoin now start clean.
- Config bad values are clamped with a log line.
- Loot spawn guards added.
- Localization in 11 languages for settings and log messages.
- C++ null-safety fixes (see `docs/cpp-review.md`).
- Per-frame allocation reduced in camera and AI hooks.
- Static checks and a memory-growth test added.

## 15-step session

See `docs/in-game-test-session.md`. It covers all 12 sections of `docs/coop-test-checklist.md` in one sitting.

## Build and package

```powershell
cmake -A x64 . -B build_msvc
cmake --build build_msvc --config Release
bash tools/package_release.sh
```

The zip is `coop-0.4.4.zip`. It contains `BepInEx/plugins/Coop/`.

## Test count

26 Lua tests pass (`bash tests/run.sh`).