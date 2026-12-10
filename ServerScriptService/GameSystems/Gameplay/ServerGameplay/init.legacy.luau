local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TeleportUtil = require(ReplicatedStorage.Shared.TeleportUtil)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local GameClass = require(script.GameClass)
const GameHotbarClass =
    require("@game/ServerScriptService/GameSystems/Gameplay/ServerGameplay/GameClass/GameHotbarClass")
const GameHotbarTomeSelection =
    require("@game/ServerScriptService/GameSystems/Gameplay/ServerGameplay/GameHotbarTomeSelection")
GameHotbarClass.configureTomeSelection(
    GameHotbarTomeSelection.onExpeditionTomeSelected,
    GameHotbarTomeSelection.onEquipmentTomeSelected
)
local GamemodeDirectory = script.Parent.Gamemodes

local spectators = {} :: { [Player]: { Cleanup: () -> () } }
local isStudio = RunService:IsStudio()

local function unsubscribeSpectator(gameObj: GameClass.Class, player: Player)
    if not spectators[player] then
        return
    end
    local slot = spectators[player]
    spectators[player] = nil

    gameObj:RemoveSpectator(player)
    pcall(function()
        if slot.Cleanup then
            slot.Cleanup()
        end
    end)
end

local function subscribeSpectator(gameObj: GameClass.Class, player: Player)
    if spectators[player] then
        return
    end

    gameObj:AddSpectator(player)

    local removedConn = Players.PlayerRemoving:Connect(function(p)
        if p == player then
            unsubscribeSpectator(gameObj, player)
        end
    end)

    spectators[player] = {
        Cleanup = function()
            if removedConn then
                removedConn:Disconnect()
            end
        end
    }
end

local _realGame: GameClass.Class
local isGameReady = false

type Parameters = {
    QueueData: Types.QueueData,
    Players: { Player }?,
    Leader: Player?,
    SessionStats: {}?,
    SessionTime: number?,
    AutoRejoinData: {}?,
    SessionRewardHistory: {}?
}

local function getGamemodeDirectory(gamemode: string): Folder
    if string.find(gamemode, "BossRush") then
        return GamemodeDirectory.BossRush
    end
    return GamemodeDirectory
end

local function teleportToGame(
    players: {},
    queueData: {},
    reservedServerId: string?,
    sessionData: {}?
): (boolean, string?)
    local retries = 0
    local maxRetried = 10
    local retryDelay = 0.5

    local success = nil
    local serverId = nil
    local accessCode = reservedServerId

    -- this whole pcall thing needed to handle ReserveServer http errors
    local function reserveServer()
        return TeleportService:ReserveServerAsync(game.PlaceId)
    end

    if not accessCode then
        success, accessCode, serverId = pcall(reserveServer)
        while not success and retries < maxRetried do
            warn("unable to reserve server", accessCode)
            task.wait(retryDelay)
            success, accessCode, serverId = pcall(reserveServer)
            retries += 1
        end
        print(success, accessCode, serverId)

        if not success then
            return false, accessCode
        end
    end

    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ReservedServerAccessCode = accessCode

    local cleanupTransitions = {}
    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        Nodes.END_UI_NAVIGATION:FireClient(player, "EnterGamemode")
        table.insert(
            cleanupTransitions,
            playerClass:PromptScreenTransition({
                Duration = 30,
                QueueData = queueData
            })
        )
    end

    local teleportData = {
        QueueData = queueData,
        FromPrivateServer = (game.PrivateServerId ~= ""),
        AccessCode = accessCode,
        ServerId = serverId
    }

    if typeof(sessionData) == "table" then
        for key, value in sessionData do
            teleportData[key] = value
        end
    end

    teleportOptions:SetTeleportData(teleportData)

    local success, result = TeleportUtil:SafeTeleport(game.PlaceId, players, teleportOptions)
    if not success then
        for _, cleanup in cleanupTransitions do
            cleanup()
        end
    end

    return success, result
end

local function teleportToLobby(player: Player)
    if isStudio then
        return
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local joinData = player:GetJoinData()
    local teleportData: Types.TeleportData? = joinData and joinData.TeleportData

    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ShouldReserveServer = (teleportData and teleportData.FromPrivateServer)

    local cleanupTransition = playerClass:PromptScreenTransition({ Duration = 30 })
    local success, result = TeleportUtil:SafeTeleport(game.PlaceId, { player }, teleportOptions)
    if not success and cleanupTransition then
        cleanupTransition()
    end
end

