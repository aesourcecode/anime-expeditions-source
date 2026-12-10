local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PotentialGradient = require(Package.Components.Processors.Colors.PotentialGradient)
}

type Properties = StyledTextLabel.Properties & {
    Potential: Fusion.UsedAs<string>?,
    Range: Fusion.UsedAs<number>?,
    Value: Fusion.UsedAs<number>?,
    Stat: Fusion.UsedAs<string>?,
    HasTooltip: boolean?
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    TextSize = 18,
    GradientRotation = 45,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
}

return function(scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local potentialGradient = scope:PotentialGradient(props)
    local isNegative = scope:Switch(props.Stat)(Constants.NegativeStats)

    local displayValue = scope:Computed(function(use)
        local value = use(props.Value) or 0
        -- local isNegative = use(isNegative)

        -- if isNegative then value *= -1 end
        return value
    end)
    local prefix = scope:Computed(function(use, scope: typeof(scope))
        local displayValue = use(displayValue)
        return if displayValue > 0 then "+" else ""
    end)

    local isSpecialGradient = scope:Computed(function(use, scope: typeof(scope))
        local potentialGradient: ColorSequence = use(potentialGradient)
        local keypoints = potentialGradient.Keypoints
        return keypoints[1].Value ~= keypoints[2].Value
    end)

    return scope:StyledTextLabel(Utils.merge(props, {
        AutomaticSize = Enum.AutomaticSize.XY,
        Text = props.Potential,
        TextSize = props.TextSize or 18,
        TextTransparency = props.TextTransparency,
        TextGradient = scope:ScrollingGradient({
            ColorSequence = potentialGradient,
            Keypoints = 4
        }),
        GradientRotation = 45,
        StrokeTransparency = props.StrokeTransparency,
        FontFace = props.FontFace or Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

        [Keys.Tooltip] = props.HasTooltip and scope:Output(string.format, "%s%.1f%%", prefix, displayValue),
        [Keys.TooltipPosition] = Vector2.new(0.5, 0)
    }))
end
