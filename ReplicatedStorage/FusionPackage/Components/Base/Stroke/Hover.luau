local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Stroke = require(Package.Components.Base.Stroke)
local Components = {
    Stroke = Stroke,
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Stroke.Properties & {
    Hovering: Fusion.UsedAs<boolean>,
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Thickness = 2,
    Inset = -2,
    Transparency = 0,
    Color = Colors.White
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(props.Hovering) then
            local intro = scope:Intro(25)
            local hasGradient = scope:IsValid(props.Gradient)

            return scope:Stroke(Utils.merge({
                Transparency = scope:Lerp(1, props.Transparency, intro),

                [Children] = {
                    props[Children],

                    UIGradient = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasGradient) then
                            return scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = scope:Output(Utils.overlay, props.Gradient),
                                    Keypoints = 3
                                }),
                                Rotation = 45
                            }
                        end
                    end)
                }
            }, props))
        end
    end)
end
