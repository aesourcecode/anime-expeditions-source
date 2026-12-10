local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = props.BuildingStates
    local constructorModule =
        scope:Fallback(scope:ChildOf(script, buildingStates.Building), scope:ChildOf(script, buildingStates.Type))
    local content = scope:Computed(function(use, scope: typeof(scope))
        local constructorModule = use(constructorModule)
        if not constructorModule then
            return
        end

        local success, result = pcall(require, constructorModule)
        if not success then
            warn(result)
            return
        end

        local constructor = result
        local success, result = pcall(constructor, scope, props)
        if success then
            return result
        else
            warn(result)
        end
    end)

    return content
end
