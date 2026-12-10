local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local LootPlan = require(ReplicatedStorage.Shared.LootPlan)

local AbilityInputClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local GameUpgrades = require(ReplicatedStorage.Shared.Information.Expeditions.GameUpgrades)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local MASTRR = require(ReplicatedStorage.Shared.Information.Events.MASTRR)
local StatAnvils = require(ReplicatedStorage.Shared.Information.Expeditions.StatAnvils)
local TrunksEVOItem = require(ReplicatedStorage.Assets.Items.TrunksEVOItem)

local CardSelectorClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.CardSelectorClass)
local EncounterResults = require(script.ExpeditionEncounterResults)
local ExpeditionEnemy = require(script.ExpeditionEnemy)
local ExpeditionPlayer = require(script.ExpeditionPlayer)
local GameUpgradeSystem = require(script.GameUpgradeSystem)
local InfiniteGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)
local MapClass = require(script.MapClass)

local Systems = script.Systems
local Checkpoints = script.Checkpoints

local random = Random.new()

local Expedition = {}
Expedition.__index = Expedition

local TrunksNodeGeneration = {
    Width = 6,
    Height = 1,
    Paths = 1,
    StartingPoints = 1,
    FinalNodeType = "Elite",
    ForcedNodes = {
        { X = 1, Node = "Checkpoint" },
        { X = 2, Node = "Elite" },
        { X = 3, Node = "Elite" },
        { X = 4, Node = "Elite" },
        { X = 5, Node = "Elite" }
    }
}

type NodeState = "ActiveNode" | "AwaitingSelection"

type Expedition = typeof(setmetatable(
    {} :: {
        GameUpgrades: GameUpgradeSystem.Class,
        GamePlayers: { [Player]: ExpeditionPlayer.Class },
        MapClass: MapClass.Class,
        NodeState: NodeState
    },
    Expedition
))
export type Class = InfiniteGamemode.Class & Expedition

function Expedition.new(params: GameClass.Parameters): Class
    -- If MASTRR enabled, ensure params are applied
    local isMASTRR = params.Event == "MASTRR"
    if isMASTRR then
        params = TableUtils.Merge(params, MASTRR.QueueData)
    end

    -- If TrunksEVO enabled, ensure params are applied
    local isTrunksEVO = params.Event == "TrunksEVO"
    if isTrunksEVO then
        params = TableUtils.Merge(params, TrunksEVOItem.QueueData)
    end

    local self = setmetatable(
        InfiniteGamemode.new(
            TableUtils.Merge(params, {
                Difficulty = params.DifficultyLevel,
                Settings = {
                    IntermissionTime = 0,
                    StartingYen = 3500,
                    WaveSkipVoteDisabled = true,
                    IntermissionVisualDisabled = true,
                    EndGameOnWaveCompleted = false,
                    DontSaveCompletionForPlayer = true
                    -- WaveSkipAfterDuration = 6, WaveSkipKillPercentage = 0.65,
                    -- EnemyIterationDelay = 1, WaveSkipEnabled = false,
                }
            }),
            MapClass
        ) :: any,
        Expedition
    ) :: Class
    setmetatable(Expedition, InfiniteGamemode)

    self:ProvideGameAssets("Expeditions")

    self.GameUpgrades = GameUpgradeSystem.new(self)

    self.NodeCompleted = Signal.new()
    self.NodeArrived = Signal.new()
    self.NodeStarted = Signal.new()
    self.NodeQueueSet = Signal.new()
    self.CardsCompleted = Signal.new()
    self.PayloadStopped = Signal.new()

    self.Maid:GiveTask(self.NodeCompleted)
    self.Maid:GiveTask(self.NodeArrived)
    self.Maid:GiveTask(self.NodeStarted)
    self.Maid:GiveTask(self.NodeQueueSet)
    self.Maid:GiveTask(self.CardsCompleted)
    self.Maid:GiveTask(self.PayloadStopped)

    self.NodeStarted:Connect(function(nodeType: string)
        print("NODE STARTED:", nodeType)
    end)

    self.GameStarted:Connect(function()
        if isTrunksEVO then
            local requiredAssets = self:GetParameters().RequiredAssets
            local source = self:GetRewardSource()

            if requiredAssets then
                for _, player in self:GetPlayers() do
                    local playerClass = PlayerClasses[player]
                    if playerClass then
                        playerClass:TryRemoveRequirements(requiredAssets, nil, source)
                    end
                end
            end
        end

        self:StartNode("Checkpoint")
        self:FireNodeHook("ChangeSpawningPaths")
        self.NodeHandlers["Checkpoint"]:LoadNode()
        self:SetPaused(true)
        self:PromptNodeTutorial("Checkpoint")
        self.NodeHandlers["Checkpoint"]:WaitForNodeCompleted()
    end)

    self.GameCreated:Connect(function()
        self.ActiveNodeHandler = nil
        self.PendingAnvilPurchase = false
        self.AnvilPurchaseCount = 0
        self.BasePayloadSpeed = 0
        self.LastPayloadSpeed = 0
        self.PayloadSpeedModifiers = {}
        self.StatAnvilPurchases = {}
        self.StatAnvilRainbowRollPending = {}
        self.Replica:Set({ "StatAnvilCards" }, {})
        self.HelperUnitWeights = nil
        self.CardWeightBoosts = nil
        self.ItemCostIncrease = nil
        self.HireCostIncrease = nil
        self.PendingEncounterResults = nil
        self:SetPayloadSpeed(0, true)
        self:SetSpawningPaused(true)
        self:SetPaused(true)
        self.GameUpgrades:Reset()

        for _, handler in self.NodeHandlers do
            if next(handler) and handler.Reset then
                handler:Reset()
            end
        end

        self:ResetPayload()

        self:SetBaseHealth(self:GetDefaultBaseHealth())
        self:SetBaseMaxHealth(self:GetDefaultBaseHealth())

        local hostGamePlayer = self:WaitForQueueHostGamePlayer(20)
        local payloadId, payloadData, payloadSkinName

        if hostGamePlayer then
            payloadId, payloadData = hostGamePlayer.PlayerClass:GetEquippedPayload()
            payloadSkinName = payloadData and payloadData.Asset
        end
        self:SetPayload(payloadSkinName)

        self.MapClass:SendPlayers(true)

        local grid
        if isTrunksEVO then
            grid = self:BuildGrid(TrunksNodeGeneration)
        else
            grid = self:BuildGrid({
                ForcedNodes = {
                    { X = 1, Node = "Checkpoint" },
                    { X = math.random(4, 6), Node = "Checkpoint" }
                }
            })
        end
        self:SetTotalNodes(0)
        self:SetNodeHistory()
        self:SetCurrentNode(grid.Nodes[1])
        self:ClearNodeQueue()
        self:SetStatus("Checkpoint")
        self.NodeState = "AwaitingSelection"

        -- self:StartNode("Checkpoint") self:FireNodeHook("ChangeSpawningPaths")
        -- self.NodeHandlers["Checkpoint"]:LoadNode()
        -- self:PromptNodeTutorial("Checkpoint")

        self.MapClass:SetPayloadWallsCollide(false)

        self.CardSelector = CardSelectorClass.new({
            SelectionAmount = 1,
            VoteTime = 25,
            VotePercentage = 0.60
        })
        self.PlayerGroup:AddReplica(self.CardSelector.Replica)
        self.GameMaid:GiveTask(self.CardSelector)

        self.Systems = {}
        for _, module in Systems:GetChildren() do
            local systemName = module.Name
            self.Systems[systemName] = require(module).new(self)
            self.Systems[systemName]:Initialize()
            self.GameMaid:GiveTask(function()
                if self.Systems[systemName] and next(self.Systems[systemName]) then
                    self.Systems[systemName]:Destroy()
                    self.Systems[systemName] = nil
                end
                self.Systems[systemName] = nil
            end)
        end

        local parameters = self:GetParameters()

        if isMASTRR then
            self.TimeManager:Delay(1.5, function()
                self:SendGameWarning({
                    Text = "This gamemode is EXTREMELY challenging!",
                    Duration = 5,
                    UseOsTime = true
                })
            end)
        end
    end)

    self.GameEnded:Connect(function(isVictory: boolean, endInfo: {})
        self:SetPayloadSpeed(0, true)
        self:SendNodeCompleted()
    end)

    -- self.PlayerGroup.PlayerRemoving:Connect(function(player) self:ForceExtract(player)
    -- end)

    self.NodeCompleted:Connect(function(noTeleport: boolean?)
        self:OnNodeCompleted(noTeleport)
    end)

    self.MapClass.LevelReached:Connect(function(newLevel: number)
        for player, gamePlayer in self.GamePlayers do
            gamePlayer.PlayerClass:IncrementQuestObjective("PayloadLevel", 1, {
                GameID = self.AttemptID,
                Level = newLevel
            })
        end

        self:PromptLevelUpgradeCard(newLevel)
    end)

    self.PickupCollected:Connect(function(pickupData, player)
        if pickupData.Exp then
            self.MapClass:AddAccumulatedExp(pickupData.Exp)
            self.MapClass:CollectExp()
        end
    end)

    self:UpdateMapData()

    self.NodeHandlers = {}
    for _, module in Checkpoints:GetChildren() do
        if module.Name == "BaseNode" then
            continue
        end
        local handler = require(module :: ModuleScript)
        self.NodeHandlers[module.Name] = handler.new(self)
    end

    self.Maid:GiveTask(function()
        for _, handler in self.NodeHandlers do
            handler:Destroy()
        end
        table.clear(self.NodeHandlers)
    end)

    self.Maid:GiveTask(self.TimeManager.Changed:Connect(function()
        if self.LastPayloadSpeed then
            self.MapClass:SetPayloadSpeed(self.LastPayloadSpeed * self.TimeManager.Speed)
        end
    end))

    return self
end

function Expedition.IsMASTRR(self: Class)
    local parameters = self:GetParameters()
    return parameters.Event == "MASTRR"
end

function Expedition.IsTrunksEVO(self: Class)
    local parameters = self:GetParameters()
    return parameters.Event == "TrunksEVO"
end

function Expedition.VerifyUnitEquipped(self: Class, player: Player): boolean
    local status = self:GetStatus()
    if self:IsWaveNode(status) then
        return true
    end

    local gamePlayerClass: ExpeditionPlayer.Class = self:GetGamePlayer(player)
    local slots = gamePlayerClass.HotbarClass:GetSlots()
    if not next(slots) then
        return false, "You must have units equipped before starting a game!"
    end

    local isMASTRR = self:IsMASTRR()
    if isMASTRR then
        for slotIndex, slotData in slots do
            local unitName = slotData.Asset or gamePlayerClass.PlayerClass:GetUnitName(slotData.ID)
            if unitName and table.find(ExpeditionsInfo.MASTRR_BannedUnits, unitName) then
                return false,
                    `You can't bring {gamePlayerClass.PlayerClass:GetUnitDisplayName(slotData.ID)} into M.A.S.T.R.R. mode!`
            end
            if UnitUtils:IsUnitNameFarm(unitName) then
                return false, `You can't bring Farm units into M.A.S.T.R.R. mode!`
            end
        end
    end

    if self:IsTrunksEVO() then
        local parameters = self:GetParameters()
        local requiredAssets = parameters.RequiredAssets
        if requiredAssets and not gamePlayerClass.PlayerClass:HasRecipe(requiredAssets) then
            return false, "You don't have the required item to enter The Drink's Challenge"
        end
    end

    return true
