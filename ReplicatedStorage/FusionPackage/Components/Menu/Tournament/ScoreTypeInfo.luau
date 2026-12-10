local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameModifierProcessor = require(Package.Components.Processors.GameModifier)
}

type Properties = {
    ScoreType: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local displayName = scope:Switch(props.ScoreType)({
        TotalDamage = "Damage Dealt",
        TotalKills = "Enemy Kills",
        WavesCleared = "Waves Cleared",
        FloorsReached = "Floors Reached"
    })
    local description = scope:Switch(props.ScoreType)({
        TotalDamage = "Increase your Tournament score by dealing damage to enemies!",
        TotalKills = "Increase your Tournament score by defeating enemies!",
        WavesCleared = "Increase your Tournament score by clearing waves!",
        FloorsReached = "Increase your Tournament score by reaching the highest floor!"
    })

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromOffset(360, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            -- scope:New "ImageLabel" { Size = UDim2.fromOffset(64, 64),
            -- BackgroundTransparency = 1, Image = Images.MenuIcons.Guild, ScaleType =
            -- Enum.ScaleType.Fit, },
            Text = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 2),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Name = scope:Block({
                        Size = UDim2.new(1, 0, 0, 24),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = displayName,
                                TextSize = 24,
                                -- TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = 10
                            })
                            -- scope:StyledTextLabel { Size = UDim2.fromScale(1, 0),
                            -- AutomaticSize = Enum.AutomaticSize.Y, Text = "Game
                            -- Modifier", TextSize = 18, TextTransparency = 0.5, FontFace =
                            -- Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            -- TextXAlignment = Enum.TextXAlignment.Left, TextWrapped =
                            -- true, },
                        }
                    }),
                    Description = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = description,
                        TextSize = 18,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 10
                    })
                }
            })
        },
        Styling = {
            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,
                BackgroundTransparency = 0.25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius,
                ZIndex = 20
            }),
            scope:Stroke({
                Thickness = 2,
                CornerRadius = props.CornerRadius
            })
        }
    })
end
