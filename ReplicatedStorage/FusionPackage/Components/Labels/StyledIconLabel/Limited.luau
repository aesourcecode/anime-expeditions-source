local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

export type Properties = StyledIconLabel.Properties & {
    AssetType: Fusion.UsedAs<string>?,
    ObtainedAt: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Icon = Images.Icons_26px.Limited,
    IconGradient = Colors.Gradients.Exclusive,
    CornerRadius = UDim.new(1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledIconLabel(Utils.merge(props, {
        Text = "Limited",

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local typeDisplayName = scope:Switch(props.AssetType)(Constants.AssetTypeDisplayNames, props.AssetType)
            local formattedDate = scope:Output(os.date, "%c", props.ObtainedAt)

            return scope:BaseTooltip({
                Title = scope:Output(string.format, "Limited %s", typeDisplayName),
                Subtitle = "Game Information",
                SubtitleGradient = Colors.Gradients.Exclusive,
                SubtitleGradientRotation = 90,
                Description = scope:Computed(function(use)
                    local obtainedAt = use(props.ObtainedAt)
                    local typeDisplayName = use(typeDisplayName) or ""

                    local lowerName = string.lower(typeDisplayName)
                    local formattedDate = os.date("%c", obtainedAt)
                    return `This {lowerName} was obtained on {Utils.weight(
                        Utils.transparency(formattedDate, 0),
                        "ExtraBold"
                    )}!`
                end),
                Gradient = Colors.Gradients.Exclusive
            })
        end
    }))
end
