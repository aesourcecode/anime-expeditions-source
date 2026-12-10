local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EventClass = require("../EventClass")

local BingoEvent = {}
BingoEvent.__index = BingoEvent

local LogPrefix = "[BingoEvent][Server]"

type BingoEvent = typeof(setmetatable({} :: {}, BingoEvent))
export type Class = BingoEvent & EventClass.Class

function BingoEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BingoEvent) :: Class
    setmetatable(BingoEvent, EventClass)
    return self
end

function BingoEvent.OnStart(self: Class)
    EventClass.OnStart(self)

    for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
        self:ConnectGame(activeGame)
    end
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:ConnectGame(newGame)
    end))

    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, _playerClass)
        self:EnsureBoardInitialized(player)
    end))
end

function BingoEvent.OnEnd(self: Class)
    EventClass.OnEnd(self)
end

function BingoEvent.GetDefaultEventData(_self: Class): {}
    return {
        BoardId = 1,
        FilledSpots = {},
        ClaimedRows = {},
        ClaimedColumns = {},
        BoardsCompleted = 0
    }
end

function BingoEvent.EnsureBoardInitialized(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn(LogPrefix, `EnsureBoardInitialized failed, no player class for {player.Name}`)
        return
    end

    local dataKey = self.EventInfo.DataKey
    local eventData = playerClass:Get({ "EventData", dataKey }) or {}

    local reconciledData = TableUtils.Reconcile(eventData, self:GetDefaultEventData())
    playerClass:Set({ "EventData", dataKey }, reconciledData)

    local filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}
    local batchRewards: { Types.RewardEntry } = {}
    self:TryClaimLineRewards(playerClass, filledSpots, batchRewards)
    self:TryCompleteBoard(playerClass, filledSpots, batchRewards)
    self:DisplayBatchRewards(playerClass, batchRewards)
end

function BingoEvent.IsValidStampSpend(self: Class, stampAmount: number): boolean
    return self.EventInfo:IsValidStampSpend(stampAmount)
end

function BingoEvent.GetUnfilledSpotKeys(self: Class, filledSpots: { [string]: true }): { string }
    local unfilledSpotKeys = {}
    local boardSize = self.EventInfo.BoardSize
    local spotCount = boardSize * boardSize

    for spotIndex = 1, spotCount do
        if not self.EventInfo:IsSpotFilled(filledSpots, spotIndex) then
            table.insert(unfilledSpotKeys, tostring(spotIndex))
        end
    end

    return unfilledSpotKeys
end

function BingoEvent.GrantRewardEntries(
    self: Class,
    playerClass: PlayerClasses.Class,
    entries: { Types.RewardEntry },
    source: Types.RewardSource?,
    batchRewards: { Types.RewardEntry }?
)
    if batchRewards then
        local _, _, rewardEntries = playerClass:TryRewardEntries(entries, nil, nil, false, source)
        TableUtils.MutExtend(batchRewards, rewardEntries)
    else
        playerClass:TryRewardEntries(entries, nil, nil, true, source)
    end
end

function BingoEvent.DisplayBatchRewards(
    self: Class,
    playerClass: PlayerClasses.Class,
    batchRewards: { Types.RewardEntry }
)
    if #batchRewards == 0 then
        return
    end

    local mergedRewards = Information:MergeRewardEntries(batchRewards)
    playerClass:PromptObtainedRewardSlots(mergedRewards)
end

