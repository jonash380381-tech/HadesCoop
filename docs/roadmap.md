# Roadmap (after in-game test passes)

Ranking is by value for two players on one screen.

## Features to build next

1. **Shared health pool toggle.** Option to pool both players' health into one bar. Lua-only. Touches `CoopPlayers.lua`, `SecondPlayerUI`, `DamageHooks.lua`. Risk: medium. Test: take damage, check both bars move together.
2. **Per-player keepsake selection.** Let Player 2 pick a different keepsake at run start. Lua-only. Touches `HeroEx.lua`, `CoopPlayers.lua`. Risk: low. Test: start run, check Player 2 keepsake trait.
3. **Revive timer instead of instant revive.** Dead player revives after N seconds if the other player stays alive. Lua-only. Touches `CoopPlayers.lua`, `RunHooks.lua`. Risk: medium. Test: kill Player 2, wait, check revive.
4. **Split-screen camera option.** Optional split view when players are far apart. Needs C++ camera work. Touches `CoopCamera.lua`, C++ camera hooks. Risk: high. Test: move players apart, check split.
5. **Per-player god boon tracking.** Show which god each player has boons from. Lua-only. Touches `CombinedTraitsUI.lua`. Risk: low. Test: open traits menu, check both players.
6. **Co-op specific achievements.** Track co-op runs for achievements. Lua-only. Touches `RunHooks.lua`, `GameState`. Risk: low. Test: finish a run, check achievement flag.
7. **Adjustable enemy scaling presets.** Named presets (Easy/Normal/Hard) in settings. Lua-only. Touches `CoopMenu.lua`, `config.lua`. Risk: low. Test: cycle presets, check multiplier.
8. **Player 2 weapon selection at start.** Let Player 2 choose weapon. Lua-only. Touches `HeroEx.lua`, `CoopPlayers.lua`. Risk: medium. Test: start run, check Player 2 weapon.
9. **Better death presentation.** Show which player died and who revived. Lua-only. Touches `RunHooks.lua`, `UIHooks.lua`. Risk: low. Test: kill Player 2, check text.
10. **Controller remapping per player.** Let each player remap. Needs C++ input work. Touches `CoopControl`, C++ input hooks. Risk: high. Test: remap, check input.

## Lua-only vs C++/symbol work

- Lua-only: 1, 2, 3, 5, 6, 7, 8, 9.
- C++ or Hades symbol work: 4, 10.

## Do not build

- Per-player separate saves: breaks the shared run state and save format.
- Online netcode: out of scope; use Parsec.
- Changing the save format version without migration: breaks old saves.
- Disabling PvP damage globally via game flag edits that persist across runs: can corrupt run state. Use the existing hook instead.