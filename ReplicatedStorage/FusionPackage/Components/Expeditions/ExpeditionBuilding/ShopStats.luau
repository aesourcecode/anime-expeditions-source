local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStroke = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    RestockTimer = require(Package.Components.Shop.RestockTimer)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Title = "Shop Stats",
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates

    local _osTime = scope:ServerTime()
    local shopStates = scope:ShopDataProcessor({
        DataKey = "ExpeditionShop"
    })

    -- Styling
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Title,
                TextSize = 20,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:DarkGrayBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    UnlockedUpgrades = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:BlackBlock({
                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 4),
                                        PaddingRight = UDim.new(0, 4),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Search
                                    })
                                }
                            }),
                            scope:RestockTimer({
                                Size = UDim2.new(1, 0, 0, 12),
                                Gradient = gradient,
                                RestockTime = shopStates.RestockTime,
                                HorizontalPadding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                }
            })
        }
    }))
end
