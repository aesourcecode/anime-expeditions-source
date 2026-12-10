local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks)
}

type Properties = {
    Image: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local mousePosition = scope:MousePosition(0)
    local viewportSize = scope:ViewportSize()
    local intro = scope:Intro(12)

    local inputPosition = scope:Computed(function(use, scope: typeof(scope))
        local mousePosition = use(mousePosition) or Vector2.zero
        local viewportSize = use(viewportSize) or Vector2.one
        return Vector2.new(mousePosition.X / viewportSize.X, mousePosition.Y / viewportSize.Y)
    end)

    scope:Observer(props.Image):onChange(function()
        intro:setPosition(0)
    end)

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,

        [Children] = {
            scope:New "ImageLabel" {
                Size = scope:Lerp(UDim2.new(1, 128, 1, 128), UDim2.new(1, 64, 1, 64), intro),
                Position = scope:Lerp(
                    UDim2.fromScale(0.5, 0.5),
                    scope:Computed(function(use, scope: typeof(scope))
                        local inputPosition = use(inputPosition) or Vector2.new(0.5, 0.5)
                        local xInput = math.clamp(inputPosition.X, 0, 1) - 0.5
                        local yInput = math.clamp(inputPosition.Y, 0, 1) - 0.5
                        local x = xInput * 64
                        local y = yInput * 64
                        return UDim2.new(0.5, x, 0.5, y)
                    end),
                    intro
                ),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(props.Image, ""),
                ImageTransparency = 0.5,
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = -100,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0.75, 0),
                        Rotation = 90
                    }
                }
            },
            scope:Shine({
                Size = scope:Lerp(UDim2.fromScale(4, 4), UDim2.fromScale(3, 3), intro),
                Position = scope:Lerp(
                    UDim2.fromScale(0.4, -0.3),
                    scope:Computed(function(use, scope: typeof(scope))
                        local inputPosition = use(inputPosition) or Vector2.zero
                        return UDim2.fromScale(0.3 + inputPosition.X * 0.05, -0.2 + inputPosition.Y * 0.05)
                    end),
                    intro
                ),
                AnchorPoint = Vector2.new(0.6, 0.6),
                Transparency = 0.25,
                Gradient = scope:Output(Utils.overlay, props.Gradient),

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(1, 0),
                        Color = scope:Output(Utils.overlay, props.Gradient, Colors.Black),
                        Rotation = 90
                    }
                }
            }
        }
    }
end
