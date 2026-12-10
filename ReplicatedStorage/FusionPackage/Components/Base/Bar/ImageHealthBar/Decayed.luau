local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword)
}
type Properties = Image.Properties & {
    HealthValue: Fusion.UsedAs<number>?,
    DecayValue: Fusion.UsedAs<number>?,
    Detailed: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 24),
    BackgroundTransparency = 1,
    Image = "rbxassetid://103680021546783",
    ImageColor3 = Colors.DeepGreen,
    ImageRectSize = Vector2.new(960, 96),
    ScaleType = Enum.ScaleType.Crop,
    HealthValue = 1,
    DecayValue = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local decayValue = scope:Computed(function(use)
        local healthValue = use(props.HealthValue) or 1
        local rawValue = use(props.DecayValue) or 1
        return math.min(rawValue, healthValue)
    end)
    local healthValueSpring = scope:Spring(props.HealthValue, 12)
    local decayValueSpring = scope:Spring(decayValue, 12)

    local decaySize = scope:Computed(function(use, scope: typeof(scope))
        local size = use(props.Size) or DefaultProperties.Size
        local value = if use(props.Detailed) then use(decayValueSpring) else use(decayValue)
        local xOffset, xScale = size.X.Offset, size.X.Scale
        return UDim2.new(xScale * value, xOffset * value, size.Y.Scale, size.Y.Offset)
    end)
    local position = scope:Computed(function(use, scope: typeof(scope))
        local size = use(props.Size) or DefaultProperties.Size
        local value = if use(props.Detailed) then use(healthValueSpring) else use(props.HealthValue)
        local xOffset, xScale = size.X.Offset, size.X.Scale

        local decaySize = use(decaySize)
        return UDim2.new(xScale * value - decaySize.X.Scale, xOffset * value - decaySize.X.Offset, 0, 0)
    end)

    return scope:Image(Utils.merge(props, {
        Size = decaySize,
        Position = position,
        ImageRectOffset = scope:Computed(function(use, scope: typeof(scope))
            local healthValue = if use(props.Detailed) then use(healthValueSpring) else use(props.HealthValue)
            local decayValue = if use(props.Detailed) then use(decayValueSpring) else use(decayValue)
            local width = props.ImageRectSize.X
            return Vector2.new(width * (2 * healthValue - decayValue - 1), 0)
        end),

        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:KeywordTooltip({
                Keyword = "DecayedHealth"
            })
        end
    }))
end
