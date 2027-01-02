# Two-player audit

| Feature | Player 1 | Player 2 | Simultaneous | Late joiner | Dead player | Proven by test | Needs game |
|---|---|---|---|---|---|---|---|
| Boon offer/selection | Own offer via hero context | Own offer via hero context | Each picks own | Joins with default state | Dead player skipped | No (game API) | Checkable by log (boon_offered) |
| Keepsake selection | Default keepsake | Can differ via KeepsakeSelection (wired in CoopPlayers) | Independent | Joins with default keepsake | Dead player keeps own | KeepsakeSelection + CoopPlayers tests | Fixed and tested |
| Charon shop purchase | Own currency | Own currency | Each buys own | Joins with default gold | Dead player cannot buy | No (game API) | Checkable by log (charon_open) |
| Chamber door choice | Shared room pick | Shared room pick | Both must agree | N/A | Dead player follows | No (game API) | Checkable by log (chamber_reward) |
| Boon rarity reroll | Own reroll charge | Own reroll charge | Independent | Joins with default charges | Dead player keeps charge | No (game API) | Checkable by log |
| Duo/co-op boon choice | Shared offer | Shared offer | Both must agree | N/A | Dead player follows | No (game API) | Manual (not logged) |
| Health and revive | Own health bar (unless shared pool) | Own health bar (unless shared pool) | Independent damage | Joins with full health | Revive timer applies if enabled | ReviveTimer, SharedHealthPool tests | Yes |
| Death and respawn | Own death state | Own death state | Independent | Joins alive | Dead player waits for revive | CoopPlayers tests | Yes |
| Reward/loot guard | Skips nil room | Skips nil room | Independent | Joins with no loot | Dead player skipped | Loot tests | Yes |

## Bugs found and fixed in the harness

- KeepsakeSelection.GetKeepsake returns nil for player 1 so player 1 keeps the default keepsake.
- SharedHealthPool.Split rounds health and clamps to zero.
- ReviveTimer resets on MarkRevived and Reset.

## System findings (two-player)

- CoopCamera: follows all alive players via LockCamera with Ids list; reuses cached units table. Works. Open check: verify both players stay on screen when far apart.
- Enemy targeting: GetTargetIdHook picks nearest alive hero across all players; scaling applies to all enemies. Works. Open check: verify enemies target player 2 when closer.
- Damage and health: OnHit applies damage to the victim hero and updates the right health UI. Fixed player 2 super meter UI to use player 2 data.
- HUD and text boxes: player 2 has own bars via SecondPlayerUI. Fixed super meter and gun UI to use player 2 data. Open check: verify text boxes do not overlap.
- Room transition and death: one player's death does not end the run; respawn uses InitCoopUnit. Open check: verify respawn location for player 2.
- Pause and menu: menu control switches per player. Open check: verify one player's pause does not freeze the other.

## CurrentRun.Hero usage audit

| File | Line | What it does | Group |
|---|---|---|---|
| CoopPlayers.lua | 270 | Sets player 1 slot to main hero at init | global (player 1 is main) |
| loot/LootShared.lua | 47 | Picks hero for reward, defaults to main | global (fallback) |
| loot/LootRoomDuplicated.lua | 301,377,404,412,421,452 | Chooser rotation across alive heroes | tested by mock (chooser moves p1->p2, clears on last, late joiner sees current) |
| hooks/SaveHooks.lua | 31,71,78,82 | Save/restore main hero | global (main hero) |
| hooks/RunHooks.lua | 223,227,235,236,240,260,309 | Death and respawn handling | tested by mock (no auto-respawn by default; ReviveOnClear option revives on room clear) |
| ReviveOnClear.lua | Plan | Dead player revive on room clear | tested by mock (one dead revives, both dead does nothing, clamp, disabled) |
| hooks/LootHooks.lua | 28,34 | Blind loot uses current hero | per-player context |
| hooks/ControlHooks.lua | 59 | Maps control to player by hero | per-player |
| hooks/UIHooks.lua | 150,153,201 | Flash and weapon equip sound | global (main hero UI) |
| hooks/VulnerabilityHooks.lua | 33,53 | Invulnerability per player | fixed: now all players |
| hooks/MenuHooks.lua | 43 | Boon trait capture | per-player context |
| SecondPlayerUI.lua | 90,396,413,476,592,719 | Player 2 HUD | fixed: uses player 2 data |
| HeroContext.lua | 34,38,39 | Default hero handling | global |
| GameModifed.lua | 101 | Advanced tooltip guard | global |
| CombinedTraitsUI.lua | 25,33 | Trait menu hero switch | per-player context |

