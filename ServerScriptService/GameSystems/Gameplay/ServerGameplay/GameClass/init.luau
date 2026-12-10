local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared
local SharedAssets = ReplicatedStorage.Assets
local ServerAssets = ServerStorage.Assets
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local EncounterExtensions = require(script.EncounterExtensions)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameModifiers = require(script.GameModifiers)
local GamePlayerClass = require(script.GamePlayerClass)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local MapClass = require(script.Parent.MapClass)
const MatchRules = require("@self/MatchRules")
local Nodes = require(ReplicatedStorage.Nodes)
local OnboardingFunnel = require(ServerScriptService.SharedSystems.AnalyticSystem.OnboardingFunnel)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local ReplicaUtils = require(Shared.ReplicaUtils)
const RewardPickups = require("@self/RewardPickups")
local RiftClass = require(ServerScriptService.GameSystems.RiftSystem.RiftClass)
local Signal = require("@packages/Signal")
local SummonClass = require(ServerScriptService.GameSystems.SummonsSystem.SummonClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local VotePromptClass = require(ServerStorage.Modules.VotePromptClass)
local FunnelSteps = OnboardingFunnel.Steps

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("GameState")
local activeGames: { [string]: Class } = {}

local DefaultSettings = {
    StartingYen = 600,
    YenPerKill = 60,
    StartingBaseHealth = 3,
    GameStartVoteTime = nil,
    IntermissionTime = 2,
    UnitManagement = false,
    YenManagement = false,
    EndGameOnWaveCompleted = true,

    IntermissionVisualDisabled = false,

    EnemyIterationDelay = 0.5, -- 0.75

    WaveSkipEnabled = true,
    WaveSkipVoteTime = 30,
    WaveSkipAfterDuration = 5,
    WaveSkipKillPercentage = 0.5, -- 0.7
    MaxWaveIncomeIncrease = 30
}
export type Settings = typeof(DefaultSettings)

local AutoRejoinSettings = {
    IdleTime = 15 * 60,
    ActiveTime = 7.5 * 60,
    MaxWave = 9e9,
    CheckRate = 5
}

export type Parameters = {
    Gamemode: string?,
    MapName: string?,
    ActName: string?,
    Difficulty: string?,
    Modifiers: { [string]: any }?,
    Resistances: { [string]: any }?,
    Settings: Settings?,
    Host: Player?,
    ExtraData: { [string]: any }?,
    LeaderboardDisabled: boolean?,
    SessionTime: number?,
    AutoRejoinData: {}?,
    SessionRewardHistory: {}?
}

export type CurrentGameState = "Victory" | "Lose" | "InProgress"

export type EnemyBatch = {
    Type: string,
    Count: number?,
    Modifiers: { string }?,
    Delay: number?,
    Iteration: number?,
    Path: number?
}

local GameClass = {
    PlayerGames = {},
    DefaultSettings = DefaultSettings
}
GameClass.__index = GameClass

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Settings: Settings,
        MapClass: MapClass.Class,
        TimeManager: TimeManager.Class,

        GameID: string?, -- this one keeps the same if you restart the match
        AttemptID: string?, -- it changes if you restart the match

        GlobalGameStartTime: number,
        LocalGameStartTime: number,
        Result: boolean?,
        IsDestroying: boolean?,
        AutoRejoining: boolean?,
        AutoRejoiningPlayers: { [Player]: boolean },
        AutoRejoinData: {}?,
        SessionRewardHistory: {}?,

        EnemyModels: {},
        Enemies: { EnemyClass.Class },
        Summons: { SummonClass.Class },
        PathSpawnHistory: { [string]: number },
        LastPathIndex: number,
        PlayerGroup: PlayerGroupClass.Class,
        GamePlayers: { [Player]: GamePlayerClass.Class },
        GameModifiers: GameModifiers.Class,

        MapData: {
            ProgressionIndex: number
        },
        ActData: {
            ProgressionIndex: number,
            Waves: { [number]: EnemyBatch }
        },
        Waves: { [number]: EnemyBatch },
        LastWaveStartTime: number,
        SpawnedWaves: { [number]: number }?,
        WaveCompleted: boolean?,

        -- Signals
        UnitAdded: Signal.Signal<UnitClass.Class>,
        UnitRemoved: Signal.Signal<UnitClass.Class>,

        SummonAdded: Signal.Signal<EnemyClass.Class>,
        SummonRemoved: Signal.Signal<EnemyClass.Class>,
        GameStateChanged: Signal.Signal<CurrentGameState>,

        EnemyAdded: Signal.Signal<EnemyClass.Class>,
        EnemyRemoved: Signal.Signal<EnemyClass.Class>,
        Destroying: Signal.Signal<>,
        GameStarted: Signal.Signal<>,
        GameEnded: Signal.Signal<boolean, {}?>,
        GameRestarted: Signal.Signal<boolean, {}?>,
        WaveStarted: Signal.Signal<number>,
        WaveEnded: Signal.Signal<number>,
        WaveCleared: Signal.Signal<number>,
        WaveSkipAllowed: Signal.Signal<number>,
        EnemyKilled: Signal.Signal<Player, EnemyClass.Class>,
        PickupCollected: Signal.Signal<Types.GameRewardPickup, Player>,
        GamePlayerAdded: Signal.Signal<GamePlayerClass.Class>,
        GamePlayerRemoved: Signal.Signal<Player>,
        GamePlayerRemoving: Signal.Signal<Player, GamePlayerClass.Class>,
        HostChanged: Signal.Signal<Player>,
        RewardsShown: Signal.Signal<>,

        BaseShieldChanged: Signal.Signal<number>,
        BaseHealthChanged: Signal.Signal<number>,

        GameMaid: Maid.Class,
        Maid: Maid.Class
    },
    GameClass
))

