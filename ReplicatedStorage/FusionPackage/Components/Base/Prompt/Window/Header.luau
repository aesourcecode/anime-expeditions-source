local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = StyledTextLabel.Properties & {
    Icon: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ContentPadding: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    TextSize = 24,
    Text = "Prompt",
    GradientRotation = 90,
    ContentPadding = UDim.new(0, 12),
    LayoutOrder = -100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasIcon = scope:IsValid(props.Icon, "string")
    local hasGradient = scope:Or(scope:IsValid(props.TextGradient), scope:IsValid(props.Gradient))
    local textLabelConstructor = scope:Switch(hasGradient)({
        Default = Components.StyledTextLabel,
        [true] = Components.GlowTextLabel
    })

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        LayoutOrder = props.LayoutOrder,

        Content = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = props.ContentPadding,
                PaddingBottom = props.ContentPadding,
                PaddingLeft = props.ContentPadding,
                PaddingRight = props.ContentPadding
            },
            Title = scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            return scope:Icon_26px({
                                Icon = props.Icon,
                                LayoutOrder = -100,

                                [Children] = scope:New "UIGradient" {
                                    Color = props.TextGradient or props.Gradient
                                }
                            })
                        end
                    end),
                    scope:Computed(function(use, scope: typeof(scope))
                        local constructor = use(textLabelConstructor)
                        return constructor(
                            scope,
                            Utils.merge(props, {
                                TextGradient = props.TextGradient or props.Gradient,
                                [Children] = {}
                            })
                        )
                    end)
                }
            })
        },
        Styling = scope:RoundFrame({
            BackgroundColor3 = scope:Switch(hasGradient)({
                Default = Colors.DarkerGray
                -- [true] = Colors.DarkGray,
            }),
            CornerRadius = Constants.CornerRadius.Prompt,
            CornerPosition = Vector2.new(0.5, 0)

            -- [Children] = scope:Computed(function(use, scope: typeof(scope)) if
            -- use(hasGradient) then return scope:New "UIGradient" { Color =
            -- props.Gradient, Rotation = 90, } end end),
        })
    })
end
