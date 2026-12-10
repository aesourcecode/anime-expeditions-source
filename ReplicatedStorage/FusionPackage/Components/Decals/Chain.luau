local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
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

export type Properties = Image.Properties
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 48, 1, 0),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,

    Image = Images.Patterns.Chain.Image,
    TileSize = Images.Patterns.Chain.TileSize,
    ImageColor3 = Colors.Gray,
    ScaleType = Enum.ScaleType.Tile,
    ImageScale = 0.5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Image(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = props.ImageScale
            }
        }
    }))
end