function GameClass.new(params: Parameters?, mapClass: {}?, class: {}?)
    local params: Parameters = params or {}
    local autoRejoinData = params.AutoRejoinData
    local sessionRewardHistory = params.SessionRewardHistory
    local sessionTime = tonumber(params.SessionTime) or 0
    params.AutoRejoinData = nil
    params.SessionRewardHistory = nil
    params.SessionTime = nil

    local gameSettings: Settings = TableUtils.Reconcile(params.Settings or {}, DefaultSettings)
    local playerGroup = PlayerGroupClass.new()
    local timeManager = TimeManager.new()
    timeManager.Time = sessionTime

    local self = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken :: any,
            WriteLib = ReplicatedStorage.ReplicaWriteLib,
            Data = {
                Wave = 0,
                MaxWave = 15,
                Intermission = nil, -- :number?

                WaveIncomeEnabled = true,
                FarmIncomeEnabled = true,

                GlobalUnitPlacementCap = nil,

                BaseHealth = gameSettings.StartingBaseHealth or 3,
                BaseShield = 0,
                EnemyCount = 0,

                Host = params.Host,
                MVP = nil,
                Active = false,
                Players = {},
                Parameters = params,

                GameTime = 0,
                SessionTime = sessionTime,
                GameIncrement = 0,

                GameSpeed = timeManager.Speed,
                EndTime = nil,
                RewardPickups = {},
                SessionStats = {},
                GameResistances = {},

                Tutorial = nil,
                LeaderboardDisabled = params.LeaderboardDisabled
            }
        }),

        GameID = nil,
        MapData = nil,
        ActData = nil,
        Waves = {},
        Result = nil,
        Settings = gameSettings,
        Scaling = {},

        MapClass = nil,
        WavesPaused = false,
        TimeManager = timeManager,
        PlayerGroup = playerGroup,
        GamePlayers = {},

        EnemyModels = {},
        Enemies = {},
        Summons = {},
        PathSpawnHistory = {},
        LastPathIndex = 1,
        GlobalGameStartTime = 0,
        LocalGameStartTime = 0,
        AutoRejoining = false,
        AutoRejoiningPlayers = {},
        AutoRejoinData = autoRejoinData,
        SessionRewardHistory = sessionRewardHistory or {},

        LastWaveStartTime = 0,
        SpawnedWaves = {},
        WaveCompleted = false,
        WaveKills = {},
        Modifiers = {},

        Paused = Signal.new(),

        Destroying = Signal.new(),
        UnitAdded = Signal.new(),
        UnitRemoved = Signal.new(),
        GameStateChanged = Signal.new(),

        SummonAdded = Signal.new(),
        SummonRemoved = Signal.new(),

        EnemyAdded = Signal.new(),
        EnemyRemoved = Signal.new(),

        GameCreated = Signal.new(),
        GameStarted = Signal.new(),
        GameEnded = Signal.new(),
        GameRestarted = Signal.new(),
        GameGetRewards = Signal.new(),
        WaveStarted = Signal.new(),
        WaveEnded = Signal.new(),
        WaveCleared = Signal.new(),
        WaveSkipAllowed = Signal.new(),
        IntermissionStarted = Signal.new(),

        EnemyKilled = Signal.new(),
        PickupCollected = Signal.new(),
        GamePlayerAdded = Signal.new(),
        GamePlayerRemoved = Signal.new(),
        GamePlayerRemoving = Signal.new(),
        HostChanged = Signal.new(),

        BaseShieldChanged = Signal.new(),
        BaseHealthChanged = Signal.new(),

        GameMaid = nil,
        Maid = Maid.new()
    }, (class or GameClass) :: any) :: Class

    self.MapClass = (mapClass or MapClass).new(params, playerGroup)
    self.GameID = tostring(self.Replica.Id)
    self.AttemptID = HttpService:GenerateGUID(false)
    self.PlayerGroup:AddReplica(self.Replica)
    self.GameModifiers = GameModifiers.new(self :: Types.GameClass)
    self:ResetGameMaid()

    self:UpdateMapData()
    self:SetupModifiers()

    self.Maid:GiveTask(Nodes.SERVER_LIVE_SYNCED:Connect(function()
        self:UpdateScaling()
    end))

    self.PlayerGroup.PlayerAdded:Connect(function(player: Player)
        Nodes.LOG_ONBOARDING_EVENT:FireSelf(player, FunnelSteps.JOINED_FIRST_GAME)

        self:_AddGamePlayer(player)
    end)
    self.PlayerGroup.PlayerRemoved:Connect(function(player: Player)
        self:_RemoveGamePlayer(player)
    end)
    self.TimeManager.Changed:Connect(function(newSpeed: number)
        self.Replica:Set({ "GameSpeed" }, newSpeed)
    end)
    self.GameEnded:Connect(function(isVictory: boolean)
        for _, player in self:GetPlayers() do
            local hasCompletedFirstGame =
                Nodes.IS_PLAYER_FUNNEL_LOGGED:InvokeSelf(player, "Onboarding", FunnelSteps.GAME_ENDED)
            if hasCompletedFirstGame then
                Nodes.LOG_ONBOARDING_EVENT:FireSelf(player, FunnelSteps.SECOND_GAME_ENDED)
            else
                local success = Nodes.LOG_ONBOARDING_EVENT:InvokeSelf(player, FunnelSteps.GAME_ENDED)
                if success then
                    local wave = self:GetWave()
                    Nodes.LOG_CUSTOM_EVENT:FireSelf(player, "First Games", wave, {
                        [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = if isVictory then "Victory" else "Lose",
                        [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = self:GetGamemode(),
                        [Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = tostring(wave)
                    })
                end
            end
        end
    end)

    self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(self.PlayerGroup:HasPlayer(player) or requestName == "Lobby", `invalid player {player.Name}`)
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end)

    self.Maid:GiveTask(self.PlayerGroup)
    self.Maid:GiveTask(self.MapClass)
    self.Maid:GiveTask(self.TimeManager)
    self.Maid:GiveTask(self.GameModifiers)

    -- Enemy Connections
    self.Maid:Add(EnemyClass.ConnectMovement())

    -- Add Signals to maid
    for key, value in self do
        if Signal.Is(value) then
            self.Maid:GiveTask(value)
        end
    end

    activeGames[self.GameID] = self
    self.Maid:GiveTask(function()
        activeGames[self.GameID] = nil
    end)
    return self
end

function GameClass.ResetGameMaid(self: Class)
    local newGameMaid = Maid.new()
    self.Maid.GameMaid = newGameMaid
    self.GameMaid = newGameMaid

    newGameMaid:Add(function()
        self.GameMaid = nil
    end)
end

function GameClass.Get(gameId: string): Class?
    return activeGames[gameId]
end

function GameClass.GetAll(): { [string]: Class }
    return activeGames
end

function GameClass.Try(self: Class, callback)
    local s, e = pcall(callback)
    if not s then
        warn(debug.traceback(e))
    end
end

-- Pauses the game's Time Manager, affecting all time-scaled timers/yields
function GameClass.SetPaused(self: Class, paused: boolean)
    self.TimeManager:SetPaused(paused)
    self.Paused:Fire(paused)
end

function GameClass.IsPaused(self: Class)
    return self.TimeManager.Paused
end

function GameClass.ConnectPathVisualizer(self: Class)
    local connectedPlayers = {}

    local function updatePaths(players: {}?)
        self.GameMaid.PathUpdate = task.defer(function()
            if self:IsActive() then
                return
            end
            if not self.MapClass:ShowPathVisualizer() then
                return
            end

            local disabledPaths = GeneralUtils:ArrayToDictionary(self.MapClass:GetDisabledPaths())
            local paths = GeneralUtils:ArrayToDictionary(self.MapClass:GetPaths())

            for _, player in (players or connectedPlayers) do
                Nodes.HIDE_PATH_VISUALIZER:FireClient(player, disabledPaths)
                Nodes.SHOW_PATH_VISUALIZER:FireClient(player, paths)
            end
        end)
    end

    local function resetPaths(players: {}?)
        for _, player in (players or connectedPlayers) do
            Nodes.CLEAR_PATH_VISUALIZER:FireClient(player)
        end
    end

    -- Connect players
    for _, player in self.PlayerGroup:GetPlayers() do
        table.insert(connectedPlayers, player)
    end
    self.GameMaid:Add(self.PlayerGroup.PlayerAdded:Connect(function(player)
        updatePaths({ player })
        table.insert(connectedPlayers, player)
    end))
    self.GameMaid:Add(self.PlayerGroup.PlayerRemoved:Connect(function(player)
        resetPaths({ player })

        local index = table.find(connectedPlayers, player)
        if index then
            table.remove(connectedPlayers, index)
        end
    end))

    -- Map Events
    self.GameMaid:Add(self.MapClass.PathEnabled:Connect(function(pathIndex)
        updatePaths()
    end))
    self.GameMaid:Add(self.MapClass.PathDisabled:Connect(function(pathIndex)
        updatePaths()
    end))
    self.GameMaid:Add(self.MapClass.PathsLoaded:Connect(function()
        resetPaths()
        updatePaths()
    end))

    -- Game Events
    self.GameMaid:Add(self.GameStarted:Connect(function()
        resetPaths()
    end))
    self.GameMaid:Add(self.GameCreated:Connect(function()
        updatePaths()
    end))
end

function GameClass.SetupUnitAssetBuffs(self: Class)
    local maid = Maid.new()
    self.Maid.UnitAssetBuffs = maid

    local assetBuffs = Information:GetAssetBuffs(self.MapData.AssetBuffs or {})
    if not next(assetBuffs) then
        return
    end

    maid:GiveTask(self.UnitAdded:Connect(function(unit)
        local unitName = unit:GetUnitName()
        local unitBuffs = assetBuffs[unitName]
        if not unitBuffs then
            return
        end

        for _, buffData in unitBuffs do
            if not buffData.Unit then
                continue
            end

            maid:GiveTask(unit:ApplyBuff(
                unit,
                TableUtils.Merge(buffData, {
                    SourceText = `Stage Buff`
                })
            ))
        end
    end))
end

-- Returns whether the game has started or not.
function GameClass.IsActive(self: { read Replica: { read Data: { read Active: boolean } } }): boolean
    return self.Replica.Data.Active
end

function GameClass.SetCurrentGameState(self: Class, state: CurrentGameState)
    self.Replica:Set({ "CurrentGameState" }, state)
    self.GameStateChanged:Fire(state)
end

function GameClass.GetCurrentGameState(self: Class): CurrentGameState
    return self.Replica.Data.CurrentGameState
end

function GameClass.IsTraitless(self: Class): boolean
    return self.Replica.Data.Traitless
end

-- Returns the game's current wave index.
function GameClass.GetWave(self: Class): number
    return self.Replica.Data.Wave
end

-- Returns the game's maximum wave index.
function GameClass.GetMaxWave(self: Class): number
    return self.Replica.Data.MaxWave
end

-- Returns whether the game has another wave.
function GameClass.HasNextWave(self: Class): boolean
    local currentWave = self:GetWave()
    local maxWave = self:GetMaxWave() or math.huge
    return currentWave < maxWave
end

-- Returns the game's base health.
function GameClass.GetBaseHealth(self: { read Replica: { read Data: { read BaseHealth: number } } }): number
    return self.Replica.Data.BaseHealth
end

-- Returns the game's base max health.
function GameClass.GetBaseMaxHealth(self: { read Replica: { read Data: { read BaseMaxHealth: number? } } }): number?
    return self.Replica.Data.BaseMaxHealth
end

-- Returns the game's base shield.
function GameClass.GetBaseShield(self: { read Replica: { read Data: { read BaseShield: number? } } }): number
    return self.Replica.Data.BaseShield or 0
end

function GameClass.GetParameters(self: Class): Parameters
    return self.Replica.Data.Parameters
end

-- Modified parameters to pass into map completion data and stage drops
function GameClass.GetCompletionParameters(self: Class, player: PlayerData): Parameters
    return self:GetParameters()
end

-- Returns the game's gamemode type
function GameClass.GetGamemode(self: Class): string?
    local parameters = self:GetParameters()
    return parameters.Gamemode
end

function GameClass.GetSessionTime(self: Class): number
    return self.Replica.Data.SessionTime
end

function GameClass.GetTime(self: Class): number
    return self.Replica.Data.GameTime
end

function GameClass.GetElapsedMinutes(self: Class): number
    return self:GetTime() / 60
end

function GameClass.GetEndTime(self: Class): number?
    return self.Replica.Data.EndTime
end

function GameClass.GetSessionStats(self: Class): {}
    return self.Replica.Data.SessionStats or {}
end

function GameClass.GetGlobalUnitPlacementCap(self: Class): number?
    return self.Replica.Data.GlobalUnitPlacementCap
end

function GameClass.SetGlobalUnitPlacementCap(self: Class, number: number?)
    self.Replica:Set({ "GlobalUnitPlacementCap" }, number)
end

function GameClass.SetSettings(self: Class, gameSettings: Settings)
    self.Settings = TableUtils.Reconcile(gameSettings, DefaultSettings)
    self.Replica:Set({ "Parameters", "Settings" }, self.Settings)
end

function GameClass.SetMaxWave(self: Class, maxWave: number?)
    self.Replica:Set({ "MaxWave" }, maxWave)
end

-- When set, players will see a small button at the bottom left of their screen, prompting
-- the defined tutorial
function GameClass.SetTutorial(self: Class, tutorialName: string)
    self.Replica:Set({ "Tutorial" }, tutorialName)
end

function GameClass.SetParameters(self: Class, parameters: Parameters)
    self.Replica:Set({ "Parameters" }, parameters)
    self.MapClass:SetParameters(parameters)
end

function GameClass.InitializeSessionStats(self: Class, forcedStats: { [string]: number }?)
    local sessionStats = self:GetSessionStats()
    if next(sessionStats) then
        return
    end

    local gameStats = {
        MatchesPlayed = 0,
        MatchesWon = 0,
        MatchesLost = 0
    }

    for key, value in gameStats do
        gameStats[key] = forcedStats[key] or value
    end

    self.Replica:SetValues({ "SessionStats" }, gameStats)
end

function GameClass.IncrementSessionStat(self: Class, stat: string, increment: number?)
    local oldValue = self.Replica.Data.SessionStats[stat]
    if not oldValue then
        warn(`{stat} is not valid Session Stat!`)
        return
    end
    self.Replica:Set({ "SessionStats", stat }, oldValue + (increment or 1))
end

function GameClass.ResetCooldowns(self: Class)
    return CooldownClass:DestroyAll()
end

-- // Players

-- Returns an array of the game's current players.
function GameClass.GetPlayers(self: Class): { Player }
    return self.PlayerGroup:GetPlayers()
end

-- Returns whether the player is in the game.
function GameClass.HasPlayer(self: Class, player: Player)
    return self.PlayerGroup:HasPlayer(player)
end

function GameClass.AnnounceJoin(self: Class, player: Player)
    self:SendSuccess(`{player.Name} joined the game!`)
end

function GameClass.AnnounceLeave(self: Class, player: Player)
    self:SendWarning(`{player.Name} left the game!`)
end

-- Returns the player's GamePlayer object
function GameClass.GetGamePlayer(self: Class, player: Player): GamePlayerClass.Class
    return self.GamePlayers[player]
end

function GameClass.GetAllPlayers(self: Class)
    local spectators = self.MapClass.SpectatorGroup:GetPlayers()
    local players = self.MapClass.PlayerGroup:GetPlayers()
    return TableUtils.Extend(players, spectators)
end

-- Returns the game's host.
function GameClass.GetHost(self: Class): Player?
    return self.Replica.Data.Host
end

-- Returns the game's host, if host not find asign new one
function GameClass.GetAnyHost(self: Class): Player?
    local host = self:GetHost() or self:SetRandomHost()
    return host
end

function GameClass.WaitForHost(self: Class, timeout: number?): Player?
    local startTime = os.time()
    local timeout = timeout or 5
    local host = self:GetHost()

    while not host and os.time() - startTime < timeout do
        task.wait()
        host = self:GetHost()
    end

    if not host then
        warn("Unable to find host for game:", self.Replica.Id)
    end

    return host
end

function GameClass.WaitForHostGamePlayer(self: Class, timeout: number?): PlayerClasses.Class
    local host = self:WaitForHost(timeout)
    if not host then
        return
    end

    local gamePlayer = self.GamePlayers[host]
    if gamePlayer then
        return gamePlayer
    end

    local startTime = os.time()
    local timeout = timeout or 10
    while not gamePlayer and os.time() - startTime < timeout do
        task.wait()
        gamePlayer = self.GamePlayers[host]
    end

    if not gamePlayer then
        warn(`Unable to find host game player for game: {self.Replica.Id} and host: {host}`)
    end

    return gamePlayer
end
-- normal get host doesn't use queuedata so aggressively, this is primarily being used on
-- expeditions right now
function GameClass.WaitForQueueHostGamePlayer(self: Class, timeout: number?): GamePlayerClass.Class?
    local timeout = timeout or 30
    local queueData = self:GetQueueData()
    local hostUserId = queueData and queueData.HostUserId

    if hostUserId then
        local startTime = os.time()

        while os.time() - startTime < timeout do
            local hostPlayer = Players:GetPlayerByUserId(hostUserId)
            if hostPlayer then
                if self:GetHost() ~= hostPlayer then
                    self:SetHost(hostPlayer)
                end

                local hostGamePlayer = self.GamePlayers[hostPlayer]
                if hostGamePlayer then
                    return hostGamePlayer
                end
            end

            task.wait()
        end

        warn(`Queue host never joined for game: {self.Replica.Id}, falling back to any host`)
    else
        local hostGamePlayer = self:WaitForHostGamePlayer(timeout)
        if hostGamePlayer then
            return hostGamePlayer
        end
    end

    local host = self:GetAnyHost()
    if not host then
        return nil
    end

    local hostGamePlayer = self.GamePlayers[host]
    if hostGamePlayer then
        return hostGamePlayer
    end

    local fallbackStartTime = os.time()
    while not hostGamePlayer and os.time() - fallbackStartTime < 10 do
        task.wait()
        hostGamePlayer = self.GamePlayers[host]
    end

    if not hostGamePlayer then
        warn(`Unable to find fallback host game player for game: {self.Replica.Id}`)
    end

    return hostGamePlayer
end

-- Returns the game host's GamePlayerClass object
function GameClass.GetHostGamePlayer(self: Class): GamePlayerClass.Class
    local host = self:GetHost()
    return self.GamePlayers[host]
end

-- Returns the game host's PlayerClass object
function GameClass.GetHostPlayerClass(self: Class): PlayerClasses.Class
    local gamePlayer = self:GetHostGamePlayer()
    return gamePlayer and gamePlayer.PlayerClass
end

-- Sets the game's host.
function GameClass.SetHost(self: Class, newHost: Player)
    if typeof(newHost) ~= "Instance" and not newHost:IsA("Player") then
        warn("Invalid host!")
        return
    end

    self.Replica:Set({ "Host" }, newHost)
    self.HostChanged:Fire(newHost)

    self.Maid.HostConnection = Players.PlayerRemoving:Connect(function(player: Player)
        if player == newHost then
            self:SetRandomHost()
        end
    end)
end

-- Sets random player as a host.
function GameClass.SetRandomHost(self: Class): Player?
    local players = self.PlayerGroup:GetPlayers()
    if #players <= 0 then
        warn("Player group is empty, unable to asign random host!")
        return
    end

    local randomPlayer = players[math.random(1, #players)]
    self:SetHost(randomPlayer :: Player)
    return randomPlayer
end

-- Sets the game's host via UserId.
function GameClass.SetHostByUserId(self: Class, userId: number)
    local player = userId and Players:GetPlayerByUserId(userId)

    if player then
        self:SetHost(player)
        return true
    end
    return false
end

function GameClass.GetMVP(self: Class): Player?
    local players = self.PlayerGroup:GetPlayers()

    local mvp = nil
    local mostDamage = -math.huge

    for _, player in players do
        local gamePlayer = self.GamePlayers[player]
        if not gamePlayer then
            continue
        end

        local totalDamage = gamePlayer:GetTotalDamage()
        if totalDamage >= mostDamage then
            mvp, mostDamage = player, totalDamage
        end
    end

    return mvp
end

function GameClass.SetMVP(self: Class, player: Player)
    self.Replica:Set({ "MVP" }, player)
end

-- Returns whether everyone can play the current game
function GameClass.VerifyAllPlayersCanPlay(self: Class)
    local parameters = self:GetParameters()
    local gamemodeInfo = Information.Maps.GamemodeTypes[parameters.Gamemode] or {}
    local maxPlayers = gamemodeInfo.MaxPlayers or 1

    if parameters.Gamemode == "Event" then
        local eventClass = Nodes.EVENT_GET:InvokeSelf(parameters.EventId)
        local eventInfo = eventClass and eventClass.EventInfo
        maxPlayers = eventInfo and eventInfo.MaxPlayers or maxPlayers
    end

    if #self:GetPlayers() > maxPlayers then
        return false
    end

    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]

        if not playerClass then
            return false
        end

        if gamemodeInfo.RequiresMapProgression then
            if not playerClass:HasMapUnlocked(parameters.Gamemode, parameters.MapName) then
                return false
            end
        end
        if gamemodeInfo.RequiresActProgression then
            if
                not playerClass:HasActUnlocked(
                    parameters.Gamemode,
                    parameters.MapName,
                    parameters.ActName,
                    parameters.Difficulty
                )
            then
                return false
            end
        end
    end
    return true
end

function GameClass.ToggleUnitManagement(self: Class, isEnabled: boolean)
    for player, gamePlayer in self.GamePlayers do
        gamePlayer.HotbarClass:SetUnitManagement(isEnabled)
    end
end

function GameClass.TransitionPrompt(self: Class, duration: number?, yield: boolean)
    local players = self.PlayerGroup:GetPlayers()
    local mapName = self.MapClass:GetMapName()
    local actName = self.MapClass:GetActName()

    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        local transitionCleanup = playerClass:PromptScreenTransition({
            Duration = duration,
            QueueData = {
                MapName = mapName,
                ActName = actName
            }
        })

        task.delay(duration, function()
            transitionCleanup()
            transitionCleanup = nil
        end)
    end

    if yield then
        task.wait(duration / 2)
    end
end

function GameClass.ResetPlayers(self: Class)
    for player, gamePlayer in self.GamePlayers do
        gamePlayer:Reset({
            StartingYen = self.Settings.StartingYen
        })
    end
end

function GameClass.WarnInventoryLimits(self: Class)
    for player, gamePlayer in self.GamePlayers do
        local stageRewards = self:GetStageRewards(player)
        local canReceive, assetConcat = gamePlayer.PlayerClass:CanReceiveRewards(stageRewards)

        if not canReceive then
            gamePlayer:SendGameWarning({
                Text = "Inventory Limit Reached",
                SubText = `You will not receive {assetConcat}!`,
                Duration = 6,
                UseOsTime = true
            })
        end
    end
end

function GameClass.GetTotalPlacedUnits(self: Class): number
    local count = 0
    for player, gamePlayer in self.GamePlayers do
        local placed = gamePlayer:GetGameUnitCount(true)
        count += placed
    end
    return count
end

-- Return's list of elements with a count of placed units with its element
function GameClass.GetTotalPlacedUnitElements(self: Class): { [string]: number }
    local output = {}
    for player, gamePlayer in self.GamePlayers do
        local elements = gamePlayer:GetUnitElementsCount()
        for element, count in elements do
            output[element] = (output[element] or 0) + count
        end
    end
    return output
end

function GameClass.ResetBaseHealth(self: Class)
    self:SetBaseHealth(self:GetDefaultBaseHealth())
    self:SetBaseShield(self:GetDefaultBaseShield())
end

-- // Game

-- Loads the game's map, teleports players, and starts the game thread.
function GameClass.Start(self: Class)
    local parameters = self:GetParameters()
    local encounterSnapshot = self.AutoRejoinData and self.AutoRejoinData.EncounterExtensions

    self:ResetGameMaid()
    self.Result = nil
    self.Ending = nil
    self.MapClass:LoadMap()
    self.AttemptID = HttpService:GenerateGUID(false)

    Nodes.GAMEMODE_LOAD_SETTINGS:FireAllClients(parameters)
    self.Maid:GiveTask(self.GamePlayerRemoved:Connect(function(player: Player)
        Nodes.GAMEMODE_LOAD_SETTINGS:FireClient(player)
    end))
    self.GameMaid:Add(self.GamePlayerAdded:Connect(function(gamePlayer: GamePlayerClass.Class)
        Nodes.GAMEMODE_LOAD_SETTINGS:FireClient(gamePlayer.Player, parameters)
    end))

    self.MapClass:SendPlayers()
    self.MapClass:ResetDomainData()
    self.Replica:Set({ "Intermission" }, nil)
    self.Replica:SetValues({}, {
        CurrentGameState = "InProgress",
        Active = false,
        Wave = 0,
        EnemyCount = 0,
        SessionTime = self.TimeManager.Time,
        GameTime = 0
    })

    self:ConnectPathVisualizer()
    self:SetupUnitAssetBuffs()
    self.GameCreated:Fire()

    self:InitializeSessionStats()
    self:SetupModifiers()
    self:CreateGameParty()
    self:WarnInventoryLimits()
    self:ResetPlayers()
    self:RestoreAutoRejoinData(self.AutoRejoinData)
    self.AutoRejoinData = nil
    self:ResetBaseHealth()
    self:ResetPathSpawnHistory()

    for player, gamePlayer in self.GamePlayers do
        gamePlayer.PlayerClass:SessionSet({ "GameResults" }, nil)
        Nodes.SHOW_STAGE_INTRO:FireClient(player, parameters)
    end

    -- Track session and game time
    self:TrackSessionTime()

    -- Track game increment
    self.GameMaid:GiveTask(function()
        local currentIncrement = self.Replica.Data.GameIncrement or 0
        self.Replica:Set({ "GameIncrement" }, currentIncrement + 1)
    end)

    self.GameMaid:GiveTask(task.defer(function()
        -- Fresh joins add their player after Start returns; never wait for them on that
        -- call stack.
        EncounterExtensions.Begin(self, encounterSnapshot)
        self.StopGameActions = nil
        self:ToggleUnitManagement(true)
        self:PromptStartGameVote()
        self:ToggleUnitManagement(self.Settings.UnitManagement)
        self:ClearEntities()
        self.Replica:Set({ "Active" }, true)
        self.GlobalGameStartTime = os.time()
        self.LocalGameStartTime = self.TimeManager.Time
        self.GameStarted:Fire()
        self:TrackGameTime()
        self:TrackAutoRejoin()

        self:SendSuccess("Game Started!")
        self:StartGameLoop()
    end))

    self:SetupBaseHealth()
end

function GameClass.ResetPathSpawnHistory(self: Class)
    self.PathSpawnHistory = {}
    self.LastPathIndex = 1
end

function GameClass.IsWavesPaused(self: Class)
    return self.WavesPaused
end

function GameClass.PauseWaves(self: Class)
    self.WavesPaused = true
end

function GameClass.ResumeWaves(self: Class)
    self.WavesPaused = false
end

function GameClass.BreakGameLoop(self: Class)
    self.BREAK_GAME_LOOP = true
end

function GameClass.StartGameLoop(self: Class)
    self:Intermission()
    self:GiveFarmIncome()

    while self:IsActive() do
        if not self:HasNextWave() then
            if self.Settings.EndGameOnWaveCompleted then
                break
            end
            self.TimeManager:Wait(0.5)
            continue
        end

        if self:IsWavesPaused() then
            self.TimeManager:Wait(0.5)
            continue
        end

        if self.BREAK_GAME_LOOP then
            self.BREAK_GAME_LOOP = nil
            break
        end

        self:Try(function()
            self:IncrementWave()
        end)

        if self:HasNextWave() and self.Settings.WaveSkipEnabled and self:IsActive() then
            self:YieldUntilWaveSkipAllowed()
            if not self.WaveCompleted and not self.Settings.WaveSkipVoteDisabled then
                local shouldSkip = self:PromptSkipWaveVote()
                if not shouldSkip then
                    self.WaveCleared:Wait()
                end
            end

            self:Intermission()
            self:GiveFarmIncome()
            self:GiveWaveIncome()
        end
    end

    local lastCheck = os.time()
    while true do
        if #self.Enemies > 0 then
            lastCheck = os.time()
        end
        if os.time() - lastCheck >= 2 then
            break
        end
        task.wait()
    end

    if self.Waves and #self.Waves <= 0 then
        print(self.Waves)
        self:SendWarning(`Unable to find WavesData`)
        self:Clear()
        return
    end

    if self.Settings.EndGameOnWaveCompleted then
        self:End(self:IsEndVictory())
    end
end

-- Auto Retry / Next
function GameClass.IsAutoEnabled(self: Class): boolean
    local hostPlayerClass = self:GetHostPlayerClass()
    if not hostPlayerClass then
        return
    end

    if hostPlayerClass:GetSettingValue("AutoNext") and self:IsNextAllowed(hostPlayerClass.Player) then
        return true
    end

    if hostPlayerClass:GetSettingValue("AutoRetry") and self:IsRestartAllowed(hostPlayerClass.Player) then
        return true
    end

    return false
end

function GameClass.ShouldCollapseResults(self: Class): boolean
    return self:IsAutoEnabled() == true
end

function GameClass.HandleAuto(self: Class)
    local hostPlayerClass = self:GetHostPlayerClass()
    if not hostPlayerClass then
        return
    end

    if hostPlayerClass:GetSettingValue("AutoNext") and self:IsNextAllowed(hostPlayerClass.Player) then
        self:Request_Next(hostPlayerClass.Player)
        return
    end

    if hostPlayerClass:GetSettingValue("AutoRetry") and self:IsRestartAllowed(hostPlayerClass.Player) then
        self:Request_Restart(hostPlayerClass.Player)
        return
    end
end

function GameClass.IsAutoRejoinEnabled(self: Class): boolean
    for _, gamePlayer in self.GamePlayers do
        if gamePlayer:IsAutoPlayEnabled() then
            return true
        end
    end
    return false
end

function GameClass.IsAutoRejoinWaveAllowed(self: Class): boolean
    return self:GetWave() <= AutoRejoinSettings.MaxWave
end

function GameClass.GetAutoRejoinPlayers(self: Class): ({ Player }, Player?, Player?)
    local players = self:GetPlayers()
    local eligiblePlayers = {}
    local idlePlayers = {}
    local activePlayer = nil
    local idlePlayer = nil
    local now = os.clock()

    for _, player in players do
        if self.AutoRejoiningPlayers[player] then
            continue
        end
        table.insert(eligiblePlayers, player)

        local lastInput = Nodes.GET_AUTO_REJOIN_LAST_INPUT:InvokeSelf(player)
        if typeof(lastInput) ~= "number" then
            continue
        end

        local timeSinceInput = now - lastInput

        if timeSinceInput < AutoRejoinSettings.ActiveTime then
            activePlayer = activePlayer or player
        end

        if timeSinceInput >= AutoRejoinSettings.IdleTime then
            idlePlayer = idlePlayer or player
            table.insert(idlePlayers, player)
        end
    end

    if #idlePlayers <= 0 then
        return {}, nil, nil
    end
    if activePlayer then
        return idlePlayers, idlePlayer, activePlayer
    end
    return eligiblePlayers, idlePlayer, nil
end

function GameClass.GetAutoRejoinData(self: Class, players: { Player }?): {}
    local playersData = {}
    local players = players or self:GetPlayers()

    for _, player in players do
        local gamePlayer = self.GamePlayers[player]
        if not gamePlayer then
            continue
        end

        playersData[tostring(player.UserId)] = {
            AutoPlayEnabled = gamePlayer.Replica.Data.AutoPlayEnabled == true,
            SessionRewards = gamePlayer.SessionRewards:Snapshot(),
            DroppedRewards = TableUtils.Copy(gamePlayer:GetDroppedRewards(), true),
            WinRewards = TableUtils.Copy(gamePlayer:GetWinRewards(), true),
            GamePlayerStats = TableUtils.Copy(gamePlayer.GamePlayerStats, true),
            ReplicaStats = {
                TotalKills = gamePlayer.Replica.Data.TotalKills or 0,
                TotalTakedowns = gamePlayer.Replica.Data.TotalTakedowns or 0,
                TotalDamage = gamePlayer.Replica.Data.TotalDamage or 0,
                TotalYenGained = gamePlayer.Replica.Data.TotalYenGained or 0
            }
        }
    end

    return {
        Players = playersData,
        EncounterExtensions = EncounterExtensions.Snapshot(self)
    }
end

-- Carry display history between stages without restoring inventory or unclaimed drops.
function GameClass.GetSessionRewardHistory(self: Class, players: { Player }): {}
    local history = {}
    for _, player in players do
        local gamePlayer = self.GamePlayers[player]
        if gamePlayer then
            history[tostring(player.UserId)] = gamePlayer.SessionRewards:Snapshot()
        end
    end
    return history
end

function GameClass.RestoreSessionRewardHistory(self: Class, history: {}?)
    if typeof(history) ~= "table" then
        return
    end
    for player, gamePlayer in self.GamePlayers do
        local snapshot = history[tostring(player.UserId)]
        if snapshot then
            gamePlayer.SessionRewards:Restore(snapshot)
        end
    end
end

function GameClass.GetReservedServerAccessCode(self: Class): string?
    for _, player in self:GetPlayers() do
        local joinData = player:GetJoinData()
        local teleportData = joinData and joinData.TeleportData
        local accessCode = teleportData and teleportData.AccessCode
        if typeof(accessCode) == "string" then
            return accessCode
        end
    end
    return nil
end

function GameClass.RestoreAutoRejoinData(self: Class, autoRejoinData: {}?)
    if typeof(autoRejoinData) ~= "table" then
        return
    end
    if typeof(autoRejoinData.Players) ~= "table" then
        return
    end

    for player, gamePlayer in self.GamePlayers do
        local playerData = autoRejoinData.Players[tostring(player.UserId)]
        if typeof(playerData) ~= "table" then
            continue
        end

        gamePlayer:RestoreAutoRejoinData(playerData)
    end
end

function GameClass.AutoRejoin(
    self: Class,
    rejoinPlayers: { Player },
    idlePlayer: Player,
    activePlayer: Player?
): boolean?
    if self.AutoRejoining then
        return
    end
    if RunService:IsStudio() then
        return
    end
    if self.StopGameActions then
        return
    end
    if self:IsServerRestarting() then
        return
    end
    if not self:IsAutoRejoinWaveAllowed() then
        return
    end
    if #rejoinPlayers <= 0 then
        return
    end

    local players = self:GetPlayers()
    if #players <= 0 then
        return
    end

    local host = self:GetHost()
    local rejoinHost = if host and table.find(rejoinPlayers, host) then host else rejoinPlayers[1]
    local isFullRejoin = #rejoinPlayers >= #players
    local reservedServerId = if isFullRejoin then nil else self:GetReservedServerAccessCode()
    if not isFullRejoin and not reservedServerId then
        warn("Unable to auto rejoin idle players into the same server: missing reserved server access code")
        return
    end

    local queueData = self:GetQueueData()
    queueData.HostUserId = if not isFullRejoin and host then host.UserId else rejoinHost.UserId

    self.AutoRejoining = true
    if isFullRejoin then
        self.StopGameActions = true
    end

    self:SendDefault(`Auto rejoin attempt`)

    local success = Nodes.TELEPORT_TO_GAME:InvokeSelf(rejoinPlayers, queueData, reservedServerId, {
        SessionStats = TableUtils.Copy(self:GetSessionStats(), true),
        SessionTime = self:GetSessionTime(),
        AutoRejoinData = self:GetAutoRejoinData(rejoinPlayers),
        FromRiftPortal = queueData.Gamemode == "Rift" and queueData.MapName == "StarrkRift"
    })

    if not success then
        self.AutoRejoining = false
        self.StopGameActions = nil
        self:SendWarning("Auto Rejoin failed!")
        return
    end

    if not isFullRejoin then
        for _, player in rejoinPlayers do
            self.AutoRejoiningPlayers[player] = true
        end
        self.AutoRejoining = false
    end

    return isFullRejoin
end

function GameClass.TrackAutoRejoin(self: Class)
    self.GameMaid.AutoRejoin = task.spawn(function()
        while self:IsActive() do
            task.wait(AutoRejoinSettings.CheckRate)

            if RunService:IsStudio() then
                continue
            end
            if self.AutoRejoining then
                return
            end
            if self.StopGameActions then
                return
            end
            if not self:IsAutoRejoinWaveAllowed() then
                continue
            end
            if not self:IsAutoRejoinEnabled() then
                continue
            end

            local rejoinPlayers, idlePlayer, activePlayer = self:GetAutoRejoinPlayers()
            if not idlePlayer then
                continue
            end

            local isFullRejoin = self:AutoRejoin(rejoinPlayers, idlePlayer, activePlayer)
            if isFullRejoin then
                return
            end
        end
    end)
end

function GameClass.Clear(self: Class)
    self.Replica:Set({ "Active" }, false)
    self.Replica:Set({ "Intermission" }, nil)
    self:ClearEntities()
    self.Maid.GameMaid = nil
end

-- Ends the game thread.
function GameClass.End(self: Class, isVictory: boolean, endInfo: {}?)
    if self.Ending then
        return
    end
    self.Ending = true

    if isVictory then
        self:SendSuccess("Game Won!")
        self:IncrementSessionStat("MatchesWon", 1)
    else
        self:SendWarning("Game Lost!")
        self:IncrementSessionStat("MatchesLost", 1)
    end

    local attemptId = self.AttemptID
    self.Result = isVictory
    self.Replica:Set({ "Active" }, false)
    self.Replica:Set({ "Intermission" }, nil)

    local finalEndInfo = self:HandleEndResult(isVictory, endInfo)
    local requiredAssetInfo = self:GetRequiredAssetInfo()

    self:ClearEntities()
    self:SetCurrentGameState(isVictory and "Victory" or "Lose")
    self:IncrementSessionStat("MatchesPlayed", 1)
    self:HandlePlayerStats(isVictory, finalEndInfo)
    self:HandleQuests(isVictory, finalEndInfo, requiredAssetInfo)
    self:HandleRewards(isVictory, finalEndInfo, requiredAssetInfo)
    self:SaveCompletion(isVictory, finalEndInfo, requiredAssetInfo)

    self:CreateGameParty()
    self:ToggleUnitManagement(true)

    if self.AttemptID == attemptId then
        self.GameEnded:Fire(isVictory, finalEndInfo)
        self.Maid.GameMaid = nil
        self:HandleAuto()
    end
end

function GameClass.AutoEnd(self: Class, duration: number, autoVictory: boolean)
    local lastTime = self:GetTime()
    local deadline = lastTime + duration
    self.Replica:Set({ "EndTime" }, deadline)

    self.GameMaid.AutoEnd = task.spawn(function()
        while self:IsActive() do
            local currentTime = self:GetTime()
            if currentTime >= deadline then
                self:End(autoVictory)
                break
            end
            self.TimeManager:Wait(1)
        end
    end)
end

-- Set an automatic end duration, and victory/fail if that time meets
function GameClass.SetEndTime(self: Class, duration: number, autoVictory: boolean)
    if self:IsActive() then
        self:AutoEnd(duration, autoVictory)
        return
    end

    self.GameStarted:Connect(function()
        self:AutoEnd(duration, autoVictory)
    end)
end

function GameClass.TrackGameTime(self: Class)
    local startTime = self.LocalGameStartTime
    local baseTime = self.Replica.Data.GameTime or 0
    local maid: Maid.Class = self.GameMaid or self.Maid

    maid.GameTime = RunService.Heartbeat:Connect(function()
        if not self.TimeManager or not next(self.TimeManager) then
            return
        end
        if not self:IsActive() then
            return
        end

        local newTime = math.floor(baseTime + (self.TimeManager.Time - startTime))
        if newTime ~= (self.Replica.Data.GameTime or 0) then
            self.Replica:Set({ "GameTime" }, newTime)
        end
    end)
end

function GameClass.TrackSessionTime(self: Class)
    self.Maid.SessionTime = RunService.Heartbeat:Connect(function()
        local oldTime = self.Replica.Data.SessionTime
        local newTime = self.TimeManager.Time

        if newTime - oldTime >= 1 then
            self.Replica:Set({ "SessionTime" }, math.round(newTime))
        end
    end)
end

function GameClass.Intermission(self: Class, duration: number?)
    local waveIncome = self:GetWaveIncome()
    self.Replica:Set({ "WaveIncome" }, waveIncome)
    self.IntermissionStarted:Fire()

    if self.Settings.IntermissionVisualDisabled then
        return
    end

    local intermissionTime = duration or self.Settings.IntermissionTime
    for i = 3, 1, -1 do
        self.Replica:Set({ "Intermission" }, i)
        self.TimeManager:wait(intermissionTime / 3)
    end
    self.Replica:Set({ "Intermission" }, nil)
end

function GameClass.IsEndVictory(self: Class)
    return true
end

function GameClass.SetupBaseHealth(self: Class)
    self.GameMaid:GiveTask(self.BaseHealthChanged:Connect(function(newHealth: number)
        if newHealth <= 0 then
            self:End(false)
        end
    end))
end

-- Sets the game's base health.
function GameClass.SetBaseHealth(self: Class, baseHealth: number)
    ReplicaUtils:SetBatched(self.Replica, { "BaseHealth" }, baseHealth, 0.1)
    self.BaseHealthChanged:Fire(baseHealth)
end

-- Sets the game's base max health.
function GameClass.SetBaseMaxHealth(self: Class, maxHealth: number?)
    self.Replica:Set({ "BaseMaxHealth" }, maxHealth)
end

-- Sets the game's base shield.
function GameClass.SetBaseShield(self: Class, baseShield: number)
    ReplicaUtils:SetBatched(self.Replica, { "BaseShield" }, baseShield, 0.1)
    self.BaseShieldChanged:Fire(baseShield)
end

-- Decreases the game's base health.
function GameClass.TakeBaseDamage(self: Class, damage: number)
    local currentHealth = self:GetBaseHealth()
    if not currentHealth then
        return
    end

    local currentShield = self:GetBaseShield()
    const newHealth, newShield = MatchRules.takeBaseDamage(currentHealth, currentShield, damage)
    if newShield ~= currentShield then
        self:SetBaseShield(newShield)
    end
    if newHealth ~= currentHealth then
        self:SetBaseHealth(newHealth)
    end
end

function GameClass.GetDefaultBaseHealth(self: { read Settings: { read StartingBaseHealth: number? } }): number
    return self.Settings.StartingBaseHealth or 3
end

function GameClass.GetDefaultBaseShield(self: Class)
    return self.Settings.StartingBaseShield or 0
end

function GameClass.IsLeaderboardDisabled(self: Class)
    return self.Replica.Data.LeaderboardDisabled
end

function GameClass.Restart(self: Class)
    if self:IsRestartDisabled() then
        return
    end

    self.Replica:Set({ "Active" }, false)
    self.Maid.GameMaid = nil
    self:ClearEntities()
    self:Start()
    self.GameRestarted:Fire()
end

function GameClass.HasNextStage(self: Class): boolean
    local parameters = self:GetParameters()
    local gamemode = parameters.Gamemode
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}
    if not gamemodeInfo.NextAllowed then
        return false
    end

    local mapName = parameters.MapName
    local actName = parameters.ActName
    local nextActName = Information.Maps:GetNextActName(gamemode, mapName, actName)
    if nextActName then
        return true
    else
        local nextMapName = Information.Maps:GetNextMapName(gamemode, mapName)
        if not nextMapName then
            return false
        end
    end
    return true
end

function GameClass.Next(self: Class)
    self:SetNextParameters()
    if not self:VerifyAllPlayersCanPlay() then
        return
    end

    self.Maid.GameMaid = nil
    self:ClearEntities()
    self:Start()
end

function GameClass.Lobby(self: Class, player: Player)
    self.PlayerGroup:RemovePlayer(player)
    Nodes.TELEPORT_TO_LOBBY:FireSelf(player)
end

function GameClass.IsRestartDisabled(self: Class, isVictory: boolean): boolean
    return false
end

function GameClass.CanPlayerFish(self: Class, player: Player): (boolean, string?)
    if not self:IsActive() then
        return false, "You can only fish while playing!"
    end
    return true
end

function GameClass.HasElementalWeatherUnit(self: Class, playerClass: PlayerClasses.Class?): boolean
    local elementalWeatherEvent = Nodes.EVENT_GET:InvokeSelf("ElementalWeather")

    if not playerClass then
        return false
    end
    if not elementalWeatherEvent or not elementalWeatherEvent:GetActive() then
        return false
    end

    local weatherElement = elementalWeatherEvent:GetElement()

    for _, unitName in playerClass:GetEquippedUnits() do
        local unitInfo = Information.Units[unitName]

        if not unitInfo or unitInfo.Element ~= weatherElement then
            continue
        end

        return true
    end

    return false
end

function GameClass.GetQuestStats(self: Class, player: Player)
    local gameParams = self:GetParameters()
    local currentWave = self:GetWave()
    local maxWave = self:GetMaxWave() or math.huge
    local playerClass = Nodes.GET_GAME_PLAYER:InvokeSelf(player)

    return {
        MapName = gameParams.MapName,
        ActName = gameParams.ActName,
        Gamemode = gameParams.Gamemode,
        Difficulty = gameParams.Difficulty,
        TrialUnit = gameParams.TrialUnit,
        ChallengeType = gameParams.ChallengeType,
        EventId = gameParams.EventId,
        Floor = gameParams.Floor,

        TotalTime = self:GetTime(),
        Wave = currentWave,
        IsMaxWave = currentWave == maxWave,
        Stocks = self:GetBaseHealth(),

        HasElementalWeatherUnit = GameClass:HasElementalWeatherUnit(playerClass),

        PlayerCount = #self.Replica.Data.Players,
        TotalUnitsPlaced = playerClass and playerClass:GetTotalUnitsPlaced(),
        EquippedUnits = playerClass and playerClass:GetEquippedUnits(),
        EquippedUnitsCount = playerClass and #playerClass:GetEquippedUnits(),
        UnitsEquipment = playerClass and playerClass:GetUnitsEquipment(),
        UnitTags = playerClass and playerClass:GetEquippedUnitTags()
    }
end

function GameClass.HandleQuests(self: Class, isVictory: boolean, endInfo: {}?, requiredAssetInfo: {})
    for _, player in self:GetPlayers() do
        local gamePlayerClass = self:GetGamePlayer(player)
        if not gamePlayerClass then
            continue
        end

        local questStats = self:GetQuestStats(player)
        local gamePlayerStats = gamePlayerClass and gamePlayerClass.GamePlayerStats or {}
        local finalStats = TableUtils.Merge(questStats, gamePlayerStats)
        finalStats.IsVictory = isVictory
        finalStats.HasRequiredAssets = requiredAssetInfo[player]

        self:Try(function()
            Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(player, "FinishMap", 1, finalStats)
        end)
    end
end

function GameClass.GetGamePlayerUnits(self: Class, includePhantoms: boolean?): { [string | number]: UnitClass.Class }
    local output = {}

    for _, gamePlayer in self.GamePlayers do
        for unitId, gameUnit in gamePlayer:GetUnits(includePhantoms) do
            output[unitId] = gameUnit
        end
    end

    return output
end

function GameClass.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local parameters = self:GetCompletionParameters(player)
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficulty

    local gamePlayerClass = self:GetGamePlayer(player)
    local hasCompletedCurrentMap = gamePlayerClass
        and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)
    local isHost = if parameters.IsHost ~= nil then parameters.IsHost else self:GetAnyHost(player) == player

    return Information.StageDrops:GetDrops(parameters, {
        HasCompletedMap = hasCompletedCurrentMap,
        IsHost = isHost
    })
end

function GameClass.HasRequiredAssets(self: Class, player: Player): boolean
    if self.ActData.RequiredAssets then
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return
        end
        return playerClass:HasRecipe({ Requirements = self.ActData.RequiredAssets })
    end
    return true
end

function GameClass.GetRequiredAssetInfo(self: Class): { [Player]: boolean }
    local output = {}

    if self.ActData.RequiredAssets then
        for player, gamePlayer in self.GamePlayers do
            output[player] = self:HasRequiredAssets(player)
        end
    end
    return output
end

function GameClass.TryRemoveRequiredAssets(self: Class, player: Player): boolean
    local source = self:GetRewardSource()
    if self.ActData.RequiredAssets then
        local playerClass = PlayerClasses[player]
        return playerClass:TryRemoveRequirements(self.ActData.RequiredAssets, nil, source)
    end
    return true
end

function GameClass.CollectStarQuestRewards(self: Class, player: Player): {}
    return Nodes.QUEST_CLAIM_ALL_CATEGORY:InvokeSelf(player, "Star", true) or {}
end

function GameClass.GetRewardSource(self: Class): Types.RewardSource
    local parameters = self:GetParameters() or {}
    local sourceSku = ""

    if parameters.Gamemode == "Challenge" then
        for _, v in { "Gamemode", "ChallengeType", "ChallengeIndex" } do
            sourceSku ..= parameters[v] or ""
        end
    else
        for _, v in { "Type", "Gamemode", "MapName", "ActName" } do
            sourceSku ..= parameters[v] or ""
        end
    end

    return {
        SourceType = Enum.AnalyticsEconomyTransactionType.Gameplay,
        SourceSku = sourceSku
    }
end

function GameClass.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?): ({}, {})
    local gamePlayerClass = self:GetGamePlayer(player)
    if not gamePlayerClass then
        return {}, {}
    end

    self.GameGetRewards:Fire(player, isVictory, endInfo)

    local receivedRewards = {}
    local source = self:GetRewardSource()

    if isVictory then
        if not self:TryRemoveRequiredAssets(player) then
            gamePlayerClass.PlayerClass:SendWarning(
                "You don't meet the requirements to earn rewards from this stage!",
                5
            )
            return receivedRewards, receivedRewards
        end

        local parameters = self:GetParameters()
        local stageRewards = self:GetStageRewards(player) or {}
        local buffedRewards = self:GetBuffedRewardEntries(player, stageRewards)
        _, _, receivedRewards =
            gamePlayerClass.PlayerClass:TryRewardEntries(buffedRewards, parameters, nil, nil, source)
        TableUtils.MutExtend(receivedRewards, gamePlayerClass:GiveWinRewards(source))
    end

    TableUtils.MutExtend(receivedRewards, EncounterExtensions.Reward(self, player, isVictory))
    TableUtils.MutExtend(receivedRewards, self:CollectStarQuestRewards(player))
    TableUtils.MutExtend(receivedRewards, gamePlayerClass:ClearDroppedRewards())
    return receivedRewards
