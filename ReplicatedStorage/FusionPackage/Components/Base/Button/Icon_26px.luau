local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    Icon: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    [any]: any
}

local _CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Styling states
    local _button = scope:Value()

    return scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(26, 26),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        Interactable = props.Interactable,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],
        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        Content = {
            Icon = scope:Icon_26px({
                Size = UDim2.fromScale(1, 1),
                Icon = scope:Fallback(props.Icon, ""),
                ImageTransparency = props.ImageTransparency,
                MirrorXAxis = props.MirrorXAxis,
                MirrorYAxis = props.MirrorYAxis,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = props.GradientRotation or 90
                    }
                }
            })
        }
    })
end
