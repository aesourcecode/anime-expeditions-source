local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TraitProcessor = require(Package.Components.Processors.Trait)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    TraitIcon = require(Package.Components.Icons.Trait),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    UnitStates: UnitProcessor.State,
    TraitStates: TraitProcessor.State,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 10)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates
    local traitStates = props.TraitStates

    return scope:StyledBlock({
        Size = props.Size or UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18),
                PaddingTop = UDim.new(0, 18),
                PaddingBottom = UDim.new(0, 18)
            },
            scope:New "Frame" {
                Size = UDim2.fromOffset(64, 64),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:TraitIcon({
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Trait = traitStates.Trait,
                        Animated = true
                    }),
                    Chance = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Position = UDim2.fromScale(0.5, 1),
                        AnchorPoint = Vector2.new(0.5, 1),
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local chance = use(traitStates.Chance) or 1
                            return `{Utils.roundNumber(chance * 100, 2)}%`
                        end),
                        TextSize = 22,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    })
                }
            },
            scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 6)
                    },
                    Name = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = traitStates.Name,
                        TextSize = 24,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = traitStates.Gradient
                        })
                    }),
                    Description = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = traitStates.Description,
                        TextSize = 16,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 20
                    }),
                    Pity = scope:Computed(function(use, scope: typeof(scope))
                        if use(traitStates.HasPity) then
                            local currentPity = scope:KeyOf(unitStates.TraitPity, traitStates.Trait)

                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 30,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 10)
                                    },
                                    scope:MultiLabeledBar({
                                        Size = UDim2.new(1, 0, 0, 12),
                                        Gradient = traitStates.Gradient,
                                        Progress = scope:Computed(function(use, scope: typeof(scope))
                                            local currentPity = use(currentPity) or 0
                                            local maxPity = use(traitStates.Pity) or 300
                                            return currentPity / maxPity
                                        end),
                                        Labels = {
                                            [1] = {
                                                Text = "Pity",
                                                TextSize = 16,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            },
                                            [2] = {
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local currentPity = use(currentPity) or 0
                                                    local maxPity = use(traitStates.Pity) or 300
                                                    return `{currentPity}/{Utils.formatNumber(maxPity)}`
                                                end),
                                                TextSize = 16,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }
                                        }
                                    })
                                }
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.1,
                ZIndex = -10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = Parameters.CornerRadius
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = 0.9,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Parameters.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = traitStates.Gradient,
                                Transparency = NumberSequence.new(1, 0)
                            },
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                CornerRadius = Parameters.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = traitStates.Gradient
                                }
                            })
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        CornerRadius = Parameters.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 4,
                        Color = Colors.White,
                        Transparency = 0.75,
                        CornerRadius = Parameters.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = traitStates.Gradient
                        }
                    })
                }
            }
        },

        [Children] = {
            props[Children]
        }
    })
end
