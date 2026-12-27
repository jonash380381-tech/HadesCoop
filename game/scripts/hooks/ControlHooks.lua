--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type CoopPlayers
local CoopPlayers = ModRequire "../CoopPlayers.lua"
---@type HeroContext
local HeroContext = ModRequire "../HeroContext.lua"
---@type HookUtils
local HookUtils = ModRequire "../HookUtils.lua"
---@type GameModifed
local GameModifed = ModRequire "../GameModifed.lua"

local _OnControlPressed = OnControlPressed
OnControlPressed = function(args)
    if args[1] == "AdvancedTooltip" then
        -- override control here
        args[2] = GameModifed.AdvancedTooltipModifedHandler
    end
    _OnControlPressed {
        args[1],
        function(triggerArgs)
            local hero = CoopPlayers.GetHero(triggerArgs.mPlayerIndex)
            if hero then
                HeroContext.RunWithHeroContext(hero, args[2], triggerArgs)
            end
        end
    }
end

local function WrapInputBlockHook(hookName)
    HookUtils.wrap(hookName, function(baseFun, argumenst)
        if argumenst.PlayerIndex then
            baseFun(argumenst)
        else
            local originalPlayerIndex = argumenst.PlayerIndex
            local ok, err = pcall(function()
                for playerId = 1, CoopPlayers.GetPlayersCount() do
                    argumenst.PlayerIndex = playerId
                    baseFun(argumenst)
                end
            end)
            argumenst.PlayerIndex = originalPlayerIndex
            if not ok then
                error(err, 0)
            end
        end
    end)
end

WrapInputBlockHook("AddInputBlock")
WrapInputBlockHook("RemoveInputBlock")

HookUtils.wrap("NotifyOnControlPressed", function(baseFun, argumenst)
    if argumenst.PlayerIndex then
        baseFun(argumenst)
    elseif argumenst.Notify == "FishingInput" then
        local playerId = CoopPlayers.GetPlayerByHero(CurrentRun.Hero) or 1
        argumenst.PlayerIndex = playerId
        baseFun(argumenst)
    else
        baseFun(argumenst)
    end
end)

-- F8 toggles the P1/P2 labels above both heroes during a run.
if OnKeyPressed then
    OnKeyPressed {
        "F8",
        Name = "CoopToggleTextAbovePlayers",
        function(triggerArgs)
            local PlayerVisibilityHelper = ModRequire "../PlayerVisibilityHelper.lua"
            PlayerVisibilityHelper.ToggleTextAbovePlayers()
        end,
    }
end
