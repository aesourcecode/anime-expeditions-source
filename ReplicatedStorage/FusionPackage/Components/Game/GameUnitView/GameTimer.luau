local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitTimerProcessor = require(Package.Components.Processors.GameUnitTimer)
local TimerMeter = require(Package.Components.Base.CircularMeter.Timer)
local Components = {
    TimerMeter = require(Package.Components.Base.CircularMeter.Timer),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    PassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    GameUnitTimerProcessor = require(Package.Components.Processors.GameUnitTimer),
    PassiveProcessor = require(Package.Components.Processors.Passive)
}

type Properties = TimerMeter.Properties & {
    TimerStates: GameUnitTimerProcessor.State,
    UnitStates: GameUnitProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates = props.UnitStates
    local timerStates: GameUnitTimerProcessor.State = props.TimerStates

    -- Styling
    return scope:TimerMeter(Utils.merge(props, {
        Color = timerStates.FillColor,

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            local scope = innerScope(scope, Fusion, State, Components)
            local hasPassive = scope:IsValid(timerStates.Passive)

            return scope:BaseTooltip({
                Title = scope:Fallback(timerStates.TooltipTitle, "Timer"),
                Subtitle = "Unit Timer",
                SubtitleGradient = scope:ScrollingGradient({
                    ColorSequence = scope:Fallback(timerStates.FillGradient, Colors.Gradients.Grey)
                }),
                Gradient = scope:Fallback(timerStates.FillGradient, Colors.Gradients.Grey),
                Description = timerStates.TooltipDescription,

                Labels = {
                    [1] = {
                        Text = scope:Output(
                            string.format,
                            "%is / %is Left",
                            timerStates.TimeLeft,
                            timerStates.Duration
                        )
                    },
                    [2] = {
                        Text = scope:Switch(timerStates.IsPaused)({
                            [true] = "Paused"
                        })
                    }
                },

                Content = {
                    Passive = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPassive) and use(unitStates.HasUnit) then
                            local passiveStates = scope:PassiveProcessor({
                                Passive = timerStates.Passive,
                                ParameterValues = scope:KeyOf(unitStates.Passives, timerStates.Passive)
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
    }))
end
