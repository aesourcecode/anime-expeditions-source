local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local cornerRadius = props.CornerRadius or Constants.CornerRadius.Prompt
    local hasGradient = scope:IsValid(props.Gradient, "ColorSequence")

    return scope:Sizeless({
        ZIndex = -1000,

        [Children] = {
            props[Children],

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = props.BackgroundTransparency or 0.05,
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = Constants.CornerRadius.Prompt
                    }
                }
            },
            InnerStroke = scope:Stroke({
                Thickness = 2,
                Color = scope:Switch(hasGradient)({
                    [true] = Colors.White,
                    [false] = Colors.DarkGray
                }),
                Transparency = scope:Switch(hasGradient)({
                    [true] = 0.65,
                    [false] = 0.25
                }),
                CornerRadius = Constants.CornerRadius.Prompt,
                ZIndex = 110,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasGradient) then
                        return scope:New "UIGradient" {
                            Color = props.Gradient,
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            })
                        }
                    end
                end)
            }),
            OuterStroke = scope:Stroke({
                Thickness = 4,
                Color = Colors.Black,
                CornerRadius = Constants.CornerRadius.Prompt,
                ZIndex = 100
            })
        }
    })
end
