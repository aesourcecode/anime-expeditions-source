--[[
    Expedition runs (DEV-9): the host picks one stage per row of the expedition map, then
    plays each picked stage in order. A portal opens next to the host for the first stage,
    and after every stage win another portal opens for the next one. Other players can join
    the portal before the host enters it. Losing a stage ends the run.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local RiftClass = require(ServerScriptService.GameSystems.RiftSystem.RiftClass)
const Runs = require("@game/ReplicatedStorage/Shared/Information/Expeditions/Runs")

local RUN_PATH = { "ExpeditionRun" }
local REWARD_SOURCE = { SourceType = "ExpeditionRun" }
local DEBOUNCE_TIME = 1

local function getRun(playerClass: PlayerClasses.Class): Runs.Run?
    return playerClass:Get(RUN_PATH)
end

local function getActiveRun(playerClass: PlayerClasses.Class): Runs.Run?
    local run = getRun(playerClass)
    if not run or run.Status ~= "Active" then
        return
    end
    return run
end

-- The player's current game if it hasn't ended yet (including its pre-start phase).
local function getUnfinishedGame(player: Player)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame.Result ~= nil then
        return
    end
    return currentGame
end

-- Whether the host is currently inside the unfinished game for their run's current stage.
local function isPlayingStage(host: Player, run: Runs.Run): boolean
    local currentGame = getUnfinishedGame(host)
    if not currentGame then
        return false
    end

    local parameters = currentGame:GetParameters()
    return parameters.ExpeditionHostUserId == host.UserId and parameters.ExpeditionStage == run.Stage
end

local function getRequiredLevel(): number
    return Information.Maps.GamemodeTypes.Expedition.RequiredLevel or 0
end

local function getPortalCFrame(player: Player): CFrame?
    local character = player.Character
    if not character or not character.PrimaryPart then
        return
    end
    return character:GetPivot() * Runs.PortalOffset
end

local function forEachPlayerClass(players: { Player }, callback: (Player, PlayerClasses.Class) -> ())
    for _, player in players do
        local playerClass = PlayerClasses[player]
        if playerClass then
            callback(player, playerClass)
        end
    end
end

-- Whether a player can be taken into the host's next stage.
local function canJoinStage(player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass or getUnfinishedGame(player) then
        return false
    end
    return playerClass:GetPlayerLevel() >= getRequiredLevel()
end

local function buildStageQueueData(host: Player, run: Runs.Run, stageIndex: number): Types.QueueData?
    local node = Runs:GetStageNode(run, stageIndex)
    if not node then
        return
    end

    local queueData
    if node.Stage.Gamemode == "Portal" then
        local portalData = Nodes.PORTAL_CREATE:InvokeSelf(node.Stage.PortalAsset)
        queueData = portalData and Information.Portals:GetQueueData(nil, portalData, host.UserId)
    else
        queueData = table.clone(node.Stage)
    end
    if not queueData then
        return
    end

    queueData.ExpeditionStage = stageIndex
    queueData.ExpeditionHostUserId = host.UserId
    queueData.HostUserId = host.UserId
    return queueData
end

local function startStage(host: Player, rift: RiftClass.Class)
    local playerClass = PlayerClasses[host]
    if not playerClass or getUnfinishedGame(host) then
        return
    end
    if not playerClass:Debounce("ExpeditionRunStartStage", DEBOUNCE_TIME) then
        return
    end

    local run = getActiveRun(playerClass)
    if not run then
        rift:Destroy()
        return
    end

    local queueData = buildStageQueueData(host, run, run.Stage)
    if not queueData then
        playerClass:SendWarning("This expedition stage is unavailable!")
        return
    end

    local players = { host }
    for _, player in rift:GetPlayers() do
        if player ~= host and canJoinStage(player) then
            table.insert(players, player)
        end
    end

    -- Leaving a started stage counts as losing it (see openStagePortal).
    playerClass:Set({ "ExpeditionRun", "StageStarted" }, true)

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(host)
    rift:Destroy()
    Nodes.START_GAME:FireSelf({
        Players = players,
        Leader = host,
        QueueData = queueData,
        SessionStats = currentGame and currentGame:GetSessionStats(),
        Teleport = not playerClass:IsInGamePlace(),
        FromRiftPortal = queueData.Gamemode == "Rift"
    })
end

local function joinStage(host: Player, rift: RiftClass.Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("ExpeditionRunJoinStage", DEBOUNCE_TIME) then
        return
    end

    if not canJoinStage(player) then
        playerClass:SendWarning(`You must be level {getRequiredLevel()}+ to join an expedition!`)
        return
    end
    if not rift:AddPlayer(player) then
        return
    end

    playerClass:SendSuccess(`Joined {host.DisplayName}'s expedition. It starts when they enter the portal.`)
    local hostClass = PlayerClasses[host]
    if hostClass then
        hostClass:SendSuccess(`{player.DisplayName} joined your expedition.`)
    end
end

local function failRun(players: { Player }, hostClass: PlayerClasses.Class, message: string)
    hostClass:Set(RUN_PATH, nil)
    forEachPlayerClass(players, function(_, playerClass)
        playerClass:SendWarning(message)
    end)
end

local function openStagePortal(host: Player, playerClass: PlayerClasses.Class): boolean?
    local run = getActiveRun(playerClass)
    local node = run and Runs:GetStageNode(run)
    if not node then
        return
    end
    if run.StageStarted then
        if not isPlayingStage(host, run) then
            failRun(
                { host },
                playerClass,
                "You left an expedition stage before finishing it. The expedition has ended."
            )
        end
        return
    end
    if RiftClass.HasOpenPocketRift(host) then
        return true
    end

    local spawnCFrame = getPortalCFrame(host)
    if not spawnCFrame then
        return
    end

    local stageInfo = Runs:GetStageInfo(node.Node) or {}
    RiftClass.new({
        RiftName = Runs.PortalAsset,
        ObjectText = `Expedition Stage {run.Stage}/{#run.Path}: {stageInfo.Name or node.Node}`,
        QueueData = {},
        SpawnCFrame = spawnCFrame,
        AppearOnSpawn = true,
        -- The host starts the stage by entering; the group holds the players who joined
        -- them.
        MaxPlayers = math.max(Runs.MaxPlayers - 1, 0),
        Owner = host,
        OnEnter = function(rift: RiftClass.Class, enteringPlayer: Player)
            if enteringPlayer == host then
                startStage(host, rift)
            else
                joinStage(host, rift, enteringPlayer)
            end
        end
    })
    return true
end

-- The host's active run that this stage game belongs to.
local function getStageRun(gameClass): (Player?, PlayerClasses.Class?, Runs.Run?)
    local parameters = gameClass:GetParameters()
    local stageIndex = parameters.ExpeditionStage
    local host = parameters.ExpeditionHostUserId and Players:GetPlayerByUserId(parameters.ExpeditionHostUserId)
    local hostClass = host and PlayerClasses[host]
    local run = hostClass and getActiveRun(hostClass)
    if not run or run.Stage ~= stageIndex then
        return
    end

    local node = Runs:GetStageNode(run, stageIndex)
    if not node or not Runs:IsStageGame(node, parameters) then
        return
    end
    return host, hostClass, run
end

local function completeRun(gameClass, hostClass: PlayerClasses.Class)
    hostClass:Set(RUN_PATH, nil)
    forEachPlayerClass(gameClass:GetPlayers(), function(_, playerClass)
        playerClass:AddRewardEntries(Runs.CompletionRewards, true, true, nil, REWARD_SOURCE)
        playerClass:SendSuccess("Expedition complete!")
    end)
end

local function advanceRun(gameClass, host: Player, hostClass: PlayerClasses.Class, run: Runs.Run)
    local clearedStage = run.Stage
    hostClass:Set({ "ExpeditionRun", "StageStarted" }, nil)
    hostClass:Set({ "ExpeditionRun", "Stage" }, clearedStage + 1)
    forEachPlayerClass(gameClass:GetPlayers(), function(_, playerClass)
        playerClass:SendSuccess(`Stage {clearedStage} cleared! The next expedition portal is open.`)
    end)
    openStagePortal(host, hostClass)
end

local function onStageEnded(gameClass, isVictory: boolean)
    local host, hostClass, run = getStageRun(gameClass)
    if not host or not hostClass or not run then
        return
    end

    if not isVictory then
        failRun(gameClass:GetPlayers(), hostClass, "Stage lost! The expedition has ended.")
    elseif run.Stage >= #run.Path then
        completeRun(gameClass, hostClass)
    else
        advanceRun(gameClass, host, hostClass, run)
    end
end

local function bindGame(gameClass)
    if not gameClass:GetParameters().ExpeditionStage then
        return
    end

    gameClass.Maid:GiveTask(gameClass.GameEnded:Connect(function(isVictory: boolean)
        onStageEnded(gameClass, isVictory)
    end))
end

-- // Requests
local function getRequestingClass(player: Player, debounceKey: string): PlayerClasses.Class?
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:Debounce(debounceKey, DEBOUNCE_TIME) then
        return
    end
    return playerClass
end

local function createRun(player: Player)
    local playerClass = getRequestingClass(player, "ExpeditionRunCreate")
    if not playerClass or getUnfinishedGame(player) or getRun(playerClass) then
        return
    end

    local requiredLevel = getRequiredLevel()
    if playerClass:GetPlayerLevel() < requiredLevel then
        playerClass:SendWarning(`You must be level {requiredLevel}+ to start an expedition!`)
        return
    end

    playerClass:Set(RUN_PATH, {
        Map = Runs:GenerateMap(),
        Status = "Selecting",
        CreatedAt = os.time()
    })
end

local function confirmPath(player: Player, path: unknown)
    local playerClass = getRequestingClass(player, "ExpeditionRunConfirm")
    if not playerClass or getUnfinishedGame(player) then
        return
    end
    local run = getRun(playerClass)
    if not run or run.Status ~= "Selecting" then
        return
    end
    if typeof(path) ~= "table" then
        return
    end

    local cleanPath = {}
    for row = 1, #run.Map.Rows do
        local column = (path :: { any })[row]
        if typeof(column) ~= "number" then
            return
        end
        cleanPath[row] = column
    end
    if not Runs:IsValidPath(run.Map, cleanPath) then
        playerClass:SendWarning("Pick one connected stage in every row!")
        return
    end

    playerClass:SetValues(RUN_PATH, {
        Path = cleanPath,
        Stage = 1,
        Status = "Active"
    })
    if openStagePortal(player, playerClass) then
        playerClass:SendSuccess("Your expedition portal has opened!")
    end
end

local function requestPortal(player: Player)
    local playerClass = getRequestingClass(player, "ExpeditionRunPortal")
    if not playerClass or getUnfinishedGame(player) then
        return
    end
    openStagePortal(player, playerClass)
end

local function abandonRun(player: Player)
    local playerClass = getRequestingClass(player, "ExpeditionRunAbandon")
    if not playerClass or getUnfinishedGame(player) or not getRun(playerClass) then
        return
    end

    playerClass:Set(RUN_PATH, nil)
    playerClass:SendWarning("Expedition abandoned.")
end

-- Server
Nodes.GAME_STARTED:Connect(bindGame)

-- Client
Nodes.EXPEDITION_RUN_CREATE:Connect(createRun)
Nodes.EXPEDITION_RUN_CONFIRM_PATH:Connect(confirmPath)
Nodes.EXPEDITION_RUN_OPEN_PORTAL:Connect(requestPortal)
Nodes.EXPEDITION_RUN_ABANDON:Connect(abandonRun)
