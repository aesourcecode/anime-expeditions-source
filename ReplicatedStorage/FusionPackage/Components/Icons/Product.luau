local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}

type Properties = {
    Asset: Fusion.UsedAs<string?>,
    ImageTransparency: Fusion.UsedAs<number>?,
    IconShine: Fusion.UsedAs<boolean>?,
    DirectChildren: Fusion.Child,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local productStates = scope:ProductProcessor(props)
    local hasShine = scope:IsValid(productStates.IconShine, "string")

    return scope:New "Frame" {
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props.DirectChildren,

            scope:New "UIAspectRatioConstraint" {},

            Icon = scope:New "ImageLabel" {
                Size = UDim2.fromScale(3 / 2, 3 / 2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(productStates.Icon, ""),
                ImageTransparency = props.ImageTransparency,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = props[Children]
            },
            Shine = scope:Computed(function(use, scope: typeof(scope))
                if use(hasShine) then
                    return scope:New "ImageLabel" {
                        Size = UDim2.fromScale(3 / 2, 3 / 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(productStates.IconShine, ""),
                        ImageTransparency = props.ImageTransparency,
                        ScaleType = Enum.ScaleType.Fit,
                        ZIndex = 2,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if not use(props.IconShine) then
                                return scope:GradientShine({
                                    Speed = 0.5,
                                    Interval = 1,
                                    Rotation = 45
                                })
                            end
                        end)
                    }
                end
            end)
        }
    }
end
