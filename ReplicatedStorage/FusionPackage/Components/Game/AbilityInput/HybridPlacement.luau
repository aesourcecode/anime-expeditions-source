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
    Placement = require(Package.Components.Game.Placement),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    Parameters: Fusion.UsedAs<{
        GameUnitID: Fusion.UsedAs<string>?,
        UnitData: Fusion.UsedAs<Types.UnitData>?,
        RestrictSelectionRange: Fusion.UsedAs<boolean>?,
        RestrictPlacementRange: Fusion.UsedAs<boolean>?,
        SelfSelectionAllowed: Fusion.UsedAs<boolean>?,
        [any]: any
    }>,
    OnInput: (...any) -> (),
    OnCancel: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local parameterStates = {
        GameUnitID = scope:KeyOf(props.Parameters, "GameUnitID"),
        UnitData = scope:KeyOf(props.Parameters, "UnitData"),
        RestrictSelectionRange = scope:KeyOf(props.Parameters, "RestrictSelectionRange"),
        RestrictPlacementRange = scope:KeyOf(props.Parameters, "RestrictPlacementRange"),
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

    Actions.SelectInstance(nil)
    Actions.CancelUnitPlacement()

    -- Response
    local unitSelectionDebounce = false
    local function respond(...)
        props.OnInput(...)
    end

    local selectedHotbarIndex = scope:GetState("SelectedHotbarIndex")
    scope:Observer(selectedHotbarIndex):onChange(function()
        props.OnCancel()
        scope:doCleanup()
    end)

    scope:Observer(Shared.SelectedGameUnitStates.GameUnitID):onChange(function()
        local selectedId = peek(Shared.SelectedGameUnitStates.GameUnitID)
        unitSelectionDebounce = selectedId ~= nil
        if not unitSelectionDebounce then
            return
        end

        respond(selectedId)
    end)

    -- A valid unit target is a selection, even when its occupied ground cannot be placed
    -- on.
    local selectionIndicatorColor = scope:Computed(function(use)
        local hoveredId = use(Shared.HoveringGameUnitStates.GameUnitID)
        if not hoveredId then
            return
        end
        if not use(parameterStates.SelfSelectionAllowed) and hoveredId == use(parameterStates.GameUnitID) then
            return
        end
        local blacklist = use(parameterStates.SelectionBlacklist)
        if blacklist and table.find(blacklist, hoveredId) then
            return
        end
        if use(parameterStates.RestrictSelectionRange) then
            local origin = use(unitStates.CFrame)
            local target = use(Shared.HoveringGameUnitStates.CFrame)
            if not origin or not target then
                return
            end
            local delta = Vector3.new(origin.X - target.X, 0, origin.Z - target.Z)
            if delta.Magnitude > (use(unitStates.Range) or 0) then
                return
            end
        end
        return Colors.IndicatorBlue
    end)

    local placementModel = scope:Placement({
        UnitStates = unitStates,
        RestrictRange = parameterStates.RestrictPlacementRange,
        IndicatorColor = selectionIndicatorColor,
        OnPlace = function(...)
            if unitSelectionDebounce then
                return
            end
            respond(...)
        end,
        OnPlaceBlocked = function()
            task.defer(function()
                if unitSelectionDebounce then
                    return
                end
                Actions.SendNotification(`You cannot place a unit there!`, "Warning")
            end)
        end,
        OnCancel = props.OnCancel
    })

    scope:PlacementRangeIndicator({
        UnitStates = unitStates,
        Color = Colors.Purple,
        Parent = gameUnitModel
    })

    scope
        :Observer(scope:ForPairs(
            Dependencies.GameUnitModels,
            function(use, scope: typeof(scope), gameUnitId: string, unitModel: Model)
                local isInputUnit = scope:IsEqual(parameterStates.GameUnitID, gameUnitId)
                local isBlacklisted = scope:Computed(function(use)
                    local selectionBlacklist = use(parameterStates.SelectionBlacklist)
                    return selectionBlacklist ~= nil and table.find(selectionBlacklist, gameUnitId) ~= nil
                end)

                local unitCFrame = scope:KeyOf(Dependencies.GameUnits, unitModel, "CFrame")
                local magnitude = scope:Computed(function(use)
                    local inputCFrame: CFrame = use(unitStates.CFrame) or CFrame.identity
                    local unitCFrame: CFrame = use(unitCFrame) or CFrame.identity
                    local inputXZ = Vector3.new(inputCFrame.X, 0, inputCFrame.Z)
                    local unitXZ = Vector3.new(unitCFrame.X, 0, unitCFrame.Z)
                    return (inputXZ - unitXZ).Magnitude
                end)
                local isInRange = scope:Computed(function(use)
                    local isRangeRestricted = use(parameterStates.RestrictSelectionRange)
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
