local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    CardSelectorProcessor = require(Package.Components.Processors.CardSelector)
}

local function processor(scope: Fusion.Scope, data: Fusion.UsedAs<{}>)
    local scope = innerScope(scope, Fusion, State, Components)

    local enemyName = scope:KeyOf(data, "DisplayModel")
    local enemyStates = scope:EnemyProcessor({
        Asset = enemyName
    })

    -- Stats
    local cardStates = scope:CardSelectorProcessor()
    local cardStats = scope:Computed(function(use, scope: typeof(scope))
        local cards = use(cardStates.Cards) or {}
        local output = {}

        for _, card in cards do
            local modifiers = card.Modifiers or {}

            for stat, value in modifiers do
                local currentValue = output[stat] or 0
                output[stat] = currentValue + value
            end
        end
        return output
    end)

    return Utils.merge(enemyStates, {
        DisplayModel = enemyName,
        Variant = scope:KeyOf(data, "Variant"),
        PlacementCost = scope:KeyOf(data, "PlacementCost"),
        Types = scope:KeyOf(data, "Types"),
        Modifiers = scope:KeyOf(data, "Modifiers"),
        Disabled = scope:KeyOf(data, "Disabled"),

        Stats = cardStats,
        Health = scope:KeyOf(cardStats, "Health"),
        Shield = scope:KeyOf(cardStats, "Shield"),
        Speed = scope:KeyOf(cardStats, "Speed")
    })
end

export type State = typeof(processor())
return processor
