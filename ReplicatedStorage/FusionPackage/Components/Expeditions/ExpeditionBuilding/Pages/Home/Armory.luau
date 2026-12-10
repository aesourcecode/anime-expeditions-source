local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    Block = require(Package.Components.Base.Block),
    PageButton = require(Package.Components.Expeditions.ExpeditionBuilding.PageButton)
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
    local selectedPage = scope:GetState("ExpeditionBuilding_Page", "Home")

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 8),

        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            scope:ForPairs(
                { "RerollEquipment", "ForgeEquipment", "ScrapEquipment" },
                function(use, scope: typeof(scope), index: number, page: string)
                    return index,
                        scope:PageButton({
                            Size = UDim2.fromScale(1, 0),
                            Page = page,
                            BuildingStates = buildingStates,
                            RequiredUpgrade = scope:KeyOf(buildingStates.Info, "Functions", page, "RequiredUpgrade"),
                            LayoutOrder = index,

                            [OnEvent("Activated")] = function()
                                selectedPage:set(page)
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                end
            )
        }
    })
end
