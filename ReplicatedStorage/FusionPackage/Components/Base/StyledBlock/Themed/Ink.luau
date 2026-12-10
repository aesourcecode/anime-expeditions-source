local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image)
}

type Properties = {
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local transparency = scope:Lerp(0.25, 1, props.BackgroundTransparency)

    return {
        scope:New "Frame" {
            Size = UDim2.new(1, 64, 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = transparency,

            [Children] = {
                scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = props.GradientRotation,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.2, 0),
                        NumberSequenceKeypoint.new(0.8, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                },
                TopDivider = scope:Image({
                    Size = UDim2.new(1, 0, 0, 8),
                    Image = "rbxassetid://92202752592561",
                    ImageColor3 = props.BackgroundColor3,
                    ImageTransparency = props.BackgroundTransparency,
                    ImageWidth = 800,
                    ImageHeight = 8,
                    ScaleType = Enum.ScaleType.Crop,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = props.GradientRotation,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                }),
                BottomDivider = scope:Image({
                    Size = UDim2.new(1, 0, 0, 8),
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    Image = "rbxassetid://92202752592561",
                    ImageColor3 = props.BackgroundColor3,
                    ImageTransparency = props.BackgroundTransparency,
                    ImageWidth = 800,
                    ImageHeight = 8,
                    MirrorYAxis = true,
                    MirrorXAxis = true,
                    ScaleType = Enum.ScaleType.Crop,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = props.GradientRotation,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                })
            }
        }
    }
end
