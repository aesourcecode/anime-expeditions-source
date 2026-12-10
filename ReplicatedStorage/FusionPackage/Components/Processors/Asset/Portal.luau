local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals
local localPlayer = Players.LocalPlayer

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    PassiveProcessor = require(Package.Components.Processors.Passive),
    AbilityProcessor = require(Package.Components.Processors.Ability)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    IsHost: Fusion.UsedAs<boolean>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local isHost = if props.IsHost == nil then true else props.IsHost
    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Portal"
        }))

    -- Tier
    local portalTier = scope:TKeyOf(assetStates.Data, { "Tier" }, 1)
    local rarity = scope:Computed(function(use)
        local baseRarity = use(assetStates.Rarity)

        -- For Rare portals, determine rarity based on portal tier
        if baseRarity == "Rare" then
            local portalTier = use(portalTier)
            local tierRarity = Portals.TierRarities[portalTier] or baseRarity
            return tierRarity
        end
        return baseRarity
    end)

    -- Map
    local queueData = scope:Computed(function(use)
        local assetData = use(assetStates.Data)
        if not assetData then
            return
        end

        local assetId = use(assetStates.ID)
        return Portals:GetQueueData(assetId, assetData, localPlayer.UserId)
    end)
    local baseRewards = scope:Computed(function(use)
        local assetData = use(assetStates.Data) or {}
        local queueData = use(queueData) or {}
        -- local isHost = use(isHost)

        local rewards = Dependencies.Information.StageDrops:GetDisplayedDrops({
            Gamemode = queueData.Gamemode,
            MapName = assetData.Asset,
            ActName = tostring(assetData.Tier),
            Difficulty = queueData.Difficulty
        }, {
            -- IsHost = isHost,
        })
        return Portals:GetDisplayRewards(assetData, rewards)
    end)
    local augmentedRewards = scope:Computed(function(use)
        local assetData = use(assetStates.Data) or {}
        local baseRewards = use(baseRewards) or {}
        return Portals:GetAugmentedRewards(assetData, baseRewards)
    end)
    local isAugmentable = scope:Computed(function(use)
        local baseRewards = use(baseRewards) or {}
        return Portals:HasAugmentableRewards(baseRewards)
    end)

    return Utils.merge(assetStates, {
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.White),
        Rarity = rarity,

        Tier = portalTier,
        QueueData = queueData,
        BaseRewards = baseRewards,
        Rewards = augmentedRewards,
        IsAugmentable = isAugmentable
    })
end

export type State = typeof(processor())
return processor