local function showEndResult(player)
    -- Show the spectator that joined, the end screen in case the host leaves
    local parameters = _realGame:GetParameters()
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficulty

    Nodes.SET_END_PARAMETERS:FireClient(player, {
        RestartDisabled = _realGame:IsRestartDisabled(),
        Victory = true,
        Collapsed = true,

        HasNextStage = _realGame:HasNextStage(),
        Rewards = {},
        GainedUnitExp = {},

        TotalTime = _realGame:GetTime(),
        TotalDamage = 0,
        TotalKills = 0,
        TotalYen = 0,

        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,
        Gamemode = gamemode
    })
end

local function IsMissingCrumblingFragment(player: Player): boolean
    if not _realGame then
        return false
    end

    local parameters = _realGame:GetParameters()
    if parameters.Gamemode ~= "Raid" or parameters.MapName ~= "SpiritCity" or parameters.ActName ~= "Act 4" then
        return false
    end

    local playerClass = PlayerClasses[player]
    local amount = playerClass and playerClass:GetAssetAmount("CrumblingFragment") or 0
    return amount < 1
end

local function canAddGamePlayer(player: Player): boolean
    if not _realGame then
        return
    end
    local parameters = _realGame:GetParameters()
    local gamemodeInfo = Information.Maps.GamemodeTypes[parameters.Gamemode] or {}
    local maxPlayers = gamemodeInfo.MaxPlayers or 1

    if parameters.Gamemode == "Event" then
        local eventClass = Nodes.EVENT_GET:InvokeSelf(parameters.EventId)
        local eventInfo = eventClass and eventClass.EventInfo
        maxPlayers = eventInfo and eventInfo.MaxPlayers or maxPlayers
    end

    if #_realGame:GetPlayers() >= maxPlayers then
        return false
    end

    local queueData = _realGame:GetQueueData()
    local leader = _realGame:GetHost() or player

    if not PartyClass.VerifyAccess(leader, { player }, queueData) then
        return false
    end

    if IsMissingCrumblingFragment(player) then
        return false
    end

    return true
end

local function addSpectators()
    for player, _ in spectators do
        if not canAddGamePlayer(player) then
            continue
        end
        unsubscribeSpectator(_realGame, player)
        _realGame.PlayerGroup:AddPlayer(player)
    end
end

local function getSanitizedQueueData(queueData: unknown): Types.QueueData
    assert(typeof(queueData) == "table", `invalid type`)

    -- Only allow EventId if passed event is active
    local eventId = queueData.EventId
    if eventId and not Nodes.EVENT_IS_ACTIVE:InvokeSelf(eventId) then
        queueData.EventId = nil
    end
    return Information.Maps:SanitizeQueueData(queueData)
end

