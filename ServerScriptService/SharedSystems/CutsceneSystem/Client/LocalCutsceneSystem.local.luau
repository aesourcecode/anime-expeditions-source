local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)
local Effect = require(ReplicatedStorage.Nodes.Schema.Effect)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage.Nodes)
local Shared = require(ReplicatedStorage.FusionPackage.Shared)
local SkipCutsceneButton = require(ReplicatedStorage.FusionPackage.Components.HUD.SkipCutsceneButton)
local Utils = require(ReplicatedStorage.Shared.Utils)
local CutsceneDirectory = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Cutscenes")
local Children = Fusion.Children

task.spawn(function()
    local summonCutscene = CutsceneDirectory:WaitForChild("SummonCutscene", 10)
    if not summonCutscene then
        return
    end
    game:GetService("ContentProvider"):PreloadAsync(summonCutscene:GetDescendants())
end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local CutscenePlayerMapNode = Nodes.CUTSCENE_PLAYER_MAP
local CutsceneActiveNode = Nodes.CUTSCENE_ACTIVE

local CurrentCutsceneMap: CutsceneUtil.CutsceneQueue
local Schema = Nodes.CUTSCENE_SCHEMA:Schema()
local disableMovementCleanup

local function NextInQueue()
    Schema:CancelEffect("CurrentCutscene")

    local nextQueueObject = CutsceneUtil.GetNextQueueObject(CurrentCutsceneMap)
    if nextQueueObject == nil then
        CutsceneActiveNode:Set(false)
        return
    end
    CutsceneActiveNode:Set(true)
    Schema:RunEffect("CurrentCutscene", nextQueueObject)
end

Schema:HandleEffect("CurrentCutscene", function(effect, nextQueueObject)
    local mockProperties = nextQueueObject.Properties or { CanSkip = true }
    local canSkipFromProperties = if mockProperties.CanSkip ~= nil then mockProperties.CanSkip else true

    -- Keep the queue acknowledgement alive when playback is skipped.
    local scope = Fusion.scoped(Fusion)
    local playbackEffect = effect:Add(Effect.new())
    local canSkip = scope:Value(canSkipFromProperties)
    local isCurrent = true
    local finishRequested = false

    effect:Add(function()
        isCurrent = false
        scope:doCleanup()
    end)

    -- Callbacks
    local function finishCutscene(skipPlayback: boolean)
        if not isCurrent or finishRequested then
            return
        end

        finishRequested = true
        canSkip:set(false)
        if skipPlayback then
            playbackEffect:Destroy()
        end

        Nodes.QUEUE_CUTSCENE_FINISHED:FireServer(nextQueueObject.QueueId)
    end

    effect:Add(Nodes.QUEUE_CUTSCENE_FINISHED:Connect(function(queueId)
        if not isCurrent or queueId ~= nextQueueObject.QueueId then
            return
        end

        isCurrent = false
        task.defer(NextInQueue)
    end))

    -- Cutscene controls stay visible when a scene hides the normal HUD.
    local screenGui = scope:New "ScreenGui" {
        Name = "CutsceneControls",
        DisplayOrder = 10001,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

        [Children] = SkipCutsceneButton(scope, {
            Visible = canSkip,
            OnSkip = function()
                finishCutscene(true)
            end
        })
    }
    screenGui:AddTag("AlwaysEnabled")
    screenGui.Parent = playerGui

    -- Register the playback thread before it can create any scene effects.
    playbackEffect:Add(task.defer(function()
        local cutsceneModule = CutsceneDirectory:FindFirstChild(nextQueueObject.SceneId)
        local succ, err = pcall(function()
            local call = require(cutsceneModule)
            call(playbackEffect, nextQueueObject.Properties or {})
        end)
        if not succ then
            warn("Error in cutscene: " .. nextQueueObject.SceneId .. ": " .. tostring(err))
        end

        finishCutscene(false)
    end))
end)

CutsceneActiveNode.Signal:Connect(function(isActive: boolean)
    if disableMovementCleanup then
        disableMovementCleanup()
        disableMovementCleanup = nil
    end
    if isActive then
        disableMovementCleanup = Utils:DisableMovement()
    end
end)

CutscenePlayerMapNode:ConnectNewPlayerMap(function(cutsceneMap)
    CurrentCutsceneMap = cutsceneMap
    NextInQueue()
end)
CutscenePlayerMapNode:ConnectPlayerMap({}, function()
    if not CutsceneActiveNode:Get() then
        NextInQueue()
    end
end, "EntireMap")

if CutscenePlayerMapNode:GetPlayerMap() then
    CurrentCutsceneMap = CutscenePlayerMapNode:GetPlayerMap()
    NextInQueue()
end

Shared.Scope:BindAction("RequestViewObtainmentCutscene", function(...)
    Nodes.REQUEST_VIEW_OBTAINMENT_CUTSCENE:FireServer(...)
end)