end

function GameClass.GetEndScreenParameters(self: Class)
    local parameters = self:GetParameters()
    return parameters
end

function GameClass.HandleRewards(self: Class, isVictory: boolean, endInfo: {}?)
    for _, player in self:GetPlayers() do
        self:HandlePlayerRewards(player, isVictory, endInfo)
    end
end

function GameClass.HandlePlayerRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?)
    local gamePlayerClass = self:GetGamePlayer(player)
    local previousUnitExpValues = gamePlayerClass:GetEquippedUnitExpValues()
    local displayedRewards = self:GetDisplayedRewards(player, isVictory, endInfo)
    local isAuto = self:IsAutoEnabled()
    local attemptId = self.AttemptID

    local gameResultData = TableUtils.Merge(self:GetEndScreenParameters(), {
        RestartDisabled = self:IsRestartDisabled(),
        Victory = isVictory,
        HasNextStage = self:HasNextStage(),
        Rewards = displayedRewards or {},
        GainedUnitExp = gamePlayerClass:GetEquippedUnitGainedExp(previousUnitExpValues),
        Collapsed = self:ShouldCollapseResults(),

        TotalTime = self:GetTime(),
        TotalDamage = gamePlayerClass and gamePlayerClass.Replica.Data.TotalDamage or 0,
        TotalKills = gamePlayerClass and gamePlayerClass.Replica.Data.TotalKills or 0,
        TotalYen = gamePlayerClass and gamePlayerClass.GamePlayerStats.TotalYenGained or 0
    })
    gamePlayerClass.PlayerClass:SessionSet({ "GameResults" }, gameResultData)

    self.Maid:Add(task.spawn(function()
        self:OnRewardCutscene(player, isVictory, gameResultData)
        gamePlayerClass.PlayerClass:QueueRewardCutscenes(gameResultData.Rewards, true)

        if self:IsActive() then
            return
        end
        if self.AttemptID ~= attemptId then
            return
        end

        if
            next(gameResultData.Rewards)
            and gamePlayerClass.PlayerClass:GetSettingValue("DisplayEndRewards")
            and not isAuto
        then
            gamePlayerClass.PlayerClass:PromptObtainedRewards(gameResultData.Rewards)
        end

        Nodes.SHOW_END_SCREEN:FireClient(player)
    end))
