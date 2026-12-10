local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TraitProcessor = require(Package.Components.Processors.Trait)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    TraitIcon = require(Package.Components.Icons.Trait),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitProcessor = require(Package.Components.Processors.Trait),
    TraitTooltip = require(Package.Components.Tooltips.Base.Trait)
}

type Properties = StyledBlock.Properties & TraitProcessor.Properties & {
    TraitStates: TraitProcessor.State?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HasTooltip: boolean?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 36),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local traitStates: TraitProcessor.State = props.TraitStates or scope:TraitProcessor(props)

    -- Styling

    return scope:StyledBlock(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or props.HasTooltip and function(scope: typeof(scope))
            local scope = innerScope(scope, Fusion, State, Components)
            return scope:TraitTooltip({ TraitStates = traitStates })
        end,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 0),
                PaddingBottom = UDim.new(0, 0),
                PaddingRight = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 8)
            },
            scope:TraitIcon({
                Size = UDim2.fromOffset(36, 36),
                Trait = traitStates.Trait,
                Animated = true
            }),
            Name = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = traitStates.Name,
                TextSize = 18,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = traitStates.Gradient,
                    Keypoints = 3
                }),
                TextTruncate = Enum.TextTruncate.SplitWord,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                },
                scope:ShineDecal({
                    Size = UDim2.fromScale(1, 1),
                    ImageTransparency = 0.5,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = traitStates.Gradient,
                                Keypoints = 3
                            }),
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
                        Color = scope:ScrollingGradient({
                            ColorSequence = traitStates.Gradient,
                            Keypoints = 3
                        })
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius
                })
            }
        }
    }))
end