function BingoEvent.TryClaimLineRewards(
    self: Class,
    playerClass: PlayerClasses.Class,
    filledSpots: { [string | number]: true },
    batchRewards: { Types.RewardEntry }?
)
    local dataKey = self.EventInfo.DataKey
    local claimedRows = playerClass:Get({ "EventData", dataKey, "ClaimedRows" }) or {}
    local claimedColumns = playerClass:Get({ "EventData", dataKey, "ClaimedColumns" }) or {}
    local rewardSource = self:GetRewardSource()
    local boardSize = self.EventInfo.BoardSize

    for rowIndex = 1, boardSize do
        local rowKey = tostring(rowIndex)
        if self.EventInfo:IsLineClaimed(claimedRows, rowIndex) then
            continue
        end
        if not self.EventInfo:IsRowComplete(filledSpots, rowIndex) then
            continue
        end

        playerClass:ReconcileSet({ "EventData", dataKey, "ClaimedRows", rowKey }, true)
        self:GrantRewardEntries(playerClass, self.EventInfo.BingoLineRewards, rewardSource, batchRewards)
    end

    for columnIndex = 1, boardSize do
        local columnKey = tostring(columnIndex)
        if self.EventInfo:IsLineClaimed(claimedColumns, columnIndex) then
            continue
        end
        if not self.EventInfo:IsColumnComplete(filledSpots, columnIndex) then
            continue
        end

        playerClass:ReconcileSet({ "EventData", dataKey, "ClaimedColumns", columnKey }, true)
        self:GrantRewardEntries(playerClass, self.EventInfo.BingoLineRewards, rewardSource, batchRewards)
    end
end

function BingoEvent.GetBoardCompletionRewardSource(self: Class)
    return { SourceType = Enum.AnalyticsEconomyTransactionType.Gameplay, SourceSku = self.EventName }
end

function BingoEvent.CompleteBoard(self: Class, playerClass: PlayerClasses.Class, batchRewards: { Types.RewardEntry }?)
    local dataKey = self.EventInfo.DataKey
    local eventData = playerClass:Get({ "EventData", dataKey }) or {}
    local boardId = eventData.BoardId or 1
    local boardsCompleted = eventData.BoardsCompleted or 0

    self:GrantRewardEntries(
        playerClass,
        self.EventInfo.BoardCompletionRewards,
        self:GetBoardCompletionRewardSource(),
        batchRewards
    )

    playerClass:IncrementQuestObjective("CompleteBingoBoard", 1)
    playerClass:Set({ "EventData", dataKey }, {
        BoardId = boardId + 1,
        BoardsCompleted = boardsCompleted + 1,
        FilledSpots = {},
        ClaimedRows = {},
        ClaimedColumns = {}
    })
end

function BingoEvent.TryCompleteBoard(
    self: Class,
    playerClass: PlayerClasses.Class,
    filledSpots: { [string | number]: true }?,
    batchRewards: { Types.RewardEntry }?
)
    if not self.EventInfo:IsBoardFull(filledSpots) then
        return
    end

    self:CompleteBoard(playerClass, batchRewards)
end

function BingoEvent.FillSpot(self: Class, player: Player, spotKey: string, batchRewards: { Types.RewardEntry }?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn(LogPrefix, `FillSpot failed, no player class for {player.Name}`)
        return
    end

    local dataKey = self.EventInfo.DataKey
    local filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}
    if filledSpots[spotKey] then
        warn(LogPrefix, `FillSpot aborted, spot {spotKey} already filled for {player.Name}`)
        return
    end

    playerClass:ReconcileSet({ "EventData", dataKey, "FilledSpots", spotKey }, true)
    filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}

    self:TryClaimLineRewards(playerClass, filledSpots, batchRewards)

    local spotRewards = self.EventInfo.BingoSpotRewards
    self:GrantRewardEntries(playerClass, spotRewards, self:GetRewardSource(), batchRewards)

    self:TryCompleteBoard(playerClass, filledSpots, batchRewards)
end

