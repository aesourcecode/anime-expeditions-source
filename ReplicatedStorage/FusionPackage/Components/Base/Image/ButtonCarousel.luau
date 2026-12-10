local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local CarouselImage = require(Package.Components.Base.Image.Carousel)
local Components = {
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    CarouselImage = require(Package.Components.Base.Image.Carousel)
}

export type Properties = CarouselImage.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local index = props.Index or scope:Value(1)
    local images = props.Images or {}

    scope:Observer(images):onChange(function()
        index:set(1)
    end)

    return scope:CarouselImage(Utils.merge(props, {
        Index = index,

        [Children] = {
            scope:DarkGrayButton({
                Size = UDim2.fromOffset(48, 48),
                Position = UDim2.new(0, 16, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Icon = Images.Icons_26px.RightArrow,
                IconMirrorXAxis = true,
                Gradient = props.Gradient,

                [OnEvent("Activated")] = function()
                    local currentIndex = peek(index)
                    local images = peek(images)

                    if currentIndex > 1 then
                        index:set(currentIndex - 1)
                    else
                        index:set(#images)
                    end
                end
            }),
            scope:DarkGrayButton({
                Size = UDim2.fromOffset(48, 48),
                Position = UDim2.new(1, -16, 0.5, 0),
                AnchorPoint = Vector2.new(1, 0.5),
                Icon = Images.Icons_26px.RightArrow,
                Gradient = props.Gradient,

                [OnEvent("Activated")] = function()
                    local currentIndex = peek(index)
                    local images = peek(images)

                    index:set(currentIndex % #images + 1)
                end
            })
        }
    }))
end
