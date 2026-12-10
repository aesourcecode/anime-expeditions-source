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
    StatGradeLabel = require(Package.Components.Labels.StatGrade),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    TraitIcon = require(Package.Components.Icons.Trait),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PotentialGradient = require(Package.Components.Processors.Colors.PotentialGradient)
}

type Properties = StyledBlock.Properties & {
    Stat: Fusion.UsedAs<string>?,
    Potential: Fusion.UsedAs<string>,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 50),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 10)
}

local function getPotentialStates(scope: Fusion.Scope, statName: Fusion.UsedAs<string>, potential: string)
    local scope = innerScope(scope, Fusion, State, Components)
    local potentialInfo = scope:KeyOf(Dependencies.Information.StatPotential.Stats, statName, potential)
    local isSpecial = scope:KeyOf(potentialInfo, "Special")
    local multiplierRange = scope:KeyOf(potentialInfo, "Multiplier")
    local chance = scope:KeyOf(potentialInfo, "Chance")
    local layoutOrder = scope:KeyOf(potentialInfo, "Order")

    return {
        Potential = potential,
        Chance = chance,
        MultiplierRange = multiplierRange,
        IsSpecial = isSpecial,
        LayoutOrder = layoutOrder,

        Gradient = scope:PotentialGradient({
            Potential = potential
        })
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local potentialStates = getPotentialStates(scope, props.Stat, props.Potential)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 18),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:StatGradeLabel({
                Size = UDim2.fromOffset(56, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Potential = potentialStates.Potential,
                Range = potentialStates.Range,
                Value = potentialStates.Value,
                TextSize = 24
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local multiplierRange = use(potentialStates.MultiplierRange) or {}
                    local min, max = multiplierRange[1] or 1, multiplierRange[2] or 1
                    local minPrefix = if min > 0 then "+" else ""
                    local maxPrefix = if max > 0 then "+" else ""
                    return `{minPrefix}{min}% to {maxPrefix}{max}%`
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
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local chance = use(potentialStates.Chance) or 0
                    return `{chance}%`
                end),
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
                                Color = potentialStates.Gradient,
                                Transparency = NumberSequence.new(1, 0)
                            },
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = potentialStates.Gradient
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
                            Color = potentialStates.Gradient
                        }
                    })
                }
            }
        },

        [Children] = {
            props[Children]
        }
    }))
end
