local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Level: Fusion.UsedAs<number>?,
    Exp: Fusion.UsedAs<number>?,
    HideText: boolean?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:LabeledBar({
        Size = props.Size or UDim2.fromOffset(800, 12),
        Gradient = Colors.Gradients.Blue,
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local level = use(props.Level) or 0
            local exp = use(props.Exp) or 0

            local currentLevelExp = Actions.GetTotalLevelEXP(level) or 0
            local nextLevelExp = Actions.GetTotalLevelEXP(level + 1) or 0

            local currentExp = exp - currentLevelExp
            local nextExp = nextLevelExp - currentLevelExp

            return currentExp / math.max(1, nextExp)
        end),

        Text = if props.HideText
            then nil
            else scope:Computed(function(use, scope: typeof(scope))
                local level = use(props.Level) or 0
                local exp = use(props.Exp) or 0

                local currentLevelExp = Actions.GetTotalLevelEXP(level) or 0
                local nextLevelExp = Actions.GetTotalLevelEXP(level + 1) or 0

                local currentExp = exp - currentLevelExp
                local nextExp = nextLevelExp - currentLevelExp

                return `Lvl {level} {Utils.transparency(
                    `({Utils.formatNumber(currentExp)}/{Utils.formatNumber(nextExp)} XP)`,
                    0.25
                )}`
            end),
        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
        TextSize = 20,
        IdleShine = true,
        BounceOnProgress = true,
        LayoutOrder = props.LayoutOrder or 4
    })
end