end

function Expedition.CanPlayerFish(self: Class, player: Player): (boolean, string?)
    return false, "Fishing is disabled during Expeditions!"
end

-- Verifies all players don't have banned units in MASTRR In case majority wins while 1
-- has them equipped.
function Expedition.VerifyAllPlayersCanStart(self: Class)
    local status = self:GetStatus()
    if self:IsWaveNode(status) then
        return true
    end

    local isMASTRR = self:IsMASTRR()
    if isMASTRR then
        for player in self.GamePlayers or {} do
            local isAllowed, message = self:VerifyUnitEquipped(player)
            if not isAllowed then
                local playerClass = PlayerClasses[player]
                if playerClass:Debounce("MASTRRBannedUnitWarning", 5) then
                    playerClass:SendWarning(message, 5)
                    Nodes.TOGGLE_MENU:FireClient(player, "UnitInventory", true)
                end
                return false
            end
        end
    end
    return true
end

function Expedition.GetExpeditionUpgradeModifier(self: Class, playerClass: PlayerClasses.Class, ...): any
    if self.GameModifiers:Get("NoResearchTree") then
        return
    end
    return playerClass and playerClass:GetExpeditionUpgradeModifier(...)
end

function Expedition.SetResistances(self: Class, resistances: { [string]: number }?)
    GameClass.SetResistances(self, resistances)

    -- Keep combat values unchanged; the HUD receives the host's research-adjusted
    -- preview.
    local playerClass = self:GetHostPlayerClass()
    local elementReduction = (self:GetExpeditionUpgradeModifier(playerClass, { "GeneralElementResistance" }) or 0) / 100
    local archetypeReduction = (self:GetExpeditionUpgradeModifier(playerClass, { "GeneralArchetypeResistance" }) or 0)
        / 100
    local displayedResistances = {}

    for resistanceType, value in resistances or {} do
        local reduction = if Information.Archetypes.ArchetypeData[resistanceType]
            then archetypeReduction
            else elementReduction
        displayedResistances[resistanceType] = value * (1 - reduction)
    end
    self.Replica:Set({ "DisplayGameResistances" }, displayedResistances)
end

function Expedition.GetGrid(self: Class): ExpeditionsInfo.Grid
    return self.Replica.Data.Grid
end

function Expedition.GetGridNodes(self: Class): ExpeditionsInfo.Nodes
    return self.Replica.Data.GridNodes
end

function Expedition.BuildGrid(self: Class, gridParameters: ExpeditionsInfo.GridParameters?)
    local result = ExpeditionsInfo:GenerateGrid(gridParameters, self:GetParameters())

    self.Replica:SetValues({}, {
        Grid = result.Grid,
        GridNodes = result.Nodes
    })

    return result
end

-- Extend UpdateScaling to use DifficultyLevel & EventId
function Expedition.UpdateScaling(self: Class)
    local parameters = self:GetParameters()
    return GameClass.UpdateScaling(
        self,
        TableUtils.Merge(parameters, {
            EventId = parameters.Event,
            Difficulty = parameters.DifficultyLevel
        })
    )
end

-- function Expedition.ForceExtract(self: Class, player: Player) if player ~=
-- self:GetAnyHost() then return end if not self:IsActive() then return end if
-- #self.PlayerGroup:GetPlayers() > 1 then return end

--  --local nodeHistory = self:GetNodeHistory() --local currentCheckpointCount =
--  ExpeditionsInfo:GetPassedNodeCount(nodeHistory, "Checkpoint") --if
--  currentCheckpointCount <= 1 then return end

--  self.ForceExtract = true self:End(true) end

function Expedition.Extract(self: Class, player: Player)
    -- self:SendNodeCompleted()
    self:End(true)
end

function Expedition.GetTotalNodes(self: Class): number
    return self.Replica.Data.TotalNodes or 0
end

function Expedition.SetTotalNodes(self: Class, count: number)
    self.Replica:Set({ "TotalNodes" }, count)
end

function Expedition.IncrementTotalNodes(self: Class)
    self:SetTotalNodes(self:GetTotalNodes() + 1)
end

function Expedition.GetCurrentNode(
    self: { read Replica: { read Data: { read CurrentNode: ExpeditionsInfo.Node? } } }
): ExpeditionsInfo.Node?
    return self.Replica.Data.CurrentNode
end

function Expedition.SetCurrentNode(self: Class, node: ExpeditionsInfo.Node?)
    self.Replica:Set({ "CurrentNode" }, node)
end

function Expedition.GetNodeQueue(self: { read Replica: { read Data: { read NodeQueue: { number }? } } }): { number }
    return self.Replica.Data.NodeQueue or {}
end

function Expedition.SetNodeQueue(self: Class, queue: { number })
    self.Replica:Set({ "NodeQueue" }, queue or {})
    self.NodeQueueSet:Fire(queue)
end

