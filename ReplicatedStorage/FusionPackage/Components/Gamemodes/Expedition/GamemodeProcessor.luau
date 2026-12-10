local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    ExpeditionUpgradeModifier = require(Package.Components.Processors.Expeditions.ExpeditionUpgradeModifier)
}

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Expedition
    local level = scope:KeyOf(Dependencies.MapState, "Level")
    local exp = scope:KeyOf(Dependencies.MapState, "Exp")
    local speed = scope:KeyOf(Dependencies.MapState, "Speed")
    local speedRecord = scope:KeyOf(Dependencies.MapState, "SpeedRecord")
    local payloadStartTime = scope:KeyOf(Dependencies.MapState, "PayloadStartTime")

    local nodes = scope:KeyOf(Dependencies.GameState, "GridNodes")
    local nodeQueue = scope:KeyOf(Dependencies.GameState, "NodeQueue")
    local currentNode = scope:KeyOf(Dependencies.GameState, "CurrentNode")
    local currentNodeType = scope:KeyOf(currentNode, "Node")
    local currentIndex = scope:KeyOf(currentNode, "X")

    local totalNodes = scope:KeyOf(Dependencies.GameState, "TotalNodes")
    local _checkpointStartTime = scope:KeyOf(Dependencies.GameState, "CheckpointStartTime")
    local maxCheckpoints = scope:KeyOf(Dependencies.GameState, "MaxCheckpoints")
    local upgrades = scope:KeyOf(Dependencies.GameState, "Cards")
    local status = scope:KeyOf(Dependencies.GameState, "Status")

    -- Payload
    local map = scope:ChildOf(workspace, "Map")
    local payloadModel = scope:ChildOf(map, "PayloadModel")

    local timeUntilCheckpoint = scope:Computed(function(use, scope)
        local cards = use(upgrades) or {}
        return Dependencies.Information.Expeditions:GetBaseCheckpointTime(cards)
    end)
    local setCounts = scope:Computed(function(use, scope)
        local cards = use(upgrades) or {}
        local keys = Utils.Table.Keys(cards)
        return Dependencies.Information.GameUpgradesInfo:GetSetsAmount(keys)
    end)

    local gameBuffs = scope:KeyOf(Dependencies.GameState, "Buffs")
    local bonusMatchRewards = scope:Computed(function(use)
        local playerBuffs = {}
        for _, buffData in use(gameBuffs) or {} do
            if not buffData.Player or buffData.Player == Players.LocalPlayer then
                table.insert(playerBuffs, buffData)
            end
        end
        return Dependencies.StatUtils:GetCalculatedStat("BonusMatchRewards", nil, {
            Buffs = playerBuffs
        })
    end)

    local unitExpBonus = scope:ExpeditionUpgradeModifier({ "UnitExpBonus" })
    local expeditionCurrencyBonus = scope:ExpeditionUpgradeModifier({ "ExpeditionCurrencyBonus" })
    local rewardMultipliers = scope:Computed(function(use)
        local output = {
            BonusMatchRewards = use(bonusMatchRewards),
            UnitExpBonus = use(unitExpBonus)
        }

        local maxHealth = use(Shared.GameStates.MaxBaseHealth) or 1
        local baseHealth = use(Shared.GameStates.BaseHealth) or 0
        if baseHealth >= maxHealth then
            output.ExpeditionCurrencyBonus = use(expeditionCurrencyBonus)
        end
        return output
    end)

    local gameParameters = scope:KeyOf(Dependencies.GameState, "Parameters")
    local rewardPreview = scope:Computed(function(use, scope)
        local gameParameters = use(gameParameters) or {}
        local totalNodes = use(totalNodes) or 0
        local rewardMultipliers = use(rewardMultipliers)
        return Dependencies.Information.Expeditions:GetRewards(gameParameters, totalNodes, rewardMultipliers, nil, true)
    end)

    return Utils.merge(Shared.GameStates, {
        Level = level,
        Exp = exp,
        Upgrades = upgrades,
        Speed = speed,
        SpeedRecord = speedRecord,
        PayloadStartTime = payloadStartTime,

        Nodes = nodes,
        NodeQueue = nodeQueue,
        CurrentNode = currentNode,
        CurrentNodeType = currentNodeType,
        CurrentIndex = currentIndex,

        TotalNodes = totalNodes,
        MaxCheckpoints = maxCheckpoints,
        Status = status,
        PayloadModel = payloadModel,
        RewardPreview = rewardPreview,

        TimeUntilCheckpoint = timeUntilCheckpoint,
        SetCounts = setCounts
    })
end

export type State = typeof(processor())
return processor
