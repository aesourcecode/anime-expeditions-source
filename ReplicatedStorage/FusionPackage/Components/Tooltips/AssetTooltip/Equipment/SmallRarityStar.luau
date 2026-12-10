local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    RarityStar = require(Package.Components.Decals.RarityStar)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    Animated: boolean?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,

        [Children] = scope:Sizeless({
            [Children] = scope:RarityStar({
                Size = UDim2.fromOffset(22, 22),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = props.Gradient,
                Animated = props.Animated
            })
        })
    }
end
