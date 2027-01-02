--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@class CoopModConfig
local Config = {
    -- Choose loot delivery type here
    -- Possible values: "Shared", "RoomDuplicated"
    --
    -- Shared - rooms generate one reward. Only one player can pick it up.
    -- The game has a query that select a player context for a reward.
    -- E.g. Player 1 boon room, meta progress room, Player 2 boon room, Player 1 boon room...
    --
    -- RoomDuplicated - rooms generate two reward for each player.
    LootDelivery = "RoomDuplicated",

    -- This config is used for the "RoomDuplicated" loot delivery option
    RoomDuplicatedDelivery = {
        -- Enables duplication of the Chaos boons.
        DuplicateChaosBoon = false;
    },

    -- Optional enemy scaling for two players. Defaults keep the game unchanged.
    EnemyScaling = {
        -- Turns enemy scaling on or off.
        Enabled = false;
        -- Multiplier for enemy max health and current health. Must be a number greater than 0.
        EnemyHealthMultiplier = 1.0;
        -- Multiplier for damage from enemies to players. Must be a number greater than 0.
        EnemyDamageMultiplier = 1.0;
    },
    Player1HasOutline = true;
    Player1Outline = {
        R = 0,
        G = 0,
        B = 200,
        Opacity = 0.6,
        Thickness = 2,
        Threshold = 0.6,
    };
    Player2HasOutline = true,
    Player2Outline = {
        R = 0,
        G = 200,
        B = 0,
        Opacity = 0.6,
        Thickness = 2,
        Threshold = 0.6,
    };
    -- Optional named presets for enemy scaling. Defaults keep the game unchanged.
    EnemyScalingPresets = {
        -- Turns preset mode on or off. Off by default.
        Enabled = false,
        -- One of "Easy", "Normal", "Hard".
        Preset = "Normal",
    },
    -- Revive timer: dead player revives after N seconds if partner stays alive.
    -- Off by default: instant revive is the familiar behavior.
    ReviveTimer = {
        Enabled = false,
        Seconds = 5,
    },
    -- Revive on room clear: dead player comes back at room entrance with a health share.
    -- Off by default.
    ReviveOnClear = {
        Enabled = false,
        HealthShare = 50,
    },
    -- Shared health pool: both players share one health bar.
    -- Off by default: could surprise players expecting separate bars.
    SharedHealthPool = {
        Enabled = false,
    },
    -- Per-player keepsake selection: let Player 2 pick a different keepsake.
    -- Off by default: could surprise players expecting the default keepsake.
    KeepsakeSelection = {
        Enabled = false,
        Player2Keepsake = "",
    },
    -- Per-player aspect/weapon selection: let Player 2 pick a different weapon.
    -- Off by default: could surprise players expecting the default weapon.
    AspectSelection = {
        Enabled = false,
        Player2Weapon = "",
        Player2Aspect = 1,
    },
    TextAbovePlayersEnabled = false;
    TextAbovePlayersParams = {
        -- CreateTextBox params
        OffsetX = 0,
        OffsetY = -150,
        FontSize = 28,
        Color = { 255, 255, 255, 255 },
        ShadowColor = { 0, 0, 0, 240 },
        ShadowOffset = { 0, 2 },
        ShadowBlur = 0,
        OutlineThickness = 3,
        OutlineColor = { 0, 0, 0, 1 },
        Font = "AlegreyaSansSCRegular",
        Justification = "Center"
    },
    -- Safe mode: turns all optional features off at once.
    SafeMode = false,
    Debug = {
        OneHit = false,
        P1GodMode = false,
        P2GodMode = false,
        -- Logs Lua hook errors with DebugPrint, then raises the error again.
        LogHookErrors = false,
        -- Logs one line per two-player choice event for verification.
        TwoPlayerLog = false,
    }
}

return Config