end

function GameClass.OnRewardCutscene(self: Class, player: Player, isVictory: boolean, gameResultData: {}) end

function GameClass.HandlePlayerStats(self: Class, isVictory: boolean, endInfo: {}?)
    local parameters = self:GetParameters()
    local wave = self:GetWave()
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficulty

    local function handlePlayer(player)
        local gamePlayerClass = self:GetGamePlayer(player)
        local playerClass = gamePlayerClass and gamePlayerClass.PlayerClass
        if not playerClass or not next(playerClass) then
            return
        end

        local TotalTakedowns = gamePlayerClass.Replica.Data.TotalTakedowns or 0
        gamePlayerClass.PlayerClass:IncrementStat("TotalTakedowns", TotalTakedowns)

        gamePlayerClass.PlayerClass:IncrementStat("GamesPlayed", 1)

        if isVictory then
            gamePlayerClass.PlayerClass:IncrementStat("GamesWon", 1)
        end

        if gamemode == "Infinite" then
            local lbKey = `WavesCleared|{mapName}|{self.MapData.MapType}`
            if #self.Replica.Data.Players <= 1 then
                lbKey = lbKey .. `|Solo`
            end
            warn("UPDATING!")
            Nodes.LEADERBOARD_UPDATE:FireSelf(lbKey, player.UserId, wave)
        end
    end

    for _, player in self:GetPlayers() do
        local success, result = pcall(handlePlayer, player)
        if not success then
            warn(result)
        end
    end
