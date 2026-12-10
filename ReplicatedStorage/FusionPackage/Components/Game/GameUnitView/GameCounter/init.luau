local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local CounterMeter = require(Package.Components.Base.CircularMeter.Counter)
local CounterProcessor = require(Package.Components.Processors.Counter)
local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local Themes = Utils.getComponents(script.Themes)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    PassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    CounterProcessor = require(Package.Components.Processors.Counter),
    PassiveProcessor = require(Package.Components.Processors.Passive)
}

type Properties = CounterMeter.Properties & {
    CounterStates: CounterProcessor.State,
    UnitStates: GameUnitProcessor.State,
    ParentID: Fusion.UsedAs<string?>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates = props.UnitStates
    local counterStates: CounterProcessor.State = props.CounterStates

    local theme = scope:TKeyOf(counterStates.Data, { "Theme" }, "Default")
    local themeConstructor = scope:Switch(theme)(Themes, Themes.Default)

    -- Styling
    return scope:Construct(
        themeConstructor,
        Utils.merge(props, {
            [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                local scope = innerScope(scope, Fusion, State, Components)
                local hasPassive = scope:IsValid(counterStates.Passive)

                return scope:BaseTooltip({
                    Title = scope:Fallback(counterStates.TooltipTitle, "Counter"),
                    Subtitle = "Unit Counter",
                    SubtitleGradient = scope:ScrollingGradient({
                        ColorSequence = scope:Fallback(counterStates.FillGradient, Colors.Gradients.Grey)
                    }),
                    Gradient = scope:Fallback(counterStates.FillGradient, Colors.Gradients.Grey),
                    Description = counterStates.TooltipDescription,

                    Labels = {
                        [1] = {
                            Text = scope:Output(
                                string.format,
                                "%i / %i %s",
                                counterStates.Value,
                                counterStates.MaxValue,
                                counterStates.DisplayName
                            )
                        },
                        [2] = {
                            Text = scope:Switch(counterStates.IsPaused)({
                                [true] = "Paused"
                            })
                        }
                    },

                    Content = {
                        Passive = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasPassive) and use(unitStates.HasUnit) then
                                local passiveStates = scope:PassiveProcessor({
                                    Passive = counterStates.Passive,
                                    ParameterValues = scope:KeyOf(unitStates.Passives, counterStates.Passive)
                                })

                                return scope:PassiveLabel({
                                    PassiveStates = passiveStates,
                                    UnitStates = unitStates,
                                    LayoutOrder = 200
                                })
                            end
                        end)
                    }
                })
            end)
        })
    )
end
