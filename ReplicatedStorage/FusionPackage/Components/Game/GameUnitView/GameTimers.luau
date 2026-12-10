local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    GameUnitTimerProcessor = require(Package.Components.Processors.GameUnitTimer),
    GameUnitTimeProcessor = require(Package.Components.Processors.GameUnit.GameUnitTime),
    GameTimer = require(Package.Components.Game.GameUnitView.GameTimer)
}

type Properties = Block.Properties & {
    UnitStates: GameUnitProcessor.State,
    ParentID: Fusion.UsedAs<string?>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    Wraps = true,
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local timers = scope:KeyOf(Dependencies.Timers, props.ParentID)
    local hasTimers = scope:IsFilled(timers)
    local unitTime = scope:GameUnitTimeProcessor({ GameUnitID = props.ParentID })

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasTimers) then
            return {
                scope:ForPairs(scope:StableKeys(timers), function(use, scope: typeof(scope), timerId: string)
                    local timerStates = scope:GameUnitTimerProcessor(scope:KeyOf(timers, timerId), unitTime)

                    return timerId,
                        scope:Computed(function(use, scope: typeof(scope))
                            if not use(timerStates.Hidden) then
                                return scope:GameTimer({
                                    TimerStates = timerStates,
                                    UnitStates = props.UnitStates,
                                    LayoutOrder = props.LayoutOrder + tonumber(timerId)
                                })
                            end
                        end)
                end)
            }
        end
    end)
end
