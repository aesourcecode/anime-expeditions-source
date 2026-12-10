local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame)
}
type Properties = Frame.Properties & {
    Value: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Colors.DeepRed,
    BackgroundTransparency = 0,
    Value = 1,
    ZIndex = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local valueSpring = scope:Spring(props.Value, 20)
    local fillPosition = scope:Computed(function(use, scope: typeof(scope))
        local value = use(valueSpring) or 0
        return UDim2.fromScale(math.clamp(value - 1, -1, 0), 0)
    end)

    return {
        Current = scope:Frame(Utils.merge(props, {
            Position = fillPosition
        })),
        Decrease = scope:Frame(Utils.merge(props, {
            BackgroundColor3 = Colors.White,
            ZIndex = scope:Computed(function(use, scope: typeof(scope))
                local zIndex = use(props.ZIndex) or 0
                return zIndex - 1
            end),

            [Children] = scope:New "UIGradient" {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Colors.White),
                    ColorSequenceKeypoint.new(0.999, Colors.White),
                    ColorSequenceKeypoint.new(1, Colors.Black)
                }),
                Offset = scope:Spring(
                    scope:Computed(function(use, scope: typeof(scope))
                        local value = use(valueSpring) or 0
                        return Vector2.new(math.clamp(value - 1, -1, 0), 0)
                    end),
                    12
                )
            }
        }))
    }
end
