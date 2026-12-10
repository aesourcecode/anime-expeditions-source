local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    Offset = require(Package.Components.Base.Offset),
    ProductButton = require(Package.Components.Menu.Store.ProductButton),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 280,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            local layoutItem = scope:KeyOf(props.Layout, index)
            local productStates = scope:ProductProcessor({
                Asset = scope:KeyOf(layoutItem, "Value")
            })
            local primaryModel = scope:KeyOf(productStates.ModelRewards, 1)
            local _hasModel = scope:IsValid(primaryModel)

            -- Styling
            local intro = scope:Intro(12)
            local alignment = scope:KeyOf(layoutItem, "Alignment")
            local offsetPosition = scope:Switch(alignment)({
                Default = UDim2.fromOffset(-120, 0),
                Right = UDim2.fromOffset(120, 0)
            })

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 280),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),

                [Children] = {
                    Preview = scope:New "Frame" {
                        Size = UDim2.fromScale(0.2, 1),
                        BackgroundTransparency = 1,
                        LayoutOrder = scope:Switch(alignment)({
                            Default = -10,
                            Right = 10
                        }),

                        [Children] = {
                            scope:DirectionalSpecks({
                                Gradient = productStates.AssetGradient,
                                Direction = -Vector2.yAxis,
                                Count = 12,
                                ClipsDescendants = true,
                                ZIndex = 1000
                            }),
                            scope:AssetIcon({
                                Size = scope:Lerp(UDim2.fromScale(0.4, 0.4), UDim2.fromScale(0.9, 0.9), intro),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Asset = scope:KeyOf(productStates.Rewards, 1, "Asset"),
                                ImageTransparency = scope:Lerp(1, 0, intro),
                                Shining = true,
                                HasTooltip = true
                            }),
                            scope:Shine({
                                Size = UDim2.fromScale(2, 2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Gradient = productStates.AssetGradient,
                                Transparency = 0.5,
                                GradientRotation = 90,
                                StaticGradient = true,
                                TransparencyGradient = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.8, 1),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                ZIndex = -50,

                                [Children] = {
                                    scope:New "UIAspectRatioConstraint" {}
                                }
                            })
                        }
                    },
                    scope:Offset({
                        Size = UDim2.fromScale(0, 1),
                        OffsetPosition = scope:Lerp(offsetPosition, UDim2.new(), intro),
                        ZIndex = 10,

                        Content = scope:ProductButton({
                            Size = UDim2.fromScale(1, 1),
                            ProductStates = productStates,
                            Shining = true,
                            DisplayDecals = true,
                            ContentScale = 1.4,

                            OnGift = props.OnGift,
                            OnPreview = props.OnPreview,
                            OnPurchase = props.OnPurchase
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        end
    }
end
