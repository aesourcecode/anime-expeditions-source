local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
local Components = {
    RangeIndicator = require(Package.Components.Game.RangeIndicator),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    UnitStates: (GameUnitProcessor.State & GameUnitStatsProcessor.State)?,
    GameUnitData: Fusion.UsedAs<{}>?,
    GameUnit: Fusion.UsedAs<Model>?,
    Color: Fusion.UsedAs<Color3>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    if not unitStates then
        unitStates = Utils.merge(
            scope:GameUnitProcessor({
                Data = props.GameUnitData
            }),
            scope:GameUnitStatsProcessor({
                Data = props.GameUnitData
            })
        )
    end

    return scope:RangeIndicator({
        Range = unitStates.Current.Range,
        Color = props.Color,
        Parent = props.GameUnit
    })
end
