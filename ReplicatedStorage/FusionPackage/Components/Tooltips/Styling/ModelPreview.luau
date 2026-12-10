local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = StyledBlock.Properties & ModelDisplay.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 320),
    AutomaticSize = Enum.AutomaticSize.None,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,

    CameraDistance = 10,
    CameraOffset = Vector3.new(0, 0.25, 0),
    ImageTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local cameraOffset = scope:Fallback(props.CameraOffset, Vector3.zero)
    local initialCameraOffset = scope:Computed(function(use, scope: typeof(scope))
        local offset = use(cameraOffset) or DefaultProperties.CameraOffset
        return offset + Vector3.new(0, 0.25, 0)
    end)

    -- Styling
    local intro = scope:Intro(15, 0.75)
    local _sizeIntro = scope:Intro(12, 0.5)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:ModelDisplay({
                Size = UDim2.fromScale(1.5, 1),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0),
                Model = props.Model,
                Animation = props.Animation,
                AnimationSpeed = props.ANimationSpeed,
                CameraDistance = props.CameraDistance,
                CameraRotation = props.CameraRotation,
                RotationOffset = props.RotationOffset,
                ModelOffset = props.ModelOffset,
                CameraOffset = scope:Lerp(initialCameraOffset, cameraOffset, intro),
                ImageTransparency = scope:Lerp(1, props.ImageTransparency, intro),
                ShadowTransparency = scope:Lerp(1, 0, intro),
                ZIndex = 90
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Colors.Black,
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 4)
                    },
                    scope:Shine({
                        Size = UDim2.fromScale(1.5, 1.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Transparency = scope:Lerp(1, 0.5, intro),
                        Gradient = scope:ScrollingGradient({
                            ColorSequence = props.Gradient
                        }),
                        GradientRotation = 45,
                        ZIndex = -110
                    }),
                    scope:SoftGlow({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = scope:Lerp(1, 0.5, intro),
                        ZIndex = -150,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = props.Gradient
                            }),
                            Rotation = 45
                        }
                    })
                }
            },
            scope:Stroke({
                Thickness = 2,
                Color = Colors.White,
                Transparency = 0.9,
                CornerRadius = UDim.new(0, 4)
            }),
            scope:Stroke({
                Thickness = 4,
                Inset = 4,
                Transparency = 0.75,
                CornerRadius = UDim.new(0, 4)
            })
        }
    }))
end
