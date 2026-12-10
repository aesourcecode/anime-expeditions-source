local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    ResearchStats = require(Package.Components.Expeditions.ExpeditionBuilding.ResearchStats),
    ResearchUpgrades = require(Package.Components.Expeditions.ExpeditionBuilding.ResearchUpgrades),
    PageButton = require(Package.Components.Expeditions.ExpeditionBuilding.PageButton)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _selectedPage = scope:GetState("ExpeditionBuilding_Page", "Home")

    return {
        scope:ResearchStats(props),

        scope:PageButton(Utils.merge(props, {
            Size = UDim2.new(1, 0, 0, 160),
            Page = "UpgradeTree",
            LayoutOrder = 10,

            [OnEvent("Activated")] = function()
                Actions.ToggleMenu("ExpeditionUpgrades", true)
            end,

            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }))
        -- scope:PageButton(Utils.merge(props, { Size = UDim2.new(1, 0, 0, 160), Page =
        -- "ResearchProjects", LayoutOrder = 20,

        --  [OnEvent "Activated"] = function() selectedPage:set("ResearchProjects") end,

        --  [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill, }, })),
    }
end
