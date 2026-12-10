local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local PaperDecal = require(Package.Components.Decals.Paper)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PaperDecal = require(Package.Components.Decals.Paper)
}
export type Properties = StyledBlock.Properties & PaperDecal.Properties & {}
local DefaultProperties: Properties = {
    ImageScale = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:PaperDecal({
            Size = UDim2.fromScale(1, 1),
            ScaleType = Enum.ScaleType.Slice,
            ImageScale = props.ImageScale
        })
    }
end
