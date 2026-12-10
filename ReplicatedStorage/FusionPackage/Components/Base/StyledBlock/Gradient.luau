local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

export type Properties = StyledBlock.Properties & {
    StrokeTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.White,
    BackgroundTransparency = 0.5,
    StrokeTransparency = 0.25,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient, "ColorSequence")

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -110,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    UIGradient = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasGradient) then
                            return scope:New "UIGradient" {
                                Color = props.Gradient
                            }
                        end
                    end)
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = props.BackgroundColor3,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100,

                [Children] = {
                    UIGradient = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasGradient) then
                            return scope:New "UIGradient" {
                                Color = props.Gradient
                            }
                        end
                    end)
                }
            }),
            scope:Stroke({
                Thickness = 2,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius,
                ZIndex = -100
            })
        }
    }))
end
