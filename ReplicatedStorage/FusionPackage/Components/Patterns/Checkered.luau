local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    Image = Images.Patterns.Checkered.Image,
    ImageColor3 = Color3.new(),
    ScaleType = Enum.ScaleType.Tile,
    TileSize = Images.Patterns.Checkered.TileSize
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:BaseImage(props)
end
