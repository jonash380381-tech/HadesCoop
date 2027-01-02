# Co-op mod in-game test checklist

Use this list after Lua or C++ changes. Do the checks in order. Write down the step number and the result for each failure.

## Before you start

- You need Windows and Hades (Steam or Epic Games Store).
- Build `HadesCoopGame.dll` and load the dev mod as written in `README.md`.
- On the main menu, pick the **Co-op** gamemode. Player 1 uses keyboard and mouse. Player 2 uses a gamepad. The co-op menu rejects a second keyboard.
- For tests 2 and 3, set `LootDelivery = "RoomDuplicated"` in `game/scripts/config.lua`. Restart Hades after you edit the config file.
- If you can, keep the Hades log open (developer load). If a Lua error shows, copy the full error text and the step number.
- Use `Debug.P1GodMode` or `Debug.P2GodMode` in `config.lua` only when you need both heroes to stay alive for a test.

## 1. Super meter and EM4 (final boss)

1. Start a run with both heroes alive. Fill both super meters.
   - Expected: each super bar fills from its own hero only. Player 1's actions never change player 2's bar, and player 2's actions never change player 1's bar.
2. Use player 1's god aid, then fill it again and use player 2's god aid.
   - Expected: the other bar keeps its value and fill. No Lua error.
3. Give one hero a different number of super pips (for example, a boon or mirror option that adds a pip: 3 pips for one hero, 2 for the other). Fill both meters and use god aid with both.
   - Expected: each bar shows its own pip count and fill. No Lua error when the pip counts are different. Player 2's values do not draw on player 1's bar.
4. Start or continue a run up to the Hades fight in the final area (EM4). Keep both heroes alive and fight until both super meters are active.
   - Expected: both heroes are visible. Player 2 is not invisible. Both super bars show the right values during the fight. No Lua error.

## 2. Room exit in RoomDuplicated mode

Do these checks with both heroes alive and `LootDelivery = "RoomDuplicated"`.

1. **First chooser (normally player 1):** in a normal reward room, let player 1 pick an exit door.
   - Expected: the room does not load yet. Player 1 cannot move and the camera ignores player 1. Player 2 can still move and fight. The door rewards change for player 2. Player 1's status effects stay for now (not cleared yet). No other-hero cleanup has run.
2. **Last chooser (player 2):** let player 2 pick an exit door.
   - Expected: room transition starts. Player 1's status effects clear. If player 1 has a door-heal trait (heal on room exit), it triggers. Room-duration trait counts go down for player 1. Both heroes arrive in the next room. Camera and input work for both heroes.
3. **Player 1 picks a Shop or Story door first:** in a room that offers a Shop or Story door, let player 1 take it before player 2 picks a door.
   - Expected: the choice loop ends at once. The room loads without a second door pick. Player 2's status effects clear and player 2's door-heal trait triggers if owned. No camera or input stuck.
4. **Special door:** pick a Chaos gate or a challenge room door (painted/special door) with either hero.
   - Expected: transition starts at once. The other hero gets cleanup (statuses clear, door-heal trait, room-duration traits). No double cleanup and no stuck input.
5. **Final boss door:** pick the door into the Hades fight (EM4) with either hero.
   - Expected: transition to the boss starts at once. The other hero gets the same cleanup as in step 4. No stuck input.
6. **No-chooser exit:** leave a room where no reward choice is active (for example, after the reward choice is done, or a room with no reward choice in `Shared` mode).
   - Expected: normal exit. The other hero's status effects clear once. Door-heal trait works.

## 3. Last Stand (Death Defiance)

1. Let player 1 die with a Death Defiance charge.
   - Expected: player 1's Last Stand uses player 1's life pips and the left side of the screen. Player 2's health bar and pips do not change.
2. Let player 2 die with a Death Defiance charge.
   - Expected: player 2 revives. Player 2's Last Stand pips and obstacle effects appear on player 2's side. Player 1's life pips and health bar do not flicker or change. After the effect ends, both health displays are correct.
3. After steps 1 and 2, let either hero die with a charge again.
   - Expected: normal Last Stand for that hero. No leftover display swap from the other hero.
