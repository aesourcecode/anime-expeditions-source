local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TeleportUtil = require(ReplicatedStorage.Shared.TeleportUtil)
local Types = require(ReplicatedStorage.Shared.Types)
local chamberMaid = Maid.new()

local AFK_PLACE_ID = 6767 -- whoever did this, screw you
local OFFSET_TIME = math.random(-60 * 3, 60 * 3)
local REJOIN_TIMER = 10 * 60 + OFFSET_TIME

local function isAFKChamberDisabled(playerClass: PlayerClasses.Class): boolean
    local currentGame = playerClass:GetCurrentGame()
    if not currentGame then
        return false
    end

    if currentGame.IsAutoRejoinEnabled and currentGame:IsAutoRejoinEnabled() then
        return true
    end

    local gamePlayer = currentGame.GamePlayers and currentGame.GamePlayers[playerClass.Player]
    if gamePlayer and gamePlayer.IsAutoPlayEnabled and gamePlayer:IsAutoPlayEnabled() then
        return true
    end
    return false
end

local function teleportIntoAFKPlace(player: Player)
    local playerClass = PlayerClasses[player]
    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ShouldReserveServer = true

    teleportOptions:SetTeleportData({
        AFK = true,
        AccumulatedRewards = playerClass:SessionGet({ "AFKChamber", "Rewards" }),
        FromPrivateServer = (game.PrivateServerId ~= "")
    })

    local cleanup = playerClass:PromptScreenTransition()
    local success, result = TeleportUtil:SafeTeleport(game.PlaceId, { player }, teleportOptions)
    if not success then
        cleanup()
    end
end

local function getRewardsInterval(playerClass: PlayerClasses.Class, fastestClearTime: number): number
    local baseRate = Information.AFKChamber.BaseClearRate
    local chamberBoost = playerClass:GetAFKChamberBoost()
    local clearRate = (baseRate - (chamberBoost * 100)) / 100

    -- Cap clear time to minimum amount
    local rewardsInterval = math.max(fastestClearTime, Information.AFKChamber.MinimumClearTime)
    return rewardsInterval * clearRate
end

local function getAFKStageRewards(queueData: Types.QueueData)
    local rewards = TableUtils.Copy(Information.StageDrops:GetDrops(queueData, { HasCompletedMap = true }), true)
    local output = {}

    for rewardIndex, rewardEntry: Types.RewardEntry in rewards do
        if Information.AFKChamber.RewardBlacklist[rewardEntry.Asset] then
            continue
        end
        table.insert(output, rewardEntry)
    end
    return output
end

local function setAFKStage(player: Player, queueData: unknown)
    assert(typeof(queueData) == "table", `Player {player.Name} sent invalid queueData {queueData}`)

    local mapName, actName = queueData.MapName, queueData.ActName
    local difficulty, gamemode = queueData.Difficulty, "Story"
    assert(typeof(mapName) == "string", `Player {player.Name} sent an invalid mapName {mapName}`)
    assert(typeof(actName) == "string", `Player {player.Name} sent an invalid actName {actName}`)
    assert(typeof(difficulty) == "string", `Player {player.Name} sent an invalid difficulty {actName}`)

    local playerClass = PlayerClasses[player]
    if not playerClass:HasMapCompleted(gamemode, mapName, actName, difficulty) then
        playerClass:SendWarning("You must have completed the stage at least once!")
        return
    end

    playerClass:Set({ "AFKChamberData", "QueueData" }, {
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,
        Gamemode = gamemode
    })

    playerClass:SessionSet({ "AFKChamber", "LastRewardTime" }, os.time())
    playerClass:SendSuccess(`Successfully selected AFK Stage!`, 3)
end

local function grantAFKRewards(playerClass: PlayerClasses.Class, rewards)
    local currentRewards = playerClass:SessionGet({ "AFKChamber", "Rewards" }) or {}

    local source: Types.RewardSource = { SourceType = "AFKChamber" }
    local givenRewards = Nodes.GRANT_REWARDS:InvokeSelf(playerClass.Player, rewards, nil, source)

    for _, reward in givenRewards do
        table.insert(currentRewards, reward)
    end

    playerClass:SessionSet({ "AFKChamber", "Rewards" }, Information:MergeRewardEntries(currentRewards, true))
end