### Fixed
- VulnerabilityHooks now applies invulnerability to all players instead of only player 1.

### Unclear (needs game)
- RunHooks death/respawn: verify player 2 respawns at the right place.
- LootRoomDuplicated chooser: verify both players get rewards in order.

## Combinations

- Revive timer vs ReviveOnClear: ReviveOnClear wins (room-clear revive applies; timer is config-only).
- Shared health vs ReviveOnClear: ReviveOnClear sets individual health; shared pool not updated.
- Keepsake vs hero creation: keepsake applied to player 2.
- Scaling presets vs shared health: presets set multipliers; no conflict.

## Audio

- UIHooks weapon equip sound: fixed to use equipping hero.
- SecondPlayerUI ammo recharge sound: fixed to use player 2.
- AudioRouter added with per-frame cap.

| Sound | Player 2 gets it |
|---|---|
| Weapon equip chunk | yes (UIHooks fixed) |
| Bloodstone ammo recharge | yes (SecondPlayerUI fixed) |
| Dash/attack/death | game engine (per hero) |

## C++ findings

| File | Line | What it does | Verdict |
|---|---|---|---|
| CoopContext.cpp | CreatePlayer | Picks last free player slot | reverted (no compile check available) |
| CoopContext.cpp | CreatePlayerUnit | Clones base player 1 unit for new player | correct (player 1 is the template) |
| PlayerManagerExtension.cpp | RemovePlayer | Clears the player slot | changed: no raw delete (WP11); small leak; needs Windows build + game check |
| PlayerManagerExtension.cpp | CreatePlayer | Assigns controller 1 to every player | needs game (controller routing) |
| LuaFunctionDefs.cpp | all | Uses player index arg | correct |

## Follow-ups (1-6, 10)

1. WP11 C++ cleanup: raw delete removed. No verified Hades remove-player symbol exists; slot is cleared and the Player object leaks. Needs Windows build + game check.
2. Enemy projectile scaling: damage already scaled in DamageHooks; summon scaling skipped (allied units). Needs in-game check.
3. Duo boon offers: handled in MenuHooks (ShowAwardMenu wrap). Needs in-game check.
4. Player 2 aspect/weapon: AspectSelection module and menu toggle added; locked aspects and mid-run change need the game.
5. Save/resume two-player run: not implemented.
6. Boss balance: Hydra/Hades hooks present; needs in-game tuning.
10. Log checker: tools/check_player_log.lua; counts added.

## C++ status on this machine

No C++ file was compiled or run here. All C++ files are unchecked.

Files to check in game:
- game/src/main.cpp
- game/src/CoopContext.cpp
- game/src/HookTable.cpp
- game/src/extensions/PlayerManagerExtension.cpp
- game/src/extensions/LuaFunctionDefs.cpp

J must run:
1. Build with MSVC (see tools/cpp_syntax_check.md).
2. Load the mod in Hades.
3. Create and remove a second player; check no crash.
4. Assign a gamepad to player 2; check player 2 moves.
5. Check the log for missing symbols.

## Open in-game steps

### RunHooks death and respawn
- Do: let player 2 die in a normal room, then clear the room and move to the next room.
- Correct: player 2 respawns at the room entrance with their own health and state; player 1 is unaffected.
- If wrong: note which player respawns, where, and whether health/state is stale.

### LootRoomDuplicated chooser
- Do: in a duplicated loot room, let player 1 pick a door, then player 2 pick a door.
- Correct: each player gets their own reward; the chooser moves from player 1 to player 2; a late joiner sees the current chooser.
- If wrong: note who gets the choice, whether both can take it, and what a late joiner sees.

## Still needs the real game

- Boon/choice screens: verify each player gets their own offer and can pick independently.
- Late joiner: verify state is clean.
- Dead player during choice: verify no lock-out.