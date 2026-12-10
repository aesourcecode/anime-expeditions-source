local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local CutscenePlayerMapNode = Nodes.CUTSCENE_PLAYER_MAP
local CutsceneDirectory = ReplicatedStorage.Assets.Cutscenes
local isStudio = RunService:IsStudio()

local function HasCutscene(cutsceneId: string): boolean
    local cutscene = CutsceneDirectory:FindFirstChild(cutsceneId)
    if isStudio and not cutscene then
        cutscene = Nodes.DOWNLOAD_ASSET_FROM_NAME:InvokeSelf(cutsceneId, "Cutscenes")
    end
    return cutscene ~= nil
end

local function QueueCutscene(player: Player, cutsceneId: string, properties: {}, ...: any)
    if not HasCutscene(cutsceneId) then
        return
    end

    local playerClass = PlayerClasses[player] :: PlayerClasses.Class
    local queueObject = CutsceneUtil.NewCutsceneQueueObject(cutsceneId, properties)
    local currentQueue = CutscenePlayerMapNode:GetPlayerMap(player) :: CutsceneUtil.CutsceneQueue
    local properties = properties or {}

    if currentQueue == nil then
        warn(
            `There is no queue Player Map created yet for cutscene: {cutsceneId}! (Most likely due to player not loading in on time)`,
            debug.traceback()
        )
        return
    end

    CutscenePlayerMapNode:TableInsertPlayerMap(player, { "Queue" }, queueObject)

    Nodes.QUEUE_CUTSCENE_FINISHED:ConnectPlayerOnce(player, function()
        CutscenePlayerMapNode:TableRemovePlayerMap(
            player,
            { "Queue" },
            CutsceneUtil.GetQueuePositionFromQueueId(currentQueue, queueObject.QueueId)
        )
        Nodes.QUEUE_CUTSCENE_FINISHED:FireClient(player, queueObject.QueueId)
        if properties.OnFinished then
            properties.OnFinished(queueObject.QueueId)
        end
    end, function(queueId)
        if queueId ~= queueObject.QueueId then
            return false
        end
    end)
    return queueObject.QueueId
end

local function CancelCutsceneQueue(player: Player, queueId: string)
    Nodes.QUEUE_CUTSCENE_FINISHED:FireSelf(player, queueId)
end

-- Plays the specified asset's obtainment cutscene (if previously indexed)
local function RequestViewObtainmentCutscene(player: Player, assetId: string)
    local playerClass = PlayerClasses[player]
    local assetData = playerClass:GetAssetData("Unit", assetId)
    assert(assetData, `Player {player.Name} sent an invalid assetId {assetId}`)

    if not playerClass:Debounce("ViewObtainmentCutscene", 1) then
        return
    end

    local sceneId = Information.Evolutions:GetObtainmentCutsceneID(assetData.Asset, assetData.Shiny)
    assert(sceneId, `Asset {assetData.Asset} doesn't have an obtainment cutscene`)

    QueueCutscene(player, sceneId, { Asset = assetData.Asset, Data = assetData })
end

Nodes.QUEUE_CUTSCENE:IgnoreClient()
Nodes.QUEUE_CUTSCENE:Connect(QueueCutscene)

Nodes.QUEUE_CUTSCENE_CANCEL:IgnoreClient()
Nodes.QUEUE_CUTSCENE_CANCEL:Connect(CancelCutsceneQueue)

Nodes.HAS_CUTSCENE:IgnoreClient()
Nodes.HAS_CUTSCENE:Connect(HasCutscene)

Nodes.REQUEST_VIEW_OBTAINMENT_CUTSCENE:Connect(RequestViewObtainmentCutscene)

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
    CutscenePlayerMapNode:NewPlayerMap(player, { Queue = {} })
end)