end

-- Called when an enemy reaches the end of their path.
function GameClass.OnEnemyReachedBase(self: Class, enemy: EnemyClass.Class)
    local isDisabledBaseDamage = enemy:IsDisabledBaseDamage()
    if isDisabledBaseDamage then
        return
    end

    local enemyType = enemy:GetType() or ""
    local damage = if string.find(enemyType, "Boss") then 1000 else 1
    self:TakeBaseDamage(damage)
end

function GameClass.HandleEndResult(self: Class, isVictory: boolean, endInfo: {}?): {}
    return endInfo or {}
end

-- Save completion status for all players - must be called after rewarding
function GameClass.SaveCompletion(self: Class, isVictory: boolean, endInfo: {}?, requiredAssetInfo: {})
    if not isVictory then
        return
    end

    for _, player in self.PlayerGroup:GetPlayers() do
        if requiredAssetInfo[player] == false then
            continue
        end
        self:SaveCompletionForPlayer(player, isVictory)
    end
end

function GameClass.SaveCompletionForPlayer(self: Class, player: Player, isVictory: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local parameters = self:GetCompletionParameters(player)
    local wave = self:GetWave()

    playerClass:SaveMapCompletion(parameters, { Time = self:GetTime(), Wave = wave })
end

function GameClass.GetRewardPickups(self: Class): { Types.GameRewardPickup }
    return RewardPickups.getAll(self :: any)
end

function GameClass.GetRewardPickup(self: Class, pickupId: string): Types.GameRewardPickup
    return RewardPickups.get(self :: any, pickupId)
end

function GameClass.AddRewardPickup(self: Class, data: Types.GameRewardPickup)
    RewardPickups.add(self :: any, data :: any, function()
        return HttpService:GenerateGUID(false)
    end)
end

function GameClass.RemoveRewardPickup(self: Class, pickupId: string)
    RewardPickups.remove(self :: any, pickupId)
end

function GameClass.ClearRewardPickups(self: Class, pickupId: string)
    RewardPickups.clear(self :: any)
end

-- // Waves

-- Spawns the specified wave's enemies.
function GameClass.SpawnWave(self: Class, waveIndex: number)
    local defaultDelay = self.Settings.EnemyIterationDelay
    local enemySequence = self:GetWaveEnemies(waveIndex)

    self.SpawnedWaves[waveIndex] = nil

    self.GameMaid:Add(task.spawn(function()
        for batchIndex, batch in enemySequence do
            local pathIndex = self:GetEnemySpawnPath(batch)
            self:AnnouncePathOpen(pathIndex)
            self:SpawnBatch(batch, waveIndex)

            if batchIndex < #enemySequence then
                self.TimeManager:Wait(batch.Iteration or defaultDelay)
            end
        end

        self.SpawnedWaves[waveIndex] = self.TimeManager.Time
        self.WaveEnded:Fire(waveIndex)
    end))
end

-- Set the game's wave
function GameClass.SetWave(self: Class, waveIndex: number?)
    self.Replica:Set({ "Wave" }, waveIndex)
end

-- Set and start the game's wave
function GameClass.ChangeWave(self: Class, waveIndex: number, skipWave: boolean?)
    self:SetWave(waveIndex)
    self.LastWaveStartTime = self.TimeManager.Time
    self.WaveCompleted = false
    self.WaveStarted:Fire(waveIndex)
    self.WaveKills[waveIndex] = 0

    if not skipWave then
        self:SpawnWave(waveIndex)
    end
end

function GameClass.IncrementClearWaveObjective(self: Class, currentWave: number)
    local params = self:GetParameters()
    for _, player in self:GetPlayers() do
        local playerClass = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
        local questStats = self:GetQuestStats(player)

        if currentWave > 0 and params.Gamemode ~= "Sandbox" then
            Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(player, "ClearWave", 1, questStats)
        end
    end
end

-- Set and start the game's next wave (if it exists)
function GameClass.IncrementWave(self: Class, skipWave: boolean?)
    local params = self:GetParameters()
    local currentWave = self:GetWave()
    local maxWave = self:GetMaxWave() or math.huge

    if currentWave < maxWave then
        self:Try(function()
            self:HandleWaveRewards(currentWave)
        end)
        self:ChangeWave(currentWave + 1, skipWave)
    end

    self:IncrementClearWaveObjective(currentWave)
end

function GameClass.GetWaveEnemySpawnCount(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local waveData = self:GetWaveEnemies(wave)
    if not waveData then
        return 10
    end

    local counter = 0
    for _, batch in waveData do
        if batch[1] and type(batch[1]) == "table" then
            for _, nestedBatch in batch do
                counter += (nestedBatch.Count or 1)
            end
        else
            counter += (batch.Count or 1)
        end
    end
    return counter
end

function GameClass.GetSpawnedEnemies(self: Class, wave: number?): { EnemyClass.Class }
    local waveEnemies = {}

    for _, enemy in self.Enemies do
        if not enemy.Alive then
            continue
        end
        if not wave or enemy.Wave == wave then
            table.insert(waveEnemies :: any, enemy :: any)
        end
    end
    return waveEnemies
end

function GameClass.GetWaveSpawnedEnemyCount(self: Class, wave: number?): number
    local waveEnemies = self:GetSpawnedEnemies(wave)
    return #waveEnemies
end

function GameClass.YieldUntilWaveSkipAllowed(self: Class)
    local currentWave = self:GetWave()
    if not self:CanWaveSkip(currentWave) then
        local skippableWave
        repeat
            self.TimeManager:Wait(0.5)
        until self:CanWaveSkip(currentWave)
    end
end

-- Returns whether you're able to skip wave or not.
function GameClass.CanWaveSkip(self: Class, wave: number): boolean
    if self:IsSpawningPaused() then
        return false
    end

    local waveEnemyCount = self:GetWaveEnemySpawnCount(wave)
    if waveEnemyCount <= 0 then
        return true
    end

    local waveEnemiesDefeated = self.WaveKills[wave] or 0
    local killedPercentage = waveEnemiesDefeated / waveEnemyCount
    if killedPercentage >= self.Settings.WaveSkipKillPercentage then
        return true
    end

    local waveEndTime = self.SpawnedWaves[wave] or self.TimeManager.Time
    local passedTime = self.TimeManager.Time - waveEndTime
    if passedTime >= self.Settings.WaveSkipAfterDuration then
        return true
    end
    return false
end

function GameClass.GetWaveIncome(self: Class, wave: number?): number
    local wave = wave or self:GetWave() or 0
    return MatchRules.getWaveIncome(wave, self.Settings.MaxWaveIncomeIncrease :: number)
end

function GameClass.IsWaveIncomeEnabled(self: Class)
    return self.Replica.Data.WaveIncomeEnabled
end

function GameClass.SetWaveIncomeEnabled(self: Class, isEnabled: boolean)
    self.Replica:Set({ "WaveIncomeEnabled" }, isEnabled)
end

function GameClass.GiveWaveIncome(self: Class, wave: number?)
    if not self:IsWaveIncomeEnabled() then
        return
    end

    local wave = wave or self:GetWave()
    local waveCash = self:GetWaveIncome(wave)

    for _, gamePlayer in self.GamePlayers do
        gamePlayer:AddYen(waveCash)
    end
end

function GameClass.IsFarmIncomeEnabled(self: Class)
    return self.Replica.Data.FarmIncomeEnabled
end

function GameClass.SetFarmIncomeEnabled(self: Class, isEnabled: boolean)
    self.Replica:Set({ "FarmIncomeEnabled" }, isEnabled)
end

function GameClass.GiveFarmIncome(self: Class)
    if not self:IsFarmIncomeEnabled() then
        return
    end

    for _, gamePlayer in self.GamePlayers do
        local unitIncomes = gamePlayer:GetWaveIncome()

        for sourceUnit: UnitClass.Class, farmIncome in unitIncomes do
            local receivedIncome = gamePlayer:AddYen(farmIncome)
            sourceUnit:AddTotalFarmYen(receivedIncome)
        end
    end
end

function GameClass.GetWaveRewards(self: Class, player: Player, wave: number?)
    local wave = wave or self:GetWave()
    local parameters = self:GetParameters()
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficulty

    local gamePlayerClass = self:GetGamePlayer(player)
    local hasCompletedCurrentMap = gamePlayerClass
        and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)

    return Information.StageDrops:GetWaveDrops(wave, parameters, {
        HasCompletedMap = hasCompletedCurrentMap
    })
end

function GameClass.HandleWaveRewards(self: Class, wave: number?)
    local parameters = self:GetParameters()

    for _, player in self:GetPlayers() do
        local gamePlayerClass: GamePlayerClass.Class = self:GetGamePlayer(player)

        local waveRewards = self:GetWaveRewards(player, wave)
        gamePlayerClass:TryRewardDrops(waveRewards, parameters)
    end
end

-- Searches all game players for the game unit with the specified ID
function GameClass.GetGameUnitFromID(self: Class, gameUnitId: string): UnitClass.Class?
    for _, gamePlayer in self.GamePlayers do
        for _, unit: UnitClass.Class in gamePlayer.GameUnits do
            if unit.ID == gameUnitId then
                return unit
            end
        end
    end
end

-- Replicate the specified unit's vfx modules to all current and future players
function GameClass.ReplicateUnitVFX(self: Class, unitName: string, skillName: string?)
    for player, gamePlayer in self.GamePlayers do
        UnitUtils:ProvideAllVFXAssets(player, unitName, skillName)
    end
    self.GameMaid:GiveTask(self.GamePlayerAdded:Connect(function(gamePlayer: GamePlayerClass.Class)
        UnitUtils:ProvideAllVFXAssets(gamePlayer.Player, unitName, skillName)
    end))
end

-- Handle game unit replication
function GameClass.ReplicateUnit(self: Class, unit: UnitClass.Class)
    unit.Replica:SetParent(self.Replica)

    local unitName = unit:GetUnitName()
    self:ReplicateUnitVFX(unitName)
    self.UnitAdded:Fire(unit)

    unit.Destroying:Once(function()
        self.UnitRemoved:Fire(unit)
    end)
end

function GameClass.ReplicateClone(self: { read Replica: ReplicaService.Replica }, unit: UnitClass.Class)
    unit.Replica:SetParent(self.Replica)
end

function GameClass.ReplicatePhantom(self: { read Replica: ReplicaService.Replica }, unit: UnitClass.Class)
    unit.Replica:SetParent(self.Replica)
end

-- Handle game enemy replication
function GameClass.ReplicateEnemy(self: Class, enemy: EnemyClass.Class)
    enemy.Replica:SetParent(self.Replica)
    self.EnemyAdded:Fire(enemy)

    self.Replica:Set({ "EnemyCount" }, self.Replica.Data.EnemyCount + 1)

    self.GameMaid:GiveTask(enemy.Destroyed:Once(function()
        self.Replica:Set({ "EnemyCount" }, self.Replica.Data.EnemyCount - 1)
        self.EnemyRemoved:Fire(enemy)
    end))
end

-- Handle game summon replication
function GameClass.ReplicateSummon(self: Class, summon: EnemyClass.Class)
    summon.Replica:SetParent(self.Replica)
    self.SummonAdded:Fire(summon)

    self.GameMaid:GiveTask(summon.Destroyed:Once(function()
        self.SummonRemoved:Fire(summon)
    end))
end

-- Replicate any game assets needed
function GameClass.ProvideGameAssets(self: Class, assetName: string)
    local assetFolder = ServerAssets.GameAssets:FindFirstChild(assetName)
    if not assetFolder or SharedAssets.ProvidedAssets:FindFirstChild(assetName) then
        return
    end

    local asset = assetFolder:Clone()
    asset.Parent = SharedAssets.ProvidedAssets
end

-- Creates an enemy with the passed parameters.
function GameClass.CreateEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?): EnemyClass.Class
    local enemyType = enemyInfo.Type or "Basic 1"
    local enemyTypeInfo = self:GetEnemyInfoFromType(enemyType) or {}
    local displayName = enemyInfo.Name or self:GetEnemyNameFromType(enemyType)
    local modelName = enemyInfo.ModelName or self:GetModelNameFromType(enemyType)

    local enemyInfo = TableUtils.Merge({
        ModelName = modelName,
        Name = displayName,
        TargetBounds = enemyTypeInfo.TargetBounds,
        HealthBarOffset = enemyTypeInfo.HealthBarOffset,
        DeadEffect = enemyTypeInfo.DeadEffect,

        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        GameClass = self,
        MapClass = self.MapClass,
        TimeManager = self.TimeManager
    }, enemyInfo) :: EnemyClass.EnemyInfo

    return EnemyClass.new(enemyInfo)
