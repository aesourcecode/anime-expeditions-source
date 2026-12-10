local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image)
}

export type Properties = Image.Properties & {
    Index: Fusion.UsedAs<number>,
    Images: Fusion.UsedAs<{ string }>,
    CornerRadius: Fusion.UsedAs<UDim>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local index = props.Index
    local imageTransparency = props.ImageTransparency or 0
    local previousIndex = peek(index)

    local transitionIndex = scope:Value(peek(index))
    local currentImage = scope:KeyOf(props.Images, index)
    local transitionImage = scope:KeyOf(props.Images, transitionIndex)
    local transitionIntro = scope:Intro(12)

    local function transition()
        local newIndex = peek(props.Index)
        local _oldIndex = peek(transitionIndex)

        transitionIntro:setPosition(0)
        transitionIndex:set(previousIndex)
        previousIndex = newIndex
    end
    scope:Observer(props.Index):onChange(transition)

    local function preloadImages()
        local images = peek(props.Images) or {}
        Actions.PreloadImages(scope, images)
    end
    scope:Observer(props.Images):onBind(preloadImages)

    return scope:Frame(Utils.merge(props, {
        ClipsDescendants = true,

        [Children] = {
            props[Children],

            scope:Image(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Image = currentImage,
                ImageTransparency = scope:Lerp(1, imageTransparency, transitionIntro),
                ZIndex = -100,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            })),
            Transition = scope:Image(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Image = transitionImage,
                ImageTransparency = scope:Lerp(imageTransparency, 1, transitionIntro),
                ZIndex = -110,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }))
        }
    }))
end
