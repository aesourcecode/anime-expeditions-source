local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}

type Properties = Image.Properties & {
    IntroSpring: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = props.IntroSpring or scope:Intro(12, 0.5)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(166, 166),
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = scope:Image(Utils.merge(props, {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            Rotation = props.Rotation or scope:Lerp(90, 0, intro),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = Images.MenuHeader.Wheel
        }))
    }
end
