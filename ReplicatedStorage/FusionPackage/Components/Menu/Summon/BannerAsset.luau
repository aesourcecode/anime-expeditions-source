local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    BannerProcessor = require(Package.Components.Processors.Banner),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = {
    Asset: Fusion.UsedAs<string>?,
    Chance: Fusion.UsedAs<number>?,
    Featured: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,
    DisplayParameters: Types.BannerModelParams,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local assetStates = scope:AssetDataProcessor(props)

    -- Styling
    local displayParams = props.DisplayParameters
    local viewportPosition = displayParams.ViewportPosition or UDim2.fromScale(0.5, 0.5)
    local labelPosition = displayParams.LabelPosition or viewportPosition

    local intro = scope:Intro(12, 1, displayParams.Index * 0.05)
    local transparency = scope:Lerp(1, 0, intro)

    return {
        Label = scope:Computed(function(use, scope: typeof(scope))
            if not displayParams.Hidden then
                return scope:StyledBlock({
                    Position = labelPosition,
                    AnchorPoint = scope:Lerp(Vector2.new(0.5, 0.55), Vector2.new(0.5, 0.5), intro),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    ZIndex = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 48),
                            PaddingRight = UDim.new(0, 48),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        Name = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = assetStates.Name,
                            TextSize = 28,
                            TextTransparency = transparency,
                            StrokeTransparency = transparency
                        }),
                        Rarity = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(string.format, "%s %s", assetStates.Rarity, assetStates.Type),
                            TextSize = 22,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = assetStates.Gradient
                            }),
                            TextTransparency = transparency,
                            StrokeTransparency = transparency,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            GradientRotation = 0,
                            LayoutOrder = 10
                        })
                    },
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(1, 0.15, intro),
                        BackgroundColor3 = Colors.Black,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.25, 0),
                                NumberSequenceKeypoint.new(0.75, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    },
                    Overlay = {
                        Featured = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Featured) then
                                return scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Position = UDim2.fromScale(0.5, 0),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Text = "[Featured]",
                                    TextSize = 18,
                                    TextTransparency = transparency,
                                    StrokeTransparency = transparency,
                                    TextGradient = scope:ScrollingGradient({
                                        ColorSequence = scope:Output(Utils.overlay, assetStates.Gradient)
                                    }),
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            end
                        end)
                    }
                })
            end
        end),
        scope:AssetIcon({
            Size = UDim2.fromScale(0.4, 0.6),
            Position = viewportPosition,
            AnchorPoint = Vector2.new(0.5, 0.5),
            AssetStates = assetStates,
            CameraDistance = displayParams.CameraDistance,
            CameraRotation = displayParams.CameraRotation,
            CameraOffset = scope:Computed(function(use, scope: typeof(scope))
                local cameraOffset = use(displayParams.CameraOffset) or Vector3.zero
                local intro = use(intro)
                return cameraOffset + Vector3.new(0, (1 - intro) * 0.25, 0)
            end),
            ImageTransparency = scope:Lerp(1, if displayParams.Hidden then 0.975 else 0, intro),
            ShadowTransparency = scope:Lerp(1, if displayParams.Hidden then 0.25 else 0, intro),
            LayoutOrder = displayParams.Index,
            ZIndex = displayParams.ZIndex,

            [Children] = {
                scope:New "ImageLabel" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = Images.SoftGlow,
                    ImageColor3 = Colors.Black,
                    ZIndex = -1000
                }
            }
        })
    }
end