4. **Error path:** this is hard to force in normal play. If a Lua error shows during a player 2 Last Stand (for example, during a developer test), keep playing and let a hero take damage or die.
   - Expected: both heroes' health pips and bars still update and show the right hero. Copy the error text.

## 4. Input blocks

1. Open the pause menu, then close it. Repeat 3 times.
   - Expected: both players can move and attack after each resume. No hero stays frozen.
2. Trigger a cutscene or dialogue that blocks input (room entrance dialogue, shop or story room event, Chaos gate, boss intro). Let it end or skip it.
   - Expected: both players are blocked during the scene and both respond again after it ends.
3. In RoomDuplicated mode, let player 1 pick a door, wait for player 2 to pick a door, and enter the next room.
   - Expected: player 1 stays blocked while waiting. After the room loads, both players can move and attack.
4. Do pause/resume and a cutscene/skip close together, then fight.
   - Expected: no hero is stuck and no Lua error about input or `PlayerIndex`.

## 5. Same weapon, different aspects (WeaponHooks issue #56)

1. In the weapon selection room before a run, give both players the same weapon (for example, the Stygian Blade) with different aspects. Start the run.
   - Expected: both heroes load into the first room. No crash and no Lua error.
2. Attack with both heroes. Then leave the room through an exit door.
   - Expected: each weapon uses its own aspect moves. No crash and no Lua error when leaving the room or loading the next room.
3. If you can, swap or unequip one hero's weapon later in the run, then leave the room.
   - Expected: the other hero's weapon stays equipped and works. No crash when the weapon unloads.
4. If the game crashes, copy the crash log and write down both weapons and aspects.

## 6. Save and load with player 2 boons

1. Give player 2 at least one boon (also give player 1 one). Clear the room so the game saves, then quit to the main menu.
   - Expected: the run can be continued from the main menu.
2. Continue the run.
   - Expected: both heroes are present. Player 2 keeps boons, health, super meter display, and weapon UI. Both HUDs show the right hero. Player 2 can move and fight.
3. Clear another room, quit, and continue again.
   - Expected: the same results. No Lua error on save or load.
4. Optional: let player 1 die, clear a room so the game saves, and continue.
5. Optional: test a save from an older or newer mod version.
   - Expected: missing or wrong-type fields use safe defaults; a newer-version save logs a clear line and keeps the old run data instead of half-loading.
   - Expected: the save works and both heroes load as expected.

## 7. Enemy attacks on both heroes (DumbFireAttack)

1. In a normal fight, stand apart with both heroes and let enemies attack.
   - Expected: enemies target and hit both heroes. Attacks aimed at player 2 still happen, not only attacks aimed at player 1.
2. In the Hades fight (EM4), keep both heroes apart and watch Hades' targeted projectiles (dumb-fire attacks).
   - Expected: projectiles aimed at player 2 still fire and can hit player 2. Player 2 is visible and takes damage. No Lua error.
3. If enemies ignore player 2, write down the enemy name, room, and what player 2 did just before.

## 8. Co-op settings menu and F8 labels hotkey

1. On the main menu, pick **Co-op**, then press **Settings**. Toggle labels, P1 outline, P2 outline, enemy scaling, and both multipliers. Press **Back**, then open Settings again.
   - Expected: the settings page opens and closes with the menu. Values you changed are still shown after you reopen it. The controller selection flow still works.
   - Note: setting names and ON/OFF values now use the 11 supported languages. If a language shows a raw key, write down the key and the language.
   - Config hardening: if `config.lua` is missing or empty, the mod must not crash and must use defaults. Verify by temporarily renaming `config.lua`.
2. Set labels ON and P1/P2 outlines OFF in Settings, then start a run.
   - Expected: in the next run, `P1`/`P2` labels show above both heroes and both outlines are off. After you restart Hades, the menu settings are still kept in `game/scripts/CoopUserConfig.txt`.
3. During a fight, press **F8** three times (OFF, ON, OFF) with both heroes alive.
   - Expected: labels turn off and on for both heroes. Each ON shows one label per hero (no duplicates). No Lua error. If a label stays behind or duplicates, write down the step and log text.
