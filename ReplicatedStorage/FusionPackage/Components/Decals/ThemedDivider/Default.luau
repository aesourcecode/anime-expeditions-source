local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = Frame,
    Sizeless = require(Package.Components.Base.Sizeless),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}
export type Properties = Frame.Properties & {
    ImageGradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties = {
    BackgroundTransparency = 0.5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        Size = UDim2.new(1, 0, 0, 2),
        BackgroundTransparency = props.ImageTransparency,

        [Children] = {
            props[Children],

            scope:New "UIGradient" {
                Color = props.ImageGradient,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(1, 1)
                })
            },
            scope:Sizeless({
                [Children] = scope:SoftGlow({
                    Size = UDim2.new(1, 24, 1, 24),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageGradient = props.ImageGradient,
                    ImageTransparency = scope:Lerp(0.5, 1, props.ImageTransparency)
                })
            })
        }
    }))
end
