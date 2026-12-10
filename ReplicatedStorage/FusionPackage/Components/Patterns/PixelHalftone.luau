local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local UICorner = require(Package.Components.Base.UICorner)
local Components = {
    BaseImage = BaseImage,
    Frame = require(Package.Components.Base.Frame),
    UICorner = require(Package.Components.Base.UICorner)
}
export type Properties = BaseImage.Properties & UICorner.Properties & {
    TileScale: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    Image = Images.Patterns.PixelHalftone.Image,
    ImageColor3 = Colors.White,
    GradientRotation = 90,
    ScaleType = Enum.ScaleType.Tile,
    TileSize = Images.Patterns.PixelHalftone.TileSize,
    TileScale = 0.5
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        ClipsDescendants = true,

        [Children] = {
            props[Children],

            scope:BaseImage(Utils.merge(props, {
                Size = scope:Computed(function(use)
                    local tileScale = use(props.TileScale) or DefaultProperties.TileScale
                    return UDim2.new(1 / tileScale, 0, 0, Images.Patterns.PixelHalftone.TileSize.Y.Offset)
                end),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = props.TileScale
                    },
                    scope:UICorner({
                        CornerRadius = scope:Computed(function(use)
                            local tileScale = use(props.TileScale) or DefaultProperties.TileScale
                            local cornerRadius = use(props.CornerRadius) or UDim.new()
                            return UDim.new(cornerRadius.Scale / tileScale, cornerRadius.Offset / tileScale)
                        end)
                    })
                }
            }))
        }
    }))
end
