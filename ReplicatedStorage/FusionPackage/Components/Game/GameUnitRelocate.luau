local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Placement = require(Package.Components.Game.Placement),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    OnRelocateUnit: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local draggingUnit = scope:GetState("DraggingUnit")
    local gameUnitData = scope:KeyOf(Dependencies.GameUnits, draggingUnit)
    local unitStates = Utils.merge(
        scope:GameUnitProcessor({ Data = gameUnitData }),
        scope:GameUnitStatsProcessor({ Data = gameUnitData })
    )
    local canRelocate = scope:KeyOf(gameUnitData, "CanRelocate")
    local gameUnitId = scope:KeyOf(gameUnitData, "ID")

    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if use(canRelocate) then
                scope:Placement({
                    UnitStates = unitStates,
                    IsQuickPlacementAllowed = false,

                    OnPlace = function(placementCFrame, ...)
                        local currentUnit = peek(gameUnitData)
                        local assignment = currentUnit and peek(currentUnit.RiftGateAssignment)
                        if assignment and peek(assignment.Status) == "Available" then
                            local gameState = peek(Dependencies.GameState)
                            local markers = gameState and peek(gameState.GateMarkers) or {}
                            local isGateTarget = false
                            for _, marker in markers do
                                marker = peek(marker)
                                local position = peek(marker.Position)
                                local radius = peek(marker.Radius)
                                if
                                    peek(marker.Label) ~= "SEND UNIT"
                                    or typeof(position) ~= "Vector3"
                                    or typeof(radius) ~= "number"
                                then
                                    continue
                                end
                                local offset = placementCFrame.Position - position
                                if Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius then
                                    isGateTarget = true
                                    break
                                end
                            end
                            if not isGateTarget then
                                Actions.SendNotification("Place this unit inside a marked gate zone.", "Warning")
                                return
                            end
                        end
                        props.OnRelocateUnit(peek(gameUnitId), placementCFrame, ...)
                        draggingUnit:set(nil)
                    end,
                    OnCancel = function()
                        draggingUnit:set(nil)
                    end
                })
            end
        end))
        :onChange(function() end)

    scope:BindAction("RelocateUnit", function(gameUnitId: string)
        local gameUnitModels = peek(Dependencies.GameUnitModels)
        local gameUnitModel = gameUnitModels[gameUnitId]
        draggingUnit:set(gameUnitModel)
    end)
end
