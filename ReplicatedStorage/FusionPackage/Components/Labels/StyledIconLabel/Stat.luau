local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local FormattedStat = require(Package.Components.Processors.String.FormattedStat)
local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat)
}

export type Properties = StyledIconLabel.Properties & FormattedStat.Properties & {
    HideLabel: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    HideLabel = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local statValue = scope:FormattedStat(props)
    local statLabel = scope:Switch(props.Stat)(Constants.StatDisplayNames, props.Stat)
    local statIcon = scope:Fallback(
        props.Icon,
        scope:Switch(props.Stat)(Images.Icons_26px),
        scope:Switch(props.Value)(Images.Icons_26px)
    )

    return scope:StyledIconLabel(Utils.merge(props, {
        Label = scope:Fallback(
            props.Label,
            scope:Switch(props.HideLabel)({
                [false] = statLabel
            })
        ),
        Text = statValue,
        Icon = statIcon
    }))
end
