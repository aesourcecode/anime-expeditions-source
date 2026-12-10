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
    CounterProcessor = require(Package.Components.Processors.Counter),
    GameCounter = require(Package.Components.Game.GameUnitView.GameCounter)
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

    local counters = scope:KeyOf(Dependencies.Counters, props.ParentID)
    local hasCounters = scope:IsFilled(counters)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasCounters) then
            return
        end

        return {
            scope:ForPairs(scope:StableKeys(counters), function(use, scope: typeof(scope), counterId: string)
                local counterStates = scope:CounterProcessor(scope:KeyOf(counters, counterId))

                return counterId,
                    scope:Computed(function(use, scope: typeof(scope))
                        if not use(counterStates.Hidden) then
                            return scope:GameCounter({
                                CounterStates = counterStates,
                                UnitStates = props.UnitStates,
                                ParentID = props.ParentID,
                                LayoutOrder = props.LayoutOrder + tonumber(counterId)
                            })
                        end
                    end)
            end)
        }
    end)
end
