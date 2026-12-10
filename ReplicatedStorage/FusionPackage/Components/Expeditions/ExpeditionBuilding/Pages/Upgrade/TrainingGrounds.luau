local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    BuildingStats = require(Package.Components.Expeditions.ExpeditionBuilding.BuildingStats),
    UpgradeAdditions = require(Package.Components.Expeditions.ExpeditionBuilding.UpgradeAdditions)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        scope:BuildingStats(Utils.merge(props, {
            Title = "Upgrade Stats",
            PreviewNext = true
        })),
        scope:UpgradeAdditions(Utils.merge(props, {
            LayoutOrder = 10,

            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }))
    }
end
