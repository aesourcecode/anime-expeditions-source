local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Icon_26px = require(Package.Components.Icons.Icon_26px)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Icon_26px.Properties & {
    Animated: boolean?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(26, 26),
    Icon = Images.Icons_26px.Sparkle
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Icon_26px(Utils.merge(props, {
        [Children] = {
            scope:New "UIGradient" {
                Color = scope:ScrollingGradient({
                    ColorSequence = props.Gradient,
                    Disabled = props.Animated == false
                }),
                Rotation = 45
            }
        }
    }))
end
