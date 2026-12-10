local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = Frame,
    BaseImage = BaseImage
}

type Properties = BaseImage.Properties & {
    Type: Fusion.UsedAs<"Default" | "Outlined">?
}
local DefaultProperties: BaseImage.Properties = {
    Size = UDim2.fromOffset(64, 64),
    ImageWidth = 320,
    ImageHeight = 320,
    ScaleType = Enum.ScaleType.Fit,
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local image = scope:Switch(props.Type)({
        Default = "rbxassetid://114536905917019",
        Outline = "rbxassetid://99279459358688"
    })

    return scope:Frame(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:BaseImage(Utils.merge(props, {
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = 0,
                Image = image
            }))
        }
    }))
end
