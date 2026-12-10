local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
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
    Description: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    RerollIntro: Fusion.Spring<number>?,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 10)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local rerollIntro = props.RerollIntro or scope:Intro(12)
    local traitHideTime = scope:GetState("TraitIconHidden")
    local isTraitHidden = scope:IsValid(traitHideTime)

    scope:Observer(props.Description):onChange(function()
        rerollIntro:setPosition(0)
    end)

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Visible = scope:Not(isTraitHidden),
        ZIndex = props.ZIndex,

        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:StyledTextLabel({
                Size = props.Size or UDim2.fromScale(1, 0),
                AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
                Text = props.Description,
                TextSize = 18,
                TextTransparency = scope:Lerp(1, 0.25, rerollIntro),
                StrokeTransparency = scope:Lerp(1, 0, rerollIntro),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Center
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(1, 0.25, rerollIntro),
                ZIndex = -10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = Parameters.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Color = Colors.White,
                Transparency = scope:Lerp(1, 0.9, rerollIntro),
                CornerRadius = Parameters.CornerRadius,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient
                }
            })
        },

        [Children] = props[Children]
    })
end
