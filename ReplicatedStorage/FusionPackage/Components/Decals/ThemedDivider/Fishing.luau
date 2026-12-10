local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = Image
}
export type Properties = Image.Properties & {}
local DefaultProperties: Properties = {
    Image = "rbxassetid://119407027063038",
    -- ImageWidth = 64, ImageHeight = 10,
    ImageTransparency = 0.5,
    ImageColor3 = Colors.WaterPrimary,
    ScaleType = Enum.ScaleType.Tile,
    TileSize = UDim2.fromOffset(64, 10),
    ResamplerMode = Enum.ResamplerMode.Pixelated
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Image(Utils.merge(props, {
        Size = UDim2.new(1, 0, 0, 10)
    }))
end
