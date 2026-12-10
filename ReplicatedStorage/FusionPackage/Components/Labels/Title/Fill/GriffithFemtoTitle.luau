local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Sparkles = require(Package.Components.Effects.Sparkles),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    VerticalShineFill = require(Package.Components.Labels.Title.Fill.VerticalShine)
}
type Properties = VerticalShineFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local _brightGradient = scope:Output(Utils.overlay, titleStates.AssetGradient)

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Frame({
                Size = UDim2.fromScale(10, 224 / 150),
                Position = UDim2.new(0, 16, 0.5),
                AnchorPoint = Vector2.new(0, 0.5),
                ZIndex = -100,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:Image({
                        Size = UDim2.new(1, 4, 1, 4),
                        Position = UDim2.fromScale(0.25, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://112003270268426",
                        ImageWidth = 512,
                        ImageHeight = 512,
                        MirrorXAxis = true,
                        MirrorYAxis = true,
                        ImageColor3 = Colors.Black,

                        [Children] = scope:Image({
                            Size = UDim2.new(1, -4, 1, -4),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Image = "rbxassetid://112003270268426",
                            ImageWidth = 512,
                            ImageHeight = 512,
                            MirrorXAxis = true,
                            MirrorYAxis = true
                        })
                    })
                }
            }),
            scope:Frame({
                Size = UDim2.fromScale(10, 224 / 150),
                Position = UDim2.new(1, 16, 0.5),
                AnchorPoint = Vector2.new(1, 0.5),
                ZIndex = -100,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:Image({
                        Size = UDim2.new(1, 4, 1, 4),
                        Position = UDim2.fromScale(0.25, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://112003270268426",
                        ImageWidth = 512,
                        ImageHeight = 512,
                        ImageColor3 = Colors.Black,

                        [Children] = scope:Image({
                            Size = UDim2.new(1, -4, 1, -4),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Image = "rbxassetid://112003270268426",
                            ImageWidth = 512,
                            ImageHeight = 512
                        })
                    })
                }
            })
        }
    }))
end
