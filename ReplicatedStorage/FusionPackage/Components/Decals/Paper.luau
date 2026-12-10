local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}

const IMAGE_VARIANTS = { -- 360x360
    [1] = "rbxassetid://116929805750018",
    [2] = "rbxassetid://139397263477050"
    -- [3] = "rbxassetid://78628084172233",
}

export type Properties = Image.Properties & {
    ImageVariant: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(720, 720),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),

    TileSize = UDim2.fromOffset(720, 720),
    SliceCenter = Rect.new(360, 360, 360, 360),
    ScaleType = Enum.ScaleType.Fit,
    ImageScale = 0.5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local imageVariant = scope:Fallback(props.ImageVariant, math.random(#IMAGE_VARIANTS))

    return scope:Image(Utils.merge(props, {
        Image = scope:Switch(imageVariant)(IMAGE_VARIANTS, IMAGE_VARIANTS[1]),

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = props.ImageScale
            }
        }
    }))
end
