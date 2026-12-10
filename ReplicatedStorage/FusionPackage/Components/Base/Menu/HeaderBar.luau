local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Checkered = require(Package.Components.Patterns.Checkered),
    RoundFrame = require(Package.Components.Base.RoundFrame)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HeaderHeight: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:RoundFrame({
        Size = props.Size or scope:Computed(function(use, scope: typeof(scope))
            local headerHeight = use(props.HeaderHeight) or 60
            return UDim2.new(1, 0, 0, headerHeight)
        end),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        CornerPosition = Vector2.new(0.5, 0),
        CornerRadius = props.CornerRadius,
        BackgroundColor3 = Colors.Black,
        ZIndex = props.ZIndex,

        DirectChildren = {},

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,
                BackgroundTransparency = 0.25,
                ZIndex = 50,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0.5),
                            NumberSequenceKeypoint.new(0.5, 0),
                            NumberSequenceKeypoint.new(1, 0.5)
                        })
                    }
                }
            }
        }
    })
end