local swappingSpectators: { Player }?
local function startGame(params: Parameters): GameClass.Class
    local queueData = params.QueueData
    if
        queueData.Gamemode == "Sandbox"
        and not Information.Maps:GetSandboxSelection(queueData.MapName, queueData.ActName)
    then
        warn("This map or act is not available in Sandbox.")
        return
    end
    if
        queueData.Gamemode == "Rift"
        and queueData.MapName == "StarrkRift"
        and not params.FromRiftPortal
        and not params.AdminStart
    then
        warn(`StarrkRift can only be started from the rift portal`)
        return
    end
    local players = params.Players or {}

    if typeof(players) == "Instance" then
        players = { players }
    end

    if queueData.Gamemode == "Challenge" then
        local actData = Information.Maps:GetActData("Story", queueData.MapName, queueData.ActName)
        if not actData or typeof(actData.Waves) ~= "table" or #actData.Waves == 0 then
            warn(`Invalid challenge stage: {queueData.MapName} / {queueData.ActName}`)

            for _, player in players do
                local playerClass = PlayerClasses[player]
                if playerClass then
                    playerClass:SendWarning("This challenge is unavailable. Please select another challenge.")
                end
            end

            return
        end
    end

    local riftAutoPlayPlayers = {}
    if
        _realGame
        and not params.Teleport
        and params.FromRiftPortal
        and _realGame:GetGamemode() == "KaijuEvent"
        and queueData.Gamemode == "KaijuEvent"
        and queueData.RiftName == "KaijuEventRift"
    then
        for _, player in players do
            local gamePlayer = _realGame:GetGamePlayer(player)
            if gamePlayer and gamePlayer:IsAutoPlayEnabled() then
                riftAutoPlayPlayers[player] = true
            end
        end
    end

    local sessionRewardHistory = params.SessionRewardHistory
    if _realGame and not _realGame:IsActive() and not params.AutoRejoinData then
        sessionRewardHistory = _realGame:GetSessionRewardHistory(players)
    end

    if params.Teleport and not isStudio then
        queueData.HostUserId = params.Leader and params.Leader.UserId or players[1] and players[1].UserId
        local success = Nodes.TELEPORT_TO_GAME:InvokeSelf(players, queueData, nil, {
            SessionStats = params.SessionStats,
            SessionRewardHistory = sessionRewardHistory,
            FromRiftPortal = params.FromRiftPortal,
            AdminStart = params.AdminStart
        })
        print("teleporting")
        return
    end

    if _realGame then
        if _realGame:IsActive() then
            warn("startGame called while a game is already active; ignoring to avoid a duplicate instance")
            return _realGame
        end

        local oldGame = _realGame
        _realGame = nil

        local oldPlayers = table.clone(oldGame:GetPlayers())
        for _, player in oldPlayers do
            oldGame.PlayerGroup:RemovePlayer(player)
        end

        swappingSpectators = {}

        for plr, slot in spectators do
            table.insert(swappingSpectators, plr)
            pcall(function()
                if slot.Cleanup then
                    slot.Cleanup()
                end
            end)
            spectators[plr] = nil
        end

        if GameClass.Get(oldGame.GameID) == oldGame then
            oldGame:Destroy()
        end
    end

    local sanitizedQueueData = getSanitizedQueueData(queueData)
    local gameInfo = TableUtils.Merge(sanitizedQueueData, {
        Players = players,
        Host = params.Leader or players[1],
        Settings = {},
        SessionTime = params.SessionTime,
        AutoRejoinData = params.AutoRejoinData,
        SessionRewardHistory = sessionRewardHistory
    })

    local gamemodeDirectory: Folder = getGamemodeDirectory(gameInfo.Gamemode)
    local gamemodeModule = gamemodeDirectory:FindFirstChild(gameInfo.Gamemode)
    if not gamemodeModule then
        warn(`Unable to find gamemode module {gameInfo.Gamemode}!`)
        return
    end

    local success, result = pcall(require, gamemodeModule)
    if not success then
        warn(`Failed to require gamemode module {gameInfo.Gamemode}`)
        warn(result)
    end

    local gamemodeClass = result
    local oldGameStats = params.SessionStats or {}

    local newGame: GameClass.Class = (gamemodeClass.new :: (typeof(gameInfo)) -> GameClass.Class)(gameInfo)
    _realGame = newGame
    newGame:InitializeSessionStats(oldGameStats)

    if next(riftAutoPlayPlayers) then
        newGame.Maid:GiveTask(newGame.GamePlayerAdded:Connect(function(gamePlayer)
            if riftAutoPlayPlayers[gamePlayer.Player] then
                riftAutoPlayPlayers[gamePlayer.Player] = nil
                gamePlayer:SetAutoPlayEnabled(true)
            end
        end))
    end

    local function trySetQueueHost(game, player, params, hostUserId)
        if params.Leader == player or (hostUserId and player.UserId == hostUserId) then
            game:SetHost(player)
        elseif not hostUserId and not params.Leader and not game:GetHost() then
            game:SetHost(player)
        end
    end

    local hostUserId = sanitizedQueueData.HostUserId
    if hostUserId then
        newGame:SetHostByUserId(hostUserId)
    end
    -- Handle players join
    for _, player in players do
        newGame.PlayerGroup:AddPlayer(player)

        trySetQueueHost(newGame, player, params, hostUserId)
    end

    if swappingSpectators then
        for _, plr in swappingSpectators do
            subscribeSpectator(newGame, plr)
        end
        swappingSpectators = nil
    end

    newGame.Maid:GiveTask(Nodes.PLAYER_CLASS_LOADED:Connect(function(player: Player)
        if table.find(players, player) then
            newGame.PlayerGroup:AddPlayer(player)
        end

        trySetQueueHost(newGame, player, params, hostUserId)
    end))

    newGame.GamePlayerRemoved:Connect(function(player: Player)
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return
        end

        local respawnLocation = player.RespawnLocation
        playerClass:TeleportCFrame(respawnLocation.CFrame + Vector3.new(0, 3, 0))
    end)

    local success, result = pcall(function()
        return newGame:Start()
    end)

    if not success then
        warn(result)
    end

    newGame.GameEnded:Connect(function()
        addSpectators()
    end)

    newGame.GameCreated:Connect(function()
        addSpectators()
    end)

    newGame.GamePlayerAdded:Connect(function(gamePlayer)
        if spectators[gamePlayer.Player] then
            unsubscribeSpectator(newGame, gamePlayer.Player)
        end
    end)

    newGame.GamePlayerRemoved:Connect(function(player)
        if not newGame:IsActive() then
            addSpectators()
        end
    end)

    newGame.Destroying:Connect(function()
        for player in spectators do
            unsubscribeSpectator(newGame, player)

            if not swappingSpectators then
                newGame:Lobby(player)
            end
        end
        if _realGame == newGame then
            _realGame = nil
        end
    end)

    Nodes.GAME_STARTED:FireSelf(newGame)
    return newGame