end

function GameClass.IsSpawningPaused(self: Class): boolean
    return self.PauseSpawning == true
end

function GameClass.SetSpawningPaused(self: Class, enabled: boolean)
    self.PauseSpawning = enabled
end

-- Creates and spawns an enemy, replicating and adding it to the game.
function GameClass.SpawnEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?): EnemyClass.Class
    if not enemyInfo.BypassPause and self:IsSpawningPaused() then
        return
    end
    if not self:IsActive() then
        return
    end

    local enemy = self:CreateEnemy(enemyInfo)
    self:ReplicateEnemy(enemy)
    self:StoreEnemy(enemy)

    local waveIndex = enemyInfo.Wave
    if waveIndex then
        self.GameMaid:GiveTask(enemy.Destroyed:Once(function()
            self.WaveKills[waveIndex] = (self.WaveKills[waveIndex] or 0) + 1

            if self:CanWaveSkip(waveIndex) then
                self.WaveSkipAllowed:Fire(waveIndex)
            end
            if self:GetWaveSpawnedEnemyCount(waveIndex) <= 0 then
                self.WaveCleared:Fire(waveIndex)

                if self:GetWave() == waveIndex then
                    self.WaveCompleted = true
                end
            end
        end))
    end

    self:ConnectEnemyDeath(enemy)
    self:ConnectEnemyFinished(enemy)

    return enemy
end

function GameClass.IsAnnouncePathDisabled(self: Class): boolean
    return false
end

function GameClass.AnnouncePathOpen(self: Class, pathIndex: number | string)
    local params = self:GetParameters()

    local blacklistedGamemodes = { "Expedition", "Raid", "BossRush" }
    if not params.Gamemode or table.find(blacklistedGamemodes, params.Gamemode) then
        return
    end
    if self.MapClass:GetPathsCount() <= 1 then
        return
    end
    if self:IsAnnouncePathDisabled() then
        return
    end

    local pathSpawnHistory = self.PathSpawnHistory or {}
    local duration = 5

    if self.LastPathIndex == pathIndex or pathIndex == 1 then
        return
    end
    if pathSpawnHistory[tostring(pathIndex)] then
        return
    end

    self.PathSpawnHistory[tostring(pathIndex)] = os.time()
    self.LastPathIndex = pathIndex

    local path = self.MapClass:GetPath(pathIndex)
    if not path or not next(path) then
        return
    end

    for _, player in self.PlayerGroup:GetPlayers() do
        Nodes.SHOW_PATH_VISUALIZER:FireClient(player, { [tostring(pathIndex)] = path })
    end

    self.GameMaid:Add(self.TimeManager:Delay(duration, function()
        for _, player in self.PlayerGroup:GetPlayers() do
            Nodes.HIDE_PATH_VISUALIZER:FireClient(player, { [tostring(pathIndex)] = path })
        end
    end))

    self:SendGameWarning({
        Text = "Path Open!",
        SubText = `An enemy has spawned on Path {pathIndex}!`,
        Duration = duration,
        UseOsTime = true
    })
end

function GameClass.ConnectEnemyFinished(self: Class, enemy: EnemyClass.Class)
    self.GameMaid:GiveTask(enemy.Finished:Once(function()
        self:OnEnemyReachedBase(enemy)
    end))
end

function GameClass.ConnectEnemyDeath(self: Class, enemy: EnemyClass.Class)
    self.GameMaid:GiveTask(enemy.Died:Connect(function(damageInfo: Types.DamageInfo)
        local player = damageInfo.Owner
        if player then
            self.EnemyKilled:Fire(player, enemy)
            self:GiveEnemyKillIncome(player, enemy)
        end
    end))
end

function GameClass.StoreEnemy(self: Class, enemy: EnemyClass.Class)
    table.insert(self.Enemies, enemy)

    self.GameMaid:Add(enemy.Destroyed:Once(function()
        local index = table.find(self.Enemies, enemy)
        if index then
            table.remove(self.Enemies, index)
        end
    end))
end

function GameClass.SpawnCustomEnemy(self: Class, enemy: EnemyClass.Class)
    self:ReplicateEnemy(enemy)
    self:StoreEnemy(enemy)

    self.GameMaid:GiveTask(enemy.Died:Connect(function(damageInfo: Types.DamageInfo)
        local player = damageInfo.Owner
        if player then
            self.EnemyKilled:Fire(player, enemy)
            self:GiveEnemyKillIncome(player, enemy)
        end
    end))

    self.GameMaid:GiveTask(enemy.Finished:Once(function()
        self:OnEnemyReachedBase(enemy)
    end))
    return enemy
end

function GameClass.GiveEnemyKillIncome(self: Class, player: Player, enemy: EnemyClass.Class)
    for _, gamePlayer in self.GamePlayers do
        local income = self:GetEnemyKillIncome(enemy)
        if income > 0 then
            gamePlayer:AddYen(income)
        end
    end
end

function GameClass.GetEnemyKillIncome(self: Class, enemy: EnemyClass.Class): number
    local yenPerKill = self.Settings.YenPerKill
    local yenMultiplier = enemy:GetYenMultiplier()
    local income = yenPerKill * yenMultiplier
    return income
end

function GameClass.ModifySummonInfo(self: Class, enemyInfo: EnemyClass.EnemyInfo)
    return enemyInfo
end

-- Spawns summon
function GameClass.SpawnSummon(self: Class, enemyInfo: EnemyClass.EnemyInfo?)
    if not enemyInfo.BypassPause and self:IsSpawningPaused() then
        return
    end
    if not self:IsActive() then
        return
    end

    local enemyInfo = self:ModifySummonInfo(TableUtils.Merge({
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),

        GameClass = self :: {},
        MapClass = self.MapClass,

        TimeManager = self.TimeManager
    }, enemyInfo)) :: EnemyClass.EnemyInfo

    local summon = SummonClass.new(enemyInfo)
    self:ReplicateSummon(summon)
    table.insert(self.Summons, summon)

    self.GameMaid:GiveTask(summon.Destroyed:Connect(function()
        local index = table.find(self.Summons, summon)
        if index then
            table.remove(self.Summons, index)
        end
    end))
    return summon
end

-- // Clear Entities
function GameClass.ClearEnemies(self: Class)
    while #self.Enemies > 0 do
        local enemy = table.remove(self.Enemies)
        enemy:Destroy()
    end
end

function GameClass.ClearSummons(self: Class)
    while #self.Summons > 0 do
        local summon = table.remove(self.Summons)
        summon:Destroy()
    end
end

function GameClass.ClearUnits(self: Class)
    for _, gamePlayer in self.GamePlayers do
        for _, unit: UnitClass.Class in gamePlayer.GameUnits do
            unit:Destroy()
        end
        table.clear(gamePlayer.GameUnits)
    end
end

function GameClass.ClearEntities(self: Class)
    self:ClearRewardPickups()
    self:ClearEnemies()
    self:ClearSummons()
end

-- // Enemies
function GameClass.GetEnemyHealth(self: Class, enemyInfo: EnemyClass.EnemyInfo?, waveIndex: number?)
    if not self.Scaling then
        return 1
    end

    local baseHealth = self.Scaling.BaseHealth
    local enemyHPs = self.Scaling.EnemyHP or {}
    local enemyInfo: EnemyClass.EnemyInfo = enemyInfo or {}
    local enemyType = enemyInfo.Type

    if string.sub(enemyType, 1, 4) == "Boss" and not enemyHPs[enemyType] then
        enemyType = "Boss"
    end

    -- print("BASE HEALTH", baseHealth and baseHealth[enemyType] or 1)
    return baseHealth and baseHealth[enemyType] or 1
end

