local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

export type Properties = StyledIconLabel.Properties & {
    AssetType: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    Icon = Images.Icons_26px.Shiny,
    Gradient = Colors.Gradients.Exclusive,
    IconGradient = Colors.Gradients.SolidWhite,
    StyledBlockConstructor = Components.GradientBlock,
    CornerRadius = UDim.new(1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledIconLabel(Utils.merge(props, {
        Text = "Shiny",

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local typeDisplayName = scope:Switch(props.AssetType)(Constants.AssetTypeDisplayNames, props.AssetType)

            return scope:BaseTooltip({
                Title = scope:Output(string.format, "Shiny %s", typeDisplayName),
                Subtitle = "Game Information",
                SubtitleGradient = Colors.Gradients.Exclusive,
                SubtitleGradientRotation = 90,
                Description = scope:Computed(function(use)
                    local typeDisplayName = use(typeDisplayName) or ""
                    local lower = string.lower(typeDisplayName)
                    return `This is a shiny {lower}. Lucky!`
                end),
                Gradient = Colors.Gradients.Exclusive
            })
        end,

        [Children] = {
            props[Children],

            Shine = scope:Sizeless({
                ZIndex = 10,

                [Children] = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 0.25,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:GradientShine({
                            Color = props.Gradient,
                            Speed = 0.5,
                            Interval = 1,
                            Rotation = 45
                        })
                    }
                }
            })
        }
    }))
end
