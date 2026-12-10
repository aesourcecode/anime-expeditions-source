local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Name: Fusion.UsedAs<string>?,
    CurrentPity: Fusion.UsedAs<number>?,
    RequiredPity: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    BackgroundColor: Fusion.UsedAs<Color3>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _osTime = scope:ServerTime()

    return scope:MultiLabeledBar({
        Size = props.Size or UDim2.fromOffset(480, 14),
        Gradient = props.Gradient,
        BackgroundColor = props.BackgroundColor,
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local currentPity = use(props.CurrentPity) or 0
            local requiredPity = use(props.RequiredPity) or 1
            return currentPity / requiredPity
        end),
        Labels = {
            [1] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local name = use(props.Name)
                    return `{name} Pity`
                end),
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local currentPity = use(props.CurrentPity) or 0
                    local requiredPity = use(props.RequiredPity) or 1
                    return `{Utils.formatNumber(currentPity)}/{Utils.formatNumber(requiredPity)}`
                end),
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }
        },
        LayoutOrder = props.LayoutOrder
    })
end