function GameClass.GetEnemyTypes(self: Class)
    local mapData = self.MapData or {}
    return mapData.EnemyTypes or {}
end

function GameClass.GetEnemyInfoFromType(self: Class, enemyType: string)
    local enemyTypes = self:GetEnemyTypes()
    return enemyTypes[enemyType]
end

function GameClass.GetEnemyNameFromType(self: Class, enemyType: string)
    local enemyInfo = self:GetEnemyInfoFromType(enemyType)
    return enemyInfo and (enemyInfo.DisplayName or enemyInfo.ModelName) or enemyType
end

function GameClass.GetModelNameFromType(self: Class, enemyType: string)
    local enemyInfo = self:GetEnemyInfoFromType(enemyType)
    return enemyInfo and (enemyInfo.ModelName or enemyInfo.DisplayName) or "Example"
end

function GameClass.GetEnemyModelFromType(self: Class, enemyType: string)
    local enemyInfo = self:GetEnemyInfoFromType(enemyType)
    local modelName = enemyInfo and enemyInfo.ModelName or enemyType
    return ReplicatedStorage.Assets.Enemies:FindFirstChild(modelName)
end

function GameClass.GetEnemySpawnPath(_self: unknown, batch: { Path: number? }): number
    -- return batch.Path or self.MapClass:GetRandomPath()
    return batch.Path or 1
end

function GameClass.GetEnemyModifiers(self: Class, batch: {})
    return TableUtils.MergeValues(self.EnemyModifiers or {}, batch.Modifiers or {})
end

function GameClass.SetEnemyModifiers(self: Class, modifiers: {}?)
    self.EnemyModifiers = modifiers
end

function GameClass.GetWaveEnemies(self: Class, waveIndex: number)
    local waves = self.Waves or {}
    return self.Waves[waveIndex] or {}
end

function GameClass.ModifyEnemySpawnInfo(self: Class, info: EnemyClass.EnemyInfo): EnemyClass.EnemyInfo
    return info
end

function GameClass.SpawnBatch(self: Class, batch: EnemyBatch, waveIndex: number)
    local iterationDelay = (typeof(batch) == "table" and batch.Iteration) or self.Settings.EnemyIterationDelay

    if batch[1] and type(batch[1]) == "table" then
        for _, nestedBatch in batch do
            self:SpawnBatch(nestedBatch, waveIndex)
        end
    else
        local spawnDelay = batch.Delay
        local enemyType = batch.Type
        local count = batch.Count or 1
        local modifiersData = batch.ModifiersData

        local summonEnemies = batch.SummonEnemies
        iterationDelay = batch.Iteration or iterationDelay

        if spawnDelay then
            self.TimeManager:Wait(spawnDelay)
        end

        for enemyIndex = 1, count do
            local enemyTypeInfo = self:GetEnemyInfoFromType(enemyType) or {}
            local enemyHealth = self:GetEnemyHealth(batch, waveIndex)
            local healthScaling = self:GetHealthScaling(waveIndex)
            local path = self:GetEnemySpawnPath(batch)
            local modifiers = self:GetEnemyModifiers(batch)

            local parameters = self:ModifyEnemySpawnInfo({
                ModifiersData = modifiersData,
                SummonEnemies = summonEnemies,
                Type = enemyType,
                Health = enemyHealth * healthScaling,
                Speed = batch.Speed,
                Shield = batch.Shield,
                Modifiers = modifiers,
                Mechanics = batch.Mechanics or enemyTypeInfo.Mechanics,
                Batch = batch,
                Tags = batch.Tags or {},
                PathIndex = path,
                Wave = waveIndex
            })

            local enemy = self:SpawnEnemy(parameters)
            if enemyIndex < count then
                self.TimeManager:Wait(iterationDelay)
            end
        end
    end
end

-- // Scaling
function GameClass.UpdateScaling(self: Class, parameters: Parameters?)
    local parameters = parameters or self:GetParameters()
    local scalingInfo: Types.MapScaling = Information.Maps:GetMapScaling(parameters)

    if not scalingInfo or not next(scalingInfo) then
        if RunService:IsStudio() and parameters.Gamemode ~= "Lobby" then
            warn(`Scaling info not found for {parameters.Gamemode} - {parameters.MapName} - {parameters.ActName}`)
        end
        return
    end

    self.Scaling = scalingInfo
end

function GameClass.GetMapScaling(self: Class): number
    local mapData = self.MapData or {}
    local mapIndex = mapData.ProgressionIndex or 1
    local baseScaling = self.Scaling.Map[1] or 1
    local indexScaling = self.Scaling.Map[2] or 0
    return baseScaling * math.pow(mapIndex, indexScaling)
end

function GameClass.GetActScaling(self: Class): number
    local actData = self.ActData or {}
    local actIndex = actData.ProgressionIndex or 1
    local baseScaling = self.Scaling.Act[1] or 1
    local indexScaling = self.Scaling.Act[2] or 0
    local indexOffset = self.Scaling.Act[4] or 1
    return baseScaling + (indexScaling * (actIndex - indexOffset))
end

function GameClass.GetDifficultyScaling(self: Class): number
    local parameters = self:GetParameters()
    local mapData = self.MapData or {}
    local difficulty = parameters.Difficulty

    local difficulties = mapData.Difficulties or {}
    local difficultyIndex = table.find(difficulties, difficulty) or 1
    return self.Scaling.Difficulty[difficultyIndex] or 1
end

function GameClass.GetMultiplayerScaling(self: Class): number
    local players = self.PlayerGroup:GetPlayers()
    local scaling = self.Scaling.Multiplayer[1] + (self.Scaling.Multiplayer[2] * #players)
    return scaling
end

function GameClass.GetWaveScaling(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local jumpModifier = self.Scaling.WaveJump[1] + (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3]))
    local scalingFactor = math.pow(self.Scaling.WaveScaling[1], wave)
    return jumpModifier * scalingFactor
end

function GameClass.GetModifierScaling(self: Class): number
    local modifierScalings = self.Scaling.ModifiersScaling or {}
    local totalMultiplier = 1

    for modifier in self.GameModifiers:GetAll() do
        totalMultiplier *= (modifierScalings[modifier] or 1)
    end
    return totalMultiplier
end

function GameClass.GetHealthScaling(self: Class, wave: number?): number
    local mapScaling = self:GetMapScaling()
    local actScaling = self:GetActScaling()
    local waveScaling = self:GetWaveScaling(wave)
    local difficultyScaling = self:GetDifficultyScaling()
    local multiplayerScaling = self:GetMultiplayerScaling()
    local modifierScaling = self:GetModifierScaling()

    if workspace:GetAttribute("DebugScaling") then
        print(mapScaling, actScaling, waveScaling, difficultyScaling, multiplayerScaling, modifierScaling)
    end
    return mapScaling
        * actScaling
        * difficultyScaling
        * multiplayerScaling
        * waveScaling
        * modifierScaling
        * EncounterExtensions.GetHealthMultiplier(self)
end