function Expedition.ClearNodeQueue(self: Class)
    local currentNode = self:GetCurrentNode()
    local grid = self:GetGrid()
    local nodes = self:GetGridNodes()
    local nodeLookup = ExpeditionsInfo:BuildNodeLookup(nodes)

    local currentIndex = table.find(nodes, currentNode) or 1
    local path = ExpeditionsInfo:GetPathToNode(nodes, nodeLookup, {}, currentIndex, #nodes)

    self.Replica:Set({ "NodeQueue" }, path)
    self.NodeQueueSet:Fire(path)
end

function Expedition.GetAvailableNodes(self: Class): { ExpeditionsInfo.Node }
    local currentNode = self:GetCurrentNode()
    local grid = self.Replica.Data.GridNodes or {}

    if not currentNode then
        local firstCol = {}
        for _, node in grid do
            if node.X == 1 then
                table.insert(firstCol, node)
            end
        end
        return firstCol
    end

    return currentNode.Targets or {}
end

function Expedition.ValidateNode(self: Class, node: ExpeditionsInfo.Node): boolean
    local availableNodes = self:GetAvailableNodes()
    for _, n in availableNodes do
        if n.X == node.X and n.Y == node.Y then
            return true
        end
    end
    return false
end

function Expedition.SetNodeHistory(self: Class, history: {}?)
    self.Replica:Set({ "NodeHistory" }, history or {})
end

function Expedition.GetNodeHistory(self: Class): {}
    return self.Replica.Data.NodeHistory or {}
end

function Expedition.InsertNodeHistory(self: Class, node: ExpeditionsInfo.Node)
    self.Replica:TableInsert({ "NodeHistory" }, node)
end

function Expedition.GetStatus(self: { read Replica: { read Data: { read Status: string } } }): string
    return self.Replica.Data.Status
end

function Expedition.SetStatus(self: Class, status: string)
    -- print("SetStatus:", status, debug.traceback())

    self.Replica:Set({ "Status" }, status)
end

function Expedition.IncrementQuestBoard(self: Class)
    for _, player in self:GetPlayers() do
        Nodes.QUESTBOARD_COMPLETED_OBJECTIVE:FireSelf(player, "Expedition", self:GetParameters())
    end
end

function Expedition.SendNodeCompleted(self: Class, noTeleport: boolean?)
    self:ClearSummons()
    -- self:SetPayloadSpeed(0)
    self:SetSpawningPaused(true)

    if self:IsActive() then
        local currentNode = self:GetCurrentNode()

        for player, gamePlayer in self.GamePlayers do
            local questStats = self:GetQuestStats(player)
            questStats.NodeType = currentNode.Node
            gamePlayer.PlayerClass:IncrementQuestObjective("ExpeditionNodeCompleted", 1, questStats)
            Nodes.CLOSE_ALL_MENUS:FireClient(player)
        end
        if currentNode.Node ~= "Checkpoint" then
            -- warn(currentNode)
            self:IncrementQuestBoard()
        end
    end

    if self.NodeCompleted then
        self.NodeCompleted:Fire(noTeleport)
    end
end

-- Builds a fresh grid forced to start with a Checkpoint, advances current node to it, and
-- reaches it directly. Used whenever the current node has no outgoing targets (e.g. boss)
-- and there's nowhere left to queue toward.
function Expedition.AdvanceToNewCheckpoint(self: Class)
    local grid = self:BuildGrid({
        ForcedNodes = {
            { X = 1, Node = "Checkpoint" },
            { X = math.random(4, 6), Node = "Checkpoint" }
        }
    })
    local checkpointNode = grid.Nodes[1]
    self:ClearNodeQueue() -- clear stale queue from the old grid first
    self:SetCurrentNode(checkpointNode)
    self:ClearNodeQueue() -- rebuild queue relative to the new current node
    self:OnNodeReached()
end

function Expedition.OnNodeCompleted(self: Class, noTeleport: boolean?)
    local currentNode = self:GetCurrentNode()
    if currentNode and self:IsActive() and not currentNode.RewardsGiven then
        self.Replica:Set({ "CurrentNode", "RewardsGiven" }, true)
        self:GiveNodeRewards(currentNode)
        self:InsertNodeHistory(currentNode)

        local totalNodes = self:GetTotalNodes()
        for _, player in self:GetPlayers() do
            Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(
                player,
                "NodeCompleted",
                1,
                TableUtils.Merge(self:GetParameters(), {
                    TotalNodes = totalNodes
                })
            )
        end
    end

    self:SetStatus("Travel")
    self:SetPaused(false)

    if not noTeleport then
        self.MapClass:SendPlayers(true, true)
    end

    self.Maid.NodeAdvancedTask = task.spawn(function()
        while next(self) and self:IsActive() do
            local queue = self:GetNodeQueue()
            local nodes = self:GetGridNodes()
            local currentNode = self:GetCurrentNode()

            if #queue <= 0 then
                if currentNode and #currentNode.Targets == 0 then
                    if self:IsTrunksEVO() then
                        self:End(true)
                        break
                    end

                    self:AdvanceToNewCheckpoint()
                    break
                end

                self.NodeQueueSet:Wait()
                continue
            end

            local nextIndex = queue[1]
            local nextNode = nodes[nextIndex]

            if currentNode and nextNode and ExpeditionsInfo:IsNodeEqual(nextNode, currentNode) then
                self.Replica:TableRemove({ "NodeQueue" }, 1)
                local updatedQueue = self:GetNodeQueue()
                nextIndex = updatedQueue[1]
                nextNode = nextIndex and nodes[nextIndex]

                if not nextNode then
                    if currentNode and #currentNode.Targets == 0 then
                        if self:IsTrunksEVO() then
                            self:End(true)
                            break
                        end

                        self:AdvanceToNewCheckpoint()
                        break
                    end

                    self:ClearNodeQueue()
                    task.wait()
                    continue
                end
            end

            if not self:ValidateNode(nextNode) then
                warn(`Node failed validation, clearing queue`)
                self:ClearNodeQueue()
                task.wait()
                continue
            end

            self:SetCurrentNode(nextNode)
            self:OnNodeReached()
            break
        end
    end)
end

function Expedition.SetPayload(self: Class, payloadName: string?)
    if not self.MapClass:IsLoaded() then
        self.MapClass.MapLoaded:Wait()
    end
    return self.MapClass:SetPayload(payloadName)
end

function Expedition.ResetPayload(self: Class)
    return self.MapClass:ResetPayload()
end

function Expedition.SetPayloadSpeed(self: Class, speed: number?, overrideActive: boolean?)
    if not overrideActive and not self:IsActive() then
        return
    end
    self.BasePayloadSpeed = speed or 0

    local totalMultiplier = 1
    for _, multiplier in self.PayloadSpeedModifiers or {} do
        totalMultiplier *= multiplier
    end

    local speedMulti = 1 + self.GameUpgrades:GetCalculatedStat("PayloadSpeed") / 100
    local finalSpeed = self.BasePayloadSpeed * totalMultiplier * speedMulti
    self.LastPayloadSpeed = finalSpeed
    self.MapClass:SetPayloadSpeed(finalSpeed * self.TimeManager.Speed)
end

function Expedition.AddPayloadSpeedMultiplier(self: Class, id: string, multiplier: number)
    if not self.PayloadSpeedModifiers then
        self.PayloadSpeedModifiers = {}
    end
    self.PayloadSpeedModifiers[id] = multiplier
    self:SetPayloadSpeed(self.BasePayloadSpeed)
end

function Expedition.RemovePayloadSpeedMultiplier(self: Class, id: string)
    if not self.PayloadSpeedModifiers then
        return
    end
    self.PayloadSpeedModifiers[id] = nil
    (self :: Class):SetPayloadSpeed(self.BasePayloadSpeed)
end

function Expedition.GetPayloadEXPMulti(self: Class, player: Player): number
    local raw = self.GameUpgrades:GetCalculatedStat("EXPMultiplier", nil, player)
    local baseMulti = 1 + self.GameUpgrades:GetCalculatedStat("PayloadEXP") / 100
    if raw > 0 then
        baseMulti *= 1 + (raw / 100)
    end

    return baseMulti
end

function Expedition.GetPayloadTravelTime(self: Class)
    return ExpeditionsInfo:GetPayloadTravelTime(self.MapClass.Replica.Data.SpeedRecord)
end

function Expedition.IsWaveNode(self: Class, nodeType: string)
    return nodeType == "Defense" or nodeType == "Elite"
end

function Expedition.IncrementClearWaveObjective(self: Class, currentWave: number)
    local status = self:GetStatus()
    if not self:IsWaveNode(status) then
        return
    end
    GameClass.IncrementClearWaveObjective(self, currentWave)
end

function Expedition.GetHelperPrice(self: Class, helperId: string, statPotential: {}, trait: string): number
    local multiplier = 1

    local unitInfo = Information:GetAsset(helperId)

    -- Set base to rarity multiplier
    local rarityMultipliers = {
        Epic = 0.5,
        Legendary = 0.75,
        Mythic = 1,
        Exclusive = 2,
        Secret = 3
    }
    multiplier = rarityMultipliers[unitInfo.Rarity] or rarityMultipliers.Mythic

    -- +1x-2x based off average stat potential grades
    local statQuality = Information.StatPotential:GetAverageQuality(statPotential)
    multiplier *= 1 + statQuality

    -- +1x-2x based off rarity of trait that was picked
    if trait and Information.Traits:GetTraitInfo(trait) then
        local traitInfo = Information.Traits:GetTraitInfo(trait)
        local rarityOrder = table.find(Information.OrderedRarities, traitInfo.Rarity)
        -- Trait quality uses the existing Secret ceiling, independent of equipment
        -- rarities.
        local maxRarityOrder = table.find(Information.OrderedRarities, "Secret")
        local traitQuality = rarityOrder / maxRarityOrder
        multiplier *= 1 + traitQuality
    end

    multiplier *= 1 + (self.HireCostIncrease or 0) / 100
    return math.floor(ExpeditionsInfo.Helpers.BasePrice * multiplier)
end

function Expedition.UpdateHelpers(self: Class)
    local currentNode = self:GetCurrentNode()
    local parameters = self:GetParameters()
    local random = Random.new(os.time())
    local exclusion = {}
    for player, gamePlayer in self.GamePlayers do
        for _, slotData in gamePlayer.HotbarClass:GetSlots() do
            if not slotData or not slotData.ID or slotData.AssetType ~= "Unit" then
                continue
            end
            local unitName = gamePlayer.PlayerClass:GetUnitName(slotData.ID)
            if unitName then
                table.insert(exclusion, unitName)
            end
        end
    end

    -- MASTRR: Disable Frieren & Sanji
    local isMASTRR = self:IsMASTRR()
    if isMASTRR then
        for _, unitName in ExpeditionsInfo.MASTRR_BannedUnits do
            table.insert(exclusion, unitName)
        end
        for unitName, _ in ExpeditionsInfo.Helpers.List do
            if UnitUtils:IsUnitNameFarm(unitName) then
                table.insert(exclusion, unitName)
            end
        end
    end

    -- local helperKeys = ExpeditionsInfo.Helpers:GetRandomUnique(
    -- ExpeditionsInfo.Helpers.StoreCount, TableUtils.Keys(ExpeditionsInfo.Helpers.List),
    -- exclusion, nil, random )

    local helperKeys
    local weightBoosts = self.HelperUnitWeights

    if weightBoosts and weightBoosts.DOT and weightBoosts.DOT > 0 then
        local plan = LootPlan.newSingle()

        for unitName in ExpeditionsInfo.Helpers.List do
            if table.find(exclusion, unitName) then
                continue
            end

            local isDOT = ExpeditionsInfo.Helpers.List[unitName].IsDot
            local weight = isDOT and (1 + weightBoosts.DOT / 100) or 1
            -- was using weightBoosts here before, weightboost is a table though, can't
            -- pass that into loot

            plan:AddLoot(unitName, weight)
        end

        helperKeys = {}

        local pickCount = math.min(ExpeditionsInfo.Helpers.StoreCount, plan.LootCount)

        -- was using ExpeditionsInfo.Helpers.List
        for i = 1, pickCount do
            local picked = plan:GetRandomLoot()

            if not picked then
                break
            end

            table.insert(helperKeys, picked)
            plan:RemoveLoot(picked)
        end
    else
        helperKeys = ExpeditionsInfo.Helpers:GetRandomUnique(
            ExpeditionsInfo.Helpers.StoreCount,
            TableUtils.Keys(ExpeditionsInfo.Helpers.List),
            exclusion,
            nil,
            random
        )
    end

    local minStat = Information.StatPotential:GetGradeOrder("B")
    local output = {}
    for i, helperId in helperKeys do
        local unitInfo = Information:GetAsset(helperId)
        local statPotential = {
            Damage = Information.StatPotential:RollStatPotential(minStat, nil),
            Range = Information.StatPotential:RollStatPotential(minStat, nil),
            SPA = Information.StatPotential:RollStatPotential(minStat, nil)
        }
        local trait

        if not self.GameModifiers:Get("Traitless") then
            trait = Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf(ExpeditionsInfo.Helpers.TraitMinRarity)
        end

        local equipment = Information.Equipment:GiveUnitGuaranteedEquipment(helperId)
        local roll = random:NextNumber()
        local standardCount = Information.Equipment:GetStandardSlots(unitInfo.Rarity)
        local equipmentCount = roll < (ExpeditionsInfo.Helpers.MinTwoEquipmentChance / 100) and 2
            or roll < (ExpeditionsInfo.Helpers.MinEquipmentChance / 100) and 1
            or 0
        equipmentCount = math.min(equipmentCount, standardCount)

        if equipmentCount > 0 then
            local equipments = Information.Equipment:GetRandomUniqueEquipments(equipmentCount, equipment)
            for _, equipmentName in equipments do
                equipment[#equipment + 1] = Information.Equipment:RollRandomEquipment(equipmentName)
            end
        end

        local helperData = TableUtils.Merge(ExpeditionsInfo.Helpers.List[helperId], {
            Id = helperId,
            Price = self:GetHelperPrice(helperId, statPotential, trait),
            StatPotential = statPotential,
            Trait = trait
        })

        for slotIndex, equipmentData in equipment or {} do
            helperData[`Equipment{slotIndex}`] = equipmentData
        end
        output[`Helper{i}`] = helperData
    end

    self.Replica:Set({ "Helpers" }, output)
end

-- with no reset (just saving as backup here) function Expedition.UpdateHelpers(self:
-- Class) local random

--  if self:GetTotalNodes() == 0 then local seed = 0

--      for i = 1, #game.JobId do
--          seed += string.byte(game.JobId, i)
--      end

--      random = Random.new(seed)
--  else random = Random.new(os.time()) end

--  local exclusion = {} for player, gamePlayer in self.GamePlayers do for _, slotData in
--  gamePlayer.HotbarClass:GetSlots() do if not slotData or not slotData.ID or
--  slotData.AssetType ~= "Unit" then continue end local unitName =
--  gamePlayer.PlayerClass:GetUnitName(slotData.ID) if unitName then exclusion[unitName] =
--  true end end end

--  local helperKeys = ExpeditionsInfo.Helpers:GetRandomUnique(
--  ExpeditionsInfo.Helpers.StoreCount, TableUtils.Keys(ExpeditionsInfo.Helpers.List),
--  exclusion, nil, random )

--  local minStat = Information.StatPotential:GetGradeOrder("B") local output = {} for i,
--  helperId in helperKeys do local unitInfo = Information:GetAsset(helperId) local
--  statPotential = { Damage = Information.StatPotential:RollStatPotential(minStat, nil),
--  Range = Information.StatPotential:RollStatPotential(minStat, nil), SPA =
--  Information.StatPotential:RollStatPotential(minStat, nil), } local trait =
--  Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf(ExpeditionsInfo.Helpers.TraitMinRarity)

--      local equipment = Information.Equipment:GiveUnitGuaranteedEquipment(helperId)
--      local roll = random:NextNumber()
--      local standardCount = Information.Equipment:GetStandardSlots(unitInfo.Rarity)
--      local equipmentCount = roll < (ExpeditionsInfo.Helpers.MinTwoEquipmentChance / 100) and 2
--          or roll < (ExpeditionsInfo.Helpers.MinEquipmentChance / 100) and 1 or 0
--      equipmentCount = math.min(equipmentCount, standardCount)

--      if equipmentCount > 0 then
--          local equipments = Information.Equipment:GetRandomUniqueEquipments(equipmentCount, equipment)
--          for _, equipmentName in equipments do
--              equipment[#equipment+1] = Information.Equipment:RollRandomEquipment(equipmentName)
--          end
--      end

--      local helperData = TableUtils.Merge(ExpeditionsInfo.Helpers.List[helperId], {
--          Id = helperId,
--          Price = self:GetHelperPrice(
--              helperId,
--              statPotential,
--              trait
--          ),
--          StatPotential = statPotential,
--          Trait = trait,
--      })

--      for slotIndex, equipmentData in equipment or {} do
--          helperData[`Equipment{slotIndex}`] = equipmentData
--      end
--      output[`Helper{i}`] = helperData
--  end

--  self.Replica:Set({"Helpers"}, output) end

function Expedition.RemoveHelper(self: Class, helperId: string)
    local helpersData = self:GetHelpers()
    if not helpersData[helperId] then
        return
    end
    self.Replica:Set({ "Helpers", helperId }, nil)
end

function Expedition.GetHelpers(self: Class): {}
    return self.Replica.Data.Helpers or {}
end

function Expedition.StartNode(self: Class, nodeType: string)
    local handler = self.NodeHandlers[nodeType] or self.NodeHandlers.Checkpoint
    self.ActiveNodeHandler = handler
    return handler
end

function Expedition.FireNodeHook(self: Class, hook: string, nodeType: string?, ...)
    local handler = nodeType and self.NodeHandlers[nodeType] or self.ActiveNodeHandler
    if not handler or not handler[hook] then
        return
    end
    return handler[hook](handler, ...)
end

function Expedition.PromptNodeTutorial(self: Class, nodeType: string)
    for _, player in self:GetPlayers() do
        local pages = Information.Tutorials[`Expedition{nodeType}`]
        if pages then
            Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, pages)
        end
    end
end

function Expedition.OnNodeReached(self: Class, ...)
    self.NodeState = "ActiveNode"

    self:IncrementTotalNodes()

    local currentNode = self:GetCurrentNode()

    if currentNode and currentNode.Node == "Unknown" then
        local resolvedType = ExpeditionsInfo:ResolveUnknownNodeType()
        local gameParams = self:GetParameters()

        local rewards = ExpeditionsInfo:GenerateNodeRewards(resolvedType, gameParams)
        local rewardBoost = ExpeditionsInfo.NodeTypes.Unknown.RewardBoost or 1

        for _, reward in rewards do
            reward.Amount = math.floor(reward.Amount * rewardBoost)
        end

        currentNode = TableUtils.Merge(currentNode, {
            Node = resolvedType,
            Rewards = rewards,
            Modifiers = ExpeditionsInfo:GenerateNodeModifiers(resolvedType, gameParams),
            Resistances = ExpeditionsInfo:GenerateNodeResistances(resolvedType, gameParams)
        })

        self:SetCurrentNode(currentNode)
    end

    local nodeType = currentNode and currentNode.Node or "Checkpoint"

    if nodeType == "Checkpoint" then
        for _, player in self:GetPlayers() do
            AbilityInputClass.CancelForPlayer(player)
        end
    end

    self:SetWave(1)

    local totalNodes = self:GetTotalNodes()
    for _, player in self:GetPlayers() do
        Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(
            player,
            "NodeReached",
            1,
            TableUtils.Merge(self:GetParameters(), {
                TotalNodes = totalNodes
            })
        )

        local gamePlayer = self.GamePlayers[player]
        if not gamePlayer then
            continue
        end

        local placedUnitNames = {}

        for _, unit in gamePlayer.GameUnits do
            table.insert(placedUnitNames, unit:GetUnitName())
        end

        gamePlayer:IncrementSessionObjective("NodeVisited", 1, {
            NodeType = nodeType,
            PlacedUnitNames = placedUnitNames
        })
    end

    -- if we leave a Defense/Elite node early (admin skip, race, etc), walk units back to
    -- the payload before the next node starts moving the map.
    local previousHandler = self.ActiveNodeHandler
    if previousHandler and previousHandler.storedUnitCFrames then
        previousHandler:RestoreState()
        self.WaveEncounterId = (self.WaveEncounterId or 0) + 1
    end

    local handler = self:StartNode(nodeType)

    local suc, err = pcall(EncounterResults.CheckPendingForNodeType, EncounterResults, self, nodeType)
    if not suc then
        warn(`CheckPendingForNodeType errored: {err}`)
    end
    -- EncounterResults:CheckPendingForNodeType(self, nodeType)
    handler:OnNodeReached(...)
end

function Expedition.GetCardPool(
    self: Class,
    amount: number?,
    excludedKeys: {}?,
    sameRarity: boolean?,
    forcedRarity: string?,
    cardLuck: number
)
    local ownedCards = self.GameUpgrades:GetCards()
    local excludeKeys = table.clone(excludedKeys or {})
    local hostPlayerClass = self:GetHostPlayerClass()
    local parameters = self:GetParameters()

    local hasTurret = self:GetExpeditionUpgradeModifier(hostPlayerClass, { "BaseTurret" })
    if not hasTurret or hasTurret <= 0 then
        excludeKeys["Payload5"] = true
    end

    if self.GameModifiers:Get("ExpeditionCardsDisabled") then
        excludeKeys["Economy2"] = true
        excludeKeys["Economy3"] = true
    end

    local isMASTRR = self:IsMASTRR()
    if isMASTRR then
        excludeKeys["Economy4"] = true
    end

    for key, data in ownedCards do
        local cardInfo = GameUpgradesInfo:GetCard(key)
        if not cardInfo or not cardInfo.IsStackable then
            excludeKeys[key] = true
        elseif cardInfo.StackCap and (data.Stack or 1) >= cardInfo.StackCap then
            excludeKeys[key] = true
        end
    end

    local boostedWeights = cardLuck and cardLuck > 0 and GameUpgrades:GetBoostedWeights(cardLuck)
    local totalElements = self:GetTotalPlacedUnitElements()
    return GameUpgrades:RollOptions(
        amount or 3,
        excludeKeys,
        sameRarity,
        forcedRarity,
        boostedWeights,
        totalElements,
        self.CardWeightBoosts
    )
end

function Expedition.PromptLevelUpgradeCard(self: Class, level: number)
    local hostPlayerClass = self:GetHostPlayerClass()
    local rerollCount = self:GetExpeditionUpgradeModifier(hostPlayerClass, { "CardReroll" }, true) or 0
    local cardLuck = self:GetExpeditionUpgradeModifier(hostPlayerClass, { "CardLuck" }, true) or 0

    local pool = self:GetCardPool(3, nil, true, nil, cardLuck)
    if not pool or #pool <= 0 then
        return
    end

    local cardDisplayPool = {}
    for i, key in pool do
        cardDisplayPool[i] = GameUpgradesInfo:GetCard(key)
    end

    local selected = self.CardSelector:PromptSelection(self:GetPlayers(), {
        Title = `Level {level} Reward`,
        Text = "Select an upgrade!",
        RerollAmount = rerollCount,
        Cards = cardDisplayPool,
        VotePercentage = 0.60,

        OnReroll = function(player: Player, oldCardIndex: number, oldCard: {})
            local excluded = {}
            for _, key in pool do
                excluded[key] = true
            end

            local newOptions = self:GetCardPool(1, excluded, nil, oldCard.Rarity)
            if not newOptions or not newOptions[1] then
                return
            end

            local newKey = newOptions[1]
            pool[oldCardIndex] = newKey

            local newDisplayCard = GameUpgradesInfo:GetCard(newKey)
            cardDisplayPool[oldCardIndex] = newDisplayCard
            return newDisplayCard
        end
    })
    if not selected then
        return
    end

    for _, index in selected do
        local cardData = self.GameUpgrades:ApplyCard(pool[index])
        self.CardSelector:AddCard(cardData)
    end
end

function Expedition.GetPlayerStatAnvilPurchaseCount(self: Class, player: Player): number
    return self.StatAnvilPurchases[player] or 0
end

function Expedition.IncrementPlayerStatAnvilPurchaseCount(self: Class, player: Player, amount: number?)
    self.StatAnvilPurchases[player] = (self.StatAnvilPurchases[player] or 0) + (amount or 1)
end

-- Rolls, prompts, and applies a stat anvil for a single player.
function Expedition.GivePlayerStatAnvil(self: Class, player: Player)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local bonusRange = self.GameUpgrades:HasBonus("Economy4") and 2 or 0
    local currentBuffs = self.GameUpgrades:GetBuffs(player)

    local purchaseCount = self:GetPlayerStatAnvilPurchaseCount(player)
    local blockRainbow = self.StatAnvilRainbowRollPending[player] or StatAnvils:HasRainbowAnvil(currentBuffs)

    if not blockRainbow then
        local rainbowChance = StatAnvils:GetRainbowChance(purchaseCount, currentBuffs)
        if rainbowChance >= 100 then
            self.StatAnvilRainbowRollPending[player] = true
        end
    end

    local pool = StatAnvils:Roll(3, nil, bonusRange, currentBuffs, purchaseCount, blockRainbow)
    if not pool or #pool <= 0 then
        return
    end

    if not blockRainbow then
        for _, card in pool do
            if card.Rarity == "Rainbow" then
                self.StatAnvilRainbowRollPending[player] = true
                break
            end
        end
    end

    local selected = self.CardSelector:PromptSelection({ player }, {
        Title = `Stat Anvil`,
        Text = "Select a stat upgrade!",
        Cards = pool,
        OnReroll = function(rerollPlayer: Player, oldCardIndex: number, oldCard: {})
            local excluded = {}
            for _, card in pool do
                excluded[card.Stat] = true
            end

            local rerollBlockRainbow = self.StatAnvilRainbowRollPending[player]
                or StatAnvils:HasRainbowAnvil(currentBuffs)
            local newOptions = StatAnvils:Roll(1, excluded, bonusRange, currentBuffs, purchaseCount, rerollBlockRainbow)
            if not newOptions or not newOptions[1] then
                return
            end
            local newCard = newOptions[1]
            pool[oldCardIndex] = newCard
            return newCard
        end
    })
    if not selected then
        return
    end

    for _, index in selected do
        local card = pool[index]
        self.GameUpgrades:ApplyAnvil(card, player)

        if card.Rarity == "Rainbow" then
            local rarityRanges = StatAnvils.StatRanges.Rainbow
            local range = rarityRanges[card.Stat] or rarityRanges.Default
            local statCeiling = StatAnvils:GetStatCeiling(card.Stat, currentBuffs)
            local naturalMax = range[2] + bonusRange
            local maxValue = statCeiling and math.min(naturalMax, statCeiling) or naturalMax
            maxValue = math.round(maxValue * 10) / 10

            local rolledValue = card.Value < 0 and -card.Value or card.Value

            if rolledValue >= maxValue then
                Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(player, "ZRainbowShard", 1, self:GetParameters())
            end
        end
        break
    end
end

function Expedition.GivePlayersStatAnvil(self: Class, players: { Player })
    for _, player in players do
        task.spawn(function()
            self:GivePlayerStatAnvil(player)
        end)
    end
end

-- // Unit placement util

const _UNIT_SPEED = 20
const MAX_FIELD_POINT_DISTANCE = 20

-- Builds sorted placement points per path for the Defense field, relative to a section
-- CFrame.
function Expedition.GetFieldPlacementPoints(self: Class, sectionCF: CFrame)
    local activePathGroup = self.MapClass.Replica.Data.ActivePathGroup
    if not activePathGroup then
        return {}
    end

    local pointsPerPath = {}
    for _, pathIndex in activePathGroup.Paths do
        local relativePoints = self.MapClass.PathPlacementPoints["Defense"]
                and self.MapClass.PathPlacementPoints["Defense"][pathIndex]
            or {}
        local pathWaypoints = self.MapClass:GetPath(pathIndex) or {}

        local pathPoints = {}
        for _, relCF in relativePoints do
            local worldCF = sectionCF:ToWorldSpace(relCF)
            local worldPos = worldCF.Position
            local closestDist = math.huge
            local closestWaypointIndex = math.huge

            for waypointIndex, waypoint in pathWaypoints do
                local dist = (worldPos - waypoint).Magnitude
                if dist < closestDist then
                    closestDist = dist
                    closestWaypointIndex = waypointIndex
                end
            end

            if closestDist > MAX_FIELD_POINT_DISTANCE then
                continue
            end

            table.insert(pathPoints, {
                CFrame = worldCF,
                DistToPath = closestDist,
                WaypointIndex = closestWaypointIndex
            })
        end

        table.sort(pathPoints, function(a, b)
            if a.WaypointIndex ~= b.WaypointIndex then
                return a.WaypointIndex < b.WaypointIndex
            end
            return a.DistToPath < b.DistToPath
        end)
        if #pathPoints > 0 then
            table.insert(pointsPerPath, pathPoints)
        end
    end

    return pointsPerPath
end

-- Finds the nearest unused point (within MAX_SEARCH_DISTANCE) to preferredCFrame across
-- all paths.
function Expedition.FindNearestFieldPoint(self: Class, pointsPerPath: {}, preferredCFrame: CFrame, usedPoints: {}): {}?
    local SAMPLE_SPACING = 4
    local NEARBY_SEARCH_RADIUS = 5
    local MAX_SEARCH_DISTANCE = SAMPLE_SPACING * NEARBY_SEARCH_RADIUS

    local function pointKey(cf: CFrame): string
        local p = cf.Position
        return `{math.round(p.X)},{math.round(p.Y)},{math.round(p.Z)}`
    end

    local bestPoint, bestDist = nil, MAX_SEARCH_DISTANCE
    for _, pathPoints in pointsPerPath do
        for _, pointData in pathPoints do
            if usedPoints[pointKey(pointData.CFrame)] then
                continue
            end
            local dist = (pointData.CFrame.Position - preferredCFrame.Position).Magnitude
            if dist < bestDist then
                bestDist = dist
                bestPoint = pointData
            end
        end
    end

    return bestPoint
end

-- Finds a valid CFrame on the Defense field for a single unit, given a preferred spot (or
-- nil to just take the first available point). Adds boundingBox Y offset. Marks the point
-- used.
function Expedition.FindFieldPlacementCFrame(
    self: Class,
    sectionCF: CFrame,
    unitName: string,
    usedPoints: {}?,
    preferredCFrame: CFrame?
): CFrame?
    local usedPoints = usedPoints or {}
    local pointsPerPath = self:GetFieldPlacementPoints(sectionCF)
    if #pointsPerPath == 0 then
        local activePathGroup = self.MapClass.Replica.Data.ActivePathGroup
        return
    end

    local function pointKey(cf: CFrame): string
        local p = cf.Position
        return `{math.round(p.X)},{math.round(p.Y)},{math.round(p.Z)}`
    end

    local point = self:FindNearestFieldPoint(pointsPerPath, preferredCFrame or sectionCF, usedPoints)
    if not point then
        -- fall back to first unused point in any path
        for _, pathPoints in pointsPerPath do
            for _, pointData in pathPoints do
                if not usedPoints[pointKey(pointData.CFrame)] then
                    point = pointData
                    break
                end
            end
            if point then
                break
            end
        end
    end
    if not point then
        return nil
    end

    usedPoints[pointKey(point.CFrame)] = true
    local boundingBox = UnitUtils:GetUnitBoundingBoxSize(unitName)
    return point.CFrame + Vector3.new(0, boundingBox.Y / 2, 0)
end

-- Finds a valid CFrame on the payload's GroundPlacement parts for a single unit.
function Expedition.FindPayloadPlacementCFrame(self: Class, unitName: string, gameID: any?): CFrame?
    local CollectionService = game:GetService("CollectionService")

    local payload = self.MapClass:GetPayload()
    if not payload then
        return nil
    end

    local payloadParts = {}
    for _, part in CollectionService:GetTagged("GroundPlacement") do
        if part:IsDescendantOf(payload) then
            table.insert(payloadParts, part)
        end
    end
    if #payloadParts == 0 then
        return nil
    end

    local boundingBox = UnitUtils:GetUnitBoundingBoxSize(unitName)

    for _ = 1, 20 do
        local part = payloadParts[math.random(1, #payloadParts)]
        part = part:FindFirstChild("AutoPlacement") or part
        local size = part.Size
        local rx = (math.random() - 0.5) * size.X
        local rz = (math.random() - 0.5) * size.Z
        local worldPos = (part.CFrame * CFrame.new(rx, 0, rz)).Position
        local surfaceY = worldPos.Y + (part.CFrame.UpVector * (size.Y / 2)).Y
        local worldCF = CFrame.new(worldPos.X, surfaceY + boundingBox.Y / 2, worldPos.Z)

        local isAllowed = UnitUtils:IsPlacementAllowed(unitName, worldCF, {
            GameID = gameID
        })
        if isAllowed then
            return worldCF
        end
    end

    return nil
end

-- Picks field vs payload based on current status
function Expedition.FindUnitPlacementCFrame(self: Class, unitName: string, gameID: any?): CFrame?
    local status = self:GetStatus()
    if self:IsWaveNode(status) and self.CurrentSectionCF then
        local cf = (self :: Class):FindFieldPlacementCFrame(self.CurrentSectionCF, unitName)
        if cf then
            return cf
        end
    end
    return self:FindPayloadPlacementCFrame(unitName, gameID)
end

-- Override GameClass.ModifySummonInfo
function Expedition.ModifySummonInfo(self: Class, enemyInfo: EnemyClass.EnemyInfo)
    local owner = enemyInfo.Owner
    local summonHPMulti = 1 + self.GameUpgrades:GetCalculatedStat("SummonHealth", nil, owner) / 100
    local summonDamageMulti = 1 + self.GameUpgrades:GetCalculatedStat("SummonDamage", nil, owner) / 100

    local health = enemyInfo.Health or enemyInfo.MaxHealth
    local maxHealth = enemyInfo.MaxHealth or enemyInfo.Health

    enemyInfo.Health = health * summonHPMulti
    enemyInfo.MaxHealth = maxHealth * summonHPMulti

    -- SummonHealthToDamage: add % of health as bonus damage
    local healthToDamageBonus = self.GameUpgrades:GetCalculatedStat("SummonHealthToDamage")
    local baseDamage = enemyInfo.Damage or enemyInfo.Health or 0

    if healthToDamageBonus > 0 and enemyInfo.Health then
        baseDamage += enemyInfo.Health * (healthToDamageBonus / 100)
    end
    enemyInfo.Damage = baseDamage --* summonDamageMulti
    enemyInfo.DamageMultiplier = summonDamageMulti

    -- Add crit to the summon with this.. i guess
    local summonCritDamage = self.GameUpgrades:GetCalculatedStat("SummonCritDamage", nil, owner)
    local summonCritChance = self.GameUpgrades:GetCalculatedStat("SummonCritChance", nil, owner)
    if summonCritDamage > 0 then
        enemyInfo.BonusStats = {
            CritChance = summonCritChance,
            CritDamage = summonCritDamage
        }
    end

    local status = self:GetStatus()
    local preset = self.MapData.CheckpointPresets[status] or self.MapData.CheckpointPresets.Default or {}

    enemyInfo.Scale = enemyInfo.Scale or 0.5
    enemyInfo.WalkAnimationSpeed = preset.WalkAnimationSpeed or enemyInfo.WalkAnimationSpeed
    enemyInfo.WalkAnimationName = preset.WalkAnimationName or enemyInfo.WalkAnimationName
    enemyInfo = TableUtils.Merge(enemyInfo, self.MapData.CheckpointPresets[status] or {})

    return enemyInfo
end

function Expedition.SpawnSummon(self: Class, enemyInfo: EnemyClass.EnemyInfo?)
    local currentNode = self:GetCurrentNode()
    local nodeType = currentNode and currentNode.Node or "Checkpoint"
    if nodeType == "Checkpoint" then
        return
    end

    -- Ending the final enemy wave must not stop summons during the remaining fight.
    if self:IsWaveNode(self:GetStatus()) and not self:IsPaused() and #self.Enemies > 0 then
        enemyInfo = table.clone(enemyInfo)
        enemyInfo.BypassPause = true
    end

    local summon = GameClass.SpawnSummon(self, enemyInfo)
    if not summon then
        return
    end

    local owner = enemyInfo.Owner

    -- SummonDeathExplosion: on death, deal % of max health as AoE damage
    local explosionValue = self.GameUpgrades:GetCalculatedStat("SummonDeathExplosion", nil, owner)
    if explosionValue > 0 then
        local summon3Info = GameUpgradesInfo:GetCard("Summon3")
        summon.Maid:GiveTask(summon.Died:Once(function()
            local maxHealth = summon.Replica.Data.MaxHealth or 0
            local damage = maxHealth * (explosionValue / 100)
            local summonCFrame = summon:GetCFrame()
            if not summonCFrame then
                return
            end

            local hitboxSize = summon3Info and summon3Info.Range or 5
            local hitboxResult = UnitUtils:CastHitbox({
                HitboxType = "Full",
                HitboxSize = Vector3.one * hitboxSize,
                OriginCFrame = summonCFrame,
                TargetCFrame = summonCFrame,
                Range = hitboxSize,
                GameID = summon:GetGameID()
            })

            for enemyId in hitboxResult do
                local enemy = EnemyClass.Get(enemyId)
                if not enemy or not next(enemy) or not enemy.Alive then
                    continue
                end
                enemy:TakeDamage(damage, { Source = "Game", AttackType = "SummonExplosion" })
            end
        end))
    end

    return summon
end

function Expedition.GetHostPickupRange(self: Class)
    local BaseRange = 9

    local hostPlayerClass = self:GetHostPlayerClass()
    if hostPlayerClass then
        local percent = self:GetExpeditionUpgradeModifier(hostPlayerClass, { "OrbPickupRange" }, true) or 0
        BaseRange *= (1 + percent / 100)
    end

    return BaseRange
end

-- Extend AddRewardPickup to include pickup range
function Expedition.AddRewardPickup(self: Class, data: Types.GameRewardPickup)
    local range = self:GetHostPickupRange()
    local data = TableUtils.Merge(data, {
        Range = range
    })
    return GameClass.AddRewardPickup(self, data)
end

-- Override GameClass.GetDefaultBaseHealth
function Expedition.GetDefaultBaseHealth(self: Class)
    local startingBaseHealth = 1_000

    local hostPlayerClass = self:GetHostPlayerClass()
    if hostPlayerClass then
        local baseHealthBonus = self:GetExpeditionUpgradeModifier(hostPlayerClass, { "BaseHealthBonus" }) or 0
        startingBaseHealth += baseHealthBonus
    end

    local payloadHealthBonus = self.GameUpgrades:GetCalculatedStat("PayloadHealth")
    startingBaseHealth += payloadHealthBonus

    return startingBaseHealth
end

-- Empty GameClass.WarnInventoryLimits - because rewards are checkpoint-dependant, cannot
-- predict rewards.
function Expedition.WarnInventoryLimits(self: Class) end

-- Override GameClass.GetStageRewards
function Expedition.GetStageRewards(
    self: Class,
    player: Player,
    isVictory: boolean,
    endInfo: {}?
): { Types.RewardEntry }
    local totalNodes = self:GetTotalNodes()
    local isForceExtraction = self.ForceExtract == true
    local nodeHistory = self:GetNodeHistory()
    local currentCheckpointCount = ExpeditionsInfo:GetPassedNodeCount(nodeHistory, "Checkpoint")

    local rewardedNodes = totalNodes
    if isForceExtraction then
        rewardedNodes = currentCheckpointCount
    end

    if currentCheckpointCount >= 1 then
        local gamePlayerClass = self:GetGamePlayer(player)
        local playerClass = gamePlayerClass.PlayerClass

        -- Reward Multipliers
        local rewardMultipliers = {
            BonusMatchRewards = self.GameUpgrades:GetCalculatedStat("BonusMatchRewards", nil, player),
            UnitExpBonus = self:GetExpeditionUpgradeModifier(playerClass, { "UnitExpBonus" }) or 0
        }

        local maxHealth = self:GetBaseMaxHealth()
        local baseHealth = self:GetBaseHealth()
        if baseHealth >= maxHealth then
            rewardMultipliers.ExpeditionCurrencyBonus = self:GetExpeditionUpgradeModifier(playerClass, {
                "ExpeditionCurrencyBonus"
            }) or 0
        end

        local parameters = self:GetParameters()
        return ExpeditionsInfo:GetRewards(parameters, rewardedNodes, rewardMultipliers, nodeHistory, isVictory)
    end
    return {}
end

-- Do not care about isVictory, since reward no matter what.
function Expedition.GetDisplayedRewards(
    self: Class,
    player: Player,
    isVictory: boolean,
    endInfo: {}?
): { Types.RewardEntry }
    local gamePlayerClass = self:GetGamePlayer(player)
    if not gamePlayerClass then
        return {}, {}
    end

    local receivedRewards = {}
    local source = self:GetRewardSource()

    if not self:TryRemoveRequiredAssets(player) then
        gamePlayerClass.PlayerClass:SendWarning("You don't meet the requirements to earn rewards from this stage!", 5)
        return receivedRewards, receivedRewards
    end

    local parameters = self:GetParameters()
    local stageRewards = self:GetStageRewards(player, isVictory, endInfo) or {}

    if self:IsTrunksEVO() and gamePlayerClass.PlayerClass:HasRecipe(parameters.RequiredAssets) then
        table.insert(stageRewards, { Asset = "Trunks", Amount = 1 })
        -- table.insert(stageRewards, { Asset = "TrunksEquipment", Amount = 1 })
    end

    local buffedRewards = self:GetBuffedRewardEntries(player, stageRewards)
    _, _, receivedRewards = gamePlayerClass.PlayerClass:TryRewardEntries(buffedRewards, parameters, nil, nil, source)
    TableUtils.MutExtend(receivedRewards, gamePlayerClass:GiveWinRewards(source))

    TableUtils.MutExtend(receivedRewards, self:CollectStarQuestRewards(player))
    TableUtils.MutExtend(receivedRewards, gamePlayerClass:ClearDroppedRewards())
    return receivedRewards
end

function Expedition.GiveNodeRewards(self: Class, node: ExpeditionsInfo.Node)
    local rewards = node.Rewards or {}
    for player, gamePlayer in self.GamePlayers do
        for _, entry in rewards do
            if entry.Asset == "ExpeditionTome" then
                for _ = 1, entry.Amount or 1 do
                    local trait = Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf("Legendary")
                    local traitInfo = Information.Traits:GetTraitInfo(trait)
                    gamePlayer.HotbarClass:AddItem({
                        Asset = entry.Asset,
                        Trait = trait,
                        Rarity = traitInfo.Rarity
                    }, 1)
                end
                continue
            end
            if entry.Asset == "ExpeditionPayloadEXP" then
                local exp = math.floor(entry.Amount * self:GetPayloadEXPMulti(player))
                self.MapClass:AddAccumulatedExp(exp)
                self.MapClass:CollectExp()
                continue
            end

            gamePlayer:AddRewardDrop(entry)
        end
    end
end

function Expedition.GiveEnemyKillRewards(self: Class, player: Player, enemy: ExpeditionEnemy.Class)
    -- if enemy:HasModifier("ExpeditionProject") then
    -- Nodes.RESEARCHPROJECT_ADDPROGRESS:FireSelf(player, random:NextInteger(1, 3)) end

    local status = self:GetStatus()
    local gamePlayerClass = self:GetGamePlayer(player)
    local playerClass = gamePlayerClass.PlayerClass

    -- Research project points
    local researchPointChance = self:GetExpeditionUpgradeModifier(playerClass, { "EnemyResearchPointChance" }) or 0
    local researchPointBonus = self:GetExpeditionUpgradeModifier(playerClass, { "EnemyResearchPointBonus" }) or 0
    local researchPointDoubleChance = self:GetExpeditionUpgradeModifier(playerClass, {
        "EnemyResearchPointDoubleChance"
    }) or 0
    if researchPointChance > 0 and random:NextNumber() < (researchPointChance / 100) then
        local amount = random:NextInteger(2, 4)
        if researchPointDoubleChance > 0 and random:NextNumber() < (researchPointDoubleChance / 100) then
            amount *= 2
        end

        amount = math.floor(amount * (1 + (researchPointBonus / 100)))

        Nodes.RESEARCHPROJECT_ADDPROGRESS:FireSelf(player, amount)
    end

    -- Drop orbs
    if status == "Assault" then
        if not enemy or not next(enemy) then
            return
        end

        local minutes = math.max(self:GetElapsedMinutes() + 1, 1) -- +1 minute so that 0-1 minutes are NOT the same.
        local enemyType = enemy:GetTypeKey() or "Basic"
        local expFormula = self.Scaling[`{enemyType}EXP`] or self.Scaling[`BasicEXP`] or { 2, 1, 0.6 }
        local baseExp = expFormula[1] * math.pow(expFormula[2] + minutes, expFormula[3])
        local exp = math.floor(baseExp * self:GetPayloadEXPMulti(player))
        local cf = enemy:GetCFrame()
        if not cf then
            return
        end

        local dragSpeed = self.GameUpgrades:GetCalculatedStat("PayloadEXPDragSpeed")
        self:AddRewardPickup({
            Position = cf.Position,
            DropType = "ExpeditionOrb",
            Exp = exp,
            Duration = 60,
            DragSpeed = 0.5 + dragSpeed
        })
    end
    -- self.MapClass:AddAccumulatedExp(exp)

    -- local cf = enemy:GetCFrame() local payload = self.MapClass:GetPayload() if cf and
    -- payload then self.Replica:FireAllClients("ExpDrop", { Asset = "Exp", Amount = exp
    -- }, cf.Position, payload and payload.PrimaryPart.Position) end
end

function Expedition.GiveFarmIncome(self: Class)
    if not self:IsFarmIncomeEnabled() then
        return
    end

    if self.LocalGameStartTime and self.TimeManager.Time - self.LocalGameStartTime < 1 then
        return
    end

    local baseYenGainBonus = self.GameUpgrades:GetCalculatedStat("BaseYenGain")

    for _, gamePlayer in self.GamePlayers do
        local unitIncomes = gamePlayer:GetWaveIncome()
        local yenGenerationBonus = self.GameUpgrades:GetCalculatedStat("YenGeneration", nil, gamePlayer.Player)
        local incomeBonus = baseYenGainBonus + yenGenerationBonus

        for sourceUnit, farmIncome in unitIncomes do
            local finalIncome = farmIncome
            if incomeBonus > 0 then
                finalIncome = math.floor(farmIncome * (100 + incomeBonus) / 100)
            end
            local receivedIncome = gamePlayer:AddYen(finalIncome)
            sourceUnit:AddTotalFarmYen(receivedIncome)
        end
    end
end

-- Override GameClass.GiveEnemyKillIncome
function Expedition.GiveEnemyKillIncome(self: Class, player: Player, enemy: EnemyClass.Class)
    GameClass.GiveEnemyKillIncome(self, player, enemy)
    self:GiveEnemyKillRewards(player, enemy)

    for _, player in self:GetPlayers() do
        local gamePlayer = self:GetGamePlayer(player)
        if not gamePlayer then
            continue
        end

        local yenGain = 0

        -- EnemyAdditionalYen research upgrade: % bonus on base yen per kill
        local additionalYenPercent = self:GetExpeditionUpgradeModifier(gamePlayer.PlayerClass, { "EnemyAdditionalYen" })
            or 0
        if additionalYenPercent > 0 then
            local bonus = math.floor(self.Settings.YenPerKill * (additionalYenPercent / 100))
            yenGain += bonus
        end

        -- BaseYenGain upgrade card: % bonus to base yen per kill
        local baseYenGainBonus = self.GameUpgrades:GetCalculatedStat("BaseYenGain")
        if baseYenGainBonus > 0 then
            local bonus = math.floor(self.Settings.YenPerKill * (baseYenGainBonus / 100))
            yenGain += bonus
        end

        -- YenGeneration anvil stat: same as BaseYenGain but from anvils
        local yenGenBonus = self.GameUpgrades:GetCalculatedStat("YenGeneration", nil, player)
        if yenGenBonus ~= 0 then
            local bonus = math.floor(self.Settings.YenPerKill * (yenGenBonus / 100))
            yenGain += bonus
        end

        if enemy:HasStatusEffect("BountyMark") then
            local economy3Info = GameUpgradesInfo:GetCard("Economy3")
            if economy3Info then
                yenGain += economy3Info.YenDrop
            end
        end

        if yenGain ~= 0 then
            gamePlayer:AddYen(yenGain)
        end
    end
end

function Expedition.GetWaveEnemies(self: Class, waveIndex: number)
    local status = self:GetStatus()
    if self:IsWaveNode(status) then
        return GameClass.GetWaveEnemies(self, waveIndex)
    else
        return InfiniteGamemode.GetWaveEnemies(self, waveIndex)
    end
end

function Expedition.HasNextWave(self: Class): boolean
    local status = self:GetStatus()
    if self:IsWaveNode(status) then
        return GameClass.HasNextWave(self)
    end
    return true
end

-- Override GetEnemySpawnPath - for travel sections, unlock the paths as wave increases to
-- feel more progressive
function Expedition.GetEnemySpawnPath(self: Class, batch: {})
    local status = self:GetStatus()
    if self:IsWaveNode(status) then
        local activePathGroup = self.MapClass.Replica.Data.ActivePathGroup
        if activePathGroup and activePathGroup.Paths and #activePathGroup.Paths > 0 then
            local readyPaths = {}
            for _, pathIndex in activePathGroup.Paths do
                if self.MapClass:GetPath(pathIndex) then
                    table.insert(readyPaths, pathIndex)
                end
            end

            if #readyPaths > 0 then
                return readyPaths[math.random(1, #readyPaths)]
            end
            -- return activePathGroup.Paths[math.random(1, #activePathGroup.Paths)]
        end
        return self.MapClass:GetRandomPath()
    end

    if batch and batch.Type == "Flying" then
        return random:NextInteger(14, 15)
    end

    local totalNodes = self:GetTotalNodes()
    local maxNodes = 4
    local paths = self.MapClass:GetPaths()
    local pathGroups = self.MapClass.PathGroups or {}

    local keys = {}
    for key in paths do
        if typeof(key) == "number" and not ExpeditionsInfo:IsPathGroup(pathGroups, key) and key ~= 14 and key ~= 15 then
            table.insert(keys, key)
        end
    end
    table.sort(keys)

    local total = #keys
    local unlocked = math.floor(3 + (totalNodes / maxNodes) * (total - 3))
    unlocked = math.clamp(unlocked, math.min(3, total), total)

    return keys[random:NextInteger(1, unlocked)]
end

-- Override GameClass.OnEnemyReachedBase to deal non-stock damage
function Expedition.OnEnemyReachedBase(self: Class, enemy: EnemyClass.Class, damage: number)
    local damage = damage or 0
    self:TakeBaseDamage(damage)
end

function Expedition.ConnectEnemyFinished(self: Class, enemy: EnemyClass.Class) end

-- Override GameClass.SpawnEnemy to connect to attacking
function Expedition.SpawnEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?): ExpeditionEnemy.Class
    local enemy = GameClass.SpawnEnemy(self, enemyInfo)
    if not enemy then
        return
    end

    for player, gamePlayer in self.GamePlayers do
        local yenPerEnemySpawn = self:GetExpeditionUpgradeModifier(gamePlayer.PlayerClass, { "YenPerEnemySpawn" })

        local farmCounter = 0

        for _, unit in gamePlayer:GetGameUnits() do
            local farmStat = unit:GetWaveIncome()

            if farmStat == 0 then
                continue
            end

            farmCounter += 1
        end

        if farmCounter > 0 and yenPerEnemySpawn > 0 then
            gamePlayer:AddYen(yenPerEnemySpawn)
        end
    end

    enemy.Maid:GiveTask(enemy.AttackBase:Connect(function(enemy: EnemyClass.Class, damage: number)
        self:OnEnemyReachedBase(enemy, damage)
    end))
    return enemy
end

-- Override GameClass.CreateEnemy to create ExpeditionEnemy instead
function Expedition.CreateEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?): EnemyClass.Class
    local playerClass = self:GetHostPlayerClass()
    local parameters = self:GetParameters()
    local enemyHealthBonus = self:GetExpeditionUpgradeModifier(playerClass, { "GeneralEnemyHealthBonus" }) or 0
    local bossHealthBonus = self:GetExpeditionUpgradeModifier(playerClass, { "GeneralBossHealthBonus" }) or 0
    local generalElementResistance = self:GetExpeditionUpgradeModifier(playerClass, { "GeneralElementResistance" }) or 0
    local generalArchetypeResistance = self:GetExpeditionUpgradeModifier(playerClass, { "GeneralArchetypeResistance" })
        or 0
    -- local hasActiveProject = playerClass:GetActiveProject() ~= nil

    local status = self:GetStatus()
    local difficultyLevel = parameters.DifficultyLevel
    local difficultyInfo = ExpeditionsInfo.DifficultyInfo[difficultyLevel]
    local preset = self.MapData.CheckpointPresets[status] or self.MapData.CheckpointPresets.Default or {}
    local isBoss = enemyInfo and string.find(enemyInfo.Type or "Basic 1", "Boss") ~= nil
    local enemyTypeInfo = self:GetEnemyInfoFromType(enemyInfo and enemyInfo.Type)

    local enemyType = enemyInfo.Type or "Basic 1"
    local displayName = enemyInfo.Name or self:GetEnemyNameFromType(enemyType)
    local modelName = enemyInfo.ModelName or self:GetModelNameFromType(enemyType)

    local presetOverrides = {}
    for key, value in preset do
        if key == "RandomSpeed" and not enemyInfo.Speed then
            local min, max = preset.RandomSpeed.Min, preset.RandomSpeed.Max
            local speed = random:NextNumber(min, max)
            presetOverrides.Speed = speed
            presetOverrides.WalkAnimationSpeed = speed / 2.4
            continue
        end

        if key == "Scale" and enemyInfo.Scale then
            continue
        end

        if key == "WalkAnimationName" and enemyInfo.WalkAnimationName then
            continue
        end

        presetOverrides[key] = value
    end

    if not enemyInfo.BypassScaling then
        enemyInfo = TableUtils.Merge(enemyInfo, presetOverrides)
    end

    local baseDamage = difficultyInfo.AttackDamage
    local baseRate = difficultyInfo.AttackRate
    return ExpeditionEnemy.new(TableUtils.Merge({
        ModelName = modelName,
        Name = displayName,

        EnemyHealthBonus = enemyHealthBonus,
        BossHealthBonus = bossHealthBonus,
        GeneralElementResistance = generalElementResistance,
        GeneralArchetypeResistance = generalArchetypeResistance,
        -- HasActiveProject = hasActiveProject,

        AttackDamage = enemyTypeInfo and enemyTypeInfo.AttackDamage or enemyInfo.AttackDamage or baseDamage,
        AttackRate = enemyTypeInfo and enemyTypeInfo.AttackRate or enemyInfo.AttackRate or baseRate,
        Modifiers = enemyTypeInfo and enemyTypeInfo.Modifiers or enemyInfo.Modifiers,

        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        GameClass = self,
        MapClass = self.MapClass,
        TimeManager = self.TimeManager
    }, enemyInfo) :: ExpeditionEnemy.EnemyInfo)
end

function Expedition.PromptSkipWaveVote(self: Class)
    local status = self:GetStatus()
    if status ~= "Defense" and status ~= "Elite" then
        return
    end

    return GameClass.PromptSkipWaveVote(self)
end

-- Adjust GetDifficultyScaling.
function Expedition.GetDifficultyScaling(self: Class): number
    local parameters = self:GetParameters()
    local difficultyIndex = parameters.DifficultyLevel
    local scaling = self.Scaling.Difficulty[difficultyIndex] or 1
    local status = self:GetStatus()

    if status == "Elite" then
        scaling *= (self.Scaling["EliteNodeScaling"][1] or 1)
    end

    return scaling
end

function Expedition.GetWaveScaling(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local totalNodes = self:GetTotalNodes()
    local jumpModifier = self.Scaling.WaveJump[1] + (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3]))

    local scalingFactor = math.pow(self.Scaling.WaveScaling[1], wave)
    local checkpointScalingFactor = math.pow(self.Scaling.CheckpointScaling[1], totalNodes)
    return jumpModifier * (scalingFactor * checkpointScalingFactor)
end

function Expedition._CreateGamePlayer(self: Class, player: Player): ExpeditionPlayer.Class
    local playerClass = PlayerClasses[player]
    local additionalStartingYen = self:GetExpeditionUpgradeModifier(playerClass, { "AdditionalStartingYen" }) or 0

    return ExpeditionPlayer.new(
        player,
        {
            StartingYen = self.Settings.StartingYen + additionalStartingYen,
            UnitManagement = not self:IsActive(),
            GameID = self.GameID,
            MapID = self.MapClass:GetMapID(),
            TimeManager = self.TimeManager,
            GameClass = self
        } :: ExpeditionPlayer.Parameters
    )
end

function Expedition.ResetPlayers(self: Class)
    for player, gamePlayer in self.GamePlayers do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        local additionalStartingYen = self:GetExpeditionUpgradeModifier(playerClass, { "AdditionalStartingYen" }) or 0
        gamePlayer:Reset({ StartingYen = self.Settings.StartingYen + additionalStartingYen })
    end
end

function Expedition.HasNextStage(self: Class)
    return false
end

function Expedition.UpdateMapData(self: Class)
    local parameters = self:GetParameters()
    self.MapData = Information.Maps:GetMapData(parameters.Gamemode, parameters.MapName)
    self.ActData = Information.Maps:GetActData(parameters.Gamemode, parameters.MapName, parameters.ActName)
    self:SetMaxWave(nil)
    self:UpdateScaling()
end

function Expedition.SaveCompletion(self: Class, isVictory: boolean) end

function Expedition.Next(self: Class) end
function Expedition.SetNextParameters(self: Class) end

function Expedition.IsRestartDisabled(self: Class, isVictory: boolean): boolean
    if self:IsTrunksEVO() then
        local host = self:GetAnyHost()
        if not host then
            return true
        end

        local playerClass = PlayerClasses[host]
        if not playerClass then
            return true
        end

        if playerClass:GetAssetAmount("TrunksEVOItem") < 1 then
            playerClass:SendWarning(`You don't have the required item to start again!`)
            return true
        end
    end
    return false
end

-- Requests
function Expedition.Request_OnNodeArrived(self: Class, player: Player, ...)
    if player ~= self:GetAnyHost() then
        return
    end
    if self.NodeState ~= "ActiveNode" then
        return
    end

    local currentNode = self:GetCurrentNode()
    local nodeType = currentNode and currentNode.Node or "Checkpoint"

    (self :: Class):PromptNodeTutorial(nodeType);
    (self :: Class):FireNodeHook("OnNodeArrived", ...)
end

-- Set the queue of nodes to path through.
function Expedition.Request_SetNodeQueue(self: Class, player: Player, queue: { number })
    if player ~= self:GetAnyHost() then
        return
    end

    if not queue or #queue <= 0 then
        self:ClearNodeQueue()
        return
    end

    if self:IsTrunksEVO() then
        return
    end

    local nodes = self:GetGridNodes()
    local currentNode = self:GetCurrentNode()
    for queueIndex, nodeIndex in queue do
        local node = nodes[nodeIndex]
        assert(node, `Player {player} sent an invalid node`)

        if queueIndex == 1 then
            -- Assume first node client sends is current node
            assert(ExpeditionsInfo:IsNodeEqual(currentNode, node), `First queued node must be current node`)
        else
            -- Verify all passed node indexes are connected
            local lastNodeIndex = queue[queueIndex - 1]
            local lastNode = nodes[lastNodeIndex]
            local isConnected = false

            for _, target in lastNode.Targets do
                if ExpeditionsInfo:IsNodeEqual(node, target) then
                    isConnected = true
                    break
                end
            end

            assert(isConnected, `Player {player} sent an invalid node`)
        end
    end

    local nodeLookup = ExpeditionsInfo:BuildNodeLookup(nodes)
    local currentIndex = table.find(nodes, currentNode) or 1
    local path = ExpeditionsInfo:GetPathToNode(nodes, nodeLookup, queue, currentIndex, #nodes)
    self:SetNodeQueue(path)
end

-- Encounter Options

const ENCOUNTER_MSG_ALREADY_CHOSE = "You've already made your choice."
const ENCOUNTER_MSG_CONFIRMED = "So be it."
const ENCOUNTER_MSG_DECLINED = "Perhaps another time."
const ENCOUNTER_MSG_INSUFFICIENT_YEN = "You don't have enough yen."
const ENCOUNTER_MSG_HOTBAR_FULL = "Your hotbar is full!"

local function ConfirmEncounterChoice(currentGame, encounterNode, player: Player, state): string?
    if state.Resolved then
        return ENCOUNTER_MSG_ALREADY_CHOSE
    end
    if not state.PendingBranchKey then
        return
    end

    local gamePlayer = currentGame.GamePlayers[player]
    if not gamePlayer then
        return
    end

    if state.PendingPrice and not gamePlayer:HasSufficientYen(state.PendingPrice) then
        gamePlayer.PlayerClass:SendWarning("You don't have enough yen!")
        return ENCOUNTER_MSG_INSUFFICIENT_YEN
    end

    state.Resolved = true

    if state.PendingPrice then
        gamePlayer:RemoveYen(state.PendingPrice)
    end

    local cleanup, failureMsg =
        EncounterResults:ApplyAll(currentGame, gamePlayer, state.PendingResult, state.PendingTargetNodeTypes)

    if failureMsg then
        state.Resolved = false

        if state.PendingPrice then
            gamePlayer:AddYen(state.PendingPrice)
        end
    elseif cleanup then
        currentGame.GameMaid:Add(cleanup)
    end

    if not failureMsg then
        encounterNode:TryComplete()
    end

    return failureMsg or ENCOUNTER_MSG_CONFIRMED
end

Nodes.ENCOUNTER_LEAVE:HandleRequest(function(player: Player, unitKey: string, branchKey: string): string?
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" or not currentGame:IsActive() then
        return
    end

    local encounterNode = currentGame.ActiveNodeHandler
    if not encounterNode or encounterNode.ActiveUnitKey ~= unitKey then
        return
    end

    local state = encounterNode:GetPlayerState(player)
    if state.Resolved then
        return ENCOUNTER_MSG_ALREADY_CHOSE
    end
    if state.PendingBranchKey ~= branchKey then
        return
    end

    state.Resolved = true
    encounterNode:TryComplete()

    return ENCOUNTER_MSG_DECLINED
end)

Nodes.ENCOUNTER_CONFIRM:HandleRequest(function(player: Player, unitKey: string, branchKey: string): string?
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" or not currentGame:IsActive() then
        return
    end

    local encounterNode = currentGame.ActiveNodeHandler
    if not encounterNode or encounterNode.ActiveUnitKey ~= unitKey then
        return
    end

    local state = encounterNode:GetPlayerState(player)
    local result = ConfirmEncounterChoice(currentGame, encounterNode, player, state)
    encounterNode:TryComplete()
    return result
end)

local function resolveEncounterAssetDisplay(token: string): string?
    if not Information:GetAsset(token) then
        return nil
    end
    return Information:GetAssetDisplayName(token)
end

Nodes.ENCOUNTER_CHOICE:HandleRequest(function(player: Player, unitKey: string, branchKey: string): string?
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" or not currentGame:IsActive() then
        return
    end

    local gamePlayer = currentGame.GamePlayers[player]
    if not gamePlayer then
        return
    end

    local encounterNode = currentGame.ActiveNodeHandler
    if not encounterNode or encounterNode.ActiveUnitKey ~= unitKey then
        return
    end

    local state = encounterNode:GetPlayerState(player)
    if state.Resolved then
        return ENCOUNTER_MSG_ALREADY_CHOSE
    end

    local data = ExpeditionsInfo:GetEncounterData(unitKey)

    if state.PendingBranchKey then
        if state.PendingBranchKey == branchKey then
            return state.PendingResultText
        end

        local pendingBranch = data[state.PendingBranchKey]
        local pendingLabel = pendingBranch and pendingBranch.Label or state.PendingBranchKey
        return `Uphold our agreement with {pendingLabel} or leave.`
    end

    local branch = data[branchKey]
    if not branch then
        return
    end

    local resultText: string?

    local pendingTargetNodeTypes: { string }?
    if branchKey == "Speak" then
        local outcome = branch.Outcomes[ExpeditionsInfo:RollWeighted(branch.Outcomes)]
        pendingTargetNodeTypes = outcome.TargetNodeTypes
        state.PendingResult = outcome.Result
        resultText = ExpeditionsInfo:FormatText(outcome.Description, outcome, resolveEncounterAssetDisplay)
    elseif branchKey == "Barter" then
        state.PendingResult = branch.Result
        state.PendingPrice = branch.Price
        pendingTargetNodeTypes = branch.TargetNodeTypes
        resultText = "Do you accept?"
    elseif branchKey == "Engage" then
        local bonus = 0

        if branch.BonusCondition then
            bonus = EncounterResults:EvaluateConditionBonus(currentGame, branch.BonusCondition)
        end

        if gamePlayer.NextRollBonus then
            bonus += gamePlayer.NextRollBonus
            gamePlayer.NextRollBonus = nil
        end

        local roll, success = ExpeditionsInfo:RollCheck(branch.DC, bonus)
        local outcome = success and branch.Success or branch.Fail

        Nodes.ENCOUNTER_DICE_ROLL:FireClient(player, roll, branch.DC, 20, bonus)

        state.PendingResult = outcome.Result
        pendingTargetNodeTypes = outcome.TargetNodeTypes

        resultText = ExpeditionsInfo:FormatText(outcome.Description, outcome, resolveEncounterAssetDisplay)
    else
        warn("Unknown branch key: ", branchKey, "returning")
        return
    end
    state.PendingTargetNodeTypes = pendingTargetNodeTypes

    state.PendingBranchKey = branchKey
    state.PendingResultText = resultText

    return resultText
end)

Nodes.SESSION_QUEST_INCREMENT_OBJECTIVE:IgnoreClient()
Nodes.SESSION_QUEST_INCREMENT_OBJECTIVE:Connect(function(
    player: Player,
    objectiveType: string,
    amount: number,
    contextData: {}?
)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return
    end

    local gamePlayer = currentGame.GamePlayers[player]
    if not gamePlayer then
        return
    end

    gamePlayer:IncrementSessionObjective(objectiveType, amount, contextData)
end)

Nodes.SESSION_QUEST_REFRESH_STATE_OBJECTIVE:IgnoreClient()
Nodes.SESSION_QUEST_REFRESH_STATE_OBJECTIVE:Connect(function(player: Player, objectiveType: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return
    end

    local gamePlayer = currentGame.GamePlayers[player]
    if not gamePlayer then
        return
    end

    gamePlayer:RefreshSessionStateObjective(objectiveType)
end)

-- Request when the client's payload has fully stopped, to sync to the server
function Expedition.Request_PayloadStopped(self: Class, player: Player, sectionCF: CFrame)
    if player ~= self:GetAnyHost() then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("RequestPayloadStopped", 1) then
        return
    end

    local status = self:GetStatus()
    self.CurrentSectionCF = sectionCF

    self.PayloadStopped:Fire()
    self:FireNodeHook("OnPayloadStopped", nil, sectionCF)

    -- Nodes.PAYLOAD_SYNC_POSITION:FireAllClients(sectionCF)
end

function Expedition.Request_PlaceUnit(self: Class, player: Player, helperId: string)
    if self:GetGamemode() ~= "Expedition" then
        local gamePlayer = self.GamePlayers[player]
        if gamePlayer then
            gamePlayer:WarnWrongPlacementGamemode("Expedition")
        end
        return
    end
    assert(typeof(helperId) == "string", `HelperId must be a string!`)

    local gamePlayer = self.GamePlayers[player]
    local helpers = self:GetHelpers()
    local helperData = helpers[helperId]
    if not helperData then
        return
    end

    if not ExpeditionsInfo.Helpers.List[helperData.Id] then
        return
    end

    local price = helperData.Price
    if not price or not gamePlayer:HasSufficientYen(price) then
        gamePlayer.PlayerClass:SendWarning(`You don't have enough Yen!`)
        return
    end
    print("request_placeunit", helperData, helperId)

    gamePlayer:StartHelperUnitPlacement(helperData, helperId)
end

function Expedition.Request_HireUnit(self: Class, player: Player, helperId: string)
    assert(typeof(helperId) == "string", `HelperId must be a string!`)
    if not self:IsActive() then
        return
    end

    local gamePlayer = self.GamePlayers[player]
    if not gamePlayer then
        return
    end

    local helpers = self:GetHelpers()
    local helperData = helpers[helperId]
    if not helperData then
        return
    end

    if not ExpeditionsInfo.Helpers.List[helperData.Id] then
        return
    end

    if not gamePlayer.PlayerClass:Debounce("HireUnit", 0.5) then
        gamePlayer.PlayerClass:SendWarning(`Please try again!`)
        return
    end

    local price = helperData.Price
    if gamePlayer.FreeNextHire then
        price = 0
    end

    if not price or not gamePlayer:HasSufficientYen(price) then
        gamePlayer.PlayerClass:SendWarning(`You don't have enough Yen!`)
        return
    end

    local unitData = gamePlayer:GetMockUnitData(helperData)
    local itemId, itemData = gamePlayer.HotbarClass:AddItem(unitData)

    if not itemId then
        gamePlayer.PlayerClass:SendWarning(`Your hotbar is full!`)
        return
    end

    gamePlayer:StartOnGameStartPassivesForUnit(itemId, unitData, itemId)

    local unitInfo = Information:GetAsset(unitData.Asset)
    local upgrade0Stats = unitInfo and unitInfo.UpgradeInfo[0]
    local isFarm = upgrade0Stats and ((upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0))

    if isFarm then
        local farmPriceReduction = self:GetExpeditionUpgradeModifier(gamePlayer.PlayerClass, { "FarmPriceReduction" })
            or 0
        local placementCost = gamePlayer:CalculateFarmCost(upgrade0Stats.Cost)
        local slotIndex = gamePlayer.HotbarClass:GetIndexFromAssetID(itemId)

        if not slotIndex then
            return
        end

        gamePlayer.HotbarClass.Replica:Set({ "Slots", tostring(slotIndex), "PlacementCost" }, placementCost)
        gamePlayer.HotbarClass.Replica:Set(
            { "Slots", tostring(slotIndex), "CostReduction" },
            1 - (farmPriceReduction / 100)
        )
    end

    gamePlayer.PlayerClass:IncrementQuestObjective("HireExpeditionUnit", 1, {})

    if gamePlayer.FreeNextHire then
        gamePlayer.FreeNextHire -= 1

        if gamePlayer.FreeNextHire <= 0 then
            gamePlayer.FreeNextHire = nil
        end

        gamePlayer.Replica:Set({ "FreeNextHire" }, gamePlayer.FreeNextHire)
    end

    gamePlayer:RemoveYen(price)
    self:FireNodeHook("DestroyNPC", "Checkpoint", helperId)
    self:RemoveHelper(helperId)
end

-- Continue onto next node selected.
function Expedition.Request_Continue(self: Class, player: Player)
    if not self:IsActive() then
        warn(self:IsActive())
        return
    end

    if player ~= self:GetAnyHost() then
        warn(self:GetAnyHost())
        local gamePlayer = self:GetGamePlayer(player)
        if gamePlayer and gamePlayer.PlayerClass then
            gamePlayer.PlayerClass:SendWarning(`Only the host can continue!`)
        end
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("RequestContinue", 1) then
        return
    end

    if self.NodeState ~= "AwaitingSelection" then
        warn(self.NodeState)
        return
    end
    if self:GetStatus() == "Travel" then
        return
    end

    local gamePlayer = (self :: GameClass.Class):GetGamePlayer(player)
    if gamePlayer and not gamePlayer.PlayerClass:Debounce("ContinueRequest", 0.5) then
        gamePlayer.PlayerClass:SendWarning("Please try again!")
        return
    end

    local queue = self:GetNodeQueue()
    if #queue <= 0 then
        if gamePlayer then
            gamePlayer.PlayerClass:SendWarning("Select a node on the map before continuing!")
        end
        return
    end

    local activeNode = self.ActiveNodeHandler

    if activeNode and activeNode.PlayerStates then
        for statePlayer, state in activeNode.PlayerStates do
            if not state.Resolved and state.PendingBranchKey then
                ConfirmEncounterChoice(self, activeNode, statePlayer, state)
            end
        end
    end

    self.NodeState = "ActiveNode"
    (self :: Class):SendNodeCompleted()
end

-- Extract rewards & end the game
function Expedition.Request_Extract(self: Class, player: Player)
    if not self:IsActive() or player ~= self:GetAnyHost() then
        warn("Game is not active or player is not the host", self:IsActive(), self:GetAnyHost())
        return
    end
    if self.NodeState ~= "AwaitingSelection" then
        warn("Node state is not AwaitingSelection, it is: ", self.NodeState)
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("RequestExtract", 1) then
        return
    end

    (self :: Class):Extract(player)
end

function Expedition.Request_Restart(self: Class, player: Player)
    if not self:IsRestartAllowed(player) then
        return
    end
    -- self:SendNodeCompleted()
    GameClass.Request_Restart(self, player)
end

return Expedition
