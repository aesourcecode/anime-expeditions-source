local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

export type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence?>,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Inset: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    return scope:Computed(function(use, scope: typeof(scope))
        local gradient = use(props.Gradient)
        if not gradient then
            return nil
        end
        return scope:Stroke({
            Thickness = 1,
            Inset = props.Inset or 5,
            CornerRadius = props.CornerRadius or UDim.new(0, 10),
            Color = Colors.White,
            Transparency = 0.65,
            ZIndex = 7,
            [Children] = scope:New "UIGradient" {
                Color = scope:ScrollingGradient({ ColorSequence = gradient, Keypoints = 3 }),
                Rotation = 30
            }
        })
    end)
end
