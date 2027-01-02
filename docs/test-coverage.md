# Test Coverage

Lua tests live in `tests/cases/`. Total: 49 cases, all pass (`bash tests/run.sh`).

## Tested modules

- `HookUtils.lua` - tests/cases/hooks_lua/
- `CoopPlayers.lua` - tests/cases/coop/
- `CoopMenu.lua` - tests/cases/menu/
- `SaveHooks.lua` - tests/cases/save/
- `ScalingUtils.lua` - tests/cases/scaling/
- `EnemyAiHooks.lua` - tests/cases/scaling/
- `DamageHooks.lua` - tests/cases/scaling/
- `LootRoomDuplicated.lua` - tests/cases/loot/01_loot_robust.lua, 02_loot_chooser.lua
- `RunHooks.lua` - tests/cases/hooks_lua/04_runhooks_death_respawn.lua
- `LootShared.lua` - tests/cases/loot/
- `LootQuery.lua` - tests/cases/loot/
- `TableUtils.lua` - tests/cases/utils/
- `PlayerVisibilityHelper.lua` - tests/cases/menu/
- `AudioRouter.lua` - tests/cases/coop/07_audio_router.lua
- `ConfigDump.lua` - tests/cases/coop/08_config_dump.lua
- `SafeMode.lua` - tests/cases/coop/09_safe_mode.lua
- integration smoke - tests/cases/integration/01_two_player_smoke.lua
- `ReviveOnClear.lua` - tests/cases/coop/06_revive_on_clear.lua
- `VulnerabilityHooks.lua` - tests/cases/hooks_lua/03_vulnerability_hooks.lua
- `SecondPlayerUI.lua` - tests/cases/smoke/02_super_meter_ui.lua, 09_second_player_ui_player2_values.lua

## Not tested with mocks (needs real game)

- `HeroEx.lua`, `RunEx.lua`, `CoopControl.lua`, `CoopCamera.lua`, `GameModifed.lua`, `HeroContext.lua`, `HeroContextProxyStore.lua`
- `ControlHooks.lua`, `WeaponHooks.lua`, `EnemyAiHooks.lua` (beyond scaling), `LootHooks.lua`
- `CombinedTraitsUI.lua`, `RallyHealth.lua`, `ScreenAnchors*.lua`

These touch game state, rendering, or Hades APIs and cannot run in the Lua harness. They stay in `docs/coop-test-checklist.md`.