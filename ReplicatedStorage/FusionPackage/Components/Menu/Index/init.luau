local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
}
local Pages = {
    Unit = require(Package.Components.Menu.Index.Pages.Unit),
    Enemy = require(Package.Components.Menu.Index.Pages.Enemy),
    Equipment = require(Package.Components.Menu.Index.Pages.Equipment)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedCategory = scope:GetState("Index_SelectedCategory", "Unit")
    local searchText = scope:GetState("Index_SearchText")

    local pageConstructor = scope:KeyOf(Pages, selectedCategory)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.Index

    return scope:Menu({
        Size = Constants.Size.Menu,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Index",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Index")
        end,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:TextBox({
                    Size = UDim2.fromOffset(0, 44),
                    Text = searchText,
                    TextSize = 20,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                })
            }
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = {
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    ZIndex = 50,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 6),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        Categories = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:ForPairs(
                                    { "Unit", "Enemy", "Equipment" },
                                    function(use, scope: typeof(scope), index: number, category: string)
                                        local selectedGradient = scope:Switch(selectedCategory)({
                                            Default = Colors.Gradients.Grey,
                                            [category] = gradient
                                        })

                                        return index,
                                            scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                Text = category,
                                                TextSize = 22,
                                                Gradient = selectedGradient,
                                                LayoutOrder = 10,

                                                [OnEvent("Activated")] = function()
                                                    selectedCategory:set(category)
                                                end
                                            })
                                    end
                                )
                            }
                        })
                    }
                }),
                Content = scope:Computed(function(use, scope: typeof(scope))
                    local pageConstructor = use(pageConstructor)
                    if not pageConstructor then
                        return
                    end

                    local success, result = pcall(
                        pageConstructor,
                        scope,
                        Utils.merge(props, {
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    )
                    if success then
                        return result
                    else
                        warn(result)
                    end
                end)
            }
        })
    })
end
