local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    Speed: Fusion.UsedAs<number>,
    ImageTransparency: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    StepTime: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osClock = scope:OsClock(props.StepTime)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:ForPairs(table.create(2, true), function(use, scope: typeof(scope), index: number)
                return index,
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local speed = use(props.Speed) or 0.1
                            local osClock = use(osClock) * speed
                            local progress = osClock % 1
                            return UDim2.fromScale(0, index - progress)
                        end),
                        AnchorPoint = Vector2.yAxis,
                        BackgroundTransparency = 1,
                        Image = Images.StarBackground.Stars,
                        ImageTransparency = props.ImageTransparency,
                        ScaleType = Enum.ScaleType.Tile,
                        TileSize = UDim2.fromOffset(512, 512),

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                })
                            }
                        }
                    }
            end)
        }
    }
end
