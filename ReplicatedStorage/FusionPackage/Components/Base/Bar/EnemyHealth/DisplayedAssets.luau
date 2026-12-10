local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameEnemyProcessor = require(Package.Components.Processors.GameEnemy)
local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    EnemyStates: GameEnemyProcessor.State,
    LayoutOrder: number?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(48, 48),
    Asset = "BattlepassEXP",
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local enemyStates: GameEnemyProcessor.State = props.EnemyStates
    local displayedAssets = enemyStates.DisplayedAssets
    local sortedAssets = scope:OrderedKeys(displayedAssets)
    local hasBattlepassEXP = scope:IsValid(enemyStates.BattlepassEXP)

    return {
        BattlepassEXP = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasBattlepassEXP) then
                return
            end

            return scope:AssetIcon({
                Size = props.Size,
                Asset = enemyStates.BattlepassEXP,
                LayoutOrder = props.LayoutOrder
            })
        end),
        Assets = scope:ForPairs(scope:StableKeys(sortedAssets), function(use, scope: typeof(scope), index: number)
            local asset = scope:KeyOf(sortedAssets, index)

            return index,
                scope:AssetIcon({
                    Size = props.Size,
                    Asset = asset,
                    LayoutOrder = props.LayoutOrder + index
                })
        end)
    }
end
