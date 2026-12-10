local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
-- Initializes package dependencies before processor and component imports.
require("../../../Dependencies")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EnemyModifierProcessor = require(Package.Components.Processors.EnemyModifier)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EnemyModifierIcon = require("../../Icons/EnemyModifierPresentation"),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyModifierProcessor = require(Package.Components.Processors.EnemyModifier)
}

type Properties = StyledBlock.Properties & {
    ModifierStates: EnemyModifierProcessor.State?,
    Modifier: Fusion.UsedAs<string>,
    Value: Fusion.UsedAs<number | { [string]: number }>,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local modifierStates = props.ModifierStates or scope:EnemyModifierProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = modifierStates.Gradient

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:EnemyModifierIcon({
                Size = UDim2.fromOffset(80, 80),
                ModifierStates = modifierStates,
                HasTooltip = false
            }),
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
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = modifierStates.DisplayName,
                                TextSize = 24,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Enemy Modifier",
                                TextSize = 18,
                                TextTransparency = 0.5,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true
                            })
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(modifierStates.HasDescription) then
                            return scope:SplitTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = modifierStates.Description,
                                TextSize = 18,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                LayoutOrder = 10
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            props.Styling,

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3 or Colors.DarkerGray,
                BackgroundTransparency = props.BackgroundTransparency or 0.25,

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
    }))
end
