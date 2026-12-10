local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local ScrollingBase = require(Package.Components.Effects.ScrollingBase)
local Components = {
    Image = require(Package.Components.Base.Image),
    ScrollingBase = require(Package.Components.Effects.ScrollingBase)
}

export type Properties = ScrollingBase.Properties & Image.Properties & {
    ImageScale: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 48, 1, 0),
    BackgroundTransparency = 1,
    Offset = UDim2.fromOffset(0, Images.Patterns.Chain.TileSize.Y.Offset),
    ScrollingDirection = Enum.ScrollingDirection.Y,

    Image = Images.Patterns.Chain.Image,
    TileSize = Images.Patterns.Chain.TileSize,
    ImageColor3 = Colors.Gray,
    ScaleType = Enum.ScaleType.Tile,
    ImageScale = 0.5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ScrollingBase(Utils.merge(
        props,
        {
            Scale = props.ImageScale,

            [Children] = {
                props[Children],

                scope:Image(Utils.merge(props, {
                    Size = scope:Computed(function(use, scope: typeof(scope))
                        local scale = use(props.ImageScale)
                        return UDim2.fromScale(1, 4 / scale)
                    end),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Rotation = 0,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1

                    -- [Children] = scope:New "UIScale" { Scale = props.ImageScale, },
                }))
            }
        } :: Properties
    ))
end
