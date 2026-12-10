local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage
}
local DefaultProperties = {
    Size = UDim2.fromOffset(338, 128),
    Image = Images.LargeWind,
    ImageWidth = 169 * 4,
    ImageHeight = 64 * 4
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:BaseImage(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {
                AspectRatio = DefaultProperties.ImageWidth / DefaultProperties.ImageHeight
            }
        }
    }))
end
