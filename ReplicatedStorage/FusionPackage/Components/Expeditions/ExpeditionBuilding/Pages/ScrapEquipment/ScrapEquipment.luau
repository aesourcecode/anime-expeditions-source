local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Block = require(Package.Components.Base.Block),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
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

    local filters = scope:Value({})
    local searchText = scope:Value("")
    local selectedId = scope:Value()
    local hasSelection = scope:IsValid(selectedId)

    local equipmentStates = scope:EquipmentProcessor({
        ID = selectedId
    })
    local cannotScrap = scope:Or(scope:Not(hasSelection), equipmentStates.Locked, equipmentStates.Equipped)

    -- Styling
    local gradient = buildingStates.Gradient

    -- Functions
    local function onScrapEquipment()
        local equipmentId = peek(selectedId)
        Actions.ExpeditionBuilding_ScrapEquipment({ equipmentId })
    end

    return {
        scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:Block({
                            Size = UDim2.new(1, 0, 0, 44),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:TextBox({
                                    Size = UDim2.fromOffset(0, 44),
                                    Text = searchText,
                                    TextSize = 20,
                                    Icon = Images.Icons_26px.Search
                                }),
                                scope:FilterButton({
                                    Size = UDim2.fromScale(1, 1),
                                    Filters = filters,
                                    FilterType = "Equipment",
                                    Gradient = gradient,
                                    HideText = true,
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.None
                                        },
                                        scope:New "UIAspectRatioConstraint" {}
                                    }
                                })
                            }
                        }),
                        scope:DarkGrayVirtualGrid({
                            BackgroundTransparency = 1,
                            AssetType = "Equipment",
                            SlotSize = 116,
                            ItemHeight = 116,
                            ItemWidth = 116,
                            ItemPadding = 10,
                            Filters = filters,
                            SearchText = searchText,
                            Selection = selectedId,
                            LayoutOrder = 10,

                            ScrollingFrameConstructor = Components.AssetGrid,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                scope:Block({
                    Size = UDim2.new(0, 400, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:EquipmentPreview({
                            Size = UDim2.fromScale(1, 1),
                            ID = selectedId,
                            Gradient = gradient,
                            HideActions = true,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:BuyButton({
                            Size = UDim2.new(1, 0, 0, 64),
                            BuyText = scope:Computed(function(use)
                                if not use(hasSelection) then
                                    return "Select Equipment"
                                end
                                if use(equipmentStates.Locked) then
                                    return "Locked Equipment"
                                end
                                if use(equipmentStates.Equipped) then
                                    return "Equipped Equipment"
                                end
                                return "Scrap Equipment"
                            end),
                            Currency = "SpriteGrey",
                            Price = 1,
                            CurrencyAmount = scope:Switch(cannotScrap)({
                                [false] = 1,
                                [true] = 0
                            }),
                            TextSize = 24,
                            Gradient = Colors.Gradients.Yellow,
                            Disabled = cannotScrap,
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = onScrapEquipment
                        })
                    }
                })
            }
        })
    }
end
