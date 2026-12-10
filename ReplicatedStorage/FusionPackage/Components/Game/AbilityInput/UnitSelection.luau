local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement)
}

type Properties = {
    Parameters: Fusion.UsedAs<{
        GameUnitID: Fusion.UsedAs<string>?,
        UnitData: Fusion.UsedAs<Types.UnitData>?,
        RestrictRange: Fusion.UsedAs<boolean>?,
        SelfSelectionAllowed: Fusion.UsedAs<boolean>?,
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
        SelfSelectionAllowed = scope:KeyOf(props.Parameters, "SelfSelectionAllowed"),
        SelectionBlacklist = scope:KeyOf(props.Parameters, "SelectionBlacklist")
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

    scope:Observer(Shared.SelectedGameUnitStates.GameUnitID):onChange(function()
        -- local selectionBlacklist = peek(parameterStates.SelectionBlacklist) or {}
        local selectedId = peek(Shared.SelectedGameUnitStates.GameUnitID)
        props.OnInput(selectedId)
    end)

    scope:PlacementRangeIndicator({
        UnitStates = unitStates,
        Color = Colors.Purple,
        Parent = gameUnitModel
    })

    -- // Highlight units in range
    scope
        :Observer(scope:ForPairs(
            Dependencies.GameUnitModels,
            function(use, scope: typeof(scope), gameUnitId: string, unitModel: Model)
                local isInputUnit = scope:IsEqual(parameterStates.GameUnitID, gameUnitId)
                local isBlacklisted = scope:KeyOf(parameterStates.SelectionBlacklist, gameUnitId)

                local unitCFrame = scope:KeyOf(Dependencies.GameUnits, unitModel, "CFrame")
                local magnitude = scope:Computed(function(use)
                    local inputCFrame: CFrame = use(unitStates.CFrame) or CFrame.identity
                    local unitCFrame: CFrame = use(unitCFrame) or CFrame.identity
                    local inputXZ = Vector3.new(inputCFrame.X, 0, inputCFrame.Z)
                    local unitXZ = Vector3.new(unitCFrame.X, 0, unitCFrame.Z)
                    return (inputXZ - unitXZ).Magnitude
                end)
                local isInRange = scope:Computed(function(use)
                    local isRangeRestricted = use(parameterStates.RestrictRange)
                    if isRangeRestricted then
                        local magnitude = use(magnitude) or 0
                        local range = use(unitStates.Range) or 0
                        return magnitude <= range
                    end
                    return true
                end)

                scope
                    :Observer(scope:Computed(function(use, scope: typeof(scope))
                        if use(isBlacklisted) then
                            return
                        end
                        if not use(parameterStates.SelfSelectionAllowed) and use(isInputUnit) then
                            return
                        end
                        if not use(isInRange) then
                            return
                        end

                        return scope:New "Highlight" {
                            FillColor = Colors.IndicatorBlue,
                            FillTransparency = 0.75,
                            OutlineColor = Colors.IndicatorBlue,
                            OutlineTransparency = 0,
                            DepthMode = Enum.HighlightDepthMode.Occluded,
                            Parent = unitModel
                        }
                    end))
                    :onChange(function() end)

                return unitModel, true
            end
        ))
        :onChange(function() end)
end
