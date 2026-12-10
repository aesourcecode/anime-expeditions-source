local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = {
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local queueData = scope:Computed(function(use)
        local Events = peek(Shared.Events)
        local GoldenHourEvent = peek(Events.GoldenHourEvent)
        local osTime = use(osTime)
        return GoldenHourEvent:GetBoostedQueueData(osTime)
    end)

    local canReceiveRewards = scope:Computed(function(use)
        local Events = peek(Shared.Events)
        local GoldenHourEvent = peek(Events.GoldenHourEvent)
        local playerData = peek(Dependencies.PlayerData)
        local osTime = peek(osTime)
        return GoldenHourEvent:CanPlayerReceiveRewards(playerData, osTime)
    end)
    local rewards = scope:TKeyOf(Shared.Events, { "GoldenHourEvent", "LootTable" }, {})
    local displayRewards = scope:Computed(function(use)
        local canReceiveRewards = use(canReceiveRewards)
        local rewards = use(rewards)
        if canReceiveRewards then
            return rewards
        end

        local output = table.clone(rewards)
        for _, rewardEntry in output do
            rewardEntry.Claimed = true
        end
        return output
    end)

    local mapStates = scope:MapProcessor(queueData)
    return Utils.merge(mapStates, {
        Difficulties = { "Hard" },

        Rewards = displayRewards
    })
end

export type State = typeof(processor())
return processor
