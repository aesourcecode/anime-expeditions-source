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
    Size = UDim2.fromOffset(800, 275),
    Image = "rbxassetid://136557653699799",
    ImageWidth = 800,
    ImageHeight = 275
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:BaseImage(props)
end