end

local function startRealGame(params: Parameters)
    if _realGame then
        return _realGame
    end
    _realGame = startGame(params) :: GameClass.Class
    return _realGame
end

local function handleFriendJoin(teleportData, player)
    if not teleportData or not teleportData.JoinedFriend then
        return
    end

    if not _realGame then
        teleportToLobby(player)
        return
    end

    local hasEnded = _realGame:GetCurrentGameState() ~= "InProgress"
    local isSandbox = _realGame:GetParameters().Gamemode == "Sandbox"
    local canJoinActiveMatch = isSandbox and canAddGamePlayer(player)
    local missingFragment = IsMissingCrumblingFragment(player)
    if missingFragment then
        local playerClass = PlayerClasses[player]
        if playerClass then
            playerClass:SendWarning("You need a CrumblingFragment to join this act!")
        end
    end

    if
        hasEnded
        or missingFragment
        or not canAddGamePlayer(player)
        or (_realGame:IsActive() and not canJoinActiveMatch)
    then
        subscribeSpectator(_realGame, player)

        if hasEnded then
            showEndResult(player)
        end

        return
    end

    _realGame.PlayerGroup:AddPlayer(player)
end

local function handlePlayerJoinData(player: Player)
    local joinData = player:GetJoinData()
    local teleportData: Types.TeleportData? = joinData and joinData.TeleportData
    if not teleportData then
        return
    end

    -- Access code
    handleFriendJoin(teleportData, player)

    if not teleportData.QueueData then
        return
    end

    if isStudio then
        local newGame = startGame(teleportData)
        if teleportData.QueueData.HostUserId == player.UserId then
            newGame:SetHost(player)
        end

        newGame.PlayerGroup:AddPlayer(player)
        return
    end

    _realGame = startRealGame(teleportData)
    if not _realGame then
        return
    end

    -- Add player to game
    if teleportData.QueueData.HostUserId == player.UserId then
        _realGame:SetHost(player)
    end

    _realGame.PlayerGroup:AddPlayer(player)
    _realGame:RestoreAutoRejoinData(teleportData.AutoRejoinData)
    _realGame:RestoreSessionRewardHistory(teleportData.SessionRewardHistory)
    Nodes.GAME_PLAYER_ADDED:FireSelf(player, tostring(_realGame.Replica.Id))

    -- Start game
    if isGameReady then
        return
    end
    isGameReady = true

    _realGame.GamePlayerRemoved:Connect(function(player)
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return
        end

        local respawnLocation = player.RespawnLocation
        playerClass:TeleportCFrame(respawnLocation.CFrame + Vector3.new(0, 3, 0))
    end)
end

-- Raw PLAYER_CLASS_LOADED misses classes that loaded before this script connected; in the
-- game place this handler admits queue-teleported players into the match (whose map
-- teleport closes the join screen), so a miss leaves them on a permanent black screen.
-- Sweep existing classes with a dedupe guard.
local handledJoinData = {} -- [Player] = true

local function handlePlayerJoinDataOnce(player: Player)
    if handledJoinData[player] then
        return
    end
    handledJoinData[player] = true
    handlePlayerJoinData(player)
end

Nodes.PLAYER_CLASS_LOADED:Connect(handlePlayerJoinDataOnce)

for player in PlayerClasses do
    task.spawn(handlePlayerJoinDataOnce, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
    handledJoinData[player] = nil
end)

Nodes.START_GAME:IgnoreClient()
Nodes.START_GAME:Connect(startGame)

Nodes.START_TEST_GAME:IgnoreClient()
Nodes.START_TEST_GAME:Connect(startGame)

Nodes.TELEPORT_TO_GAME:IgnoreClient()
Nodes.TELEPORT_TO_GAME:Connect(teleportToGame)

Nodes.TELEPORT_TO_LOBBY:IgnoreClient()
Nodes.TELEPORT_TO_LOBBY:Connect(teleportToLobby)
