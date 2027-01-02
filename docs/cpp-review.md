# C++ Review

Scope: `game/src` and `game/include`. Library code under `libs/` is excluded.

## main.cpp

- `ReportLoadError`: unchecked return from `std::fprintf`/`MessageBoxA`. Low risk. Safe to fix later; not changed.
- `HadesModLuaCreated`: checks `HookTable::IsValid()` before use. Safe.
- `HadesModInit`: checks `modApi`, `GetSymbolAddress`. Safe.

## HookTable.h / HookTable.cpp

- `Init`: checks `GetSymbolAddress` for null before the loop. Safe.
- `FirstMissingSymbol`: returns `nullptr` when all resolved; callers check. Safe.
- No raw new/delete. Safe.

## CoopContext.h / CoopContext.cpp

- `GetInstance`: creates instance with `std::make_unique`. Safe.
- `CreatePlayerUnit`: previously dereferenced `mapThingBase`, `mapThing`, `mapThing->GetDef()`, `unitData`, `playerUnit` without checks. Fixed with null checks. `unitData` and `playerUnit` checked. `_aligned_malloc` result checked.
- `UseItem`: previously dereferenced `SGG::World::Instance()` without a check and `useThing->GetIteract()` without a check. Fixed with null checks.
- `RemovePlayerUnit`: calls `unit->Delete()` (game API). Left as-is; needs Hades symbol research (WP11 area).

## extensions/LuaFunctionDefs.cpp

- `GetPlayerIndex`: `luaL_error` longjmps; return is unreachable. Safe.
- `CoopGetGamepadName`: `getGamePadNameForIndex` result could be null. Fixed to push empty string.
- Other functions: rely on `GetPlayerIndex` which validates. Safe.

## extensions/PlayerManagerExtension.cpp

- `AssignGamepad`: null checks on player and input. Safe.
- `GetGamepad`: returns 255 on failure (uint8_t). Minor. Not changed.
- `AssignController`: previously called `Instance()` without a check. Fixed.
- `RemovePlayer`: raw `delete player` removed. No verified Hades symbol exists to remove a player, and the game allocates the object, so the mod must not free it. Now clears the slot only; the small Player object leaks on leave. `Instance()` null-checked.
- `CreatePlayer`: previously dereferenced `Instance()` before null check. Fixed; `AddPlayer` result checked.
- `GetPlayer`: previously dereferenced `Instance()` without a check. Fixed.
- `GetInput`: checks bounds and returns null. Safe.
- `GetPlayersCount`: previously dereferenced `Instance()` without a check. Fixed.

## Summary of fixed (safe, local)

- Null checks in `CoopContext::CreatePlayerUnit` and `CoopContext::UseItem`.
- Null guard in `CoopGetGamepadName`.
- Null guards in `PlayerManagerExtension::AssignController`, `CreatePlayer`, `GetPlayer`, `GetPlayersCount`.

## Per-frame work

- `CoopCamera.Update` is hooked to `draw` (every frame). Reuses `_units` and `_lockArgs` tables now; no per-frame table allocation.
- `EnemyAiHooks.IsAIActiveHook`, `GetTargetIdHook`, `NotifyWithinDistanceHook` run per enemy/AI step. `IsAIActiveHook` now uses `GetFirstAliveHero()` instead of `GetAliveHeroes()[1]` to avoid a per-call table.
- `PlayerVisibilityHelper` label updates are event-driven, not per frame.
- Lua memory growth test: `tests/cases/perf/01_memory_growth.lua` fails if allocation per frame exceeds 0.1 KB.

## Left untouched (needs Hades symbol research / in-game)

- `PlayerManagerExtension::RemovePlayer`: slot-only removal; Player object leaks (WP11). No verified Hades remove symbol.
- `CoopContext::RemovePlayerUnit` calls `unit->Delete()` (game API).
- All `SGG::*` game calls depend on symbols from `HookTable`.