4. Open Settings, change the enemy multipliers, and use Back and Cancel.
   - Expected: the main Co-op screen is usable again with mouse and gamepad. No settings screen stays open or blocks input.

## 9. Enemy scaling

1. Set `EnemyScaling.Enabled = true`, `EnemyHealthMultiplier = 1.5`, `EnemyDamageMultiplier = 1.5` in Settings or `config.lua`, then start a fight.
   - Expected: normal enemies have more health than with scaling off. Their health bar matches their real health. Boss phase changes still work.
2. Let an enemy hit P1 and P2 with melee attacks and with enemy projectiles.
   - Also check enemies with an armor bar (HealthBuffer): armor should scale with enemy health when scaling is on.
   - Expected: both heroes take more damage than with scaling off. Traps, obstacles, and other room damage stay the same. Damage from players to enemies stays the same. Player attacks cannot hurt the other player (PvP stays off).
3. If a hero has an allied unit (summon or companion), check its health.
   - Expected: allied units keep their normal health, not the enemy health multiplier.
4. Turn scaling off (or set both multipliers to 1.0) and fight again.
   - Expected: enemy health and damage are back to normal.

## 10. Hook error log

1. With the default `Debug.LogHookErrors = false`, play normally.
   - Expected: no new `COOP: Lua hook error` messages in the log.
2. If you can force a Lua hook error with `Debug.LogHookErrors = true` (developer build), read the log.
   - Expected: the log shows `COOP: Lua hook error in <hook name>: <message>`, and the error still goes to the game as before.

## 11. Unsupported game build guard

1. Start Hades on a supported build with the mod built from this repo.
   - Expected: the game starts normally and the Co-op gamemode appears. No error dialog.
2. Only if you have a mismatched game build for testing: start Hades with that build.
   - Expected: an error dialog names the missing game symbol and says the Hades build is not supported. The game does not crash, and the mod does not install its hooks.

## 12. Localization (i18n)

1. Start Hades in a non-English language supported by the mod (for example Russian or German). Open the Co-op settings page.
   - Expected: setting names and ON/OFF values show in that language. No raw localization keys (like `CoopMenu_LabelsAbovePlayers`) appear.
2. Check a key that has a placeholder (for example a gamepad name) in a non-English language.
   - Expected: the placeholder is replaced with the value, not left as `{ParamValue}`.
3. If a localization key is missing in the chosen language, the game must fall back to English instead of showing the key or crashing.
   - Expected: English text appears; no crash.

## 13. Player 2 weapon and aspect (aspect selection)

1. On the main Co-op screen, open Settings. Turn `Aspect select` ON. Set `P2 weapon` to the same weapon Player 1 will use. Set `P2 aspect` to another unlocked aspect, for example 2.
   - Expected: the labels show readable names (for example `P2 weapon: Sword`) and the aspect number.
2. Start a run with Player 1 using a known weapon and aspect, for example the Stygian Blade with Aspect of Nemesis. Write down Player 1's aspect.
   - Expected: Player 2 has the chosen weapon and aspect. Player 1 still has their original aspect. No Lua error.
3. Open the trait list for both heroes.
   - Expected: Player 2 has the chosen aspect trait. Player 1 has their original aspect trait.
4. Attack with both heroes, then clear a room and go to the next room.
   - Expected: each hero keeps their own aspect. Player 1's aspect stays unchanged.
5. Return to the main menu. Set `P2 aspect` to a locked aspect, if one is available. Start a new run.
   - Expected: Player 2 gets the game's current aspect for that weapon. No crash. Player 1's aspect is unchanged.
6. Search the log for `HeroEx`, `RunHooks`, and `attempt to index`.
   - Expected: no new Lua errors.

## Test record

| Step | Pass / Fail | Notes (error text, hero, room) |
|---|---|---|
| 1 | | |
| 2 | | |
| 3 | | |
| 4 | | |
| 5 | | |
| 6 | | |
| 7 | | |
| 8 | | |
| 9 | | |
| 10 | | |
| 11 | | |
| 12 | | |
| 13 | | |
