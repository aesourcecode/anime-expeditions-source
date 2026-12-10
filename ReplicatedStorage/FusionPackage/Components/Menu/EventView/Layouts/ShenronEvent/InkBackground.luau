local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    BaseImage = BaseImage
}

local DefaultProperties: BaseImage.Properties = {
    Size = UDim2.fromScale(1, 1),
    Image = "rbxassetid://96277461010568",
    ImageTransparency = 0.75,
    ImageWidth = 960,
    ImageHeight = 506,
    ScaleType = Enum.ScaleType.Fit
}
const POSITIONS = {
    UDim2.fromScale(-100 / 1920, 480 / 1080),
    UDim2.fromScale(960 / 1920, 960 / 1080),
    UDim2.fromScale(1320 / 1920, 360 / 1080)
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ForPairs(POSITIONS, function(use, scope: typeof(scope), index: number, position: UDim2)
                return index,
                    scope:BaseImage(Utils.merge(
                        props,
                        {
                            Size = UDim2.fromScale(1.5, 1.5),
                            Position = position,
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            MirrorXAxis = index % 2 == 0,
                            MirrorYAxis = index % 2 == 1,

                            [Children] = {
                                scope:New "UIAspectRatioConstraint" {
                                    AspectRatio = 960 / 506
                                }
                            }
                        } :: BaseImage.Properties
                    ))
            end)
        }
    }))
end
