# Test sheet 0.5.0

Toggle notes per step. Do steps 1-15 and 17 in one session. Step 16 needs a restart.

1. Start two players. Both spawn. Correct: two heroes on screen. (toggles: none)
2. Pick a boon for each player. Correct: each gets own boon. (toggles: none)
3. Pick keepsake for player 2. Correct: player 2 has chosen keepsake. (toggle: KeepsakeSelection on, Coop section)
4. Check both health bars and super meters. Correct: each matches own numbers. (toggles: none)
5. One player invulnerable, other not. Correct: only one takes no damage. (toggles: none)
6. ReviveOnClear: turn on "Revive on clear" in Coop section. Kill player 2, clear room. Correct: player 2 back at entrance with chosen health. (toggle: ReviveOnClear on)
7. Both players dash at same moment. Correct: hear both. (toggles: none)
8. Log check: turn on Debug.TwoPlayerLog (Debug section). Run: `lua tools/check_player_log.lua player.log`. Correct: prints OK. Example healthy line: `[Info] Co-op game mode`. (toggle: Debug.TwoPlayerLog on)
9. Diagnostics: run `bash tools/collect_diagnostics.sh`. Correct: creates coop-diagnostics-<timestamp>.zip with system.txt and logs. (toggles: none)
10. Defaults check: all toggles off. Correct: run feels like base game. (toggles: all off)
11. ReviveTimer: turn on "Revive timer" (Coop section), set Seconds 5. Kill player 2, wait. Correct: revives after 5s. (toggle: ReviveTimer on)
12. Controller check: move player 2's controller. Correct: only player 2 moves. (toggles: none)
13. Safe mode: turn on "Safe mode" (Coop section). Correct: all optional features off, mod behaves like plain co-op. (toggle: SafeMode on)
14. Menu weapon button: open Settings, Co-op section. Press "P2 weapon" again and again. Correct: label cycles Default, Sword, Spear, Shield, Bow, Fists, Gun, then Default. No names like SwordWeapon show. (toggles: none)
15. Menu aspect buttons: press "P2 aspect". Correct: label cycles 1, 2, 3, 4, then 1. Turn "Aspect select" on. Pick a weapon and an unlocked aspect for player 2. Start a run. Correct: player 2 has that weapon and aspect; player 1 is unchanged. If the aspect is locked, player 2 gets the game's current aspect for that weapon and the game does not crash. (toggle: AspectSelection on)
16. Saved user config: change two settings, for example "Labels above players" ON and "P2 weapon" Bow. Close the menu and quit Hades. Start Hades again. Open Settings. Correct: both settings are still set. Also check that the file `game/scripts/CoopUserConfig.txt` exists. If it is missing, search the log for `COOP: could not save user config`. (toggles: as set)
17. Nil-safety checks. Do these three checks:
    a. Let player 2 die and clear the room. Go through the exit door so player 2 respawns. Correct: no crash.
    b. Trigger invulnerability (room clear or a boon). Correct: no crash; both players stay invulnerable as before.
    c. Let player 2 leave and rejoin. Open the settings menu. Correct: no crash.
    In all three, the log has no Lua error. Search the log for `HeroEx`, `RunHooks`, `VulnerabilityHooks`, and `attempt to index`. (toggles: none)

## If something goes wrong
- Turn Debug.TwoPlayerLog off in Debug section.
- Log file: player.log in the game folder.
- Send back the log file and the diagnostics zip.
- To reset saved menu settings, close Hades and delete `game/scripts/CoopUserConfig.txt`.