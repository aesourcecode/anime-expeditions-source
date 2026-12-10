local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BlackThemedBlock = require(Package.Components.Base.StyledBlock.Themed.Black)
local Components = {
    BlackThemedBlock = require(Package.Components.Base.StyledBlock.Themed.Black)
}

type Properties = BlackThemedBlock.Properties
local DefaultProperties = {
    HorizontalAlignment = Enum.HorizontalAlignment.Left
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    return scope:BlackThemedBlock(Utils.merge(props, {
        TransparencyGradient = scope:Switch(props.HorizontalAlignment)({
            Default = NumberSequence.new(0),
            [Enum.HorizontalAlignment.Left] = NumberSequence.new(0, 1),
            [Enum.HorizontalAlignment.Right] = NumberSequence.new(1, 0),
            [Enum.HorizontalAlignment.Center] = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
    }))
end
