local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Specks = require(Package.Components.Effects.Specks),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    Transparency: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local transparency = props.Transparency or 0

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = props.ZIndex or -25,

        [Children] = {
            scope:ScrollingStars({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                Speed = 1 / 32,
                Gradient = props.Gradient,
                ImageTransparency = scope:Lerp(0.65, 1, transparency),
                ShineSpeed = 0.35,
                ShineInterval = 0.75
            }),
            scope:ScrollingStars({
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0.5),
                Speed = 1 / 96,
                Gradient = props.Gradient,
                ImageTransparency = scope:Lerp(0.65, 1, transparency),
                ShineSpeed = 0.65,
                ShineInterval = 1.25
            }),
            scope:Specks({
                Count = 25,
                Gradient = props.Gradient,
                Transparency = transparency,
                Enabled = true,
                Reversed = true
            })
        }
    }
end