local function connectPlayerAFK(player: Player, accumulatedRewards: {}?)
    local playerClass = PlayerClasses[player]
    local maid = Maid.new()
    chamberMaid[player] = maid

    playerClass.Maid:GiveTask(maid)
    playerClass:SessionSet({ "AFKChamber" }, {
        LastRewardTime = os.time(),
        Rewards = accumulatedRewards or {}
    })
    player:SetAttribute("CloseJoinScreen", true)
    Nodes.AFK_CHAMBER_PLAYER_ADDED:FireSelf(player, accumulatedRewards)

    maid:GiveTask(function()
        playerClass:SessionSet({ "AFKChamber" }, nil)
        chamberMaid[player] = nil
        Nodes.AFK_CHAMBER_PLAYER_REMOVED:FireSelf(player)
    end)

    maid:GiveTask(task.spawn(function()
        while true do
            task.wait(1)

            if playerClass:SessionGet({ "PreReleaseChamber" }) then
                continue
            end

            local queueData = playerClass:Get({ "AFKChamberData", "QueueData" })
                or Information.AFKChamber.DefaultQueueData
            local mapDataPath = playerClass:GetMapDataPath(queueData)
            local completionData = playerClass:Get(mapDataPath)
            if not completionData then
                if queueData == Information.AFKChamber.DefaultQueueData then
                    completionData = Information.AFKChamber.DefaultCompletionData
                else
                    warn(`[AFK] No map completion data found for player {playerClass.Name}.`)
                    continue
                end
            end

            local now = os.time()
            local fastestClearTime = completionData.FastestTime
            local rewardsInterval = getRewardsInterval(playerClass, fastestClearTime)
            local lastRewardTime = playerClass:SessionGet({ "AFKChamber", "LastRewardTime" })
            if now < lastRewardTime + rewardsInterval then
                continue
            end

            local rewards = getAFKStageRewards(queueData)
            playerClass:SessionSet({ "AFKChamber", "LastRewardTime" }, now)

            grantAFKRewards(playerClass, rewards)
        end
    end))
    maid:GiveTask(task.delay(REJOIN_TIMER, teleportIntoAFKPlace, player))
end

local function teleportIntoAFK(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if isAFKChamberDisabled(playerClass) then
        playerClass:SendWarning("AFK Chamber is disabled while Auto Play or Auto Rejoin is active.")
        return
    end

    if RunService:IsStudio() then
        connectPlayerAFK(player)
        return
    end

    teleportIntoAFKPlace(player)
end

local function leaveAFK(player: Player)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local hasGameAccess, reason = playerClass:HasGameAccess()
    if hasGameAccess == nil then
        playerClass:SendWarning("Unable to load early access info! Please check again later.")
        return
    elseif not hasGameAccess then
        playerClass:SendWarning(reason or "No Permission!")
        return
    end

    if RunService:IsStudio() then
        local respawnLocation = player.RespawnLocation
        playerClass:TeleportCFrame(respawnLocation.CFrame + Vector3.new(0, 3, 0))
        chamberMaid[player] = nil
        return
    end

    local joinData = player:GetJoinData()
    local teleportData: Types.TeleportData? = joinData and joinData.TeleportData

    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ShouldReserveServer = (teleportData and teleportData.FromPrivateServer)

    local cleanupTransition = playerClass:PromptScreenTransition()
    local success, result = TeleportUtil:SafeTeleport(game.PlaceId, { player }, teleportOptions)
    if not success and cleanupTransition then
        cleanupTransition()
    end
end

local function handlePlayerJoinData(player: Player, playerClass: PlayerClasses.Class)
    local joinData = player:GetJoinData()
    local teleportData: Types.TeleportData? = joinData and joinData.TeleportData
    -- if game.PlaceId ~= AFK_PLACE_ID then return end
    if teleportData and teleportData.AFK then
        connectPlayerAFK(player, teleportData.AccumulatedRewards)
    end
end

-- Raw PLAYER_CLASS_LOADED misses classes that loaded before this script connected; AFK
-- joins rely on this handler to set CloseJoinScreen, so a miss leaves the player on a
-- permanent black screen. Sweep existing classes with a dedupe guard.
local handledJoinData = {} -- [Player] = true

local function handlePlayerJoinDataOnce(player: Player, playerClass: PlayerClasses.Class)
    if handledJoinData[player] then
        return
    end
    handledJoinData[player] = true
    handlePlayerJoinData(player, playerClass)
end

Nodes.PLAYER_CLASS_LOADED:Connect(handlePlayerJoinDataOnce)

for player, playerClass in PlayerClasses do
    task.spawn(handlePlayerJoinDataOnce, player, playerClass)
end

Players.PlayerRemoving:Connect(function(player: Player)
    handledJoinData[player] = nil
end)

-- Client
Nodes.REQUEST_AFK:Connect(teleportIntoAFK)
Nodes.REQUEST_AFK_LEAVE:Connect(leaveAFK)
Nodes.AFK_CHAMBER_SET_STAGE:Connect(setAFKStage)

-- Server
Nodes.AFK_CHAMBER_PLAYER_ADDED:IgnoreClient()
Nodes.AFK_CHAMBER_PLAYER_REMOVED:IgnoreClient()

Nodes.PRE_RELEASE_IS_EARLY_ACCESS:IgnoreClient()
Nodes.PRE_RELEASE_IS_FULL_ACCESS:IgnoreClient()
