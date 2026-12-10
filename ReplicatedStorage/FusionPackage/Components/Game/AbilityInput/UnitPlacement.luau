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
    Placement = require(Package.Components.Game.Placement),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

type Properties = {
    Parameters: Fusion.UsedAs<{
        GameUnitID: Fusion.UsedAs<string>?,
        UnitData: Fusion.UsedAs<Types.UnitData>?,
        RestrictRange: Fusion.UsedAs<boolean>?,
        QuickPlacementAllowed: Fusion.UsedAs<boolean>?,
        PlacedUnitName: Fusion.UsedAs<string>?,
        PlacedUnitRange: Fusion.UsedAs<number>?,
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
        QuickPlacementAllowed = scope:KeyOf(props.Parameters, "QuickPlacementAllowed"),
        PlacedUnitName = scope:KeyOf(props.Parameters, "PlacedUnitName"),
        PlacedUnitRange = scope:KeyOf(props.Parameters, "PlacedUnitRange")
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

    -- Placing a different unit (e.g. Perona's Small Ghost) previews that unit, kept
    -- within this unit's range. Rebuilt if the placed unit arrives after the input opens
    local placement = scope:Computed(function(use, scope: typeof(scope))
        local placedUnitName = use(parameterStates.PlacedUnitName)
        local placedStates = unitStates

        if placedUnitName then
            local states = Utils.merge(
                scope:UnitProcessor({ Asset = placedUnitName }),
                scope:UnitStatsProcessor({ Asset = placedUnitName })
            )
            placedStates = Utils.merge(states, {
                Range = scope:Fallback(parameterStates.PlacedUnitRange, states.Range),
                -- The ability decides whether it can be placed; the sheet's Unplaceable
                -- is for the hotbar
                UpgradeStats = scope:Computed(function(use)
                    return Utils.merge(use(states.UpgradeStats), { Unplaceable = false })
                end)
            })
        end

        return scope:Placement({
            UnitStates = placedStates,
            RangeUnitStates = unitStates,
            RestrictRange = parameterStates.RestrictRange,
            OnPlace = props.OnInput,
            OnCancel = props.OnCancel
        })
    end)
    scope:Observer(placement):onChange(function() end)

    scope:PlacementRangeIndicator({
        UnitStates = unitStates,
        Color = Colors.Purple,
        Parent = gameUnitModel
    })
end
