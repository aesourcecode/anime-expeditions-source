local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage
}
local DefaultProperties: BaseImage.Properties = {
    Size = UDim2.fromScale(1, 1),
    Image = "rbxassetid://104539703257303",
    ScaleType = Enum.ScaleType.Tile,
    TileSize = UDim2.fromOffset(20, 20)
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:BaseImage(props)
end
