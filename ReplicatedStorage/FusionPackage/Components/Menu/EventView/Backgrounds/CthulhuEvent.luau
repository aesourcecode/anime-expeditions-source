local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Gradient = require(Package.Colors.Gradients.Cthulhu)
local State = require(Package.State)
local Utils = require(Package.Utils)

local Components = {
    NoiseGradient = require(script.Parent.NoiseGradient),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks)
}

return function(scope: Fusion.Scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)

    return scope:NoiseGradient(Utils.merge(props, {
        Gradient = Gradient,

        Content = {
            scope:Shine({
                Size = UDim2.fromScale(1.15, 1.4),
                Position = UDim2.fromScale(0.28, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = Gradient,
                Transparency = 0.78
            }),
            scope:DirectionalSpecks({
                Count = 14,
                Gradient = Gradient,
                Transparency = 0.6,
                Direction = -Vector2.yAxis,
                Speed = 0.3
            })
        }
    }))
end