function GameClass.UpdateMapData(self: Class, parameters: Parameters?)
    local parameters = parameters or self:GetParameters()
    local mapData = Information.Maps:GetMapData(parameters.Gamemode, parameters.MapName) or {}
    local actData = Information.Maps:GetActData(parameters.Gamemode, parameters.MapName, parameters.ActName) or {}

    mapData, actData = EncounterExtensions.Transform(self, mapData, actData)
    self.MapData = mapData
    self.ActData = actData
    self.Waves = actData.Waves or mapData.Waves

    self:SetMaxWave(self.Waves and #self.Waves)
    self:UpdateScaling()
    self:ConnectResistances()
    self:SetupModifiers()
    return mapData, actData
end

function GameClass.SetNextParameters(self: Class)
    local parameters = self:GetParameters()
    local currentGamemode = parameters.Gamemode
    local currentMapName = parameters.MapName
    local currentActName = parameters.ActName
    local nextActName = Information.Maps:GetNextActName(currentGamemode, currentMapName, currentActName)

    if nextActName then
        parameters = TableUtils.Merge(parameters, {
            ActName = nextActName
        })
    else
        local nextMapName = Information.Maps:GetNextMapName(currentGamemode, currentMapName)
        local nextActName = Information.Maps:GetActName(currentGamemode, nextMapName, 1)

        parameters = TableUtils.Merge(parameters, {
            MapName = nextMapName,
            ActName = nextActName
        })
    end

    self:SetParameters(parameters)
    self:UpdateMapData()
end

-- // Modifiers/Resistances
function GameClass.GetModifiers(self: Class): { [string]: any }
    local mapData = self.MapData or {}
    local params = self:GetParameters()
    return TableUtils.Merge(mapData.Modifiers or {}, params.GameModifiers or {})
end

function GameClass.GetResistances(self: Class): { [string]: number }
    local mapData = self.MapData or {}
    local mapResistances = mapData.Resistances or {}
    local gameResistances = self.Replica.Data.GameResistances or {}
    return TableUtils.Merge(mapResistances, gameResistances)
end

function GameClass.SetResistances(self: Class, resistances: { [string]: number }?)
    self.Replica:Set({ "GameResistances" }, resistances or {})
end

function GameClass.SetupModifiers(self: Class)
    self.GameModifiers:RemoveAll()

    for modifier, value in self:GetModifiers() do
        self.GameModifiers:AddModifier(modifier, value)
    end
end

function GameClass.ConnectResistances(self: Class)
    self.Maid.EnemyResistances = self.EnemyAdded:Connect(function(enemy)
        if enemy:IsClone() then
            return
        end

        for resistance, value in (self:GetResistances() or {}) do
            enemy:AddResistance(resistance, value)
        end
    end)
end

-- Returns the total buffs from the player's equipped assets. Asset buffs are defined in
-- MapData.AssetBuffs
function GameClass.GetAssetBuffs(self: Class, player: Player): { [string]: number }
    local assetBuffs = Information:GetAssetBuffs(self.MapData.AssetBuffs or {})
    local gamePlayer = self.GamePlayers[player]
    local hotbar = gamePlayer.HotbarClass
    local output = {}

    for assetName, buffs in assetBuffs do
        if hotbar:IsAssetEquipped(assetName) then
            output = TableUtils.Extend(output, buffs)
        end
    end
    return output
end

-- Applies buffs to the passed reward entries based on the player's current buffs
function GameClass.GetBuffedRewardEntries(
    self: Class,
    player: Player,
    rewardEntries: { Types.RewardEntry }
): { Types.RewardEntry }
    local assetBuffs = self:GetAssetBuffs(player)
    local output = UnitUtils:GetBuffedRewardEntries(rewardEntries, assetBuffs)

    -- MVP Buff Min 3 players, max 4 players, +25% amount per player
    local mvp = self:GetMVP()
    local players = self:GetPlayers()
    local playerCount = #players

    if playerCount >= Information.MVPMinPlayers and mvp == player then
        local amountBuff = 25 * math.clamp(playerCount, Information.MVPMinPlayers, 4)

        for index, rewardEntry in output do
            if not rewardEntry.MVPBoosted then
                continue
            end

            local buffedEntry = output[index]
            local buffedAmount = buffedEntry.Amount or 1
            local initialAmount = rewardEntry.Amount or 1
            local toAdd = math.floor(initialAmount * amountBuff / 100)
            buffedEntry.Amount = buffedAmount + toAdd
            buffedEntry.MVPBuff = amountBuff
        end
    end

    return output
end

-- // Prompts

-- Prompt a vote to skip the current wave. Yields until a response is received or after a
-- set duration.
function GameClass.PromptSkipWaveVote(self: Class): boolean
    local thread = coroutine.running()
    local players = self:GetPlayers()
    local currentWave = self:GetWave()

    local votePrompt = VotePromptClass.new({
        Title = "Skip Wave?",
        Text = "Requires 50% to skip the wave.",
        AcceptText = "Skip Wave",
        DisableDecline = true,
        VotePercentage = 0.50,
        EndTime = os.time() + self.Settings.WaveSkipVoteTime
    })
    self.Maid.GameMaid.VotePrompt = votePrompt

    votePrompt:AddPlayers(players)
    votePrompt:OnCompleted(function(result: boolean?)
        coroutine.resume(thread, true)
    end)

    -- If wave cleared during prompt, destroy
    votePrompt.Maid:GiveTask(self.WaveCleared:Connect(function(waveIndex)
        if waveIndex >= currentWave then
            votePrompt:Destroy()
            coroutine.resume(thread, true)
        end
    end))

    -- Handle Auto Skip Wave setting
    task.defer(function()
        for _, player in players do
            local gamePlayer = self:GetGamePlayer(player)
            if not gamePlayer then
                continue
            end

            if gamePlayer.PlayerClass:GetSettingValue("AutoSkipWaves") and votePrompt.Request_Response then
                votePrompt:Request_Response(player, true)
            end
        end
    end)

    return coroutine.yield()
end

-- Returns whether the specified player has at least 1 unit equipped. Override in
-- gamemodes with custom hotbars
function GameClass.VerifyUnitEquipped(self: Class, player: Player): boolean
    local gamePlayerClass: GamePlayerClass.Class = self:GetGamePlayer(player)
    local slots = gamePlayerClass.HotbarClass:GetSlots()
    if not next(slots) then
        return false, "You must have units equipped before starting a game!"
    end
    return true
end

-- Returns whether all players can start the game
function GameClass.VerifyAllPlayersCanStart(self: Class)
    return true
end

-- Prompt a vote to start the game early. Yields until a response is received or after a
-- set duration.
function GameClass.PromptStartGameVote(self: Class)
    local thread = coroutine.running()
    local players = self:GetPlayers()

    local votePrompt = VotePromptClass.new({
        Title = "Start Game?",
        Text = "Requires 50% to start the game.",
        AcceptText = "Start Game",
        DisableDecline = true,
        VotePercentage = 0.50,
        EndTime = if self.Settings.GameStartVoteTime then os.time() + self.Settings.GameStartVoteTime else nil,
        OnVerifyResponse = function(player: Player, response: boolean)
            if not response then
                return
            end

            local isAllAllowed, message = self:VerifyAllPlayersCanStart()
            if not isAllAllowed then
                if message then
                    self:SendWarning(message)
                end
                return false
            end

            local isAllowed, message = self:VerifyUnitEquipped(player)
            if not isAllowed then
                local playerClass = PlayerClasses[player]
                playerClass:SendWarning(message, 5)
                Nodes.TOGGLE_MENU:FireClient(player, "UnitInventory", true)
                return false
            end
        end
    })
    votePrompt:AddPlayers(players)
    votePrompt:OnCompleted(function(result: boolean)
        coroutine.resume(thread, result)
    end)
    votePrompt.Maid:GiveTask(self.GamePlayerAdded:Connect(function(gamePlayer: GamePlayerClass.Class)
        votePrompt:AddPlayer(gamePlayer.Player)

        if gamePlayer.PlayerClass:GetSettingValue("AutoVoteStart") and votePrompt.Request_Response then
            votePrompt:Request_Response(gamePlayer.Player, true)
        end
    end))

    self.Maid.GameMaid.VotePrompt = votePrompt

    -- Handle Auto Vote Start setting
    task.defer(function()
        for _, player in players do
            local gamePlayer = self:GetGamePlayer(player)
            if not gamePlayer then
                continue
            end

            if gamePlayer.PlayerClass:GetSettingValue("AutoVoteStart") and votePrompt.Request_Response then
                votePrompt:Request_Response(player, true)
            end
        end
    end)

    return coroutine.yield()
end

-- Prompt a game vote with any parameters.
function GameClass.PromptGameVote(self: Class, voteParams: VotePromptClass.Parameters)
    local thread = coroutine.running()
    local players = self:GetPlayers()

    local votePrompt = VotePromptClass.new(TableUtils.Merge({
        Title = "Start Game?",
        Text = "Requires 50% to start the game.",
        AcceptText = "Start Game",
        VotePercentage = 0.50,
        EndTime = if self.Settings.GameStartVoteTime then os.time() + self.Settings.GameStartVoteTime else nil,
        OnVerifyResponse = function(player: Player, response: boolean)
            if not response then
                return
            end
        end
    }, voteParams))
    votePrompt:AddPlayers(players)
    votePrompt:OnCompleted(function(result: boolean)
        coroutine.resume(thread, result)
    end)
    votePrompt.Maid:GiveTask(self.GamePlayerAdded:Connect(function(gamePlayer: GamePlayerClass.Class)
        votePrompt:AddPlayer(gamePlayer.Player)

        -- Extend if needed
        if voteParams.AutoVoteCallback then
            voteParams.AutoVoteCallback(gamePlayer.Player)
        end
    end))

    self.Maid.GameMaid.GameVotePrompt = votePrompt

    -- Handle Auto Vote Start setting
    task.defer(function()
        for _, player in players do
            local gamePlayer = self:GetGamePlayer(player)
            if not gamePlayer then
                continue
            end

            -- Extend if needed
            if voteParams.AutoVoteCallback then
                voteParams.AutoVoteCallback(gamePlayer.Player)
            end
        end
    end)

    return coroutine.yield()
end

function GameClass.GetQueueData(self: Class)
    local parameters = self:GetParameters()
    return Information.Maps:SanitizeQueueData(parameters)
end

function GameClass.CreateGameParty(self: Class)
    local players = self:GetPlayers()

    local gameParty = PartyClass.new({
        IsGameParty = true,
        SessionStats = self:GetSessionStats(),
        QueueData = self:GetQueueData()
    })
    self.Maid.GameParty = gameParty

    -- Add current players to game party
    for _, player in players do
        if not player:IsDescendantOf(game.Players) then
            continue
        end

        gameParty:AddPlayer(player)

        if player == self:GetHost() then
            gameParty:SetLeader(player)
        end
    end

    gameParty.Maid:GiveTask(self.PlayerGroup.PlayerAdded:Connect(function(player: Player)
        gameParty:AddPlayer(player)

        if player == self:GetHost() then
            gameParty:SetLeader(player)
        end
    end))

    gameParty.Maid:GiveTask(self.PlayerGroup.PlayerRemoved:Connect(function(player: Player)
        gameParty:RemovePlayer(player)
    end))

    -- Return kicked party members to lobby
    gameParty.PlayerKicked:Connect(function(player: Player)
        self:Lobby(player)
    end)

    -- Destroy party if game started
    gameParty.Maid:GiveTask(self.GameStarted:Connect(function()
        gameParty:Destroy()
    end))

    -- Clear players to destroy game if new game is started via party
    gameParty.GameStarting:Once(function()
        self:ResetPlayers()
        self.PlayerGroup:RemovePlayers(players)
    end)
end

function GameClass.SendMessage(self: Class, message: string, properties: Types.MessageProperties?)
    for _, player in self:GetPlayers() do
        Nodes.CLIENT_NOTIFICATION:FireClient(player, message, properties)
    end
end

function GameClass.SendDefault(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        Nodes.CLIENT_MESSAGE:FireClient(player, message, lifetime)
    end
end

function GameClass.SendWarning(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        Nodes.CLIENT_WARN:FireClient(player, message, lifetime)
    end
end

function GameClass.SendSuccess(self: Class, message: string, lifetime: number?)
    for _, player in self:GetPlayers() do
        Nodes.CLIENT_SUCCESS:FireClient(player, message, lifetime)
    end
end

function GameClass.SendGameWarning(self: Class, params: Types.GameWarningParameters)
    for _, gamePlayer in self.GamePlayers do
        gamePlayer:SendGameWarning(params)
    end
end

-- // Rifts
function GameClass.SpawnRift(self: Class, params: RiftClass.Parameters): RiftClass.Class
    local rift = RiftClass.new(TableUtils.Merge(params, {
        GameClass = self
    }))
    if not rift then
        return
    end

    return rift
end

-- // Spectating
function GameClass.AddSpectator(self: Class, player: Player)
    self.Replica:Subscribe(player)
    self.MapClass:AddSpectator(player)

    self.Maid[`Spectator_{player.Name}`] = function()
        self.Replica:Unsubscribe(player)
    end
end

function GameClass.RemoveSpectator(self: Class, player: Player)
    self.Maid[`Spectator_{player.Name}`] = nil
    self.MapClass:RemoveSpectator(player)
end

function GameClass.IsServerRestarting(self: Class): boolean
    return Nodes.SERVER_RESTART_SCHEDULED:Get()
end

function GameClass.IsRestartAllowed(self: Class, player: Player): boolean?
    local host = self:GetAnyHost()
    if host and host ~= player then
        return
    end
    if not self:VerifyAllPlayersCanPlay() then
        return
    end
    if self.StopGameActions then
        return
    end
    if self:IsServerRestarting() then
        return
    end

    return true
end

function GameClass.IsNextAllowed(self: Class, player: Player): boolean?
    local host = self:GetAnyHost()
    if host and host ~= player then
        return
    end
    if self:IsActive() then
        return
    end
    if self.Result ~= true then
        return
    end
    if self:HasNextStage() ~= true then
        return
    end
    if self.StopGameActions then
        return
    end
    if self:IsServerRestarting() then
        return
    end

    return true
end

-- // Requests
function GameClass.Request_Restart(self: Class, player: Player)
    local playerClass = PlayerClasses[player]

    if self:IsServerRestarting() then
        playerClass:SendWarning(`Unable to start game while server is restarting!`)
        return
    end

    local isAllowed = playerClass:Debounce("RequestRestartGame", 3)
    if not isAllowed then
        return
    end

    if not self:IsRestartAllowed(player) then
        return
    end

    self.StopGameActions = true
    self:Restart()
end

function GameClass.Request_Next(self: Class, player: Player)
    local playerClass = PlayerClasses[player]

    if self:IsServerRestarting() then
        playerClass:SendWarning(`Unable to start game while server is restarting!`)
        return
    end

    local isAllowed = playerClass:Debounce("RequestNextGame", 1)
    if not isAllowed then
        return
    end

    if not self:IsNextAllowed(player) then
        return
    end

    self.StopGameActions = true
    self:Next()
end

function GameClass.Request_Lobby(self: Class, player: Player)
    self:Lobby(player)
end

function GameClass.Request_TeleportToSpawn(self: Class, player: Player)
    if not self:HasPlayer(player) and not self.MapClass.SpectatorGroup:HasPlayer(player) then
        return
    end

    local playerClass = PlayerClasses[player]
    local isAllowed = playerClass:Debounce("TeleportToSpawn", 1)
    if isAllowed then
        self.MapClass:TeleportCharacterToSpawn(player, true)
    else
        playerClass:SendWarning("Please wait before doing that again!")
    end
end

function GameClass.Request_SetYen(self: Class, player: Player, amount: number)
    assert(
        Information:HasCommandAccess(player) or self.Settings.YenManagement,
        `Player {player.Name} tried to set their yen when they're not allowed to`
    )
    assert(
        GeneralUtils:VerifyNumber(amount, 1, Information.MaxYen, true),
        `Player {player.Name} tried to set their yen to an invalid amount {amount}`
    )

    local gamePlayer = self:GetGamePlayer(player)
    gamePlayer:SetYen(amount)
    gamePlayer.PlayerClass:SendSuccess(`Set Yen to {amount}!`)
end

function GameClass.Request_CollectPickup(self: Class, player: Player, pickupId: string)
    local pickupData = self:GetRewardPickup(pickupId)
    if not pickupData then
        return
    end
    -- TODO add distance verification if wanted

    self:RemoveRewardPickup(pickupId)
    self.PickupCollected:Fire(pickupData, player)
end

-- // Internal

-- Creates a new GamePlayer object for the specified Player.
function GameClass._CreateGamePlayer(self: Class, player: Player): GamePlayerClass.Class
    local parameters: GamePlayerClass.Parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = not self:IsActive(),
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    }
    return GamePlayerClass.new(player, parameters)
end

-- Creates and adds a new GamePlayer object for the specified Player.
function GameClass._AddGamePlayer(self: Class, player: Player): GamePlayerClass.Class
    local gamePlayer = self:_CreateGamePlayer(player)
    GameClass.PlayerGames[player] = self
    self.GamePlayers[player] = gamePlayer

    gamePlayer:Initialize()
    gamePlayer.SessionRewards:Restore(self.SessionRewardHistory[tostring(player.UserId)])
    self.SessionRewardHistory[tostring(player.UserId)] = nil

    self:AnnounceJoin(player)

    local tutorialName = self.Replica.Data.Tutorial
    local tutorialPages = tutorialName and Information.Tutorials[tutorialName]
    Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, tutorialPages or Information.Tutorials.FirstGame)

    self.GamePlayerAdded:Fire(gamePlayer)
    Nodes.GAME_PLAYER_ADDED:FireSelf(player)

    gamePlayer.UnitPlaced:Connect(function(...: UnitClass.Class)
        Nodes.LOG_ONBOARDING_EVENT:FireSelf(player, FunnelSteps.PLACED_FIRST_UNIT)
        self:ReplicateUnit(...)
    end)

    gamePlayer.ClonePlaced:Connect(function(...: UnitClass.Class)
        self:ReplicateClone(...)
    end)

    gamePlayer.PhantomPlaced:Connect(function(...: UnitClass.Class)
        self:ReplicatePhantom(...)
    end)

    return gamePlayer
end

function GameClass._RemoveGamePlayer(self: Class, player: Player)
    local gamePlayer = self:GetGamePlayer(player)
    if gamePlayer then
        self.GamePlayerRemoving:Fire(player, gamePlayer)
        gamePlayer:Destroy()
        GameClass.PlayerGames[player] = nil
        self:AnnounceLeave(player)

        self.GamePlayers[player] = nil
        self.GamePlayerRemoved:Fire(player)
        Nodes.GAME_PLAYER_REMOVED:FireSelf(player)

        if gamePlayer.PlayerClass and next(gamePlayer.PlayerClass) then
            gamePlayer.PlayerClass:SessionSet({ "GameResults" }, nil)
        end
    end

    if not next(self.GamePlayers) then
        self:Destroy()
    elseif self:GetHost() == player then
        self:SetRandomHost()
    end
end

function GameClass.Destroy(self: Class)
    if self.IsDestroying or not self.Replica then
        return
    end
    self.IsDestroying = true

    self.Destroying:Fire()
    self:ClearEntities()
    self.Maid:Destroy()
    self.Replica:Destroy()

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

Nodes.PLAYER_GET_CURRENT_GAME:IgnoreClient()
Nodes.PLAYER_GET_CURRENT_GAME:Connect(function(player: Player)
    return GameClass.PlayerGames[player] :: any
end)

Nodes.GET_GAME_FROM_ID:IgnoreClient()
Nodes.GET_GAME_FROM_ID:Connect(GameClass.Get :: any)

Nodes.GET_ACTIVE_GAMES:IgnoreClient()
Nodes.GET_ACTIVE_GAMES:Connect(GameClass.GetAll :: any)

Nodes.GAME_STARTED:IgnoreClient()

return GameClass
