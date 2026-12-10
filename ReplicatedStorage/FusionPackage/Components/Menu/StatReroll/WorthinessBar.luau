local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = UnitProcessor.Properties & MultiLabeledBar.Properties & {
    UnitStates: UnitProcessor.State?,
    Style: ("Default" | "TrainingGrounds")?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 16),
    HorizontalFlex = Enum.UIFlexAlignment.Fill,
    Gradient = Colors.Gradients.StatReroll,
    TextSize = 20
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: UnitProcessor.State = props.UnitStates or scope:UnitProcessor(props)
    local worthinessPerRoll = Dependencies.Information.StatPotential.WorthinessPerRoll

    return scope:MultiLabeledBar(Utils.merge(props, {
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local worthiness = use(unitStates.RawWorthiness) or 0
            local worthinessPerRoll = use(worthinessPerRoll) or 1
            return worthiness / worthinessPerRoll
        end),

        Labels = {
            [1] = {
                Text = "Worthiness",
                TextSize = props.TextSize,
                TextGradient = scope:Switch(props.Style)({
                    Default = props.Gradient,
                    TrainingGrounds = Colors.Gradients.SolidWhite
                }),
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            },
            [2] = {
                Text = scope:Output(string.format, "%i%%", scope:Output(Utils.roundNumber, unitStates.Worthiness, 1)),
                TextSize = scope:Switch(props.Style)({
                    Default = props.TextSize,
                    TrainingGrounds = props.TextSize - 2
                }),
                TextTransparency = scope:Switch(props.Style)({
                    Default = 0,
                    TrainingGrounds = 0.25
                }),
                TextXAlignment = Enum.TextXAlignment.Right,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }
        },
        Content = {
            props.Content,

            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Style) == "TrainingGrounds" then
                    return
                end

                return scope:Icon_26px({
                    Icon = Images.Icons_26px.Worthiness,
                    ImageGradient = props.Gradient,
                    LayoutOrder = -100,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.None
                    }
                })
            end)
        }
    }))
end
