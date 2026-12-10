local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = StyledTextLabel.Properties & {
    GlowGradient: Fusion.UsedAs<ColorSequence>?,
    GlowTransparency: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local textTransparency = props.TextTransparency or 0
    local glowTransparency = props.GlowTransparency or 0.5

    return scope:StyledTextLabel(Utils.merge(props, {
        TextTransparency = 1,
        StrokeThickness = 0,

        [Children] = scope:Sizeless({
            [Children] = {
                scope:StyledTextLabel(Utils.merge(props, {
                    Position = UDim2.new(),
                    AnchorPoint = Vector2.zero,
                    GradientRotation = props.GradientRotation or 0
                })),
                scope:SoftGlow({
                    Size = UDim2.new(2, 32, 1, 24),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageTransparency = scope:Lerp(glowTransparency, 1, textTransparency),
                    -- ImageColor3 = props.TextColor3,
                    ZIndex = -100,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = scope:Fallback(props.GlowGradient, props.TextGradient, Colors.Gradients.SolidWhite),
                            Rotation = props.GradientRotation
                        }
                    }
                })
            }
        })
    }))
end
