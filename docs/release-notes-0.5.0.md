# Release notes 0.5.0

Build: no C++ changes shipped in this build; check the build first.

## What is new
- New toggle features. They are off by default. Your run does not change unless you turn them on.
- Debug log and a log checker for two-player issues.
- Config dump and safe mode switch.
- A diagnostics bundle tool.
- More two-player tests.

## Fixed for player 2
- Keepsake selection now works for player 2.
- Super meter UI now uses player 2 data.
- Gun ammo UI now uses player 2 data.
- Invulnerability now applies to both players.
- Bloodstone ammo recharge sound plays for player 2.
- Weapon equip sound plays for player 2.

## Toggles
- EnemyScaling: changes enemy health and damage. Off means normal game.
- EnemyScalingPresets: picks Easy, Normal or Hard. Off means custom values.
- ReviveTimer: dead player revives after N seconds. Off means no auto revive.
- SharedHealthPool: both players share one health bar. Off means separate bars.
- KeepsakeSelection: player 2 can pick a keepsake. Off means default.
- ReviveOnClear: dead player revives on room clear. Off means stays dead.
- Debug.TwoPlayerLog: writes a two-player log. Off means no log.