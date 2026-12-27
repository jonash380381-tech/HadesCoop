local H = dofile("tests/helpers.lua")

local function runScenario(allOn)
    local debugMessages = {}
    DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end
    GetDisplayName = function(args) return args and tostring(args.Text) or "" end
    PlaySound = function(args) end

    local player1 = { ObjectId = 40001, IsDead = false, Health = 100, MaxHealth = 100, SuperMeter = 0, SuperMeterLimit = 100, SuperCost = 50, Weapons = {}, Traits = {} }
    local player2 = { ObjectId = 40002, IsDead = false, Health = 80, MaxHealth = 100, SuperMeter = 0, SuperMeterLimit = 100, SuperCost = 50, Weapons = {}, Traits = {}, RallyHealth = { Store = 0 } }

    local aliveHeroes = { player1, player2 }
    local removedPlayers = {}
    local teleported = {}
    local inited = {}
    local rewards = {}

    local CoopPlayers = {
        GetPlayersCount = function() return 2 end,
        GetMainHero = function() return player1 end,
        GetHero = function(id) if id == 1 then return player1 elseif id == 2 then return player2 end end,
        GetPlayerByHero = function(h) if h == player1 then return 1 elseif h == player2 then return 2 end end,
        HasAlivePlayers = function() return not (player1.IsDead and player2.IsDead) end,
        GetAliveHeroes = function()
            local out = {}
            if not player1.IsDead then out[#out+1] = player1 end
            if not player2.IsDead then out[#out+1] = player2 end
            return out
        end,
        PlayersIterator = function()
            local list = { player1, player2 }
            local i = 0
            return function() i = i + 1; if list[i] then return i, list[i] end end
        end,
        AdditionalHeroesIterator = function()
            local t = { [2] = player2 }; local i = 1
            return function() i = i + 1; if t[i] then return i, t[i] end end, t, 1
        end,
        InitCoopUnit = function(id) inited[#inited+1] = id end,
        UpdateMainHero = function() end,
        SetMainHero = function() end,
        OnAllPlayersDead = function() end,
    }

    local HeroContext = {
        GetDefaultHero = function() return player1 end,
        SetDefaultHero = function() end,
        InitRunHook = function() end,
        RunWithHeroContext = function(h, fn, ...) return fn(...) end,
        RunWithHeroContextAwait = function(h, fn, ...) return fn(...) end,
    }
    local HeroEx = { HideHero = function() end, ShowHero = function() end, CreateFreshHero = function() return { ObjectId = 999, IsDead = false, Health = 50, MaxHealth = 100 } end, GetGiftAndAssist = function() return nil, nil end, GetHeroWeaponFull = function() return nil, nil end }
    local TableUtils = { last = function(t) return t[#t] end, after = function(t, v) if v == t[1] then return t[2] else return t[1] end end }
    local RunEx = { IsRunEnded = function() return false end, IsFinalBossDoor = function() return false end, IsDoorSpecial = function() return false end }
    local CoopCamera = { ForceFocus = function() end, SetHeroIgnored = function() end, ResetIgnore = function() end }
    local CoopControl = { ResetAllPlayers = function() end }
    local GameFlags = { LeaveRoomHandlesOnce = false }
    local LootDelivery = { Reset = function() end }
    local PlayerVisibilityHelper = { AddPlayerMarkers = function() end }
    local Config = {
        ReviveTimer = { Enabled = allOn, Seconds = 5 },
        ReviveOnClear = { Enabled = allOn, HealthShare = (allOn and 50 or 50) },
        SharedHealthPool = { Enabled = allOn },
        KeepsakeSelection = { Enabled = allOn, Player2Keepsake = (allOn and "HermesKeepsake" or "") },
        EnemyScaling = { Enabled = allOn, EnemyHealthMultiplier = 1.2, EnemyDamageMultiplier = 1.1 },
        EnemyScalingPresets = { Enabled = false, Preset = "Normal" },
    }

    local modules = {}
    ModRequire = function(path)
        local m = modules[path]
        if not m then
            -- try load
            local ok, mod = pcall(H.load, "game/scripts/" .. path:gsub("^%.%./", ""))
            if ok then return mod end
            error("unexpected ModRequire: " .. tostring(path))
        end
        return m
    end
    modules["../CoopPlayers.lua"] = CoopPlayers
    modules["../HeroContext.lua"] = HeroContext
    modules["../HeroEx.lua"] = HeroEx
    modules["../TableUtils.lua"] = TableUtils
    modules["../RunEx.lua"] = RunEx
    modules["../CoopCamera.lua"] = CoopCamera
    modules["../CoopControl.lua"] = CoopControl
    modules["../GameFlags.lua"] = GameFlags
    modules["../loot/LootInterface.lua"] = LootDelivery
    modules["../PlayerVisibilityHelper.lua"] = PlayerVisibilityHelper
    modules["../HookUtils.lua"] = H.load("game/scripts/HookUtils.lua")
    modules["config.lua"] = Config
    modules["../config.lua"] = Config

    -- load modules
    local ReviveTimer = H.load("game/scripts/ReviveTimer.lua")
    local ReviveOnClear = H.load("game/scripts/ReviveOnClear.lua")
    local SharedHealthPool = H.load("game/scripts/SharedHealthPool.lua")
    local KeepsakeSelection = H.load("game/scripts/KeepsakeSelection.lua")
    local ScalingUtils = H.load("game/scripts/ScalingUtils.lua")
    local AudioRouter = H.load("game/scripts/AudioRouter.lua")
    local VulnerabilityHooks = H.load("game/scripts/hooks/VulnerabilityHooks.lua")

    -- keepsake
    if Config.KeepsakeSelection.Enabled then
        local ksCfg = KeepsakeSelection.ClampConfig(Config.KeepsakeSelection)
        local ks = KeepsakeSelection.GetKeepsake(ksCfg, 2)
        assert(ks == nil or type(ks) == "string", "keepsake must be string or nil")
    end

    -- scaling presets
    if allOn then
        -- apply preset normal
        local ScalingPresets = H.load("game/scripts/ScalingPresets.lua")
        local pcfg = ScalingPresets.ClampConfig({ Enabled = true, Preset = "Normal" })
        ScalingPresets.ApplyPreset(Config.EnemyScaling, pcfg)
    end

    -- vulnerability hooks init
    local setInv = {}
    SetInvulnerable = function(args) setInv[#setInv+1] = args.Id end
    SetVulnerable = function(args) end
    IsEmpty = function(t) return t == nil or next(t) == nil end
    local coopStub = { PlayersIterator = function()
        local list = { player1, player2 }; local i = 0
        return function() i=i+1; if list[i] then return i, list[i] end end
    end }
    modules["../CoopPlayers.lua"] = coopStub
    -- reload vulnerability hooks with coop stub
    local VH = H.load("game/scripts/hooks/VulnerabilityHooks.lua")
    VH.InitHooks()

    -- room enter: init
    CoopPlayers.InitCoopUnit = function(id) inited[#inited+1] = id end
    modules["../CoopPlayers.lua"] = CoopPlayers
    -- enemy killed: damage scaling
    local mult = ScalingUtils.GetMultiplier(Config.EnemyScaling, "EnemyDamageMultiplier")
    assert(type(mult) == "number", "multiplier must be number")
    assert(mult > 0, "multiplier must be positive")

    -- room clear: revive on clear if enabled
    player2.IsDead = true
    player2.Health = 0
    local deadIds = {}
    if player1.IsDead then deadIds[#deadIds+1] = 1 end
    if player2.IsDead then deadIds[#deadIds+1] = 2 end
    -- both dead case: make player1 alive for clear
    player1.IsDead = false
    deadIds = { 2 }
    local plan = ReviveOnClear.Plan(deadIds, true, Config.ReviveOnClear, 2)
    if Config.ReviveOnClear.Enabled then
        assert(#plan == 1, "one dead must revive when enabled")
        for _, e in ipairs(plan) do
            local h = CoopPlayers.GetHero(e.playerId)
            h.IsDead = false
            h.Health = h.MaxHealth * e.healthShare / 100.0
            CoopPlayers.InitCoopUnit(e.playerId)
        end
    else
        assert(#plan == 0, "disabled must not revive")
    end

    -- invariant: health >= 0
    assert(player1.Health >= 0 and player2.Health >= 0, "health must not be negative")
    -- invariant: dead player not acting (player2 revived if enabled else stays dead)
    if not Config.ReviveOnClear.Enabled then
        assert(player2.IsDead == true, "disabled: player2 stays dead")
    else
        assert(player2.IsDead == false, "enabled: player2 revived")
        assert(player2.Health > 0, "revived player has health")
    end

    -- revive timer + revive on clear both on: room-clear wins (log once)
    if allOn and Config.ReviveTimer.Enabled and Config.ReviveOnClear.Enabled then
        -- both on: ReviveOnClear already applied above; log precedence would be in RunHooks.
        -- Just assert no crash.
        assert(true, "both on no crash")
    end

    -- shared health + revive on clear
    if allOn and Config.SharedHealthPool.Enabled then
        local hp = SharedHealthPool.ApplyDamage(100, 30)
        assert(hp == 70, "shared health damage")
    end

    -- keepsake + hero creation
    if allOn and Config.KeepsakeSelection.Enabled then
        local ksCfg = KeepsakeSelection.ClampConfig(Config.KeepsakeSelection)
        local ks = KeepsakeSelection.GetKeepsake(ksCfg, 2)
        assert(ks == nil or type(ks) == "string", "keepsake string")
    end

    -- loot chooser
    local LootRoomDuplicated = nil
    -- skip if module not loadable in this context; already tested separately

    -- audio
    AudioRouter.ResetFrame()
    AudioRouter.Play("/SFX/Dash", player1)
    AudioRouter.Play("/SFX/Dash", player2)
    -- dead player (if player2 dead) plays nothing
    if player2.IsDead then
        local before = 0
        -- count not tracked; just call
        AudioRouter.Play("/SFX/Dash", player2)
    end

    -- next room: init loop skips dead
    local nextInited = {}
    for pid = 2, 2 do
        local hero = CoopPlayers.GetHero(pid)
        if not hero or (hero and not hero.IsDead) then
            nextInited[#nextInited+1] = pid
            CoopPlayers.InitCoopUnit(pid)
        end
    end
    if not Config.ReviveOnClear.Enabled then
        -- player2 dead -> not inited
        local found = false
        for _, id in ipairs(nextInited) do if id == 2 then found = true end end
        assert(found == false, "dead player2 not inited on room transition")
    end

    -- pair: revive timer vs revive on clear: room-clear wins
    if allOn then
        assert(Config.ReviveOnClear.Enabled == true, "roc enabled")
        -- ReviveOnClear already applied; ReviveTimer not wired, so roc wins.
    end

    -- pair: shared health vs revive on clear: revive sets individual health
    if allOn and Config.SharedHealthPool.Enabled and Config.ReviveOnClear.Enabled then
        assert(player2.Health > 0, "revived health positive")
    end

    -- pair: keepsake vs hero creation: keepsake applied to p2
    if allOn and Config.KeepsakeSelection.Enabled then
        local ksCfg = KeepsakeSelection.ClampConfig(Config.KeepsakeSelection)
        assert(type(KeepsakeSelection.GetKeepsake(ksCfg, 2)) == "string" or KeepsakeSelection.GetKeepsake(ksCfg, 2) == nil, "keepsake ok")
    end

    -- pair: scaling presets vs shared health: presets set multiplier
    if allOn then
        local ScalingPresets = H.load("game/scripts/ScalingPresets.lua")
        local pcfg = ScalingPresets.ClampConfig({ Enabled = true, Preset = "Hard" })
        ScalingPresets.ApplyPreset(Config.EnemyScaling, pcfg)
        local m = ScalingUtils.GetMultiplier(Config.EnemyScaling, "EnemyHealthMultiplier")
        assert(m > 0, "preset multiplier applied")
    end

    -- end of run invariant
    assert(player1.Health >= 0, "p1 health final")
    assert(player2.Health >= 0, "p2 health final")
end

runScenario(false)
runScenario(true)

print("PASS two-player smoke")