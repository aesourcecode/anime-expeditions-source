local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local GameModifierProcessor = require(Package.Components.Processors.GameModifier)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    GameModifierIcon = require(Package.Components.Icons.GameModifier),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameModifierProcessor = require(Package.Components.Processors.GameModifier)
}

type Properties = ButtonBase.Properties & GameModifierProcessor.Properties & {
    ModifierStates: GameModifierProcessor.State?,
    Enabled: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 96),
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local modifierStates = props.ModifierStates or scope:GameModifierProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = modifierStates.Gradient

    return button:set(scope:ButtonBase(Utils.merge(
        props,
        {
            Content = {

                scope:DarkGrayBlock(Utils.merge(props, {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 12), buttonStates.Spring),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),

                    Content = {
                        props.Content,

                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 16),
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:GameModifierIcon({
                            Size = UDim2.fromOffset(64, 64),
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
                                            Text = "Game Modifier",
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
                                        return scope:StyledTextLabel({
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

                        Highlight = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Enabled) then
                                return {
                                    scope:ShineDecal({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = scope:Lerp(
                                            0.75,
                                            0.5,
                                            buttonStates.HoverSelectionSpring
                                        ),

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            },
                                            scope:New "UIGradient" {
                                                Color = scope:ScrollingGradient({
                                                    ColorSequence = gradient,
                                                    Keypoints = 3
                                                }),
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 85
                                            }
                                        }
                                    }),
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.White,
                                        CornerRadius = props.CornerRadius,
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = scope:ScrollingGradient({
                                                    ColorSequence = scope:Output(Utils.overlay, gradient),
                                                    Keypoints = 3
                                                }),
                                                Rotation = 90
                                            }
                                        }
                                    })
                                }
                            end
                        end),
                        Selection = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Selected) then
                                return scope:Stroke({
                                    Thickness = 2,
                                    Inset = -2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius
                                })
                            end
                        end),
                        scope:HoverStroke({
                            Hovering = buttonStates.Hovering,
                            CornerRadius = props.CornerRadius
                        })
                    }
                }))
            }
        } :: Properties
    )))
end
