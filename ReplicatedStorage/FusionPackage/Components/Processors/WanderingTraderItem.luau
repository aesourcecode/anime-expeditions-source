-- Wandering Trader item states: the normal shop item states, with unit slots reading as
-- shards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning) :: any
local Components = {
    ShopItemProcessor = ShopItemProcessor
}

return function(scope: Fusion.Scope, props: ShopItemProcessor.Properties): any
    local scope = innerScope(scope, Fusion, State, Components)
    local itemStates = scope:ShopItemProcessor(props)

    -- Shards (unit slots carry Unit + ShardsNeeded; buying always grants the evolved,
    -- never shiny unit)
    local unit = scope:KeyOf(props.Info, "Unit")
    local shardsNeeded = scope:KeyOf(props.Info, "ShardsNeeded")
    local ownedShards = scope:Computed(function(use)
        local unitName = use(unit)
        if not unitName then
            return 0
        end
        local playerData = use(Dependencies.PlayerData) or {}
        local eventData = playerData.EventData or {}
        local traderData = eventData.WanderingTrader or {}
        local shards = traderData.Shards or {}
        return shards[unitName] or 0
    end)

    return Utils.merge(itemStates, {
        -- Big gem buys always open the confirmation, even when only one is affordable
        AlwaysConfirm = scope:Computed(function(use)
            local threshold = Tuning.Config.ConfirmPriceAtLeast or 5000
            return use(itemStates.Currency) == "Gem" and (use(itemStates.Price) or 0) >= threshold
        end),
        DisplayName = scope:Computed(function(use)
            local displayName = use(itemStates.DisplayName) or ""
            if use(unit) then
                return `{displayName} Shard`
            end
            return displayName
        end),
        Description = scope:Computed(function(use)
            if use(unit) then
                return `{use(ownedShards)}/{use(shardsNeeded) or 0} Shards Owned`
            end
            return use(itemStates.Description)
        end)
    })
end
