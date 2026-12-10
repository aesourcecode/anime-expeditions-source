local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword),
    GradientShine = require(Package.Components.Effects.GradientShine)
}
type Properties = Frame.Properties & {
    HealthValue: Fusion.UsedAs<number>?,
    DecayValue: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Colors.DeepGreen,
    BackgroundTransparency = 0,
    HealthValue = 1,
    DecayValue = 1,
    ZIndex = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local decayValue = scope:Computed(function(use)
        local healthValue = use(props.HealthValue) or 1
        local rawValue = use(props.DecayValue) or 1
        return math.min(rawValue, healthValue)
    end)
    local healthValueSpring = scope:Spring(props.HealthValue, 20)
    local decayValueSpring = scope:Spring(decayValue, 20)

    local decaySize = scope:Computed(function(use, scope: typeof(scope))
        local size = use(props.Size) or DefaultProperties.Size
        local value = use(decayValueSpring)
        local xOffset, xScale = size.X.Offset, size.X.Scale
        return UDim2.new(xScale * value, xOffset * value, size.Y.Scale, size.Y.Offset)
    end)
    local position = scope:Computed(function(use, scope: typeof(scope))
        local size = use(props.Size) or DefaultProperties.Size
        local value = use(healthValueSpring)
        local xOffset, xScale = size.X.Offset, size.X.Scale

        local decaySize = use(decaySize)
        return UDim2.new(xScale * value - decaySize.X.Scale, xOffset * value - decaySize.X.Offset, 0, 0)
    end)

    return {
        Current = scope:Frame(Utils.merge(props, {
            Size = decaySize,
            Position = position,

            [Keys.Tooltip] = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                return scope:KeywordTooltip({
                    Keyword = "DecayedHealth"
                })
            end,

            [Children] = {
                scope:Frame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.5,

                    [Children] = scope:GradientShine({
                        Color = Colors.Gradients.Black,
                        Speed = 0.5,
                        Interval = 1,
                        Rotation = 0
                    })
                })
            }
        }))
    }
end
