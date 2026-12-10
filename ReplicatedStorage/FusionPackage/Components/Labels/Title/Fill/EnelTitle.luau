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
    local ratio = 44 / 150

    return scope:VerticalShineFill(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.new(0, 1000, 0, 72),
                Position = UDim2.new(0, -41 * ratio, 0, -20),
                AnchorPoint = Vector2.new(0, 0),
                Image = "rbxassetid://98332567474831",
                ImageColor3 = Colors.Black,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 422 / 226
                    },
                    scope:Image({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://98332567474831",
                        ScaleType = Enum.ScaleType.Fit
                    })
                }
            })
        }
    }))
end
