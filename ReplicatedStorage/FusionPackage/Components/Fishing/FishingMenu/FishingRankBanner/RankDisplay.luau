local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local FishingRanks = Dependencies.Information.FishingRodInfo.FishingRanks

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Sparkle = require(Package.Components.Decals.Sparkle),
    GoldenCompass = require(Package.Components.Decals.GoldenCompass),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    FishingRank: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local displayName = scope:TKeyOf(FishingRanks.Ranks, { props.FishingRank, "DisplayName" })
    local title = scope:TKeyOf(FishingRanks.Ranks, { props.FishingRank, "Title" })

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromOffset(160, 160),
        AutomaticSize = Enum.AutomaticSize.None,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, -4),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = displayName,
                TextSize = 48,
                TextGradient = brightGradient,
                GradientRotation = 90,
                StrokeThickness = 4,
                ZIndex = 10
            }),
            scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Rank",
                TextSize = 32,
                TextGradient = gradient,
                GradientRotation = 90,
                StrokeThickness = 4,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10
            }),
            scope:AssetIcon({
                Size = UDim2.fromOffset(120, 120),
                Position = UDim2.fromScale(0.5, 0.25),
                AnchorPoint = Vector2.new(0.5, 1),
                Asset = title,
                ImageColor3 = scope:Switch(props.Disabled)({
                    Default = Colors.White,
                    [true] = Colors.DarkGray
                }),
                HasTooltip = true,
                LayoutOrder = 20
            })
        },
        Styling = {
            scope:New "ImageLabel" {
                Size = UDim2.fromOffset(342, 240),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = "rbxassetid://96162533092603",

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = 45
                    },
                    scope:Sparkle({
                        Size = UDim2.fromOffset(64, 64),
                        Position = UDim2.fromScale(0.35, 0.8),
                        AnchorPoint = Vector2.new(0.5, 1),
                        MirrorXAxis = true,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:Sparkle({
                        Size = UDim2.fromOffset(64, 64),
                        Position = UDim2.fromScale(0.65, 0.8),
                        AnchorPoint = Vector2.new(0.5, 1),

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = -90
                        }
                    })
                }
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                Rotation = 45,
                ZIndex = -10,

                [Children] = {
                    scope:Stroke({
                        Thickness = 8,
                        Inset = 8,
                        Color = Colors.White,
                        Transparency = 0.9,
                        LineJoinMode = Enum.LineJoinMode.Miter,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient
                        }
                    }),
                    scope:Stroke({
                        Thickness = 4,
                        LineJoinMode = Enum.LineJoinMode.Miter
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = -20,
                        Transparency = 0.5,
                        LineJoinMode = Enum.LineJoinMode.Miter
                    }),
                    scope:Stroke({
                        Thickness = 8,
                        Inset = -8,
                        Transparency = 0.5,
                        LineJoinMode = Enum.LineJoinMode.Miter
                    })
                }
            },
            scope:Shine({
                Size = UDim2.fromOffset(480, 480),
                Gradient = gradient,
                Transparency = 0.5,
                ZIndex = -20
            })
        }
    })
end
