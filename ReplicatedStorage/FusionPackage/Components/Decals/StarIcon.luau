local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image)
}

export type Properties = Image.Properties & {
    Filled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(32, 32),
    BackgroundTransparency = 1
}
local Parameters = {
    Filled = "rbxassetid://99792700995550",
    Empty = "rbxassetid://117699824796172"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = scope:Image(Utils.merge(props, {
            Size = UDim2.fromScale(72 / 48, 72 / 48),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = scope:Switch(props.Filled)({
                Default = Parameters.Empty,
                [true] = Parameters.Filled
            })
        }))
    }))
end
