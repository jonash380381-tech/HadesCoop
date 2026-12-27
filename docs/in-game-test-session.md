# In-Game Test Session

This is a short, ordered session for J. It covers all 12 sections of `docs/coop-test-checklist.md`. The detailed checklist stays as the reference.

Time: about 30 minutes. Play in `RoomDuplicated` loot mode first.

## How to collect evidence

- Log file: Hades writes `Player.log` in `%USERPROFILE%\AppData\LocalLow\Supergiant Games\Hades\`.
- When a step fails, copy the last 50 lines around the error, or the line that starts with `COOP:`.
- Send back: the failed step number, the copied log lines, and a short note of what you saw on screen.
- If Hades crashes, send the crash dump from the same folder.
- Run `lua tools/check_player_log.lua Player.log` on your log to see which steps pass or fail.
- Run `bash tools/collect_diagnostics.sh Player.log` to bundle the log, config, meta and save into one zip.
- Presets: set `EnemyScalingPresets.Enabled = true` and `Preset = "Hard"` in config, start a run, check enemies are tougher; set `Preset = "Easy"`, check they are weaker; set `Enabled = false`, check no change.
- Revive timer: set `ReviveTimer.Enabled = true` and `Seconds = 5`, kill Player 2, keep Player 1 alive, check Player 2 revives after 5 seconds; set `Enabled = false`, check instant revive.
- Shared health pool: set `SharedHealthPool.Enabled = true`, take damage as Player 1, check Player 2's bar also drops; set `Enabled = false`, check bars are separate.
- Keepsake: set `KeepsakeSelection.Enabled = true` and `Player2Keepsake = "AthenaKeepsake"`, start a run, check Player 2 has that keepsake; set `Enabled = false`, check default keepsake.
- Menu: open settings, walk both sections, change one toggle in each, confirm every label fits and no double action on a held button.
- Two-player: set Debug.TwoPlayerLog = true in config, play the run, then run `lua tools/check_two_player_log.lua Player.log` (or `lua522`); send the report. Exit code 1 means a mismatch.
- Open rows: boon offer (any chamber with a boon reward, pick different boons for P1 and P2, both apply); Charon shop (buy as P2, gold only P2 drops); chamber door (both must agree on the door); reroll (P2 rerolls own boon); duo boon (both must agree); keepsake (P2 keepsake differs when enabled).

## Steps

1. **Load the mod.** Start Hades with the mod. Open the main menu.
   - See: a **Co-op** game mode button.
   - Log: `Hades Co-op Mod` loaded, no missing-symbol error.
   - Covers: section 1.

2. **Start a co-op run.** Choose Co-op. Player 1 presses keyboard/mouse. Player 2 presses a gamepad.
   - See: both controllers listed, no "Only player 1 can use a keyboard" or "Both players use the same device".
   - Log: no error.
   - Covers: sections 1, 2.

3. **First room fight.** Fight in the first room. Let Player 1 take a hit.
   - See: Player 1 health drops; Player 2 is not hurt by Player 1.
   - Log: no error.
   - Covers: sections 3, 4.

4. **Enemy scaling toggle.** Open Co-op settings. Turn **Enemy scaling** on. Set health and damage to x1.25. Start a new run. Fight one room.
   - See: enemies feel a bit tougher.
   - Log: no `bad config value` line.
   - Covers: sections 8, 9.

5. **Labels and outlines.** In settings, turn P1/P2 labels and outlines on. During the run, press F8.
   - See: labels toggle on and off above heroes.
   - Log: no error.
   - Covers: sections 8, 11.

6. **Room reward (RoomDuplicated).** Clear a reward room. Both players pick a reward.
   - See: each player gets a reward; no reward is granted twice.
   - Log: no `COOP: The game wasn't saved` or loot error.
   - Covers: sections 5, 6.

7. **Shared loot mode.** Set `LootDelivery = "Shared"` in `config.lua`. Restart. Clear a reward room.
   - See: only one reward appears; one player gets it.
   - Log: no error.
   - Covers: section 5.

8. **Save and reload.** Clear a room so the game saves. Save and Quit. Continue the run.
   - See: both players keep their state.
   - Log: no `COOP: The game wasn't saved`.
   - Covers: section 6.

9. **Player death and revive.** Let Player 2 die in a room. Clear the room.
   - See: Player 2 is revived with full health in the next room.
   - Log: no error.
   - Covers: sections 3, 6.

10. **Leave and rejoin.** Let Player 2 leave mid-run. Rejoin.
    - See: Player 2 starts clean, no leftover buffs.
    - Log: no error.
    - Covers: sections 3, 6.

11. **F8 label toggle again.** Press F8 three times during a fight.
    - See: labels toggle each time.
    - Log: no error.
    - Covers: section 11.

12. **Armor scaling check.** Fight an armored enemy with scaling on.
    - See: enemy armor feels scaled.
    - Log: no error.
    - Covers: section 9.

13. **Second keyboard check.** Try to use keyboard for Player 2 in the menu.
    - See: "Only player 1 can use a keyboard".
    - Log: no error.
    - Covers: section 7 (NO-GO confirmed).

14. **Save version check.** Load a save from an older mod version if you have one.
    - See: run loads with safe defaults.
    - Log: no half-load error; or `COOP: save from newer version, skipping` if newer.
    - Covers: section 6.

15. **Quit and clean exit.** Quit to menu, then close Hades.
    - See: no crash.
    - Log: no crash dump.
    - Covers: sections 1, 12.

## Revive on clear check
- Enable ReviveOnClear, kill player 2, clear the room.
- Confirm player 2 is back at the entrance with the chosen health.

## Audio check
- Have both players dash at the same moment; confirm you hear both.

## HUD check (player 2 values distinct)
- Set player 2 health and ammo visibly different from player 1.
- Confirm each bar (health, super meter, gun ammo) matches player 2.

## After the session

Send back the list of failed step numbers, the copied log lines, and any crash dumps. Keep `docs/coop-test-checklist.md` for the full reference.