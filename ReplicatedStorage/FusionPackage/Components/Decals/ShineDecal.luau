local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage
}
local DefaultProperties = {
    Image = "rbxassetid://124357793810398",
    ImageWidth = 320,
    ImageHeight = 320
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:BaseImage(props)
end
