local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage,
    Frame = require(Package.Components.Base.Frame)
}
local DefaultProperties = {
    Size = UDim2.fromOffset(814, 205)
}
local Parameters = {
    TextImage = "rbxassetid://107423181780346",
    TextWidth = 1024,
    TextHeight = 258,

    BackgroundImage = "rbxassetid://72172666493145",
    BackgroundWidth = 1024,
    BackgroundHeight = 503
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {
                AspectRatio = Parameters.TextWidth / Parameters.TextHeight
            },

            scope:BaseImage(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Image = Parameters.TextImage,
                ImageGradient = Colors.Gradients.SolidWhite,
                ZIndex = 10
            })),
            scope:BaseImage(Utils.merge(props, {
                Size = UDim2.fromScale(1024 / 814, 503 / 205),
                Position = UDim2.fromScale(0.5, -192 / 205),
                AnchorPoint = Vector2.new(0.5, 0),
                Image = Parameters.BackgroundImage,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = Parameters.BackgroundWidth / Parameters.BackgroundHeight
                    }
                }
            }))
        }
    }))
end
