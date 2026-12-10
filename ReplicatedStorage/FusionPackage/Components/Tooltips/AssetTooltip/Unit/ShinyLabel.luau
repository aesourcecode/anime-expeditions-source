local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    ProductIcon = require(Package.Components.Icons.Product),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = StyledBlock.Properties & {}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local gradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(187, 159, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(187, 242, 254)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(81, 156, 255))
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48)
            },
            Name = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Shiny Unit",
                TextSize = 18,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = gradient,
                    Keypoints = 3
                }),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Colors.Black,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                },
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.2, 0),
                        NumberSequenceKeypoint.new(0.8, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                },
                scope:ShineDecal({
                    Size = UDim2.fromScale(1, 1),
                    ImageTransparency = 0.5,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(0, 1),
                            Rotation = 90
                        }
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 4,
                    Color = Colors.White,
                    Transparency = 0.6,
                    CornerRadius = props.CornerRadius,

                    [Children] = scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius,

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                }),
                scope:ProductIcon({
                    Size = UDim2.fromOffset(48, 48),
                    Position = UDim2.fromScale(0, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Asset = "ShinyHunterGamepass",
                    ZIndex = 10
                }),
                scope:ProductIcon({
                    Size = UDim2.fromOffset(48, 48),
                    Position = UDim2.fromScale(1, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Asset = "ShinyHunterGamepass",
                    ZIndex = 10
                })
            }
        }
    }))
end
