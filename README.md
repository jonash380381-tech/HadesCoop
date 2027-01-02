# Hades Co-op Mod

Where to start: see `docs/handoff.md`.

Play Hades with a friend on one PC. This mod adds local co-op multiplayer for two players. Together you fight through the Underworld in the same run.

- Mod version: 0.5.0 (`game/scripts/meta.sjson`)
- Author: Uladzislau 'TheNormalnij' Nikalayevich
- Supported game: Steam and Epic Games Store versions of Hades, Windows x64

> **Warning:** You need a legal copy of Hades to play this mod.

For online play, use a streaming tool like [Parsec](https://parsec.app/) to share your game session with a remote friend.

## What this fork changes

This fork picks up TheNormalnij's co-op mod and keeps going. Most of the work so far went into one thing: making sure both players get the same game. Version 0.5.0 is a test build for that, and the steps to try it are in `docs/test-sheet-0.5.0.md`.

**Two-player bugs fixed**

- Player 2's super meter, gun ammo and health bar showed Player 1's numbers. They now read Player 2's own data.
- Invulnerability only protected Player 1 on split flags. It now covers both players.
- Player 2's weapon equip and bloodstone sounds were silent, and their actions played at the wrong position. Sounds now come from the player who made them.
- Keepsake lookup could return nothing for Player 1 and always handed Player 2 Player 1's keepsake.

**New options, all off by default**

- Enemy scaling presets (Easy, Normal, Hard) that actually apply their multipliers.
- A revive timer, so a dead player gets back up after a set time while their partner stays alive.
- A shared health pool, for players who want one bar instead of two.
- Player 2 can pick a different keepsake.
- Revive on clearing a chamber.

**Easier to test and debug**

- A two-player log mode plus `tools/check_two_player_log.lua`, which reads a run log and checks the choices per player.
- A diagnostics bundle (`tools/collect_diagnostics.sh`) for bug reports.
- Settings grouped into Co-op and Difficulty sections, with labels in all 11 languages and a check that they fit on screen.
- A safe mode switch that turns every optional feature off, and a config dump with the active value next to the default.
- `tools/package_release.sh` builds the release zip.
- 49 Lua tests, plus a check that every feature is wired into the menu.

**Still needs the real game**

A few things cannot be checked from outside the game: boon picks and duo boon offers for Player 2 (there is no Lua hook for them), the text box layout, and Player 2's respawn position. The test sheet has a step for each.

## Player guide

### Requirements

- Windows PC with Hades (Steam or Epic Games Store).
- A mod build for your Hades version. To load a local build, see [How to load the mod from the repository folder](#how-to-load-the-mod-from-the-repository-folder).
- At least one gamepad. At least one player must use a gamepad.
- Only Player 1 can use keyboard and mouse.
- For two players on one PC: use keyboard and mouse for Player 1 and a gamepad for Player 2. Or use two different gamepads.

### Start a co-op run

1. Start Hades with the mod loaded.
2. In the main menu, choose the **Co-op** game mode.
3. Player 1 presses the button with their device.
4. Player 2 presses the button with a different device (a gamepad).
   - If Player 2 selects keyboard, the menu shows "Only player 1 can use a keyboard".
   - If both players select the same gamepad, the menu shows "Both players use the same device".
5. Check the two controllers in the message, then start. The profile screen opens as in a normal run.

Notes:

- Both players use normal Hades controls on their own device.
- Player attacks do not hurt the other player. PvP damage is off.

### Co-op settings menu and hotkey

Press **Settings** on the Co-op screen to open the settings page. There you can change:

- **Labels above players** (`TextAbovePlayersEnabled`): show `P1` and `P2` labels above the heroes.
- **P1 outline** and **P2 outline** (`Player1HasOutline`, `Player2HasOutline`): turn hero outlines on or off.
- **Enemy scaling** (`EnemyScaling.Enabled`): turn enemy scaling on or off for two players.
- **Enemy health** and **Enemy damage** (`EnemyScaling.EnemyHealthMultiplier`, `EnemyScaling.EnemyDamageMultiplier`): cycle through `x1.0`, `x1.25`, `x1.5`, and `x2.0`.

The settings page shows the current loot mode (`LootDelivery`). To change the loot mode, edit `config.lua`. Changes made in the menu apply to the next run. They are saved in `game/scripts/CoopUserConfig.txt` and loaded again when Hades starts. To reset them, close Hades and delete that file.

During a run, press **F8** to turn the `P1` and `P2` labels above the heroes on or off. This changes `TextAbovePlayersEnabled` for the current session.

### Online play

Use Parsec or a similar streaming tool. Share the host's game session with a remote friend. Each player still needs their own input device.

### Loot modes

Set `LootDelivery` in `game/scripts/config.lua`:

- `"RoomDuplicated"` (default): each reward room generates a reward for each player.
  - `RoomDuplicatedDelivery.DuplicateChaosBoon` (default `false`): set to `true` to duplicate Chaos boons too.
- `"Shared"`: each reward room generates one reward. Only one player can pick it up. The game selects which player gets each reward (for example: Player 1 boon room, meta progress room, Player 2 boon room, Player 1 boon room, and so on).

### Configuration

Edit `game/scripts/config.lua` to set the defaults. Many display and enemy scaling values can also be changed in the Co-op settings menu without editing the file. Menu changes are saved in `game/scripts/CoopUserConfig.txt`; `config.lua` holds the defaults. Keep the table layout and change values only.

| Option | Default | Meaning |
|---|---|---|
| `LootDelivery` | `"RoomDuplicated"` | Loot mode: `"Shared"` or `"RoomDuplicated"`. Config file only. |
| `RoomDuplicatedDelivery.DuplicateChaosBoon` | `false` | In `RoomDuplicated` mode, also duplicate Chaos boons. Config file only. |
| `EnemyScaling.Enabled` | `false` | Turn on enemy scaling for two players. Defaults keep the game unchanged. You can also change this in the menu. |
| `EnemyScaling.EnemyHealthMultiplier` | `1.0` | Enemy health multiplier. Used when `EnemyScaling.Enabled = true`. You can also cycle this in the menu. |
| `EnemyScaling.EnemyDamageMultiplier` | `1.0` | Damage from enemies to players multiplier. Used when `EnemyScaling.Enabled = true`. You can also cycle this in the menu. |
| `Player1HasOutline` | `true` | Draw a colored outline on Player 1. You can also change this in the menu. |
| `Player1Outline` | blue outline settings (see below) | Outline settings for Player 1. Config file only. |
| `Player2HasOutline` | `true` | Draw a colored outline on Player 2. You can also change this in the menu. |
| `Player2Outline` | green outline settings (see below) | Outline settings for Player 2. Config file only. |
| `TextAbovePlayersEnabled` | `false` | Show a text label (`P1` or `P2`) above each hero. You can also change this in the menu or press `F8` during a run. |
| `TextAbovePlayersParams` | see below | Text box settings for the labels above the heroes. |
| `Debug.OneHit` | `false` | Sets hit damage to 10000 in the damage hook. For testing only. |
| `Debug.P1GodMode` | `false` | Player 1 takes no damage. For testing only. |
| `Debug.P2GodMode` | `false` | Player 2 takes no damage. For testing only. |
| `Debug.LogHookErrors` | `false` | Log Lua hook errors with `DebugPrint`, then raise the error again. For debugging only. |

Outline defaults:

- `Player1Outline`: `R = 0`, `G = 0`, `B = 200` (blue), `Opacity = 0.6`, `Thickness = 2`, `Threshold = 0.6`.
- `Player2Outline`: `R = 0`, `G = 200`, `B = 0` (green), `Opacity = 0.6`, `Thickness = 2`, `Threshold = 0.6`.

`TextAbovePlayersParams` defaults: `OffsetX = 0`, `OffsetY = -150`, `FontSize = 28`, `Color = { 255, 255, 255, 255 }`, `ShadowColor = { 0, 0, 0, 240 }`, `ShadowOffset = { 0, 2 }`, `ShadowBlur = 0`, `OutlineThickness = 3`, `OutlineColor = { 0, 0, 0, 1 }`, `Font = "AlegreyaSansSCRegular"`, `Justification = "Center"`.

### Known limits

- Local co-op runs on one PC only. Use a streaming tool like Parsec for remote play.
- Only Player 1 can use keyboard and mouse. Player 2 must use a gamepad.
- Windows x64 only.
- The mod supports the Steam and Epic Games Store versions of Hades. A Hades update can break the mod until the mod updates too.
- In `Shared` mode, only one player gets each reward.
- In `RoomDuplicated` mode, Chaos boons are not duplicated unless `DuplicateChaosBoon = true`.

### Troubleshooting

- **Game crashes or stops at launch after a Hades update:** make sure your Hades version matches the mod build. Update the mod.
- **"Only player 1 can use a keyboard":** press the button on the gamepad with Player 2 instead of the keyboard.
- **"Both players use the same device":** use two different gamepads, or keyboard and mouse for Player 1 and a gamepad for Player 2.
- **Loot is not duplicated:** check `LootDelivery = "RoomDuplicated"`. For Chaos boons, also set `RoomDuplicatedDelivery.DuplicateChaosBoon = true`.
- **No P1/P2 labels or outlines:** check the Co-op settings menu, or `Player1HasOutline`, `Player2HasOutline`, and `TextAbovePlayersEnabled` in `config.lua`. During a run, press `F8` to turn the labels on or off.
- **Menu settings after restart:** the Co-op settings menu saves changes in `game/scripts/CoopUserConfig.txt`. To reset saved settings, close Hades and delete that file. Edit `config.lua` to change the defaults.
- **Save error:** the mod prints `COOP: The game wasn't saved` if a save fails. Try Save and Quit again. Do not close Hades while it saves.
- **Online play does not work:** host the game in Parsec and let the friend join the stream. Each player still needs their own input device.

## Build

### Using CMake for Windows x64

```powershell
cmake -A x64 . -B build_msvc
cmake --build build_msvc --config Release
```

Binary files are located in the `bin` folder (`HadesCoopGame.dll`).

### Using [Visual Studio](https://visualstudio.microsoft.com/) GUI

You need to install cmake in the Visual Studio Installer to build the project.
Open the project in VS and click Build -> Build All in the top menu.
Check the `bin` folder for `HadesCoopGame.dll`.

## How to load the mod from the repository folder

Follow these steps if you want to develop the mod and load changes directly from the repository:

1. Create the folder `Hades/Hades/Content/ModModules/TN_CoopMod/`.
2. Copy the repository into `Hades/Hades/Content/ModModules/TN_CoopMod/dev`.
3. Create `Hades/Hades/Content/ModModules/TN_CoopMod/init.lua` with the following content:
```lua
ModRequire "dev/game/scripts/init.lua"
```
4. Create `Hades/Hades/Content/ModModules/TN_CoopMod/meta.sjson` with the following content:
```sjson
{
	Name = "Coop mod"
	Library = "dev/bin/HadesCoopGame.dll"
	Author = "Uladzislau 'TheNormalnij' Nikalayevich"
}
```
5. Now you can make changes directly in the repository and load them in the game.

## Install the release zip

1. Download `coop-<version>.zip`.
2. Extract it into your Hades folder so that `BepInEx/plugins/Coop/` is created.
3. The zip contains:
   - `BepInEx/plugins/Coop/HadesCoopGame.dll`
   - Lua scripts, `Localization.sjson`, `meta.sjson`, and the default `config.lua`
4. Start Hades with the mod loader. The Co-op game mode appears in the main menu.

### Windows

Extract the zip into the Hades install folder (the folder that contains `Hades.exe`).

### Linux with Proton

Extract the zip into the Proton prefix game folder, usually `steamapps/common/Hades/`. Use the same `BepInEx/plugins/Coop/` path.

## Support

You can support development using crypto. See [the author's page](https://thenormalnij.de/donate) for details.

## License

Licensed under the MIT license. See `LICENSE.txt`.
