local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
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
            PreviewNext = true
        }))
    }
end
