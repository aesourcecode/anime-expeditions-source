-- Wandering Trader item states (5.0 preview). The normal shop item states, with unit
-- slots reading as shards.
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    ShopItemProcessor = ShopItemProcessor
}

const ALWAYS_CONFIRM_PRICE = 5000

return function(scope: Fusion.Scope, props: ShopItemProcessor.Properties): any
    local scope = innerScope(scope, Fusion, State, Components)
    local itemStates = scope:ShopItemProcessor(props)

    -- Shard slots carry { Owned, Needed }; buying always grants the evolved, never shiny
    -- unit.
    local shards = scope:KeyOf(props.Info, "Shards")

    return Utils.merge(itemStates, {
        -- Gem buys of 5,000+ always open the confirmation, even when only one is
        -- affordable
        AlwaysConfirm = scope:Computed(function(use)
            return use(itemStates.Currency) == "Gem" and (use(itemStates.Price) or 0) >= ALWAYS_CONFIRM_PRICE
        end),
        DisplayName = scope:Computed(function(use)
            local displayName = use(itemStates.DisplayName) or ""
            if use(shards) then
                return `{displayName} Shard`
            end
            return displayName
        end),
        Description = scope:Computed(function(use)
            local shards = use(shards)
            if shards then
                return `{shards.Owned}/{shards.Needed} Shards Owned`
            end
            return use(itemStates.Description)
        end)
    })
end
