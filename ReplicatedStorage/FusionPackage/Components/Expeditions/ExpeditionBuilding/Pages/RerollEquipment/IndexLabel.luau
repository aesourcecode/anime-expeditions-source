local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    TraitIcon = require(Package.Components.Icons.Trait),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PotentialGradient = require(Package.Components.Processors.Colors.PotentialGradient)
}

type Properties = StyledBlock.Properties & {
    Rarity: Fusion.UsedAs<string>,
    Chance: Fusion.UsedAs<number>,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 10)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local rarity = props.Rarity
    local chance = props.Chance

    local maxValue = scope:Computed(function(use, scope: typeof(scope))
        local statRarities = Dependencies.Information.Equipment.StatRarities
        local rarity = use(rarity)
        local previousValue, output = 0, 0

        for value, valueRarity in statRarities do
            if valueRarity == rarity then
                output = value
            end
        end
        return output
    end)
    local minValue = scope:Computed(function(use, scope: typeof(scope))
        local statRarities = Dependencies.Information.Equipment.StatRarities
        local maxValue = use(maxValue)
        local output = 0

        for value, valueRarity in statRarities do
            if value < maxValue and value > output then
                output = value
            end
        end
        return output
    end)

    -- Styling
    local gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.White)
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 4
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 18),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:GradientBlock({
                AutomaticSize = Enum.AutomaticSize.XY,
                Gradient = scrollingGradient,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Output(string.format, "%s Stat", props.Rarity),
                        TextSize = 20,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    })
                }
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local minValue = use(minValue) or 0
                    local maxValue = use(maxValue) or 0
                    return `{minValue * 100}% - {maxValue * 100}% Value`
                end),
                TextSize = 22,
                TextTransparency = 0.25,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Output(string.format, "%.2f%%", props.Chance),
                TextSize = 24,
                TextXAlignment = Enum.TextXAlignment.Right,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.1,
                ZIndex = -10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = 0.75,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = scrollingGradient,
                                Transparency = NumberSequence.new(1, 0)
                            },
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient
                                }
                            })
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 4,
                        Color = Colors.White,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient
                        }
                    })
                }
            }
        }
    }))
end
