local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local FishingRodInfo = Dependencies.Information.FishingRodInfo
local Components = {
    EventProcessor = require(Package.Components.Processors.Event)
}

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local eventStates = scope:EventProcessor({ EventId = "SummerFishingEvent" }) -- Summer2026Event

    local rank = scope:TKeyOf(eventStates.PlayerData, { "Rank" }, 1)
    local rankInfo = scope:KeyOf(FishingRodInfo.FishingRanks.Ranks, rank)

    local fishingRodInventory = scope:TKeyOf(Dependencies.PlayerData, { "FishingRodData" }, {})
    local equippedRodId = scope:Computed(function(use)
        local fishingRodInventory = use(fishingRodInventory)

        for assetId, assetData in fishingRodInventory do
            if assetData.Equipped then
                return assetData.Asset
            end
        end
    end)

    return Utils.merge(eventStates, {
        Rank = rank,
        RankInfo = rankInfo,

        Exp = scope:TKeyOf(eventStates.PlayerData, { "Exp" }, 0),
        Title = scope:TKeyOf(rankInfo, { "Title" }),
        RankDisplayName = scope:Computed(function(use)
            local rank = use(rank)
            return FishingRodInfo.FishingRanks:GetRankDisplayName(rank)
        end),
        MaxExp = scope:Computed(function(use)
            local rank = use(rank)
            return FishingRodInfo.FishingRanks:GetMaxExpForRank(rank)
        end),
        EventBoost = scope:Computed(function(use)
            local rank = use(rank)
            return FishingRodInfo.FishingRanks:GetEventBoostFromRank(rank)
        end),

        FishingRodInventory = fishingRodInventory,
        EquippedRodID = equippedRodId,
        BattlepassKey = "SummerFishingEvent"
    })
end

export type State = typeof(processor())
return processor