function BingoEvent.SpendStamps(self: Class, player: Player, stampAmount: number): string?
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn(LogPrefix, `SpendStamps failed, no player class for {player.Name}`)
        return "No player class"
    end

    if typeof(stampAmount) ~= "number" or stampAmount ~= math.floor(stampAmount) or stampAmount < 1 then
        warn(LogPrefix, `invalid stamp spend amount from {player.Name}: {stampAmount}`)
        return "Invalid stamp amount"
    end

    self:EnsureBoardInitialized(player)

    local dataKey = self.EventInfo.DataKey
    local filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}
    local unfilledSpotKeys = self:GetUnfilledSpotKeys(filledSpots)
    if #unfilledSpotKeys == 0 then
        playerClass:SendWarning("Your bingo board is already full!")
        warn(LogPrefix, `SpendStamps aborted, board full for {player.Name}`)
        return "Board is already full"
    end

    local stampAsset = self.EventInfo.StampAsset
    local stampsToSpend = math.min(stampAmount, #unfilledSpotKeys)
    if not playerClass:TryRemoveItem(stampAsset, stampsToSpend, self:GetRewardSource()) then
        playerClass:SendWarning("You do not have enough Stamps!")
        warn(LogPrefix, `SpendStamps aborted, not enough stamps for {player.Name} need={stampsToSpend}`)
        return "Not enough Stamps"
    end

    local batchRewards: { Types.RewardEntry } = {}

    for _ = 1, stampsToSpend do
        filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}
        unfilledSpotKeys = self:GetUnfilledSpotKeys(filledSpots)
        if #unfilledSpotKeys == 0 then
            break
        end

        local spotKey = unfilledSpotKeys[math.random(1, #unfilledSpotKeys)]
        self:FillSpot(player, spotKey, batchRewards)
    end

    filledSpots = playerClass:Get({ "EventData", dataKey, "FilledSpots" }) or {}
    self:TryClaimLineRewards(playerClass, filledSpots, batchRewards)
    self:TryCompleteBoard(playerClass, filledSpots, batchRewards)
    -- self:DisplayBatchRewards(playerClass, batchRewards)

    return nil
end

function BingoEvent.RollStamp(self: Class, player: Player): boolean
    local dataKey = self.EventInfo.DataKey
    local stampPity = self.EventInfo.StampPity
    local stampChance = self.EventInfo.StampEnemyChance / 100
    local random = Random.new()

    local playerClass = PlayerClasses[player]
    local pityProgress = playerClass:Get({ "EventData", dataKey, "StampPity" }) or 0
    local result = random:NextNumber() <= stampChance or pityProgress >= stampPity
    local newPity = if result then 0 else pityProgress + 1

    playerClass:ReconcileSet({ "EventData", dataKey, "StampPity" }, newPity)

    return result
end

function BingoEvent.ConnectGame(self: Class, gameClass: GameClass.Class)
    local gameParams = gameClass:GetParameters()
    local availableGamemodes = self.EventInfo.AvailableGamemodes
    local stampAsset = self.EventInfo.StampAsset

    local isSummerGamemode = gameParams.Gamemode == "Event" and gameParams.EventId == "Summer2026Event"
    if not isSummerGamemode and not table.find(availableGamemodes, gameParams.Gamemode) then
        return
    end

    -- On enemy spawn, roll stamp chance
    gameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        local hostPlayer = gameClass:GetAnyHost()
        local hasStamp = self:RollStamp(hostPlayer)
        if not hasStamp then
            return
        end

        -- Display stamp asset above enemy hp bar
        ReplicaUtils:ReconcileSet(enemy.Replica, { "DisplayedAssets", stampAsset }, true)

        -- On death, reward stamp to all assisted players
        enemy.Died:Once(function(_, _, assistedPlayers: { [Player]: true })
            for player in assistedPlayers do
                local playerClass = PlayerClasses[player]
                if not playerClass then
                    continue
                end

                playerClass:AddReward(stampAsset)
            end
        end)
    end)
end

function BingoEvent.Request_SpendStamps(
    self: Class,
    player: Player,
    stampAmount: number,
    playerLimitConfirmed: boolean?
)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn(LogPrefix, `Request_SpendStamps failed, no player class for {player.Name}`)
        return
    end

    if not playerClass:Debounce("BingoSpendStamps", 0.25) then
        playerClass:SendWarning("Please wait before doing that again!")
        warn(LogPrefix, `Request_SpendStamps aborted, debounce for {player.Name}`)
        return
    end

    -- Check if player has space for auto-claimed rewards; if player didn't agree to
    -- ignore limit, return
    if not playerLimitConfirmed then
        for _, rewards in { self.EventInfo.BingoSpotRewards, self.EventInfo.BingoLineRewards } do
            if not playerClass:CanReceiveRewards(rewards) then
                return
            end
        end
    end

    self:SpendStamps(player, stampAmount)
end

return BingoEvent
