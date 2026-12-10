local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RequirementsProcessor = require(Package.Components.Processors.Requirements),
    BuildingPreview = require(Package.Components.Expeditions.ExpeditionBuilding.BuildingPreview),
    UpgradeRequirements = require(Package.Components.Expeditions.ExpeditionBuilding.UpgradeRequirements)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = props.BuildingStates
    local requirementStates = scope:RequirementsProcessor({
        Requirements = scope:Fallback(scope:KeyOf(buildingStates.NextUpgradeInfo, "Cost"), {})
    })

    local requiredBuildings = scope:KeyOf(buildingStates.NextUpgradeInfo, "RequiredBuildings")
    local expeditionBuildingData = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Buildings")
    local hasRequiredBuildings = scope:Computed(function(use, scope: typeof(scope))
        local expeditionBuildingData = use(expeditionBuildingData) or {}
        local requiredBuildings = use(requiredBuildings) or {}

        for buildingName, requiredUpgrade in requiredBuildings do
            local buildingData = expeditionBuildingData[buildingName] or {}
            local upgrade = buildingData.Upgrade or 0

            if upgrade < requiredUpgrade then
                return false
            end
        end
        return true
    end)
    local isUpgradeAllowed = scope:And(requirementStates.HasSufficient, hasRequiredBuildings)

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

    -- Functions
    local function onConstructBuilding()
        Actions.ExpeditionBuilding_Construct(peek(buildingStates.Building))
    end

    return {
        content,

        scope:BuildingPreview(Utils.merge(props, {
            LayoutOrder = 10,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }
        })),
        scope:UpgradeRequirements(Utils.merge(props, {
            RequirementStates = requirementStates,
            HasRequiredBuildings = hasRequiredBuildings,
            LayoutOrder = 50
        })),

        scope:PrimaryButton({
            Size = UDim2.new(1, 0, 0, 64),
            Text = scope:Switch(isUpgradeAllowed)({
                [false] = "Requirements Not Met",
                [true] = "Construct Building"
            }),
            TextSize = 24,
            Gradient = Colors.Gradients.Green,
            Disabled = scope:Not(isUpgradeAllowed),
            LayoutOrder = 100,

            [OnEvent("Activated")] = onConstructBuilding
        })
    }
end
