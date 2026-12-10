local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PathPlacement = require(Package.Components.Game.PathPlacement),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    Parameters: Fusion.UsedAs<{
        GameUnitID: Fusion.UsedAs<string>?,
        UnitData: Fusion.UsedAs<Types.UnitData>?,
        RestrictRange: Fusion.UsedAs<boolean>?,
        QuickPlacementAllowed: Fusion.UsedAs<boolean>?,
        [any]: any
    }>,
    OnInput: (...any) -> (),
    OnCancel: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Unit States
    local parameterStates = {
        GameUnitID = scope:KeyOf(props.Parameters, "GameUnitID"),
        UnitData = scope:KeyOf(props.Parameters, "UnitData"),
        RestrictRange = scope:KeyOf(props.Parameters, "RestrictRange"),
        QuickPlacementAllowed = scope:KeyOf(props.Parameters, "QuickPlacementAllowed")
    }

    local gameUnitModel = scope:KeyOf(Dependencies.GameUnitModels, parameterStates.GameUnitID)
    local gameUnitData =
        scope:Fallback(scope:KeyOf(Dependencies.GameUnits, gameUnitModel), { UnitData = parameterStates.UnitData })
    local unitStates = Utils.merge(
        scope:GameUnitProcessor({ Data = gameUnitData, UnitData = parameterStates.UnitData }),
        scope:GameUnitStatsProcessor({ Data = gameUnitData, UnitData = parameterStates.UnitData })
    )

    -- Clear selections
    Actions.SelectInstance(nil)
    Actions.CancelUnitPlacement()

    -- Cancel input when anything is selected
    local selectedHotbarIndex = scope:GetState("SelectedHotbarIndex")
    scope:Observer(selectedHotbarIndex):onChange(function()
        props.OnCancel()
        scope:doCleanup()
    end)
    scope:Observer(Dependencies.SelectedInstance):onChange(function()
        if not peek(parameterStates.QuickPlacementAllowed) then
            props.OnCancel()
            scope:doCleanup()
        end
    end)

    local placementModel = scope:PathPlacement({
        UnitStates = unitStates,
        RestrictRange = parameterStates.RestrictRange,
        OnPlace = props.OnInput,
        OnCancel = props.OnCancel
    })

    scope:PlacementRangeIndicator({
        UnitStates = unitStates,
        Color = Colors.Purple,
        Parent = gameUnitModel
    })
end
