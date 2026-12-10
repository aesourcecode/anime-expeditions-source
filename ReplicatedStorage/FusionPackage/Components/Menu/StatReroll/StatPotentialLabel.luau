local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StatPotential = require(Package.Components.Processors.StatPotential)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    StatGradeLabel = require(Package.Components.Labels.StatGrade),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StatPotential = require(Package.Components.Processors.StatPotential)
}

export type Properties = StyledBlock.Properties & {
    PotentialStates: StatPotential.PotentialStates,
    Abbreviated: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>?,
    TextSize: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ScaleSpring: Fusion.Spring<number>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local potentialStates: StatPotential.PotentialStates = props.PotentialStates

    -- States
    local isLocked = scope:Fallback(props.Locked, false)
    local statLabel = scope:Switch(props.Abbreviated)({
        Default = potentialStates.Stat,
        [true] = scope:Switch(potentialStates.Stat)(Constants.StatAbbreviations)
    })
    local prefix = scope:Computed(function(use, scope: typeof(scope))
        local value = use(potentialStates.Value) or 0
        return if value > 0 then "+" else ""
    end)

    -- Styling
    local shineParent = scope:Value()
    local scaleSpring = props.ScaleSpring or scope:Spring(scope:Value(0), 15, 0.5)
    local statColor = scope:Switch(potentialStates.Stat)(Constants.StatColors)
    local statHighlight = scope:Output(Utils.overlay, statColor, Colors.White, 0.25)
    local statShadow = scope:Output(Utils.overlay, statColor, Colors.Black, 0.75)
    local textSize = props.TextSize or 22

    local statGradient = scope:Computed(function(use, scope: typeof(scope))
        local statHighlight = use(statHighlight) or Colors.White
        local statShadow = use(statShadow) or Colors.White

        return ColorSequence.new({
            ColorSequenceKeypoint.new(0, statHighlight),
            ColorSequenceKeypoint.new(0.3, statHighlight),
            ColorSequenceKeypoint.new(1, statShadow)
        })
    end)
    local lockGradient = scope:Switch(isLocked)({
        [false] = potentialStates.Gradient,
        [true] = props.Gradient
    })

    local function shineSwipe(gradient: Fusion.UsedAs<ColorSequence>?)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.8,
            Gradient = gradient or potentialStates.Gradient,
            Lifetime = 0.5,
            Rotation = 0,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end
    local function changeEffect()
        scaleSpring:addVelocity(10)
        shineSwipe()
    end

    scope:Observer(potentialStates.Value):onChange(function()
        Utils.debounceCall(0.25, false, changeEffect)
    end)
    scope:Observer(isLocked):onChange(function()
        if peek(isLocked) then
            shineSwipe(lockGradient)
        end
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Size = props.Size or UDim2.new(1, 0, 0, 52),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Icon = scope:New "ImageLabel" {
                Size = UDim2.fromOffset(30, 30),
                BackgroundTransparency = 1,
                Image = scope:Switch(potentialStates.Stat)(Constants.StatIcons),

                [Children] = scope:New "UIGradient" {
                    Color = statGradient,
                    Rotation = 90
                }
            },
            StatLabel = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = statLabel,
                TextSize = textSize,
                TextGradient = statGradient,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            ValueLabel = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(string.format, "%s%.1f%%", prefix, potentialStates.Value),
                TextSize = 24,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = potentialStates.Gradient,
                    Keypoints = 4
                }),
                GradientRotation = 45,
                TextXAlignment = Enum.TextXAlignment.Right,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 15
            }),
            StatGradeLabel = scope:StatGradeLabel({
                Size = UDim2.fromOffset(56, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Potential = potentialStates.Potential,
                Range = potentialStates.Range,
                Value = potentialStates.Value,
                TextSize = 24,

                LayoutOrder = 20
            })
        },
        Styling = {
            props.Styling,

            Fill = scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, -12), scaleSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.White,
                        Transparency = scope:Spring(
                            scope:Switch(isLocked)({
                                [true] = 0.5,
                                [false] = scope:Switch(potentialStates.IsSpecial)({
                                    Default = 0.9,
                                    [true] = 0.5
                                })
                            }),
                            25
                        ),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = lockGradient
                            })
                        }
                    }),
                    SpecialStroke = scope:Computed(function(use, scope: typeof(scope))
                        if use(potentialStates.IsSpecial) then
                            return scope:Stroke({
                                Thickness = 3,
                                Inset = -2,
                                Color = Colors.White,
                                Transparency = 0.85,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = lockGradient
                                    })
                                }
                            })
                        end
                    end)
                }
            }
        },
        Overlay = {
            props.Overlay,

            ShineParent = shineParent:set(scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, -12), scaleSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                ZIndex = 10
            })
        }
    }))
end
