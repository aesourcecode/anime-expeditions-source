local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    Offset = require(Package.Components.Base.Offset),
    BundleButton = require(Package.Components.Menu.Store.BundleButton),
    BannerModel = require(Package.Components.Base.ModelDisplay.Banner),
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
    local function renderItem(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
        local scope = innerScope(scope, Fusion, State, Components)

        local layoutItem = scope:KeyOf(props.Layout, index)
        local productStates = scope:ProductProcessor({
            Asset = scope:KeyOf(layoutItem, "Value")
        })
        local featuredReward = scope:KeyOf(productStates.FeaturedRewards, 1)
        local hasFeaturedReward = scope:IsValid(featuredReward)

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
                FeaturedReward = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasFeaturedReward) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(0.3, 1),
                            BackgroundTransparency = 1,
                            LayoutOrder = scope:Switch(alignment)({
                                Default = -10,
                                Right = 10
                            }),

                            [Children] = {
                                scope:AssetIcon({
                                    Size = UDim2.fromScale(0.8, 0.8),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Asset = scope:KeyOf(featuredReward, "Asset"),
                                    -- Amount = scope:KeyOf(featuredReward, "Amount"),
                                    CameraDistance = 9,
                                    HasShadow = false,
                                    CameraRotation = scope:Switch(alignment)({
                                        Default = -0.25,
                                        Right = 0.5
                                    }),
                                    -- CameraOffset = Vector3.new(0, 0.25, 0),
                                    SubLabel = scope:Output(string.format, "[%s]", productStates.Name),
                                    Gradient = productStates.AssetGradient,
                                    LabelPosition = UDim2.fromScale(0.5, 0.75),
                                    TextSize = 56,
                                    IntroSpring = scope:Intro(12),

                                    [Children] = {
                                        scope:DirectionalSpecks({
                                            Gradient = productStates.AssetGradient,
                                            Direction = -Vector2.yAxis,
                                            Count = 8,
                                            ZIndex = 1000
                                        })
                                    }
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
                        }
                    end
                end),
                scope:Offset({
                    Size = UDim2.fromScale(0, 1),
                    OffsetPosition = scope:Lerp(offsetPosition, UDim2.new(), intro),
                    ZIndex = 10,

                    Content = scope:BundleButton({
                        Size = UDim2.fromScale(1, 1),
                        ProductStates = productStates,
                        Shining = true,
                        ContentScale = 1.3,
                        DisplayDecals = true,
                        DisplayDisabled = true,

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

    return {
        ItemHeight = 280,
        RenderItem = renderItem,
        -- The scroller attaches the reusable lifecycle before calling this factory.
        RenderReusable = renderItem
    }
end
