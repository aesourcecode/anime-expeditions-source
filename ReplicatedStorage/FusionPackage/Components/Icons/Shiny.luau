local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = Frame,
    BaseImage = BaseImage
}
local DefaultProperties: BaseImage.Properties = {
    Size = UDim2.fromOffset(80, 80),
    Image = "rbxassetid://108758253320790",
    ScaleType = Enum.ScaleType.Fit
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            scope:BaseImage(Utils.merge(props, {
                Size = UDim2.fromScale(1.5, 1.5),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5)
            }))
        }
    }))
end
