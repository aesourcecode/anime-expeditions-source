local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    ShopStats = require(Package.Components.Expeditions.ExpeditionBuilding.ShopStats),
    PageButton = require(Package.Components.Expeditions.ExpeditionBuilding.PageButton),
    ExpeditionShop = require(Package.Components.Expeditions.ExpeditionShop)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local function promptExpeditionShop()
        scope:ExpeditionShop({})
    end

    return {
        scope:ShopStats(props),

        scope:PageButton(Utils.merge(props, {
            Size = UDim2.fromScale(1, 1),
            Page = "ExpeditionShop",
            LayoutOrder = 10,

            [OnEvent("Activated")] = promptExpeditionShop,

            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }))
    }
end
